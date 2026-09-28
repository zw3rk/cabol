(** reg_C01 — packet DEF-C-01: the error printers crashed on column-0
    diagnostics.

    Original repro: [Error_report.format_error_with_context] rendered the
    caret with [spaces (err.column - 1)]; a diagnostic whose column is 0
    (an unindented CONFIGURATION SECTION missing COMPILER-TARGET is raised
    at $startpos, parser.mly CABOL-TARGET-MISSING) computed
    [String.make (-1)] and escaped as an uncaught Invalid_argument —
    [main] catches only [Failure]. The same unclamped pattern lived in the
    function's two help lines and in [Syntax_helper.format_syntax_error].

    + a column-0 error renders the caret block with the caret at column 1;
    − a column-3 error still renders its caret under column 3;
    + [Syntax_helper.format_syntax_error] survives a column-0 position;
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

(* The rendered caret line for a diagnostic at 1-based column [column]:
     "     | " (7 chars) + (column - 1 clamped to >= 0) spaces + caret. *)
let caret_line column = "     | " ^ String.make (max 0 (column - 1)) ' ' ^ "^\n"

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
    (contains rendered (Filename.basename path ^ ":1:0: CONFIGURATION"));
  assert_bool
    (Printf.sprintf
       "expected caret at column 1 (no crash on column 0), got:\n%s" rendered)
    (contains rendered (caret_line 1))

let test_column_three_caret_under_third_column _ =
  let path = temp_file "reg-c01-col3" "  CONFIGURATION SECTION.\n" in
  let rendered =
    Cabol_parser.Error_report.format_error_with_context
      (error_info path 1 3 "Syntax error")
  in
  assert_bool
    (Printf.sprintf "expected caret under column 3, got:\n%s" rendered)
    (contains rendered (caret_line 3))

let test_syntax_helper_column_zero _ =
  let pos =
    { Lexing.pos_fname = "reg-c01.cabol";
      pos_lnum = 1; pos_bol = 0; pos_cnum = 0 }
  in
  let rendered =
    Cabol_parser.Syntax_helper.format_syntax_error
      "reg-c01.cabol" pos "Syntax error" "CONFIGURATION SECTION."
  in
  assert_bool
    (Printf.sprintf
       "format_syntax_error must render a column-0 caret, got:\n%s" rendered)
    (contains rendered (caret_line 1))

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
        (contains rendered (caret_line 1))

let () =
  run_test_tt_main
    ("reg-c01-column0-error"
    >::: [
           "column 0 renders caret at column 1"
           >:: test_column_zero_caret_at_first_column;
           "column 3 renders caret under column 3"
           >:: test_column_three_caret_under_third_column;
           "format_syntax_error survives column 0"
           >:: test_syntax_helper_column_zero;
           "trigger contract diagnostic renders"
           >:: test_trigger_contract_diagnostic_renders;
         ])
