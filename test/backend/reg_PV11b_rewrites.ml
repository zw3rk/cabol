(** PV11b rewrite regressions (pluc-backed, not only the reference
    evaluator).

    The O3-only rewrites in [Cabol_uplc.Optimize] ([pair_proj_to_case],
    [nulltest_to_list_case], plus the type-judgement extension of the
    [ifthenelse_to_case] guard) must preserve every program's verdict:

    - positive: the rewrite fires (the builtin disappears, a [Case]
      appears), the reference evaluator returns the same value before
      and after, and pluc exits 0 before and after;
    - negative: no rewrite for an unknown-type variable, a shadowed
      binding, a bare lambda parameter, a known non-pair/non-list
      scrutinee, wrong force counts, a non-variable list scrutinee, or
      a wrong branch count; equal failures before/after (empty list,
      wrong types) are checked through pluc and the reference
      evaluator.

    Programs fed to pluc use only integer/unit constants and builtin
    applications: the production pretty-printer wraps nested constants
    ([(con (pair integer integer) ((con integer 3), (con integer
    4)))]) which pluc 0.2.0 rejects (it wants bare [(3, 4)] literals).
    Skipped when pluc is not on PATH. *)

open OUnit2
open Cabol_backend

module U = Cabol_uplc.Uplc_ast
module Opt = Cabol_uplc.Optimize
module Pluc = Cabol_backend.Pluc_process

let pluc_on_path () = Sys.command "command -v pluc >/dev/null 2>&1" = 0

let pp_closed_program term =
  Format.asprintf "%a@." Cabol_uplc.Uplc_pp.pp_program
    (U.mk_program ~version:(1, 1, 0) term)

