(** reg_C07 — packet DEF-C-07/C-10: two lexer column bugs.

    DEF-C-07: [pic_clause]'s period push-back rewound [lex_curr_pos] but
    not [lex_curr_p.pos_cnum], so every subsequent token on the line
    reported a +1 column drift (the correct dual-rewind pattern already
    existed in the '-' rule).

    DEF-C-10: the '*' rule measured the comment area with [lex_curr_p]
    — the position AFTER the '*' — so a '*' starting at column 19 ended
    at column 20, failed the [< 20] check, and lexed as MULTIPLY. The
    level-number rules already documented this trap and used
    [lex_start_p].

    + after "PIC 9(4)." the next same-line data entry's AST loc reports
      its true start column (18), not 19;
    + a '*' at column 19 starts a comment line;
    − a '*' at column 20+ in expression position is still MULTIPLY. *)

open OUnit2
open Cabol_common.Ast

let parse prog =
  match Cabol_parser.Parse.parse_string ~filename:"reg-c07.cabol" prog with
  | Ok p -> p
  | Error e -> assert_failure ("parse: " ^ Cabol_parser.Parse.format_error e)

(* DEF-C-07: "01 WS-A PIC 9(4). 01 WS-B" — the pic_clause rule pushes the
   trailing period back into the buffer. With only [lex_curr_pos] rewound
   (the old code), the reported [lex_curr_p.pos_cnum] stayed at the end of
   the consumed lexeme (17) and the pushed-back DOT's [lex_start_p]
   reported 17 instead of 16 — a +1 column drift on the very next token.
   Positions measured directly off the lexer, as the parse-level locs
   ($startpos(name)) self-correct one token later. *)
let test_pic_period_pushback_keeps_columns _ =
  let lexbuf =
    Cabol_parser.Lexer.from_string "reg-c07.cabol" "01 WS-A PIC 9(4). 01 WS-B"
  in
  let rec next_picture () =
    let tok = Cabol_parser.Lexer.next_token lexbuf in
    match tok with
    | Cabol_parser.Parser.PICTURE_STRING ps -> ps
    | Cabol_parser.Parser.EOF -> assert_failure "no PICTURE_STRING token"
    | _ -> next_picture ()
  in
  let pic = next_picture () in
  assert_equal ~printer:(fun s -> s) "9(4)" pic;
  (* The pushed-back period must be reflected in the reported position:
     the picture token ends at buffer offset 16 (before the period), and
     the following DOT starts at 16, not 17. *)
  assert_equal ~printer:string_of_int 16 lexbuf.lex_curr_p.pos_cnum
    ~msg:"DEF-C-07: pic token end position includes the pushed-back period";
  let dot_tok = Cabol_parser.Lexer.next_token lexbuf in
  assert_bool "expected the DOT token"
    (match dot_tok with Cabol_parser.Parser.DOT -> true | _ -> false);
  assert_equal ~printer:string_of_int 16 lexbuf.lex_start_p.pos_cnum
    ~msg:"DEF-C-07: pushed-back DOT reported a +1 start column"

(* DEF-C-10: 19 spaces then '*' — the asterisk STARTS at column 19,
   inside the comment area; the old after-the-match measurement saw
   column 20 and lexed MULTIPLY, wrecking the parse. *)
let test_star_at_column_19_is_comment _ =
  let line1 = "01 WS-C PIC X." in
  let comment_line = String.make 19 ' ' ^ "* comment at the cliff" in
  let source =
    {|IDENTIFICATION DIVISION.
CONTRACT-ID. reg-c07.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
|}
    ^ comment_line ^ "\n" ^ line1 ^ "\n"
    ^ {|
PROCEDURE DIVISION.
    MAIN.
        GO-BACK.

END CONTRACT reg-c07.
|}
  in
  (* Must parse: the '*' line is a comment. (Parse failure here would be
     the old MULTIPLY leak.) *)
  ignore (parse source)

(* A '*' starting at column 20+ inside an expression is arithmetic
   MULTIPLY — the comment rule must stay column-scoped. *)
