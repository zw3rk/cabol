(** Feature tests for CABOL *)

open OUnit2
open Cabol_cps.Cps_ast

let rec count_primop target = function
  | Cabol_cps.Cps_ast.TPrimApp (op, args, _) ->
      (if op = target then 1 else 0)
      + List.fold_left (fun acc term -> acc + count_primop target term) 0 args
  | TLet (_, bound, body) -> count_primop target bound + count_primop target body
  | TLetCont (_, _, handler, body) ->
      count_primop target handler + count_primop target body
  | TApp (fn, args) ->
      count_primop target fn
      + List.fold_left (fun acc term -> acc + count_primop target term) 0 args
  | TContApp (_, args) ->
      List.fold_left (fun acc term -> acc + count_primop target term) 0 args
  | TIf (cond, then_term, else_term) ->
      count_primop target cond
      + count_primop target then_term
      + count_primop target else_term
  | TRecord fields ->
      List.fold_left
        (fun acc (_, term) -> acc + count_primop target term)
        0 fields
  | TSelect (term, _) -> count_primop target term
  | TCase (scrutinee, cases, default) ->
      count_primop target scrutinee
      + List.fold_left
          (fun acc (_, term) -> acc + count_primop target term)
          0 cases
      + Option.fold ~none:0 ~some:(count_primop target) default
  | THalt term -> count_primop target term
  | TValue _ | TVar _ | TError _ -> 0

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

let test_current_policy_id_byte_compare_unwraps_both_operands _ =
  let source = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. POLICY-ID-BYTE-COMPARE.
SCRIPT-PURPOSE. MINTING.

DATA DIVISION.
LINKAGE SECTION.
01 POLICY-REDEEMER.
   05 EXPECTED-POLICY-ID PIC X(56) USAGE POLICY-ID.
01 POLICY-CONTEXT.
   05 FILLER PIC X(1).

PROCEDURE DIVISION.
MAIN.
    IF CURRENT-POLICY-ID IS EQUAL TO EXPECTED-POLICY-ID OF POLICY-REDEEMER
       ACCEPT
    ELSE
       REJECT BECAUSE "policy mismatch"
    END-IF.

END CONTRACT POLICY-ID-BYTE-COMPARE.
|} in
  match Cabol_parser.Parse.parse_string source with
  | Ok ast ->
      let cps = Cabol_cps.Transform.transform_program ast in
      let unbdata_count =
        count_primop Cabol_cps.Cps_ast.PUnBData cps.body
      in
      let equals_bs_count =
        count_primop Cabol_cps.Cps_ast.PEqualsByteString cps.body
      in
      assert_bool
        "CURRENT-POLICY-ID byte comparison should unwrap both Data operands"
        (unbdata_count >= 2);
      assert_bool
        "CURRENT-POLICY-ID byte comparison should use equalsByteString"
        (equals_bs_count >= 1)
  | Error err ->
      assert_failure (Cabol_parser.Parse.format_error err)

let test_current_spending_utxo_compare_uses_equals_data _ =
  let source = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. SPENDING-UTXO-DATA-COMPARE.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
ON-CHAIN-IO SECTION.
REFERENCE-INPUT-CONTROL.
    SELECT EXPECTED-UTXO ASSIGN TO
        UTXO-REFERENCE
        "111122223333444455556666777788889999aaaabbbbccccddddeeeeffff0000#1".

DATA DIVISION.
LINKAGE SECTION.
01 SPEND-DATUM.
   05 FILLER PIC X(1).
01 SPEND-REDEEMER.
   05 FILLER PIC X(1).
01 SPEND-CONTEXT.
   05 FILLER PIC X(1).

PROCEDURE DIVISION.
MAIN.
    IF CURRENT-SPENDING-UTXO IS EQUAL TO EXPECTED-UTXO
       ACCEPT
    ELSE
       REJECT BECAUSE "wrong spending utxo"
    END-IF.

END CONTRACT SPENDING-UTXO-DATA-COMPARE.
|} in
  match Cabol_parser.Parse.parse_string source with
  | Ok ast ->
      let cps = Cabol_cps.Transform.transform_program ast in
      let equals_data_count =
        count_primop Cabol_cps.Cps_ast.PEqualsData cps.body
      in
      assert_bool
        "CURRENT-SPENDING-UTXO comparison should use equalsData"
        (equals_data_count >= 1)
  | Error err ->
      assert_failure (Cabol_parser.Parse.format_error err)

let suite =
  "CABOL Tests" >::: [
    "basic parse" >:: test_basic_parse;
    "CPS transform" >:: test_cps_transform;
    "reference input script hash binding" >:: test_reference_input_script_hash_binding;
    "reference input script hash literal regression" >:: test_reference_input_script_hash_literal_regression;
    "current policy id byte compare unwraps both operands"
    >:: test_current_policy_id_byte_compare_unwraps_both_operands;
    "current spending utxo compare uses equalsData"
    >:: test_current_spending_utxo_compare_uses_equals_data;
  ]

let () = run_test_tt_main suite
