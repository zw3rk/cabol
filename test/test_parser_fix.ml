(** Quick test for parser fix *)
open Cabol_parser

let () =
  let filename = "test/test_parser_fix.cabol" in
  match Parse.parse_file filename with
  | Ok prog ->
      Printf.printf "✓ Successfully parsed %s\n" filename;
      Printf.printf "  Contract ID: %s\n" prog.Cabol_common.Ast.identification.node.contract_id
  | Error err ->
      Printf.printf "✗ Failed to parse %s\n" filename;
      Parse.print_error err