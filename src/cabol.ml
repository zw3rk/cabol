(** Main entry point for the CABOL compiler *)

open Cabol_parser

let usage = "Usage: cabol <command> [options] <file>\n\
Commands:\n\
  parse    Parse and validate a CABOL source file\n\
  ast      Parse and display the AST\n\
  cps      Transform to CPS and display\n\
  compile  Compile to UPLC (not implemented yet)\n"

let parse_command filename =
  match Parse.parse_and_validate_file filename with
  | Ok program ->
      Printf.printf "Successfully parsed: %s\n" filename;
      let meta = Parse.get_metadata program in
      Printf.printf "Contract: %s\n" meta.name;
      Option.iter (Printf.printf "Author: %s\n") meta.author;
      Option.iter (Printf.printf "Version: %s\n") meta.version;
      exit 0
  | Error err ->
      Parse.print_error err;
      exit 1

let ast_command filename =
  match Parse.parse_file filename with
  | Ok program ->
      Printf.printf "AST for: %s\n\n" filename;
      (* For now, just print basic structure *)
      Printf.printf "Contract ID: %s\n" program.identification.node.contract_id;
      Printf.printf "Divisions: IDENTIFICATION, ENVIRONMENT, DATA, PROCEDURE\n";
      Printf.printf "Paragraphs: %d\n" (List.length program.procedure.node.paragraphs);
      exit 0
  | Error err ->
      Parse.print_error err;
      exit 1

let cps_command filename =
  match Parse.parse_file filename with
  | Ok program ->
      let cps_prog = Cabol_cps.Transform.transform_program program in
      Cabol_cps.Cps_pp.pp_program Format.std_formatter cps_prog;
      Format.pp_print_newline Format.std_formatter ();
      exit 0
  | Error err ->
      Parse.print_error err;
      exit 1

let compile_command _filename =
  Printf.eprintf "Compile command not implemented yet\n";
  exit 1

let main () =
  if Array.length Sys.argv < 3 then begin
    Printf.printf "%s" usage;
    exit 1
  end;
  
  let command = Sys.argv.(1) in
  let filename = Sys.argv.(Array.length Sys.argv - 1) in
  
  match command with
  | "parse" -> parse_command filename
  | "ast" -> ast_command filename
  | "cps" -> cps_command filename
  | "compile" -> compile_command filename
  | _ ->
      Printf.eprintf "Unknown command: %s\n%s" command usage;
      exit 1

let () = main ()