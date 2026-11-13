(** reg_LDC1 — LD-C1 (user decision 2026-11-13, r2 revision): a `*`
    comment line inside an unfinished statement is a located PARSE-044
    refusal.

    Definition under test (lexer token-context pass; src/parser/lexer.mll
    [note_token]/[ld_star_refuses]): a line-start `*` (not `*>`) is
    refused iff (i) the previous significant token is an operator or
    `=`/`(` requiring an operand, or (ii) it ends an operand in a
    COMPUTE right-hand side or an arithmetic/relational expression
    (an operator, COMPUTE `=`, or comparison seen since the expression
    started). The refusal fires whatever the `*` line's text is
    (number, variable, signed, prose, bare `*`). Anything that cannot
    continue with `*` stays a comment exactly as before: MOVE
    destinations, completed verbs, periods, paragraph/division
    boundaries, bare WHEN/IF operands with no operator yet, and the
    `*>` digraph anywhere (the documented escape hatch).

    + `COMPUTE N = I + 1` / `* 7.` refuses PARSE-044 at the `*`;
    + `COMPUTE N = I` / `* B.` (declared variable), `* +7.`, `* 7`
      with the period on the next line, `* 7. *> c` refuse;
    + `COMPUTE N = 3 +` / `* 7.` (and prose) refuses;
    + `IF I = 3` / `* note` refuses; `COMPUTE N = (I)` / `* N.` refuses;
    - `MOVE 3 TO N` / `* 7.` (inside IF/EVALUATE) stays a comment;
    - `* 7.` after a period, at file start, after ELSE, or after `*>`;
    - bare WHEN/IF operands (`WHEN 1`, `IF N`), `WHEN A THRU B`,
      parenthesised conditions `IF (I = 1)` stay comments;
    - COPY expansion: refusal maps to the copybook line (including an
      unfinished-operator copybook); comments between statements inside
      a copybook still expand. *)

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

(* R2: bare `*` and numbered-list prose after a complete COMPUTE
   right-hand side refuse — the expression could still continue with
   `*` (review B3/CU-081 shape; corpus moved to `*>`). *)
let test_numbered_prose_after_compute_refuses _ =
  let err =
    err_of "       MOVE 3 TO I.\n       COMPUTE N = WS-BANK-OUT-ADA - WS-BANK-IN-ADA\n      *\n      *    3. An account output always exists.\n"
  in
  assert_equal ~printer:(fun s -> s) "PARSE-044" (code_of err)

(* R2: the `*>` escape hatch keeps the same comment compiling. *)
let test_numbered_prose_escape_gt_ok _ =
  ok_of "numbered-escape"
    "       MOVE 3 TO I.\n       COMPUTE N = WS-BANK-OUT-ADA - WS-BANK-IN-ADA\n      *>\n      *>    3. An account output always exists.\n      *>       datum.\n      *>\n       GOBACK RETURNING N.\n"

(* R2: identifier content after an operand refuses whatever the text
   is (review B3: `* B.` with a declared variable silently dropped
   `* B` on BASE). *)
let test_ident_dot_after_operand_refuses _ =
  let err =
    err_of "       MOVE 3 TO I.\n       COMPUTE N = I + 1\n           * datum.\n       GOBACK RETURNING N.\n"
  in
  assert_equal ~printer:(fun s -> s) "PARSE-044" (code_of err)

(* R2: `* 7` with the period on the next line refuses (review B3). *)
let test_star_7_without_dot_refuses _ =
  let err =
    err_of "       MOVE 3 TO I.\n       COMPUTE N = I + 1\n           * 7\n       .\n       GOBACK RETURNING N.\n"
  in
  assert_equal ~printer:(fun s -> s) "PARSE-044" (code_of err)

(* R2: `* J.` after an operand refuses (review B3 variable shape). *)
let test_star_ident_after_operand_refuses _ =
  let err =
    err_of "       MOVE 3 TO I.\n       COMPUTE N = I + 1\n           * J.\n       GOBACK RETURNING N.\n"
  in
  assert_equal ~printer:(fun s -> s) "PARSE-044" (code_of err)

(* R2: a declared variable continuation refuses (review B3 minimal:
   `COMPUTE N = I` / `* B.`). *)
let test_star_declared_variable_after_operand_refuses _ =
  let err =
    err_of "       MOVE 3 TO I.\n       COMPUTE N = I\n           * I.\n       GOBACK RETURNING N.\n"
  in
  assert_equal ~printer:(fun s -> s) "PARSE-044" (code_of err)

