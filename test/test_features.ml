(** Feature tests for CABOL *)

open OUnit2

let assert_compiles source =
  match Cabol_parser.Parse.parse_string source with
  | Ok ast ->
      let cps = Cabol_cps.Transform.transform_program ast in
      let field_info = Cabol_cps.Field_analysis.collect_field_info ast in
      let _ = Cabol_uplc.Codegen_textual.generate_validator_program_with_field_info
        field_info cps.params cps.body in
      ()
  | Error err ->
      assert_failure (Cabol_parser.Parse.format_error err)

let test_basic_parse _ =
  let source = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. TestBasic.

DATA DIVISION.
LINKAGE SECTION.
01 CONTRACT-DATUM.
   05 AMOUNT PIC 9(10).

PROCEDURE DIVISION.
MAIN-LOGIC.
    IF AMOUNT > 100
        REJECT
    END-IF.
    GO-BACK.

END CONTRACT TestBasic.
|} in
  match Cabol_parser.Parse.parse_string source with
  | Ok ast ->
      assert_equal "TestBasic" ast.identification.node.contract_id
  | Error err ->
      assert_failure ("Parse failed: " ^ Cabol_parser.Parse.format_error err)

let test_cps_transform _ =
  let source = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. TestCPS.

DATA DIVISION.
LINKAGE SECTION.
01 CONTRACT-DATUM.
   05 DATUM-VALUE PIC 9(10).

PROCEDURE DIVISION.
MAIN-LOGIC.
    GO-BACK.

END CONTRACT TestCPS.
|} in
  match Cabol_parser.Parse.parse_string source with
  | Ok ast ->
      let _cps_prog = Cabol_cps.Transform.transform_program ast in
      assert_bool "CPS transform succeeded" true
  | Error err ->
      assert_failure (Cabol_parser.Parse.format_error err)

let test_reference_input_script_hash_binding _ =
  assert_compiles {|
IDENTIFICATION DIVISION.
CONTRACT-ID. REF-INPUT-BINDING.
SCRIPT-PURPOSE. SPENDING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
ON-CHAIN-IO SECTION.
REFERENCE-SCRIPT-CONTROL.
    SELECT ORACLE-SCRIPT ASSIGN TO
        SCRIPT-HASH
        "abababababababababababababababababababababababababababab".
REFERENCE-INPUT-CONTROL.
    SELECT PRICE-FEED ASSIGN TO REFERENCE-INPUT
        AT SCRIPT-HASH ORACLE-SCRIPT
        CONTAINING ASSET REF-POLICY REF-NAME
        WITH DATUM-FIELD 0 EQUAL TO ROUND-ID.
DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-FILTERS.
   05 REF-POLICY PIC X(1) VALUE "".
   05 REF-NAME   PIC X(1) VALUE "".
   05 ROUND-ID   PIC S9(18) USAGE COMP-5 VALUE 7.
LINKAGE SECTION.
01 STATE-DATUM.
   05 FILLER PIC X(1).
01 STATE-REDEEMER.
   05 FILLER PIC X(1).
01 STATE-CONTEXT.
   05 FILLER PIC X(1).
01 PRICE-FEED.
   05 FEED-ROUND PIC S9(18) USAGE COMP-5.
   05 FEED-PRICE PIC S9(18) USAGE COMP-5.
PROCEDURE DIVISION.
MAIN.
    ACCEPT.
END CONTRACT REF-INPUT-BINDING.
|}

let test_reference_input_script_hash_literal_regression _ =
  assert_compiles {|
IDENTIFICATION DIVISION.
CONTRACT-ID. REF-INPUT-LITERAL.
SCRIPT-PURPOSE. SPENDING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
ON-CHAIN-IO SECTION.
REFERENCE-INPUT-CONTROL.
    SELECT PRICE-FEED ASSIGN TO REFERENCE-INPUT
        AT SCRIPT-HASH
        "abababababababababababababababababababababababababababab"
        WITH DATUM-FIELD 0 EQUAL TO ROUND-ID.
DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-FILTERS.
   05 ROUND-ID PIC S9(18) USAGE COMP-5 VALUE 7.
LINKAGE SECTION.
01 STATE-DATUM.
   05 FILLER PIC X(1).
01 STATE-REDEEMER.
   05 FILLER PIC X(1).
01 STATE-CONTEXT.
   05 FILLER PIC X(1).
01 PRICE-FEED.
   05 FEED-ROUND PIC S9(18) USAGE COMP-5.
   05 FEED-PRICE PIC S9(18) USAGE COMP-5.
PROCEDURE DIVISION.
MAIN.
    ACCEPT.
END CONTRACT REF-INPUT-LITERAL.
|}

let suite =
  "CABOL Tests" >::: [
    "basic parse" >:: test_basic_parse;
    "CPS transform" >:: test_cps_transform;
    "reference input script hash binding" >:: test_reference_input_script_hash_binding;
    "reference input script hash literal regression" >:: test_reference_input_script_hash_literal_regression;
  ]

let () = run_test_tt_main suite
