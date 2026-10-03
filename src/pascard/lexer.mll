{
(** PasCard surface lexer (PASC-0 Menhir path). *)

open Lexing
open Parser

exception Error of string * position

let update_loc lexbuf =
  let pos = lexbuf.lex_curr_p in
  lexbuf.lex_curr_p <-
    { pos with pos_lnum = pos.pos_lnum + 1; pos_bol = pos.pos_cnum }

let keywords =
  let t = Hashtbl.create 64 in
  List.iter
    (fun (k, v) -> Hashtbl.add t k v)
    [
      ("program", PROGRAM);
      ("params", PARAMS);
      ("plutus", PLUTUS);
      ("purpose", PURPOSE);
      ("redeemer", REDEEMER);
      ("schema", SCHEMA);
      ("type", TYPE);
      ("enum", ENUM);
      ("variant", VARIANT);
      ("record", RECORD);
      ("accept", ACCEPT);
      ("reject", REJECT);
      ("require", REQUIRE);
      ("const", CONST);
      ("let", LET);
      ("if", IF);
      ("then", THEN);
      ("function", FUNCTION);
      ("end-function", END_FUNCTION);
      ("call", CALL);
      ("add", ADD);
      ("require-eq", REQUIRE_EQ);
      ("require-ne", REQUIRE_NE);
      ("require-lt", REQUIRE_LT);
      ("require-le", REQUIRE_LE);
      ("require-gt", REQUIRE_GT);
      ("require-ge", REQUIRE_GE);
      ("require-between", REQUIRE_BETWEEN);
      ("require-true", REQUIRE_TRUE);
      ("require-false", REQUIRE_FALSE);
      ("require-schema-lock", REQUIRE_SCHEMA_LOCK);
      ("require-tx-signed-by", REQUIRE_TX_SIGNED_BY);
      ("require-tx-signer-count", REQUIRE_TX_SIGNER_COUNT);
      ("require-tx-lower-bound", REQUIRE_TX_LOWER_BOUND);
      ("require-tx-value-paid-to", REQUIRE_TX_VALUE_PAID_TO);
      ("require-always-accept", REQUIRE_ALWAYS_ACCEPT);
      ("require-tx-redeemer-message", REQUIRE_TX_REDEEMER_MESSAGE);
      ("require-tx-redeemer-sha256", REQUIRE_TX_REDEEMER_SHA256);
      ("require-authority", REQUIRE_AUTHORITY);
      ("require-mints-one", REQUIRE_MINTS_ONE);
      ("if-true-accept", IF_TRUE_ACCEPT);
      ("if-eq-accept", IF_EQ_ACCEPT);
      ("if-ne-accept", IF_NE_ACCEPT);
      ("if-gt-accept", IF_GT_ACCEPT);
      ("if-ge-accept", IF_GE_ACCEPT);
      ("if-eq", IF_EQ);
      ("if-ne", IF_NE);
      ("if-lt", IF_LT);
      ("if-le", IF_LE);
      ("if-gt", IF_GT);
      ("if-ge", IF_GE);
      ("else", ELSE);
      ("not", NOT);
      ("end-if", END_IF);
      ("case", CASE);
      ("when", WHEN);
      ("otherwise", OTHERWISE);
      ("end-case", END_CASE);
      ("begin", BEGIN_KW);
      ("end", END_KW);
      (* "of" stays as OF (threshold of / case of share one token). *)
      ("var", VAR_KW);
      ("integer", INTEGER_KW);
      ("boolean", BOOLEAN_KW);
      ("lovelace-leq", LOVELACE_LEQ);
      ("require-value-leq", REQUIRE_VALUE_LEQ);
      ("bound", BOUND);
      ("require-len", REQUIRE_LEN);
      ("list", LIST);
      ("threshold", THRESHOLD);
      ("of", OF);
      ("and", AND);
      ("spending", SPENDING);
      ("minting", MINTING);
      ("rewarding", REWARDING);
      ("certifying", CERTIFYING);
      ("voting", VOTING);
      ("proposing", PROPOSING);
      ("unit", UNIT);
      ("true", TRUE);
      ("false", FALSE);
      ("opaque", OPAQUE);
      (* m8 narrowing: Pascal's [with … as … do]. ["as"] and ["do"] are new
         reserved words; no prior surface used them as identifiers. *)
      ("with", WITH);
      ("as", AS);
      ("do", DO)
    ];
  t

let ident_or_kw s =
  match Hashtbl.find_opt keywords (String.lowercase_ascii s) with
  | Some tok -> tok
  | None -> IDENT s

let save_lex lexbuf = (lexbuf.lex_curr_pos, lexbuf.lex_curr_p)

let restore_lex lexbuf (pos, p) =
  lexbuf.lex_curr_pos <- pos;
  lexbuf.lex_curr_p <- p
}

let digit = ['0'-'9']
let hexdigit = ['0'-'9' 'a'-'f' 'A'-'F']
let alpha = ['a'-'z' 'A'-'Z' '_']
let alnum = alpha | digit | ['-']
let ws = [' ' '\t' '\r']

