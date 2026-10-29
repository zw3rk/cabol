(** reg_C01 — packet DEF-C-01: the error printers crashed on column-0
    diagnostics. Extended by the defects batch
    (CORRECTNESS-1/SOLID-1/DRY-1/BOUNDS-1/TEST-2): the stacked renderers
    ([Syntax_helper.format_syntax_error] feeding
    [Error_report.format_error_with_context]) are unified — [Parse]
    stores a plain summary plus analysis details, and the single
    renderer lays out one header, one source line, and one caret.
    Columns stay 0-based and the caret sits under the reported column.

    Original repro: [Error_report.format_error_with_context] rendered the
    caret with [spaces (err.column - 1)]; a diagnostic whose column is 0
    (an unindented CONFIGURATION SECTION missing COMPILER-TARGET is raised
    at $startpos, parser.mly CABOL-TARGET-MISSING) computed
    [String.make (-1)] and escaped as an uncaught Invalid_argument —
    [main] catches only [Failure]. The same unclamped pattern lived in the
    function's two help lines and in [Syntax_helper.format_syntax_error].
    The stacked era also drew every larger column one character early
    ([column - 1] on a 0-based column).

    + a column-0 error renders the caret block with the caret under column 0;
    + a column-3 error renders its caret under column 3 (three spaces);
    + syntax-error analysis details keep their shape;
    R the trigger contract parses to a located Error and its full
      diagnostic renders without an exception. *)

open OUnit2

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

(* The rendered caret line for a diagnostic at 0-based column [column]:
     "     | " (7 chars) + [column] spaces (clamped to >= 0) + caret,
   so the caret sits under the reported column. *)
let caret_pad column = "     | " ^ String.make (max 0 column) ' ' ^ "^\n"

let error_info path line column message =
  { Cabol_parser.Error_report.
    filename = path; line; column; message }

let test_column_zero_caret_at_first_column _ =
  let path = temp_file "reg-c01-col0" "CONFIGURATION SECTION.\n" in
  let rendered =
    Cabol_parser.Error_report.format_error_with_context
      (error_info path 1 0
         "CONFIGURATION SECTION requires COMPILER-TARGET.")
  in
  assert_bool "expected the basic message line"
    (* D4 (user decision 2026-10-27): printed columns are 1-based. *)
    (contains rendered (Filename.basename path ^ ":1:1: CONFIGURATION"));
  assert_bool
    (Printf.sprintf
       "expected caret under column 0 (no crash on column 0), got:\n%s" rendered)
    (contains rendered (caret_pad 0))

let test_column_three_caret_under_third_column _ =
  let path = temp_file "reg-c01-col3" "  CONFIGURATION SECTION.\n" in
  let rendered =
    Cabol_parser.Error_report.format_error_with_context
      (error_info path 1 3 "Syntax error")
  in
  assert_bool
    (Printf.sprintf "expected caret under column 3, got:\n%s" rendered)
    (contains rendered (caret_pad 3));
  assert_bool
    (Printf.sprintf "expected the unified syntax help text, got:\n%s" rendered)
    (contains rendered "Check for missing keywords, operators, or punctuation")

let test_syntax_details_shape _ =
  let details =
    Cabol_parser.Syntax_helper.syntax_error_details "CONFIGURATION SECTION."
  in
  assert_bool
    (Printf.sprintf "details must carry the analysis text, got:\n%s" details)
    (contains details "Unexpected token or missing punctuation")

(* The CABOL-TARGET-MISSING semantic production reduces on the DATA
   lookahead, so the trigger carries a full body; CONFIGURATION sits at
   column 0, which is what drives the caret offset to -1. *)
let trigger_source =
  {|
IDENTIFICATION DIVISION.
CONTRACT-ID. reg-c01.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-A PIC X.

PROCEDURE DIVISION.
    MAIN.
        GO-BACK.

END CONTRACT reg-c01.
|}

let test_trigger_contract_diagnostic_renders _ =
  let path = temp_file "reg-c01-trigger" trigger_source in
  match Cabol_parser.Parse.parse_file path with
  | exception e ->
      assert_failure ("parse raised: " ^ Printexc.to_string e)
  | Ok _ ->
      assert_failure "trigger contract (no COMPILER-TARGET) must not parse"
  | Error err ->
      (* The defect fired at the renderer: the diagnostic lands on a
         column-0 position and its caret block must render, not raise
         Invalid_argument. *)
      assert_equal ~printer:string_of_int 0 err.column;
      assert_bool "expected the COMPILER-TARGET message"
        (contains err.message "COMPILER-TARGET");
      let rendered = Cabol_parser.Parse.format_error err in
      assert_bool
        (Printf.sprintf
           "rendered diagnostic must contain the caret line, got:\n%s"
           rendered)
        (contains rendered (caret_pad 0))

let () =
  run_test_tt_main
    ("reg-c01-column0-error"
    >::: [
           "column 0 renders caret at column 1"
           >:: test_column_zero_caret_at_first_column;
           "column 3 renders caret under column 3"
           >:: test_column_three_caret_under_third_column;
           "syntax details keep their shape"
           >:: test_syntax_details_shape;
           "trigger contract diagnostic renders"
           >:: test_trigger_contract_diagnostic_renders;
         ])
