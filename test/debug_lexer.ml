open Cabol_parser

let () =
  let source = {|IDENTIFICATION DIVISION.
CONTRACT-ID. debug.

ENVIRONMENT DIVISION.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 TABLE-DATA.
   05 ITEM OCCURS 3 TIMES INDEXED BY I.
          10 ITEM-VALUE PIC 9.

PROCEDURE DIVISION.
MAIN.
    GO-BACK.

END CONTRACT debug.|} in
  
  let lexbuf = Lexer.from_string "test.cabol" source in
  let rec lex_all () =
    let tok = Lexer.next_token lexbuf in
    let pos = lexbuf.Lexing.lex_curr_p in
    Printf.printf "Line %d, Col %d: %s\n" 
      pos.pos_lnum 
      (pos.pos_cnum - pos.pos_bol)
      (match tok with
       | Parser.LEVEL01 -> "LEVEL01"
       | Parser.LEVEL05 -> "LEVEL05"
       | Parser.LEVEL10 -> "LEVEL10"
       | Parser.LEVEL15 -> "LEVEL15"
       | Parser.LEVEL20 -> "LEVEL20"
       | Parser.LEVEL25 -> "LEVEL25"
       | Parser.LEVEL77 -> "LEVEL77"
       | Parser.LEVEL88 -> "LEVEL88"
       | Parser.INTEGER_LITERAL n -> Printf.sprintf "INTEGER(%d)" n
       | Parser.IDENTIFIER s -> Printf.sprintf "ID(%s)" s
       | Parser.DATA -> "DATA"
       | Parser.DIVISION -> "DIVISION"
       | Parser.WORKING_STORAGE -> "WORKING_STORAGE"
       | Parser.SECTION -> "SECTION"
       | Parser.DOT -> "DOT"
       | Parser.PICTURE -> "PICTURE"
       | Parser.PIC -> "PIC"
       | Parser.PICTURE_STRING s -> Printf.sprintf "PICSTRING(%s)" s
       | Parser.PROCEDURE -> "PROCEDURE"
       | Parser.EOF -> "EOF"
       | _ -> "OTHER");
    if tok <> Parser.EOF then lex_all ()
  in
  lex_all ()