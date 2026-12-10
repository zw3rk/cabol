(** O3 lazycase regressions: Bool-case delay elision (pluc-backed).

    [Cabol_uplc.Optimize.bool_case_delay_elision] rewrites
    [(force (case C (delay A) (delay B)))] to [(case C A B)] (and the
    one-branch form [(force (case C (delay A)))] to [(case C A)])
    exactly when [C] is statically known to evaluate to a Bool (the
    PV11b static types) and every branch is a [Delay]:

    - positive: True selects the second branch, False the first, an
      error in the unselected branch stays unselected, nested sites
      elide at both levels, a beta-redex-bound Bool condition fires,
      and source locations survive on the case and the branches. Every
      positive pins the same reference-evaluator value before/after,
      pluc exit 0 before/after, and CPU/memory/witness-bytes no higher
      after (strictly lower CPU/memory: one force plus one delay CEK
      step saved per run);
    - refused: pair, list, and Constr/Data scrutinees with delay
      branches (their branches receive fields: a delayed branch applied
      to fields fails where the bare term would not), integer and
      unknown-type scrutinees, a branch that is not a [Delay], a
      [Force] not directly over the [Case], and branch counts other
      than one or two. Refused terms are physically unchanged with
      equal verdicts before/after through both the reference evaluator
      and pluc;
    - O3 integration: the full O3 pipeline elides the shape (value
      kept, pluc exit 0), O1/O2 leave it alone, and with
      [CABOL_DEBUG_UPLC_DISABLE=lazycase] the shape survives O3 with a
      strictly higher fee — the positive tests fail without the pass.

    Programs fed to pluc use only integer/bool/unit constants and
    builtin applications, rendered by the local [pluc_term] printer
    (the production pretty-printer wraps nested constants, which
    pluc 0.2.0 rejects). Skipped when pluc is not on PATH. *)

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
let delay t = U.Delay t

let eq a b = app (app (U.Builtin U.EqualsInteger) (int a)) (int b)
let boolcase c branches = U.Case (c, branches)
let forced_boolcase c branches = U.Force (boolcase c branches)
let idata n = app (U.Builtin U.IData) (int n)
let nil_data = app (U.Builtin U.MkNilData) (U.Constant U.Unit)

let mk_program term = U.mk_program ~version:(1, 1, 0) term

(* pluc-faithful rendering for exactly the shapes this suite uses. *)

let rec pluc_term = function
  | U.Var n -> U.textual_name n
  | U.Lambda (n, b) -> Printf.sprintf "(lam %s %s)" (U.textual_name n) (pluc_term b)
  | U.Apply (f, x) -> Printf.sprintf "[%s %s]" (pluc_term f) (pluc_term x)
  | U.Constant (U.Integer z) -> Printf.sprintf "(con integer %s)" (Z.to_string z)
  | U.Constant (U.Bool b) ->
      Printf.sprintf "(con bool %s)" (if b then "True" else "False")
  | U.Constant U.Unit -> "(con unit ())"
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
  | U.Constant _ -> assert_failure "pluc_term: composite constant outside this suite"

let pp_pluc_program term = Printf.sprintf "(program 1.1.0 %s)\n" (pluc_term term)

(* Run one closed term through pluc; return the exit status. *)

