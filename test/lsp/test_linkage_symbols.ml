(* Test symbol extraction from linkage section *)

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
      (* Check what's in each section *)
      let data_div = prog.data.node in
      Printf.printf "WORKING-STORAGE entries: %d\n" (List.length data_div.working_storage);
      Printf.printf "DATUM-RECORD entries: %d\n" (List.length data_div.datum_record);
      Printf.printf "REDEEMER-RECORD entries: %d\n" (List.length data_div.redeemer_record);
      Printf.printf "SCRIPT-CONTEXT-RECORD entries: %d\n" (List.length data_div.script_context_record);
      Printf.printf "TRANSACTION-SECTION entries: %d\n" (List.length data_div.transaction_section);
      Printf.printf "Linkage record names: [%s]\n" (String.concat ", " data_div.linkage_record_names);
      
      (* Print first few entries from each section *)
      let print_entries name entries =
        if entries <> [] then begin
          Printf.printf "\n%s:\n" name;
          List.iter (fun entry ->
            match entry.node with
            | DataDescription desc ->
                Printf.printf "  - %s (level %s)\n" desc.name
                  (match desc.level with
                   | Level01 -> "01" | Level05 -> "05" | Level10 -> "10"
                   | Level15 -> "15" | Level20 -> "20" | Level25 -> "25"
                   | Level77 -> "77")
            | ConditionName cond ->
                Printf.printf "  - %s (condition)\n" cond.name
          ) (List.take (min 5 (List.length entries)) entries)
        end
      in
      
      print_entries "WORKING-STORAGE" data_div.working_storage;
      print_entries "DATUM-RECORD" data_div.datum_record;
      print_entries "REDEEMER-RECORD" data_div.redeemer_record;
      print_entries "SCRIPT-CONTEXT-RECORD" data_div.script_context_record;
      print_entries "TRANSACTION" data_div.transaction_section;
      
      (* Extract and show symbols *)
      Printf.printf "\nExtracted symbols:\n";
      let symbols = Cabol_lsp.Lsp_utils.extract_symbols prog in
      List.iter (fun (sym : Cabol_lsp.Lsp_types.symbol_info) ->
        Printf.printf "  - %s\n" sym.name
      ) symbols