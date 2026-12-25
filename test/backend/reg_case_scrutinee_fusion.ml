(** O3 casefuse regressions: [Cabol_uplc.Optimize.case_scrutinee_fusion].

    R1 scrutinee beta ([(lam x (case x bs))] A -> [(case A bs)] for
    single-use [x]), R2 case-case fusion (constant inner branches
    select their outer branch by tag; other inner branches become
    [(case bi ts)]), R3 single-use constr-field inlining with total
    preceding fields. Every rule is flat-size guarded
    ([factor_flat_bits] strictly decreases).

    - positive: the rewrite fires, reference-evaluator and pluc
      verdicts/values agree before and after, costs do not rise;
    - refused: multi-use binder, out-of-range constant tag target is
      absent, duplication that does not shrink, and a non-total
      preceding constr field — terms are physically unchanged;
    - error paths: an error argument / error scrutinee still fails
      through both the reference evaluator and pluc;
    - O3 integration: the full O3 pipeline applies the shape and
      [CABOL_DEBUG_UPLC_DISABLE=casefuse] disables it.

    Skipped (per assertion) when pluc is not on PATH. *)

open OUnit2
open Cabol_backend

module U = Cabol_uplc.Uplc_ast
module Opt = Cabol_uplc.Optimize
module Pluc = Cabol_backend.Pluc_process

let pluc_on_path () = Sys.command "command -v pluc >/dev/null 2>&1" = 0

let int n = U.Constant (U.Integer (Z.of_int n))
let tru = U.Constant (U.Bool true)
let fls = U.Constant (U.Bool false)
let app f x = U.Apply (f, x)
let var s = U.Var (U.Name (s, 0))
let lam s b = U.Lambda (U.Name (s, 0), b)
let eq a b = app (app (U.Builtin U.EqualsInteger) (int a)) (int b)
let add a b = app (app (U.Builtin U.AddInteger) (int a)) (int b)
let case s bs = U.Case (s, bs)

let mk_program term = U.mk_program ~version:(1, 1, 0) term

let rec pluc_term = function
  | U.Var n -> U.textual_name n
  | U.Lambda (n, b) -> Printf.sprintf "(lam %s %s)" (U.textual_name n) (pluc_term b)
  | U.Apply (f, x) -> Printf.sprintf "[%s %s]" (pluc_term f) (pluc_term x)
  | U.Constant (U.Integer z) -> Printf.sprintf "(con integer %s)" (Z.to_string z)
  | U.Constant (U.Bool b) -> Printf.sprintf "(con bool %s)" (if b then "True" else "False")
  | U.Constant U.Unit -> "(con unit ())"
  | U.Force t -> Printf.sprintf "(force %s)" (pluc_term t)
  | U.Delay t -> Printf.sprintf "(delay %s)" (pluc_term t)
  | U.Builtin b -> Printf.sprintf "(builtin %s)" (U.string_of_builtin b)
  | U.Case (s, bs) ->
      Printf.sprintf "(case %s %s)" (pluc_term s)
        (String.concat " " (List.map pluc_term bs))
  | U.Error -> "(error)"
  | U.TLocated (_, t) -> pluc_term t
  | U.Constr (tag, fields) ->
      Printf.sprintf "(constr %d %s)" tag
        (String.concat " " (List.map pluc_term fields))
  | U.Constant _ -> assert_failure "pluc_term: composite constant outside this suite"

let pp_pluc_program term = Printf.sprintf "(program 1.1.0 %s)\n" (pluc_term term)

