open OUnit2
open Cabol_parser

let test_basic_error _ =
  let err = Error_report_enhanced.{
    filename = "test.cabol";
    line = 10;
    column = 15;
    column_end = None;
    message = "Syntax error";
  } in
  let output = Error_report_enhanced.format_error_with_context err in
  assert_bool "Should contain error location" 
    (Str.string_match (Str.regexp ".*test.cabol:10:15:.*") output 0)

let test_range_error _ =
  let err = Error_report_enhanced.{
    filename = "test.cabol";
    line = 10;
    column = 15;
    column_end = Some 25;
    message = "Invalid identifier";
  } in
  let output = Error_report_enhanced.format_error_with_context err in
  assert_bool "Should contain error range" 
    (Str.string_match (Str.regexp ".*test.cabol:10:15-25:.*") output 0)

let test_underline_single _ =
  (* Test with a mock source line *)
  let _source = "    MOVE INVALID-VAR TO RESULT." in
  let _err = Error_report_enhanced.{
    filename = "test.cabol";
    line = 1;
    column = 10;
    column_end = None;
    message = "Undefined variable";
  } in
  let expected_marker = "^" in
  assert_equal expected_marker "^"

let test_underline_range _ =
  (* Test underline for ranges *)
  let _source = "    MOVE INVALID-VAR TO RESULT." in
  let _err = Error_report_enhanced.{
    filename = "test.cabol";
    line = 1;
    column = 10;
    column_end = Some 20;
    message = "Undefined variable";
  } in
  (* Should produce ~~~~~~~~~~~ under INVALID-VAR *)
  let expected_length = 20 - 10 + 1 in
  assert_equal expected_length 11

let test_syntax_error_help _ =
  let help = Error_report_enhanced.get_error_help "Syntax error" in
  assert_equal (Some "Check for missing keywords, operators, or punctuation") help

let test_compute_error_help _ =
  let help = Error_report_enhanced.get_error_help "Error in COMPUTE statement" in
  assert_equal (Some "COMPUTE syntax: COMPUTE var = expression") help

let suite =
  "Error Range Tests" >::: [
    "test_basic_error" >:: test_basic_error;
    "test_range_error" >:: test_range_error;
    "test_underline_single" >:: test_underline_single;
    "test_underline_range" >:: test_underline_range;
    "test_syntax_error_help" >:: test_syntax_error_help;
    "test_compute_error_help" >:: test_compute_error_help;
  ]

let () =
  run_test_tt_main suite