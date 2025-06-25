(* LSP Server state management *)

open Lsp.Types

(* Symbol information *)
type symbol_info = {
  name : string;
  kind : SymbolKind.t;
  loc : Cabol_common.Ast.loc;
  detail : string option;
}

(* Document state *)
type document = {
  uri : DocumentUri.t;
  version : int;
  content : string;
  lines : string array;  (* Pre-split for efficient line access *)
  ast : Cabol_parser.Ast.program option;
  symbols : symbol_info list;
  diagnostics : Diagnostic.t list;
}

(* Server state *)
type t = {
  documents : (DocumentUri.t, document) Hashtbl.t;
  client_capabilities : ClientCapabilities.t option;
}

(* Create initial state *)
let create () = {
  documents = Hashtbl.create 10;
  client_capabilities = None;
}

(* Update client capabilities *)
let set_client_capabilities state caps =
  { state with client_capabilities = Some caps }

(* Get a document *)
let get_document state uri =
  Hashtbl.find_opt state.documents uri

(* Add or update a document *)
let update_document state uri version content =
  let lines = content |> String.split_on_char '\n' |> Array.of_list in
  let doc = {
    uri;
    version;
    content;
    lines;
    ast = None;
    symbols = [];
    diagnostics = [];
  } in
  Hashtbl.replace state.documents uri doc;
  doc

(* Remove a document *)
let remove_document state uri =
  Hashtbl.remove state.documents uri

(* Update document AST and diagnostics *)
let update_document_ast state uri ast diagnostics =
  match get_document state uri with
  | Some doc ->
      let updated = { doc with ast = Some ast; diagnostics } in
      Hashtbl.replace state.documents uri updated
  | None -> ()

(* Update document symbols *)
let update_document_symbols state uri symbols =
  match get_document state uri with
  | Some doc ->
      let updated = { doc with symbols } in
      Hashtbl.replace state.documents uri updated
  | None -> ()

(* Get line at position *)
let get_line_at_position doc (pos : Position.t) =
  if pos.line >= 0 && pos.line < Array.length doc.lines then
    Some doc.lines.(pos.line)
  else
    None

(* Get word at position *)
let get_word_at_position doc (pos : Position.t) =
  match get_line_at_position doc pos with
  | None -> None
  | Some line ->
      let col = pos.character in
      if col < 0 || col >= String.length line then None
      else
        (* Find word boundaries *)
        let is_word_char c = 
          (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || 
          (c >= '0' && c <= '9') || c = '-' || c = '_' 
        in
        let start = ref col in
        let end_ = ref col in
        (* Find start of word *)
        while !start > 0 && is_word_char line.[!start - 1] do
          decr start
        done;
        (* Find end of word *)
        while !end_ < String.length line && is_word_char line.[!end_] do
          incr end_
        done;
        if !start < !end_ then
          Some (String.sub line !start (!end_ - !start))
        else
          None