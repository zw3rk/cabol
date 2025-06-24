(* CABOL Language Server Protocol Implementation
   
   This module implements the LSP server for CABOL using the Linol library.
   It provides language features like diagnostics, go-to-definition,
   find-references, hover information, and more.
*)

open Lsp.Types
open Linol_lwt

let src = Logs.Src.create "cabol.lsp"
module Log = (val Logs.src_log src : Logs.LOG)

(* Server state *)
type server_state = {
  document_manager : Document_manager.t;
  mutable analysis_cache : (DocumentUri.t, Analysis_engine.analysis_result) Hashtbl.t;
}

(* CABOL LSP Server class *)
class cabol_lsp_server =
  object (self)
    inherit Linol_lwt.Jsonrpc2.server as super

    (* Server state *)
    val mutable state = {
      document_manager = Document_manager.create ();
      analysis_cache = Hashtbl.create 16;
    }

    (* Server capabilities *)
    method! config_server_capabilities caps =
      { caps with
        textDocumentSync = 
          `TextDocumentSyncOptions
            (TextDocumentSyncOptions.create ()
              ~openClose:true
              ~change:Full
              ~save:(`Bool true));
        hoverProvider = `Bool true;
        definitionProvider = `Bool true;
        referencesProvider = `Bool true;
        documentSymbolProvider = `Bool true;
        completionProvider =
          Some (CompletionOptions.create ()
            ~triggerCharacters:["."; " "]
            ());
        diagnosticProvider = 
          Some (`DiagnosticOptions
            (DiagnosticOptions.create
              ~interFileDependencies:false
              ~workspaceDiagnostics:false
              ()));
      }

    (* Parse and analyze a document *)
    method private analyze_document uri content =
      Log.info (fun m -> m "Analyzing document: %s" (DocumentUri.to_string uri));
      
      try
        (* Parse the document *)
        let lexbuf = Lexing.from_string content in
        let (program, parse_diagnostics) = 
          try
            let prog = Parser.program Lexer.token lexbuf in
            (prog, [])
          with
          | Parser.Error ->
              let pos = lexbuf.lex_curr_p in
              let span = Span_final_complete.Span {
                start_offset = pos.pos_cnum;
                end_offset = pos.pos_cnum + 1;
                filename = Some (DocumentUri.to_string uri);
              } in
              let diag = Diagnostics.from_parse_error "Syntax error" span in
              ({ declarations = []; span = span }, [diag])
          | Lexer.Error msg ->
              let pos = lexbuf.lex_curr_p in
              let span = Span_final_complete.Span {
                start_offset = pos.pos_cnum;
                end_offset = pos.pos_cnum + 1;
                filename = Some (DocumentUri.to_string uri);
              } in
              let diag = Diagnostics.from_parse_error msg span in
              ({ declarations = []; span = span }, [diag])
        in
        
        (* Perform semantic analysis *)
        let analysis_result = Analysis_engine.analyze_program program in
        let all_diagnostics = parse_diagnostics @ analysis_result.diagnostics in
        
        (* Update document manager *)
        Document_manager.update_parse_result state.document_manager uri (program, all_diagnostics);
        
        (* Cache analysis result *)
        Hashtbl.replace state.analysis_cache uri analysis_result;
        
        (* Convert and publish diagnostics *)
        match Document_manager.get_document state.document_manager uri with
        | Some doc ->
            let lsp_diagnostics = List.filter_map (fun diag ->
              Diagnostics.to_lsp_diagnostic doc diag
            ) all_diagnostics in
            self#publish_diagnostics uri lsp_diagnostics
        | None -> Lwt.return_unit
        
      with exn ->
        Log.err (fun m -> m "Analysis failed: %s" (Printexc.to_string exn));
        Lwt.return_unit

    (* Publish diagnostics to the client *)
    method private publish_diagnostics uri diagnostics =
      let params = PublishDiagnosticsParams.create
        ~uri
        ~diagnostics
        ()
      in
      self#notify_back (PublishDiagnostics params)

    (* Document synchronization notifications *)
    
    method! on_notif_doc_did_open ~notify_back params =
      let open TextDocumentItem in
      let uri = params.uri in
      let version = params.version in
      let content = params.text in
      
      Log.info (fun m -> m "Document opened: %s" (DocumentUri.to_string uri));
      
      let _ = Document_manager.open_document state.document_manager uri version content in
      self#analyze_document uri content

    method! on_notif_doc_did_change ~notify_back params =
      let uri = params.textDocument.uri in
      let version = params.textDocument.version in
      let content = 
        match params.contentChanges with
        | [TextDocumentContentChangeEvent.create ~text:content ()] -> content
        | _ -> 
            Log.warn (fun m -> m "Unexpected content changes format");
            ""
      in
      
      Log.info (fun m -> m "Document changed: %s (version %d)" 
        (DocumentUri.to_string uri) version);
      
      let _ = Document_manager.update_document state.document_manager uri version content in
      self#analyze_document uri content

    method! on_notif_doc_did_close ~notify_back params =
      let uri = params.textDocument.uri in
      
      Log.info (fun m -> m "Document closed: %s" (DocumentUri.to_string uri));
      
      Document_manager.close_document state.document_manager uri;
      Hashtbl.remove state.analysis_cache uri;
      
      (* Clear diagnostics for closed document *)
      self#publish_diagnostics uri []

    (* Language feature requests *)
    
    method! on_req_hover ~id params =
      let uri = params.HoverParams.textDocument.uri in
      let position = params.position in
      
      Log.info (fun m -> m "Hover request at %s:%d:%d" 
        (DocumentUri.to_string uri) position.line position.character);
      
      match Document_manager.get_document state.document_manager uri,
            Hashtbl.find_opt state.analysis_cache uri with
      | Some doc, Some analysis ->
          (match Analysis_engine.find_symbol_at_position analysis doc position with
           | Some symbol ->
               let hover_text = Analysis_engine.get_hover_info symbol in
               let contents = `MarkupContent (MarkupContent.create
                 ~kind:MarkupKind.Markdown
                 ~value:(Printf.sprintf "```ocaml\n%s\n```" hover_text))
               in
               let hover = Hover.create ~contents () in
               self#reply_ok ~id (Some hover)
           | None ->
               self#reply_ok ~id None)
      | _ ->
          self#reply_ok ~id None

    method! on_req_definition ~id params =
      let uri = params.DefinitionParams.textDocument.uri in
      let position = params.position in
      
      Log.info (fun m -> m "Go-to-definition request at %s:%d:%d" 
        (DocumentUri.to_string uri) position.line position.character);
      
      match Document_manager.get_document state.document_manager uri,
            Hashtbl.find_opt state.analysis_cache uri with
      | Some doc, Some analysis ->
          (match Analysis_engine.find_symbol_at_position analysis doc position with
           | Some symbol ->
               (match Document_manager.span_to_range doc symbol.definition_span with
                | Some range ->
                    let location = Location.create ~uri ~range in
                    self#reply_ok ~id (Some (`Location location))
                | None ->
                    self#reply_ok ~id None)
           | None ->
               self#reply_ok ~id None)
      | _ ->
          self#reply_ok ~id None

    method! on_req_references ~id params =
      let uri = params.ReferenceParams.textDocument.uri in
      let position = params.position in
      let include_declaration = params.context.includeDeclaration in
      
      Log.info (fun m -> m "Find-references request at %s:%d:%d" 
        (DocumentUri.to_string uri) position.line position.character);
      
      match Document_manager.get_document state.document_manager uri,
            Hashtbl.find_opt state.analysis_cache uri with
      | Some doc, Some analysis ->
          (match Analysis_engine.find_symbol_at_position analysis doc position with
           | Some symbol ->
               let spans = Analysis_engine.get_symbol_references symbol in
               let spans = 
                 if include_declaration then spans
                 else List.tl spans  (* Skip definition *)
               in
               let locations = List.filter_map (fun span ->
                 match Document_manager.span_to_range doc span with
                 | Some range -> Some (Location.create ~uri ~range)
                 | None -> None
               ) spans in
               self#reply_ok ~id locations
           | None ->
               self#reply_ok ~id [])
      | _ ->
          self#reply_ok ~id []

    method! on_req_completion ~id params =
      let uri = params.CompletionParams.textDocument.uri in
      let position = params.position in
      
      Log.info (fun m -> m "Completion request at %s:%d:%d" 
        (DocumentUri.to_string uri) position.line position.character);
      
      (* TODO: Implement proper completion based on context *)
      let items = [
        CompletionItem.create
          ~label:"let"
          ~kind:Keyword
          ~detail:"let binding"
          ();
        CompletionItem.create
          ~label:"if"
          ~kind:Keyword
          ~detail:"if expression"
          ();
        CompletionItem.create
          ~label:"match"
          ~kind:Keyword
          ~detail:"pattern matching"
          ();
      ] in
      
      self#reply_ok ~id (`CompletionList (CompletionList.create
        ~isIncomplete:false
        ~items
        ()))

    method! on_req_symbol ~id params =
      let uri = params.DocumentSymbolParams.textDocument.uri in
      
      Log.info (fun m -> m "Document symbols request for %s" 
        (DocumentUri.to_string uri));
      
      (* TODO: Implement document symbols *)
      self#reply_ok ~id []
  end

(* Create and run the LSP server *)
let run () =
  let open Lwt.Syntax in
  
  (* Set up logging *)
  Logs.set_reporter (Logs.format_reporter ());
  Logs.set_level (Some Logs.Info);
  
  Log.info (fun m -> m "Starting CABOL Language Server");
  
  (* Create server instance *)
  let server = new cabol_lsp_server in
  
  (* Create IO channels *)
  let stdin = Lwt_io.stdin in
  let stdout = Lwt_io.stdout in
  
  (* Run the server *)
  let* () = 
    Linol_lwt.Jsonrpc2.run 
      ~ic:stdin 
      ~oc:stdout 
      (server :> Linol_lwt.Jsonrpc2.server)
  in
  
  Log.info (fun m -> m "CABOL Language Server stopped");
  Lwt.return_unit