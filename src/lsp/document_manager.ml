(* Document Manager for CABOL LSP Server
   
   This module manages the state of open documents in the LSP server.
   It handles document synchronization, versioning, and provides access
   to document content and metadata.
*)

open Lsp.Types

(* Document state for a single file *)
type document = {
  uri : DocumentUri.t;
  content : string;
  version : int;
  lines : string array;  (* Pre-split lines for efficient position lookups *)
  parse_result : (Cabol_common.Ast.program * Diagnostic.t list) option;
  mutable dirty : bool;  (* Indicates if re-parsing is needed *)
}

(* Document manager state *)
type t = {
  documents : (DocumentUri.t, document) Hashtbl.t;
}

(* Create a new document manager *)
let create () = {
  documents = Hashtbl.create 16;
}

(* Split content into lines for efficient position calculations *)
let split_lines content =
  String.split_on_char '\n' content |> Array.of_list

(* Open a new document *)
let open_document t uri version content =
  let doc = {
    uri;
    content;
    version;
    lines = split_lines content;
    parse_result = None;
    dirty = true;
  } in
  Hashtbl.replace t.documents uri doc;
  doc

(* Update document content *)
let update_document t uri version content =
  match Hashtbl.find_opt t.documents uri with
  | Some doc ->
      let updated_doc = {
        doc with
        content;
        version;
        lines = split_lines content;
        dirty = true;
      } in
      Hashtbl.replace t.documents uri updated_doc;
      Some updated_doc
  | None ->
      None

(* Close a document *)
let close_document t uri =
  Hashtbl.remove t.documents uri

(* Get a document by URI *)
let get_document t uri =
  Hashtbl.find_opt t.documents uri

(* Get all open documents *)
let get_all_documents t =
  Hashtbl.fold (fun _ doc acc -> doc :: acc) t.documents []

(* Convert LSP position to byte offset in document *)
let position_to_offset doc (pos : Position.t) =
  let line = pos.line in
  let character = pos.character in
  if line < 0 || line >= Array.length doc.lines then
    None
  else
    let offset = ref 0 in
    for i = 0 to line - 1 do
      offset := !offset + String.length doc.lines.(i) + 1  (* +1 for newline *)
    done;
    let line_str = doc.lines.(line) in
    if character <= String.length line_str then
      Some (!offset + character)
    else
      None

(* Convert byte offset to LSP position *)
let offset_to_position doc offset =
  let rec find_line current_offset line_num =
    if line_num >= Array.length doc.lines then
      None
    else
      let line_len = String.length doc.lines.(line_num) + 1 in
      if current_offset + line_len > offset then
        let character = offset - current_offset in
        Some Position.{ line = line_num; character }
      else
        find_line (current_offset + line_len) (line_num + 1)
  in
  find_line 0 0

(* Convert internal span to LSP range *)
let span_to_range doc span =
  match span with
  | Cabol_uplc.Span_final_complete.Span { start_offset; end_offset; _ } ->
      (match offset_to_position doc start_offset,
             offset_to_position doc end_offset with
      | Some start_pos, Some end_pos ->
          Some { Range.start = start_pos; end_ = end_pos }
      | _ -> None)
  | Cabol_uplc.Span_final_complete.Unknown -> None

(* Update parse result for a document *)
let update_parse_result t uri parse_result =
  match Hashtbl.find_opt t.documents uri with
  | Some doc ->
      doc.dirty <- false;
      let updated_doc = { doc with parse_result = Some parse_result } in
      Hashtbl.replace t.documents uri updated_doc
  | None -> ()

(* Check if a document needs re-parsing *)
let is_dirty t uri =
  match Hashtbl.find_opt t.documents uri with
  | Some doc -> doc.dirty
  | None -> false

(* Get the parse result for a document *)
let get_parse_result t uri =
  match Hashtbl.find_opt t.documents uri with
  | Some doc -> doc.parse_result
  | None -> None