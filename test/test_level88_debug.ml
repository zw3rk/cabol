open Cabol_parser

let () =
  let source = {|      88 IS-PENDING VALUE 01.|} in
  
  let lexbuf = Lexer.from_string "test.cabol" source in
  let rec lex_all () =
    let tok = Lexer.next_token lexbuf in
    let pos = lexbuf.Lexing.lex_curr_p in
    Printf.printf "Line %d, Col %d (cnum=%d, bol=%d, diff=%d): %s\n" 
      pos.pos_lnum 
      (pos.pos_cnum - pos.pos_bol)
      pos.pos_cnum
      pos.pos_bol
      (pos.pos_cnum - pos.pos_bol)
      (match tok with
       | Parser.LEVEL88 -> "LEVEL88"
       | Parser.INTEGER_LITERAL n -> Printf.sprintf "INTEGER(%d)" n
       | Parser.IDENTIFIER s -> Printf.sprintf "ID(%s)" s
       | Parser.VALUE -> "VALUE"
       | Parser.STRING_LITERAL s -> Printf.sprintf "STRING(%s)" s
       | Parser.DOT -> "DOT"
       | Parser.EOF -> "EOF"
       | _ -> "OTHER");
    if tok <> Parser.EOF then lex_all ()
  in
  lex_all ()