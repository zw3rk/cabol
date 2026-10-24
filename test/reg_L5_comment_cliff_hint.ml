(** reg_L5 — 2026-09-12 review L5.

    Original repro: a '*' before column 20 starts a COBOL-style comment
    line, so an arithmetic '*' near the left margin silently comments out
    the rest of the line and the parse failure appears later as an
    unrelated syntax error. The error helper now detects an early '*' on
    the failing line and surfaces the comment-cliff rule in the
    suggestions.

    + the helper suggests the comment rule for an early-'*' line;
    − a '*' past column 20 must NOT trigger the suggestion (the rule is
      column-scoped);
    R the original repro shape (early '*' line produces the hint). *)

open OUnit2

let contains haystack needle =
  let n = String.length needle in
  let rec loop i =
    i + n <= String.length haystack
    && (String.sub haystack i n = needle || loop (i + 1))
  in
  n = 0 || loop 0

let suggestions_for line =
  (* suggestions_for_line is the engine the parser's error formatter
     uses (YAGNI-3 removed the uncalled get_context_help wrapper);
     exercise the early-star case through it. *)
  Cabol_parser.Syntax_helper.suggestions_for_line line

let test_early_star_suggests_comment_rule _ =
  let line = "  * 2 3 4 COMPUTE-X = 1" in
  match suggestions_for line with
  | [] -> assert_failure "early '*' must produce a suggestion"
  | suggestions ->
      assert_bool
        (Printf.sprintf "suggestions must mention the comment rule, got [%s]"
           (String.concat ";" suggestions))
        (List.exists
           (fun s -> contains s "comment line")
           suggestions)

let test_late_star_no_comment_suggestion _ =
  let line = "      COMPUTE-X = TOTAL * 2" in
  match suggestions_for line with
  | [] -> ()
  | suggestions ->
      assert_bool
        (Printf.sprintf "late '*' must not trigger the comment hint, got [%s]"
           (String.concat ";" suggestions))
      (not
         (List.exists
            (fun s -> contains s "comment line")
            suggestions))

(* DEF-C-10 revised (2026-10-02): a '*' AFTER tokens is MULTIPLY at any
   column — even before column 20 — so it must never trigger the comment
   hint. Only a leading '*' (first non-ws char) does. *)
let test_early_star_after_tokens_no_comment_suggestion _ =
  let line = "COMPUTE C = A * B" in
  match suggestions_for line with
  | [] -> ()
  | suggestions ->
      assert_bool
        (Printf.sprintf "'*' after tokens must not trigger the comment hint, got [%s]"
           (String.concat ";" suggestions))
        (not
           (List.exists
              (fun s -> contains s "comment line")
              suggestions))

let () =
  run_test_tt_main
    ("reg-l5-comment-cliff-hint"
    >::: [
           "early '*' suggests the comment rule" >:: test_early_star_suggests_comment_rule;
           "late '*' does not" >:: test_late_star_no_comment_suggestion;
           "early '*' after tokens does not (DEF-C-10 revised)"
           >:: test_early_star_after_tokens_no_comment_suggestion;
         ])
