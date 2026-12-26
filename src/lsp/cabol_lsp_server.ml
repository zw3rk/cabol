(* CABOL Language Server Protocol implementation *)

open Lsp.Types [@@warning "-33"]
open Linol_lwt
open Cabol_common

let () = Lsp_logger.init_log_file ()

(* M21: single renderer for the hover "Subordinate items" block. It used to be
   duplicated in the LINKAGE 01-level branch and the group-item branch of the
   hover handler below and had to be kept byte-identical by hand. Empty
   string when the item has no children — same convention as both copies. *)
let subordinate_items_markdown ast name =
  match Lsp_utils.get_data_item_children ast name with
  | [] -> ""
  | children ->
    let child_strs =
      List.map
        (fun child ->
          match child.Ast.node with
          | Ast.DataDescription cd ->
              let level = match cd.level with
                | Ast.Level01 -> "01" | Ast.Level05 -> "05" | Ast.Level10 -> "10"
                | Ast.Level15 -> "15" | Ast.Level20 -> "20" | Ast.Level25 -> "25"
                | Ast.Level77 -> "77" | Ast.Level88 -> "88"
              in
              let pic = match cd.picture with
                | Some p -> Printf.sprintf " PIC %s" p
                | None -> " (group)"
              in
              Printf.sprintf "  %s %s%s" level cd.name pic
          | Ast.ConditionName cn ->
              Printf.sprintf "  88 %s VALUE %s" cn.cn_name cn.cn_value)
        children
    in
    "\n\nSubordinate items:\n```\n" ^ (String.concat "\n" child_strs) ^ "\n```"

