(** Standalone parser test to debug DATA DIVISION issue *)

open Cabol_parser
open Cabol_common.Ast

let test_parse str =
  Printf.printf "\n=== Testing parsing of: ===\n%s\n" str;
  Printf.printf "===========================\n";
  
  (* First show tokens *)
  Printf.printf "Tokens:\n";
  let lexbuf = Lexer.from_string "test.cabol" str in
  let tokens = ref [] in
  let rec collect_tokens () =
    let tok = Lexer.next_token lexbuf in
    tokens := tok :: !tokens;
    if tok <> Parser.EOF then collect_tokens ()
  in
  (try collect_tokens () with e -> Printf.printf "Token error: %s\n" (Printexc.to_string e));
  
  (* Now try parsing *)
  Printf.printf "\nParsing:\n";
  match Parse.parse_string ~filename:"test.cabol" str with
  | Ok prog ->
      Printf.printf "✓ Success! Contract: %s\n" prog.identification.node.contract_id
  | Error err ->
      Printf.printf "✗ Parse error at line %d, col %d:\n%s\n" 
        err.line err.column err.message

let () =
  (* Test the minimal failing case *)
  test_parse {|IDENTIFICATION DIVISION.
CONTRACT-ID. minimal.

DATA DIVISION.

PROCEDURE DIVISION.
    MAIN.
        GO-BACK.

END CONTRACT minimal.|};

  (* Test without any content in DATA DIVISION *)
  test_parse {|IDENTIFICATION DIVISION.
CONTRACT-ID. test.
DATA DIVISION.
PROCEDURE DIVISION.
END CONTRACT test.|};

  (* Test with spaces *)
  test_parse {|IDENTIFICATION DIVISION.
CONTRACT-ID. test2.
   DATA DIVISION.
PROCEDURE DIVISION.
END CONTRACT test2.|};

  (* Test DATA alone *)
  test_parse "DATA";
  
  (* Test a simpler version *)
  test_parse {|IDENTIFICATION DIVISION.
CONTRACT-ID. simple.
PROCEDURE DIVISION.
END CONTRACT simple.|}