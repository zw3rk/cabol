(** T4 — checker rejects a second assignment to a DIM binding.

    DIM declaration does not assign. The first `X = 1` does. A second
    assignment is a located check-phase error (ABAS-E2248), including on
    the canonical CLI check path. Mutually exclusive IF branches that each
    assign once still check. An IF whose ELSE does not assign, then a later
    `X = 2`, is E2248 because THEN already assigned. An outer DIM assignment
    inside FOR EACH fails because the loop repeats. *)

open OUnit2
open Cabol_adabasic

let second_assignment_code = "ABAS-E2248"

let includes text part =
  let n = String.length part in
  if n = 0 then true
  else
    let rec loop i =
      i + n <= String.length text
      && (String.sub text i n = part || loop (i + 1))
    in
    loop 0

let check_ok ~filename source =
  match Basic_check.check_source ~filename source with
  | Ok contract -> contract
  | Error error ->
      assert_failure
        (Printf.sprintf "%s: check unexpectedly failed: %s" filename
           (Basic_check.error_to_string error))

(* Lane 99 r8 (class (iii)): the loop-local DIM source spells an
   uncompilable body (public check refuses it with compile's E2401
   triple), so its flow characterization typechecks without the
   route-admission step. *)
let eval_ok ~filename source =
  match Basic_check.check_source_for_eval ~filename source with
  | Ok contract -> contract
  | Error error ->
      assert_failure
        (Printf.sprintf "%s: eval check unexpectedly failed: %s" filename
           (Basic_check.error_to_string error))

let check_error ~filename source =
  match Basic_check.check_source ~filename source with
  | Ok _ -> assert_failure (filename ^ ": check unexpectedly succeeded")
  | Error error -> error

let cli_check_error ~filename source =
  match Adabasic_canonical_cli.check_source ~filename source with
  | Ok _ -> assert_failure (filename ^ ": CLI check unexpectedly succeeded")
  | Error error -> error

let cli_check_ok ~filename source =
  match Adabasic_canonical_cli.check_source ~filename source with
  | Ok contract -> contract
  | Error error ->
      assert_failure
        (Printf.sprintf "%s: CLI check unexpectedly failed: %s" filename
           (Syntax.error_to_string error))

let assert_second_assignment ~label ~filename ~line error =
  assert_equal ~msg:(label ^ ": code") ~printer:(fun v -> v)
    second_assignment_code error.Syntax.code;
  assert_equal ~msg:(label ^ ": exported code") ~printer:(fun v -> v)
    Basic_check.second_assignment error.Syntax.code;
  assert_equal ~msg:(label ^ ": filename") ~printer:(fun v -> v) filename
    error.span.start.filename;
  assert_equal ~msg:(label ^ ": line") ~printer:string_of_int line
    error.span.start.line;
  assert_bool (label ^ ": names DIM")
    (includes error.message "DIM" && includes error.message "X")

(* − sequential second assignment. DIM does not assign; X = 1 does; X = 2 fails. *)

let sequential_second =
  {|CONTRACT SecondAssign
TARGET Cardano.PlutusV3
VALIDATOR V SPENDING
DIM X AS INTEGER
X = 1
X = 2
ACCEPT
END VALIDATOR
END CONTRACT
|}

let test_sequential_second_assignment_fails_check _ =
  let error =
    check_error ~filename:"second-assign.abas" sequential_second
  in
  assert_second_assignment ~label:"Basic_check sequential"
    ~filename:"second-assign.abas" ~line:6 error

let test_sequential_second_assignment_fails_cli_check _ =
  let error =
    cli_check_error ~filename:"second-assign-cli.abas" sequential_second
  in
  assert_second_assignment ~label:"CLI check sequential"
    ~filename:"second-assign-cli.abas" ~line:6 error

(* + first assignment then REQUIRE still checks. *)

let single_assign =
  {|CONTRACT SingleAssign
TARGET Cardano.PlutusV3
VALIDATOR V
SPENDING CONTEXT Ctx
DIM X AS INTEGER
X = 1
REQUIRE X = 1
ACCEPT
END VALIDATOR
END CONTRACT
|}

let test_single_assign_then_require_checks _ =
  ignore (check_ok ~filename:"single-assign.abas" single_assign);
  ignore (cli_check_ok ~filename:"single-assign-cli.abas" single_assign)

(* + both IF branches assign once; merge is first assignment on each path. *)

let both_branches =
  {|CONTRACT Branches
TARGET Cardano.PlutusV3
VALIDATOR V
SPENDING CONTEXT Ctx
DIM Value AS INTEGER
IF TRUE THEN
Value = 1
ELSE
Value = 2
END IF
REQUIRE Value = 1
ACCEPT
END VALIDATOR
END CONTRACT
|}

let test_both_if_branches_assign_still_checks _ =
  ignore (check_ok ~filename:"branches.abas" both_branches);
  ignore (cli_check_ok ~filename:"branches-cli.abas" both_branches)