(* R2: a signed continuation refuses (review B3 `* +7.`). *)
let test_star_signed_after_operand_refuses _ =
  let err =
    err_of "       MOVE 3 TO I.\n       COMPUTE N = I\n           * +7.\n       GOBACK RETURNING N.\n"
  in
  assert_equal ~printer:(fun s -> s) "PARSE-044" (code_of err)

(* R2: an inline-`*>` tail does not save the line (review B3
   `* 7. *> c`). *)
let test_star_7_inline_gt_after_operand_refuses _ =
  let err =
    err_of "       MOVE 3 TO I.\n       COMPUTE N = I\n           * 7. *> c\n       GOBACK RETURNING N.\n"
  in
  assert_equal ~printer:(fun s -> s) "PARSE-044" (code_of err)

(* R2: a trailing underscore is still a refusal — the rule no longer
   reads the comment's text at all. *)
let test_star_trailing_underscore_refuses _ =
  let err =
    err_of "       MOVE 3 TO I.\n       COMPUTE N = I + 1\n           * 7_.\n       GOBACK RETURNING N.\n"
  in
  assert_equal ~printer:(fun s -> s) "PARSE-044" (code_of err)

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

(* R2: after an operator the statement is unfinished whatever the
   `*` line says — PARSE-044 (review R1; the old syntax-error twin
   is retired). *)
let test_star_7_after_plus_refuses _ =
  let err =
    err_of "       MOVE 3 TO I.\n       COMPUTE N = I +\n           * 7.\n       GOBACK RETURNING N.\n"
  in
  assert_equal ~printer:(fun s -> s) "PARSE-044" (code_of err)

(* R2: prose after an operator refuses too (review R1). *)
let test_star_prose_after_plus_refuses _ =
  let err =
    err_of "       MOVE 3 TO I.\n       COMPUTE N = I +\n           * note\n       1.\n       GOBACK RETURNING N.\n"
  in
  assert_equal ~printer:(fun s -> s) "PARSE-044" (code_of err)

(* R2: after `(` an operand is required (rule (i)). *)
let test_star_after_lparen_refuses _ =
  let err =
    err_of "       MOVE 3 TO I.\n       COMPUTE N = (\n           * I).\n       GOBACK RETURNING N.\n"
  in
  assert_equal ~printer:(fun s -> s) "PARSE-044" (code_of err)

(* R2 B1: a numeric comment after a COMPLETE statement stays a
   comment — even inside IF, where the statements are period-less. *)
let test_star_7_after_move_in_if_is_comment _ =
  ok_of "move-in-if"
    "       MOVE 3 TO I.\n       IF I = 3\n           MOVE 1 TO N\n           * 7.\n           MOVE 2 TO N\n       END-IF.\n       GOBACK RETURNING N.\n"

(* R2 B1: the same completed-statement shape inside EVALUATE. *)
let test_star_7_after_move_in_evaluate_is_comment _ =
  ok_of "move-in-eval"
    "       MOVE 3 TO I.\n       EVALUATE I\n       WHEN 1\n           MOVE 1 TO N\n           * 7.\n           MOVE 2 TO N\n       WHEN OTHER\n           MOVE 3 TO N\n       END-EVALUATE.\n       GOBACK RETURNING N.\n"

(* R2: a bare WHEN operand is a complete value, not an underway
   expression — the comment stands. *)
let test_star_prose_after_when_bare_is_comment _ =
  ok_of "when-bare"
    "       MOVE 3 TO I.\n       EVALUATE I\n       WHEN 1\n           * one\n           MOVE 1 TO N\n       WHEN OTHER\n           MOVE 2 TO N\n       END-EVALUATE.\n       GOBACK RETURNING N.\n"

(* R2: `WHEN A THRU B` is a complete range — the comment stands. *)
let test_star_prose_after_when_thru_is_comment _ =
  ok_of "when-thru"
    "       MOVE 3 TO I.\n       EVALUATE I\n       WHEN 1 THRU 3\n           * small\n           MOVE 1 TO N\n       WHEN OTHER\n           MOVE 2 TO N\n       END-EVALUATE.\n       GOBACK RETURNING N.\n"

(* R2: a bare IF operand is a complete condition — the comment
   stands. *)
let test_star_prose_after_if_bare_is_comment _ =
  ok_of "if-bare"
    "       MOVE 3 TO I.\n       IF N\n           * note\n           MOVE 1 TO N\n       END-IF.\n       GOBACK RETURNING N.\n"

(* R2: a parenthesised condition closes the expression — the comment
   stands (`*` cannot continue a closed condition). *)
let test_star_prose_after_cond_paren_is_comment _ =
  ok_of "cond-paren"
    "       MOVE 3 TO I.\n       IF (I = 1)\n           * note\n           MOVE 1 TO N\n       END-IF.\n       GOBACK RETURNING N.\n"

(* R2: after a relational comparison the expression could continue
   with `*` — refusal. *)
let test_star_prose_after_if_compare_refuses _ =
  let err =
    err_of "       MOVE 3 TO I.\n       IF I = 3\n           * note\n           MOVE 1 TO N\n       END-IF.\n       GOBACK RETURNING N.\n"
  in
  assert_equal ~printer:(fun s -> s) "PARSE-044" (code_of err)

(* R2: `IS EQUAL TO` tails refuse after the right operand. *)
let test_star_prose_after_is_equal_to_refuses _ =
  let err =
    err_of "       MOVE 3 TO I.\n       IF I IS EQUAL TO 3\n           * note\n           MOVE 1 TO N\n       END-IF.\n       GOBACK RETURNING N.\n"
  in
  assert_equal ~printer:(fun s -> s) "PARSE-044" (code_of err)

(* R2: a WHEN condition refuses after its right operand. *)
let test_star_prose_after_when_compare_refuses _ =
  let err =
    err_of "       MOVE 3 TO I.\n       EVALUATE I\n       WHEN I = 1\n           * one\n           MOVE 1 TO N\n       WHEN OTHER\n           MOVE 2 TO N\n       END-EVALUATE.\n       GOBACK RETURNING N.\n"
  in
  assert_equal ~printer:(fun s -> s) "PARSE-044" (code_of err)

(* R2: a parenthesised arithmetic operand still continues with `*`. *)
let test_star_after_arith_paren_refuses _ =
  let err =
    err_of "       MOVE 3 TO I.\n       COMPUTE N = (I)\n           * N.\n       GOBACK RETURNING N.\n"
  in
  assert_equal ~printer:(fun s -> s) "PARSE-044" (code_of err)

(* R2: the `*>` escape hatch on a complete COMPUTE compiles. *)
let test_star_gt_after_compute_is_comment _ =
  ok_of "compute-escape"
    "       MOVE 3 TO I.\n       COMPUTE N = I\n           *> N.\n       GOBACK RETURNING N.\n"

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

(* R2: an unfinished operator inside a copybook refuses at the
   copybook line (review R1 COPY probe). *)
let test_copy_unfinished_plus_refuses_at_copybook_line _ =
  let _book =
    write_file "reg-ldc1-plus.cpy" "       COMPUTE N = I +\n           * 7.\n       1.\n"
  in
  let main =
    write_file "reg-ldc1-copy-plus.cabol"
      (prelude ^ "       MOVE 3 TO I.\n       COPY reg-ldc1-plus.\n       GOBACK RETURNING N.\n" ^ epilogue)
  in
  let dir = Filename.dirname main in
  match Cabol_parser.Parse.parse_file ~copy_dirs:[ dir ] main with
  | Ok _ -> assert_failure "expected a PARSE-044 Error"
  | Error e ->
      assert_equal ~printer:(fun s -> s) "PARSE-044" (code_of e);
      assert_equal ~printer:string_of_int 2 e.Cabol_parser.Parse.line

(* ---------- executable value cells (accepted programs) ---------- *)

module Backend = Cabol_backend
module Opt = Cabol_common.Optimization_level

let pluc_bin =
  "/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc"

let require_pluc () =
  if Sys.command (Printf.sprintf "test -x %s" (Filename.quote pluc_bin)) <> 0
  then
    assert_failure
      "reg_LDC1_star_comment value cells require the exact pluc binary; \
       refusing to silently skip"

let compile_uplc ~label ~source level =
  require_pluc ();
  match Cabol_parser.Parse.parse_string ~filename:(label ^ ".cabol") source with
  | Error err ->
      assert_failure
        (Printf.sprintf "%s: unexpected parse error: %s" label
           (Cabol_parser.Parse.format_error err))
  | Ok program -> (
      let cps =
        try
          Cabol_cps.Transform.transform_program_with_locations
            ~optimization:(Some level) program
        with Cabol_cps.Transform_error.Error err ->
          assert_failure
            (Printf.sprintf "%s: unexpected lowering refusal: %s" label
               (Cabol_cps.Transform_error.to_string err))
      in
      let cps_term, _ = cps in
      let field_info =
        Cabol_cps.Field_analysis.analyze_program program cps_term
      in
      let input : Backend.Backend_input.t =
        {
          program = cps_term;
          source_files =
            [ { path = label ^ ".cabol"; content = Some source } ];
          field_strategy = Backend.Backend_input.Cabol_fields field_info;
          language_id = "cabol";
          language_version = "0.0.0";
          purpose = None;
          source_map_locs = None;
        }
      in
      let config =
        { (Backend.Backend_config.default ()) with optimization = level }
      in
      let outcome = Backend.Compile.compile_from_cps config input in
      match outcome.artifacts with
      | Some arts -> arts.Backend.Backend_artifacts.uplc_text
      | None ->
          assert_failure
            (Printf.sprintf "%s: backend produced no artifacts: %s" label
               (String.concat "; "
                  (List.map Backend.Diagnostic.to_string
                     outcome.diagnostics))))

let eval_int ~label uplc =
  let uplc_path = Filename.temp_file "reg_ldc1_" ".uplc" in
  Fun.protect
    ~finally:(fun () -> try Sys.remove uplc_path with Sys_error _ -> ())
    (fun () ->
      let oc = open_out_bin uplc_path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr oc)
        (fun () -> output_string oc uplc);
      let cmd =
        Printf.sprintf "%s --timeout 15 %s --arg '(con data (I 0))'"
          (Filename.quote pluc_bin) (Filename.quote uplc_path)
      in
      let ic = Unix.open_process_in cmd in
      let out =
        Fun.protect
          ~finally:(fun () -> ignore (Unix.close_process_in ic))
          (fun () ->
            let buf = Buffer.create 256 in
            (try
               while true do
                 Buffer.add_string buf (input_line ic ^ "\n")
               done
             with End_of_file -> ());
            Buffer.contents buf)
      in
      (* pluc prints `(program 1.1.0 (con integer n))` for an integer
         result (or `(con data (I n))` for data). *)
      let read_after out k =
        let j = ref k in
        let nlen = String.length out in
        while !j < nlen && out.[!j] >= '0' && out.[!j] <= '9' do
          incr j
        done;
        if !j = k then None
        else Some (int_of_string (String.sub out k (!j - k)))
      in
      let nlen = String.length out in
      let needles = [ "(I "; "integer " ] in
      let rec find i =
        if i >= nlen then
          assert_failure
            (Printf.sprintf "%s: no integer in pluc output: %s" label
               (String.sub out 0 (min 200 nlen)))
        else
          match
            List.find_map
              (fun needle ->
                let mlen = String.length needle in
                if i + mlen <= nlen && String.sub out i mlen = needle then
                  read_after out (i + mlen)
                else None)
              needles
          with
          | Some n -> n
          | None -> find (i + 1)
      in
      find 0)

