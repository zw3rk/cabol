(** Minimal lexer test to debug DATA DIVISION issue *)

open Cabol_parser

let test_tokens str =
  Printf.printf "\nTesting: %s\n" str;
  Printf.printf "=================\n";
  let lexbuf = Lexer.from_string "test.cabol" str in
  let rec loop () =
    try
      let tok = Lexer.next_token lexbuf in
      let pos = lexbuf.Lexing.lex_curr_p in
      Printf.printf "Line %d, Col %d: %s\n" 
        pos.pos_lnum 
        (pos.pos_cnum - pos.pos_bol)
        (match tok with
         | Parser.DATA -> "DATA"
         | Parser.DIVISION -> "DIVISION"
         | Parser.DOT -> "DOT"
         | Parser.IDENTIFICATION -> "IDENTIFICATION"
         | Parser.CONTRACT_ID -> "CONTRACT_ID"
         | Parser.IDENTIFIER s -> Printf.sprintf "IDENTIFIER(%s)" s
         | Parser.EOF -> "EOF"
         | Parser.PROCEDURE -> "PROCEDURE"
         | Parser.WORKING_STORAGE -> "WORKING_STORAGE"
         | Parser.SECTION -> "SECTION"
         | _ -> "OTHER");
      if tok <> Parser.EOF then loop ()
    with
    | Lexer.LexError (msg, pos) ->
        Printf.printf "Lexer error at line %d, col %d: %s\n" 
          pos.pos_lnum (pos.pos_cnum - pos.pos_bol) msg
  in
  loop ();
  Printf.printf "\n"

let () =
  (* Test basic keywords *)
  test_tokens "IDENTIFICATION DIVISION.";
  test_tokens "DATA DIVISION.";
  test_tokens "DATA";
  test_tokens "DIVISION";
  test_tokens "DATA DIVISION";
  test_tokens "   DATA DIVISION.";  (* with indentation *)
  
  (* Test the minimal failing case *)
  test_tokens {|IDENTIFICATION DIVISION.
CONTRACT-ID. minimal.

DATA DIVISION.

PROCEDURE DIVISION.|};
  
  (* Test variations *)
  test_tokens "data division.";  (* lowercase *)
  test_tokens "DATA  DIVISION."; (* extra space *)
  test_tokens "DATADIVISION.";   (* no space *)