rule token_mode v2 = parse
  | ws+           { token_mode v2 lexbuf }
  | '\n'
    {
      update_loc lexbuf;
      if v2 then NEWLINE
      else
        let save = save_lex lexbuf in
        if look_else v2 lexbuf then ELSE
        else (
          restore_lex lexbuf save;
          NEWLINE)
    }
  | ';'
    {
      if v2 then SEMI
      else
        let save = save_lex lexbuf in
        if look_else v2 lexbuf then ELSE
        else (
          restore_lex lexbuf save;
          SEMI)
    }
  | '#' [^ '\n']* { token_mode v2 lexbuf }
  (* PASC-0: C++/JS-style line comments (alongside [#]). *)
  | "//" [^ '\n']* { token_mode v2 lexbuf }
  (* W6-013: Pascal/COBOL-style block comments (single-level, no nesting).
     May span multiple lines. Longest-match places the two-char paren
     opener ahead of the single-char [(] (LPAREN) rule, so the paren
     token is not shadowed. *)
  | "(*" { block_paren v2 lexbuf }
  | '{'  { block_brace v2 lexbuf }
  (* Longest match: hex-looking runs (incl. pure digits with a-f later)
     vs pure integers. Pure digits → INT; anything with a-f → IDENT
     (schema lock fingerprints). *)
  (* Hex runs (incl. MD5 fingerprints) — must still honor keywords such as
     [add]/[call] (letters a–f), which would otherwise become bare IDENT. *)
  | hexdigit+ as h
    {
      match Hashtbl.find_opt keywords (String.lowercase_ascii h) with
      | Some tok -> tok
      | None ->
          let pure_digits =
            String.for_all (function '0' .. '9' -> true | _ -> false) h
          in
          if pure_digits then
            if v2 then V2_INT h
            else
              match int_of_string_opt h with
              | Some n -> INT n
              | None -> Z_INT h
          else IDENT h
    }
  | alpha alnum* as id { ident_or_kw id }
  | '"' [^ '"' '\n']* '"' as s
    { STRING (String.sub s 1 (String.length s - 2)) }
  | '\'' [^ '\'' '\n']* '\'' as s
    { STRING (String.sub s 1 (String.length s - 2)) }
  | "<>"          { NE_OP }
  | "<="          { LE_OP }
  | ">="          { GE_OP }
  | '<'           { LT_OP }
  | '>'           { GT_OP }
  (* M-P (gap-closure 2026-10-03): the multiplicative operator. A bare star
     never appeared on any accepted surface before (it was an "unexpected
     character" lex error), so this rule is additive; the two-character
     paren-comment opener still wins by longest match. *)
  | '*'           { STAR }
  | '+'           { PLUS }
  | '-'           { MINUS }
  | '='           { EQ }
  | ":="          { ASSIGN }
  | '.'           { DOT }
  | ':'           { COLON }
  | '('           { LPAREN }
  | ')'           { RPAREN }
  | ','           { COMMA }
  | eof           { EOF }
  | _ as c
    {
      raise
        (Error
           ( Printf.sprintf "unexpected character %C" c,
             lexbuf.lex_curr_p ))
    }

(* W6-013: consume a paren-delimited block comment, tracking line numbers,
   then resume. Unterminated comment → located [Error] at the opener. *)
and block_paren v2 = parse
  | "*)"   { token_mode v2 lexbuf }
  | '\n'   { update_loc lexbuf; block_paren v2 lexbuf }
  | eof    { raise (Error ("unterminated (* comment (expected *)", lexbuf.lex_curr_p)) }
  | _      { block_paren v2 lexbuf }

(* W6-013: consume a brace-delimited block comment, tracking line numbers,
   then resume. Unterminated comment → located [Error] at the opener. *)
and block_brace v2 = parse
  | '}'    { token_mode v2 lexbuf }
  | '\n'   { update_loc lexbuf; block_brace v2 lexbuf }
  | eof    { raise (Error ("unterminated { comment (expected })", lexbuf.lex_curr_p)) }
  | _      { block_brace v2 lexbuf }

(* Look ahead over whitespace, extra separators, and comments. True iff the
   next identifier is [else] (consumed). The caller saves/restores [lexbuf]
   when this returns false so skipped newlines stay available as [nl]. *)
and look_else v2 = parse
  | ws+            { look_else v2 lexbuf }
  | '\n'           { update_loc lexbuf; look_else v2 lexbuf }
  | '#' [^ '\n']*  { look_else v2 lexbuf }
  | "//" [^ '\n']* { look_else v2 lexbuf }
  | "(*"           { look_else_paren v2 lexbuf }
  | '{'            { look_else_brace v2 lexbuf }
  | alpha alnum* as id
    { String.equal (String.lowercase_ascii id) "else" }
  | "" { false }

and look_else_paren v2 = parse
  | "*)"   { look_else v2 lexbuf }
  | '\n'   { update_loc lexbuf; look_else_paren v2 lexbuf }
  | eof    { raise (Error ("unterminated (* comment (expected *)", lexbuf.lex_curr_p)) }
  | _      { look_else_paren v2 lexbuf }

and look_else_brace v2 = parse
  | '}'    { look_else v2 lexbuf }
  | '\n'   { update_loc lexbuf; look_else_brace v2 lexbuf }
  | eof    { raise (Error ("unterminated { comment (expected })", lexbuf.lex_curr_p)) }
  | _      { look_else_brace v2 lexbuf }

{
let token lexbuf = token_mode false lexbuf
let v2_token lexbuf = token_mode true lexbuf
}