(* Value cells use a linkage-free contract (as in the review minimal
   programs): with a LINKAGE SECTION present the script-context gate
   needs a full context argument, while the bare `(con data (I 0))`
   argument suffices here. *)
let value_prelude =
  "IDENTIFICATION DIVISION.\n"
  ^ "CONTRACT-ID. LDC1.\n"
  ^ "ENVIRONMENT DIVISION.\n"
  ^ "CONFIGURATION SECTION.\n"
  ^ "COMPILER-TARGET. CARDANO-UPLC-V3.\n"
  ^ "DATA DIVISION.\n"
  ^ "WORKING-STORAGE SECTION.\n"
  ^ "01 N PIC 9(5) VALUE 0.\n"
  ^ "01 I PIC 9(5) VALUE 0.\n"
  ^ "PROCEDURE DIVISION.\n"
  ^ "MAIN-LOGIC.\n"

let value_epilogue = "END CONTRACT LDC1.\n"

let check_value ~label body expected =
  List.iter
    (fun level ->
      let uplc =
        compile_uplc ~label:(label ^ "--"
                                     ^ Cabol_common.Optimization_level.to_string
                                         level)
          ~source:(value_prelude ^ body ^ value_epilogue) level
      in
      let got = eval_int ~label uplc in
      assert_equal ~printer:string_of_int expected got)
    [ Opt.default; Opt.O1 ]

