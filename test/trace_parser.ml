open Cabol_parser
open Cabol_common

let () =
  (* Enable parser trace if available *)
  Parsing.set_trace true;
  
  let filename = Sys.argv.(1) in
  match Parse.parse_file filename with
  | Ok prog ->
      Printf.printf "Success: %s\n" prog.Ast.identification.node.contract_id
  | Error err ->
      Printf.printf "Error:\n";
      Parse.print_error err