(** O3 choosedata regressions: kind-test rewrite (pluc-backed).

    [Cabol_uplc.Optimize.choosedata_kind_test] rewrites the in-tree
    7-argument chooseData emission [(force (builtin chooseData)) d
    (lam x0 c0) .. (lam x5 c5)]:

    - R1: [[(builtin equalsInteger) X k]] and the argument-swapped
      form (every [ci], i = 0..5, an integer constant, [k] an integer
      constant) becomes [(force (builtin chooseData)) d (con bool
      (c0 = k)) .. (con bool (c4 = k))], for k = 0, 2 and 4 (the
      sixth body is dropped but still checked: a non-integer sixth
      body refuses R1, since dropping it would change [is_total]
      and let dead-binding cleanup erase an unused kind test);
    - R2: any other 7-argument site with every [ci] a constant (any
      type, all six) becomes [(force (builtin chooseData)) d c0 .. c4].

    Totality rule: the pass never changes [Optimize.is_total] of a
    rewritten term; every positive and refused shape below asserts
    it.

    Covered here, each over all five Data kinds (Constr, Map, List,
    I, B):

    - positives: R1 for k = 0, 2, 4 in both argument orders and R2
      with integer and with Bool branches — exact shapes, identical
      reference-evaluator values before/after, identical pluc values
      before/after, pluc exit 0 both sides, CPU/memory/witness-bytes
      no higher after, totality preserved;
    - refused: a delay branch, an error body, a body that uses its
      parameter, a non-integer sixth body under equalsInteger (R1
      refused at pass level), 6 or 8 term arguments, a non-constant
      k (the R1 fold is refused; the inner site independently gets
      the R2 form), a bare chooseData head, an over-forced head —
      physically unchanged (except the documented R2-under-refused-R1
      case, asserted exactly), equal verdicts both sides through the
      reference evaluator and pluc, totality preserved;
    - full-O3 review counterexample: [(lam unused (con integer 9))
      [equalsInteger <7-arg over (con integer 0) with (lam f
      (error)) as the sixth branch> (con integer 0)]] keeps its
      failure through full O3 with the pass enabled, plus the
      six-constant control (same shape with six integer constants
      over Constr data: R1 fires, both sides accept with the same
      value);
    - composition: a kind check guarding an error branch still gets
      the pv11case/lazycase case/delay elision through full O3;
    - the R1 result is statically Bool ([typeof_env]), one
      application is idempotent, source locations survive, O1/O2
      leave the shape alone, and with
      [CABOL_DEBUG_UPLC_DISABLE=choosedata] the positive tests fail
      (the shape survives O3 with a strictly higher fee).

    Programs are closed (each Data kind is built inline with
    constrData/mapData/listData/iData/bData) and rendered by the
    local [pluc_term] printer (the production pretty-printer wraps
    nested constants, which pluc 0.2.0 rejects). Skipped when pluc
    is not on PATH. *)

open OUnit2
open Cabol_backend

module U = Cabol_uplc.Uplc_ast
module Opt = Cabol_uplc.Optimize
module Pluc = Cabol_backend.Pluc_process

let pluc_on_path () = Sys.command "command -v pluc >/dev/null 2>&1" = 0

(* Term builders. *)

let int n = U.Constant (U.Integer (Z.of_int n))
let tru = U.Constant (U.Bool true)
let fls = U.Constant (U.Bool false)
let force1 b = U.Force (U.Builtin b)
let app head arg = U.Apply (head, arg)
let var s = U.Var (U.Name (s, 0))
let lam s body = U.Lambda (U.Name (s, 0), body)
let bytes_const s = U.Constant (U.ByteString (Bytes.of_string s))
let unit_const = U.Constant U.Unit
let nil_data = app (U.Builtin U.MkNilData) unit_const
let nil_pair_data = app (U.Builtin U.MkNilPairData) unit_const

let constr_data = app (app (U.Builtin U.ConstrData) (int 1)) nil_data
let map_data = app (U.Builtin U.MapData) nil_pair_data
let list_data = app (U.Builtin U.ListData) nil_data
let i_data = app (U.Builtin U.IData) (int 42)
let b_data = app (U.Builtin U.BData) (bytes_const "\xab")

let data_kinds =
  [
    ("Constr", constr_data);
    ("Map", map_data);
    ("List", list_data);
    ("I", i_data);
    ("B", b_data);
  ]

let choose_head = force1 U.ChooseData

let apply_n head args = List.fold_left app head args

(* A 7-argument emission site over [d] with six integer branches. *)
let choose7_ints d c0 c1 c2 c3 c4 c5 =
  apply_n choose_head
    (d
    :: List.map
         (fun c -> lam "cd" (int c))
         [ c0; c1; c2; c3; c4; c5 ])

(* A 7-argument site over [d] with six prebuilt branch bodies. *)
let choose7_branches d branches =
  apply_n choose_head (d :: List.map (fun b -> lam "cd" b) branches)

