open OUnit2
open Cabol_parser

let test_basic_error _ =
  let err = Error_report.{
    filename = "test.cabol";
    line = 10;
    column = 15;
    message = "Syntax error";
  } in
  let output = Error_report.format_error_with_context err in
  assert_bool "Should contain error location"
    (Str.string_match (Str.regexp ".*test.cabol:10:15:.*") output 0)

let test_syntax_error_help _ =
  let help = Error_report.get_error_help "Syntax error" in
  assert_equal (Some "Check for missing keywords, operators, or punctuation") help

let test_compute_error_help _ =
  let help = Error_report.get_error_help "Error in COMPUTE statement" in
  assert_equal (Some "COMPUTE syntax: COMPUTE var = expression") help

let suite =
  "Error Range Tests" >::: [
    "test_basic_error" >:: test_basic_error;
    "test_syntax_error_help" >:: test_syntax_error_help;
    "test_compute_error_help" >:: test_compute_error_help;
  ]

let () =
  run_test_tt_main suite
