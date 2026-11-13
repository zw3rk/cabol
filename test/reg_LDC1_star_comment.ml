(** reg_LDC1 — LD-C1 (user decision 2026-11-13): a `*` comment line inside
    an unfinished statement is a located PARSE-044 refusal.

    Definition under test (lexer-only; src/parser/lexer.mll): a
    line-start `*` (not `*>`) is refused iff (a) the previous
    significant token ends a value ([is_value_producing_token]: the
    same set that makes a following `-digits` read as subtraction) AND
    (b) the rest of the line is exactly an optional `-`, an integer
    literal, and the sentence period. Everything else stays a comment:
    prose and numbered lists after WHEN/ELSE/END-IF/conditions and
    period-less statements, bare `*` lines, comments after a period or
    at file start, identifier content (`* datum.`), and the `*>`
    digraph anywhere.

    + `COMPUTE N = I + 1` / `* 7.` refuses PARSE-044 at the `*`;
    - `* 7.` after a period, at file start, or after `*>`;
    - prose/numbered/bare-`*` comments after unfinished lines;
    - `* J.`, `* 7` (no dot), `* 7_.` after an operand;
    - `* 7.` after a non-value token (ELSE/END-IF/operator);
    - COPY expansion: refusal maps to the copybook line; comments
      between statements inside a copybook still expand. *)

open OUnit2

let prelude =
  {|IDENTIFICATION DIVISION.
CONTRACT-ID. LDC1.
SCRIPT-PURPOSE. SPENDING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
COMPILER-TARGET. CARDANO-UPLC-V3.
DATA DIVISION.
WORKING-STORAGE SECTION.
01 N PIC 9(5) VALUE 0.
01 I PIC 9(5) VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 INPUT-N PIC 9(5).
15 INPUT-M PIC 9(5).
PROCEDURE DIVISION.
MAIN-LOGIC.
|}

let epilogue = "END CONTRACT LDC1.\n"

let parse_string source =
  Cabol_parser.Parse.parse_string ~filename:"ldc1.cabol" source

let err_of source =
  match parse_string (prelude ^ source ^ epilogue) with
  | Error e -> e
  | Ok _ -> assert_failure "expected a parse Error"

let ok_of label source =
  match parse_string (prelude ^ source ^ epilogue) with
  | Ok _ -> ()
  | Error e ->
      assert_failure
        (Printf.sprintf "%s: expected Ok, got [%s] %s"
           label
           (match e.Cabol_parser.Parse.diagnostic_code with
           | Some c -> c
           | None -> "<no code>")
           e.Cabol_parser.Parse.message)

let code_of err =
  match err.Cabol_parser.Parse.diagnostic_code with
  | Some c -> c
  | None -> "<no code>"

(* The motivating defect: the continuation line is refused, located at
   the `*` (line 22, column 12 1-based). *)
let test_compute_star_operand_refuses _ =
  let err =
    err_of "       MOVE 3 TO I.\n       COMPUTE N = I + 1\n           * 7.\n       GOBACK RETURNING N.\n"
  in
  assert_equal ~printer:(fun s -> s) "PARSE-044" (code_of err);
  assert_equal ~printer:string_of_int 23 err.Cabol_parser.Parse.line;
  assert_equal ~printer:string_of_int 12
    (err.Cabol_parser.Parse.column + 1);
  assert_bool "message names the unfinished statement"
    (let msg = err.Cabol_parser.Parse.message in
     let needle = "unfinished statement" in
     let n = String.length needle in
     let rec loop i =
       i + n <= String.length msg
       && (String.sub msg i n = needle || loop (i + 1))
     in
     loop 0);
  assert_bool "message names the *> escape hatch"
    (let msg = err.Cabol_parser.Parse.message in
     let needle = "*>" in
     let n = String.length needle in
     let rec loop i =
       i + n <= String.length msg
       && (String.sub msg i n = needle || loop (i + 1))
     in
     loop 0)

(* Negative twin: the same shape after an identifier operand. *)
let test_compute_ident_operand_star_7_refuses _ =
  let err =
    err_of "       MOVE 3 TO I.\n       COMPUTE N = I + WS-X\n           * 7.\n       GOBACK RETURNING N.\n"
  in
  (* WS-X is undeclared, but the lexer fires before checking. *)
  assert_equal ~printer:(fun s -> s) "PARSE-044" (code_of err)

