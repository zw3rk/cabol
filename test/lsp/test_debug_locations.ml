(* Debug location issues *)

open Cabol_common.Ast

let test_file = "/Users/angerman/Projects/zw3rk/cabol/test/test_nested_of.cabol"

let () =
  (* Read file *)
  let ic = open_in test_file in
  let content = really_input_string ic (in_channel_length ic) in
  close_in ic;
  
  (* Parse *)
  match Cabol_parser.Parse.parse_string ~filename:test_file content with
  | Error err ->
      Printf.printf "Parse error: %s\n" (Cabol_parser.Parse.format_error err)
  | Ok prog ->
      let data_div = prog.data.node in
      
      (* Print division locations *)
      Printf.printf "DATA DIVISION location: line %d-%d, col %d-%d\n" 
        prog.data.loc.line_start prog.data.loc.line_end
        prog.data.loc.col_start prog.data.loc.col_end;
      
      (* Print first few entries from each section with their locations *)
      let print_entries name entries =
        if entries <> [] then begin
          Printf.printf "\n%s:\n" name;
          List.iter (fun entry ->
            match entry.node with
            | DataDescription desc ->
                Printf.printf "  - %s at line %d, col %d\n" desc.name
                  entry.loc.line_start entry.loc.col_start
            | ConditionName cond ->
                Printf.printf "  - %s (condition) at line %d, col %d\n" cond.name
                  entry.loc.line_start entry.loc.col_start
          ) (List.take (min 3 (List.length entries)) entries)
        end
      in
      
      print_entries "DATUM-RECORD" data_div.datum_record;
      print_entries "REDEEMER-RECORD" data_div.redeemer_record;
      print_entries "SCRIPT-CONTEXT-RECORD" data_div.script_context_record;
      
      (* Check extracted symbols and their locations *)
      Printf.printf "\nExtracted symbols with LSP locations:\n";
      let symbols = Cabol_lsp.Lsp_utils.extract_symbols prog in
      List.iter (fun (sym : Cabol_lsp.Lsp_types.symbol_info) ->
        let Lsp.Types.Location.{ range; _ } = sym.definition_loc in
        Printf.printf "  - %-20s at LSP line %d (1-based: %d)\n" sym.name 
          range.start.line (range.start.line + 1)
      ) (List.filter (fun s -> List.mem s.Cabol_lsp.Lsp_types.name 
           ["CONFIG-DATA"; "REQUEST-DATA"; "TX-INFO"; "SETTINGS"; "TX-DETAILS"]) symbols)