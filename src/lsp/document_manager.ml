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
      (* R2: line splitting honors CRLF, lone LF, and lone CR; line
         start offsets are scanned from the actual terminators
         (CRLF counts 2 bytes), so a lone-CR document no longer
         collapses to one line and CRLF offsets stay exact. *)
      let lines_array = Array.of_list (Lsp_protocol.split_lines content) in
      let line_count = Array.length lines_array in
      let line_starts =
        let starts = Array.make line_count 0 in
        let n = String.length content in
        let idx = ref 0 in
        let i = ref 0 in
        while !i < n && !idx + 1 < line_count do
          let c = content.[!i] in
          if c = '\n' || c = '\r' then begin
            if c = '\r' && !i + 1 < n && content.[!i + 1] = '\n' then incr i;
            incr i;
            incr idx;
            starts.(!idx) <- !i
          end else incr i
        done;
        starts
      in
      (* Ranged-change [character] values are LSP UTF-16 code-unit
         columns, not UTF-8 byte columns: validate against the
         line's UTF-16 length and convert to bytes for splicing
         (a multi-byte character before the edit point must not
         shift the byte offset). *)
      let valid_pos (p : Position.t) =
        p.line >= 0 && p.line < line_count
        && p.character >= 0
        && p.character
           <= Lsp_protocol.utf16_len_of_utf8 lines_array.(p.line)
      in
      if not (valid_pos range.start && valid_pos range.end_) then None
      else begin
        (* Convert content to a mutable buffer for editing *)
        let buffer = Buffer.create (String.length content) in

        (* Calculate absolute position from range *)
        let offset_of (p : Position.t) =
          line_starts.(p.line)
          + Lsp_protocol.utf8_byte_col_of_utf16_col lines_array.(p.line)
              p.character
        in
        let start_offset = offset_of range.start in
        let end_offset = offset_of range.end_ in

        if end_offset < start_offset then None
        else begin
          (* Apply the change *)
          Buffer.add_substring buffer content 0 start_offset;
          Buffer.add_string buffer change.text;
          Buffer.add_substring buffer content end_offset
            (String.length content - end_offset);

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
let analyze_and_update_state state uri ~frontend ~version content =
  let filename = DocumentUri.to_path uri in
  Lsp_logger.log (Printf.sprintf "Analyzing document: %s" filename);
  (* [version] is the client's LSP document version (didOpen /
     didChange), stored verbatim — never synthesized as
     [stored_version + 1]: a synthesized version drifts from the
     client's on every re-analysis and breaks version comparison. *)
  match frontend with
  | Frontend_kind.Cabol ->
      let (ast, diagnostics) = Diagnostics.analyze_document ~filename content in

      (* Build document symbols *)
      let symbols = match ast with
        | Some ast ->
            Lsp_logger.log "AST parsed successfully, building symbols";
            Lsp_utils.build_document_symbols_in_content content ast
        | None ->
            Lsp_logger.log "No AST available, no symbols extracted";
            []
      in

      Lsp_state.update_document state uri ~frontend ~version ~content ~ast
        ~diagnostics ~symbols;

      (* Update symbol table if we have an AST. On a failed parse the
         table is CLEARED, never left holding the previous content's
         symbols: serving stale definitions/references for text that
         no longer parses is a silent wrong answer. *)
      (match ast with
       | Some ast ->
           Lsp_logger.log "Collecting symbols for symbol table";
           let symbol_table = Lsp_utils.collect_symbols_in_content content ast in
           Lsp_logger.log (Printf.sprintf "Symbol table has %d entries" (Hashtbl.length symbol_table));
           Lsp_utils.collect_references_in_content content ast symbol_table;
           Lsp_state.update_symbols state uri symbol_table
       | None ->
           Lsp_logger.log "No AST, clearing stale symbol table";
           Lsp_state.update_symbols state uri (Hashtbl.create 0));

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
  let (_, diagnostics) =
    analyze_and_update_state state uri ~frontend ~version content
  in

  (* Return diagnostics to publish *)
  Some (uri, diagnostics)

(* Handle document change *)
let on_document_change state params =
  let open DidChangeTextDocumentParams in
  let uri = params.textDocument.uri in
  let version = params.textDocument.version in

  match Lsp_state.get_document state uri with
  | None -> None  (* Document not tracked *)
  | Some doc when version <= doc.version ->
      (* Stale/out-of-order didChange (equal-or-older than the version
         we already hold — R2: [<=], not [<]): applying it would
         regress (or duplicate) the document. Keep current content
         and re-publish its diagnostics. *)
      Lsp_logger.log
        (Printf.sprintf
           "didChange for %s carried stale version %d (stored %d); \
            keeping current content"
           (DocumentUri.to_path uri) version doc.version);
      Some (uri, doc.diagnostics)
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
        analyze_and_update_state state uri ~frontend:doc.frontend ~version
          new_content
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