(* Negative twin: parenthesised operand, and a negative literal. *)
let test_compute_rparen_operand_star_neg7_refuses _ =
  let err =
    err_of "       MOVE 3 TO I.\n       COMPUTE N = (I + 1)\n           * -7.\n       GOBACK RETURNING N.\n"
  in
  assert_equal ~printer:(fun s -> s) "PARSE-044" (code_of err)

(* Boundary: after the period the sentence is finished — comment. *)
let test_star_7_after_period_is_comment _ =
  ok_of "period" "       MOVE 3 TO I.\n       COMPUTE N = I + 1.\n           * 7.\n       GOBACK RETURNING N.\n"

(* Boundary: at file start there is no unfinished statement. *)
let test_star_7_at_file_start_is_comment _ =
  match
    parse_string
      ("* 7.\n" ^ prelude
     ^ "       MOVE 3 TO I.\n       COMPUTE N = I + 1.\n       GOBACK RETURNING N.\n"
      ^ epilogue)
  with
  | Ok _ -> ()
  | Error e ->
      assert_failure
        (Printf.sprintf "file-start `* 7.` must parse, got [%s] %s"
           (code_of e) e.Cabol_parser.Parse.message)

(* Boundary: the *> digraph never refuses, even mid-statement. *)
let test_star_gt_mid_statement_is_comment _ =
  ok_of "*>" "       MOVE 3 TO I.\n       COMPUTE N = I + 1\n           *> 7.\n       GOBACK RETURNING N.\n"

(* Boundary: numbered-list prose after a period-less COMPUTE. *)
let test_numbered_prose_after_compute_is_comment _ =
  ok_of "numbered"
    "       MOVE 3 TO I.\n       COMPUTE N = WS-BANK-OUT-ADA - WS-BANK-IN-ADA\n      *\n      *    3. An account output always exists.\n      *       datum.\n      *\n       GOBACK RETURNING N.\n"

(* Boundary: identifier content after an operand (CU-081 `* datum.`). *)
let test_ident_dot_after_operand_is_comment _ =
  ok_of "ident-dot"
    "       MOVE 3 TO I.\n       COMPUTE N = I + 1\n           * datum.\n       GOBACK RETURNING N.\n"

(* Boundary: `* 7` without the period is not a continuation. *)
let test_star_7_without_dot_is_comment _ =
  ok_of "no-dot"
    "       MOVE 3 TO I.\n       COMPUTE N = I + 1\n           * 7\n       GOBACK RETURNING N.\n"

(* Boundary: `* J.` after an operand stays a comment (documented
   residual: an unknown identifier would fail loudly at check time,
   while corpus prose such as `* datum.` must keep compiling). *)
let test_star_ident_after_operand_is_comment _ =
  ok_of "ident"
    "       MOVE 3 TO I.\n       COMPUTE N = I + 1\n           * J.\n       GOBACK RETURNING N.\n"

(* Boundary: a trailing underscore is not an integer literal. *)
let test_star_trailing_underscore_is_comment _ =
  ok_of "underscore"
    "       MOVE 3 TO I.\n       COMPUTE N = I + 1\n           * 7_.\n       GOBACK RETURNING N.\n"

(* Boundary: after a non-value token there is no multiplication
   reading — the comment stands (here ELSE). *)
let test_star_7_after_else_is_comment _ =
  ok_of "else"
    "       MOVE 3 TO I.\n       IF I = 3\n           MOVE 1 TO N\n       ELSE\n           * 7.\n           MOVE 2 TO N\n       END-IF.\n       GOBACK RETURNING N.\n"

(* Boundary: comments between statements inside an IF block. Like COBOL,
   CABOL sentences carry a single terminating period (at END-IF), so the
   statements inside are period-less; the `*` line follows the operand
   N yet stays a comment because its content is prose. *)
let test_comment_between_statements_in_if _ =
  ok_of "if-block"
    "       MOVE 3 TO I.\n       IF I = 3\n           MOVE 1 TO N\n           * between statements\n           MOVE 2 TO N\n       END-IF.\n       GOBACK RETURNING N.\n"

(* Boundary: after an operator the `*` cannot be multiplication, so it
   stays a comment — the program still fails, but with the ordinary
   syntax error, never PARSE-044. *)
