(** Raw parser test bypassing Parse module *)

open Cabol_parser
open Cabol_common.Ast

let test_direct str =
  Printf.printf "\n=== Direct parser test: ===\n%s\n" str;
  Printf.printf "===========================\n";
  
  let lexbuf = Lexer.from_string "test.cabol" str in
  try
    let prog = Parser.program Lexer.next_token lexbuf in
    Printf.printf "✓ Success! Contract: %s\n" prog.identification.node.contract_id
  with
  | Parser.Error ->
      let pos = lexbuf.Lexing.lex_curr_p in
      Printf.printf "✗ Parser.Error at line %d, col %d\n" 
        pos.pos_lnum (pos.pos_cnum - pos.pos_bol);
      (* Try to get current token *)
      (try
        let tok = Lexer.next_token lexbuf in
        Printf.printf "Next token would be: %s\n"
          (match tok with
           | Parser.DATA -> "DATA"
           | Parser.DIVISION -> "DIVISION"
           | Parser.PROCEDURE -> "PROCEDURE"
           | Parser.IDENTIFIER s -> Printf.sprintf "IDENTIFIER(%s)" s
           | Parser.EOF -> "EOF"
           | _ -> "OTHER")
      with _ -> ())
  | Lexer.LexError (msg, pos) ->
      Printf.printf "✗ Lexer error at line %d, col %d: %s\n" 
        pos.pos_lnum (pos.pos_cnum - pos.pos_bol) msg
  | e ->
      Printf.printf "✗ Other error: %s\n" (Printexc.to_string e)

let () =
  (* Test simplest possible program *)
  test_direct {|IDENTIFICATION DIVISION.
CONTRACT-ID. test.
PROCEDURE DIVISION.
END CONTRACT test.|};

  (* Test with DATA DIVISION *)
  test_direct {|IDENTIFICATION DIVISION.
CONTRACT-ID. test2.
DATA DIVISION.
PROCEDURE DIVISION.
END CONTRACT test2.|};
  
  (* Test with actual content *)
  test_direct {|IDENTIFICATION DIVISION.
CONTRACT-ID. test3.
DATA DIVISION.
WORKING-STORAGE SECTION.
    01 X PIC 9.
PROCEDURE DIVISION.
    MAIN.
        GO-BACK.
END CONTRACT test3.|}