(* Detailed location debugging *)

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
      
      (* Show the linkage record names and their locations *)
      Printf.printf "Linkage record names and locations:\n";
      List.iter2 (fun name loc ->
        Printf.printf "  %s at AST line %d-%d, col %d-%d\n" name 
          loc.line_start loc.line_end loc.col_start loc.col_end
      ) data_div.linkage_record_names data_div.linkage_record_locs;
      
      (* Build document symbols and check their ranges *)
      Printf.printf "\nDocument symbols for 01-level items:\n";
      let doc_symbols = Cabol_lsp.Lsp_utils.build_document_symbols prog in
      let rec find_linkage_items sym =
        if sym.Lsp.Types.DocumentSymbol.name = "LINKAGE SECTION" then
          match sym.Lsp.Types.DocumentSymbol.children with
          | Some children -> children
          | None -> []
        else
          match sym.Lsp.Types.DocumentSymbol.children with
          | Some children -> List.concat_map find_linkage_items children
          | None -> []
      in
      let linkage_items = List.concat_map find_linkage_items doc_symbols in
      List.iter (fun sym ->
        let range = sym.Lsp.Types.DocumentSymbol.range in
        Printf.printf "  %s at LSP line %d (1-based: %d), char %d-%d\n" 
          sym.Lsp.Types.DocumentSymbol.name
          range.start.line 
          (range.start.line + 1)
          range.start.character
          range.end_.character
      ) linkage_items;
      
      (* Also check what the file actually has at those lines *)
      Printf.printf "\nFile content check:\n";
      let lines = String.split_on_char '\n' content in
      List.iteri (fun i line ->
        if i >= 6 && i <= 22 then
          Printf.printf "Line %2d (1-based %2d): %s\n" i (i+1) line
      ) lines