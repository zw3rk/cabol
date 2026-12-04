(* Common types for LSP implementation *)

open Lsp.Types

(* Symbol information *)
type symbol_info = {
  name : string;
  kind : SymbolKind.t;
  definition_loc : Location.t;
  mutable references : Location.t list;
}

(* Document info *)
type document_info = {
  uri : DocumentUri.t;
  version : int;
  content : string;
  ast : Cabol_common.Ast.program option;
  diagnostics : Diagnostic.t list;
  symbols : DocumentSymbol.t list;
}