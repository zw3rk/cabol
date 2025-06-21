(** Main test runner for all unit tests *)

open OUnit2

(** Import test suites from individual test files *)
external lexer_suite : unit test = "suite" [@@external]
external parser_suite : unit test = "suite" [@@external]

(** Combined test suite *)
let all_tests =
  "All CABOL tests" >::: [
    Test_lexer.suite;
    Test_parser.suite;
  ]

let () =
  run_test_tt_main all_tests