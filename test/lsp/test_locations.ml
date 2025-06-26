(* Test LSP document symbols and their locations *)

open Cabol_common.Ast
open Lsp.Types

let test_file = "test/contracts/simple.cabol"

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
      (* Build document symbols *)
      let symbols = Cabol_lsp.Lsp_utils.build_document_symbols prog in
      
      (* Helper to print symbol tree *)
      let rec print_symbol indent sym =
        let Range.{ start; end_ } = DocumentSymbol.(sym.range) in
        Printf.printf "%s%s [%s] @ %d:%d-%d:%d\n"
          indent
          DocumentSymbol.(sym.name)
          (match DocumentSymbol.(sym.kind) with
           | SymbolKind.Module -> "Module"
           | SymbolKind.Namespace -> "Namespace"
           | SymbolKind.Function -> "Function"
           | SymbolKind.Variable -> "Variable"
           | SymbolKind.Boolean -> "Boolean"
           | SymbolKind.Property -> "Property"
           | _ -> "Other")
          start.Position.line start.Position.character
          end_.Position.line end_.Position.character;
        (match DocumentSymbol.(sym.detail) with
         | Some d -> Printf.printf "%s  Detail: %s\n" indent d
         | None -> ());
        (match DocumentSymbol.(sym.children) with
         | Some children -> List.iter (print_symbol (indent ^ "  ")) children
         | None -> ())
      in
      
      Printf.printf "Document Symbols:\n";
      List.iter (print_symbol "") symbols;
      
      (* Also print the actual locations from the AST *)
      Printf.printf "\nActual AST locations:\n";
      Printf.printf "IDENTIFICATION @ %d:%d-%d:%d\n" 
        prog.identification.loc.line_start prog.identification.loc.col_start
        prog.identification.loc.line_end prog.identification.loc.col_end;
      Printf.printf "DATA @ %d:%d-%d:%d\n"
        prog.data.loc.line_start prog.data.loc.col_start
        prog.data.loc.line_end prog.data.loc.col_end;
      Printf.printf "PROCEDURE @ %d:%d-%d:%d\n"
        prog.procedure.loc.line_start prog.procedure.loc.col_start
        prog.procedure.loc.line_end prog.procedure.loc.col_end;
      
      (* Print paragraph locations *)
      Printf.printf "\nParagraph locations:\n";
      List.iter (fun para ->
        Printf.printf "%s @ %d:%d-%d:%d\n"
          para.node.name
          para.loc.line_start para.loc.col_start
          para.loc.line_end para.loc.col_end
      ) prog.procedure.node.paragraphs