let test_star_past_comment_area_is_multiply _ =
  let program =
    parse
      {|
IDENTIFICATION DIVISION.
CONTRACT-ID. reg-c07b.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-TOTAL PIC 9(4) VALUE 6.
01 WS-FACTOR PIC 9 VALUE 2.

PROCEDURE DIVISION.
    MAIN.
        COMPUTE WS-TOTAL = WS-TOTAL * WS-FACTOR.
        GO-BACK.

END CONTRACT reg-c07b.
|}
  in
  (* If '*' had become a comment, the COMPUTE sentence would not parse;
     reaching here means MULTIPLY survived. The value is not executed
     here — the parse is the observable. *)
  match program.procedure.node.paragraphs with
  | main_para :: _ ->
      let sentences = main_para.node.sentences in
      assert_bool "expected the COMPUTE sentence to parse"
        (List.length sentences >= 1)
  | [] -> assert_failure "expected a MAIN paragraph"

(* ---- DEF-C-10 revised (2026-10-02): '*' after any token is MULTIPLY ---- *)
(* The old column-20 comment rule silently ate `COMPUTE C = A * B` written
   at an early column (the '*' and everything after it became a comment).
   The new rule: '*' starts a comment ONLY as the first non-whitespace
   character on its line; after any token it is ALWAYS MULTIPLY. *)

let parse_result prog =
  Cabol_parser.Parse.parse_string ~filename:"reg-c07.cabol" prog

let cardano_program compute_line =
  Printf.sprintf
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. reg-c07c.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 A PIC 9 VALUE 2.
01 B PIC 9 VALUE 3.
01 C PIC 9 VALUE 0.

PROCEDURE DIVISION.
    MAIN.
%s
        GO-BACK.

END CONTRACT reg-c07c.
|}
    compute_line

(* First COMPUTE expression in the program, if any. *)
let compute_expr_of program =
  let expr_of_stmt = function
    | ComputeStmt r -> Some r.expr
    | _ -> None
  in
  let rec of_sentences = function
    | [] -> None
    | sent :: rest -> (
        match List.filter_map (fun st -> expr_of_stmt st.node) sent with
        | e :: _ -> Some e
        | [] -> of_sentences rest)
  in
  let rec of_paras = function
    | [] -> None
    | p :: rest -> (
        match of_sentences p.node.sentences with
        | Some _ as found -> found
        | None -> of_paras rest)
  in
  of_paras program.procedure.node.paragraphs

let is_multiply expr =
  match expr.node with AEBinary (_, Multiply, _) -> true | _ -> false

let is_nested_multiply expr =
  match expr.node with
  | AEBinary (l, Multiply, _) -> is_multiply l
  | _ -> false

(* Statement-indent matrix: `COMPUTE C = A * B.` starting at columns
   1..20, so the '*' lands at columns 15..34. Before the fix, indents
   0..4 ('*' at cols 15..19) silently became `COMPUTE C = A` — the
   GAPS witness. Every column must keep the multiply in the AST. *)
let test_compute_indent_matrix _ =
  for indent = 0 to 19 do
    let line = String.make indent ' ' ^ "COMPUTE C = A * B." in
    let star_col = indent + 15 in
    match parse_result (cardano_program line) with
    | Error e ->
        assert_failure
          (Printf.sprintf "indent %d (star col %d): parse failed: %s" indent
             star_col
             (Cabol_parser.Parse.format_error e))
    | Ok prog -> (
        match compute_expr_of prog with
        | Some e when is_multiply e -> ()
        | _ ->
            assert_failure
              (Printf.sprintf
                 "indent %d (star col %d): expected COMPUTE C = A*B multiply"
                 indent star_col))
  done

(* Tight-spacing variants put the '*' at columns 12..14 (below what
   the indent matrix reaches for the COMPUTE shape). *)
let test_compute_tight_spacing _ =
  List.iter
    (fun (line, col) ->
      match parse_result (cardano_program line) with
      | Error e ->
          assert_failure
            (Printf.sprintf "star col %d: parse failed: %s" col
               (Cabol_parser.Parse.format_error e))
      | Ok prog -> (
          match compute_expr_of prog with
          | Some e when is_multiply e -> ()
          | _ ->
              assert_failure
                (Printf.sprintf "star col %d: expected A*B multiply" col)))
    [ ("COMPUTE C=A*B.", 12); ("COMPUTE C =A*B.", 13); ("COMPUTE C = A*B.", 14) ]

