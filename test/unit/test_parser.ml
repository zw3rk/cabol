(** Unit tests for the CABOL parser *)

(* Tests disabled temporarily - uncomment when ounit2 is available *)
(*
open OUnit2
open Cabol_parser
open Cabol_common.Ast

(** Helper to parse a string *)
let parse_string str =
  Parse.parse_string str

(** Test minimal valid contract *)
let test_minimal_contract _ =
  let contract = "
    IDENTIFICATION DIVISION.
    CONTRACT-ID. TestContract.
    DATA DIVISION.
    PROCEDURE DIVISION.
    MAIN.
    END CONTRACT TestContract.
  " in
  match parse_string contract with
  | Ok prog ->
      assert_equal "TestContract" prog.identification.node.contract_id
  | Error err ->
      assert_failure (Parse.format_error err)

(** Test contract with linkage section *)
let test_linkage_section _ =
  let contract = "
    IDENTIFICATION DIVISION.
    CONTRACT-ID. TestContract.
    DATA DIVISION.
    LINKAGE SECTION.
    01 DATUM-RECORD.
       05 AMOUNT PIC 9(10).
    01 REDEEMER-RECORD.
       05 ACTION PIC X(10).
    01 SCRIPT-CONTEXT-RECORD.
       05 TX-INFO.
    PROCEDURE DIVISION.
    MAIN.
    END CONTRACT TestContract.
  " in
  match parse_string contract with
  | Ok prog ->
      (* Check linkage records *)
      assert_equal 2 (List.length prog.data.node.linkage_records);
      let (name1, _, entries1) = List.nth prog.data.node.linkage_records 0 in
      let (name2, _, entries2) = List.nth prog.data.node.linkage_records 1 in
      assert_equal "DATUM-RECORD" name1;
      assert_equal "REDEEMER-RECORD" name2;
      assert_equal 1 (List.length entries1);
      assert_equal 1 (List.length entries2)
  | Error err ->
      assert_failure (Parse.format_error err)

(** Test IF statement *)
let test_if_statement _ =
  let contract = "
    IDENTIFICATION DIVISION.
    CONTRACT-ID. TestContract.
    DATA DIVISION.
    PROCEDURE DIVISION.
    MAIN.
        IF X > 10
            REJECT TRANSACTION
        END-IF.
    END CONTRACT TestContract.
  " in
  match parse_string contract with
  | Ok prog ->
      let stmts = List.concat (List.concat_map (fun p -> p.node.sentences) 
                              prog.procedure.node.paragraphs) in
      assert_equal 1 (List.length stmts)
  | Error err ->
      assert_failure (Parse.format_error err)

(** Test arithmetic expressions *)
let test_arithmetic _ =
  let contract = "
    IDENTIFICATION DIVISION.
    CONTRACT-ID. TestContract.
    DATA DIVISION.
    PROCEDURE DIVISION.
    MAIN.
        COMPUTE X = A + B * C - D / E.
    END CONTRACT TestContract.
  " in
  match parse_string contract with
  | Ok _prog -> assert_bool "Parsed successfully" true
  | Error err -> assert_failure (Parse.format_error err)

(** Test VALIDATE statements *)
let test_validate_statements _ =
  let contract = "
    IDENTIFICATION DIVISION.
    CONTRACT-ID. TestContract.
    DATA DIVISION.
    PROCEDURE DIVISION.
    MAIN.
        VALIDATE SIGNATURE OF PKH.
        VALIDATE TIME-RANGE IS AFTER START-TIME.
        VALIDATE TIME-RANGE IS BEFORE END-TIME.
    END CONTRACT TestContract.
  " in
  match parse_string contract with
  | Ok prog ->
      let stmts = List.concat (List.concat_map (fun p -> p.node.sentences) 
                              prog.procedure.node.paragraphs) in
      assert_equal 3 (List.length stmts)
  | Error err ->
      assert_failure (Parse.format_error err)

(** Test ASSERT statements *)
let test_assert_statements _ =
  let contract = "
    IDENTIFICATION DIVISION.
    CONTRACT-ID. TestContract.
    DATA DIVISION.
    PROCEDURE DIVISION.
    MAIN.
        ASSERT OUTPUT 0 HAS VALUE OF AMOUNT.
        ASSERT OUTPUT 1 HAS DATUM OF DATA.
        ASSERT OUTPUT 2 MATCHES TEMPLATE.
        ASSERT MINTED VALUE OF TOKEN.
    END CONTRACT TestContract.
  " in
  match parse_string contract with
  | Ok prog ->
      let stmts = List.concat (List.concat_map (fun p -> p.node.sentences) 
                              prog.procedure.node.paragraphs) in
      assert_equal 4 (List.length stmts)
  | Error err ->
      assert_failure (Parse.format_error err)

(** Test EVALUATE statement *)
let test_evaluate_statement _ =
  let contract = "
    IDENTIFICATION DIVISION.
    CONTRACT-ID. TestContract.
    DATA DIVISION.
    PROCEDURE DIVISION.
    MAIN.
        EVALUATE ACTION
            WHEN \"WITHDRAW\"
                MOVE 1 TO RESULT
            WHEN \"DEPOSIT\"
                MOVE 2 TO RESULT
            WHEN OTHER
                REJECT TRANSACTION
        END-EVALUATE.
    END CONTRACT TestContract.
  " in
  match parse_string contract with
  | Ok _prog -> assert_bool "Parsed successfully" true
  | Error err -> assert_failure (Parse.format_error err)

(** Test PERFORM loop *)
let test_perform_loop _ =
  let contract = "
    IDENTIFICATION DIVISION.
    CONTRACT-ID. TestContract.
    DATA DIVISION.
    PROCEDURE DIVISION.
    MAIN.
        PERFORM VARYING I FROM 1 BY 1 UNTIL I > 10
            ADD I TO TOTAL
        END-PERFORM.
    END CONTRACT TestContract.
  " in
  match parse_string contract with
  | Ok _prog -> assert_bool "Parsed successfully" true
  | Error err -> assert_failure (Parse.format_error err)

(** Test parsing errors *)
let test_missing_end_contract _ =
  let contract = "
    IDENTIFICATION DIVISION.
    CONTRACT-ID. TestContract.
    DATA DIVISION.
    PROCEDURE DIVISION.
    MAIN.
  " in
  match parse_string contract with
  | Ok _prog -> assert_failure "Should have failed"
  | Error _err -> assert_bool "Failed as expected" true

let test_mismatched_contract_id _ =
  let contract = "
    IDENTIFICATION DIVISION.
    CONTRACT-ID. TestContract.
    DATA DIVISION.
    PROCEDURE DIVISION.
    MAIN.
    END CONTRACT WrongName.
  " in
  match parse_string contract with
  | Ok _prog -> assert_failure "Should have failed"
  | Error err -> 
      assert_bool "Got validation error" 
        (String.exists (fun _ -> true) (Parse.format_error err))

(** Test nested IF statements *)
let test_nested_if _ =
  let contract = "
    IDENTIFICATION DIVISION.
    CONTRACT-ID. TestContract.
    DATA DIVISION.
    PROCEDURE DIVISION.
    MAIN.
        IF X > 10
            IF Y < 5
                REJECT TRANSACTION
            ELSE
                MOVE 1 TO Z
            END-IF
        END-IF.
    END CONTRACT TestContract.
  " in
  match parse_string contract with
  | Ok _prog -> assert_bool "Parsed successfully" true
  | Error err -> assert_failure (Parse.format_error err)

(** Test condition names (88 levels) *)
let test_condition_names _ =
  let contract = "
    IDENTIFICATION DIVISION.
    CONTRACT-ID. TestContract.
    DATA DIVISION.
    LINKAGE SECTION.
    01 DATUM-RECORD.
       05 STATUS PIC X(10).
          88 IS-ACTIVE VALUE \"ACTIVE\".
          88 IS-PAUSED VALUE \"PAUSED\".
    PROCEDURE DIVISION.
    MAIN.
        IF STATUS IS-ACTIVE
            MOVE 1 TO RESULT
        END-IF.
    END CONTRACT TestContract.
  " in
  match parse_string contract with
  | Ok _prog -> assert_bool "Parsed successfully" true
  | Error err -> assert_failure (Parse.format_error err)

(** Test suite *)
let suite =
  "Parser tests" >::: [
    "test_minimal_contract" >:: test_minimal_contract;
    "test_linkage_section" >:: test_linkage_section;
    "test_if_statement" >:: test_if_statement;
    "test_arithmetic" >:: test_arithmetic;
    "test_validate_statements" >:: test_validate_statements;
    "test_assert_statements" >:: test_assert_statements;
    "test_evaluate_statement" >:: test_evaluate_statement;
    "test_perform_loop" >:: test_perform_loop;
    "test_missing_end_contract" >:: test_missing_end_contract;
    "test_mismatched_contract_id" >:: test_mismatched_contract_id;
    "test_nested_if" >:: test_nested_if;
    "test_condition_names" >:: test_condition_names;
  ]

let () =
  run_test_tt_main suite
*)