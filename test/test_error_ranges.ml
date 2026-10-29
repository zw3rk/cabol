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
    (* D4 (user decision 2026-10-27): printed columns are 1-based. *)
    (contains rendered (Filename.basename path ^ ":2:5: Syntax error"));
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
  assert_equal ~printer:(fun s -> s) "no-such-file.cabol:10:16: Syntax error"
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

(* R1 (defects-review round 1): a syntax error from [Parse.parse_string]
   keeps the actual buffer line for the single renderer, so
   [Parse.format_error] shows the supplied line — whether or not a file
   of that name exists, and whatever such a file contains. Both cases
   failed before the fix: the nonexistent file lost the source/caret
   block, and the stale disk file rendered its own line instead. *)
let review_buffer =
  "IDENTIFICATION DIVISION.\nCONTRACT-ID. Test.\nBOGUS.\n"

let count_occurrences haystack needle =
  let n = String.length needle in
  let rec loop i acc =
    if i + n > String.length haystack then acc
    else if String.sub haystack i n = needle then loop (i + 1) (acc + 1)
    else loop (i + 1) acc
  in
  if n = 0 then 0 else loop 0 0

let check_buffer_diagnostic label filename =
  match Parse.parse_string ~filename review_buffer with
  | Ok _ -> assert_failure (label ^ ": buffer with BOGUS. must not parse")
  | Error err ->
      assert_equal ~printer:string_of_int ~msg:(label ^ ": line") 3
        err.Parse.line;
      assert_equal ~printer:string_of_int ~msg:(label ^ ": column") 5
        err.Parse.column;
      assert_equal
        ~printer:(function Some s -> s | None -> "<none>")
        ~msg:(label ^ ": code") (Some "CABOL-SYNTAX-ERROR")
        err.Parse.diagnostic_code;
      assert_equal ~printer:(fun s -> s) ~msg:(label ^ ": filename") filename
        err.Parse.filename;
      let rendered = Parse.format_error err in
      assert_equal ~printer:string_of_int
        ~msg:(label ^ ": exactly one header")
        1
        (count_occurrences rendered (filename ^ ":3:6: Syntax error"));
      assert_equal ~printer:string_of_int
        ~msg:(label ^ ": exactly one supplied source line")
        1
        (count_occurrences rendered "   3 | BOGUS.\n");
      assert_equal ~printer:string_of_int
        ~msg:(label ^ ": exactly one caret under column 5")
        1
        (count_occurrences rendered (caret_pad 5));
      assert_bool (label ^ ": disk content must never leak in")
        (not (contains rendered "STALE_DISK_CONTENT"));
      assert_bool (label ^ ": analysis details kept")
        (contains rendered "Unexpected token or missing punctuation");
      assert_bool (label ^ ": help text kept")
        (contains rendered
           "Check for missing keywords, operators, or punctuation")

let test_parse_string_nonexistent_filename_keeps_buffer_line _ =
  let path =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "r1-virtual-%d.cabol" (Unix.getpid ()))
  in
  (try Sys.remove path with Sys_error _ -> ());
  check_buffer_diagnostic "nonexistent-file" path

(* The stale file is reserved with [Filename.temp_file] and removed on every
   exit, including a failed assertion. *)
let test_parse_string_stale_disk_keeps_buffer_line _ =
  let path = Filename.temp_file "r1-stale-" ".cabol" in
  Fun.protect
    ~finally:(fun () -> try Sys.remove path with Sys_error _ -> ())
    (fun () ->
      let oc = open_out path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr oc)
        (fun () ->
          output_string oc "disk1\ndisk2\nSTALE_DISK_CONTENT\n";
          close_out oc);
      check_buffer_diagnostic "unsaved-buffer" path)

let suite =
  "Error Location Tests" >::: [
    "header, source line and caret on multi-line file"
    >:: test_header_source_and_caret_on_multi_line_file;
    "missing file renders single line"
    >:: test_missing_file_renders_single_line;
    "parse_string with nonexistent filename keeps the buffer line"
    >:: test_parse_string_nonexistent_filename_keeps_buffer_line;
    "parse_string with stale disk file keeps the buffer line"
    >:: test_parse_string_stale_disk_keeps_buffer_line;
    "test_syntax_error_help" >:: test_syntax_error_help;
    "test_compute_error_help" >:: test_compute_error_help;
    "occurs hint when times missing" >:: test_occurs_hint_when_times_missing;
    "no occurs hint when times present"
    >:: test_no_occurs_hint_when_times_present;
  ]

let () =
  run_test_tt_main suite