(* First IF condition in the program, if any. *)
let if_cond_of program =
  let cond_of_stmt = function
    | IfStmt r -> Some r.condition
    | _ -> None
  in
  let rec of_sentences = function
    | [] -> None
    | sent :: rest -> (
        match List.filter_map (fun st -> cond_of_stmt st.node) sent with
        | c :: _ -> Some c
        | [] -> of_sentences rest)
  in
  let rec of_paras = function
    | [] -> None
    | p :: rest -> (
        match of_sentences p.node.sentences with
        | Some _ as found -> found
        | None -> of_paras rest)
  in
  of_paras program.procedure.node.paragraphs

let is_multiply_compare cond =
  match cond.node with
  | CondCompare (l, Equal, _) -> is_multiply l
  | _ -> false

(* IF-condition matrix: `IF<A><spaces>A*B = 6` puts the '*' at columns
   5..12. (Columns 2..4 are unreachable: no CABOL statement puts a
   token and a '*' there — `IF A*` at col 5 is the shortest prefix.
   Column 1 is a leading '*' = comment by definition, pinned below.)
   Parse-success alone would NOT discriminate: pre-fix, `IF A` (the
   rest commented out) parses as a truthiness test — so the condition
   SHAPE (A*B = 6) is asserted. *)
let test_if_low_columns _ =
  for k = 1 to 8 do
    let star_col = 4 + k in
    let if_line = "IF" ^ String.make k ' ' ^ "A*B = 6" in
    let source =
      Printf.sprintf
        {|
IDENTIFICATION DIVISION.
CONTRACT-ID. reg-c07d.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 A PIC 9 VALUE 2.
01 B PIC 9 VALUE 3.
01 C PIC 9 VALUE 0.

PROCEDURE DIVISION.
    MAIN.
%s
            GO-BACK
        END-IF.
        GO-BACK.

END CONTRACT reg-c07d.
|}
        if_line
    in
    match parse_result source with
    | Error e ->
        assert_failure
          (Printf.sprintf "star col %d: IF-arithmetic parse failed: %s" star_col
             (Cabol_parser.Parse.format_error e))
    | Ok prog -> (
        match if_cond_of prog with
        | Some c when is_multiply_compare c -> ()
        | _ ->
            assert_failure
              (Printf.sprintf "star col %d: expected IF A*B = 6 condition" star_col))
  done

(** Full pipeline to UPLC artifacts at O0 (mirrors reg_H5: at O>=1 the
    optimizer may legitimately eliminate the unobserved COMPUTE). *)
let compile_at opt source =
  let ast = parse source in
  let cps_prog = Cabol_cps.Transform.transform_program ast in
  let field_info = Cabol_cps.Field_analysis.analyze_program ast cps_prog in
  let input : Cabol_backend.Backend_input.t =
    {
      program = cps_prog;
      source_files = [ { path = "reg-c07.cabol"; content = Some source } ];
      field_strategy = Cabol_backend.Backend_input.Cabol_fields field_info;
      language_id = "cabol";
      language_version = "0.0.0";
      purpose = None;
      source_map_locs = None;
    }
  in
  let config =
    {
      (Cabol_backend.Backend_config.default ()) with
      Cabol_backend.Backend_config.optimization = opt;
    }
  in
  let outcome = Cabol_backend.Compile.compile_from_cps config input in
  match outcome.Cabol_backend.Compile.artifacts with
  | None ->
      assert_failure
        ("compile failed: "
        ^ String.concat "; "
            (List.map Cabol_backend.Diagnostic.to_string outcome.diagnostics))
  | Some arts -> arts

let contains haystack needle =
  let n = String.length needle in
  let rec loop i =
    i + n <= String.length haystack
    && (String.sub haystack i n = needle || loop (i + 1))
  in
  n = 0 || loop 0

(* UPLC-side end-to-end: the GAPS witness at indent 0 ('*' at col 15)
   must emit a real integer multiplication. Before the fix this exact
   program compiled to `COMPUTE C = A` — no multiplyInteger. *)
let test_uplc_multiply_survives _ =
  let arts =
    compile_at Cabol_common.Optimization_level.O0
      (cardano_program "COMPUTE C = A * B.")
  in
  assert_bool
    "UPLC must contain (builtin multiplyInteger)"
    (contains arts.Cabol_backend.Backend_artifacts.uplc_text "(builtin multiplyInteger)")

let midnight_program compute_line =
  Printf.sprintf
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. FU2-STAR-CAST.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.
DATA DIVISION.
WORKING-STORAGE SECTION.
01 C PIC 9 VALUE 0.
LINKAGE SECTION.
01 RUN-INPUTS.
   05 A PIC 9.
   05 B PIC 9.
