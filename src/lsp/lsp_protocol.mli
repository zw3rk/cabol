(** LSP protocol types and utilities for CABOL language server *)

open Lsp.Types

(** CABOL-specific server capabilities *)
type cabol_server_capabilities = {
  standard_capabilities : ServerCapabilities.t;
  cabol_specific : Yojson.Safe.t option;
}

(** Create default server capabilities for CABOL *)
val make_server_capabilities : unit -> ServerCapabilities.t

(** Convert CABOL AST location to LSP range *)
val ast_loc_to_range : Cabol_common.Ast.loc -> Range.t

(** Convert parser error to LSP diagnostic *)
val parse_error_to_diagnostic : Cabol_parser.Parse.parse_error -> Diagnostic.t

(** Convert CPS transformation error to diagnostic *)
val cps_error_to_diagnostic : loc:Cabol_common.Ast.loc -> Cabol_cps.Transform_error.t -> Diagnostic.t

(** Create document symbol *)
val make_document_symbol :
  name:string ->
  kind:SymbolKind.t ->
  range:Range.t ->
  selection_range:Range.t ->
  children:DocumentSymbol.t list ->
  DocumentSymbol.t

(** Symbol kinds for CABOL elements *)
val symbol_kind_of_data_entry : Cabol_common.Ast.data_entry -> SymbolKind.t
val symbol_kind_paragraph : SymbolKind.t
val symbol_kind_division : SymbolKind.t

(** Create hover information *)
val make_hover : contents:string -> range:Range.t -> Hover.t

(** Create completion item *)
val make_completion_item :
  label:string ->
  kind:CompletionItemKind.t ->
  detail:string ->
  documentation:string ->
  CompletionItem.t

(** Create location for go-to-definition *)
val make_location : uri:DocumentUri.t -> range:Range.t -> Location.t

(** Create text edit for formatting/rename *)
val make_text_edit : range:Range.t -> newText:string -> TextEdit.t

(** Create workspace edit for rename *)
val make_workspace_edit : changes:(DocumentUri.t * TextEdit.t list) list -> WorkspaceEdit.t

(** Create document highlight *)
val make_document_highlight : range:Range.t -> kind:DocumentHighlightKind.t -> DocumentHighlight.t

(** Create error response *)
val make_error_response :
  id:'a ->
  code:Jsonrpc.Response.Error.Code.t ->
  message:string ->
  [> `ResponseError of Jsonrpc.Response.Error.t]

(** Create success response *)
val make_success_response : id:'a -> result:'b -> [> `Response of 'b]