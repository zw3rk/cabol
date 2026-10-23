(** Error location tests (TEST-1: this suite is named for error ranges
    but never checked one — it built a point error for a nonexistent
    file and asserted only a location regex, so the caret, the source
    line, and the span played no part). These tests pin the located
    rendering precisely: on a real multi-line file the header, the
    correct source line, and the caret under the reported column; on a
    missing file the single-line fallback. *)

open OUnit2
open Cabol_parser

let contains haystack needle =
  let n = String.length needle in
  let rec loop i =
    i + n <= String.length haystack
    && (String.sub haystack i n = needle || loop (i + 1))
  in
  n = 0 || loop 0

let temp_file prefix content =
  let path = Filename.concat (Filename.get_temp_dir_name ()) (prefix ^ ".cabol") in
  let oc = open_out path in
  output_string oc content;
  close_out oc;
  path

let error_info path line column message =
  { Error_report.filename = path; line; column; message }

let caret_pad column = "     | " ^ String.make (max 0 column) ' ' ^ "^\n"

let test_header_source_and_caret_on_multi_line_file _ =
  let path =
    temp_file "errloc" "first line here\nsecond line here\nthird line here\n"
  in
  let rendered =
    Error_report.format_error_with_context
      (error_info path 2 4 "Syntax error")
  in
  assert_bool "header must name file, line and column"
    (contains rendered (Filename.basename path ^ ":2:4: Syntax error"));
  assert_bool "the failing source line (line 2) must be shown"
    (contains rendered "   2 | second line here\n");
  assert_bool "other lines must not be shown"
    (not (contains rendered "first line here"));
  assert_bool "caret must sit under column 4"
    (contains rendered (caret_pad 4));
  assert_bool "syntax help text must follow"
    (contains rendered "Check for missing keywords, operators, or punctuation")

let test_missing_file_renders_single_line _ =
  let rendered =
    Error_report.format_error_with_context
      (error_info "no-such-file.cabol" 10 15 "Syntax error")
  in
  assert_equal ~printer:(fun s -> s) "no-such-file.cabol:10:15: Syntax error"
    rendered

let test_syntax_error_help _ =
  let help = Error_report.get_error_help "Syntax error" in
  assert_equal (Some "Check for missing keywords, operators, or punctuation") help

let test_compute_error_help _ =
  let help = Error_report.get_error_help "Error in COMPUTE statement" in
  assert_equal (Some "COMPUTE syntax: COMPUTE var = expression") help

(* DRY-3: the OCCURS hint must fire only when TIMES is absent — a line
   that already reads OCCURS 10 TIMES gets the generic analysis, in both
   the one-line suggestions and the detail text. *)
let test_occurs_hint_when_times_missing _ =
  let line = "01 WS-A PIC 9 OCCURS 10." in
  assert_bool "suggestion must offer TIMES"
    (List.exists
       (fun s -> contains s "Add TIMES")
       (Syntax_helper.suggestions_for_line line));
  assert_bool "details must report the missing TIMES"
    (contains (Syntax_helper.syntax_error_details line) "Missing TIMES")

let test_no_occurs_hint_when_times_present _ =
  let line = "01 WS-A PIC 9 OCCURS 10 TIMES." in
  assert_bool "suggestion must not offer TIMES"
    (not
       (List.exists
          (fun s -> contains s "TIMES")
          (Syntax_helper.suggestions_for_line line)));
  assert_bool "details must not report a missing TIMES"
    (not (contains (Syntax_helper.syntax_error_details line) "Missing TIMES"))

let suite =
  "Error Location Tests" >::: [
    "header, source line and caret on multi-line file"
    >:: test_header_source_and_caret_on_multi_line_file;
    "missing file renders single line"
    >:: test_missing_file_renders_single_line;
    "test_syntax_error_help" >:: test_syntax_error_help;
    "test_compute_error_help" >:: test_compute_error_help;
    "occurs hint when times missing" >:: test_occurs_hint_when_times_missing;
    "no occurs hint when times present"
    >:: test_no_occurs_hint_when_times_present;
  ]

let () =
  run_test_tt_main suite
