(* Test symbol lookup *)

open Cabol_common.Ast

let test_file = "examples/aiken/vesting.cabol"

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
      (* Extract symbols *)
      let symbols = Cabol_lsp.Lsp_utils.extract_symbols prog in
      
      Printf.printf "Extracted symbols:\n";
      List.iter (fun (sym : Cabol_lsp.Lsp_types.symbol_info) ->
        Printf.printf "  - %s [%s]\n" sym.name
          (match sym.kind with
           | Lsp.Types.SymbolKind.Variable -> "Variable"
           | Lsp.Types.SymbolKind.Function -> "Function" 
           | Lsp.Types.SymbolKind.Module -> "Module"
           | Lsp.Types.SymbolKind.Boolean -> "Boolean"
           | _ -> "Other")
      ) symbols;
      
      (* Test finding definitions *)
      Printf.printf "\nTesting find_definition:\n";
      let test_names = ["CONFIG"; "CONFIG-DATA"; "TIME-LIMITS"; "MIN-TIME"] in
      List.iter (fun name ->
        match Cabol_lsp.Lsp_utils.find_definition prog name with
        | Some loc ->
            Printf.printf "  %s: Found at %d:%d-%d:%d\n" name
              loc.line_start loc.col_start loc.line_end loc.col_end
        | None ->
            Printf.printf "  %s: Not found\n" name
      ) test_names