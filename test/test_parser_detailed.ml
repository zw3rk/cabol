open Cabol_parser

let parse_string str =
  let lexbuf = Lexing.from_string str in
  try
    let _ast = Parser.program Lexer.token lexbuf in
    Printf.printf "Parse successful!\n";
    true
  with
  | Parser.Error ->
      let pos = lexbuf.Lexing.lex_curr_p in
      Printf.printf "Parse error at line %d, column %d\n"
        pos.Lexing.pos_lnum
        (pos.Lexing.pos_cnum - pos.Lexing.pos_bol);
      (* Get current line for context *)
      let lines = String.split_on_char '\n' str in
      if pos.Lexing.pos_lnum <= List.length lines then begin
        let line = List.nth lines (pos.Lexing.pos_lnum - 1) in
        Printf.printf "Line content: %s\n" line;
        Printf.printf "Error position: %s^\n" (String.make (pos.Lexing.pos_cnum - pos.Lexing.pos_bol) ' ')
      end;
      false
  | Lexer.LexError (msg, pos) ->
      Printf.printf "Lex error: %s at line %d\n" msg pos.Lexing.pos_lnum;
      false

let test_minimal () =
  Printf.printf "\nTesting minimal linkage section:\n";
  let program = {|IDENTIFICATION DIVISION.
CONTRACT-ID. Test.

ENVIRONMENT DIVISION.

DATA DIVISION.
LINKAGE SECTION.
   01 DATUM-RECORD.
   01 REDEEMER-RECORD.
   01 SCRIPT-CONTEXT-RECORD.

PROCEDURE DIVISION.
MAIN.
    REJECT TRANSACTION.
    
END CONTRACT Test.|} in
  let _ = parse_string program in
  ()

let test_alternate () =
  Printf.printf "\nTesting alternate formatting:\n";
  (* Try without line breaks between records *)
  let program = {|IDENTIFICATION DIVISION.
CONTRACT-ID. Test.

ENVIRONMENT DIVISION.

DATA DIVISION.
LINKAGE SECTION.
01 DATUM-RECORD. 01 REDEEMER-RECORD. 01 SCRIPT-CONTEXT-RECORD.

PROCEDURE DIVISION.
MAIN.
    REJECT TRANSACTION.
    
END CONTRACT Test.|} in
  let _ = parse_string program in
  ()

let test_with_entries () =
  Printf.printf "\nTesting linkage section with entries:\n";
  let program = {|IDENTIFICATION DIVISION.
CONTRACT-ID. Test.

ENVIRONMENT DIVISION.

DATA DIVISION.
LINKAGE SECTION.
01 DATUM-RECORD.
   05 AMOUNT PIC 9(18).
01 REDEEMER-RECORD.
   05 ACTION PIC X(10).
01 SCRIPT-CONTEXT-RECORD.
   05 TX-INFO PIC X(100).

PROCEDURE DIVISION.
MAIN.
    REJECT TRANSACTION.
    
END CONTRACT Test.|} in
  let _ = parse_string program in
  ()

let test_occurs_issue () =
  Printf.printf "\nTesting OCCURS clause issue:\n";
  let program = {|IDENTIFICATION DIVISION.
CONTRACT-ID. Test.

ENVIRONMENT DIVISION.

DATA DIVISION.
LINKAGE SECTION.
01 DATUM-RECORD.
   05 SCR-SIGNATORIES OCCURS 10 TIMES.

PROCEDURE DIVISION.
MAIN.
    REJECT TRANSACTION.
    
END CONTRACT Test.|} in
  let _ = parse_string program in
  ()

let () =
  test_minimal ();
  test_alternate ();
  test_with_entries ();
  test_occurs_issue ()