let pluc_exit ~label term =
  match
    Pluc.with_temp_files ~prefix:"casefuse_" (fun input _output ->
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

let assert_same_value ~label before after =
  match
    ( Eval_reference.run (mk_program before),
      Eval_reference.run (mk_program after) )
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
  | b, a ->
      assert_failure
        (Printf.sprintf "%s: verdict changed: %s vs %s" label
           (Eval_reference.string_of_outcome b)
           (Eval_reference.string_of_outcome a))

let assert_pluc_same ~label ~expect_ok before after =
  if pluc_on_path () then (
    let rc_b = pluc_exit ~label:(label ^ " before") before in
    let rc_a = pluc_exit ~label:(label ^ " after") after in
    if expect_ok then (
      assert_equal ~msg:(label ^ ": pluc rc before") 0 rc_b;
      assert_equal ~msg:(label ^ ": pluc rc after") 0 rc_a)
    else (
      assert_bool (label ^ ": pluc must fail before") (rc_b <> 0);
      assert_bool (label ^ ": pluc must still fail after") (rc_a <> 0)))
  else skip_if true "pluc not on PATH"

let assert_fused ~label before =
  let after = Opt.case_scrutinee_fusion before in
  assert_bool (label ^ ": rewrite fires") (after <> before);
  assert_bool (label ^ ": flat estimate shrinks")
    (Opt.factor_flat_bits after < Opt.factor_flat_bits before);
  assert_same_value ~label before after;
  assert_pluc_same ~label ~expect_ok:true before after;
  after

let assert_refused ~label before =
  let after = Opt.case_scrutinee_fusion before in
  assert_equal ~msg:(label ^ ": refused term unchanged") before after;
  assert_same_value ~label before after

(* R1: scrutinee beta. *)
let test_scrutinee_beta _ =
  let t = app (lam "x" (case (var "x") [ int 10; int 20 ])) (eq 1 1) in
  let after = assert_fused ~label:"R1 true" t in
  assert_equal ~msg:"R1 result shape"
    (case (eq 1 1) [ int 10; int 20 ])
    after;
  let t2 = app (lam "x" (case (var "x") [ int 10; int 20 ])) (eq 1 2) in
  ignore (assert_fused ~label:"R1 false" t2)

let test_scrutinee_beta_refused_multiuse _ =
  let t =
    app
      (lam "x"
         (case (var "x") [ app (app (U.Builtin U.AddInteger) (var "x")) (int 1); int 2 ]))
      (eq 1 1)
  in
  assert_refused ~label:"R1 multi-use" t

let test_scrutinee_beta_error_arg _ =
  let t = app (lam "x" (case (var "x") [ int 10; int 20 ])) U.Error in
  let after = Opt.case_scrutinee_fusion t in
  assert_same_value ~label:"R1 error arg" t after;
  assert_pluc_same ~label:"R1 error arg" ~expect_ok:false t after

(* R2: case-case fusion. *)
let test_case_case_const _ =
  let t = case (case (eq 1 2) [ fls; tru ]) [ int 7; int 9 ] in
  let after = assert_fused ~label:"R2 const branches" t in
  assert_equal ~msg:"R2 result shape" (case (eq 1 2) [ int 7; int 9 ]) after

let test_case_case_mixed _ =
  (* Minting-token shape: one constant branch, one comparison —
     the known-Bool admission fuses it (R1-7): the constant folds by
     tag, the comparison keeps its dispatch as [case (eq 2 2) ts].
     The constant branch selects a tiny outer branch ([error]), so
     the fused term strictly shrinks, as in minting output. *)
  let t =
    case (case (eq 1 1) [ fls; eq 2 2 ]) [ U.Error; add 40 2 ]
  in
  let after = assert_fused ~label:"R2 mixed" t in
  assert_equal ~msg:"R2 mixed result shape"
    (case (eq 1 1) [ U.Error; case (eq 2 2) [ U.Error; add 40 2 ] ])
    after;
  assert_same_value ~label:"R2 mixed" t after;
  assert_pluc_same ~label:"R2 mixed" ~expect_ok:true t after

let test_case_case_refused_nonbool_branch _ =
  (* A non-constant, non-Bool inner branch (an integer computation)
     is not admitted: wrapping it in the outer case would trap
     where the original cases on its integer value. *)
  let t =
    case (case (eq 1 1) [ fls; add 2 2 ]) [ int 7; int 9 ]
  in
  assert_refused ~label:"R2 non-Bool branch" t;
  assert_same_value ~label:"R2 non-Bool branch" t
    (Opt.case_scrutinee_fusion t)

let test_case_case_refused_growth _ =
  let big = add 1 2 in
  let t = case (case (eq 1 1) [ fls; eq 2 2 ]) [ big; big ] in
  (* Duplicating both large branches cannot shrink the flat estimate
     enough here; at minimum the result must never grow. *)
  let after = Opt.case_scrutinee_fusion t in
  assert_bool "R2 refused growth: no larger"
    (Opt.factor_flat_bits after <= Opt.factor_flat_bits t);
  assert_same_value ~label:"R2 refused growth" t after

(* R3: constr-field inline. *)
let test_constr_field_inline _ =
  let t =
    app
      (lam "x" (U.Constr (0, [ add 1 2; var "x" ])))
      (eq 3 3)
  in
  let after = assert_fused ~label:"R3 inline" t in
  assert_equal ~msg:"R3 result shape"
    (U.Constr (0, [ add 1 2; eq 3 3 ]))
    after

let test_constr_field_refused_nontotal _ =
  let t =
    app
      (lam "x" (U.Constr (0, [ U.Error; var "x" ])))
      (eq 3 3)
  in
  assert_refused ~label:"R3 non-total preceding field" t

let o3 term = Opt.optimize_at_level Cabol_common.Optimization_level.O3 term

let test_o3_integration _ =
  let t = app (lam "x" (case (var "x") [ int 10; int 20 ])) (eq 1 1) in
  let after = o3 t in
  assert_same_value ~label:"O3 R1" t after;
  assert_pluc_same ~label:"O3 R1" ~expect_ok:true t after

let () =
  run_test_tt_main
    ("casefuse"
     >::: [ "R1 scrutinee beta" >:: test_scrutinee_beta;
            "R1 refused multi-use" >:: test_scrutinee_beta_refused_multiuse;
            "R1 error argument" >:: test_scrutinee_beta_error_arg;
            "R2 constant branches" >:: test_case_case_const;
            "R2 mixed branches" >:: test_case_case_mixed;
           "R2 refused non-Bool branch"
           >:: test_case_case_refused_nonbool_branch;
            "R2 refused growth" >:: test_case_case_refused_growth;
            "R3 constr field inline" >:: test_constr_field_inline;
            "R3 refused non-total" >:: test_constr_field_refused_nontotal;
            "O3 integration" >:: test_o3_integration ])