PROCEDURE DIVISION.
ENTRY-POINT RUN USING A B.
%s
    GOBACK RETURNING C.
END CONTRACT FU2-STAR-CAST.
|}
    compute_line

(* Midnight-side end-to-end: the same early '*' renders the checked
   multiply cast (same needle as the FU2 multiply test). *)
let test_midnight_multiply_survives _ =
  let program = parse (midnight_program "COMPUTE C = A * B.") in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_equal ~msg:"lowers without diagnostics" []
    ir.Cabol_midnight.Midnight_ir.diagnostics;
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_bool "Compact must render the checked multiply"
    (contains compact "((a * b) as Uint<64>)")

(* Full-line comments keep working at any column — 1, 7, 19 (already
   pinned above by the cliff test), 20, and 25. *)
let test_full_line_comments_all_columns _ =
  List.iter
    (fun col ->
      let comment_line = String.make (col - 1) ' ' ^ "* a full-line comment" in
      let source =
        Printf.sprintf
          {|
IDENTIFICATION DIVISION.
CONTRACT-ID. reg-c07e.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
%s
01 A PIC 9 VALUE 2.

PROCEDURE DIVISION.
    MAIN.
        GO-BACK.

END CONTRACT reg-c07e.
|}
          comment_line
      in
      match parse_result source with
      | Error e ->
          assert_failure
            (Printf.sprintf "comment at col %d must parse: %s" col
               (Cabol_parser.Parse.format_error e))
      | Ok _ -> ())
    [ 1; 7; 19; 20; 25 ]

(* A second '*' after tokens is MULTIPLY even before column 20
   (`COMPUTE C = A * B * 2.` = (A*B)*2), never a comment. *)
let test_trailing_star_is_multiply _ =
  match parse_result (cardano_program "COMPUTE C = A * B * 2.") with
  | Error e ->
      assert_failure ("parse failed: " ^ Cabol_parser.Parse.format_error e)
  | Ok prog -> (
      match compute_expr_of prog with
      | Some e when is_nested_multiply e -> ()
      | _ -> assert_failure "expected nested (A*B)*2 multiply")

(* Honest behavior pin: CABOL has no trailing-comment syntax — a '*'
   after a complete sentence is MULTIPLY and must fail the parse,
   never silently eat the line. The '*' sits at column 14 so the old
   column-20 rule would have commented it (this test fails pre-fix). *)
let test_no_trailing_comment _ =
  match parse_result (cardano_program "COMPUTE C=A. * NOT A COMMENT") with
  | Ok _ -> assert_failure "trailing '*' must not lex as a comment"
  | Error _ -> ()

(* ---- FIX2 Track B (2026-10-03): OCCURS on the ZK-storage shorthand ---- *)
(* `OCCURS n TIMES` after OCTET-VECTOR LENGTH N / ZK-FIELD-ELEMENT used to
   die with a generic CABOL-SYNTAX-ERROR. The construct is still rejected
   (ledger-storage tables have no backend lowering) but now with a named,
   located diagnostic: PARSE-038 names the item, points at the OCCURS
   clause, and says why. *)

let midnight_zk_program section entries =
  Printf.sprintf
    {|IDENTIFICATION DIVISION.
CONTRACT-ID. FIX2-TRACKB.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.
DATA DIVISION.
%s
%s
PROCEDURE DIVISION.
ENTRY-POINT RUN.
    GOBACK.
END CONTRACT FIX2-TRACKB.
|}
    section entries

(* 1-based line / 0-based column of the first occurrence of [needle]. *)
let location_of source needle =
  let n = String.length needle in
  let rec find i =
    if i + n > String.length source then invalid_arg ("not found: " ^ needle)
    else if String.sub source i n = needle then i
    else find (i + 1)
  in
  let idx = find 0 in
  let before = String.sub source 0 idx in
  let line = 1 + (List.length (String.split_on_char '\n' before) - 1) in
  let bol =
    match String.rindex_opt before '\n' with Some i -> i + 1 | None -> 0
  in
  (line, idx - bol)

