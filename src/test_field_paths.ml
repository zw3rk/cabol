(** Debug program to test field path extraction from CABOL files *)

open Cabol_parser
open Cabol_common.Ast
open Cabol_parser.Hierarchy_builder
open Cabol_cps.Field_analysis

let print_field_entry entry =
  Printf.printf "Field Entry:\n";
  Printf.printf "  Path: [%s]\n" (String.concat "; " entry.path);
  Printf.printf "  Name: %s\n" entry.name;
  Printf.printf "  Position: %d\n" entry.position;
  Printf.printf "  Level: %d\n" entry.level;
  Printf.printf "\n"

let test_field_paths filename =
  let channel = open_in filename in
  let lexbuf = Lexer.from_channel filename channel in

  try
    (* Parse the file *)
    let program = Parser.program Lexer.next_token lexbuf in
    close_in channel;

    Printf.printf "Successfully parsed: %s\n" filename;
    Printf.printf "Contract ID: %s\n" program.identification.node.contract_id;
    Printf.printf "\n";

    (* Process through hierarchy builder *)
    let hierarchical_program = 
      let data_div = program.data in
      (* Process working storage *)
      let processed_working_storage = build_hierarchy data_div.node.working_storage in
      (* Process linkage records *)
      let processed_linkage_records = 
        List.map (fun (name, loc, entries) ->
          (name, loc, build_hierarchy entries)
        ) data_div.node.linkage_records
      in
      { program with 
        data = { data_div with node = { 
          working_storage = processed_working_storage;
          ledger_storage = data_div.node.ledger_storage;
          witness_storage = data_div.node.witness_storage;
          linkage_records = processed_linkage_records;
        } } 
      }
    in

    (* Process through field analysis *)
    let field_info = collect_field_info hierarchical_program in

    Printf.printf "=== FIELD ANALYSIS RESULTS ===\n\n";
    
    (* Print linkage parameters *)
    Printf.printf "Linkage Parameters (in order): [%s]\n\n" 
      (String.concat "; " field_info.linkage_param_names);

    (* Print field entries for each record *)
    List.iter (fun (record_name, fields) ->
      Printf.printf "Record: %s\n" record_name;
      Printf.printf "Number of fields: %d\n" (List.length fields);
      Printf.printf "Fields:\n";
      List.iter (fun field ->
        Printf.printf "  - Path: [%s], Position: %d, Level: %d\n"
          (String.concat "; " field.path) field.position field.level
      ) fields;
      Printf.printf "\n"
    ) field_info.linkage_fields;

    (* Print detailed field entries *)
    Printf.printf "=== DETAILED FIELD ENTRIES ===\n\n";
    List.iter (fun (record_name, fields) ->
      Printf.printf "## Record: %s ##\n\n" record_name;
      List.iter print_field_entry fields
    ) field_info.linkage_fields

  with
  | Lexer.LexError (msg, pos) ->
      Printf.eprintf "%s:%d:%d: Lexical error: %s\n" pos.Lexing.pos_fname
        pos.Lexing.pos_lnum
        (pos.Lexing.pos_cnum - pos.Lexing.pos_bol)
        msg;
      close_in channel;
      exit 1
  | Parser.Error ->
      let pos = lexbuf.Lexing.lex_curr_p in
      Printf.eprintf "%s:%d:%d: Syntax error\n" pos.Lexing.pos_fname
        pos.Lexing.pos_lnum
        (pos.Lexing.pos_cnum - pos.Lexing.pos_bol);
      close_in channel;
      exit 1
  | e ->
      Printf.eprintf "Unexpected error: %s\n" (Printexc.to_string e);
      close_in channel;
      exit 1

let () =
  if Array.length Sys.argv < 2 then (
    Printf.eprintf "Usage: %s <cabol-file>\n" Sys.argv.(0);
    exit 1
  );
  
  let filename = Sys.argv.(1) in
  if not (Sys.file_exists filename) then (
    Printf.eprintf "Error: File '%s' does not exist\n" filename;
    exit 1
  );
  
  test_field_paths filename
