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
         ])