(* CABOL LSP Server class *)
class cabol_lsp_server =
  object (self)
    inherit Linol_lwt.Jsonrpc2.server as super
    
    (* Server state *)
    val mutable state = Lsp_state.create ()
    val mutable notify_back_ref : Linol_lwt.Jsonrpc2.notify_back option = None
    val mutable initialized = false
    
    initializer
      Lsp_logger.log "CABOL LSP Server class initialized"
    
    (* Override to see all incoming messages *)
    method! on_unknown_request ~notify_back ~server_request ~id method_ params =
      Lsp_logger.log (Printf.sprintf "Unknown request: method=%s" method_);
      
      (* Handle formatting and references requests manually *)
      match method_ with
      | "textDocument/formatting" ->
          Lsp_logger.log "Handling formatting request";
          let result = match params with
           | Some (`Assoc params) ->
               (try
                  let text_document = List.assoc "textDocument" params in
                  let uri = match text_document with
                    | `Assoc td -> 
                        (match List.assoc "uri" td with
                         | `String u -> DocumentUri.t_of_yojson (`String u)
                         | _ -> raise Not_found)
                    | _ -> raise Not_found
                  in
                  match Lsp_state.get_document state uri with
                  | None -> `List []
                  | Some doc ->
                      let formatted = Lsp_utils.format_document doc.content in
                      if formatted = doc.content then
                        `List []
                      else
                        let lines = String.split_on_char '\n' doc.content in
                        let line_count = List.length lines in
                        let last_line = if line_count > 0 then line_count - 1 else 0 in
                        let last_char =
                          if line_count > 0 then
                            Lsp_protocol.utf16_len_of_utf8
                              (List.nth lines (line_count - 1))
                          else 0
                        in
                        let full_range = Range.create
                          ~start:(Position.create ~line:0 ~character:0)
                          ~end_:(Position.create ~line:last_line ~character:last_char)
                        in
                        let edit = TextEdit.create ~range:full_range ~newText:formatted in
                        let json_edit = Lsp.Types.TextEdit.yojson_of_t edit in
                        `List [json_edit]
                with _ -> `List [])
           | _ -> `List []
          in
          Linol_lwt.return result
          
      | "textDocument/references" ->
          Lsp_logger.log "Handling references request";
          let result = match params with
           | Some (`Assoc params) ->
               (try
                  let text_document = List.assoc "textDocument" params in
                  let uri = match text_document with
                    | `Assoc td -> 
                        (match List.assoc "uri" td with
                         | `String u -> DocumentUri.t_of_yojson (`String u)
                         | _ -> raise Not_found)
                    | _ -> raise Not_found
                  in
                  let position = match List.assoc "position" params with
                    | `Assoc p ->
                        let line = match List.assoc "line" p with
                          | `Int l -> l
                          | _ -> raise Not_found
                        in
                        let character = match List.assoc "character" p with
                          | `Int c -> c
                          | _ -> raise Not_found
                        in
                        Position.create ~line ~character
                    | _ -> raise Not_found
                  in
                  let include_declaration = 
                    try
                      match List.assoc "context" params with
                      | `Assoc ctx ->
                          (match List.assoc "includeDeclaration" ctx with
                           | `Bool b -> b
                           | _ -> true)
                      | _ -> true
                    with Not_found -> true
                  in
                  
                  match Lsp_state.get_document state uri with
                  | None -> `List []
                  | Some doc when not (Frontend_kind.is_cabol doc.frontend) ->
                      let locs =
                        Frontend_adapter.references_at doc.frontend
                          ~filename:(DocumentUri.to_path uri)
                          ~content:doc.content
                          ~line:position.Position.line
                          ~character:position.Position.character
                      in
                      `List (List.map Location.yojson_of_t locs)
                  | Some doc ->
                      match self#get_word_at_position doc.content position with
                      | None -> `List []
                      | Some word ->
                          let locations = Lsp_state.find_references state uri word in
                          let locations = 
                            if include_declaration then
                              match Lsp_state.find_definition state uri word with
                              | None -> locations
                              | Some def_loc -> def_loc :: locations
                            else locations
                          in
                          let json_locs = List.map Location.yojson_of_t locations in
                          `List json_locs
                with _ -> `List [])
           | _ -> `List []
          in
          Linol_lwt.return result
          
      | "textDocument/foldingRange" ->
          Lsp_logger.log "Handling folding range request";
          let result = match params with
           | Some (`Assoc params) ->
               (try
                  Lsp_logger.log (Printf.sprintf "Folding range params: %s" 
                    (Yojson.Safe.to_string (`Assoc params)));
                  let text_document = List.assoc "textDocument" params in
                  let uri = match text_document with
                    | `Assoc td -> 
                        (match List.assoc "uri" td with
                         | `String u -> DocumentUri.t_of_yojson (`String u)
                         | _ -> raise Not_found)
                    | _ -> raise Not_found
                  in
                  match Lsp_state.get_document state uri with
                  | None -> 
                      Lsp_logger.log "No document found for folding range";
                      `List []
                  | Some doc ->
                      (* L22: reuse the analyzed document's AST instead of
                         re-parsing the content. Sibling frontends route
                         through Frontend_adapter. *)
                      let ranges =
                        if Frontend_kind.is_cabol doc.frontend then
                          match doc.ast with
                          | Some ast -> Lsp_folding.get_folding_ranges_ast_in_content doc.content ast
                          | None -> Lsp_folding.get_folding_ranges doc.content
                        else
                          Frontend_adapter.folding_ranges doc.frontend
                            ~filename:(DocumentUri.to_path uri) doc.content
                      in
                      Lsp_logger.log (Printf.sprintf "Found %d folding ranges" (List.length ranges));
                      let json_ranges = List.map FoldingRange.yojson_of_t ranges in
                      `List json_ranges
                with e -> 
                  Lsp_logger.log (Printf.sprintf "Error in folding range: %s" (Printexc.to_string e));
                  `List [])
           | _ -> 
               Lsp_logger.log "No params for folding range";
               `List []
          in
          Lsp_logger.log (Printf.sprintf "Returning folding range result: %s" 
            (Yojson.Safe.to_string result));
          Linol_lwt.return result
          
      | "workspace/symbol" ->
          Lsp_logger.log "Handling workspace/symbol request";
          let result =
            try
              let query =
                match params with
                | Some (`Assoc p) ->
                  (match List.assoc_opt "query" p with
                   | Some (`String q) -> q
                   | _ -> "")
                | _ -> ""
              in
              let syms =
                Lsp_workspace.workspace_symbols
                  ~root:(Lsp_state.workspace_root state) query
              in
              `List (List.map SymbolInformation.yojson_of_t syms)
            with _ -> `List []
          in
          Linol_lwt.return result

      | "textDocument/semanticTokens/full" ->
          Lsp_logger.log "Handling semanticTokens/full request";
          let result =
            try
              match params with
              | Some (`Assoc p) ->
                let uri =
                  match List.assoc "textDocument" p with
                  | `Assoc td ->
                    (match List.assoc "uri" td with
                     | `String u -> DocumentUri.t_of_yojson (`String u)
                     | _ -> raise Not_found)
                  | _ -> raise Not_found
                in
                (match Lsp_state.get_document state uri with
                 | None -> `Null
                 | Some doc ->
                   match doc.ast with
                   | None ->
                       if Frontend_kind.is_cabol doc.frontend then `Null
                       else
                         SemanticTokens.yojson_of_t
                           (Frontend_adapter.semantic_tokens doc.frontend
                              ~filename:(DocumentUri.to_path uri) doc.content)
                   | Some prog ->
                     let tokens =
                       Lsp_semantic_tokens.tokens_for_document
                         prog doc.content
                     in
                     SemanticTokens.yojson_of_t tokens)
              | _ -> `Null
            with _ -> `Null
          in
          Linol_lwt.return result

      | "textDocument/rename" ->
          Lsp_logger.log "Handling rename request";
          let result =
            try
              match params with
              | Some (`Assoc p) ->
                let uri =
                  match List.assoc "textDocument" p with
                  | `Assoc td ->
                    (match List.assoc "uri" td with
                     | `String u -> DocumentUri.t_of_yojson (`String u)
                     | _ -> raise Not_found)
                  | _ -> raise Not_found
                in
                let position =
                  match List.assoc "position" p with
                  | `Assoc pp ->
                    let line = match List.assoc "line" pp with
                      | `Int l -> l | _ -> raise Not_found in
                    let character = match List.assoc "character" pp with
                      | `Int c -> c | _ -> raise Not_found in
                    Position.create ~line ~character
                  | _ -> raise Not_found
                in
                let new_name = match List.assoc "newName" p with
                  | `String s -> s
                  | _ -> raise Not_found
                in
                (match Lsp_state.get_document state uri with
                 | None -> `Null
                 | Some doc ->
                   match self#get_word_at_position doc.content position with
                   | None -> `Null
                   | Some old_name ->
                     match Lsp_rename.workspace_edit
                             ~uri ~text:doc.content ~old_name ~new_name with
                     | None -> `Null
                     | Some edit -> WorkspaceEdit.yojson_of_t edit)
              | _ -> `Null
            with _ -> `Null
          in
          Linol_lwt.return result

      | _ ->
          super#on_unknown_request ~notify_back ~server_request ~id method_ params

    (* Wave 5B 2a: six advertised methods (references, formatting,
       foldingRange, workspace/symbol, semanticTokens/full, rename) are
       KNOWN to the LSP library, so Linol routes them here -- typed --
       and never to [on_unknown_request] above. The superclass default
       fails with "TODO: handle this request", so without this override
       every advertised capability in this group was dead. Dispatch to
       the same backing logic the (unreachable) JSON branches use. *)
    method! on_request_unhandled :
        type r.
          notify_back:_ ->
          id:_ ->
          r Lsp.Client_request.t ->
          r Linol_lwt.t
      = fun ~notify_back ~id request ->
      match request with
      | Lsp.Client_request.TextDocumentReferences params ->
          Linol_lwt.return
            (Some
               (try
                  let uri = params.ReferenceParams.textDocument.uri in
                  match Lsp_state.get_document state uri with
                  | None -> []
                  | Some doc when not (Frontend_kind.is_cabol doc.frontend) ->
                      Frontend_adapter.references_at doc.frontend
                        ~filename:(DocumentUri.to_path uri)
                        ~content:doc.content
                        ~line:params.position.Position.line
                        ~character:params.position.Position.character
                  | Some doc ->
                      (match self#get_word_at_position doc.content params.position with
                       | None -> []
                       | Some word ->
                           let locations =
                             Lsp_state.find_references state uri word
                           in
                           if params.context.ReferenceContext.includeDeclaration
                           then
                             (match Lsp_state.find_definition state uri word with
                              | None -> locations
                              | Some def_loc -> def_loc :: locations)
                           else locations)
                with _ -> []))
      | Lsp.Client_request.TextDocumentFormatting params ->
          Linol_lwt.return
            (Some
               (try
                  match
                    Lsp_state.get_document state params.textDocument.uri
                  with
                  | None -> []
                  | Some doc ->
                      let formatted =
                        Lsp_utils.format_document doc.content
                      in
                      if formatted = doc.content then []
                      else
                        let lines =
                          String.split_on_char '\n' doc.content
                        in
                        let line_count = List.length lines in
                        let last_line =
                          if line_count > 0 then line_count - 1 else 0
                        in
                        let last_char =
                          if line_count > 0 then
                            Lsp_protocol.utf16_len_of_utf8
                              (List.nth lines (line_count - 1))
                          else 0
                        in
                        let full_range =
                          Range.create
                            ~start:(Position.create ~line:0 ~character:0)
                            ~end_:(
                              Position.create ~line:last_line
                                ~character:last_char)
                        in
                        [ TextEdit.create ~range:full_range
                            ~newText:formatted ]
                with _ -> []))
      | Lsp.Client_request.TextDocumentFoldingRange params ->
          Linol_lwt.return
            (Some
               (try
                  let uri = params.textDocument.uri in
                  match Lsp_state.get_document state uri with
                  | None -> []
                  | Some doc ->
                      if Frontend_kind.is_cabol doc.frontend then
                        (match doc.ast with
                         | Some ast ->
                             Lsp_folding.get_folding_ranges_ast_in_content doc.content ast
                         | None ->
                             Lsp_folding.get_folding_ranges doc.content)
                      else
                        Frontend_adapter.folding_ranges doc.frontend
                          ~filename:(DocumentUri.to_path uri) doc.content
                with _ -> []))
      | Lsp.Client_request.WorkspaceSymbol params ->
          Linol_lwt.return
            (Some
               (try
                  Lsp_workspace.workspace_symbols
                    ~root:(Lsp_state.workspace_root state) params.query
                with _ -> []))
      | Lsp.Client_request.SemanticTokensFull params ->
          Linol_lwt.return
            (try
               let uri = params.textDocument.uri in
               match Lsp_state.get_document state uri with
               | None -> None
               | Some doc ->
                   (match doc.ast with
                    | None ->
                        if Frontend_kind.is_cabol doc.frontend then None
                        else
                          Some
                            (Frontend_adapter.semantic_tokens doc.frontend
                               ~filename:(DocumentUri.to_path uri)
                               doc.content)
                    | Some prog ->
                        Some
                          (Lsp_semantic_tokens.tokens_for_document
                             prog doc.content))
             with _ -> None)
      | Lsp.Client_request.TextDocumentRename params ->
          Linol_lwt.return
            (try
               let uri = params.textDocument.uri in
               match Lsp_state.get_document state uri with
               | None -> WorkspaceEdit.create ()
               | Some doc ->
                   (match
                      self#get_word_at_position doc.content params.position
                    with
                    | None -> WorkspaceEdit.create ()
                    | Some old_name ->
                        (match
                           Lsp_rename.workspace_edit ~uri
                             ~text:doc.content ~old_name
                             ~new_name:params.newName
                         with
                         | None -> WorkspaceEdit.create ()
                         | Some edit -> edit))
             with _ -> WorkspaceEdit.create ())
      | _ -> super#on_request_unhandled ~notify_back ~id request

    (* R2 dual-store fix: Linol applies didChange to its own store
       BEFORE our callback runs the CABOL store's version/UTF-16
       checks, so [doc_state] (Linol's copy) can diverge from the
       checked CABOL store — a stale or rejected edit mutates
       Linol's text while CABOL keeps the coherent one. Every
       request handler therefore reads document text from the CABOL
       store (the single source of truth diagnostics/symbols were
       built from); Linol's copy is only a fallback for a document
       CABOL never tracked. *)
    method private store_content uri fallback =
      match Lsp_state.get_document state uri with
      | Some doc -> doc.content
      | None -> fallback

    (* Helper to get word at position. LSP [character] counts UTF-16
       code units; the document is UTF-8 bytes -- convert first. *)
    method private get_word_at_position content pos =
      let lines = Lsp_protocol.split_lines content in
      if pos.Position.line >= 0 && pos.line < List.length lines then
        let line = List.nth lines pos.line in
        let raw_line =
          let len = String.length line in
          if len > 0 && line.[len - 1] = '\r' then String.sub line 0 (len - 1)
          else line
        in
        let col =
          Lsp_protocol.utf8_byte_col_of_utf16_col raw_line pos.character
        in
        Lsp_logger.log (Printf.sprintf "get_word_at_position: line=%d, col=%d, line_content='%s'" 
          pos.line col (String.escaped line));
        if col >= 0 && col < String.length line then
          (* Check if we're inside a string literal *)
          let in_string = ref false in
          let quote_start = ref (-1) in
          for i = 0 to min col (String.length line - 1) do
            if line.[i] = '"' || line.[i] = '\'' then begin
              if !in_string && !quote_start >= 0 && line.[!quote_start] = line.[i] then
                in_string := false
              else if not !in_string then begin
                in_string := true;
                quote_start := i
              end
            end
          done;
          
          if !in_string then
            None  (* Inside a string literal, don't treat as identifier *)
          else
            (* Simple word extraction *)
            let is_word_char c = 
              (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || 
              (c >= '0' && c <= '9') || c = '-' || c = '_' 
            in
            let start = ref col in
            let end_ = ref col in
            (* Check if we're on a word character *)
            if col < String.length line && is_word_char line.[col] then begin
              while !start > 0 && is_word_char line.[!start - 1] do
                decr start
              done;
              while !end_ < String.length line && is_word_char line.[!end_] do
                incr end_
              done;
              if !start < !end_ then
                let word = String.sub line !start (!end_ - !start) in
                Lsp_logger.log (Printf.sprintf "Extracted word: '%s' from positions %d-%d" word !start !end_);
                Some word
              else None
            end else None
        else None
      else None
    
    (* Helper to send diagnostics. R2: the notification carries the
       document [version] so clients can drop diagnostics published
       for an older text than the one they hold. *)
    method private send_diagnostics uri diagnostics =
      match notify_back_ref with
      | None -> Linol_lwt.return ()
      | Some notify_back ->
          let version =
            match Lsp_state.get_document state uri with
            | Some doc -> Some doc.version
            | None -> None
          in
          let params = PublishDiagnosticsParams.create ()
            ~uri
            ~diagnostics
            ?version
          in
          notify_back#send_notification (PublishDiagnostics params)
    
    (* Required virtual methods *)
    method spawn_query_handler f = 
      Lsp_logger.log "spawn_query_handler called";
      Lwt.async f
      
    method on_notif_doc_did_open ~notify_back doc ~content:_ =
      notify_back_ref <- Some notify_back;
      let params = DidOpenTextDocumentParams.create ~textDocument:doc in
      self#on_notification_doc_did_open params
      
    method on_notif_doc_did_close ~notify_back doc =
      notify_back_ref <- Some notify_back;
      let params = DidCloseTextDocumentParams.create ~textDocument:doc in
      self#on_notification_doc_did_close params
      
    method on_notif_doc_did_change ~notify_back doc changes ~old_content:_ ~new_content:_ =
      notify_back_ref <- Some notify_back;
      let params = DidChangeTextDocumentParams.create ~textDocument:doc ~contentChanges:changes in
      self#on_notification_doc_did_change params
    
    (* Initialize method - try Linol's expected name *)
    method! on_req_initialize ~notify_back:_ init_params =
      Lsp_logger.log "on_req_initialize called";
      (* Store client capabilities *)
      (* Capture the workspace root for cross-file features
         (workspace/symbol). Prefer workspaceFolders[0], fall
         back to rootUri, then rootPath. *)
      let root =
        match init_params.workspaceFolders with
        | Some (Some (wf :: _)) ->
          (try Some (DocumentUri.to_path wf.uri) with _ -> None)
        | _ ->
          match init_params.rootUri with
          | Some uri -> (try Some (DocumentUri.to_path uri) with _ -> None)
          | None -> init_params.rootPath |> Option.join
      in
      Lsp_state.set_workspace_root state root;
      (* Parse settings from initializationOptions. Defaults to
         everything-on when the client omits the payload. *)
      Lsp_state.set_settings state
        (Lsp_settings.of_init_options init_params.initializationOptions);
      
      (* Return server capabilities *)
      let capabilities = ServerCapabilities.create ()
        ~textDocumentSync:(`TextDocumentSyncOptions (TextDocumentSyncOptions.create ()
          ~openClose:true
          ~change:TextDocumentSyncKind.Full
          ~save:(`Bool false)))
        ~hoverProvider:(`Bool true)
        ~definitionProvider:(`Bool true)
        ~referencesProvider:(`Bool true)
        ~documentSymbolProvider:(`Bool true)
        ~completionProvider:(CompletionOptions.create ()
          ~triggerCharacters:["."; "-"]
          ~resolveProvider:false)
        ~documentFormattingProvider:(`Bool true)
        ~foldingRangeProvider:(`Bool true)
        ~codeLensProvider:(CodeLensOptions.create ~resolveProvider:false ())
        ~executeCommandProvider:(ExecuteCommandOptions.create
          ~commands:["cabol.compileToUplc"; "cabol.compileToMidnight"] ())
        ~inlayHintProvider:(`Bool true)
        ~renameProvider:(`Bool true)
        ~semanticTokensProvider:(`SemanticTokensOptions
          (SemanticTokensOptions.create
             ~legend:Lsp_semantic_tokens.legend
             ~full:(`Bool true) ()))
        ~codeActionProvider:(`Bool true)
        ~workspaceSymbolProvider:(`Bool true)
      in
      
      let result = InitializeResult.create ()
        ~capabilities
        ~serverInfo:(InitializeResult.create_serverInfo ()
          ~name:"CABOL Language Server"
          ~version:"0.9.2")
      in
      Lsp_logger.log "Returning initialization result with capabilities";
      Lsp_logger.log (Printf.sprintf "Capabilities: hover=%b, definition=%b, formatting=%b" 
        true true true);
      Linol_lwt.return result
    
    (* The Initialized notification doesn't get a dedicated method in
       linol — it falls through to [on_notification_unhandled]. We
       override there, flip our [initialized] flag, and delegate
       everything else upward. *)
    method! on_notification_unhandled ~notify_back n =
      let open Lsp.Client_notification in
      match n with
      | Initialized ->
          Lsp_logger.log "client sent Initialized notification";
          initialized <- true;
          Linol_lwt.return ()
      | _ -> super#on_notification_unhandled ~notify_back n
    
    (* Text document synchronization. Malformed notifications (missing
       fields, bad URIs, undecodable content) must never kill the server
       process: log and drop them. *)
    method on_notification_doc_did_open params =
      Lsp_logger.log "on_notification_doc_did_open called";
      (try
         match Document_manager.on_document_open state params with
         | Some (uri, diagnostics) ->
             self#send_diagnostics uri diagnostics
         | None -> Linol_lwt.return ()
       with e ->
         Lsp_logger.log
           (Printf.sprintf "didOpen dropped (malformed?): %s"
              (Printexc.to_string e));
         Linol_lwt.return ())

    method on_notification_doc_did_change params =
      (try
         match Document_manager.on_document_change state params with
         | Some (uri, diagnostics) ->
             self#send_diagnostics uri diagnostics
         | None -> Linol_lwt.return ()
       with e ->
         Lsp_logger.log
           (Printf.sprintf "didChange dropped (malformed?): %s"
              (Printexc.to_string e));
         Linol_lwt.return ())

    method on_notification_doc_did_close params =
      (try
         match Document_manager.on_document_close state params with
         | Some (uri, diagnostics) ->
             self#send_diagnostics uri diagnostics
         | None -> Linol_lwt.return ()
       with e ->
         Lsp_logger.log
           (Printf.sprintf "didClose dropped (malformed?): %s"
              (Printexc.to_string e));
         Linol_lwt.return ())
    
    (* Hover request - using Linol's interface *)
    method! on_req_hover ~notify_back:_ ~id:_ ~uri ~pos ~workDoneToken:_ doc_state =
      try
        Lsp_logger.log (Printf.sprintf "on_req_hover called for %s at %d:%d" 
          (DocumentUri.to_path uri) pos.Position.line pos.Position.character);
        Lsp_logger.log (Printf.sprintf "doc_state - uri: %s, version: %d, content length: %d" 
          (DocumentUri.to_path doc_state.uri) doc_state.version (String.length doc_state.content));
        
        (* R2: read the CABOL store (single source of truth), not
           Linol's [doc_state] copy — see [store_content]. *)
        let store_content = self#store_content uri doc_state.content in
        Lsp_logger.log "Using CABOL-store content for hover";
        (* Sibling frontends (non-CABOL) route hover through
           Frontend_adapter; CABOL falls through to the AST path. *)
        let sibling_hover =
          match Lsp_state.get_document state uri with
          | Some doc when not (Frontend_kind.is_cabol doc.frontend) ->
              (match
                 Frontend_adapter.hover_at doc.frontend
                   ~filename:(DocumentUri.to_path uri)
                   ~content:store_content ~line:pos.Position.line
                   ~character:pos.Position.character
               with
              | Some text ->
                  let markup =
                    MarkupContent.create ~kind:MarkupKind.Markdown ~value:text
                  in
                  Some (Hover.create ~contents:(`MarkupContent markup) ())
              | None -> None)
          | _ -> None
        in
        (match sibling_hover with
        | Some hover -> Linol_lwt.return (Some hover)
        | None ->
        (* Get word at position *)
        match self#get_word_at_position store_content pos with
          | None -> 
              Lsp_logger.log "No word found at hover position";
              Linol_lwt.return None
          | Some word ->
              Lsp_logger.log (Printf.sprintf "Hover for word: '%s'" word);
              (* Look up symbol information *)
              let content = match Lsp_state.find_symbol_info state uri word with
                | None -> 
                    Lsp_logger.log (Printf.sprintf "No symbol info found for '%s'" word);
                    (* Check if it's a CABOL keyword *)
                    let keywords = [
                      ("MOVE", "Move data from source to destination");
                      ("TO", "Target of MOVE operation");
                      ("ADD", "Add numeric values");
                      ("SUBTRACT", "Subtract numeric values");
                      ("MULTIPLY", "Multiply numeric values");
                      ("DIVIDE", "Divide numeric values");
                      ("COMPUTE", "Evaluate arithmetic expression");
                      ("IF", "Conditional statement");
                      ("THEN", "Then branch of IF");
                      ("ELSE", "Else branch of IF");
                      ("END-IF", "End of IF statement");
                      ("PERFORM", "Execute paragraph or loop");
                      ("VARYING", "Loop variable");
                      ("FROM", "Starting value");
                      ("BY", "Increment value");
                      ("UNTIL", "Loop condition");
                      ("END-PERFORM", "End of PERFORM");
                      ("DISPLAY", "Display output");
                      ("ACCEPT", "Accept transaction (preferred for validator success)");
                      ("REJECT", "Reject transaction");
                      ("GOBACK", "Return from contract (use ACCEPT for simple acceptance)");
                      ("VALIDATE", "Validate transaction data");
                      ("ASSERT", "Assert condition");
                      ("PIC", "Picture clause - defines data format");
                      ("VALUE", "Initial value");
                      ("OCCURS", "Array declaration");
                      ("TIMES", "Array size specification");
                    ] in
                    (match List.find_opt (fun (kw, _) -> kw = String.uppercase_ascii word) keywords with
                     | Some (_, desc) -> Printf.sprintf "**%s** (keyword)\n\n%s" word desc
                     | None -> Printf.sprintf "**%s**\n\nCABOL identifier" word)
                | Some info ->
                    let kind_str = match info.Lsp_types.kind with
                      | SymbolKind.Variable -> "variable"
                      | SymbolKind.Function -> "paragraph"
                      | SymbolKind.Module -> "contract"
                      | SymbolKind.Boolean -> "condition"
                      | _ -> "symbol"
                    in
                    (* Get additional details from AST *)
                    let details = 
                      (* Get the document from state to access the AST *)
                      match Lsp_state.get_document state uri with
                      | None -> ""
                      | Some doc ->
                        match doc.ast with
                        | None -> ""
                        | Some ast ->
                          (* Find the symbol in the AST for more info *)
                          let data_info = 
                            let find_in_entries entries =
                              List.find_opt (fun entry ->
                                match entry.Ast.node with
                                | Ast.DataDescription desc -> desc.name = word
                                | Ast.ConditionName cond -> cond.cn_name = word
                              ) entries
                            in
                            let data_div = ast.data.Ast.node in
                            match find_in_entries data_div.working_storage with
                            | Some entry -> Some entry
                            | None -> 
                                (* Search in linkage records *)
                                let rec search_linkage = function
                                  | [] -> None
                                  | (_, _, entries) :: rest ->
                                      match find_in_entries entries with
                                      | Some entry -> Some entry
                                      | None -> search_linkage rest
                                in
                                search_linkage data_div.linkage_records
                          in
                          (* Check if this is a LINKAGE SECTION 01-level item *)
                          let linkage_info =
                            if List.exists (fun (name, _, _) -> name = word) ast.data.Ast.node.linkage_records then
                              (* This is a 01-level LINKAGE item, build info *)
                              let children_info = subordinate_items_markdown ast word in
                              Some (Printf.sprintf "\n\nLevel: 01\nType: Group item (LINKAGE SECTION)%s" children_info)
                            else
                              None
                          in
                          match linkage_info with
                          | Some info -> info
                          | None ->
                              match data_info with
                              | Some entry ->
                                  (match entry.Ast.node with
                                   | Ast.DataDescription desc ->
                                   let level_info = match desc.level with
                                     | Ast.Level77 -> "\n\nLevel: 77"
                                     | Ast.Level01 -> "\n\nLevel: 01"
                                     | Ast.Level05 -> "\n\nLevel: 05"
                                     | Ast.Level10 -> "\n\nLevel: 10"
                                     | Ast.Level15 -> "\n\nLevel: 15"
                                     | Ast.Level20 -> "\n\nLevel: 20"
                                     | Ast.Level25 -> "\n\nLevel: 25"
                                     | Ast.Level88 -> "\n\nLevel: 88"
                                   in
                                   let struct_info = 
                                     match desc.level with
                                     | Ast.Level01 when desc.picture = None -> "\nType: Structure/Group item"
                                     | Ast.Level77 -> "\nType: Independent item"
                                     | _ when desc.picture = None -> "\nType: Group item"
                                     | _ -> "\nType: Elementary item"
                                   in
                                   let pic = match desc.picture with
                                     | Some p -> 
                                         let type_desc = Lsp_utils.pic_clause_example p in
                                         Printf.sprintf "\n\nPicture: `PIC %s`\nType: %s" p type_desc
                                     | None -> ""
                                   in
                                   let usage = match desc.usage with
                                     | Some u -> 
                                         let usage_str = Ast.string_of_usage u in
                                         Printf.sprintf "\nUsage: %s" usage_str
                                     | None -> ""
                                   in
                                   let value = match desc.value with
                                     | Some v -> 
                                         let v_str = match v with
                                           | Ast.OpLiteral lit -> lit
                                           | Ast.OpInteger i -> string_of_int i
                                           | Ast.OpIdentifier id -> id
                                           | _ -> "<complex value>"
                                         in
                                         Printf.sprintf "\nValue: %s" v_str
                                     | None -> ""
                                   in
                                   let occurs_info = match desc.occurs with
                                     | Some (times, indexed_by) ->
                                         let idx = match indexed_by with
                                           | Some idx -> Printf.sprintf " INDEXED BY %s" idx
                                           | None -> ""
                                         in
                                         Printf.sprintf "\nOccurs: %d times%s" times idx
                                     | None -> ""
                                   in
                                   (* Add children info for group items *)
                                  let children_info =
                                    if desc.picture = None then
                                      subordinate_items_markdown ast desc.name
                                    else ""
                                  in
                                  level_info ^ struct_info ^ pic ^ usage ^ value ^ occurs_info ^ children_info
                               | Ast.ConditionName cond ->
                                   Printf.sprintf "\n\nLevel: 88\nType: Condition name\nCondition value: `%s`" cond.cn_value)
                          | None -> ""
                    in
                    let location = 
                      let Location.{ uri = loc_uri; range } = info.definition_loc in
                      if loc_uri = uri then
                        Printf.sprintf "\n\nDefined at line %d" (range.start.line + 1)
                      else
                        Printf.sprintf "\n\nDefined in %s at line %d" 
                          (DocumentUri.to_path loc_uri) (range.start.line + 1)
                    in
                    Printf.sprintf "**%s** (%s)%s%s" word kind_str details location
              in
              Lsp_logger.log (Printf.sprintf "Hover content created: %s" (String.sub content 0 (min 100 (String.length content))));
              let markup = MarkupContent.create ~kind:MarkupKind.Markdown ~value:content in
              let hover = Hover.create ~contents:(`MarkupContent markup) () in
              Lsp_logger.log "Hover object created successfully";
              let result = Some hover in
              Lsp_logger.log (Printf.sprintf "Returning hover result: %b" (result <> None));
              (* M21: the full hover JSON used to be serialized eagerly on
                 every hover call even with debug logging off; serialize it
                 only when the opt-in debug gate is open. *)
              if !Lsp_logger.debug_enabled then
                (try
                  let hover_json = Hover.yojson_of_t hover in
                  Lsp_logger.log (Printf.sprintf "Hover JSON: %s" (Yojson.Safe.to_string hover_json))
                with e ->
                  Lsp_logger.log (Printf.sprintf "Error serializing hover: %s" (Printexc.to_string e)));
              Linol_lwt.return result)
      with e ->
        Lsp_logger.log (Printf.sprintf "Exception in on_req_hover: %s\nStacktrace: %s" 
          (Printexc.to_string e) (Printexc.get_backtrace ()));
        Linol_lwt.return None
    
    (* Go to definition *)
    method! on_req_definition ~notify_back:_ ~id:_ ~uri ~pos ~workDoneToken:_ ~partialResultToken:_ _doc_state =
      try
        Lsp_logger.log (Printf.sprintf "on_req_definition called for %s at %d:%d"
          (DocumentUri.to_path uri) pos.Position.line pos.Position.character);
        match Lsp_state.get_document state uri with
        | None -> Linol_lwt.return None
        | Some doc ->
            match doc.ast with
            | None ->
                (* Sibling frontends have no CABOL AST; route through
                   Frontend_adapter (CABOL documents without an AST
                   — parse failed — keep returning null). *)
                (match doc.frontend with
                | Frontend_kind.Cabol -> Linol_lwt.return None
                | f -> (
                    match
                      Frontend_adapter.definition_at f
                        ~filename:(DocumentUri.to_path uri)
                        ~content:doc.content ~line:pos.Position.line
                        ~character:pos.Position.character
                    with
                    | Some location ->
                        Linol_lwt.return (Some (`Location [location]))
                    | None -> Linol_lwt.return None))
            | Some _ast ->
                match self#get_word_at_position doc.content pos with
                | None ->
                    Lsp_logger.log "No word found at position";
                    Linol_lwt.return None
                | Some word ->
                    Lsp_logger.log (Printf.sprintf "Found word '%s' at position" word);
                    match Lsp_state.find_definition state uri word with
                    | None ->
                        Lsp_logger.log (Printf.sprintf "No definition found for '%s'" word);
                        Linol_lwt.return None
                    | Some location ->
                        Lsp_logger.log (Printf.sprintf "Found definition for '%s'" word);
                        Linol_lwt.return (Some (`Location [location]))
      with e ->
        Lsp_logger.log (Printf.sprintf "Exception in on_req_definition: %s"
          (Printexc.to_string e));
        Linol_lwt.return None
    
    
    (* Document symbols *)
    method! on_req_symbol ~notify_back:_ ~id:_ ~uri ~workDoneToken:_ ~partialResultToken:_ _doc_state =
      try
        Lsp_logger.log (Printf.sprintf "on_req_symbol called for %s"
          (DocumentUri.to_path uri));
        let symbols = Document_manager.get_document_symbols state uri in
        Linol_lwt.return (Some (`DocumentSymbol symbols : [ `DocumentSymbol of DocumentSymbol.t list | `SymbolInformation of SymbolInformation.t list ]))
      with e ->
        Lsp_logger.log (Printf.sprintf "Exception in on_req_symbol: %s"
          (Printexc.to_string e));
        Linol_lwt.return None
    
    (* Completion *)
    method! on_req_completion ~notify_back:_ ~id:_ ~uri ~pos ~ctx:_ ~workDoneToken:_ ~partialResultToken:_ _doc_state =
      try
      Lsp_logger.log (Printf.sprintf "on_req_completion called for %s at %d:%d"
        (DocumentUri.to_path uri) pos.Position.line pos.Position.character);
      
      (* Get document context *)
      match Lsp_state.get_document state uri with
      | None -> 
          (* No document, just return basic keywords *)
          let keywords = [
            "IDENTIFICATION"; "DIVISION"; "CONTRACT-ID"; "AUTHOR"; "VERSION";
            "ENVIRONMENT"; "DATA"; "WORKING-STORAGE"; "SECTION"; "LINKAGE";
            "PROCEDURE"; "MOVE"; "TO"; "ADD"; "SUBTRACT"; "MULTIPLY"; "DIVIDE";
            "COMPUTE"; "IF"; "THEN"; "ELSE"; "END-IF"; "PERFORM"; "VARYING";
            "FROM"; "BY"; "UNTIL"; "END-PERFORM"; "DISPLAY"; "ACCEPT";
            "GOBACK"; "RETURNING"; "REJECT"; "TRANSACTION"; "BECAUSE";
            "VALIDATE"; "SIGNATURE"; "OF"; "PIC"; "OCCURS"; "TIMES"
          ] in
          let items = List.map (fun keyword ->
            CompletionItem.create ()
              ~label:keyword
              ~kind:CompletionItemKind.Keyword
              ~detail:"CABOL keyword"
          ) keywords in
          let result = CompletionList.create ()
            ~isIncomplete:false
            ~items
          in
          Linol_lwt.return (Some (`CompletionList result))
      | Some doc when not (Frontend_kind.is_cabol doc.frontend) ->
          (* Sibling frontends: keywords + Plutus V3 builtins +
             declared symbols via Frontend_adapter. *)
          let items =
            Frontend_adapter.completions doc.frontend
              ~filename:(DocumentUri.to_path uri) doc.content
          in
          let result = CompletionList.create ()
            ~isIncomplete:false
            ~items
          in
          Linol_lwt.return (Some (`CompletionList result))
      | Some doc ->
          (* Analyze context to provide intelligent completions *)
          let lines = Lsp_protocol.split_lines doc.content in
          let current_line = 
            if pos.Position.line < List.length lines then 
              List.nth lines pos.Position.line 
            else "" 
          in
          let prefix =
            (* pos.character counts UTF-16 code units; the line is
               UTF-8 bytes — convert before slicing (slicing by the
               UTF-16 count shifted the prefix after any multi-byte
               character and could split a codepoint). *)
            let byte_col =
              Lsp_protocol.utf8_byte_col_of_utf16_col current_line
                pos.Position.character
            in
            String.sub current_line 0 byte_col
          in
          let trimmed_prefix = String.trim prefix in
          
          (* Context-specific completions *)
          let items = ref [] in
          
          (* Check context based on line content *)
          if String.ends_with ~suffix:"PERFORM" trimmed_prefix then
            (* After PERFORM, suggest paragraph names *)
            (match doc.ast with
             | Some ast ->
                 List.iter (fun (para : Ast.paragraph Ast.node) ->
                   items := CompletionItem.create ()
                     ~label:para.Ast.node.name
                     ~kind:CompletionItemKind.Function
                     ~detail:"Paragraph"
                     ~documentation:(`String "Perform this paragraph")
                   :: !items
                 ) ast.procedure.Ast.node.paragraphs
             | None -> ())
          else if String.ends_with ~suffix:"MOVE" trimmed_prefix ||
                  String.ends_with ~suffix:"TO" trimmed_prefix ||
                  String.ends_with ~suffix:"COMPUTE" trimmed_prefix ||
                  String.ends_with ~suffix:"ADD" trimmed_prefix ||
                  String.ends_with ~suffix:"SUBTRACT" trimmed_prefix ||
                  String.ends_with ~suffix:"MULTIPLY" trimmed_prefix ||
                  String.ends_with ~suffix:"DIVIDE" trimmed_prefix then
            (* After arithmetic/move keywords, suggest variables *)
            (match doc.ast with
             | Some ast ->
                 let symbols = Lsp_utils.collect_symbols_in_content doc.content ast in
                 Hashtbl.iter (fun name (sym : Lsp_types.symbol_info) ->
                   if sym.kind = SymbolKind.Variable then
                     items := CompletionItem.create ()
                       ~label:name
                       ~kind:CompletionItemKind.Variable
                       ~detail:"Variable"
                     :: !items
                 ) symbols
             | None -> ())
          else if String.ends_with ~suffix:"IF" trimmed_prefix then
            (* After IF, suggest condition variables and keywords *)
            (match doc.ast with
             | Some ast ->
                 let symbols = Lsp_utils.collect_symbols_in_content doc.content ast in
                 (* Add condition names (88-level) *)
                 Hashtbl.iter (fun name (sym : Lsp_types.symbol_info) ->
                   if sym.kind = SymbolKind.Boolean then
                     items := CompletionItem.create ()
                       ~label:name
                       ~kind:CompletionItemKind.Enum
                       ~detail:"Condition"
                     :: !items
                 ) symbols;
                 (* Add condition keywords *)
                 List.iter (fun kw ->
                   items := CompletionItem.create ()
                     ~label:kw
                     ~kind:CompletionItemKind.Keyword
                     ~detail:"Condition keyword"
                   :: !items
                 ) ["NOT"; "AND"; "OR"; "TRUE"; "FALSE"]
             | None -> ())
          else if String.ends_with ~suffix:"PIC" trimmed_prefix ||
                  String.ends_with ~suffix:"PICTURE" trimmed_prefix then
            (* After PIC/PICTURE, suggest common picture clauses *)
            List.iter (fun pic ->
              items := CompletionItem.create ()
                ~label:pic
                ~kind:CompletionItemKind.Value
                ~detail:"Picture clause"
                ~insertText:pic
              :: !items
            ) ["X(32)"; "9(10)"; "9(5) COMP-5"; "X(64)"; "X(100)"; "S9(9) COMP-5"]
          else
            (* Default: provide general completions *)
            begin
              (* Add all available symbols *)
              (match doc.ast with
               | Some ast ->
                   let symbols = Lsp_utils.collect_symbols_in_content doc.content ast in
                   Hashtbl.iter (fun name (sym : Lsp_types.symbol_info) ->
                     let kind = match sym.kind with
                       | SymbolKind.Variable -> CompletionItemKind.Variable
                       | SymbolKind.Function -> CompletionItemKind.Function
                       | SymbolKind.Module -> CompletionItemKind.Module
                       | SymbolKind.Boolean -> CompletionItemKind.Enum
                       | _ -> CompletionItemKind.Text
                     in
                     let detail = match sym.kind with
                       | SymbolKind.Variable -> "Variable"
                       | SymbolKind.Function -> "Paragraph"
                       | SymbolKind.Module -> "Contract"
                       | SymbolKind.Boolean -> "Condition"
                       | _ -> "Symbol"
                     in
                     items := CompletionItem.create ()
                       ~label:name
                       ~kind
                       ~detail
                     :: !items
                   ) symbols
               | None -> ());
              
              (* Add keywords based on partial match *)
              let keywords = [
                ("IDENTIFICATION", "Start of identification division");
                ("DIVISION", "Division marker");
                ("CONTRACT-ID", "Contract identifier");
                ("AUTHOR", "Contract author");
                ("VERSION", "Contract version");
                ("ENVIRONMENT", "Start of environment division");
                ("DATA", "Start of data division");
                ("WORKING-STORAGE", "Working storage section");
                ("SECTION", "Section marker");
                ("LINKAGE", "Linkage section");
                ("PROCEDURE", "Start of procedure division");
                ("MOVE", "Move value to variable");
                ("TO", "Target of move/add/etc");
                ("ADD", "Add values");
                ("SUBTRACT", "Subtract values");
                ("MULTIPLY", "Multiply values");
                ("DIVIDE", "Divide values");
                ("COMPUTE", "Compute expression");
                ("IF", "Conditional statement");
                ("THEN", "Then branch");
                ("ELSE", "Else branch");
                ("END-IF", "End if statement");
                ("PERFORM", "Perform paragraph or loop");
                ("VARYING", "Loop variable");
                ("FROM", "Starting value");
                ("BY", "Increment value");
                ("UNTIL", "Loop condition");
                ("END-PERFORM", "End perform loop");
                ("DISPLAY", "Display value");
                ("ACCEPT", "Accept transaction (preferred for validator success)");
                ("GOBACK", "Return from contract (use ACCEPT for simple acceptance)");
                ("RETURNING", "Return value");
                ("REJECT", "Reject transaction");
                ("TRANSACTION", "Transaction keyword");
                ("BECAUSE", "Rejection reason");
                ("VALIDATE", "Validate transaction");
                ("SIGNATURE", "Signature validation");
                ("OF", "Qualifier");
                ("PIC", "Picture clause");
                ("OCCURS", "Array declaration");
                ("TIMES", "Array size");
                ("GIVING", "Result variable");
                ("REMAINDER", "Division remainder");
                ("USAGE", "Data usage");
                ("COMP-5", "Computational-5");
                ("BINARY", "Binary usage");
                ("VALUE", "Initial value");
                ("SPACES", "Space literal");
                ("ZEROS", "Zero literal");
                ("TRUE", "Boolean true");
                ("FALSE", "Boolean false")
              ] in
              
              (* Filter keywords by prefix if user has typed something *)
              let prefix_upper = String.uppercase_ascii trimmed_prefix in
              List.iter (fun (keyword, doc) ->
                if prefix_upper = "" || 
                   String.starts_with ~prefix:prefix_upper keyword then
                  items := CompletionItem.create ()
                    ~label:keyword
                    ~kind:CompletionItemKind.Keyword
                    ~detail:"CABOL keyword"
                    ~documentation:(`String doc)
                  :: !items
              ) keywords
            end;
          
          (* Sort items: variables/functions first, then keywords *)
          let sorted_items = List.sort (fun a b ->
            let get_priority item =
              match item.CompletionItem.kind with
              | Some CompletionItemKind.Variable -> 0
              | Some CompletionItemKind.Function -> 1
              | Some CompletionItemKind.Enum -> 2
              | Some CompletionItemKind.Keyword -> 3
              | _ -> 4
            in
            compare (get_priority a) (get_priority b)
          ) !items in
          
          let result = CompletionList.create ()
            ~isIncomplete:false
            ~items:sorted_items
          in
          Linol_lwt.return (Some (`CompletionList result))
      with e ->
        Lsp_logger.log (Printf.sprintf "Exception in on_req_completion: %s"
          (Printexc.to_string e));
        Linol_lwt.return None

    (* Code lens: one lens at the top of each paragraph that invokes the
       target-appropriate compile preview command. Lets editors expose a
       generated-output affordance without requiring custom UI in every
       extension. *)
    method! on_req_code_lens ~notify_back:_ ~id:_ ~uri ~workDoneToken:_
        ~partialResultToken:_ _doc_state =
      try
        Lsp_logger.log (Printf.sprintf "on_req_code_lens called for %s"
          (DocumentUri.to_path uri));
        let settings = Lsp_state.settings state in
        let lenses =
          if not settings.Lsp_settings.codelens_uplc then []
          else
          match Lsp_state.get_document state uri with
          | None -> []
          | Some doc when not (Frontend_kind.is_cabol doc.frontend) ->
              (* Sibling frontends have no CABOL AST: one lens at the
                 top of the document, Midnight or UPLC by target claim
                 (see [Frontend_adapter.code_lens_command]). *)
              let filename = DocumentUri.to_path uri in
              let lens_title =
                Frontend_adapter.code_lens_title doc.frontend ~filename
                  doc.content
              in
              let lens_command =
                Frontend_adapter.code_lens_command doc.frontend ~filename
                  doc.content
              in
              let range =
                Range.create
                  ~start:(Position.create ~line:0 ~character:0)
                  ~end_:(Position.create ~line:0 ~character:0)
              in
              let cmd =
                Command.create ~title:lens_title ~command:lens_command
                  ~arguments:[`String (DocumentUri.to_string uri)]
                  ()
              in
              [ CodeLens.create ~range ~command:cmd () ]
          | Some doc ->
            match doc.ast with
            | None -> []
            | Some ast ->
              let lens_title, lens_command =
                match ast.Ast.environment.Ast.node.compiler_target with
                | Ast.CardanoUplcV3 ->
                    ("$(zap) Show generated UPLC", "cabol.compileToUplc")
                | Ast.MidnightZkirV1 ->
                    ("$(zap) Show generated Midnight", "cabol.compileToMidnight")
              in
              List.map (fun (para : Ast.paragraph Ast.node) ->
                let range =
                  Lsp_protocol.range_of_loc_in_content doc.content para.Ast.loc
                in
                let cmd =
                  Command.create
                    ~title:lens_title
                    ~command:lens_command
                    ~arguments:[`String (DocumentUri.to_string uri)]
                    ()
                in
                CodeLens.create ~range ~command:cmd ()
              ) ast.procedure.Ast.node.paragraphs
        in
        Linol_lwt.return lenses
      with e ->
        Lsp_logger.log (Printf.sprintf "Exception in on_req_code_lens: %s"
          (Printexc.to_string e));
        Linol_lwt.return []

    (* Execute command handler for compile preview commands. They take a
       URI, compile the current document in-memory, and return JSON for
       editor side-by-side views. *)
    method! on_req_execute_command ~notify_back:_ ~id:_ ~workDoneToken:_
        command args =
      try
        Lsp_logger.log (Printf.sprintf "on_req_execute_command: %s" command);
        let compile_error_json = Compile_helper.error_to_machine_json in
        match command, args with
        | "cabol.compileToUplc", Some (`String uri :: _) ->
          let doc_uri = DocumentUri.t_of_yojson (`String uri) in
          let filename = DocumentUri.to_path doc_uri in
          let content =
            match Lsp_state.get_document state doc_uri with
            | Some doc -> doc.content
            | None ->
              (* Fall back to disk. *)
              try In_channel.with_open_text filename In_channel.input_all
              with _ -> ""
          in
          let json : Yojson.Safe.t =
            match Compile_helper.compile_to_uplc ~filename content with
            | Ok { uplc; sourcemap } ->
              `Assoc [
                "uplc", `String uplc;
                "sourcemap", `String sourcemap;
                "errors", `List [];
              ]
            | Error err ->
              `Assoc [
                "uplc", `String "";
                "sourcemap", `String "";
                "errors", `List [compile_error_json err];
              ]
          in
          Linol_lwt.return json
        | "cabol.compileToMidnight", Some (`String uri :: _) ->
          let doc_uri = DocumentUri.t_of_yojson (`String uri) in
          let filename = DocumentUri.to_path doc_uri in
          let content =
            match Lsp_state.get_document state doc_uri with
            | Some doc -> doc.content
            | None ->
              try In_channel.with_open_text filename In_channel.input_all
              with _ -> ""
          in
          let json : Yojson.Safe.t =
            match Compile_helper.compile_to_midnight ~filename content with
            | Ok
                {
                  backend_mode;
                  backend_mode_policy;
                  compact;
                  midnight_ir;
                  midnight_abi;
                  midnight_preview_summary;
                  proof_plan;
                  direct_zkir_plan;
                  direct_zkir_boundary;
                  direct_zkir_draft;
                  direct_zkir_wire_program;
                  direct_zkir_encoder_input;
                  direct_zkir_official_emitter;
                  direct_zkir_official_emitter_map;
                  direct_zkir_official_text;
                  direct_zkir_raw_preview;
                  direct_zkir_raw_preview_maps;
                  direct_zkir_raw_preview_programs;
                  direct_zkir_raw_encoder;
                  direct_zkir_raw_encoder_programs;
                  direct_zkir_raw_text_candidate;
                  direct_zkir_raw_text_candidate_files;
                  direct_zkir_raw_text_candidate_maps;
                  direct_zkir_raw_artifact;
                  direct_zkir_raw_artifact_files;
                  direct_zkir_raw_artifact_maps;
                  direct_zkir_comparison;
                  diagnostics;
                  diagnostics_json;
                } ->
              `Assoc [
                "backendMode", `String backend_mode;
                "backendModePolicy", `String backend_mode_policy;
                "compact", `String compact;
                "midnightIr", `String midnight_ir;
                "midnightAbi", `String midnight_abi;
                "midnightPreviewSummary", `String midnight_preview_summary;
                "proofPlan", `String proof_plan;
                "directZkirPlan", `String direct_zkir_plan;
                "directZkirBoundary", `String direct_zkir_boundary;
                "directZkirDraft", `String direct_zkir_draft;
                "directZkirWireProgram", `String direct_zkir_wire_program;
                "directZkirEncoderInput", `String direct_zkir_encoder_input;
                "directZkirOfficialEmitter",
                `String direct_zkir_official_emitter;
                "directZkirOfficialEmitterMap",
                `String direct_zkir_official_emitter_map;
                "directZkirOfficialText", `String direct_zkir_official_text;
                "directZkirRawPreview", `String direct_zkir_raw_preview;
                "directZkirRawPreviewMaps",
                `List
                  (List.map
                     (fun (path, content) ->
                       `Assoc [
                         "path", `String path;
                         "content", `String content;
                       ])
                     direct_zkir_raw_preview_maps);
                "directZkirRawPreviewPrograms",
                `List
                  (List.map
                     (fun (path, content) ->
                       `Assoc [
                         "path", `String path;
                         "content", `String content;
                       ])
                     direct_zkir_raw_preview_programs);
                "directZkirRawEncoder", `String direct_zkir_raw_encoder;
                "directZkirRawEncoderPrograms",
                `List
                  (List.map
                     (fun (path, content) ->
                       `Assoc [
                         "path", `String path;
                         "content", `String content;
                       ])
                     direct_zkir_raw_encoder_programs);
                "directZkirRawTextCandidate",
                `String direct_zkir_raw_text_candidate;
                "directZkirRawTextCandidateFiles",
                `List
                  (List.map
                     (fun (path, content) ->
                       `Assoc [
                         "path", `String path;
                         "content", `String content;
                       ])
                     direct_zkir_raw_text_candidate_files);
                "directZkirRawTextCandidateMaps",
                `List
                  (List.map
                     (fun (path, content) ->
                       `Assoc [
                         "path", `String path;
                         "content", `String content;
                       ])
                     direct_zkir_raw_text_candidate_maps);
                "directZkirRawArtifact", `String direct_zkir_raw_artifact;
                "directZkirRawArtifactFiles",
                `List
                  (List.map
                     (fun (path, content) ->
                       `Assoc [
                         "path", `String path;
                         "content", `String content;
                       ])
                     direct_zkir_raw_artifact_files);
                "directZkirRawArtifactMaps",
                `List
                  (List.map
                     (fun (path, content) ->
                       `Assoc [
                         "path", `String path;
                         "content", `String content;
                       ])
                     direct_zkir_raw_artifact_maps);
                "directZkirComparison", `String direct_zkir_comparison;
                "diagnostics",
                `List
                  (List.map
                     Cabol_midnight.Midnight_ir.diagnostic_to_yojson
                     diagnostics);
                "diagnosticsJson", `String diagnostics_json;
                "errors", `List [];
              ]
            | Error err ->
              `Assoc [
                "backendMode", `String "";
                "backendModePolicy", `String "";
                "compact", `String "";
                "midnightIr", `String "";
                "midnightAbi", `String "";
                "midnightPreviewSummary", `String "";
                "proofPlan", `String "";
                "directZkirPlan", `String "";
                "directZkirBoundary", `String "";
                "directZkirDraft", `String "";
                "directZkirWireProgram", `String "";
                "directZkirEncoderInput", `String "";
                "directZkirOfficialEmitter", `String "";
                "directZkirOfficialEmitterMap", `String "";
                "directZkirOfficialText", `String "";
                "directZkirRawPreview", `String "";
                "directZkirRawPreviewMaps", `List [];
                "directZkirRawPreviewPrograms", `List [];
                "directZkirRawEncoder", `String "";
                "directZkirRawEncoderPrograms", `List [];
                "directZkirRawTextCandidate", `String "";
                "directZkirRawTextCandidateFiles", `List [];
                "directZkirRawTextCandidateMaps", `List [];
                "directZkirRawArtifact", `String "";
                "directZkirRawArtifactFiles", `List [];
                "directZkirRawArtifactMaps", `List [];
                "directZkirComparison", `String "";
                "diagnostics", `List [];
                "diagnosticsJson", `String {|{"diagnostics":[]}|};
                "errors", `List [compile_error_json err];
              ]
          in
          Linol_lwt.return json
        | _, _ ->
          Lsp_logger.log
            (Printf.sprintf "Unknown executeCommand: %s" command);
          Linol_lwt.return `Null
      with e ->
        Lsp_logger.log (Printf.sprintf "Exception in on_req_execute_command: %s"
          (Printexc.to_string e));
        Linol_lwt.return `Null

    (* Code actions: P6 — quick fixes tied to live diagnostics.
       First iteration only offers END-CONTRACT-name alignment;
       grows as we identify more one-line fixes. *)
    method! on_req_code_action ~notify_back:_ ~id:_ (c : CodeActionParams.t) =
      try
        Lsp_logger.log (Printf.sprintf "on_req_code_action called for %s"
          (DocumentUri.to_path c.textDocument.uri));
        let uri = c.textDocument.uri in
        match Lsp_state.get_document state uri with
        | None -> Linol_lwt.return None
        | Some doc ->
          Linol_lwt.return
            (Lsp_code_actions.actions_for_document
               ~uri ~text:doc.content ~range:c.range
               ~diagnostics:c.context.diagnostics doc.ast)
      with e ->
        Lsp_logger.log (Printf.sprintf "Exception in on_req_code_action: %s"
          (Printexc.to_string e));
        Linol_lwt.return None

    (* Inlay hints: PIC clause + encoding + FIELD-INDEX. Each
       hint class is toggleable via initializationOptions; see
       Lsp_settings. *)
    method! on_req_inlay_hint ~notify_back:_ ~id:_ ~uri ~range () =
      try
        Lsp_logger.log (Printf.sprintf "on_req_inlay_hint called for %s"
          (DocumentUri.to_path uri));
        match Lsp_state.get_document state uri with
        | None -> Linol_lwt.return None
        | Some doc ->
          match doc.ast with
          | None -> Linol_lwt.return None
          | Some prog ->
            let settings = Lsp_state.settings state in
            Linol_lwt.return
              (Some (Lsp_inlay.hints_for_range_in_content ~settings doc.content prog range))
      with e ->
        Lsp_logger.log (Printf.sprintf "Exception in on_req_inlay_hint: %s"
          (Printexc.to_string e));
        Linol_lwt.return None

  end
