(** Test program for the lexer *)
open Cabol_parser

let test_lexer filename =
  let channel = open_in filename in
  let lexbuf = Lexer.from_channel filename channel in
  
  let rec loop () =
    match Lexer.next_token lexbuf with
    | Parser.EOF -> 
        Printf.printf "EOF\n";
        close_in channel
    | token ->
        let pos = lexbuf.Lexing.lex_curr_p in
        Printf.printf "%s:%d:%d: %s\n"
          pos.Lexing.pos_fname
          pos.Lexing.pos_lnum
          (pos.Lexing.pos_cnum - pos.Lexing.pos_bol)
          (Lexer.string_of_token token);
        loop ()
  in
  
  try
    loop ()
  with
  | Lexer.LexError (msg, pos) ->
      Printf.eprintf "%s:%d:%d: Lexical error: %s\n"
        pos.Lexing.pos_fname
        pos.Lexing.pos_lnum
        (pos.Lexing.pos_cnum - pos.Lexing.pos_bol)
        msg;
      close_in channel;
      exit 1

let () =
  if Array.length Sys.argv <> 2 then begin
    Printf.eprintf "Usage: %s <filename>\n" Sys.argv.(0);
    exit 1
  end;
  test_lexer Sys.argv.(1)