(** Test with all required divisions *)

open Cabol_parser

let test_complete str =
  Printf.printf "\n=== Testing complete program: ===\n%s\n" str;
  Printf.printf "=================================\n";
  
  match Parse.parse_string ~filename:"test.cabol" str with
  | Ok prog ->
      Printf.printf "✓ Success! Contract: %s\n" prog.Cabol_common.Ast.identification.node.contract_id
  | Error err ->
      Printf.printf "✗ Parse error at line %d, col %d:\n%s\n" 
        err.line err.column err.message

let () =
  (* Test with all divisions *)
  test_complete {|IDENTIFICATION DIVISION.
CONTRACT-ID. complete.

ENVIRONMENT DIVISION.

DATA DIVISION.

PROCEDURE DIVISION.
    MAIN.
        GO-BACK.

END CONTRACT complete.|};

  (* Test minimal with environment *)
  test_complete {|IDENTIFICATION DIVISION.
CONTRACT-ID. minimal.
ENVIRONMENT DIVISION.
DATA DIVISION.
PROCEDURE DIVISION.
END CONTRACT minimal.|}