(* Review minimal completed_if: IF N = 0 / MOVE 3 TO N / * 7. /
   ADD 1 TO N evaluates to 4. *)
let test_value_completed_if _ =
  check_value ~label:"completed-if"
    "       IF I = 0\n           MOVE 3 TO N\n           * 7.\n           ADD 1 TO N\n       END-IF.\n       GOBACK RETURNING N.\n"
    4

(* A numeric comment after a completed MOVE evaluates through. *)
let test_value_move_comment_add _ =
  check_value ~label:"move-comment"
    "       MOVE 3 TO N\n           * 7.\n       ADD 1 TO N.\n       GOBACK RETURNING N.\n"
    4

(* The `*>` escape hatch on a complete COMPUTE evaluates through. *)
let test_value_compute_escape _ =
  check_value ~label:"compute-escape"
    "       COMPUTE N = I + 1.\n           *> 7.\n       GOBACK RETURNING N.\n"
    1

(* Same-line `*` stays multiplication. *)
let test_value_same_line_multiply _ =
  check_value ~label:"same-line-mul"
    "       MOVE 3 TO I.\n       COMPUTE N = I * I.\n       GOBACK RETURNING N.\n"
    9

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
           "bare `*`/prose after a complete COMPUTE refuses"
           >:: test_numbered_prose_after_compute_refuses;
           "numbered prose via `*>` still compiles"
           >:: test_numbered_prose_escape_gt_ok;
           "`* datum.` after an operand refuses"
           >:: test_ident_dot_after_operand_refuses;
           "`* 7` with the period on the next line refuses"
           >:: test_star_7_without_dot_refuses;
           "`* J.` after an operand refuses"
           >:: test_star_ident_after_operand_refuses;
           "declared `* I.` after an operand refuses"
           >:: test_star_declared_variable_after_operand_refuses;
           "`* +7.` after an operand refuses"
           >:: test_star_signed_after_operand_refuses;
           "`* 7. *> c` after an operand refuses"
           >:: test_star_7_inline_gt_after_operand_refuses;
           "`* 7_.` refuses (no text reading)"
           >:: test_star_trailing_underscore_refuses;
           "`* 7.` after ELSE is a comment"
           >:: test_star_7_after_else_is_comment;
           "comment between statements inside an IF block"
           >:: test_comment_between_statements_in_if;
           "`* 7.` after `+` refuses PARSE-044"
           >:: test_star_7_after_plus_refuses;
           "prose after `+` refuses PARSE-044"
           >:: test_star_prose_after_plus_refuses;
           "`*` after `(` refuses PARSE-044"
           >:: test_star_after_lparen_refuses;
           "`* 7.` after MOVE in IF is a comment"
           >:: test_star_7_after_move_in_if_is_comment;
           "`* 7.` after MOVE in EVALUATE is a comment"
           >:: test_star_7_after_move_in_evaluate_is_comment;
           "prose after bare WHEN is a comment"
           >:: test_star_prose_after_when_bare_is_comment;
           "prose after WHEN THRU is a comment"
           >:: test_star_prose_after_when_thru_is_comment;
           "prose after bare IF operand is a comment"
           >:: test_star_prose_after_if_bare_is_comment;
           "prose after `(cond)` is a comment"
           >:: test_star_prose_after_cond_paren_is_comment;
           "prose after IF comparison refuses"
           >:: test_star_prose_after_if_compare_refuses;
           "prose after IS EQUAL TO refuses"
           >:: test_star_prose_after_is_equal_to_refuses;
           "prose after WHEN condition refuses"
           >:: test_star_prose_after_when_compare_refuses;
           "`* N.` after `(I)` refuses"
           >:: test_star_after_arith_paren_refuses;
           "`*> N.` after COMPUTE is a comment"
           >:: test_star_gt_after_compute_is_comment;
           "COPY: comment between statements expands"
           >:: test_copy_comment_between_statements_expands;
           "COPY: `* 7.` refuses at the copybook line"
           >:: test_copy_star_7_refuses_at_copybook_line;
           "COPY: unfinished `+` refuses at the copybook line"
           >:: test_copy_unfinished_plus_refuses_at_copybook_line;
           "value: completed IF with numeric comment evaluates to 4"
           >:: test_value_completed_if;
           "value: MOVE comment ADD evaluates to 4"
           >:: test_value_move_comment_add;
           "value: COMPUTE with `*>` escape evaluates to 1"
           >:: test_value_compute_escape;
           "value: same-line `*` multiplies to 9"
           >:: test_value_same_line_multiply;
         ])