let r1_term ?(swap = false) k d =
  let x = choose7_ints d 0 1 2 3 4 5 in
  if swap then app (app (U.Builtin U.EqualsInteger) (int k)) x
  else app (app (U.Builtin U.EqualsInteger) x) (int k)

let r1_expected ?(swap = false) k d =
  let _ = swap in
  apply_n choose_head
    (d
    :: List.map
         (fun c -> if c = k then tru else fls)
         [ 0; 1; 2; 3; 4 ])

let mk_program term = U.mk_program ~version:(1, 1, 0) term

(* pluc-faithful rendering for exactly the shapes this suite uses. *)

let hex_of_bytes bs =
  let buf = Buffer.create (2 * Bytes.length bs) in
  Bytes.iter (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c))) bs;
  Buffer.contents buf

let rec pluc_term = function
  | U.Var n -> U.textual_name n
  | U.Lambda (n, b) -> Printf.sprintf "(lam %s %s)" (U.textual_name n) (pluc_term b)
  | U.Apply (f, x) -> Printf.sprintf "[%s %s]" (pluc_term f) (pluc_term x)
  | U.Constant (U.Integer z) -> Printf.sprintf "(con integer %s)" (Z.to_string z)
  | U.Constant (U.Bool b) ->
      Printf.sprintf "(con bool %s)" (if b then "True" else "False")
  | U.Constant U.Unit -> "(con unit ())"
  | U.Constant (U.ByteString bs) -> Printf.sprintf "(con bytestring #%s)" (hex_of_bytes bs)
  | U.Force t -> Printf.sprintf "(force %s)" (pluc_term t)
  | U.Delay t -> Printf.sprintf "(delay %s)" (pluc_term t)
  | U.Builtin b -> Printf.sprintf "(builtin %s)" (U.string_of_builtin b)
  | U.Case (s, bs) ->
      Printf.sprintf "(case %s %s)" (pluc_term s)
        (String.concat " " (List.map pluc_term bs))
  | U.Error -> "(error)"
  | U.TLocated (_, t) -> pluc_term t
  | U.Constr (tag, []) -> Printf.sprintf "(constr %d)" tag
  | U.Constr (tag, fields) ->
      Printf.sprintf "(constr %d %s)" tag
        (String.concat " " (List.map pluc_term fields))
  | U.Constant (U.List (U.TyData, [])) -> "(con (list data) [])"
  | U.Constant (U.Data _ as c) -> Format.asprintf "%a" Cabol_uplc.Uplc_pp.pp_constant c
  | U.Constant _ -> assert_failure "pluc_term: composite constant outside this suite"

let pp_pluc_program term = Printf.sprintf "(program 1.1.0 %s)\n" (pluc_term term)

(* Run one closed term through pluc; return the exit status. *)

let pluc_exit ~label term =
  match
    Pluc.with_temp_files ~prefix:"choosedata_" (fun input _output ->
        match Pluc.try_write_text input (pp_pluc_program term) with
        | Error message -> Error message
        | Ok () -> (
            let argv = Array.of_list [ "pluc"; "--costs-stdout"; input ] in
            match
              Pluc.run_contained ~program:"pluc" ~argv
                ~environment:(Unix.environment ()) ~cwd:(Sys.getcwd ())
                ~stdin:Pluc.Dev_null_stdin ~wall_seconds:20.0
                ~term_grace_seconds:0.25 ~kill_grace_seconds:0.5
                ~output_bytes:Pluc.max_output_bytes
            with
            | Error failure -> Error (Pluc.contained_failure_message failure)
            | Ok result -> (
                match result.Pluc.status with
                | Pluc.Exited code -> Ok code
                | Pluc.Signaled signal ->
                    Error (Printf.sprintf "pluc signaled %d" signal))))
  with
  | Error message -> assert_failure (label ^ ": " ^ message)
  | Ok code -> code

(** pluc must succeed both before and after: the rewrite keeps the accept. *)
let assert_no_flop ~label before after =
  if pluc_on_path () then (
    let rc_before = pluc_exit ~label:(label ^ " before") before in
    let rc_after = pluc_exit ~label:(label ^ " after") after in
    assert_equal ~msg:(label ^ ": pluc rc before") 0 rc_before;
    assert_equal ~msg:(label ^ ": pluc rc after") 0 rc_after)
  else skip_if true "pluc not on PATH"

(** pluc must fail both before and after: a failure turning into a
    success would be the unsound flip. *)
let assert_no_flip ~label before after =
  if pluc_on_path () then (
    let rc_before = pluc_exit ~label:(label ^ " before") before in
    let rc_after = pluc_exit ~label:(label ^ " after") after in
    assert_bool
      (Printf.sprintf "%s: pluc must fail before (rc=%d)" label rc_before)
      (rc_before <> 0);
    assert_bool
      (Printf.sprintf "%s: pluc must still fail after (rc=%d)" label rc_after)
      (rc_after <> 0))
  else skip_if true "pluc not on PATH"

