(* LSP Server state management *)

open Lsp.Types
open Lsp_types

(* Server state *)
type t = {
  documents : (DocumentUri.t, document_info) Hashtbl.t;
  symbols : (DocumentUri.t, (string, symbol_info) Hashtbl.t) Hashtbl.t;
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
  initialization_options = None;
  workspace_root = None;
  settings = Lsp_settings.defaults;
}

let set_workspace_root state path =
  state.workspace_root <- path

let workspace_root state = state.workspace_root

let set_settings state s = state.settings <- s
let settings state = state.settings

(* Get a document *)
let get_document state uri =
  Hashtbl.find_opt state.documents uri

(* Update document *)
let update_document state uri ~frontend ~version ~content ~ast ~diagnostics
    ~symbols =
  let doc_info = {
    uri;
    version;
    content;
    ast;
    diagnostics;
    symbols;
    frontend;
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
          match Lsp_utils.find_identifier_at_pos_in_content doc.content ast pos with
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
      | Some sym ->
          (* DEF-F-12: never surface a dummy location as a definition —
             range_of_loc maps a 0-line AST loc to LSP line -1, which a
             client renders as junk. Return null instead. *)
          let { Location.range; _ } = sym.definition_loc in
          let { Range.start; _ } = range in
          if start.Position.line < 0 then None
          else Some sym.definition_loc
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