(* − empty-of-assignment ELSE then X=2 is a second assignment on the THEN
   path. An explicit ELSE must be non-empty; REQUIRE TRUE assigns
   nothing. Intersection merge treated that ELSE as unassigned, so this
   was accepted on the pre-fix tree and eval second-assigned when THEN
   ran. *)

let empty_else_then_second =
  {|CONTRACT EmptyElse
TARGET Cardano.PlutusV3
VALIDATOR V SPENDING
DIM X AS INTEGER
IF TRUE THEN
X = 1
ELSE
REQUIRE TRUE
END IF
X = 2
ACCEPT
END VALIDATOR
END CONTRACT
|}

let test_empty_else_then_second_assignment_fails_check _ =
  let error =
    check_error ~filename:"empty-else.abas" empty_else_then_second
  in
  assert_second_assignment ~label:"Basic_check empty ELSE then X=2"
    ~filename:"empty-else.abas" ~line:10 error

let test_empty_else_then_second_assignment_fails_cli_check _ =
  let error =
    cli_check_error ~filename:"empty-else-cli.abas" empty_else_then_second
  in
  assert_second_assignment ~label:"CLI check empty ELSE then X=2"
    ~filename:"empty-else-cli.abas" ~line:10 error

(* + empty-of-assignment ELSE does not make X definitely assigned;
   REQUIRE X is still use-before-assign (intersection, not union). *)

let empty_else_then_use =
  {|CONTRACT EmptyElseUse
TARGET Cardano.PlutusV3
VALIDATOR V SPENDING
DIM X AS INTEGER
IF TRUE THEN
X = 1
ELSE
REQUIRE TRUE
END IF
REQUIRE X = 1
ACCEPT
END VALIDATOR
END CONTRACT
|}

let test_empty_else_then_use_is_still_use_before_assign _ =
  let error =
    check_error ~filename:"empty-else-use.abas" empty_else_then_use
  in
  assert_equal ~msg:"empty ELSE REQUIRE X code" ~printer:(fun v -> v)
    "ABAS-E2205" error.Syntax.code;
  assert_equal ~msg:"empty ELSE REQUIRE X line" ~printer:string_of_int 10
    error.span.start.line

(* − outer DIM assignment inside FOR EACH (loop repeats). *)

let outer_dim_in_loop =
  {|CONTRACT LoopAssign
TARGET Cardano.PlutusV3
TYPE Values AS LIST OF Integer MAX 8
VALIDATOR V SPENDING
PARAMETER Items AS Values
DIM X AS INTEGER
FOR EACH Item IN Items
X = 1
NEXT Item
ACCEPT
END VALIDATOR
END CONTRACT
|}

let test_outer_dim_assignment_in_for_each_fails _ =
  let error = check_error ~filename:"loop-assign.abas" outer_dim_in_loop in
  assert_equal ~msg:"loop assign code" ~printer:(fun v -> v)
    second_assignment_code error.Syntax.code;
  assert_equal ~msg:"loop assign line" ~printer:string_of_int 8
    error.span.start.line;
  assert_bool "loop assign names DIM X"
    (includes error.message "DIM" && includes error.message "X")

(* + loop-local DIM is a fresh slot per iteration. *)

let loop_local_dim =
  {|CONTRACT LoopLocal
TARGET Cardano.PlutusV3
TYPE Values AS LIST OF Integer MAX 8
VALIDATOR V SPENDING
PARAMETER Items AS Values
FOR EACH Item IN Items
DIM X AS INTEGER
X = 1
REQUIRE X = 1
NEXT Item
ACCEPT
END VALIDATOR
END CONTRACT
|}

let test_loop_local_dim_still_checks _ =
  ignore (eval_ok ~filename:"loop-local.abas" loop_local_dim)

let suite =
  "second-dim-assignment"
  >::: [ "sequential second assignment fails Basic_check"
         >:: test_sequential_second_assignment_fails_check;
         "sequential second assignment fails CLI check"
         >:: test_sequential_second_assignment_fails_cli_check;
         "single assign then REQUIRE still checks"
         >:: test_single_assign_then_require_checks;
         "both IF branches assign still checks"
         >:: test_both_if_branches_assign_still_checks;
         "empty ELSE then X=2 fails Basic_check"
         >:: test_empty_else_then_second_assignment_fails_check;
         "empty ELSE then X=2 fails CLI check"
         >:: test_empty_else_then_second_assignment_fails_cli_check;
         "empty ELSE then REQUIRE X is still use-before-assign"
         >:: test_empty_else_then_use_is_still_use_before_assign;
         "outer DIM assignment inside FOR EACH fails"
         >:: test_outer_dim_assignment_in_for_each_fails;
         "loop-local DIM still checks" >:: test_loop_local_dim_still_checks ]

let () = run_test_tt_main suite