(** Same verdict and, for constants, the same value. *)
let assert_same_value ~label before after =
  match
    (Eval_reference.run (mk_program before), Eval_reference.run (mk_program after))
  with
  | Eval_reference.Success (Eval_reference.VConst c1),
    Eval_reference.Success (Eval_reference.VConst c2) ->
      assert_equal ~msg:(label ^ ": reference value")
        ~printer:(Format.asprintf "%a" Cabol_uplc.Uplc_pp.pp_constant)
        c1 c2
  | Eval_reference.Success _, Eval_reference.Success _ -> ()
  | Eval_reference.Failure _, Eval_reference.Failure _
  | Eval_reference.Unsupported _, Eval_reference.Unsupported _ ->
      ()
  | before_outcome, after_outcome ->
      assert_failure
        (Printf.sprintf "%s: verdict changed: %s vs %s" label
           (Eval_reference.string_of_outcome before_outcome)
           (Eval_reference.string_of_outcome after_outcome))

(** The printed pluc result value must be identical before/after. *)
let pluc_value ~label term =
  match
    Pluc.with_temp_files ~prefix:"choosedata_val_" (fun input _output ->
        match Pluc.try_write_text input (pp_pluc_program term) with
        | Error message -> Error message
        | Ok () -> (
            let argv = Array.of_list [ "pluc"; input ] in
            match
              Pluc.run_contained ~program:"pluc" ~argv
                ~environment:(Unix.environment ()) ~cwd:(Sys.getcwd ())
                ~stdin:Pluc.Dev_null_stdin ~wall_seconds:20.0
                ~term_grace_seconds:0.25 ~kill_grace_seconds:0.5
                ~output_bytes:Pluc.max_output_bytes
            with
            | Error failure -> Error (Pluc.contained_failure_message failure)
            | Ok result -> (
                match result.Pluc.status with
                | Pluc.Signaled signal ->
                    Error (Printf.sprintf "pluc signaled %d" signal)
                | Pluc.Exited code -> Ok (code, Bytes.to_string result.Pluc.stdout))))
  with
  | Error message -> assert_failure (label ^ ": " ^ message)
  | Ok (code, out) ->
      assert_equal ~msg:(label ^ ": pluc value rc") 0 code;
      String.trim out

let assert_same_pluc_value ~label before after =
  if pluc_on_path () then (
    let v_before = pluc_value ~label:(label ^ " before") before in
    let v_after = pluc_value ~label:(label ^ " after") after in
    assert_equal ~msg:(label ^ ": pluc value") v_before v_after)
  else skip_if true "pluc not on PATH"

(** The pass must never change [is_total] of a rewritten term:
    an accepted shape is total on both sides, a refused shape is
    physically unchanged. *)
let assert_totality_kept ~label before after =
  assert_equal ~msg:(label ^ ": is_total preserved")
    ~printer:string_of_bool (Opt.is_total before)
    (Opt.is_total after)

(** CPU, memory, and double-CBOR witness bytes of a closed accepting
    term through pluc. Skips when pluc is not on PATH. *)
let costs_of_term ~label term =
  (if not (pluc_on_path ()) then skip_if true "pluc not on PATH");
  let run args =
    let argv = Array.of_list ("pluc" :: args) in
    match
      Pluc.run_contained ~program:"pluc" ~argv
        ~environment:(Unix.environment ()) ~cwd:(Sys.getcwd ())
        ~stdin:Pluc.Dev_null_stdin ~wall_seconds:60.0
        ~term_grace_seconds:0.25 ~kill_grace_seconds:0.5
        ~output_bytes:Pluc.max_output_bytes
    with
    | Error failure -> Error (Pluc.contained_failure_message failure)
    | Ok result -> (
        match result.Pluc.status with
        | Pluc.Signaled signal ->
            Error (Printf.sprintf "pluc signaled %d" signal)
        | Pluc.Exited code -> Ok (code, result.Pluc.stdout))
  in
  match
    Pluc.with_temp_files ~prefix:"choosedata_fee_" (fun input _output ->
        match Pluc.try_write_text input (pp_pluc_program term) with
        | Error message -> Error message
        | Ok () -> (
            match run [ "--costs-stdout"; input ] with
            | Error message -> Error message
            | Ok (code, out) ->
                if code <> 0 then
                  Error (Printf.sprintf "%s: pluc costs rc=%d" label code)
                else
                  match Pluc.cost_line_of_output (Bytes.to_string out) with
                  | None -> Error (label ^ ": no pluc cost line")
                  | Some (costs : Pluc.cost) -> (
                      match run [ "--echo"; "--output-format"; "flat"; input ] with
                      | Error message -> Error message
                      | Ok (code, flat) ->
                          if code <> 0 then
                            Error (Printf.sprintf "%s: pluc flat rc=%d" label code)
                          else
                            match Pluc.flat_and_double_cbor (Ok flat) with
                            | _, Pluc.Available witness ->
                                Ok (costs.cpu, costs.mem, witness)
                            | _, Pluc.Unavailable reason ->
                                Error (label ^ ": " ^ reason))))
  with
  | Error message -> assert_failure (label ^ ": " ^ message)
  | Ok costs -> costs