let pluc_exit ~label term =
  match
    Pluc.with_temp_files ~prefix:"lazycase_" (fun input _output ->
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
    Pluc.with_temp_files ~prefix:"lazycase_fee_" (fun input _output ->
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

let rec is_delay = function
  | U.Delay _ -> true
  | U.TLocated (_, t) -> is_delay t
  | _ -> false

let rec view = function U.TLocated (_, t) -> view t | t -> t

let rec has_force_case_all_delay = function
  | U.Force t -> (
      match view t with
      (* One branch is the one-branch form; two the standard form. *)
      | U.Case (_, ([ _ ] | [ _; _ ] as bs)) when List.for_all is_delay bs -> true
      | t -> has_force_case_all_delay t)
  | U.Apply (f, x) -> has_force_case_all_delay f || has_force_case_all_delay x
  | U.Lambda (_, b) -> has_force_case_all_delay b
  | U.Delay t -> has_force_case_all_delay t
  | U.Case (s, bs) ->
      has_force_case_all_delay s || List.exists has_force_case_all_delay bs
  | U.TLocated (_, t) -> has_force_case_all_delay t
  | _ -> false

let rec has_bare_branch_case = function
  | U.Case (_, bs) when List.exists (fun b -> not (is_delay b)) bs -> true
  | U.Apply (f, x) -> has_bare_branch_case f || has_bare_branch_case x
  | U.Lambda (_, b) -> has_bare_branch_case b
  | U.Force t | U.Delay t -> has_bare_branch_case t
  | U.Case (s, bs) ->
      has_bare_branch_case s || List.exists has_bare_branch_case bs
  | U.TLocated (_, t) -> has_bare_branch_case t
  | _ -> false

(* Positive tests: the rewrite fires, values agree, costs do not rise. *)

let test_true_selects_second _ =
  let term = forced_boolcase (eq 1 1) [ delay (int 0); delay (int 1) ] in
  let rw = Opt.bool_case_delay_elision term in
  assert_bool "true selects second: bare branches appear" (has_bare_branch_case rw);
  assert_bool "true selects second: shape is gone" (not (has_force_case_all_delay rw));
  assert_bool "true selects second: exact shape"
    (rw = boolcase (eq 1 1) [ int 0; int 1 ]);
  assert_same_value ~label:"true selects second" term rw;
  assert_no_flop ~label:"true selects second" term rw;
  assert_costs_no_rise ~label:"true selects second" term rw

let test_false_selects_first _ =
  let term = forced_boolcase (eq 1 2) [ delay (int 0); delay (int 1) ] in
  let rw = Opt.bool_case_delay_elision term in
  assert_bool "false selects first: exact shape"
    (rw = boolcase (eq 1 2) [ int 0; int 1 ]);
  assert_same_value ~label:"false selects first" term rw;
  assert_no_flop ~label:"false selects first" term rw;
  assert_costs_no_rise ~label:"false selects first" term rw

let test_error_branch_not_selected _ =
  (* True takes the second branch: an error in the first stays dormant. *)
  let term = forced_boolcase tru [ delay U.Error; delay (int 7) ] in
  let rw = Opt.bool_case_delay_elision term in
  assert_bool "error dormant: exact shape" (rw = boolcase tru [ U.Error; int 7 ]);
  assert_same_value ~label:"error dormant (true)" term rw;
  assert_no_flop ~label:"error dormant (true)" term rw;
  assert_costs_no_rise ~label:"error dormant (true)" term rw;
  (* False takes the first branch: the mirror image. *)
  let term = forced_boolcase fls [ delay (int 7); delay U.Error ] in
  let rw = Opt.bool_case_delay_elision term in
  assert_bool "error dormant mirror: exact shape"
    (rw = boolcase fls [ int 7; U.Error ]);
  assert_same_value ~label:"error dormant (false)" term rw;
  assert_no_flop ~label:"error dormant (false)" term rw;
  assert_costs_no_rise ~label:"error dormant (false)" term rw

let test_one_branch_false _ =
  let term = forced_boolcase fls [ delay (int 5) ] in
  let rw = Opt.bool_case_delay_elision term in
  assert_bool "one branch: exact shape" (rw = boolcase fls [ int 5 ]);
  assert_same_value ~label:"one branch (false)" term rw;
  assert_no_flop ~label:"one branch (false)" term rw;
  assert_costs_no_rise ~label:"one branch (false)" term rw

let test_one_branch_true_fails_identically _ =
  (* A one-branch case on True fails in pluc (branch 1 is missing) —
     both before (the case selects nothing to force) and after. The
     rewrite preserves the cardinality, so the failure is identical. *)
  let term = forced_boolcase tru [ delay (int 5) ] in
  let rw = Opt.bool_case_delay_elision term in
  assert_bool "one branch true: rewrite still fires" (rw = boolcase tru [ int 5 ]);
  assert_same_value ~label:"one branch (true)" term rw;
  assert_no_flip ~label:"one branch (true)" term rw

let test_nested_both_levels _ =
  let inner = forced_boolcase fls [ delay (int 1); delay (int 2) ] in
  let term = forced_boolcase tru [ delay (int 0); delay inner ] in
  let rw = Opt.bool_case_delay_elision term in
  assert_bool "nested: exact shape"
    (rw = boolcase tru [ int 0; boolcase fls [ int 1; int 2 ] ]);
  assert_bool "nested: no elidable shape remains" (not (has_force_case_all_delay rw));
  assert_same_value ~label:"nested" term rw;
  assert_no_flop ~label:"nested" term rw;
  assert_costs_no_rise ~label:"nested" term rw

let test_beta_bound_condition _ =
  (* The PV11b environment: [c] is bound by a beta redex to a
     known-Bool expression, so the force-case inside fires. *)
  let body = forced_boolcase (var "c") [ delay (int 0); delay (int 1) ] in
  let term = app (lam "c" body) (eq 5 5) in
  let rw = Opt.bool_case_delay_elision term in
  assert_bool "beta-bound: bare branches appear" (has_bare_branch_case rw);
  assert_bool "beta-bound: shape is gone" (not (has_force_case_all_delay rw));
  assert_same_value ~label:"beta-bound" term rw;
  assert_no_flop ~label:"beta-bound" term rw;
  assert_costs_no_rise ~label:"beta-bound" term rw

let test_idempotent_under_beta_rewrite _ =
  (* Reviewer round-1 finding: rewriting the beta argument can expose
     the Bool type the body needs. Here ARG = [force (case True (delay
     False) (delay True))] is opaque to [typeof_env] (a force over a
     case), while its rewritten form [(case True False True)] is a
     known Bool — so the body site [(force (case c ...))] must fire in
     the SAME application, and a second pass is a physical no-op.
     Input mirrors the reviewer's
     semantics/idempotence.before.uplc, which evaluates to integer 1
     throughout. *)
  let arg = forced_boolcase tru [ delay fls; delay tru ] in
  let body = forced_boolcase (var "c") [ delay (int 0); delay (int 1) ] in
  let term = app (lam "c" body) arg in
  let once = Opt.bool_case_delay_elision term in
  assert_bool "idempotence: one pass removes both sites"
    (not (has_force_case_all_delay once));
  let twice = Opt.bool_case_delay_elision once in
  assert_bool "idempotence: second pass is a no-op" (twice == once);
  assert_same_value ~label:"idempotence" term once;
  assert_no_flop ~label:"idempotence" term once;
  assert_costs_no_rise ~label:"idempotence" term once

let probe_loc tag c0 c1 : Cabol_common.Ast.loc =
  {
    Cabol_common.Ast.filename = tag;
    line_start = 1;
    line_end = 1;
    col_start = c0;
    col_end = c1;
  }

let test_located_wrappers_kept _ =
  (* Every removed wrapper keeps its location: the outer force's on
     the case, each delay's on its unwrapped branch. *)
  let lf = probe_loc "force" 0 1 in
  let lc = probe_loc "case" 2 3 in
  let ld1 = probe_loc "delay1" 4 5 in
  let li2 = probe_loc "inner2" 6 7 in
  (* The outer force's location wins on the rebuilt case. *)
  let term =
    U.TLocated
      ( lf,
        U.Force
          (boolcase tru [ U.TLocated (ld1, delay (int 0)); delay (U.TLocated (li2, int 1)) ]) )
  in
  let rw = Opt.bool_case_delay_elision term in
  assert_bool "located outer: exact shape"
    (rw
    = U.TLocated
        (lf, boolcase tru [ U.TLocated (ld1, int 0); U.TLocated (li2, int 1) ]));
  assert_same_value ~label:"located outer" term rw;
  assert_no_flop ~label:"located outer" term rw;
  (* With no location on the force, the one between the force and the
     case is kept instead. *)
  let term =
    U.Force
      (U.TLocated
         (lc, boolcase tru [ delay (int 0); delay (U.TLocated (li2, int 1)) ]))
  in
  let rw = Opt.bool_case_delay_elision term in
  assert_bool "located inner: exact shape"
    (rw = U.TLocated (lc, boolcase tru [ int 0; U.TLocated (li2, int 1) ]));
  assert_same_value ~label:"located inner" term rw;
  assert_no_flop ~label:"located inner" term rw

(* Refused shapes: physically unchanged, equal verdicts both sides. *)

let assert_refused ~label term =
  let rw = Opt.bool_case_delay_elision term in
  assert_bool (label ^ ": must not rewrite") (rw == term);
  assert_same_value ~label term rw

let test_pair_scrutinee_refused _ =
  (* A pair case applies its branch to (fst, snd): forcing the delay
     fails, while the bare lambda would succeed — the unsound flip, so
     the pass must refuse. *)
  let pair = app (app (U.Builtin U.MkPairData) (idata 3)) (idata 4) in
  let branch = delay (lam "a" (lam "b" (int 0))) in
  let term = forced_boolcase pair [ branch ] in
  assert_refused ~label:"pair scrutinee" term;
  assert_no_flip ~label:"pair scrutinee" term (Opt.bool_case_delay_elision term)

let test_list_scrutinee_refused _ =
  (* A nonempty list case applies its first branch to (head, tail): a
     delayed branch applied to two values fails. *)
  let lst = app (app (force1 U.MkCons) (idata 1)) nil_data in
  let term = forced_boolcase lst [ delay (int 0); delay (int 1) ] in
  assert_refused ~label:"list scrutinee" term;
  assert_no_flip ~label:"list scrutinee" term (Opt.bool_case_delay_elision term)

let test_constr_data_scrutinee_refused _ =
  (* Constr payloads are Data to the static judgement: chooseData
     hands fields to its branches, so a delayed branch must stay. *)
  let constr = app (app (U.Builtin U.ConstrData) (int 1)) nil_data in
  let term = forced_boolcase constr [ delay (int 0); delay (int 1) ] in
  assert_refused ~label:"constr/data scrutinee" term;
  assert_no_flip ~label:"constr/data scrutinee" term (Opt.bool_case_delay_elision term)

let test_integer_scrutinee_refused _ =
  (* An integer case applies no arguments either, but the rule is
     conservative: only a known Bool fires. The value is kept (index
     1 selects the second branch on both sides). *)
  let term = forced_boolcase (int 1) [ delay (int 0); delay (int 1) ] in
  assert_refused ~label:"integer scrutinee" term;
  assert_no_flop ~label:"integer scrutinee" term (Opt.bool_case_delay_elision term)

let test_unknown_scrutinee_refused _ =
  (* [x] is bound to [Error] (unknown type), so the condition is not a
     known Bool. Both sides fail identically. *)
  let body = forced_boolcase (var "x") [ delay (int 0); delay (int 1) ] in
  let term = app (lam "x" body) U.Error in
  assert_refused ~label:"unknown scrutinee" term;
  assert_no_flip ~label:"unknown scrutinee" term (Opt.bool_case_delay_elision term)

let test_nondelay_branch_refused _ =
  let term = forced_boolcase tru [ int 0; delay (int 1) ] in
  assert_refused ~label:"bare branch" term;
  assert_no_flop ~label:"bare branch" term (Opt.bool_case_delay_elision term)

let test_force_not_direct_refused _ =
  (* The force sits over a delay, not directly over the case; the
     inner case (integer scrutinee) is refused on its own. *)
  let inner = boolcase (int 3) [ delay (int 0) ] in
  let term = U.Force (U.Delay inner) in
  let rw = Opt.bool_case_delay_elision term in
  assert_bool "force over delay: must not rewrite" (rw == term);
  assert_same_value ~label:"force over delay" term rw;
  assert_no_flip ~label:"force over delay" term rw

let test_wrong_branch_count_refused _ =
  let three = forced_boolcase tru [ delay (int 0); delay (int 1); delay (int 2) ] in
  let rw3 = Opt.bool_case_delay_elision three in
  assert_bool "three branches: must not rewrite" (rw3 == three);
  assert_same_value ~label:"three branches" three rw3;
  assert_no_flip ~label:"three branches" three rw3;
  let zero = forced_boolcase tru [] in
  let rw0 = Opt.bool_case_delay_elision zero in
  assert_bool "zero branches: must not rewrite" (rw0 == zero);
  assert_same_value ~label:"zero branches" zero rw0;
  assert_no_flip ~label:"zero branches" zero rw0

(* O3 integration: level gating and the disable control. *)

let o3 term = Opt.optimize_at_level Cabol_common.Optimization_level.O3 term

let o1 term = Opt.optimize_at_level Cabol_common.Optimization_level.O1 term

let o2 term = Opt.optimize_at_level Cabol_common.Optimization_level.O2 term

(** The lazycase-disabled side runs in a forked child (like the CPS
    shrink differential): the child sets [CABOL_DEBUG_UPLC_DISABLE] in
    its own environment and marshals the O3 output back, so this
    process's environment — which OUnit requires to stay unchanged —
    is never touched. The debug gate reads the environment
    dynamically, so the child observes the setting. *)
let o3_disabled term =
  let rd, wr = Unix.pipe () in
  match Unix.fork () with
  | 0 ->
      Unix.close rd;
      Unix.putenv "CABOL_DEBUG_UPLC_DISABLE" "lazycase";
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

let test_o3_end_to_end_elides _ =
  let term = forced_boolcase (eq 1 1) [ delay (int 0); delay (int 1) ] in
  let rw = o3 term in
  assert_bool "O3: shape is gone" (not (has_force_case_all_delay rw));
  assert_bool "O3: bare case remains" (has_bare_branch_case rw);
  assert_same_value ~label:"O3 end to end" term rw;
  assert_no_flop ~label:"O3 end to end" term rw;
  assert_costs_no_rise ~label:"O3 end to end" term rw

let test_o1_o2_keep_shape _ =
  let term = forced_boolcase (eq 1 1) [ delay (int 0); delay (int 1) ] in
  assert_bool "O1: shape stays" (has_force_case_all_delay (o1 term));
  assert_same_value ~label:"O1 keeps shape" term (o1 term);
  assert_bool "O2: shape stays" (has_force_case_all_delay (o2 term));
  assert_same_value ~label:"O2 keeps shape" term (o2 term)

let fee_of_costs (cpu, mem, bytes) =
  float_of_int bytes *. 44.0 +. float_of_int mem *. 0.0577
  +. float_of_int cpu *. 0.0000721

let test_disabled_pass_keeps_shape_and_costs _ =
  (* Without the pass the positive tests fail: the shape survives O3
     and the fee is strictly higher (one force plus one delay node and
     step each). *)
  let term = forced_boolcase (eq 1 1) [ delay (int 0); delay (int 1) ] in
  let enabled = o3 term in
  let disabled = o3_disabled term in
  assert_bool "disabled: shape survives O3" (has_force_case_all_delay disabled);
  assert_bool "enabled: shape is gone" (not (has_force_case_all_delay enabled));
  assert_same_value ~label:"disabled vs enabled" disabled enabled;
  assert_no_flop ~label:"disabled vs enabled" disabled enabled;
  let fee_disabled = fee_of_costs (costs_of_term ~label:"disabled" disabled) in
  let fee_enabled = fee_of_costs (costs_of_term ~label:"enabled" enabled) in
  assert_bool
    (Printf.sprintf "disabled fee must exceed enabled: %.4f vs %.4f" fee_disabled
       fee_enabled)
    (fee_enabled < fee_disabled)

let suite =
  "lazycase bool-case delay elision" >::: [
    "true selects second" >:: test_true_selects_second;
    "false selects first" >:: test_false_selects_first;
    "error branch not selected" >:: test_error_branch_not_selected;
    "one branch false" >:: test_one_branch_false;
    "one branch true fails identically" >:: test_one_branch_true_fails_identically;
    "nested both levels" >:: test_nested_both_levels;
    "beta-bound condition" >:: test_beta_bound_condition;
    "idempotent under beta rewrite" >:: test_idempotent_under_beta_rewrite;
    "located wrappers kept" >:: test_located_wrappers_kept;
    "pair scrutinee refused" >:: test_pair_scrutinee_refused;
    "list scrutinee refused" >:: test_list_scrutinee_refused;
    "constr/data scrutinee refused" >:: test_constr_data_scrutinee_refused;
    "integer scrutinee refused" >:: test_integer_scrutinee_refused;
    "unknown scrutinee refused" >:: test_unknown_scrutinee_refused;
    "bare branch refused" >:: test_nondelay_branch_refused;
    "force not directly over case refused" >:: test_force_not_direct_refused;
    "wrong branch count refused" >:: test_wrong_branch_count_refused;
    "O3 end to end elides" >:: test_o3_end_to_end_elides;
    "O1 and O2 keep the shape" >:: test_o1_o2_keep_shape;
    "disabled pass keeps shape and costs" >:: test_disabled_pass_keeps_shape_and_costs;
  ]

let () = run_test_tt_main suite