let assert_zk_occurs_error source ~item ~kind ~count =
  let expected_line, expected_col = location_of source "OCCURS" in
  match parse_result source with
  | Error err ->
      assert_equal ~printer:string_of_int expected_line err.line
        ~msg:"PARSE-038: error line must point at the OCCURS clause";
      assert_equal ~printer:string_of_int expected_col err.column
        ~msg:"PARSE-038: error column must point at the OCCURS clause";
      assert_equal
        ~printer:(function Some c -> c | None -> "<none>")
        (Some "PARSE-038") err.diagnostic_code ~msg:"PARSE-038: code";
      assert_bool
        ("PARSE-038: message must name the item " ^ item)
        (contains err.message item);
      assert_bool
        ("PARSE-038: message must name the storage kind " ^ kind)
        (contains err.message kind);
      assert_bool "PARSE-038: message must state the OCCURS count"
        (contains err.message (Printf.sprintf "OCCURS %d TIMES" count));
      assert_bool "PARSE-038: message must state the missing lowering"
        (contains err.message "no backend lowering")
  | Ok _ -> assert_failure "PARSE-038: expected the ZK+OCCURS entry to fail"

(* v4 shape: 05 OCTET-VECTOR + OCCURS in working storage. *)
let test_zk_octet_occurs_05_named _ =
  assert_zk_occurs_error
    (midnight_zk_program "WORKING-STORAGE SECTION."
       "01 KEY-TABLE.\n   05 SLOT OCTET-VECTOR LENGTH 32 OCCURS 4 TIMES.")
    ~item:"SLOT" ~kind:"OCTET-VECTOR" ~count:4

(* 01 OCTET-VECTOR + OCCURS in ledger storage. *)
let test_zk_octet_occurs_01_named _ =
  assert_zk_occurs_error
    (midnight_zk_program "LEDGER-STORAGE SECTION."
       "01 LEDGER-KEYS OCTET-VECTOR LENGTH 32 OCCURS 3 TIMES.")
    ~item:"LEDGER-KEYS" ~kind:"OCTET-VECTOR" ~count:3

(* ZK-FIELD-ELEMENT + OCCURS. *)
let test_zk_field_occurs_named _ =
  assert_zk_occurs_error
    (midnight_zk_program "WORKING-STORAGE SECTION."
         "01 F-TABLE.\n   05 F-SLOT ZK-FIELD-ELEMENT OCCURS 2 TIMES.")
    ~item:"F-SLOT" ~kind:"ZK-FIELD-ELEMENT" ~count:2

let string_of_occurs = function
  | None -> "None"
  | Some (n, idx) ->
      Printf.sprintf "Some (%d, %s)" n
        (match idx with None -> "None" | Some s -> s)

let find_desc program section_name item =
  let entries =
    match section_name with
    | `Working -> program.data.node.working_storage
    | `Ledger -> program.data.node.ledger_storage
  in
  (* The [program] action runs Hierarchy_builder, so 05 entries live as
     subordinates of their 01 group — recurse. *)
  let rec find = function
    | [] -> None
    | entry :: rest -> (
        match entry.node with
        | DataDescription desc when desc.name = item -> Some desc
        | DataDescription desc -> (
            match find desc.subordinates with
            | Some _ as found -> found
            | None -> find rest)
        | _ -> find rest)
  in
  find entries

let assert_parses_ok source ~msg =
  match parse_result source with
  | Ok prog -> prog
  | Error err ->
      assert_failure
        (Printf.sprintf "%s: must parse, got %d:%d %s" msg err.line err.column
           err.message)