(** CPU, memory, and witness bytes must not rise. *)
let assert_costs_no_rise ~label before after =
  let cpu_before, mem_before, bytes_before = costs_of_term ~label:(label ^ " before") before in
  let cpu_after, mem_after, bytes_after = costs_of_term ~label:(label ^ " after") after in
  assert_bool
    (Printf.sprintf "%s: cpu rose: %d -> %d" label cpu_before cpu_after)
    (cpu_after <= cpu_before);
  assert_bool
    (Printf.sprintf "%s: mem rose: %d -> %d" label mem_before mem_after)
    (mem_after <= mem_before);
  assert_bool
    (Printf.sprintf "%s: bytes rose: %d -> %d" label bytes_before bytes_after)
    (bytes_after <= bytes_before)

(* Shape predicates (see through TLocated wrappers). *)

let rec view = function U.TLocated (_, t) -> view t | t -> t

let spine_head_args t =
  let rec go acc = function
    | U.Apply (f, x) -> go (x :: acc) f
    | U.TLocated (_, t) -> go acc t
    | head -> (head, acc)
  in
  go [] t

let is_forced_choose_head = function
  | U.Force t -> (match view t with U.Builtin U.ChooseData -> true | _ -> false)
  | _ -> false

let choose_arity_at t =
  let head, args = spine_head_args t in
  if is_forced_choose_head (view head) then Some (List.length args) else None

let rec exists_choose_arity n t =
  (choose_arity_at t = Some n)
  ||
  (match view t with
  | U.Apply (f, x) -> exists_choose_arity n f || exists_choose_arity n x
  | U.Lambda (_, b) -> exists_choose_arity n b
  | U.Force t | U.Delay t -> exists_choose_arity n t
  | U.Case (c, bs) ->
      exists_choose_arity n c || List.exists (exists_choose_arity n) bs
  | _ -> false)

let rec has_equals_integer t =
  (match view t with
  | U.Apply _ -> (
      let head, _ = spine_head_args t in
      match view head with U.Builtin U.EqualsInteger -> true | _ -> false)
  | _ -> false)
  ||
  (match view t with
  | U.Apply (f, x) -> has_equals_integer f || has_equals_integer x
  | U.Lambda (_, b) -> has_equals_integer b
  | U.Force t | U.Delay t -> has_equals_integer t
  | U.Case (c, bs) -> has_equals_integer c || List.exists has_equals_integer bs
  | _ -> false)

let rec has_force_case_all_delay t =
  (match view t with
  | U.Force t -> (
      match view t with
      | U.Case (_, ([ _ ] | [ _; _ ] as bs))
        when List.for_all
               (fun b -> match view b with U.Delay _ -> true | _ -> false)
               bs ->
          true
      | t -> has_force_case_all_delay t)
  | _ -> false)
  ||
  (match view t with
  | U.Apply (f, x) -> has_force_case_all_delay f || has_force_case_all_delay x
  | U.Lambda (_, b) -> has_force_case_all_delay b
  | U.Force t | U.Delay t -> has_force_case_all_delay t
  | U.Case (s, bs) ->
      has_force_case_all_delay s || List.exists has_force_case_all_delay bs
  | _ -> false)

(* Positive tests: R1 for k = 0, 2, 4 in both argument orders. *)

let test_r1 ~swap k _ =
  let order = if swap then "swapped" else "forward" in
  List.iter
    (fun (kind, d) ->
      let label = Printf.sprintf "R1 k=%d %s %s" k order kind in
      let term = r1_term ~swap k d in
      let rw = Opt.choosedata_kind_test term in
      assert_bool (label ^ ": exact shape") (rw = r1_expected k d);
      assert_bool (label ^ ": no 7-arg site remains") (not (exists_choose_arity 7 rw));
      assert_bool (label ^ ": 6-arg site present") (exists_choose_arity 6 rw);
      assert_bool (label ^ ": equalsInteger gone") (not (has_equals_integer rw));
      assert_totality_kept ~label term rw;
      assert_same_value ~label term rw;
      assert_same_pluc_value ~label term rw;
      assert_no_flop ~label term rw;
      assert_costs_no_rise ~label term rw)
    data_kinds

(* Positive tests: R2 with integer and with Bool branches. *)

let test_r2_int _ =
  List.iter
    (fun (kind, d) ->
      let label = Printf.sprintf "R2 int %s" kind in
      let term = choose7_ints d 0 1 2 3 4 5 in
      let rw = Opt.choosedata_kind_test term in
      let expected =
        apply_n choose_head [ d; int 0; int 1; int 2; int 3; int 4 ]
      in
      assert_bool (label ^ ": exact shape") (rw = expected);
      assert_totality_kept ~label term rw;
      assert_same_value ~label term rw;
      assert_same_pluc_value ~label term rw;
      assert_no_flop ~label term rw;
      assert_costs_no_rise ~label term rw)
    data_kinds

