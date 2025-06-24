(** LSP server state management *)

open Lsp.Types

(** Parsed document information *)
type document_info = {
  uri : DocumentUri.t;
  version : int;
  content : string;
  ast : Cabol_common.Ast.program option;
  diagnostics : Diagnostic.t list;
  symbols : DocumentSymbol.t list;
}

(** Symbol information for go-to-definition and find-references *)
type symbol_info = {
  name : string;
  kind : SymbolKind.t;
  definition_loc : Location.t;
  mutable references : Location.t list;
}

(** Server state *)
type t

(** Create initial server state *)
val create : unit -> t

(** Update client capabilities *)
val set_client_capabilities : t -> ClientCapabilities.t -> t

(** Set initialization options *)
val set_initialization_options : t -> Yojson.Safe.t -> t

(** Get document information *)
val get_document : t -> DocumentUri.t -> document_info option

(** Update document with new content and analysis results *)
val update_document :
  t ->
  DocumentUri.t ->
  version:int ->
  content:string ->
  ast:Cabol_common.Ast.program option ->
  diagnostics:Diagnostic.t list ->
  symbols:DocumentSymbol.t list ->
  unit

(** Remove document from state *)
val remove_document : t -> DocumentUri.t -> unit

(** Get diagnostics for a document *)
val get_diagnostics : t -> DocumentUri.t -> Diagnostic.t list

(** Update symbol table for a document *)
val update_symbols : t -> DocumentUri.t -> (string, symbol_info) Hashtbl.t -> unit

(** Find symbol at given position *)
val find_symbol_at_position : t -> DocumentUri.t -> Position.t -> string option

(** Get all document symbols *)
val get_document_symbols : t -> DocumentUri.t -> DocumentSymbol.t list

(** Find symbol definition location *)
val find_definition : t -> DocumentUri.t -> string -> Location.t option

(** Find all references to a symbol *)
val find_references : t -> DocumentUri.t -> string -> Location.t list

(** Check if client supports a specific capability *)
val client_supports :
  t ->
  [< `WorkspaceEdit | `DocumentChanges | `SymbolKind of SymbolKind.t list ] ->
  bool