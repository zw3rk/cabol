(** Feature tests for CABOL *)

open OUnit2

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

let suite =
  "CABOL Tests" >::: [
    "basic parse" >:: test_basic_parse;
    "CPS transform" >:: test_cps_transform;
  ]

let () = run_test_tt_main suite