let test_r2_bool _ =
  List.iter
    (fun (kind, d) ->
      let label = Printf.sprintf "R2 bool %s" kind in
      let term = choose7_branches d [ tru; fls; fls; fls; fls; tru ] in
      let rw = Opt.choosedata_kind_test term in
      let expected = apply_n choose_head [ d; tru; fls; fls; fls; fls ] in
      assert_bool (label ^ ": exact shape") (rw = expected);
      assert_totality_kept ~label term rw;
      assert_same_value ~label term rw;
      assert_same_pluc_value ~label term rw;
      assert_no_flop ~label term rw;
      assert_costs_no_rise ~label term rw)
    data_kinds

(* The R1 result is statically Bool, so pv11case/lazycase consume it. *)

let test_r1_result_is_known_bool _ =
  let rw = Opt.choosedata_kind_test (r1_term 0 constr_data) in
  assert_equal ~msg:"R1 result type" (Some Opt.SBool) (Opt.typeof_env [] rw)

(* One application is idempotent. *)

let test_idempotent _ =
  let term = r1_term 2 constr_data in
  let once = Opt.choosedata_kind_test term in
  assert_bool "idempotence: no 7-arg site remains" (not (exists_choose_arity 7 once));
  let twice = Opt.choosedata_kind_test once in
  assert_bool "idempotence: second pass is a no-op" (twice == once);
  assert_totality_kept ~label:"idempotence" term once;
  assert_same_value ~label:"idempotence" term once;
  assert_no_flop ~label:"idempotence" term once;
  assert_costs_no_rise ~label:"idempotence" term once

(* Source locations survive on the rewritten nodes. *)

let probe_loc tag c0 c1 : Cabol_common.Ast.loc =
  {
    Cabol_common.Ast.filename = tag;
    line_start = 1;
    line_end = 1;
    col_start = c0;
    col_end = c1;
  }

let test_located_wrappers_kept _ =
  let lapp = probe_loc "app" 0 1 in
  let llam = probe_loc "lam" 2 3 in
  let lc = probe_loc "const" 4 5 in
  let term =
    U.TLocated
      ( lapp,
        apply_n choose_head
          (constr_data
          :: U.TLocated
               (llam, lam "cd" (U.TLocated (lc, int 0)))
          :: List.map (fun c -> lam "cd" (int c)) [ 1; 2; 3; 4; 5 ]) )
  in
  let rw = Opt.choosedata_kind_test term in
  let expected =
    U.TLocated
      ( lapp,
        apply_n choose_head
          (constr_data
          :: U.TLocated (llam, U.TLocated (lc, int 0))
          :: [ int 1; int 2; int 3; int 4 ]) )
  in
  assert_bool "located: exact shape" (rw = expected);
  assert_totality_kept ~label:"located" term rw;
  assert_same_value ~label:"located" term rw;
  assert_no_flop ~label:"located" term rw

(* Refused shapes: physically unchanged, equal verdicts both sides. *)

let assert_refused ~label term =
  let rw = Opt.choosedata_kind_test term in
  assert_bool (label ^ ": must not rewrite") (rw == term);
  assert_totality_kept ~label term rw;
  assert_same_value ~label term rw

let test_delay_branch_refused _ =
  (* A delay is not a lambda over a constant: the old program
     applies the selected branch and fails where the bare delay
     would succeed, so the pass must refuse. Constr selects the
     delay branch: both sides fail. *)
  let term =
    apply_n choose_head
      (constr_data
      :: U.Delay (int 0)
      :: List.map (fun c -> lam "cd" (int c)) [ 1; 2; 3; 4; 5 ])
  in
  assert_refused ~label:"delay branch" term;
  assert_no_flip ~label:"delay branch" term (Opt.choosedata_kind_test term)

let test_error_body_refused _ =
  (* A lambda over an error is not a lambda over a constant. The I
     kind selects branch 3 (an integer), so both sides accept with
     the same value. *)
  let branches =
    [ lam "cd" (int 0); lam "cd" U.Error ]
    @ List.map (fun c -> lam "cd" (int c)) [ 2; 3; 4; 5 ]
  in
  let term = apply_n choose_head (i_data :: branches) in
  assert_refused ~label:"error body" term;
  assert_no_flop ~label:"error body" term (Opt.choosedata_kind_test term)

let test_param_body_refused _ =
  (* A body that uses its parameter is not a constant. Constr
     selects branch 0: the old program applies the selected closure
     to the sixth branch, then equalsInteger meets a closure — both
     sides fail identically. *)
  let term =
    app
      (app (U.Builtin U.EqualsInteger)
         (apply_n choose_head
            (constr_data
            :: lam "cd" (var "cd")
            :: List.map (fun c -> lam "cd" (int c)) [ 1; 2; 3; 4; 5 ])))
      (int 0)
  in
  assert_refused ~label:"param body" term;
  assert_no_flip ~label:"param body" term (Opt.choosedata_kind_test term)

