(* Test group vs elementary item distinction *)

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
      (* Extract symbols and check their kinds *)
      Printf.printf "Symbol kinds:\n";
      let symbols = Cabol_lsp.Lsp_utils.extract_symbols prog in
      List.iter (fun (sym : Cabol_lsp.Lsp_types.symbol_info) ->
        let kind_str = match sym.kind with
          | Lsp.Types.SymbolKind.Struct -> "Group item"
          | Lsp.Types.SymbolKind.Variable -> "Elementary item"
          | Lsp.Types.SymbolKind.Boolean -> "Condition"
          | Lsp.Types.SymbolKind.Function -> "Paragraph"
          | Lsp.Types.SymbolKind.Module -> "Module"
          | _ -> "Other"
        in
        Printf.printf "  %-20s : %s\n" sym.name kind_str
      ) symbols;
      
      (* Test get_data_item_children *)
      Printf.printf "\nChildren of TX-DETAILS:\n";
      let children = Cabol_lsp.Lsp_utils.get_data_item_children prog "TX-DETAILS" in
      List.iter (fun child ->
        match child.node with
        | DataDescription desc ->
            Printf.printf "  - %s %s\n" desc.name
              (match desc.picture with Some pic -> "(PIC " ^ pic ^ ")" | None -> "(group)")
        | ConditionName cond ->
            Printf.printf "  - %s (condition)\n" cond.cn_name
      ) children;
      
      Printf.printf "\nChildren of SETTINGS:\n";
      let settings_children = Cabol_lsp.Lsp_utils.get_data_item_children prog "SETTINGS" in
      List.iter (fun child ->
        match child.node with
        | DataDescription desc ->
            Printf.printf "  - %s %s\n" desc.name
              (match desc.picture with Some pic -> "(PIC " ^ pic ^ ")" | None -> "(group)")
        | ConditionName cond ->
            Printf.printf "  - %s (condition)\n" cond.cn_name
      ) settings_children;
      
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
      List.iter (print_symbol 0) doc_symbols