let pluc_exit ~label term args =
  match
    Pluc.with_temp_files ~prefix:"pv11b_rw_" (fun input _output ->
        match Pluc.try_write_text input (pp_closed_program term) with
        | Error message -> Error message
        | Ok () -> (
            let argv =
              Array.of_list
                ("pluc" :: "--costs-stdout" :: input
                :: List.concat_map (fun a -> [ "--arg"; a ]) args)
            in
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

let mk_program term = U.mk_program ~version:(1, 1, 0) term

let rec has_case = function
  | U.Case _ -> true
  | U.Apply (f, x) -> has_case f || has_case x
  | U.Force t | U.Delay t -> has_case t
  | U.Lambda (_, b) -> has_case b
  | U.TLocated (_, t) -> has_case t
  | _ -> false

let rec has_builtin b = function
  | U.Builtin b' -> b = b'
  | U.Apply (f, x) -> has_builtin b f || has_builtin b x
  | U.Force t | U.Delay t -> has_builtin b t
  | U.Lambda (_, body) -> has_builtin b body
  | U.Case (s, bs) -> has_builtin b s || List.exists (has_builtin b) bs
  | U.TLocated (_, t) -> has_builtin b t
  | _ -> false

let rec count_builtin b = function
  | U.Builtin b' -> if b = b' then 1 else 0
  | U.Apply (f, x) -> count_builtin b f + count_builtin b x
  | U.Force t | U.Delay t -> count_builtin b t
  | U.Lambda (_, body) -> count_builtin b body
  | U.Case (s, bs) ->
      count_builtin b s + List.fold_left ( + ) 0 (List.map (count_builtin b) bs)
  | U.TLocated (_, t) -> count_builtin b t
  | _ -> 0

(** pluc must fail both before and after the rewrite: a failure
    turning into a success would be the unsound flip. *)
let assert_no_flip ~label before after args =
  if pluc_on_path () then (
    let rc_before = pluc_exit ~label:(label ^ " before") before args in
    let rc_after = pluc_exit ~label:(label ^ " after") after args in
    assert_bool
      (Printf.sprintf "%s: pluc must fail before (rc=%d)" label rc_before)
      (rc_before <> 0);
    assert_bool
      (Printf.sprintf "%s: pluc must still fail after (rc=%d)" label rc_after)
      (rc_after <> 0))
  else skip_if true "pluc not on PATH"

(** pluc must succeed both before and after: the rewrite keeps the
    accept. *)
let assert_no_flop ~label before after args =
  if pluc_on_path () then (
    let rc_before = pluc_exit ~label:(label ^ " before") before args in
    let rc_after = pluc_exit ~label:(label ^ " after") after args in
    assert_equal ~msg:(label ^ ": pluc rc before") 0 rc_before;
    assert_equal ~msg:(label ^ ": pluc rc after") 0 rc_after)
  else skip_if true "pluc not on PATH"

(** Same verdict and, for constants, the same value. Thunk and
    closure results (delays, lambdas) only promise the same verdict —
    their environments are an evaluator detail, and pluc's exit code
    (checked alongside wherever evaluation matters) pins the accept. *)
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

let assert_fails ~label term =
  match Eval_reference.run (mk_program term) with
  | Eval_reference.Failure _ -> ()
  | other ->
      assert_failure
        (Printf.sprintf "%s: expected Failure; got %s" label
           (Eval_reference.string_of_outcome other))

(* Term builders (all pluc-parseable through the production printer). *)

let int n = U.Constant (U.Integer (Z.of_int n))
let force1 b = U.Force (U.Builtin b)
let force2 b = U.Force (U.Force (U.Builtin b))
let app head arg = U.Apply (head, arg)
let var s = U.Var (U.Name (s, 0))
let lam s body = U.Lambda (U.Name (s, 0), body)

let idata n = app (U.Builtin U.IData) (int n)
let pair_of a b = app (app (U.Builtin U.MkPairData) a) b
let fst_of t = app (force2 U.FstPair) t
let snd_of t = app (force2 U.SndPair) t
let null_of t = app (force1 U.NullList) t
let head_of t = app (force1 U.HeadList) t
let tail_of t = app (force1 U.TailList) t
(* [MkNilData] is monomorphic: a bare head, no force. (An over-forced
   head fails in pluc and the judgement stays unknown — this exact
   mistake in an early draft of these fixtures caught both.) *)
let nil_data = app (U.Builtin U.MkNilData) (U.Constant U.Unit)
let cons h t = app (app (force1 U.MkCons) h) t
let ite cond t e = app (app (app (force1 U.IfThenElse) cond) t) e

(* Pair positives: projections of a known pair through a beta redex. *)

let test_pair_fst _ =
  let term = app (lam "p" (fst_of (var "p"))) (pair_of (idata 3) (idata 4)) in
  let rw = Opt.pair_proj_to_case term in
  assert_bool "fstPair rewrites to case" (has_case rw);
  assert_bool "fstPair builtin is gone" (not (has_builtin U.FstPair rw));
  assert_same_value ~label:"fstPair" term rw;
  assert_no_flop ~label:"fstPair" term rw []

let test_pair_snd _ =
  let term = app (lam "p" (snd_of (var "p"))) (pair_of (idata 3) (idata 4)) in
  let rw = Opt.pair_proj_to_case term in
  assert_bool "sndPair rewrites to case" (has_case rw);
  assert_bool "sndPair builtin is gone" (not (has_builtin U.SndPair rw));
  assert_same_value ~label:"sndPair" term rw;
  assert_no_flop ~label:"sndPair" term rw []

(* Pair negatives: unknown, shadowed, parameter, wrong type, forces. *)

let test_pair_unknown_variable _ =
  let term = fst_of (var "q") in
  let rw = Opt.pair_proj_to_case term in
  assert_bool "unknown variable: no case may appear" (not (has_case rw));
  assert_bool "unknown variable: builtin stays" (has_builtin U.FstPair rw)

let test_pair_lambda_parameter _ =
  let term = lam "p" (fst_of (var "p")) in
  let rw = Opt.pair_proj_to_case term in
  assert_bool "bare parameter: no case may appear" (not (has_case rw))

let test_pair_shadowed_binding _ =
  let term =
    app
      (lam "p" (lam "p" (fst_of (var "p"))))
      (pair_of (idata 3) (idata 4))
  in
  let rw = Opt.pair_proj_to_case term in
  assert_bool "shadowed binding: no case may appear" (not (has_case rw))

let test_pair_known_non_pair _ =
  (* [fstPair] on a known Integer: the case would succeed where the
     builtin fails. No rewrite, and the failure is kept. *)
  let term = app (lam "i" (fst_of (var "i"))) (int 5) in
  let rw = Opt.pair_proj_to_case term in
  assert_bool "integer scrutinee: no case may appear" (not (has_case rw));
  assert_fails ~label:"integer scrutinee: original fails" term;
  assert_fails ~label:"integer scrutinee: rewritten fails" rw;
  assert_no_flip ~label:"integer scrutinee" term rw []

let test_pair_force_counts _ =
  let pair = pair_of (idata 3) (idata 4) in
  let bare = app (lam "p" (app (U.Builtin U.FstPair) (var "p"))) pair in
  let bare_rw = Opt.pair_proj_to_case bare in
  assert_bool "bare fstPair head: no case may appear" (not (has_case bare_rw));
  assert_no_flip ~label:"bare fstPair head" bare bare_rw [];
  let over =
    app
      (lam "p" (app (U.Force (force2 U.FstPair)) (var "p")))
      pair
  in
  let over_rw = Opt.pair_proj_to_case over in
  assert_bool "thrice-forced head: no case may appear"
    (not (has_case over_rw));
  assert_no_flip ~label:"thrice-forced fstPair head" over over_rw []

let probe_loc : Cabol_common.Ast.loc =
  {
    Cabol_common.Ast.filename = "probe";
    line_start = 1;
    line_end = 1;
    col_start = 0;
    col_end = 1;
  }

let test_pair_located _ =
  (* Wrappers are transparent to the guard and the outer location is
     kept on the rebuilt node. *)
  let pair =
    U.TLocated (probe_loc, pair_of (idata 3) (idata 4))
  in
  let term = app (lam "p" (fst_of (var "p"))) pair in
  let rw = Opt.pair_proj_to_case term in
  assert_bool "located pair scrutinee rewrites" (has_case rw);
  assert_bool "fstPair builtin is gone" (not (has_builtin U.FstPair rw));
  (match rw with
  | U.Apply (U.Lambda _, U.TLocated _) -> ()
  | _ ->
      assert_failure "located pair: redex shape with outer location kept");
  assert_same_value ~label:"located pair" term rw;
  assert_no_flop ~label:"located pair" term rw []

(* List positives: nullList-test on a known-list variable. *)

(* Integer elements would mismatch pluc's runtime element check
   ([mkCons] on a [List Data] nil): the list holds [Data] built with
   [iData], so every cons is well-typed at runtime. *)
let cons2 = cons (idata 10) (cons (idata 20) nil_data)

let list_fixture arg nonempty_body empty_branch =
  let null_app = null_of (var "xs") in
  let body = U.Force (U.Case (null_app, [ nonempty_body; empty_branch ])) in
  app (lam "xs" body) arg

let test_list_nonempty _ =
  (* Two uses of [xs] ([nullList] plus [headList]) with a non-total
     argument: the shape beta leaves behind in real output. *)
  let term =
    list_fixture (tail_of cons2)
      (U.Delay (head_of (var "xs")))
      (U.Delay (head_of (U.Constant (U.List (U.TyInteger, [])))))
  in
  let rw = Opt.nulltest_to_list_case term in
  assert_bool "nullList test rewrites to a list case" (has_case rw);
  assert_bool "nullList builtin is gone" (not (has_builtin U.NullList rw));
  (* Exactly one [headList] stays: the failing read in the untouched
     empty branch. The [headList xs] read in the nonempty branch is
     replaced by the cons binder. *)
  assert_equal ~msg:"only the empty-branch headList stays" 1
    (count_builtin U.HeadList rw);
  assert_same_value ~label:"list nonempty" term rw;
  assert_no_flop ~label:"list nonempty" term rw []

let test_list_empty_still_fails _ =
  let term =
    list_fixture nil_data
      (U.Delay (head_of (var "xs")))
      (U.Delay (head_of (U.Constant (U.List (U.TyInteger, [])))))
  in
  let rw = Opt.nulltest_to_list_case term in
  assert_bool "empty list: still rewrites (same branch taken)" (has_case rw);
  assert_fails ~label:"empty list: original fails" term;
  assert_fails ~label:"empty list: rewritten still fails" rw;
  assert_no_flip ~label:"empty list" term rw []

(* List negatives. *)

let test_list_unknown_variable _ =
  let term =
    U.Case
      ( null_of (var "q"),
        [ U.Delay (head_of (var "q")); U.Delay (int 0) ] )
  in
  let rw = Opt.nulltest_to_list_case term in
  (* The rewrite removes the [nullList] scrutinee: keeping it proves
     nothing fired (the [Case] node itself predates the rewrite). *)
  assert_bool "unknown variable: nullList stays" (has_builtin U.NullList rw)

let test_list_shadowed_read_kept _ =
  (* The rewrite fires ([xs] is a known list) but the [headList] read
     under the rebinding inner [xs] still refers to the inner binder
     and must be kept: both sides fail it identically. *)
  let shadowed =
    app (lam "xs" (head_of (var "xs"))) (int 99)
  in
  let term =
    list_fixture (tail_of cons2) (U.Delay shadowed)
      (U.Delay (int 0))
  in
  let rw = Opt.nulltest_to_list_case term in
  assert_bool "outer nullList test rewrites" (has_case rw);
  assert_bool "shadowed headList read is kept" (has_builtin U.HeadList rw);
  assert_fails ~label:"shadowed read: original fails" term;
  assert_fails ~label:"shadowed read: rewritten still fails" rw;
  assert_no_flip ~label:"shadowed read" term rw []

let test_list_nonvariable_scrutinee _ =
  let term =
    U.Case
      ( null_of (tail_of cons2),
        [ U.Delay (head_of (tail_of cons2)); U.Delay (int 0) ] )
  in
  let rw = Opt.nulltest_to_list_case term in
  assert_bool "non-variable scrutinee: nullList stays"
    (has_builtin U.NullList rw);
  assert_same_value ~label:"non-variable scrutinee" term rw;
  assert_no_flop ~label:"non-variable scrutinee" term rw []

let test_list_branch_counts _ =
  let one =
    U.Case (null_of (var "xs"), [ U.Delay (head_of (var "xs")) ])
  in
  let one_rw = Opt.nulltest_to_list_case one in
  assert_bool "1 branch: nullList stays" (has_builtin U.NullList one_rw);
  let three =
    U.Case
      ( null_of (var "xs"),
        [ U.Delay (head_of (var "xs")); U.Delay (int 0); U.Delay (int 1) ]
      )
  in
  let three_rw = Opt.nulltest_to_list_case three in
  assert_bool "3 branches: nullList stays" (has_builtin U.NullList three_rw)

(* ifThenElse guard extension: beta-bound Bool conditions. *)

let test_ite_beta_bool_condition _ =
  let cond =
    app
      (app (U.Builtin U.LessThanInteger) (int 1))
      (int 2)
  in
  let term =
    app
      (lam "c" (ite (var "c") (U.Delay (int 1)) (U.Delay (int 2))))
      cond
  in
  let rw = Opt.ifthenelse_to_case term in
  assert_bool "beta-bound Bool condition rewrites" (has_case rw);
  assert_same_value ~label:"beta-bound condition" term rw;
  assert_no_flop ~label:"beta-bound condition" term rw [];
  let dark =
    app
      (lam "c" (ite (var "c") (U.Delay (int 1)) (U.Delay (int 2))))
      (var "free")
  in
  let dark_rw = Opt.ifthenelse_to_case dark in
  assert_bool "unknown-bound condition stays dark" (not (has_case dark_rw));
  let shadowed =
    app
      (lam "c" (lam "c" (ite (var "c") (U.Delay (int 1)) (U.Delay (int 2)))))
      cond
  in
  let shadowed_rw = Opt.ifthenelse_to_case shadowed in
  assert_bool "shadowed condition stays dark" (not (has_case shadowed_rw))

(* End to end: the realistic surviving-redex shape through O3; lower
   levels stay case-free. *)

let o3_fixture =
  app
    (lam "xs"
       (U.Force
          (ite (null_of (var "xs"))
             (U.Delay (int 0))
             (U.Delay (head_of (var "xs"))))))
    (tail_of cons2)

let test_o3_end_to_end _ =
  let open Cabol_common.Optimization_level in
  let o3 = Opt.optimize_at_level O3 o3_fixture in
  assert_bool "O3 produces a case" (has_case o3);
  assert_bool "O3 drops nullList" (not (has_builtin U.NullList o3));
  assert_bool "O3 drops headList-on-xs" (not (has_builtin U.HeadList o3));
  assert_same_value ~label:"O3 end to end" o3_fixture o3;
  if pluc_on_path () then (
    assert_no_flop ~label:"O3 end to end" o3_fixture o3 [])
  else skip_if true "pluc not on PATH";
  List.iter
    (fun level ->
      let out = Opt.optimize_at_level level o3_fixture in
      assert_bool
        (Printf.sprintf "%s stays case-free"
           (Cabol_common.Optimization_level.to_string level))
        (not (has_case out)))
    [ O0; O1; O2 ]

let suite =
  "pv11b pair and list case rewrites" >::: [
    "fstPair on a known pair becomes a case" >:: test_pair_fst;
    "sndPair on a known pair becomes a case" >:: test_pair_snd;
    "fstPair on an unknown variable stays" >:: test_pair_unknown_variable;
    "fstPair on a bare lambda parameter stays" >:: test_pair_lambda_parameter;
    "fstPair under a shadowed binding stays" >:: test_pair_shadowed_binding;
    "fstPair on a known integer stays and still fails"
    >:: test_pair_known_non_pair;
    "fstPair with wrong force counts stays and still fails"
    >:: test_pair_force_counts;
    "located scrutinees rewrite through wrappers" >:: test_pair_located;
    "nullList test on a known list becomes a list case"
    >:: test_list_nonempty;
    "empty list keeps its failure through the list case"
    >:: test_list_empty_still_fails;
    "nullList test on an unknown variable stays"
    >:: test_list_unknown_variable;
    "shadowed reads survive the list case and still fail"
    >:: test_list_shadowed_read_kept;
    "nullList test on a non-variable stays" >:: test_list_nonvariable_scrutinee;
    "nullList tests with 1 or 3 branches stay" >:: test_list_branch_counts;
    "beta-bound Bool conditions rewrite, unknown and shadowed stay dark"
    >:: test_ite_beta_bool_condition;
    "O3 end to end rewrites; O0-O2 stay case-free" >:: test_o3_end_to_end;
  ]

let () = run_test_tt_main suite
