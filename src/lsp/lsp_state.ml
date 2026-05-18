(* LSP Server state management *)

open Lsp.Types
open Lsp_types

(* Server state *)
type t = {
  documents : (DocumentUri.t, document_info) Hashtbl.t;
  symbols : (DocumentUri.t, (string, symbol_info) Hashtbl.t) Hashtbl.t;
  client_capabilities : ClientCapabilities.t option;
  initialization_options : Yojson.Safe.t option;
  mutable workspace_root : string option;
    (* Captured from [initialize.rootUri]; used by the
       workspace/symbol provider to know where to look for
       *.cabol files. *)
  mutable settings : Lsp_settings.t;
    (* Parsed from initializationOptions at startup. Updated by
       workspace/didChangeConfiguration if/when we wire that. *)
}

(* Create initial state *)
let create () = {
  documents = Hashtbl.create 10;
  symbols = Hashtbl.create 10;
  client_capabilities = None;
  initialization_options = None;
  workspace_root = None;
  settings = Lsp_settings.defaults;
}

let set_workspace_root state path =
  state.workspace_root <- path

let workspace_root state = state.workspace_root

let set_settings state s = state.settings <- s
let settings state = state.settings

(* Update client capabilities *)
let set_client_capabilities state caps =
  { state with client_capabilities = Some caps }

(* Set initialization options *)
let set_initialization_options state opts =
  { state with initialization_options = Some opts }

(* Get a document *)
let get_document state uri =
  Hashtbl.find_opt state.documents uri

(* Update document *)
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

(* Remove a document *)
let remove_document state uri =
  Hashtbl.remove state.documents uri;
  Hashtbl.remove state.symbols uri

(* Get diagnostics *)
let get_diagnostics state uri =
  match get_document state uri with
  | Some doc -> doc.diagnostics
  | None -> []

(* Update symbol table *)
let update_symbols state uri symbols =
  Hashtbl.replace state.symbols uri symbols

(* Find symbol at position *)
let find_symbol_at_position state uri pos =
  match get_document state uri with
  | None -> None
  | Some doc ->
      match doc.ast with
      | None -> None
      | Some ast ->
          match Lsp_utils.find_identifier_at_pos ast pos with
          | Some (name, _) -> Some name
          | None -> None

(* Get document symbols *)
let get_document_symbols state uri =
  match get_document state uri with
  | Some doc -> doc.symbols
  | None -> []

(* Find definition *)
let find_definition state uri symbol_name =
  match Hashtbl.find_opt state.symbols uri with
  | None -> None
  | Some sym_table ->
      match Hashtbl.find_opt sym_table symbol_name with
      | Some sym -> Some sym.definition_loc
      | None -> None

(* Find references *)
let find_references state uri symbol_name =
  match Hashtbl.find_opt state.symbols uri with
  | None -> []
  | Some sym_table ->
      match Hashtbl.find_opt sym_table symbol_name with
      | Some sym -> sym.references
      | None -> []

(* Find symbol info *)
let find_symbol_info state uri symbol_name =
  match Hashtbl.find_opt state.symbols uri with
  | None -> None
  | Some sym_table -> Hashtbl.find_opt sym_table symbol_name

(* Check client capabilities *)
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
              | Some we -> we.documentChanges = Some true)
      | `SymbolKind kinds ->
          (match caps.textDocument with
          | None -> false
          | Some td ->
              match td.documentSymbol with
              | None -> false
              | Some ds ->
                  match ds.symbolKind with
                  | None -> false
                  | Some sk ->
                      match sk.valueSet with
                      | None -> false
                      | Some value_set ->
                          List.for_all (fun k -> List.mem k value_set) kinds)