let test_six_args_refused _ =
  (* Six term arguments is the rewritten (or foreign) form: the pass
     only fires on exactly seven. *)
  let term = apply_n choose_head [ constr_data; int 0; int 1; int 2; int 3; int 4 ] in
  assert_refused ~label:"six args" term;
  assert_no_flop ~label:"six args" term (Opt.choosedata_kind_test term)

let test_eight_args_refused _ =
  (* Eight term arguments is over-applied and fails in pluc: both
     sides fail identically. *)
  let term =
    apply_n choose_head
      (constr_data :: List.map (fun c -> lam "cd" (int c)) [ 0; 1; 2; 3; 4; 5; 6 ])
  in
  assert_refused ~label:"eight args" term;
  assert_no_flip ~label:"eight args" term (Opt.choosedata_kind_test term)

let test_nonconstant_k_refused _ =
  (* R1 cannot fold the comparison without a constant k: the
     equalsInteger comparison stays. The inner site independently
     gets the R2 form (R1 does not apply to it) — asserted exactly. *)
  let k = app (app (U.Builtin U.AddInteger) (int 1)) (int 1) in
  let term = app (app (U.Builtin U.EqualsInteger) (choose7_ints constr_data 0 1 2 3 4 5)) k in
  let rw = Opt.choosedata_kind_test term in
  let expected =
    app
      (app (U.Builtin U.EqualsInteger)
         (apply_n choose_head [ constr_data; int 0; int 1; int 2; int 3; int 4 ]))
      k
  in
  assert_bool "non-constant k: R1 refused, inner R2 exact shape" (rw = expected);
  assert_bool "non-constant k: equalsInteger stays" (has_equals_integer rw);
  assert_totality_kept ~label:"non-constant k" term rw;
  assert_same_value ~label:"non-constant k" term rw;
  assert_same_pluc_value ~label:"non-constant k" term rw;
  assert_no_flop ~label:"non-constant k" term rw

let test_bare_head_refused _ =
  (* A bare builtin head is missing its type instantiation and fails
     in pluc, while the rewritten form could succeed — so it must not
     be rewritten. Both sides fail identically. *)
  let term =
    apply_n (U.Builtin U.ChooseData)
      (constr_data :: List.map (fun c -> lam "cd" (int c)) [ 0; 1; 2; 3; 4; 5 ])
  in
  assert_refused ~label:"bare head" term;
  assert_no_flip ~label:"bare head" term (Opt.choosedata_kind_test term)

let test_overforced_head_refused _ =
  (* Two forces on a one-variable builtin fail in pluc on both sides. *)
  let term =
    apply_n (U.Force choose_head)
      (constr_data :: List.map (fun c -> lam "cd" (int c)) [ 0; 1; 2; 3; 4; 5 ])
  in
  assert_refused ~label:"over-forced head" term;
  assert_no_flip ~label:"over-forced head" term (Opt.choosedata_kind_test term)

(* Composition: a kind check guarding an error branch still gets the
   pv11case/lazycase case/delay elision through full O3. *)

let o3 term = Opt.optimize_at_level Cabol_common.Optimization_level.O3 term
let o1 term = Opt.optimize_at_level Cabol_common.Optimization_level.O1 term
let o2 term = Opt.optimize_at_level Cabol_common.Optimization_level.O2 term

let test_composition_case_elision _ =
  (* The emitted guard shape: an outer force over [(force
     ifThenElse) COND (delay THEN) (delay ELSE)] (pv11case keeps the
     outer force verbatim). Constr has kind index 0, so the check is
     true and the value is 9 on both sides. *)
  let ifhead = U.Force (U.Builtin U.IfThenElse) in
  let term =
    U.Force
      (app
         (app (app ifhead (r1_term 0 constr_data)) (U.Delay (int 9)))
         (U.Delay U.Error))
  in
  let rw = o3 term in
  assert_bool "composition: no 7-arg site remains" (not (exists_choose_arity 7 rw));
  assert_bool "composition: no force-case-delay remains" (not (has_force_case_all_delay rw));
  assert_bool "composition: equalsInteger gone" (not (has_equals_integer rw));
  assert_totality_kept ~label:"composition pass-level"
    (r1_term 0 constr_data)
    (Opt.choosedata_kind_test (r1_term 0 constr_data));
  assert_same_value ~label:"composition" term rw;
  assert_no_flop ~label:"composition" term rw;
  assert_costs_no_rise ~label:"composition" term rw

let test_o1_o2_keep_shape _ =
  let term = r1_term 0 constr_data in
  assert_bool "O1: 7-arg shape stays" (exists_choose_arity 7 (o1 term));
  assert_same_value ~label:"O1 keeps shape" term (o1 term);
  assert_bool "O2: 7-arg shape stays" (exists_choose_arity 7 (o2 term));
  assert_same_value ~label:"O2 keeps shape" term (o2 term)

