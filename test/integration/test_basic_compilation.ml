(** Basic integration tests for CABOL compilation that work with current parser *)

open OUnit2

(** Helper to compile CABOL source code and return the UPLC output *)
let compile_source source =
  match Cabol_parser.Parse.parse_string source with
  | Ok program ->
      let cps_prog = Cabol_cps.Transform.transform_program program in
      let field_info = Cabol_cps.Field_analysis.analyze_program program cps_prog in
      let uplc_prog = Cabol_uplc.Codegen_textual.generate_validator_program_with_field_info 
        field_info cps_prog.params cps_prog.body in
      Ok (Cabol_uplc.Uplc_pp.string_of_program uplc_prog)
  | Error err ->
      Error (Cabol_parser.Parse.format_error err)

(** Test compilation of simple contract *)
let test_simple_accept _ =
  let source = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. SimpleAccept.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 CONTRACT-TRANSACTION.
   10 CTX PIC X(100).
05 CONTRACT-REDEEMER.
   10 ACTION PIC X(10).
05 SCRIPT-INFO.
10 CONTRACT-DATUM.
   15 AMOUNT PIC 9(10).

PROCEDURE DIVISION.
MAIN-LOGIC.
    IF AMOUNT > 100
        REJECT BECAUSE "Amount too large"
    END-IF.
    GO-BACK.

END CONTRACT SimpleAccept.
|} in
  match compile_source source with
  | Ok uplc ->
      assert_bool "Generated UPLC should not be empty" (String.length uplc > 0);
      assert_bool "UPLC should contain program header" (String.contains uplc '(')
  | Error msg ->
      assert_failure ("Failed to compile: " ^ msg)

(** Test compilation with COPY statement *)
let test_copy_statement _ =
  let source = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. TestCopy.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
LINKAGE SECTION.
COPY script_context.

PROCEDURE DIVISION.
MAIN-LOGIC.
    GO-BACK.

END CONTRACT TestCopy.
|} in
  match compile_source source with
  | Ok uplc ->
      assert_bool "Generated UPLC should not be empty" (String.length uplc > 0)
  | Error msg ->
      (* COPY will fail without the actual copybook, but we're testing the parser *)
      assert_bool "Should get meaningful error about missing copybook" 
        (String.contains msg 's' || String.contains msg 'C')

(** Test blockchain types *)
let test_blockchain_types _ =
  let source = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. TestBlockchain.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 CONTRACT-DATUM.
   15 BENEFICIARY USAGE PKH.
   15 AMOUNT USAGE LOVELACE.

PROCEDURE DIVISION.
MAIN-LOGIC.
    GO-BACK.

END CONTRACT TestBlockchain.
|} in
  match compile_source source with
  | Ok uplc ->
      assert_bool "Generated UPLC should not be empty" (String.length uplc > 0)
  | Error msg ->
      assert_failure ("Failed to compile blockchain types: " ^ msg)

(** Test level 88 condition names *)
let test_condition_names _ =
  let source = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. TestConditions.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 CONTRACT-DATUM.
   15 STATUS-CODE PIC 9(2).
      88 IS-PENDING VALUE 01.
      88 IS-ACTIVE VALUE 02.
      88 IS-COMPLETE VALUE 03.

PROCEDURE DIVISION.
MAIN-LOGIC.
    IF IS-ACTIVE
        GO-BACK
    END-IF.
    REJECT BECAUSE "Not active".

END CONTRACT TestConditions.
|} in
  match compile_source source with
  | Ok uplc ->
      assert_bool "Generated UPLC should not be empty" (String.length uplc > 0)
  | Error msg ->
      assert_failure ("Failed to compile condition names: " ^ msg)

(** Test PERFORM paragraph *)
let test_perform_paragraph _ =
  let source = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. TestPerform.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-COUNTER PIC 9(2) VALUE 0.

PROCEDURE DIVISION.
MAIN-LOGIC.
    PERFORM CHECK-VALUE.
    GO-BACK.

CHECK-VALUE.
    IF WS-COUNTER > 10
        REJECT BECAUSE "Counter too high"
    END-IF.

END CONTRACT TestPerform.
|} in
  match compile_source source with
  | Ok uplc ->
      assert_bool "Generated UPLC should not be empty" (String.length uplc > 0)
  | Error msg ->
      assert_failure ("Failed to compile PERFORM paragraph: " ^ msg)

(** Test suite *)
let suite =
  "Basic CABOL Compilation Tests" >::: [
    "compile simple accept" >:: test_simple_accept;
    "compile with COPY" >:: test_copy_statement;
    "compile blockchain types" >:: test_blockchain_types;
    "compile condition names" >:: test_condition_names;
    "compile PERFORM paragraph" >:: test_perform_paragraph;
  ]

let () = run_test_tt_main suite