(* Acceptance pins: everything valid before stays valid with the same AST. *)
let test_zk_shorthand_acceptance_pins _ =
  (* Scalar shorthands still parse. *)
  ignore
    (assert_parses_ok
       (midnight_zk_program "WORKING-STORAGE SECTION."
          "01 KEY-TABLE.\n   05 SLOT OCTET-VECTOR LENGTH 32.")
       ~msg:"scalar OCTET-VECTOR shorthand");
  ignore
    (assert_parses_ok
       (midnight_zk_program "LEDGER-STORAGE SECTION."
          "01 COUNTER ZK-FIELD-ELEMENT.")
       ~msg:"scalar ZK-FIELD-ELEMENT shorthand");
  (* The general PIC/USAGE spelling keeps its OCCURS table. *)
  let prog =
    assert_parses_ok
      (midnight_zk_program "WORKING-STORAGE SECTION."
         "01 KEY-TABLE.\n   05 ALLOWED-KEYS PIC X(32) USAGE IS OCTET-VECTOR OCCURS 3 TIMES.")
      ~msg:"PIC/USAGE OCTET-VECTOR OCCURS"
  in
  (match find_desc prog `Working "ALLOWED-KEYS" with
  | None -> assert_failure "ALLOWED-KEYS entry missing from working storage"
  | Some desc ->
      assert_equal ~printer:string_of_occurs (Some (3, None)) desc.occurs
        ~msg:"general-alternative OCCURS table keeps occurs=Some (3, None)");
  (* The OCTET-ECTOR typo diagnostic is unchanged by the triple. *)
  match
    parse_result
      (midnight_zk_program "WORKING-STORAGE SECTION."
         "01 KEY-TABLE.\n   05 S OCTET-ECTOR LENGTH 32.")
  with
  | Error err ->
      assert_equal
        ~printer:(function Some c -> c | None -> "<none>")
        (Some "PARSE-004") err.diagnostic_code
        ~msg:"OCTET-ECTOR still PARSE-004"
  | Ok _ -> assert_failure "OCTET-ECTOR must still fail with PARSE-004"

(* ---- FIX3 (2026-10-03): Semantic_error locations on the preprocessed
   path ---- *)
(* M8 double-mapped grammar-action positions on the parse_file path
   (origin_at of an already-physical column), so PARSE-038 on a real file
   reported 2:9 for an OCCURS clause at 13:34. These pins go through
   parse_file (preprocessed, the normal CLI path) and demand the true
   token location. The raw-path (parse_string) pins above are unchanged. *)

let temp_file prefix content =
  let path = Filename.concat (Filename.get_temp_dir_name ()) (prefix ^ ".cabol") in
  let oc = open_out path in
  output_string oc content;
  close_out oc;
  path

let parse_file_result path =
  match Cabol_parser.Parse.parse_file path with
  | (Ok _ | Error _) as r -> r
  | exception e ->
      assert_failure ("parse_file raised: " ^ Printexc.to_string e)

let assert_preprocessed_located source needle code =
  let expected_line, expected_col = location_of source needle in
  let path = temp_file "reg-c07-fix3" source in
  (match parse_file_result path with
  | Error err ->
      assert_equal ~printer:string_of_int expected_line err.line
        ~msg:(Printf.sprintf "%s: preprocessed line must point at %s" code
                needle);
      assert_equal ~printer:string_of_int expected_col err.column
        ~msg:(Printf.sprintf "%s: preprocessed column must point at %s" code
                needle);
      assert_equal
        ~printer:(function Some c -> c | None -> "<none>")
        (Some code) err.diagnostic_code
        ~msg:(Printf.sprintf "%s: code on preprocessed path" code)
  | Ok _ ->
      assert_failure
        (Printf.sprintf "%s: expected a located parse error" code));
  (try Sys.remove path with Sys_error _ -> ())

let test_fix3_preprocessed_parse038_at_occurs _ =
  assert_preprocessed_located
    (midnight_zk_program "WORKING-STORAGE SECTION."
       "01 KEY-TABLE.\n   05 SLOT OCTET-VECTOR LENGTH 32 OCCURS 4 TIMES.")
    "OCCURS" "PARSE-038"

let test_fix3_preprocessed_parse004_at_typo _ =
  assert_preprocessed_located
    (midnight_zk_program "WORKING-STORAGE SECTION."
       "01 KEY-TABLE.\n   05 SLOT OCTET-ECTOR LENGTH 32.")
    "OCTET-ECTOR" "PARSE-004"

(* ---- D4 lane 36 R3 (independent review round 1, F4): the lexer
   catch-all reports the offending character's own position ----
   [lex_start_p] carries the 0-based column of the character itself
   (the old [lex_curr_p] sat PAST it, so printing +1 overshot: `@` as
   the 12th character printed 15:13 instead of 15:12). Several
   offending characters at several columns, including column 1 and one
   after a tab (here on line 14, so the 12th character pins stored
   column 11 and header 14:12). The lexer counts a tab as ONE column
   (positions are character counts, not display columns). Both the
   stored 0-based column and the printed 1-based header are pinned. *)
let lexcol_program at_line =
  Printf.sprintf
    {|IDENTIFICATION DIVISION.
CONTRACT-ID. LEXCOL.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
DATA DIVISION.
WORKING-STORAGE SECTION.
01 X PIC X(3) VALUE "ABC".
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X.
PROCEDURE DIVISION.
MAIN-LOGIC.
%s
           ACCEPT.
END CONTRACT LEXCOL.
|}
    at_line

let assert_lex_error_column ~label at_line ~stored_col =
  let source = lexcol_program at_line in
  match
    Cabol_parser.Parse.parse_string ~filename:"lexcol.cabol" source
  with
  | Ok _ -> assert_failure (label ^ ": expected a lexical error")
  | Error err ->
      assert_equal ~printer:string_of_int 14 err.line
        ~msg:(label ^ ": error line");
      assert_equal ~printer:string_of_int stored_col err.column
        ~msg:(label ^ ": stored column is the 0-based character column");
      assert_equal
        ~printer:(function Some c -> c | None -> "<none>")
        (Some "CABOL-LEXICAL-ERROR") err.diagnostic_code
        ~msg:(label ^ ": code");
      let header =
        Printf.sprintf "lexcol.cabol:14:%d:" (stored_col + 1)
      in
      assert_bool
        (label ^ ": printed header must be 1-based " ^ header)
        (contains (Cabol_parser.Parse.format_error err) header)

let test_lex_error_at_column_1 _ =
  assert_lex_error_column ~label:"lex-col-1" "@" ~stored_col:0

let test_lex_error_at_column_12 _ =
  (* The reviewer's probe: `@` as the 12th character. Base printed
     15:12; the lane's D4 re-pin overshot to 15:13 ([lex_curr_p] sits
     past the character); this pins the restored character column. *)
  assert_lex_error_column ~label:"lex-col-12" "           @" ~stored_col:11

let test_lex_error_after_tab _ =
  assert_lex_error_column ~label:"lex-col-tab" "\t@" ~stored_col:1

let test_lex_error_at_column_20 _ =
  assert_lex_error_column ~label:"lex-col-20"
    ("                   $") ~stored_col:19

let () =
  run_test_tt_main
    ("reg-c07-lexer-columns"
    >::: [
           "PIC period push-back keeps token columns (DEF-C-07)"
           >:: test_pic_period_pushback_keeps_columns;
           "'*' at column 19 is a comment (DEF-C-10)"
           >:: test_star_at_column_19_is_comment;
           "'*' past the comment area is still MULTIPLY"
           >:: test_star_past_comment_area_is_multiply;
           "COMPUTE indent matrix 1..20 keeps multiply"
           >:: test_compute_indent_matrix;
           "COMPUTE tight spacing (star cols 12..14) keeps multiply"
           >:: test_compute_tight_spacing;
           "IF matrix (star cols 5..12) parses"
           >:: test_if_low_columns;
           "UPLC end-to-end: early '*' emits multiplyInteger"
           >:: test_uplc_multiply_survives;
           "Midnight end-to-end: early '*' renders checked multiply"
           >:: test_midnight_multiply_survives;
           "full-line comments at cols 1,7,19,20,25"
           >:: test_full_line_comments_all_columns;
           "trailing '*' after tokens is MULTIPLY"
           >:: test_trailing_star_is_multiply;
           "no trailing-comment syntax (trailing '*' fails parse)"
           >:: test_no_trailing_comment;
           "FIX2: 05 OCTET-VECTOR OCCURS is PARSE-038 at OCCURS"
           >:: test_zk_octet_occurs_05_named;
           "FIX2: 01 OCTET-VECTOR OCCURS is PARSE-038 at OCCURS"
           >:: test_zk_octet_occurs_01_named;
           "FIX2: ZK-FIELD-ELEMENT OCCURS is PARSE-038 at OCCURS"
           >:: test_zk_field_occurs_named;
           "FIX2: scalar shorthands + PIC/USAGE OCCURS still parse"
           >:: test_zk_shorthand_acceptance_pins;
           "FIX3: preprocessed PARSE-038 points at OCCURS"
           >:: test_fix3_preprocessed_parse038_at_occurs;
           "FIX3: preprocessed PARSE-004 points at typo token"
           >:: test_fix3_preprocessed_parse004_at_typo;
           "D4: lexer error at column 1"
           >:: test_lex_error_at_column_1;
           "D4: lexer error at column 12 (reviewer probe)"
           >:: test_lex_error_at_column_12;
           "D4: lexer error after a tab (tab is one column)"
           >:: test_lex_error_after_tab;
           "D4: lexer error at column 20"
           >:: test_lex_error_at_column_20;
         ])