(** The choosedata-disabled side runs in a forked child (like the
    lazycase differential): the child sets [CABOL_DEBUG_UPLC_DISABLE]
    in its own environment and marshals the O3 output back, so this
    process's environment — which OUnit requires to stay unchanged —
    is never touched. *)
let o3_disabled term =
  let rd, wr = Unix.pipe () in
  match Unix.fork () with
  | 0 ->
      Unix.close rd;
      Unix.putenv "CABOL_DEBUG_UPLC_DISABLE" "choosedata";
      let channel = Unix.out_channel_of_descr wr in
      (try Marshal.to_channel channel (o3 term) [] with _ -> ());
      close_out channel;
      Unix._exit 0
  | pid ->
      Unix.close wr;
      let channel = Unix.in_channel_of_descr rd in
      let out : U.term = Marshal.from_channel channel in
      close_in channel;
      let _, _ = Unix.waitpid [] pid in
      out
  | exception _ -> assert_failure "disabled control: fork failed"

let fee_of_costs (cpu, mem, bytes) =
  float_of_int bytes *. 44.0 +. float_of_int mem *. 0.0577
  +. float_of_int cpu *. 0.0000721

let test_disabled_pass_keeps_shape_and_costs _ =
  (* Without the pass the positive tests fail: the shape survives O3
     and the fee is strictly higher. *)
  let term = r1_term 0 constr_data in
  let enabled = o3 term in
  let disabled = o3_disabled term in
  assert_bool "disabled: 7-arg shape survives O3" (exists_choose_arity 7 disabled);
  assert_bool "enabled: 7-arg shape is gone" (not (exists_choose_arity 7 enabled));
  assert_same_value ~label:"disabled vs enabled" disabled enabled;
  assert_no_flop ~label:"disabled vs enabled" disabled enabled;
  let fee_disabled = fee_of_costs (costs_of_term ~label:"disabled" disabled) in
  let fee_enabled = fee_of_costs (costs_of_term ~label:"enabled" enabled) in
  assert_bool
    (Printf.sprintf "disabled fee must exceed enabled: %.4f vs %.4f" fee_disabled
       fee_enabled)
    (fee_enabled < fee_disabled)

(* R1 with a non-integer sixth body: refused at pass level.
   Dropping (lam f (error)) would change is_total from false to
   true and let dead-binding cleanup erase an unused kind test. *)
let test_r1_sixth_error_refused _ =
  List.iter
    (fun (kind, d) ->
      let label = Printf.sprintf "R1 sixth-error %s" kind in
      let branches =
        List.map (fun c -> lam "cd" (int c)) [ 0; 1; 2; 3; 4 ]
        @ [ lam "f" U.Error ]
      in
      let term =
        app
          (app (U.Builtin U.EqualsInteger)
             (apply_n choose_head (d :: branches)))
          (int 0)
      in
      assert_refused ~label term;
      (* The sixth branch is the ignored argument of the selected
         lambda, so over Data it never runs: both sides accept. *)
      assert_no_flop ~label term (Opt.choosedata_kind_test term);
      List.iter
        (fun swap ->
          let swapped =
            if swap then
              app
                (app (U.Builtin U.EqualsInteger) (int 0))
                (apply_n choose_head (d :: branches))
            else term
          in
          let rw = Opt.choosedata_kind_test swapped in
          assert_bool
            (Printf.sprintf "%s swap=%b: must not rewrite" label swap)
            (rw == swapped);
          assert_totality_kept ~label:(label ^ " swapped") swapped rw)
        [ false; true ])
    data_kinds

(* Review counterexample through full O3 with the pass enabled:
   [(lam unused (con integer 9)) [equalsInteger <7-arg over
   (con integer 0) with (lam f (error)) sixth> (con integer 0)]].
   The old term is non-total, base O3 keeps the failure, and fixed
   O3 must keep it too (before the fix the pass dropped the error
   lambda, the result became total, and dead-binding cleanup
   returned (con integer 9)). *)
let test_full_o3_sixth_error_keeps_failure _ =
  let d = int 0 in
  let branches =
    List.map (fun c -> lam "cd" (int c)) [ 0; 1; 2; 3; 4 ]
    @ [ lam "f" U.Error ]
  in
  let cmp =
    app
      (app (U.Builtin U.EqualsInteger)
         (apply_n choose_head (d :: branches)))
      (int 0)
  in
  let term = app (lam "unused" (int 9)) cmp in
  let pass_rw = Opt.choosedata_kind_test cmp in
  assert_bool "review: pass-level R1 refused" (pass_rw == cmp);
  assert_totality_kept ~label:"review pass-level" cmp pass_rw;
  assert_bool "review: cmp is non-total" (not (Opt.is_total cmp));
  let rw = o3 term in
  assert_bool "review: full O3 keeps the failure" (not (Opt.is_total rw));
  assert_same_value ~label:"review full O3" term rw;
  if pluc_on_path () then (
    let rc_before = pluc_exit ~label:"review before" term in
    let rc_after = pluc_exit ~label:"review full O3" rw in
    assert_bool
      (Printf.sprintf "review: must fail before (rc=%d)" rc_before)
      (rc_before <> 0);
    assert_bool
      (Printf.sprintf "review: must still fail after full O3 (rc=%d)" rc_after)
      (rc_after <> 0))
  else skip_if true "pluc not on PATH"

