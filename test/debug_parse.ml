open Cabol_parser

let () =
  let code = {|IDENTIFICATION DIVISION.
CONTRACT-ID. test.

DATA DIVISION.

PROCEDURE DIVISION.
MAIN.
    GO-BACK.

END CONTRACT test.|} in
  
  Printf.printf "=== Parsing test code ===\n";
  match Parse.parse_string ~filename:"test.cabol" code with
  | Ok prog ->
      Printf.printf "✓ Parse successful!\n";
      Printf.printf "Contract ID: %s\n" prog.identification.node.contract_id
  | Error err ->
      Printf.printf "✗ Parse error:\n";
      Parse.print_error err