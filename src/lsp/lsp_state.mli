(** LSP server state management *)

open Lsp.Types
open Lsp_types

(** Server state *)
type t

(** Create initial server state *)
val create : unit -> t

(** Update client capabilities *)
val set_client_capabilities : t -> ClientCapabilities.t -> t

(** Set initialization options *)
val set_initialization_options : t -> Yojson.Safe.t -> t

(** Set the workspace root directory (captured from [initialize.rootUri]).
    Consumed by the workspace/symbol provider. *)
val set_workspace_root : t -> string option -> unit

(** Retrieve the workspace root if known. *)
val workspace_root : t -> string option

(** Replace the server-wide settings (parsed from initializationOptions). *)
val set_settings : t -> Lsp_settings.t -> unit

(** Retrieve the current settings. *)
val settings : t -> Lsp_settings.t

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

(** Find symbol information *)
val find_symbol_info : t -> DocumentUri.t -> string -> symbol_info option

(** Check if client supports a specific capability *)
val client_supports :
  t ->
  [< `WorkspaceEdit | `DocumentChanges | `SymbolKind of SymbolKind.t list ] ->
  bool