open Cabol_parser
(** Test program for the lexer.

    TEST-3 (defects batch): besides printing the token stream, the tool
    now checks the one lexer invariant it can check without an oracle
    file — every token's end position is sane (line >= 1) and
    non-decreasing across the stream — and exits 1 naming the offending
    offset when it is not. The channel closes on every path
    ([Fun.protect]: the old shape leaked it when [next_token] raised
    anything but [LexError]).

    Token-kind/lexeme expectations for known inputs live in the OUnit
    suite (test/reg_C07_lexer_columns.ml); exit codes are gated by the
    runtest rules in test/dune. *)

exception Lex_check_failed

let check_pos filename prev (pos : Lexing.position) =
  let prev_line, prev_cnum = !prev in
  let sane = pos.Lexing.pos_lnum >= 1 in
  let monotonic =
    pos.Lexing.pos_lnum > prev_line
    || (pos.Lexing.pos_lnum = prev_line
       && pos.Lexing.pos_cnum >= prev_cnum)
  in
  if not (sane && monotonic) then (
    Printf.eprintf
      "%s: lexer position went backwards: was %d:%d, now %d:%d\n" filename
      prev_line prev_cnum pos.Lexing.pos_lnum pos.Lexing.pos_cnum;
    raise Lex_check_failed);
  prev := (pos.Lexing.pos_lnum, pos.Lexing.pos_cnum)

let test_lexer filename =
  let channel = open_in filename in
  Fun.protect
    ~finally:(fun () -> close_in_noerr channel)
    (fun () ->
      let lexbuf = Lexer.from_channel filename channel in
      let prev = ref (1, 0) in
      let rec loop () =
        match Lexer.next_token lexbuf with
        | Parser.EOF -> Printf.printf "EOF\n"
        | token ->
            let pos = lexbuf.Lexing.lex_curr_p in
            check_pos filename prev pos;
            (* D4: printed columns are 1-based. *)
            Printf.printf "%s:%d:%d: %s\n" pos.Lexing.pos_fname
              pos.Lexing.pos_lnum
              (pos.Lexing.pos_cnum - pos.Lexing.pos_bol + 1)
              (Lexer.string_of_token token);
            loop ()
      in
      try loop ()
      with Lexer.LexError (msg, pos) ->
        Printf.eprintf "%s:%d:%d: Lexical error: %s\n" pos.Lexing.pos_fname
          pos.Lexing.pos_lnum
          (pos.Lexing.pos_cnum - pos.Lexing.pos_bol + 1)
          msg;
        raise Lex_check_failed)

let () =
  if Array.length Sys.argv <> 2 then (
    Printf.eprintf "Usage: %s <filename>\n" Sys.argv.(0);
    exit 1);
  try test_lexer Sys.argv.(1) with Lex_check_failed -> exit 1
