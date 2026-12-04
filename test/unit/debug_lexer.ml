(** Debug lexer tokens *)

open Cabol_parser

let () =
  let test_input = "+ - * / = < >" in
  Printf.printf "Testing: %s\n" test_input;
  
  let lexbuf = Lexing.from_string test_input in
  lexbuf.lex_curr_p <- { lexbuf.lex_curr_p with pos_fname = "test" };
  
  let rec print_tokens () =
    match Lexer.token lexbuf with
    | Parser.EOF -> Printf.printf "EOF\n"
    | tok -> 
        Printf.printf "Token: %s\n" (Lexer.string_of_token tok);
        print_tokens ()
  in
  print_tokens ()