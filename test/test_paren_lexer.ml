open Cabol_parser

let () =
  let source = "MY-VALUE(1)" in
  
  let lexbuf = Lexer.from_string "test.cabol" source in
  let rec lex_all () =
    let tok = Lexer.next_token lexbuf in
    let pos = lexbuf.Lexing.lex_curr_p in
    Printf.printf "Line %d, Col %d: %s\n" 
      pos.pos_lnum 
      (pos.pos_cnum - pos.pos_bol)
      (match tok with
       | Parser.IDENTIFIER s -> Printf.sprintf "ID(%s)" s
       | Parser.LPAREN -> "LPAREN"
       | Parser.RPAREN -> "RPAREN" 
       | Parser.INTEGER_LITERAL n -> Printf.sprintf "INTEGER(%d)" n
       | Parser.EOF -> "EOF"
       | _ -> "OTHER");
    if tok <> Parser.EOF then lex_all ()
  in
  lex_all ()