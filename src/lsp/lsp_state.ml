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
  references : Location.t list;
}

(** Server state *)
type t = {
  documents : (DocumentUri.t, document_info) Hashtbl.t;
  symbols : (DocumentUri.t, (string, symbol_info) Hashtbl.t) Hashtbl.t;
  client_capabilities : ClientCapabilities.t option;
  initialization_options : Yojson.Safe.t option;
}

(** Create initial state *)
let create () = {
  documents = Hashtbl.create 32;
  symbols = Hashtbl.create 32;
  client_capabilities = None;
  initialization_options = None;
}

(** Update client capabilities *)
let set_client_capabilities state caps = {
  state with client_capabilities = Some caps
}

(** Set initialization options *)
let set_initialization_options state options = {
  state with initialization_options = Some options
}

(** Get document info *)
let get_document state uri =
  Hashtbl.find_opt state.documents uri

(** Update document *)
let update_document state uri ~version ~content ~ast ~diagnostics ~symbols =
  let doc_info = {
    uri;
    version;
    content;
    ast;
    diagnostics;
    symbols;
  } in
  Hashtbl.replace state.documents uri doc_info

(** Remove document *)
let remove_document state uri =
  Hashtbl.remove state.documents uri;
  Hashtbl.remove state.symbols uri

(** Get all diagnostics for publishing *)
let get_diagnostics state uri =
  match get_document state uri with
  | Some doc -> doc.diagnostics
  | None -> []

(** Update symbols for a document *)
let update_symbols state uri symbol_table =
  Hashtbl.replace state.symbols uri symbol_table

(** Find symbol at position *)
let find_symbol_at_position state uri position =
  match get_document state uri with
  | None -> None
  | Some doc ->
      match doc.ast with
      | None -> None
      | Some ast ->
          (* TODO: Implement AST traversal to find symbol at position *)
          None

(** Get all symbols in document *)
let get_document_symbols state uri =
  match get_document state uri with
  | Some doc -> doc.symbols
  | None -> []

(** Find symbol definition *)
let find_definition state uri symbol_name =
  match Hashtbl.find_opt state.symbols uri with
  | None -> None
  | Some symbol_table ->
      match Hashtbl.find_opt symbol_table symbol_name with
      | None -> None
      | Some sym_info -> Some sym_info.definition_loc

(** Find all references to a symbol *)
let find_references state uri symbol_name =
  match Hashtbl.find_opt state.symbols uri with
  | None -> []
  | Some symbol_table ->
      match Hashtbl.find_opt symbol_table symbol_name with
      | None -> []
      | Some sym_info -> sym_info.references

(** Check if client supports a capability *)
let client_supports state capability =
  match state.client_capabilities with
  | None -> false
  | Some caps ->
      match capability with
      | `WorkspaceEdit ->
          (match caps.workspace with
          | None -> false
          | Some ws ->
              match ws.workspaceEdit with
              | None -> false
              | Some _ -> true)
      | `DocumentChanges ->
          (match caps.workspace with
          | None -> false
          | Some ws ->
              match ws.workspaceEdit with
              | None -> false
              | Some we -> Option.value we.documentChanges ~default:false)
      | `SymbolKind kinds ->
          (match caps.textDocument with
          | None -> true  (* Assume support if not specified *)
          | Some td ->
              match td.documentSymbol with
              | None -> true
              | Some ds ->
                  match ds.symbolKind with
                  | None -> true
                  | Some sk ->
                      List.for_all (fun k ->
                        List.mem k (Option.value sk.valueSet ~default:[]))
                        kinds)