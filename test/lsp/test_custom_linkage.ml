(* Test custom LINKAGE SECTION names *)

open Cabol_common.Ast

let test_file = "/Users/angerman/Projects/zw3rk/cabol/test/test_custom_linkage.cabol"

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
      let record_names = List.map (fun (name, _, _) -> name) data_div.linkage_records in
      Printf.printf "Linkage record names: [%s]\n" (String.concat ", " record_names);
      
      (* Test document symbols *)
      Printf.printf "\nDocument symbols:\n";
      let doc_symbols = Cabol_lsp.Lsp_utils.build_document_symbols prog in
      let rec print_symbol indent sym =
        let prefix = String.make (indent * 2) ' ' in
        Printf.printf "%s%s" prefix sym.Lsp.Types.DocumentSymbol.name;
        (match sym.Lsp.Types.DocumentSymbol.detail with
         | Some d -> Printf.printf " [%s]" d
         | None -> ());
        Printf.printf "\n";
        (match sym.Lsp.Types.DocumentSymbol.children with
         | Some children -> List.iter (print_symbol (indent + 1)) children
         | None -> ())
      in
      List.iter (print_symbol 0) doc_symbols;
      
      (* Test get_data_item_children *)
      Printf.printf "\nChildren of USER-INPUT-DATA:\n";
      let children = Cabol_lsp.Lsp_utils.get_data_item_children prog "USER-INPUT-DATA" in
      List.iter (fun child ->
        match child.node with
        | DataDescription desc ->
            Printf.printf "  - %s %s\n" desc.name
              (match desc.picture with Some pic -> "(PIC " ^ pic ^ ")" | None -> "(group)")
        | ConditionName cond ->
            Printf.printf "  - %s (condition)\n" cond.cn_name
      ) children