let test_star_7_after_plus_is_syntax_error _ =
  let err =
    err_of "       MOVE 3 TO I.\n       COMPUTE N = I +\n           * 7.\n       GOBACK RETURNING N.\n"
  in
  assert_equal ~printer:(fun s -> s) "CABOL-SYNTAX-ERROR" (code_of err)

(* COPY boundary: a comment between statements inside a copybook
   expands; `* 7.` after an operand refuses at the copybook line. *)
let tmp_dir = Filename.get_temp_dir_name ()

let write_file name content =
  let path = Filename.concat tmp_dir name in
  let oc = open_out path in
  output_string oc content;
  close_out oc;
  path

let test_copy_comment_between_statements_expands _ =
  let _book =
    write_file "reg-ldc1-book.cpy"
      "       COMPUTE N = I + 1.\n      * between statements\n       COMPUTE N = N + 1.\n"
  in
  let main =
    write_file "reg-ldc1-copy-ok.cabol"
      (prelude ^ "       MOVE 3 TO I.\n       COPY reg-ldc1-book.\n       GOBACK RETURNING N.\n" ^ epilogue)
  in
  let dir = Filename.dirname main in
  match Cabol_parser.Parse.parse_file ~copy_dirs:[ dir ] main with
  | Ok _ -> ()
  | Error e ->
      assert_failure
        (Printf.sprintf "COPY comment must expand, got [%s] %s" (code_of e)
           e.Cabol_parser.Parse.message)

let test_copy_star_7_refuses_at_copybook_line _ =
  let _book =
    write_file "reg-ldc1-numb.cpy" "       COMPUTE N = I + 1\n           * 7.\n"
  in
  let main =
    write_file "reg-ldc1-copy-bad.cabol"
      (prelude ^ "       MOVE 3 TO I.\n       COPY reg-ldc1-numb.\n       GOBACK RETURNING N.\n" ^ epilogue)
  in
  let dir = Filename.dirname main in
  match Cabol_parser.Parse.parse_file ~copy_dirs:[ dir ] main with
  | Ok _ -> assert_failure "expected a PARSE-044 Error"
  | Error e ->
      assert_equal ~printer:(fun s -> s) "PARSE-044" (code_of e);
      assert_bool "refusal maps to the copybook"
        (let f = e.Cabol_parser.Parse.filename in
         let n = String.length "reg-ldc1-numb.cpy" in
         String.length f >= n
         && String.sub f (String.length f - n) n = "reg-ldc1-numb.cpy");
      assert_equal ~printer:string_of_int 2 e.Cabol_parser.Parse.line

let () =
  run_test_tt_main
    ("reg-ldc1-star-comment"
    >::: [
           "COMPUTE operand + `* 7.` refuses PARSE-044 at the `*`"
           >:: test_compute_star_operand_refuses;
           "`* 7.` after an identifier operand refuses"
           >:: test_compute_ident_operand_star_7_refuses;
           "`* -7.` after a parenthesised operand refuses"
           >:: test_compute_rparen_operand_star_neg7_refuses;
           "`* 7.` after a period is a comment"
           >:: test_star_7_after_period_is_comment;
           "`* 7.` at file start never refuses PARSE-044"
           >:: test_star_7_at_file_start_is_comment;
           "`*> 7.` mid-statement is a comment"
           >:: test_star_gt_mid_statement_is_comment;
           "numbered prose after a period-less COMPUTE is a comment"
           >:: test_numbered_prose_after_compute_is_comment;
           "`* datum.` after an operand is a comment"
           >:: test_ident_dot_after_operand_is_comment;
           "`* 7` without the period is a comment"
           >:: test_star_7_without_dot_is_comment;
           "`* J.` after an operand is a comment"
           >:: test_star_ident_after_operand_is_comment;
           "`* 7_.` is a comment"
           >:: test_star_trailing_underscore_is_comment;
           "`* 7.` after ELSE is a comment"
           >:: test_star_7_after_else_is_comment;
           "comment between statements inside an IF block"
           >:: test_comment_between_statements_in_if;
           "`* 7.` after `+` is a syntax error, not PARSE-044"
           >:: test_star_7_after_plus_is_syntax_error;
           "COPY: comment between statements expands"
           >:: test_copy_comment_between_statements_expands;
           "COPY: `* 7.` refuses at the copybook line"
           >:: test_copy_star_7_refuses_at_copybook_line;
         ])
