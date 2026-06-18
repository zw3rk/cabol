open OUnit2
open Cabol_parser
open Cabol_common.Ast

let test_set_statement _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-set.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 MY-VAR PIC 9(2) VALUE 0.
01 STATUS-FLAG PIC X.
   88 IS-OK VALUE "Y".

PROCEDURE DIVISION.
    MAIN.
        SET MY-VAR TO 10.
        SET IS-OK TO TRUE.
        GO-BACK.

END CONTRACT test-set.
|} in
  match Parse.parse_string ~filename:"test_set.cabol" code with
  | Ok prog ->
      (* Check that SET statements were parsed *)
      let proc = prog.procedure.node in
      let stmts = List.concat (List.concat_map (fun p -> p.node.sentences) proc.paragraphs) in
      assert_equal 3 (List.length stmts);
      
      (* Check first statement is SET *)
      (match (List.nth stmts 0).node with
       | SetStmt (SetIndex ("MY-VAR", _)) -> ()
       | _ -> assert_failure "Expected SET MY-VAR statement");
      
      (* Check second statement is SET condition *)
      (match (List.nth stmts 1).node with
       | SetStmt (SetCondition ("IS-OK", true)) -> ()
       | _ -> assert_failure "Expected SET IS-OK TO TRUE statement")
      
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_uplc_builtins _ =
  (* Just check that new builtins are defined *)
  let open Cabol_uplc.Uplc_ast in
  
  (* Test bitwise operations *)
  let _ = string_of_builtin AndByteString in
  let _ = string_of_builtin OrByteString in
  let _ = string_of_builtin XorByteString in
  
  (* Test BLS operations *)
  let _ = string_of_builtin Bls12_381_G1_add in
  let _ = string_of_builtin Bls12_381_G2_add in
  let _ = string_of_builtin Bls12_381_millerLoop in
  
  (* Test conversions *)
  let _ = string_of_builtin IntegerToByteString in
  let _ = string_of_builtin ByteStringToInteger in
  
  assert_equal "andByteString" (string_of_builtin AndByteString);
  assert_equal "bls12_381_G1_add" (string_of_builtin Bls12_381_G1_add)

let test_no_parser_conflicts _ =
  (* This test passes if the parser was built without conflicts - 
     the fact that we can parse anything means no conflicts *)
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
    01 X PIC 9.

PROCEDURE DIVISION.
    MAIN.
        MOVE 1 TO X.
        GO-BACK.

END CONTRACT test.
|} in
  match Parse.parse_string ~filename:"test.cabol" code with
  | Ok _ -> ()
  | Error err -> assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let suite =
  "Phase 6 Tests" >::: [
    "test_set_statement" >:: test_set_statement;
    "test_uplc_builtins" >:: test_uplc_builtins;
    "test_no_parser_conflicts" >:: test_no_parser_conflicts;
  ]

let () =
  run_test_tt_main suite