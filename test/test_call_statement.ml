open OUnit2
open Cabol_parser
open Cabol_common.Ast

let test_call_basic _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-call.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 INPUT-DATA PIC X(32).
01 HASH-RESULT PIC X(64).

PROCEDURE DIVISION.
    MAIN.
        CALL "sha256" USING INPUT-DATA RETURNING HASH-RESULT.
        GO-BACK.

END CONTRACT test-call.
|} in
  match Parse.parse_string ~filename:"test_call.cabol" code with
  | Ok prog ->
      (* Check that CALL statement was parsed *)
      let proc = prog.procedure.node in
      let stmts = List.concat (List.concat_map (fun p -> p.node.sentences) proc.paragraphs) in
      assert_equal 2 (List.length stmts); (* CALL and GO-BACK *)
      
      (* Check first statement is CALL *)
      (match (List.nth stmts 0).node with
       | CallStmt { call_target = CallLiteral "sha256"; using_params; returning } ->
           assert_equal 1 (List.length using_params);
           assert_equal (Some "HASH-RESULT") returning
       | _ -> assert_failure "Expected CALL statement")
      
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_call_identifier _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-call-id.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 FUNCTION-NAME PIC X(20) VALUE "compute-hash".
01 PARAM1 PIC 9(5).
01 PARAM2 PIC 9(5).

PROCEDURE DIVISION.
    MAIN.
        CALL FUNCTION-NAME USING PARAM1 PARAM2.
        GO-BACK.

END CONTRACT test-call-id.
|} in
  match Parse.parse_string ~filename:"test_call_id.cabol" code with
  | Ok prog ->
      let proc = prog.procedure.node in
      let stmts = List.concat (List.concat_map (fun p -> p.node.sentences) proc.paragraphs) in
      
      (* Check CALL with identifier *)
      (match (List.nth stmts 0).node with
       | CallStmt { call_target = CallIdentifier "FUNCTION-NAME"; using_params; returning } ->
           assert_equal 2 (List.length using_params);
           assert_equal None returning
       | _ -> assert_failure "Expected CALL statement with identifier")
      
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_call_no_params _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-call-noparam.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.

PROCEDURE DIVISION.
    MAIN.
        CALL "get-current-time".
        GO-BACK.

END CONTRACT test-call-noparam.
|} in
  match Parse.parse_string ~filename:"test_call_noparam.cabol" code with
  | Ok prog ->
      let proc = prog.procedure.node in
      let stmts = List.concat (List.concat_map (fun p -> p.node.sentences) proc.paragraphs) in
      
      (* Check CALL without parameters *)
      (match (List.nth stmts 0).node with
       | CallStmt { call_target = CallLiteral "get-current-time"; using_params; returning } ->
           assert_equal 0 (List.length using_params);
           assert_equal None returning
       | _ -> assert_failure "Expected CALL statement without parameters")
      
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let suite =
  "CALL Statement Tests" >::: [
    "test_call_basic" >:: test_call_basic;
    "test_call_identifier" >:: test_call_identifier;
    "test_call_no_params" >:: test_call_no_params;
  ]

let () =
  run_test_tt_main suite