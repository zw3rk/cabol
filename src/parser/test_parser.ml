(** Test program for the parser *)
open Cabol_parser
open Cabol_common.Ast

let test_parser filename =
  let channel = open_in filename in
  let lexbuf = Lexer.from_channel filename channel in
  
  try
    let program = Parser.program Lexer.next_token lexbuf in
    close_in channel;
    
    (* Print basic info about the parsed program *)
    Printf.printf "Successfully parsed: %s\n" filename;
    Printf.printf "Contract ID: %s\n" program.identification.node.contract_id;
    Printf.printf "Number of paragraphs: %d\n" 
      (List.length program.procedure.node.paragraphs);
    
    (* Print paragraph names *)
    List.iter (fun para ->
      Printf.printf "  - Paragraph: %s\n" para.node.name
    ) program.procedure.node.paragraphs;
    
  with
  | Lexer.LexError (msg, pos) ->
      Printf.eprintf "%s:%d:%d: Lexical error: %s\n"
        pos.Lexing.pos_fname
        pos.Lexing.pos_lnum
        (pos.Lexing.pos_cnum - pos.Lexing.pos_bol)
        msg;
      close_in channel;
      exit 1
  | Parser.Error ->
      let pos = lexbuf.Lexing.lex_curr_p in
      Printf.eprintf "%s:%d:%d: Parse error\n"
        pos.Lexing.pos_fname
        pos.Lexing.pos_lnum
        (pos.Lexing.pos_cnum - pos.Lexing.pos_bol);
      close_in channel;
      exit 1
  | e ->
      Printf.eprintf "Unexpected error: %s\n" (Printexc.to_string e);
      close_in channel;
      exit 1

let () =
  if Array.length Sys.argv <> 2 then begin
    Printf.eprintf "Usage: %s <filename>\n" Sys.argv.(0);
    exit 1
  end;
  test_parser Sys.argv.(1)