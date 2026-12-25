{
(** Lexer for CABOL language *)
open Lexing
open Parser

(** Exception for lexical errors *)
exception LexError of string * position

(** Render a decimal literal for diagnostics ([(15, 1)] is ["1.5"]).
    A lexer-local copy of the [Ast_pp] pretty-printer (the parser
    library does not depend on the pretty-printer). *)
let decimal_literal_text_fallback v s =
  (* R2 Shared: Zarith-backed like [Ast_pp.decimal_literal_text_z] so
     large scales/values cannot overflow host [int] here either. *)
  let vz = Z.of_int v in
  let scale = max 0 s in
  let neg = Z.lt vz Z.zero in
  let mag = Z.abs vz in
  let p = Z.pow (Z.of_int 10) scale in
  let raw = Z.to_string (Z.rem mag p) in
  let pad = scale - String.length raw in
  let frac = if pad > 0 then String.make pad '0' ^ raw else raw in
  Printf.sprintf "%s%s.%s" (if neg then "-" else "")
    (Z.to_string (Z.div mag p)) frac

(** True once a real token has been emitted on the current source line.
    Consulted ONLY by the ['*'] rule: a ['*'] that is the first
    non-whitespace character on its line starts a full-line comment;
    a ['*'] after any token is ALWAYS the multiply operator (see the
    rule comment, DEF-C-10). Set in the [token] wrapper below (so it
    covers direct [Lexer.token] users as well as [next_token], plus
    the [pic_clause] branch of [next_token]); reset on every consumed
    newline here in [update_loc] (the single newline hook shared by
    the token, comment, and hex-literal rules) and in [reset_state]. *)
let line_has_token = ref false

(** Update position for new line *)
let update_loc lexbuf =
  let pos = lexbuf.lex_curr_p in
  lexbuf.lex_curr_p <- { pos with
    pos_lnum = pos.pos_lnum + 1;
    pos_bol = pos.pos_cnum;
  };
  line_has_token := false

(** String buffer for string literals *)
let string_buffer = Buffer.create 256

(** Reset string buffer *)
let reset_string_buffer () = Buffer.clear string_buffer

(** Add character to string buffer *)
let add_char_to_string c = Buffer.add_char string_buffer c

(** Add string to string buffer *)
let add_string_to_string s = Buffer.add_string string_buffer s

(** Get string from buffer *)
let get_string () = Buffer.contents string_buffer

(** Convert string to uppercase for keyword matching *)
let to_upper s = String.uppercase_ascii s

(** Track the last token emitted to the parser. The [`-` / digit] lex
    rule reads this to decide whether a [`-`] immediately followed by
    digits is a negative integer literal (after a non-value-producing
    token like EQUAL / TO / COMMA / LPAREN — the digit run is consumed
    as the literal's magnitude) or a binary subtraction operator
    (after an expression-ending token: IDENTIFIER / INTEGER_LITERAL /
    RPAREN / STRING_LITERAL / level numbers — the digit run is left
    alone and the next lex emits it as its own INTEGER_LITERAL).

    Reset to [None] in [from_string] / [from_channel] so successive
    parses don't carry state across. *)
let prev_emitted_token : Parser.token option ref = ref None

let is_value_producing_token = function
  | Some (Parser.IDENTIFIER _ | Parser.INTEGER_LITERAL _
         | Parser.DECIMAL_LITERAL _
         | Parser.STRING_LITERAL _ | Parser.RPAREN
         | Parser.ZERO | Parser.ZEROS | Parser.ZEROES
         | Parser.SPACES | Parser.TRUE | Parser.FALSE
         | Parser.LEVEL01 | Parser.LEVEL05 | Parser.LEVEL10
         | Parser.LEVEL15 | Parser.LEVEL20 | Parser.LEVEL25
         | Parser.LEVEL77 | Parser.LEVEL88) -> true
  | _ -> false

(** Context flag: true while lexing the body of a BLASTER theorem
    (between a [THEOREM] token and its matching [END-THEOREM]). A handful
    of Blaster theorem metric keywords — [TOTAL-QUANTITY] / [ASSET-COUNT] —
    are recognized as real tokens ONLY inside this window. Outside it they
    fall through to [IDENTIFIER], so they remain usable as ordinary DATA /
    PROCEDURE division names and stay unreserved at the language level
    (mirroring the [expect_keyword] design intent for the other theorem
    keywords). Promoting them to tokens inside theorem bodies is what lets
    the parser distinguish the metric from a CABOL array-access operand and
    so admit [( … )] grouping in theorem integer expressions.

    Toggled in [next_token] (below) on the THEOREM / END-THEOREM tokens,
    and reset to [false] in [reset_state] so it can't leak across parses. *)
let blaster_mode = ref false

(** LD-C1 parser-state tracking (user decision 2026-11-13, r2 revision
    of the definition): "inside an unfinished statement" means the
    statement being parsed could still take more tokens at that point AND
    it is an arithmetic expression context. The ['*'] rule below refuses
    a line-start ['*'] (not ['*>']) exactly in those states, whatever the
    line's text is — never from the comment's text:

    (i) the previous significant token is an operator or [=]/[(] that
        requires an operand (always unfinished): [PLUS] [MINUS]
        [MULTIPLY] [DIVIDE] [MOD], the glyph comparisons ([LESS_THAN]
        [GREATER_THAN] [LESS_EQUAL] [GREATER_EQUAL]), [EQUAL] (except the
        [IS]/[OR]-[EQUAL] comparison tails, where [TO] — not an operand
        — follows), and [LPAREN];
    (ii) the previous significant token ends an operand in a COMPUTE
        right-hand side or an arithmetic/relational expression: an
        arithmetic operator, a COMPUTE [=], or a comparison has been seen
        since the expression started ([underway]) and no statement verb,
        period, or clause boundary has closed it since.

    A ['*'] line after anything that cannot continue with ['*'] (a MOVE
    destination, a completed verb, a period, paragraph/division
    boundaries, a bare WHEN/IF operand with no operator yet) stays a
    comment exactly as before. This is a token-context pass over the
    emitted token stream (updated in [note_token], so every entry —
    [next_token] and direct [Lexer.token] users — keeps it current);
    COPY-expanded text is already inlined by the preprocessor before
    lexing, so copybook bodies are covered. Blaster theorem bodies live
    in VERIFICATION DIVISION ([in_proc] false), hence out of scope.
    Reset in [reset_state] like the other globals. *)

(** True while lexing PROCEDURE DIVISION (only there do statements and
    arithmetic expressions exist). Armed by the division-header words,
    decided on [DIVISION]. *)
let ld_in_proc = ref false
let ld_pending_div : Parser.token option ref = ref None

(** True once an arithmetic operator, a COMPUTE [=], or a comparison has
    been seen since the current COMPUTE right-hand side or condition
    started: the expression is underway and ['*'] could continue it. *)
let ld_underway = ref false

(** True when the previous token requires an operand next (rule (i)). *)
let ld_needs_operand = ref false

(** True between COMPUTE and its [=], while only dest identifiers may
    follow ([COMPUTE A B = ...]). *)
let ld_compute_pending = ref false

(** Stack of open-paren kinds; the head answers whether ['*'] could
    continue after the matching [)]: true for arithmetic groupings and
    array/FUNCTION index lists and calls (operands of an enclosing
    expression), false for condition parens, WHEN-CONSTR bind lists
    ([(] after an integer tag) and comma-nested groupings. *)
let ld_paren_stack : bool list ref = ref []

(** Kind popped by the most recent [RPAREN] (false when the stack was
    empty, i.e. unbalanced input that refuses downstream either way). *)
let ld_last_rparen_continues = ref false

(** Previous significant token (what [last_lexed_token] used to carry
    for the old text heuristic). Updated by [note_token] after the
    state transition, so during a transition it still holds the token
    before the current one (used for the [EQUAL]-after-[IS]/[OR] and
    the [LPAREN]-kind checks). *)
let ld_prev : Parser.token option ref = ref None

let ld_reset_expr () =
  ld_underway := false;
  ld_needs_operand := false;
  ld_compute_pending := false

let ld_reset_all () =
  ld_reset_expr ();
  ld_paren_stack := [];
  ld_last_rparen_continues := false

(** Record one emitted token in the LD-C1 expression state. Called for
    every token that reaches the parser (see [token] and [next_token]
    below), never for comment text or pushed-back digit runs (those
    re-lex as their own tokens and are recorded then). *)
let note_token (tok : Parser.token) =
  (match tok with
   (* Division tracking: these words only arm the pending division. *)
   | Parser.PROCEDURE | Parser.IDENTIFICATION | Parser.ENVIRONMENT
   | Parser.DATA | Parser.VERIFICATION ->
       ld_pending_div := Some tok
   | Parser.DIVISION ->
       ld_in_proc := (!ld_pending_div = Some Parser.PROCEDURE);
       ld_pending_div := None;
       ld_reset_all ()
   (* A sentence period ends every statement and expression. *)
   | Parser.DOT -> ld_reset_all ()
   (* COMPUTE dests = EQUAL expr: arm the dest wait; dests are bare
      identifiers, which keep the arm (below). *)
   | Parser.COMPUTE ->
       ld_compute_pending := true;
       ld_underway := false;
       ld_needs_operand := false
   (* [=]: COMPUTE's own (armed above) or a bare condition [=] opens an
      expression and requires an operand; the [IS]/[OR]-[EQUAL]
      comparison tails open the comparison but require [TO] next. *)
   | Parser.EQUAL ->
       if !ld_compute_pending then begin
         ld_underway := true;
         ld_needs_operand := true;
         ld_compute_pending := false
       end else begin
         ld_underway := true;
         ld_needs_operand :=
           (match !ld_prev with
            | Some Parser.IS | Some Parser.OR -> false
            | _ -> true)
       end
   (* Arithmetic operators and glyph comparisons: an operand is required
      and an arithmetic/relational expression is underway. MULTIPLY and
      DIVIDE share their tokens with the statement verbs, so they set
      only the requirement: as operators the expression is already
      underway from [=] or an enclosing operator; as verbs there is no
      expression to continue. *)
   | Parser.PLUS | Parser.MINUS | Parser.MOD
   | Parser.LESS_THAN | Parser.GREATER_THAN
   | Parser.LESS_EQUAL | Parser.GREATER_EQUAL ->
       ld_underway := true;
       ld_needs_operand := true
   | Parser.MULTIPLY | Parser.DIVIDE ->
       ld_needs_operand := true
   (* Word comparisons open a relational expression (the word itself
      requires no operand: [IS LESS] split across lines stays a
      comment, exactly as before). *)
   | Parser.LESS | Parser.GREATER | Parser.THAN ->
       ld_underway := true
   (* Condition/value clause heads open a fresh (not yet underway)
      condition: a bare operand there is a complete value, not an
      expression under way. *)
   | Parser.IF | Parser.ELSIF | Parser.WHEN | Parser.UNTIL ->
       ld_reset_expr ()
   (* THRU completes a range ([WHEN A THRU B]): ['*'] cannot continue
      it, and the PERFORM paragraph-span use never carries an
      expression either. *)
   | Parser.THRU ->
       ld_underway := false;
       ld_needs_operand := false
   (* An opening paren always requires a following token; the pushed
      kind records whether ['*'] could continue after the matching [)]. *)
   | Parser.LPAREN ->
       let continues =
         match !ld_prev with
         | Some Parser.IF | Some Parser.ELSIF | Some Parser.WHEN
         | Some Parser.UNTIL | Some Parser.AND | Some Parser.OR
         | Some Parser.NOT | Some Parser.COMMA_DELIM
         | Some (Parser.INTEGER_LITERAL _) -> false
         | _ -> true
       in
       ld_paren_stack := continues :: !ld_paren_stack;
       ld_compute_pending := false;
       ld_needs_operand := true
   | Parser.RPAREN ->
       ld_last_rparen_continues :=
         (match !ld_paren_stack with
          | kind :: rest -> ld_paren_stack := rest; kind
          | [] -> false);
       ld_compute_pending := false;
       ld_needs_operand := false
   (* Dest identifiers keep a COMPUTE-dest arm ([COMPUTE A B C = ...]).
      FUNCTION/LENGTH pass through an enclosing expression unchanged;
      TO threads the [IS EQUAL TO] tail. *)
   | Parser.IDENTIFIER _ -> ld_needs_operand := false
   | Parser.FUNCTION | Parser.LENGTH | Parser.LENGTH_OF
   | Parser.NOT | Parser.AND | Parser.OR | Parser.OF
   | Parser.CONTAINS | Parser.IN | Parser.TO | Parser.COMMA_DELIM -> ()
   (* Operands satisfy a pending requirement. A stale COMPUTE arm is
      cleared (only identifiers can be dests; anything else there is
      invalid code that refuses downstream either way). *)
   | Parser.INTEGER_LITERAL _ | Parser.DECIMAL_LITERAL _
   | Parser.STRING_LITERAL _
   | Parser.TRUE | Parser.FALSE | Parser.ZERO | Parser.ZEROS
   | Parser.ZEROES | Parser.SPACES | Parser.LOW_VALUES
   | Parser.LEVEL01 | Parser.LEVEL05 | Parser.LEVEL10 | Parser.LEVEL15
   | Parser.LEVEL20 | Parser.LEVEL25 | Parser.LEVEL77 | Parser.LEVEL88
   | Parser.PICTURE_STRING _ | Parser.UNDERSCORE ->
       ld_compute_pending := false;
       ld_needs_operand := false
   (* Everything else (statement verbs, clause keywords, IS, END-*,
      FROM/USING/..., the INTEGER declaration keyword) closes any open
      expression. *)
   | _ -> ld_reset_expr ());
  ld_prev := Some tok

(** True for tokens that end an operand: identifiers, literals, level
    numbers, figurative constants, picture strings, [_]. *)
let ld_ends_operand = function
  | Parser.IDENTIFIER _ | Parser.INTEGER_LITERAL _
  | Parser.DECIMAL_LITERAL _ | Parser.STRING_LITERAL _
  | Parser.TRUE | Parser.FALSE | Parser.ZERO | Parser.ZEROS
  | Parser.ZEROES | Parser.SPACES | Parser.LOW_VALUES
  | Parser.LEVEL01 | Parser.LEVEL05 | Parser.LEVEL10 | Parser.LEVEL15
  | Parser.LEVEL20 | Parser.LEVEL25 | Parser.LEVEL77 | Parser.LEVEL88
  | Parser.PICTURE_STRING _ | Parser.UNDERSCORE -> true
  | _ -> false

(** LD-C1 refusal test for a line-start ['*']: rule (i) when the
    previous token requires an operand, else rule (ii) when it ends an
    operand in an underway expression ([)] consults the popped paren
    kind). Only consulted inside PROCEDURE DIVISION. *)
let ld_star_refuses () =
  !ld_in_proc
  && (!ld_needs_operand
     || match !ld_prev with
        | Some Parser.RPAREN -> !ld_underway && !ld_last_rparen_continues
        | Some tok -> !ld_underway && ld_ends_operand tok
        | None -> false)

(** Decode a hex string of even length over [0-9a-fA-F] to a raw
    byte string. Used by the x"…" hex-literal lex rule so contracts
    can embed binary bytestrings inline — needed for CIP-68
    asset-name prefixes (0x000643B0 / 0x000DE140), BLS / secp256k1
    constants, and any other non-ASCII bytestring literal. *)
let hex_to_byte_string hex =
  let len = String.length hex in
  if len mod 2 <> 0 then
    raise (LexError ("Hex literal has odd length", Lexing.dummy_pos));
  let buf = Buffer.create (len / 2) in
  let hex_val c =
    if c >= '0' && c <= '9' then Char.code c - Char.code '0'
    else if c >= 'a' && c <= 'f' then Char.code c - Char.code 'a' + 10
    else if c >= 'A' && c <= 'F' then Char.code c - Char.code 'A' + 10
    else
      raise (LexError
        (Printf.sprintf "Invalid hex char '%c' in x\"…\" literal" c,
         Lexing.dummy_pos))
  in
  for i = 0 to (len / 2) - 1 do
    let hi = hex_val hex.[i * 2] in
    let lo = hex_val hex.[i * 2 + 1] in
    Buffer.add_char buf (Char.chr ((hi lsl 4) lor lo))
  done;
  Buffer.contents buf

(** CU-130 (residual-closure R1, 2026-10-07): located range refusal for
    integer literals. The [INTEGER_LITERAL] token carries a native 63-bit
    OCaml int, so a decimal digit run beyond the bound used to die in an
    uncaught [int_of_string] [Failure] — the bare "int_of_string"
    diagnostic recorded at
    CU-130-spectrum-finance-cardano-dex.cabol:362:35 (literal
    9223372036854775807 = 2^63-1, Spectrum Finance's maxLqCap). A
    compiler must never crash on source text: every digit run is now
    either emitted as an exact [INTEGER_LITERAL] or refused HERE with a
    located [LexError] that spells the literal and the range boundary.

    The bound is enforced by exact decimal string comparison against
    4611686018427387903 (2^62-1 = [max_int]); no bignum dependency is
    added to the parser library. Both signs share the one magnitude
    bound (the interim sanctioned literal range is +/- (2^62-1); note
    the 63-bit carrier's true floor is -2^62 — the language rule is the
    symmetric bound, and the diagnostic says exactly that). In-range
    programs keep their exact former values, so this is purely
    defect-hardening: nothing that parsed before parses differently, and
    what used to crash is now a located refusal. *)
let int_literal_bound = "4611686018427387903"  (* 2^62-1 = max_int *)

(** Strip [_] digit separators and leading zeros from a digit run.
    Returns "" exactly for an all-zero run (value 0). *)
let normalize_int_digits s =
  let digits = String.concat "" (String.split_on_char '_' s) in
  let len = String.length digits in
  let rec first_nonzero i =
    if i < len && digits.[i] = '0' then first_nonzero (i + 1) else i
  in
  let start = first_nonzero 0 in
  String.sub digits start (len - start)

(** Decode a digit run (with optional [_] separators) to its
    integer-literal value, refusing magnitudes beyond [int_literal_bound]
    with a located [LexError] at the literal's first character — never an
    uncaught [Failure "int_of_string"]. [negative] is the sign as
    written; only the magnitude is bounded. *)
let integer_literal_of_digits ?(negative = false) s pos =
  match normalize_int_digits s with
  | "" -> 0
  | mag ->
      let beyond =
        String.length mag > String.length int_literal_bound
        || (String.length mag = String.length int_literal_bound
            && String.compare mag int_literal_bound > 0)
      in
      if beyond then
        raise (LexError
          (Printf.sprintf
             "Integer literal %s%s is out of range: CABOL integer \
              literals must lie between -4611686018427387903 and \
              4611686018427387903 (+/- (2^62-1), the 63-bit integer \
              path's bound); keep the literal inside this range, or \
              carry the value as data (read it from a datum/redeemer \
              operand)"
             (if negative then "-" else "")
             s,
           pos))
      else begin
        (* mag <= 2^62-1, so [int_of_string] cannot fail and negation
           cannot overflow. *)
        let v = int_of_string mag in
        if negative then -v else v
      end

(** Lane 86 r29 (ADDENDUM 17(1)): decode a decimal literal [intpart.frac]
    to its (scaled value, scale) pair: the value is
    [intpart * 10^flen + frac] with [flen] the fraction digit count, so
    [1.5] is [(15, 1)] and literals align on the decimal point. Only
    the scaled magnitude is bounded (the same +/- (2^62-1) interim
    range as integer literals); the scale itself is the written
    fraction width. [_] separators are stripped from both runs. A
    scaled magnitude beyond the bound is a located [LexError], never
    an [int_of_string] [Failure]. *)
let decimal_literal_of_digits ?(negative = false) intpart fracpart pos =
  let frac_digits =
    String.concat "" (String.split_on_char '_' fracpart)
  in
  let scale = String.length frac_digits in
  let mag =
    match normalize_int_digits (intpart ^ frac_digits) with
    | "" -> "0"
    | m -> m
  in
  let beyond =
    String.length mag > String.length int_literal_bound
    || (String.length mag = String.length int_literal_bound
        && String.compare mag int_literal_bound > 0)
  in
  if beyond then
    raise (LexError
      (Printf.sprintf
         "Decimal literal %s%s.%s is out of range: CABOL decimal \
          literals must have a scaled value between \
          -4611686018427387903 and 4611686018427387903 (+/- (2^62-1), \
          the 63-bit integer path's bound); keep the literal inside \
          this range, or carry the value as data (read it from a \
          datum/redeemer operand)"
         (if negative then "-" else "")
         intpart fracpart,
       pos))
  else begin
    let v = int_of_string mag in
    (if negative then -v else v), scale
  end

}

(* Regular expressions *)
let whitespace = [' ' '\t' '\r']+
let newline = '\n'
let digit = ['0'-'9']
let letter = ['A'-'Z' 'a'-'z']
let alphanumeric = letter | digit | '-' | '_'
let identifier = letter alphanumeric*
let integer = digit ('_'? digit)*

(* Picture string pattern - matches complete picture strings after PIC/PICTURE *)
(* This includes all valid COBOL picture characters and repetition counts *)
let pic_string = ['S' 's' '9' 'X' 'x' 'A' 'a' 'V' 'v' 'Z' 'z' 'P' 'p' '+' '-' ',' '.' '$' 'B' 'b' '0' 'C' 'c' 'D' 'd' 'R' 'r' '*' '(' ')' '/' '1'-'9' '0']+
let boolean_pic = ['B' 'b'] ['O' 'o'] ['O' 'o'] ['L' 'l'] ['E' 'e'] ['A' 'a'] ['N' 'n']

(* Main lexing rules.
   [raw_token] is the bare ocamllex rule; the [token] wrapper below it
   records every emitted token in [line_has_token] for the ['*'] rule. *)
rule raw_token = parse
  | whitespace    { raw_token lexbuf }
  | newline       { update_loc lexbuf; raw_token lexbuf }

  (* COBOL-style full-line comments - asterisk as the first
     non-whitespace character of its line, at ANY column.
     DEF-C-10 (revised 2026-10-02): the old rule treated any ['*']
     beginning before column 20 as a comment start, which silently ate
     `COMPUTE C = A * B` written at an early column (the [MULTIPLY]
     and everything after it vanished into [comment]). The column test
     is gone: [line_has_token] is false here exactly when the ['*'] is
     the first non-whitespace character on the line, and only then is
     it a comment. A ['*'] after any token on the same line is ALWAYS
     [MULTIPLY], at any column — EXCEPT the locked two-character
     inline-comment digraph ['*>'], which the route-landing lane
     (2026-10-03) added below per CBL-23/LOCK: a bare ['*'] followed
     by anything other than ['>'] is still MULTIPLY. *)

  (* QR route landing 2026-10-03: the locked-surface inline comment
     tail `*>` (CBL-23; LOCK:12-13 `03 FILLER USAGE DATA. *> inputs`;
     used by every corpus artifact). COBOL's standard indicator: `*>`
     comments out the rest of the line. Matched BEFORE the bare ['*']
     rule so only the two-character digraph is a comment — a bare
     ['*'] after tokens stays MULTIPLY (DEF-C-10, M-C's CBL-53 row),
     and existing programs never lexed `*>` as anything (a ['*']
     followed immediately by ['>'] was MULTIPLY then an invalid ['>']
     token, i.e. a rejection — so this only adds accepted surface). *)
  | "*>"     { comment lexbuf }
  | '*' {
      if !line_has_token then MULTIPLY
      (* LD-C1 (user decision 2026-11-13, r2 revision): a `*` comment
         line inside an unfinished statement is a located refusal. The
         state test ([ld_star_refuses], computed from parser token
         context in [note_token], never from the comment's text) fires
         exactly when the previous significant token is an operator or
         [=]/[(] requiring an operand, or ends an operand in a COMPUTE
         right-hand side or an arithmetic/relational expression. Anything
         else stays a comment: prose and numbered lists after
         WHEN/ELSE/END-IF/conditions/period-less statements, bare `*`
         lines, comments after a period or at file start, and the `*>`
         digraph anywhere (the documented escape hatch). *)
      else if ld_star_refuses () then
        raise (LexError
          ("'*' starts a comment inside an unfinished statement; use \
            *> for a comment or put the operand on the previous line",
           lexbuf.lex_start_p))
      else comment lexbuf
    }
  
  (* Level numbers — recognized only when they START before column 20
     of their source line. We measure [lex_start_p] (the position WHERE
     the lexeme begins) rather than [lex_curr_p] (the position AFTER
     the match): with the latter, a deeply-nested level number at
     indent 19 ends at column 21, fails the [< 20] check, and falls
     through to INTEGER_LITERAL — silently breaking grammar that
     expected LEVEL20. Starting-position semantics let nested OCCURS
     groups indent to col 19 (one tab past col 15) without losing the
     level token. *)
  | "77"          { if lexbuf.lex_start_p.pos_cnum - lexbuf.lex_start_p.pos_bol < 20
                    then LEVEL77 else INTEGER_LITERAL 77 }
  | "01"          { if lexbuf.lex_start_p.pos_cnum - lexbuf.lex_start_p.pos_bol < 20
                    then LEVEL01 else INTEGER_LITERAL 1 }
  | "05"          { if lexbuf.lex_start_p.pos_cnum - lexbuf.lex_start_p.pos_bol < 20
                    then LEVEL05 else INTEGER_LITERAL 5 }
  | "10"          { if lexbuf.lex_start_p.pos_cnum - lexbuf.lex_start_p.pos_bol < 20
                    then LEVEL10 else INTEGER_LITERAL 10 }
  | "15"          { if lexbuf.lex_start_p.pos_cnum - lexbuf.lex_start_p.pos_bol < 20
                    then LEVEL15 else INTEGER_LITERAL 15 }
  | "20"          { if lexbuf.lex_start_p.pos_cnum - lexbuf.lex_start_p.pos_bol < 20
                    then LEVEL20 else INTEGER_LITERAL 20 }
  | "25"          { if lexbuf.lex_start_p.pos_cnum - lexbuf.lex_start_p.pos_bol < 20
                    then LEVEL25 else INTEGER_LITERAL 25 }
  | "88"          { if lexbuf.lex_start_p.pos_cnum - lexbuf.lex_start_p.pos_bol < 20
                    then LEVEL88 else INTEGER_LITERAL 88 }
  
  (* Operators and delimiters *)
  | '.'           { DOT }
  | '+'           { PLUS }
  (* Signed integer literal vs binary subtraction. The pattern
     greedily matches `-` plus optional digit-run. OCamllex's
     longest-match rule means the `-` alone falls out when no
     digit follows (e.g. `- ` or `-X`). When digits DO follow:

       - Binary-subtraction context (prev token was an
         expression-ending value: IDENT / INT / RPAREN / level
         / TRUE / FALSE / …): push the digits back into the
         lex buffer and emit MINUS. The next lex re-reads the
         digits as their own INTEGER_LITERAL.
       - Otherwise (after EQUAL / TO / COMMA / LPAREN / MOVE /
         CALL / start-of-input / …): consume the digit run and
         emit INTEGER_LITERAL(-n).

     Only lex_curr_pos is adjusted on push-back — the resulting
     positional drift of subsequent token positions by len(digits)
     is accepted here, while [pic_clause]'s period push-back
     (DEF-C-07) rewinds both lex_curr_pos and pos_cnum. *)
  (* Lane 86 r29 (ADDENDUM 17(1)): a signed decimal literal ([-1.5]).
     The longest match wins over the integer rule below, so [-1.5]
     lexes whole here while [-1] still falls to that rule. In
     binary-subtraction context the digit run is pushed back exactly
     like the integer rule does, so [X-1.5] stays [X MINUS 1.5]. *)
  | '-' (integer '.' integer as d) {
      match String.index_opt d '.' with
      | Some i ->
          let ip = String.sub d 0 i
          and fp = String.sub d (i + 1) (String.length d - i - 1) in
          if is_value_producing_token !prev_emitted_token then begin
            let len = String.length d in
            lexbuf.lex_curr_pos <- lexbuf.lex_curr_pos - len;
            lexbuf.lex_curr_p <- {
              lexbuf.lex_curr_p with
              pos_cnum = lexbuf.lex_curr_p.pos_cnum - len
            };
            MINUS
          end else
            DECIMAL_LITERAL
              (decimal_literal_of_digits ~negative:true ip fp
                 lexbuf.lex_start_p)
      | None -> MINUS
    }
  | '-' (integer as i)? {
      match i with
      | None -> MINUS
      | Some s ->
          if is_value_producing_token !prev_emitted_token then begin
            (* Push the digits back into the lex buffer so the next
               call emits them as their own INTEGER_LITERAL. Rewind
               both lex_curr_pos (byte index in the buffer) AND
               lex_curr_p.pos_cnum (the line-relative column used
               by the parser for $endpos / $startpos reporting) so
               subsequent token positions stay correct. Digit runs
               can't contain newlines, so pos_lnum / pos_bol need
               no adjustment. *)
            let len = String.length s in
            lexbuf.lex_curr_pos <- lexbuf.lex_curr_pos - len;
            lexbuf.lex_curr_p <- {
              lexbuf.lex_curr_p with
              pos_cnum = lexbuf.lex_curr_p.pos_cnum - len
            };
            MINUS
          end else
            (* CU-130: range-checked decode — a magnitude beyond
               +/- (2^62-1) raises a located LexError here (at the '-'),
               not an uncaught int_of_string Failure. *)
            INTEGER_LITERAL (integer_literal_of_digits ~negative:true s lexbuf.lex_start_p)
    }
  | '*'           { MULTIPLY }
  | '/'           { DIVIDE }
  | '='           { EQUAL }
  | "<="          { LESS_EQUAL }
  | ">="          { GREATER_EQUAL }
  | '<'           { LESS_THAN }
  | '>'           { GREATER_THAN }
  | '('           { LPAREN }
  | ')'           { RPAREN }
  | ','           { COMMA_DELIM }
  | '_'           { UNDERSCORE }
  
  (* Hex bytestring literals: x"abcd" / X"abcd" / x'abcd' / X'abcd'.
     Listed BEFORE the identifier rule so a bare `x` followed by a
     quote is detected as a hex-literal opener rather than the
     start of an identifier. The longest-match rule still picks
     `xfoo` as an identifier when no quote follows. *)
  | ['x' 'X'] '"'  { reset_string_buffer(); hex_string_double lexbuf }
  | ['x' 'X'] '\'' { reset_string_buffer(); hex_string_single lexbuf }

  (* String literals *)
  | '"'           { reset_string_buffer(); string_double lexbuf }
  | '\''          { reset_string_buffer(); string_single lexbuf }
  
  (* Lane 86 r29 (ADDENDUM 17(1)): decimal literals ([1.5] is the
     scaled value 15 at scale 1). Listed before the integer rule;
     the longest match already prefers it, and a trailing statement
     DOT never joins (it needs digits after the point). Picture
     strings ([PIC 99.99]) lex in [pic_clause] mode, never here. *)
  | (integer as ip) '.' (integer as fp) {
      DECIMAL_LITERAL (decimal_literal_of_digits ip fp lexbuf.lex_start_p)
    }
  (* Integer literals *)
  | integer as i  {
      (* CU-130: range-checked decode — a magnitude beyond
         +/- (2^62-1) raises a located LexError at the digit run's
         first character, not an uncaught int_of_string Failure. *)
      INTEGER_LITERAL (integer_literal_of_digits i lexbuf.lex_start_p)
    }
  
  (* Keywords and identifiers *)
  | identifier as id {
      match to_upper id with
      (* IDENTIFICATION DIVISION keywords *)
      | "IDENTIFICATION" -> IDENTIFICATION
      | "DIVISION" -> DIVISION
      | "CONTRACT-ID" -> CONTRACT_ID
      | "AUTHOR" -> AUTHOR
      | "VERSION" -> VERSION
      | "DATE-WRITTEN" -> DATE_WRITTEN
      | "CONTRACT-HASH" -> CONTRACT_HASH
      | "MINTING-POLICY-OF" -> MINTING_POLICY_OF
      | "SCRIPT-PURPOSE" -> SCRIPT_PURPOSE
      | "SPENDING" -> SPENDING
      | "MINTING" -> MINTING
      | "CERTIFYING" -> CERTIFYING
      | "REWARDING" -> REWARDING
      | "VOTING" -> VOTING
      | "PROPOSING" -> PROPOSING

      (* ENVIRONMENT DIVISION keywords *)
      | "ENVIRONMENT" -> ENVIRONMENT
      | "CONFIGURATION" -> CONFIGURATION
      | "SECTION" -> SECTION
      | "COMPILER-TARGET" -> COMPILER_TARGET
      | "SPECIAL-NAMES" -> SPECIAL_NAMES
      | "DECIMAL-POINT" -> DECIMAL_POINT
      | "IS" -> IS
      | "COMMA" -> COMMA
      | "ON-CHAIN-IO" -> ON_CHAIN_IO
      | "REFERENCE-SCRIPT-CONTROL" -> REFERENCE_SCRIPT_CONTROL
      | "REFERENCE-INPUT-CONTROL" -> REFERENCE_INPUT_CONTROL
      | "SELECT" -> SELECT
      | "ASSIGN" -> ASSIGN
      | "TO" -> TO
      | "SCRIPT-HASH" -> SCRIPT_HASH
      | "KEY-HASH" -> KEY_HASH
      | "UTXO-REFERENCE" -> UTXO_REFERENCE
      | "REFERENCE-INPUT" -> REFERENCE_INPUT
      | "TX-INPUT" -> TX_INPUT
      
      (* DATA DIVISION keywords *)
      | "DATA" -> DATA
      | "DATA-FIELD" -> DATA_FIELD
      | "WORKING-STORAGE" -> WORKING_STORAGE
      | "LEDGER-STORAGE" -> LEDGER_STORAGE
      | "WITNESS-STORAGE" -> WITNESS_STORAGE
      | "LINKAGE" -> LINKAGE
      | "PICTURE" -> PICTURE
      | "PIC" -> PIC
      | "USAGE" -> USAGE
      | "DISPLAY" -> DISPLAY
      | "COMP-5" -> COMP_5
      | "BINARY" -> BINARY
      | "OCTET-VECTOR" -> OCTET_VECTOR
      | "OCTET-ECTOR" -> OCTET_VECTOR_TYPO
      | "COMPUTATIONAL-X" -> COMPUTATIONAL_X
      | "ZK-FIELD-ELEMENT" -> ZK_FIELD_ELEMENT
      | "STAKE-CREDENTIAL" -> STAKE_CREDENTIAL
      | "REWARD-ADDRESS" -> REWARD_ADDRESS
      | "OCCURS" -> OCCURS
      | "TIMES" -> TIMES
      | "INDEXED" -> INDEXED
      | "BY" -> BY
      | "VALUE" -> VALUE
      | "ZERO" -> ZERO
      | "ZEROS" -> ZEROS
      | "ZEROES" -> ZEROES
      | "SPACE" -> SPACES
      | "SPACES" -> SPACES
      | "LOW-VALUE" | "LOW-VALUES" -> LOW_VALUES
      | "REDEFINES" -> REDEFINES
      | "FIELD-INDEX" -> FIELD_INDEX

      (* VERIFICATION DIVISION keywords *)
      | "VERIFICATION" -> VERIFICATION
      | "BLASTER" -> BLASTER
      | "THEOREM" -> THEOREM
      | "END-THEOREM" -> END_THEOREM
      | "ASSUME" -> ASSUME
      | "PARAMETER" -> PARAMETER
      | "SCRIPT" -> SCRIPT
      | "ACCEPTS" -> ACCEPTS
      | "THEN" -> THEN
      | "TRANSACTION" -> TRANSACTION
      
      (* PROCEDURE DIVISION keywords *)
      | "PROCEDURE" -> PROCEDURE
      | "ENTRY-POINT" -> ENTRY_POINT
      | "IF" -> IF
      | "ELSE" -> ELSE
      | "ELSIF" -> ELSIF
      | "END-IF" -> END_IF
      | "EVALUATE" -> EVALUATE
      | "WHEN" -> WHEN
      | "OTHER" -> OTHER
      | "END-EVALUATE" -> END_EVALUATE
      | "PERFORM" -> PERFORM
      | "VARYING" -> VARYING
      | "FROM" -> FROM
      | "UNTIL" -> UNTIL
      | "END-PERFORM" -> END_PERFORM
      | "MAP-OF" -> MAP_OF
      | "BYTESTRING" -> BYTESTRING
      | "INTEGER" -> INTEGER
      | "MATCHING" -> MATCHING
      | "CONSTR" -> CONSTR
      | "CONSTR-TAG" -> CONSTR_TAG
      | "EACH" -> EACH
      | "END-FOR" -> END_FOR
      | "EXIT" -> EXIT
      | "EXIT-CIRCUIT" -> EXIT_CIRCUIT
      | "CONTINUE" -> CONTINUE
      (* Lane 44 r7 (G1): CYCLE (EXIT PERFORM CYCLE), TEST (WITH
         TEST). No tracked .cabol uses these words as bare
         identifiers outside comments, strings, the REPLACE
         directive (pre-lex textual), and hyphenated names —
         verified by whole-word survey, 2026-11. *)
      | "CYCLE" -> CYCLE
      | "TEST" -> TEST
      | "MOVE" -> MOVE
      | "CORRESPONDING" | "CORR" -> CORRESPONDING
      | "ADD" -> ADD
      | "SUBTRACT" -> SUBTRACT
      | "STRING" -> STRING
      | "UNSTRING" -> UNSTRING
      | "DELIMITED" -> DELIMITED
      | "INTO" -> INTO
      | "END-STRING" -> END_STRING
      | "END-UNSTRING" -> END_UNSTRING
      | "SIZE" -> SIZE
      | "POINTER" -> POINTER
      | "SET" -> SET
      | "COMPUTE" -> COMPUTE
      | "INSPECT" -> INSPECT
      | "TALLYING" -> TALLYING
      | "LENGTH" -> LENGTH
      | "LENGTH-OF" -> LENGTH_OF
      | "REPLACING" -> REPLACING
      | "LEADING" -> LEADING
      | "FIRST" -> FIRST
      | "FOR" -> FOR
      | "ANY" -> ANY
      | "ASSET" -> ASSET
      | "OF" -> OF
      | "VALIDATE" -> VALIDATE
      | "SIGNATURE" -> SIGNATURE
      | "SIGNATURES" -> SIGNATURES
      | "TIME-RANGE" -> TIME_RANGE
      | "AFTER" -> AFTER
      | "BEFORE" -> BEFORE
      | "ASSERT" -> ASSERT
      | "CONTINUING" -> CONTINUING
      | "OUTPUT" -> OUTPUT
      | "COUNT" -> COUNT
      | "HAS-VALUE" -> HAS_VALUE
      | "HAS-DATUM" -> HAS_DATUM
      | "WITH" -> WITH_KW
      | "MATCHES" -> MATCHES
      | "MINTED-VALUE" -> MINTED_VALUE
      | "REJECT" -> REJECT
      | "REJECT-TRANSACTION" -> REJECT_TRANSACTION
      | "CODE" -> CODE
      | "GOBACK" | "GO-BACK" -> GOBACK
      | "ACCEPT" -> ACCEPT
      | "CALL" -> CALL
      | "USING" -> USING
      | "RETURNING" -> RETURNING
      | "BECAUSE" -> BECAUSE
      | "END" -> END
      | "CONTRACT" -> CONTRACT
      | "NOT" -> NOT
      | "CONTAINS" -> CONTAINS
      | "CONTAINING" -> CONTAINING
      | "EQUAL" -> EQUAL
      | "LESS" -> LESS
      | "GREATER" -> GREATER
      | "THAN" -> THAN
      | "IN" -> IN
      | "AND" -> AND
      | "OR" -> OR
      | "TRUE" -> TRUE
      | "FALSE" -> FALSE
      | "FUNCTION" -> FUNCTION
      | "ALL" -> ALL
      | "DISCLOSE" -> DISCLOSE
      | "DISCLOSURE" -> DISCLOSURE
      | "THRU" | "THROUGH" -> THRU
      | "WHERE" -> WHERE
      | "ON" -> ON
      | "ERROR" -> ERROR
      | "END-ADD" -> END_ADD
      | "END-SUBTRACT" -> END_SUBTRACT
      | "END-COMPUTE" -> END_COMPUTE
      (* M-C: COBOL word-form integer modulo (`COMPUTE X = A MOD B`,
         the arithmetic_expression rule of the same name). ocamllex
         longest-match keeps `MOD-INTEGER` — the FUNCTION spelling — a
         single IDENTIFIER; only the bare word MOD becomes the keyword. *)
      | "MOD" -> MOD
      | "SEARCH" -> SEARCH
      | "END-SEARCH" -> END_SEARCH
      | "AT" -> AT
      | "DATUM-FIELD" -> DATUM_FIELD
      | "LEAST" -> LEAST

      (* Context-sensitive Blaster theorem metric keywords. Recognized as
         tokens ONLY inside a theorem body (see [blaster_mode]); the [when]
         guards fail outside it and matching falls through to IDENTIFIER, so
         these words stay unreserved everywhere else in the language. *)
      | "TOTAL-QUANTITY" when !blaster_mode -> TOTAL_QUANTITY
      | "ASSET-COUNT" when !blaster_mode -> ASSET_COUNT

      (* If not a keyword, it's an identifier *)
      | _ -> IDENTIFIER id
    }
  
  (* End of file *)
  | eof           { EOF }
  
  (* Catch-all for errors. D4 (user decision 2026-10-27; lane 36 R3):
     report the offending character's own position ([lex_start_p], a
     0-based column like every other stored position) — [lex_curr_p]
     already sits PAST the character, so storing it made the printed
     1-based column overshoot by one (`@` as the 12th character
     printed 15:13 instead of 15:12). *)
  | _ as c        {
      raise (LexError (Printf.sprintf "Unexpected character: %c" c, lexbuf.lex_start_p))
    }

(* Special rule for after PIC/PICTURE keyword *)
and pic_clause = parse
  | whitespace    { pic_clause lexbuf }  (* Skip whitespace *)
  | boolean_pic   { PICTURE_STRING "BOOLEAN" }
  | pic_string as ps {
      (* Check if the picture string ends with a period that should be a separate token *)
      let len = String.length ps in
      if len > 0 && ps.[len-1] = '.' && len > 1 then begin
        (* Push back the period. DEF-C-07: rewind BOTH lex_curr_pos (byte
           index in the buffer) and lex_curr_p.pos_cnum (line-relative
           column), matching the signed-literal push-back at the '-'
           rule — rewinding only lex_curr_pos made every subsequent
           same-line token report a +1 column drift. *)
        let actual_pic = String.sub ps 0 (len-1) in
        lexbuf.lex_curr_pos <- lexbuf.lex_curr_pos - 1;
        lexbuf.lex_curr_p <-
          { lexbuf.lex_curr_p with
            pos_cnum = lexbuf.lex_curr_p.pos_cnum - 1
          };
        PICTURE_STRING actual_pic
      end else
        PICTURE_STRING ps
    }
  | ""            { raw_token lexbuf }  (* No picture string found, continue normal lexing *)

(* Comment handling - COBOL style full-line comments starting with * *)
and comment = parse
  | newline       { update_loc lexbuf; raw_token lexbuf }
  | _             { comment lexbuf }
  | eof           { EOF }

(* String literals with double quotes *)
and string_double = parse
  | '"'           { STRING_LITERAL (get_string()) }
  | '\\'          { escape string_double lexbuf }
  | newline       {
      raise (LexError ("Unterminated string literal", lexbuf.lex_curr_p))
    }
  | _ as c        { add_char_to_string c; string_double lexbuf }
  | eof           {
      raise (LexError ("Unterminated string literal", lexbuf.lex_curr_p))
    }

(* String literals with single quotes *)
and string_single = parse
  | '\''          { STRING_LITERAL (get_string()) }
  | '\\'          { escape string_single lexbuf }
  | newline       {
      raise (LexError ("Unterminated string literal", lexbuf.lex_curr_p))
    }
  | _ as c        { add_char_to_string c; string_single lexbuf }
  | eof           {
      raise (LexError ("Unterminated string literal", lexbuf.lex_curr_p))
    }

(* Hex bytestring literal x"abcd": accumulates hex chars in the
   shared string buffer, decodes to raw bytes on closing quote,
   emits a STRING_LITERAL token. Whitespace between hex chars is
   tolerated for readability of long literals (e.g. BLS keys). *)
and hex_string_double = parse
  | '"'              {
      let hex = get_string () in
      try STRING_LITERAL (hex_to_byte_string hex)
      with LexError (msg, _) -> raise (LexError (msg, lexbuf.lex_curr_p))
    }
  | [' ' '\t']+      { hex_string_double lexbuf }  (* tolerate ws *)
  | newline          {
      update_loc lexbuf; hex_string_double lexbuf  (* tolerate wrap *)
    }
  | ['0'-'9' 'a'-'f' 'A'-'F'] as c
                     { add_char_to_string c; hex_string_double lexbuf }
  | _ as c           {
      raise (LexError
        (Printf.sprintf "Invalid char '%c' in x\"…\" literal" c,
         lexbuf.lex_curr_p))
    }
  | eof              {
      raise (LexError ("Unterminated x\"…\" literal", lexbuf.lex_curr_p))
    }

(* Same as above but single-quoted. *)
and hex_string_single = parse
  | '\''             {
      let hex = get_string () in
      try STRING_LITERAL (hex_to_byte_string hex)
      with LexError (msg, _) -> raise (LexError (msg, lexbuf.lex_curr_p))
    }
  | [' ' '\t']+      { hex_string_single lexbuf }
  | newline          { update_loc lexbuf; hex_string_single lexbuf }
  | ['0'-'9' 'a'-'f' 'A'-'F'] as c
                     { add_char_to_string c; hex_string_single lexbuf }
  | _ as c           {
      raise (LexError
        (Printf.sprintf "Invalid char '%c' in x'…' literal" c,
         lexbuf.lex_curr_p))
    }
  | eof              {
      raise (LexError ("Unterminated x'…' literal", lexbuf.lex_curr_p))
    }

(* Escape sequences in strings *)
and escape cont = parse
  | 'n'           { add_char_to_string '\n'; cont lexbuf }
  | 't'           { add_char_to_string '\t'; cont lexbuf }
  | 'r'           { add_char_to_string '\r'; cont lexbuf }
  | '\\'          { add_char_to_string '\\'; cont lexbuf }
  | '"'           { add_char_to_string '"'; cont lexbuf }
  | '\''          { add_char_to_string '\''; cont lexbuf }
  | _ as c        {
      raise (LexError (Printf.sprintf "Invalid escape sequence: \\%c" c, lexbuf.lex_curr_p))
    }

{
(** State variable to track if we should look for picture strings *)
let pic_mode = ref false

(** Queue for tokens that need to be returned *)
let token_queue = Queue.create ()

(** Reset module-level lexer state at the start of a new parse so
    state from a previous parse (PIC mode, queued tokens, the
    [`-` / digit] previous-token tracker, the theorem-body keyword
    window) doesn't leak across.

    M7 invariant: [from_string] / [from_channel] call this before any
    token is produced, and every [Parse.parse_*] entry invokes those
    under [Parse.parse_mutex], so sequential and concurrent parses are
    isolated. Note the globals may legitimately remain set after an
    ABORTED parse (e.g. [blaster_mode] stays true if the input stops
    inside a theorem body) — isolation is provided by the reset at the
    START of the next parse, not by cleanup at the end of a failed one.
    Direct [Lexer] users outside [Parse] must call [reset_state] (via
    [from_string]/[from_channel]) before lexing. *)
let reset_state () =
  pic_mode := false;
  Queue.clear token_queue;
  prev_emitted_token := None;
  blaster_mode := false;
  line_has_token := false;
  ld_in_proc := false;
  ld_pending_div := None;
  ld_reset_all ();
  ld_prev := None;
  Syntax_helper.qr_reset_source_levels ()

(** Token entry point: the bare rule plus the [line_has_token]
    emission record for the ['*'] rule and the LD-C1 expression-state
    record ([note_token]). All [Lexer.token] users — [next_token] below
    and direct external callers — go through here. *)
let token lexbuf =
  let tok = raw_token lexbuf in
  line_has_token := true;
  note_token tok;
  tok

(** Create a lexer from a string *)
let from_string filename str =
  reset_state ();
  let lexbuf = Lexing.from_string str in
  lexbuf.lex_curr_p <- { lexbuf.lex_curr_p with pos_fname = filename };
  lexbuf

(** Create a lexer from a channel *)
let from_channel filename chan =
  reset_state ();
  let lexbuf = Lexing.from_channel chan in
  lexbuf.lex_curr_p <- { lexbuf.lex_curr_p with pos_fname = filename };
  lexbuf

(** Get the next token *)
let next_token lexbuf =
  let tok =
    if not (Queue.is_empty token_queue) then begin
      let tok = Queue.take token_queue in
      line_has_token := true;
      note_token tok;
      tok
    end else if !pic_mode then begin
      pic_mode := false;
      let tok = pic_clause lexbuf in
      line_has_token := true;
      note_token tok;
      tok
    end else
      token lexbuf
  in
  (* Toggle PIC mode regardless of source (queue or fresh lex) so
     a PIC token that was queued still arms the next call's
     pic_clause dispatch. *)
  (match tok with
   | PIC | PICTURE -> pic_mode := true
   (* Enter / leave the theorem-body keyword window. THEOREM itself is
      consumed before the flag flips on, and END_THEOREM while the flag is
      still on, so the window is exactly the body between them. *)
   | THEOREM -> blaster_mode := true
   | END_THEOREM -> blaster_mode := false
   | _ -> ());
  (* Record the emission for the `'-' / digit` lex rule. *)
  prev_emitted_token := Some tok;
  tok

(** Convert token to string for debugging *)
let string_of_token = function
  | Parser.IDENTIFICATION -> "IDENTIFICATION"
  | Parser.DIVISION -> "DIVISION"
  | Parser.CONTRACT_ID -> "CONTRACT-ID"
  | Parser.AUTHOR -> "AUTHOR"
  | Parser.VERSION -> "VERSION"
  | Parser.DATE_WRITTEN -> "DATE-WRITTEN"
  | Parser.CONTRACT_HASH -> "CONTRACT-HASH"
  | Parser.MINTING_POLICY_OF -> "MINTING-POLICY-OF"
  | Parser.SCRIPT_PURPOSE -> "SCRIPT-PURPOSE"
  | Parser.SPENDING -> "SPENDING"
  | Parser.MINTING -> "MINTING"
  | Parser.CERTIFYING -> "CERTIFYING"
  | Parser.REWARDING -> "REWARDING"
  | Parser.VOTING -> "VOTING"
  | Parser.PROPOSING -> "PROPOSING"
  | Parser.ENVIRONMENT -> "ENVIRONMENT"
  | Parser.CONFIGURATION -> "CONFIGURATION"
  | Parser.SECTION -> "SECTION"
  | Parser.COMPILER_TARGET -> "COMPILER-TARGET"
  | Parser.SPECIAL_NAMES -> "SPECIAL-NAMES"
  | Parser.DECIMAL_POINT -> "DECIMAL-POINT"
  | Parser.IS -> "IS"
  | Parser.COMMA -> "COMMA"
  | Parser.ON_CHAIN_IO -> "ON-CHAIN-IO"
  | Parser.REFERENCE_SCRIPT_CONTROL -> "REFERENCE-SCRIPT-CONTROL"
  | Parser.REFERENCE_INPUT_CONTROL -> "REFERENCE-INPUT-CONTROL"
  | Parser.SELECT -> "SELECT"
  | Parser.ASSIGN -> "ASSIGN"
  | Parser.TO -> "TO"
  | Parser.SCRIPT_HASH -> "SCRIPT-HASH"
  | Parser.KEY_HASH -> "KEY-HASH"
  | Parser.UTXO_REFERENCE -> "UTXO-REFERENCE"
  | Parser.REFERENCE_INPUT -> "REFERENCE-INPUT"
  | Parser.TX_INPUT -> "TX-INPUT"
  | Parser.DATA -> "DATA"
  | Parser.WORKING_STORAGE -> "WORKING-STORAGE"
  | Parser.LEDGER_STORAGE -> "LEDGER-STORAGE"
  | Parser.WITNESS_STORAGE -> "WITNESS-STORAGE"
  | Parser.LINKAGE -> "LINKAGE"
  | Parser.VERIFICATION -> "VERIFICATION"
  | Parser.BLASTER -> "BLASTER"
  | Parser.THEOREM -> "THEOREM"
  | Parser.END_THEOREM -> "END-THEOREM"
  | Parser.ASSUME -> "ASSUME"
  | Parser.PARAMETER -> "PARAMETER"
  | Parser.SCRIPT -> "SCRIPT"
  | Parser.ACCEPTS -> "ACCEPTS"
  | Parser.THEN -> "THEN"
  | Parser.TRANSACTION -> "TRANSACTION"
  | Parser.PICTURE -> "PICTURE"
  | Parser.PIC -> "PIC"
  | Parser.USAGE -> "USAGE"
  | Parser.DISPLAY -> "DISPLAY"
  | Parser.COMP_5 -> "COMP-5"
  | Parser.OCTET_VECTOR -> "OCTET-VECTOR"
  | Parser.OCTET_VECTOR_TYPO -> "OCTET-ECTOR"
  | Parser.COMPUTATIONAL_X -> "COMPUTATIONAL-X"
  | Parser.ZK_FIELD_ELEMENT -> "ZK-FIELD-ELEMENT"
  | Parser.STAKE_CREDENTIAL -> "STAKE-CREDENTIAL"
  | Parser.REWARD_ADDRESS -> "REWARD-ADDRESS"
  | Parser.OCCURS -> "OCCURS"
  | Parser.TIMES -> "TIMES"
  | Parser.INDEXED -> "INDEXED"
  | Parser.BY -> "BY"
  | Parser.VALUE -> "VALUE"
  | Parser.ZERO -> "ZERO"
  | Parser.ZEROS -> "ZEROS"
  | Parser.ZEROES -> "ZEROES"
  | Parser.SPACES -> "SPACES"
  | Parser.LOW_VALUES -> "LOW-VALUES"
  | Parser.REDEFINES -> "REDEFINES"
  | Parser.FIELD_INDEX -> "FIELD-INDEX"
  | Parser.PROCEDURE -> "PROCEDURE"
  | Parser.ENTRY_POINT -> "ENTRY-POINT"
  | Parser.IF -> "IF"
  | Parser.ELSE -> "ELSE"
  | Parser.ELSIF -> "ELSIF"
  | Parser.END_IF -> "END-IF"
  | Parser.EVALUATE -> "EVALUATE"
  | Parser.WHEN -> "WHEN"
  | Parser.OTHER -> "OTHER"
  | Parser.END_EVALUATE -> "END-EVALUATE"
  | Parser.PERFORM -> "PERFORM"
  | Parser.VARYING -> "VARYING"
  | Parser.FROM -> "FROM"
  | Parser.UNTIL -> "UNTIL"
  | Parser.END_PERFORM -> "END-PERFORM"
  | Parser.MAP_OF -> "MAP-OF"
  | Parser.BYTESTRING -> "BYTESTRING"
  | Parser.INTEGER -> "INTEGER"
  | Parser.MATCHING -> "MATCHING"
  | Parser.CONSTR -> "CONSTR"
  | Parser.CONSTR_TAG -> "CONSTR-TAG"
  | Parser.EACH -> "EACH"
  | Parser.END_FOR -> "END-FOR"
  | Parser.EXIT -> "EXIT"
  | Parser.EXIT_CIRCUIT -> "EXIT-CIRCUIT"
  | Parser.CONTINUE -> "CONTINUE"
  | Parser.CYCLE -> "CYCLE"
  | Parser.TEST -> "TEST"
  | Parser.MOVE -> "MOVE"
  | Parser.CORRESPONDING -> "CORRESPONDING"
  | Parser.ADD -> "ADD"
  | Parser.SUBTRACT -> "SUBTRACT"
  | Parser.STRING -> "STRING"
  | Parser.UNSTRING -> "UNSTRING"
  | Parser.DELIMITED -> "DELIMITED"
  | Parser.INTO -> "INTO"
  | Parser.END_STRING -> "END-STRING"
  | Parser.END_UNSTRING -> "END-UNSTRING"
  | Parser.SIZE -> "SIZE"
  | Parser.POINTER -> "POINTER"
  | Parser.SET -> "SET"
  | Parser.COMPUTE -> "COMPUTE"
  | Parser.INSPECT -> "INSPECT"
  | Parser.TALLYING -> "TALLYING"
  | Parser.LENGTH -> "LENGTH"
  | Parser.LENGTH_OF -> "LENGTH-OF"
  | Parser.REPLACING -> "REPLACING"
  | Parser.LEADING -> "LEADING"
  | Parser.FIRST -> "FIRST"
  | Parser.FOR -> "FOR"
  | Parser.ANY -> "ANY"
  | Parser.ASSET -> "ASSET"
  | Parser.OF -> "OF"
  | Parser.VALIDATE -> "VALIDATE"
  | Parser.SIGNATURE -> "SIGNATURE"
  | Parser.SIGNATURES -> "SIGNATURES"
  | Parser.TIME_RANGE -> "TIME-RANGE"
  | Parser.AFTER -> "AFTER"
  | Parser.BEFORE -> "BEFORE"
  | Parser.ASSERT -> "ASSERT"
  | Parser.CONTINUING -> "CONTINUING"
  | Parser.OUTPUT -> "OUTPUT"
  | Parser.COUNT -> "COUNT"
  | Parser.HAS_VALUE -> "HAS-VALUE"
  | Parser.HAS_DATUM -> "HAS-DATUM"
  | Parser.WITH_KW -> "WITH"
  | Parser.MATCHES -> "MATCHES"
  | Parser.MINTED_VALUE -> "MINTED-VALUE"
  | Parser.REJECT -> "REJECT"
  | Parser.REJECT_TRANSACTION -> "REJECT-TRANSACTION"
  | Parser.CODE -> "CODE"
  | Parser.GOBACK -> "GO-BACK"
  | Parser.ACCEPT -> "ACCEPT"
  | Parser.RETURNING -> "RETURNING"
  | Parser.BECAUSE -> "BECAUSE"
  | Parser.END -> "END"
  | Parser.CONTRACT -> "CONTRACT"
  | Parser.CONTAINS -> "CONTAINS"
  | Parser.CONTAINING -> "CONTAINING"
  | Parser.DOT -> "."
  | Parser.PLUS -> "+"
  | Parser.MINUS -> "-"
  | Parser.MULTIPLY -> "*"
  | Parser.DIVIDE -> "/"
  | Parser.MOD -> "MOD"
  | Parser.EQUAL -> "="
  | Parser.LESS_THAN -> "<"
  | Parser.GREATER_THAN -> ">"
  | Parser.LESS_EQUAL -> "<="
  | Parser.GREATER_EQUAL -> ">="
  | Parser.LESS -> "LESS"
  | Parser.GREATER -> "GREATER"
  | Parser.THAN -> "THAN"
  | Parser.NOT -> "NOT"
  | Parser.LPAREN -> "("
  | Parser.RPAREN -> ")"
  | Parser.LEVEL77 -> "77"
  | Parser.LEVEL01 -> "01"
  | Parser.LEVEL05 -> "05"
  | Parser.LEVEL10 -> "10"
  | Parser.LEVEL15 -> "15"
  | Parser.LEVEL88 -> "88"
  | Parser.LEVEL20 -> "20"
  | Parser.LEVEL25 -> "25"
  | Parser.BINARY -> "BINARY"
  | Parser.IN -> "IN"
  | Parser.AND -> "AND"
  | Parser.OR -> "OR"
  | Parser.TRUE -> "TRUE"
  | Parser.FALSE -> "FALSE"
  | Parser.FUNCTION -> "FUNCTION"
  | Parser.ALL -> "ALL"
  | Parser.DISCLOSE -> "DISCLOSE"
  | Parser.DISCLOSURE -> "DISCLOSURE"
  | Parser.SEARCH -> "SEARCH"
  | Parser.END_SEARCH -> "END-SEARCH"
  | Parser.AT -> "AT"
  | Parser.DATUM_FIELD -> "DATUM-FIELD"
  | Parser.DATA_FIELD -> "DATA-FIELD"
  | Parser.TOTAL_QUANTITY -> "TOTAL-QUANTITY"
  | Parser.ASSET_COUNT -> "ASSET-COUNT"
  | Parser.THRU -> "THRU"
  | Parser.WHERE -> "WHERE"
  | Parser.LEAST -> "LEAST"
  | Parser.ON -> "ON"
  | Parser.ERROR -> "ERROR"
  | Parser.END_ADD -> "END-ADD"
  | Parser.END_SUBTRACT -> "END-SUBTRACT"
  | Parser.END_COMPUTE -> "END-COMPUTE"
  | Parser.CALL -> "CALL"
  | Parser.USING -> "USING"
  | Parser.COMMA_DELIM -> ","
  | Parser.UNDERSCORE -> "_"
  | Parser.IDENTIFIER s -> Printf.sprintf "IDENTIFIER(%s)" s
  | Parser.STRING_LITERAL s -> Printf.sprintf "STRING(%S)" s
  | Parser.INTEGER_LITERAL i -> Printf.sprintf "INTEGER(%d)" i
  | Parser.DECIMAL_LITERAL (v, s) ->
      Printf.sprintf "DECIMAL(%s)" (decimal_literal_text_fallback v s)
  | Parser.PICTURE_STRING s -> Printf.sprintf "PICTURE(%s)" s
  | Parser.EOF -> "EOF"
}
