(** Test program for the parser interface *)
open Cabol_parser

let test_file filename =
  Printf.printf "=== Testing %s ===\n" filename;
  
  match Parse.parse_and_validate_file filename with
  | Ok program ->
      Printf.printf "✓ Successfully parsed and validated\n";
      
      (* Print metadata *)
      let meta = Parse.get_metadata program in
      Printf.printf "Contract: %s\n" meta.name;
      Option.iter (Printf.printf "Author: %s\n") meta.author;
      Option.iter (Printf.printf "Version: %s\n") meta.version;
      Option.iter (Printf.printf "Date: %s\n") meta.date;
      
      (* Print identifiers *)
      let ids = Parse.collect_identifiers program in
      if ids <> [] then begin
        Printf.printf "Identifiers: %s\n" (String.concat ", " ids)
      end;
      
      (* Use pretty printer *)
      Parse.pp_program Format.std_formatter program;
      Printf.printf "\n"
      
  | Error err ->
      Printf.printf "✗ Parse error:\n";
      Parse.print_error err;
      Printf.printf "\n"

let test_string () =
  Printf.printf "=== Testing string parsing ===\n";
  
  let source = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. StringTest.

ENVIRONMENT DIVISION.

DATA DIVISION.

PROCEDURE DIVISION.
TEST-PARA.
    REJECT TRANSACTION BECAUSE "Test rejection".
    
END CONTRACT StringTest.
|} in
  
  match Parse.parse_string ~filename:"<test>" source with
  | Ok program ->
      Printf.printf "✓ Successfully parsed from string\n";
      Parse.pp_program Format.std_formatter program
  | Error err ->
      Printf.printf "✗ Error: %s\n" (Parse.format_error err)

let () =
  (* Test string parsing *)
  test_string ();
  Printf.printf "\n";
  
  (* Test file parsing *)
  if Array.length Sys.argv > 1 then
    for i = 1 to Array.length Sys.argv - 1 do
      test_file Sys.argv.(i)
    done
  else begin
    (* Default test files *)
    let test_files = [
      "test/contracts/tiny.cabol";
      "test/contracts/minimal.cabol";
      "test/contracts/simple.cabol";
    ] in
    List.iter test_file test_files
  end