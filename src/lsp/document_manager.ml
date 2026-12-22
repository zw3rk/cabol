(* Document management for LSP server *)

open Lsp.Types

(* Apply text document content changes.
   M19: only the FIRST change was ever applied ([change :: _] with the
   rest dropped) — a didChange carrying several changes silently lost
   the others. Changes are now applied left to right, each relative to
   the result of the previous one, per the LSP spec. The server
   advertises Full sync, so a well-behaved client sends one full-content
   change; incremental (ranged) shapes are still honored defensively.
   DEF-F-13: a ranged change was applied with no validation at all — a
   line beyond EOF silently mis-offset the edit and a character beyond
   EOL raised Invalid_argument (which linol then swallowed, dropping the
   change). Ranges are now validated against the document; an
   out-of-range (or inverted) range rejects the change: the caller keeps
   the previous content and logs — never silent divergence. (UTF-16
   column→byte conversion is only required if ranged sync is ever
   advertised; Full sync remains the declared mode.) *)
let apply_one_change
    (content : string)
    (change : TextDocumentContentChangeEvent.t) : string option =
  match change.range with
  | None -> Some change.text  (* Full document update *)
  | Some range ->
      let lines = String.split_on_char '\n' content in
      let lines_array = Array.of_list lines in
      let line_count = Array.length lines_array in
      let valid_pos (p : Position.t) =
        p.line >= 0 && p.line < line_count
        && p.character >= 0
        && p.character <= String.length lines_array.(p.line)
      in
      if not (valid_pos range.start && valid_pos range.end_) then None
      else begin
        (* Convert content to a mutable buffer for editing *)
        let buffer = Buffer.create (String.length content) in

        (* Calculate absolute position from range *)
        let start_offset = ref 0 in
        let end_offset = ref 0 in

        Array.iteri (fun line_idx line ->
          let line_len = String.length line + 1 in (* +1 for newline *)

          if line_idx < range.start.line then
            start_offset := !start_offset + line_len
          else if line_idx = range.start.line then
            start_offset := !start_offset + range.start.character;

          if line_idx < range.end_.line then
            end_offset := !end_offset + line_len
          else if line_idx = range.end_.line then
            end_offset := !end_offset + range.end_.character;
        ) lines_array;

        if !end_offset < !start_offset then None
        else begin
          (* Apply the change *)
          Buffer.add_substring buffer content 0 !start_offset;
          Buffer.add_string buffer change.text;
          Buffer.add_substring buffer content !end_offset
            (String.length content - !end_offset);

          Some (Buffer.contents buffer)
        end
      end

let apply_content_changes
    (content : string)
    (changes : TextDocumentContentChangeEvent.t list) : string option =
  List.fold_left
    (fun acc change ->
       match acc with
       | None -> None  (* a rejected range invalidates the sequence *)
       | Some c -> apply_one_change c change)
    (Some content) changes

(* Analyze document and update state. Dispatch is by the frontend
   captured at [didOpen] (languageId, falling back to extension):
   CABOL keeps its AST/validator route byte-for-byte; sibling
   frontends route through [Frontend_adapter] and store no CABOL
   AST ([ast = None], symbols from the adapter). *)