(* Six-constant control for the review counterexample: the same
   outer shape with six integer-constant bodies over Constr data.
   R1 fires at pass level and both sides accept with the same
   value through full O3. *)
let test_full_o3_six_constant_control _ =
  let d = constr_data in
  let cmp = r1_term 0 d in
  let term = app (lam "unused" (int 9)) cmp in
  let pass_rw = Opt.choosedata_kind_test cmp in
  assert_bool "control: pass-level R1 fires" (pass_rw != cmp);
  assert_bool "control: no 7-arg site remains" (not (exists_choose_arity 7 pass_rw));
  assert_totality_kept ~label:"control pass-level" cmp pass_rw;
  assert_bool "control: cmp is total" (Opt.is_total cmp);
  assert_bool "control: rewritten cmp is total" (Opt.is_total pass_rw);
  let rw = o3 term in
  assert_same_value ~label:"control full O3" term rw;
  assert_no_flop ~label:"control full O3" term rw;
  assert_same_pluc_value ~label:"control full O3" term rw

(* Totality sweep: every positive and refused shape keeps is_total
   through the pass. *)
let test_totality_preserved_all_shapes _ =
  let k_expr = app (app (U.Builtin U.AddInteger) (int 1)) (int 1) in
  let shapes =
    [ ("R1 k=0", r1_term 0 constr_data);
      ("R1 k=2 swapped", r1_term ~swap:true 2 constr_data);
      ("R1 k=4", r1_term 4 i_data);
      ("R2 int", choose7_ints constr_data 0 1 2 3 4 5);
      ("R2 bool",
       choose7_branches constr_data [ tru; fls; fls; fls; fls; tru ]);
      ( "R1 sixth-error",
        app
          (app (U.Builtin U.EqualsInteger)
             (apply_n choose_head
                (constr_data
                :: (List.map (fun c -> lam "cd" (int c)) [ 0; 1; 2; 3; 4 ]
                   @ [ lam "f" U.Error ]))))
          (int 0) );
      ( "delay branch",
        apply_n choose_head
          (constr_data
          :: U.Delay (int 0)
          :: List.map (fun c -> lam "cd" (int c)) [ 1; 2; 3; 4; 5 ]) );
      ( "six args",
        apply_n choose_head [ constr_data; int 0; int 1; int 2; int 3; int 4 ] );
      ( "non-constant k",
        app
          (app (U.Builtin U.EqualsInteger)
             (choose7_ints constr_data 0 1 2 3 4 5))
          k_expr ) ]
  in
  List.iter
    (fun (label, term) ->
      assert_totality_kept ~label term (Opt.choosedata_kind_test term))
    shapes

let suite =
  "choosedata kind-test rewrite" >::: [
    "R1 k=0 forward" >:: test_r1 ~swap:false 0;
    "R1 k=0 swapped" >:: test_r1 ~swap:true 0;
    "R1 k=2 forward" >:: test_r1 ~swap:false 2;
    "R1 k=2 swapped" >:: test_r1 ~swap:true 2;
    "R1 k=4 forward" >:: test_r1 ~swap:false 4;
    "R1 k=4 swapped" >:: test_r1 ~swap:true 4;
    "R2 integer branches" >:: test_r2_int;
    "R2 bool branches" >:: test_r2_bool;
    "R1 result is known Bool" >:: test_r1_result_is_known_bool;
    "idempotent" >:: test_idempotent;
    "located wrappers kept" >:: test_located_wrappers_kept;
    "delay branch refused" >:: test_delay_branch_refused;
    "error body refused" >:: test_error_body_refused;
    "param body refused" >:: test_param_body_refused;
    "R1 sixth-error refused" >:: test_r1_sixth_error_refused;
    "full O3 sixth-error keeps failure" >:: test_full_o3_sixth_error_keeps_failure;
    "full O3 six-constant control" >:: test_full_o3_six_constant_control;
    "totality preserved all shapes" >:: test_totality_preserved_all_shapes;
    "six args refused" >:: test_six_args_refused;
    "eight args refused" >:: test_eight_args_refused;
    "non-constant k refused" >:: test_nonconstant_k_refused;
    "bare head refused" >:: test_bare_head_refused;
    "over-forced head refused" >:: test_overforced_head_refused;
    "composition case elision" >:: test_composition_case_elision;
    "O1 and O2 keep the shape" >:: test_o1_o2_keep_shape;
    "disabled pass keeps shape and costs" >:: test_disabled_pass_keeps_shape_and_costs;
  ]

let () = run_test_tt_main suite