let analyze_and_update_state state uri ~frontend content =
  let filename = DocumentUri.to_path uri in
  Lsp_logger.log (Printf.sprintf "Analyzing document: %s" filename);
  let version = match Lsp_state.get_document state uri with
    | Some doc -> doc.version + 1
    | None -> 0
  in
  match frontend with
  | Frontend_kind.Cabol ->
      let (ast, diagnostics) = Diagnostics.analyze_document ~filename content in

      (* Build document symbols *)
      let symbols = match ast with
        | Some ast ->
            Lsp_logger.log "AST parsed successfully, building symbols";
            Lsp_utils.build_document_symbols ast
        | None ->
            Lsp_logger.log "No AST available, no symbols extracted";
            []
      in

      Lsp_state.update_document state uri ~frontend ~version ~content ~ast
        ~diagnostics ~symbols;

      (* Update symbol table if we have an AST *)
      (match ast with
       | Some ast ->
           Lsp_logger.log "Collecting symbols for symbol table";
           let symbol_table = Lsp_utils.collect_symbols ast in
           Lsp_logger.log (Printf.sprintf "Symbol table has %d entries" (Hashtbl.length symbol_table));
           Lsp_utils.collect_references ast symbol_table;
           Lsp_state.update_symbols state uri symbol_table
       | None ->
           Lsp_logger.log "No AST, skipping symbol table update");

      (ast, diagnostics)
  | (Frontend_kind.Pascard | Frontend_kind.Adabasic | Frontend_kind.Cardalog
    | Frontend_kind.Karda | Frontend_kind.Cardaql
    | Frontend_kind.Uplc_c | Frontend_kind.Spada | Frontend_kind.Forthano
    | Frontend_kind.Lamada | Frontend_kind.Linada | Frontend_kind.Adatalk
    | Frontend_kind.Obj_uplc) as f ->
      let (diagnostics, _extracted) =
        Frontend_adapter.analyze f ~filename content
      in
      let symbols = Frontend_adapter.document_symbols f ~filename content in
      Lsp_state.update_document state uri ~frontend ~version ~content
        ~ast:None ~diagnostics ~symbols;
      let symbol_table : (string, Lsp_types.symbol_info) Hashtbl.t =
        Hashtbl.create 32
      in
      List.iter
        (fun (si : Lsp_types.symbol_info) ->
           Hashtbl.replace symbol_table si.Lsp_types.name si)
        (Frontend_adapter.symbol_infos f ~filename content);
      Lsp_state.update_symbols state uri symbol_table;
      (None, diagnostics)

(* Handle document open *)
let on_document_open state params =
  let open DidOpenTextDocumentParams in
  let uri = params.textDocument.uri in
  let version = params.textDocument.version in
  let content = params.textDocument.text in
  (* Dispatch by languageId first, then extension (CABOL fallback). *)
  let frontend =
    match Frontend_kind.of_language_id params.textDocument.languageId with
    | Some f -> f
    | None ->
        Frontend_kind.of_filename
          (try DocumentUri.to_path uri with _ -> "")
  in

  (* Create document in state *)
  let _ = Lsp_state.update_document state uri ~frontend ~version ~content ~ast:None ~diagnostics:[] ~symbols:[] in

  (* Analyze and get diagnostics *)
  let (_, diagnostics) = analyze_and_update_state state uri ~frontend content in

  (* Return diagnostics to publish *)
  Some (uri, diagnostics)

(* Handle document change *)
let on_document_change state params =
  let open DidChangeTextDocumentParams in
  let uri = params.textDocument.uri in
  let _version = params.textDocument.version in

  match Lsp_state.get_document state uri with
  | None -> None  (* Document not tracked *)
  | Some doc ->
      (* Apply content changes; a rejected (out-of-range) change keeps
         the previous content — DEF-F-13: log it, never diverge
         silently. *)
      let new_content =
        match apply_content_changes doc.content params.contentChanges with
        | Some c -> c
        | None ->
            Lsp_logger.log
              (Printf.sprintf
                 "didChange for %s carried an out-of-range range; keeping \
                  the previous document content"
                 (DocumentUri.to_path uri));
            doc.content
      in
      
      (* Update document *)
      (* Will be updated in analyze_and_update_state *)
      
      (* Analyze and get diagnostics (frontend fixed at didOpen) *)
      let (_, diagnostics) =
        analyze_and_update_state state uri ~frontend:doc.frontend new_content
      in
      
      (* Return diagnostics to publish *)
      Some (uri, diagnostics)

(* Handle document close *)
let on_document_close state params =
  let open DidCloseTextDocumentParams in
  let uri = params.textDocument.uri in
  
  (* Remove document from state *)
  Lsp_state.remove_document state uri;
  
  (* Clear diagnostics for this document *)
  Some (uri, [])

(* Get document symbols *)
let get_document_symbols state uri =
  match Lsp_state.get_document state uri with
  | None -> []
  | Some doc ->
      (* Document already has symbols as DocumentSymbol.t list *)
      doc.symbols