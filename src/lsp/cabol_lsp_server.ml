(** Main entry point for the CABOL Language Server
    
    This implements the LSP server using the Linol library for LSP communication.
    The server provides language features like diagnostics, completion, hover,
    go-to-definition, find-references, and more for CABOL source files.
*)

open Lwt.Syntax
open Lsp.Types
open Linol_lwt

(** The CABOL language server implementation *)
class cabol_language_server =
  object (self)
    inherit Linol_lwt.server as super
    
    (* Server state *)
    val mutable state = Lsp_state.create ()
    val document_manager = Document_manager.create ()
    val mutable initialized = false
    
    (* Logging *)
    method private log_info msg =
      Logs.info (fun m -> m "[CABOL LSP] %s" msg)
    
    method private log_error msg =
      Logs.err (fun m -> m "[CABOL LSP] %s" msg)
    
    (** Parse and analyze a CABOL document *)
    method private analyze_document uri content =
      let open Document_manager in
      let doc = match get_document document_manager uri with
        | Some d -> d
        | None -> failwith "Document not found"
      in
      
      (* Parse the CABOL source *)
      let parse_result =
        try
          let ast = Cabol_parser.Parse.parse_string content in
          let diagnostics = [] in (* No parse errors *)
          Ok (ast, diagnostics)
        with
        | Cabol_parser.Parse.Parse_error err ->
            let loc = Cabol_uplc.Span_final_complete.Span {
              start_offset = 0;
              end_offset = 0;
              data = Cabol_common.Ast.{
                line_start = err.line;
                col_start = err.column;
                line_end = err.line;
                col_end = err.column + 1;
                filename = DocumentUri.to_path uri;
              }
            } in
            let diag = Diagnostics.from_parse_error err.message loc in
            Error [diag]
      in
      
      match parse_result with
      | Ok (ast, initial_diagnostics) ->
          (* Collect symbols *)
          let symbols = Lsp_utils.collect_symbols ast in
          Lsp_utils.collect_references ast symbols;
          
          (* Convert diagnostics to LSP format *)
          let lsp_diagnostics = List.filter_map (fun d ->
            Diagnostics.to_lsp_diagnostic doc d
          ) initial_diagnostics in
          
          (* Build document symbols *)
          let doc_symbols = Lsp_utils.build_document_symbols ast in
          
          (* Update state *)
          Lsp_state.update_document state uri
            ~version:doc.version
            ~content:doc.content
            ~ast:(Some ast)
            ~diagnostics:lsp_diagnostics
            ~symbols:doc_symbols;
          
          Lsp_state.update_symbols state uri symbols;
          
          (* Update document manager *)
          Document_manager.update_parse_result document_manager uri (ast, initial_diagnostics);
          
          lsp_diagnostics
          
      | Error diagnostics ->
          (* Convert diagnostics to LSP format *)
          let lsp_diagnostics = List.filter_map (fun d ->
            Diagnostics.to_lsp_diagnostic doc d
          ) diagnostics in
          
          (* Update state with errors *)
          Lsp_state.update_document state uri
            ~version:doc.version
            ~content:doc.content
            ~ast:None
            ~diagnostics:lsp_diagnostics
            ~symbols:[];
          
          lsp_diagnostics
    
    (** Initialize request handler *)
    method on_request_unhandled :
      type r. r Lsp.Client_request.t -> r Lwt.t =
      function
      | Lsp.Client_request.Initialize params ->
          self#log_info "Initialize request received";
          
          (* Store client capabilities *)
          state <- Lsp_state.set_client_capabilities state params.capabilities;
          
          (* Store initialization options if provided *)
          let () = match params.initializationOptions with
            | Some opts -> state <- Lsp_state.set_initialization_options state opts
            | None -> ()
          in
          
          initialized <- true;
          
          (* Return server capabilities *)
          let capabilities = Lsp_protocol.make_server_capabilities () in
          let server_info = InitializeResult.create_serverInfo
            ~name:"CABOL Language Server"
            ~version:"0.1.0"
          in
          let result = InitializeResult.create
            ~capabilities
            ~serverInfo:server_info
            ()
          in
          Lwt.return result
          
      | _ -> super#on_request_unhandled
    
    (** Notification handler *)
    method on_notification_unhandled : Lsp.Client_notification.t -> unit Lwt.t =
      function
      | Lsp.Client_notification.TextDocumentDidOpen params ->
          self#log_info (Printf.sprintf "Document opened: %s"
            (DocumentUri.to_string params.textDocument.uri));
          
          (* Add document to manager *)
          let doc = Document_manager.open_document
            document_manager
            params.textDocument.uri
            params.textDocument.version
            params.textDocument.text
          in
          
          (* Analyze and publish diagnostics *)
          let* () = Lwt.pause () in
          let diagnostics = self#analyze_document params.textDocument.uri params.textDocument.text in
          
          (* Publish diagnostics *)
          let publish_params = PublishDiagnosticsParams.create
            ~uri:params.textDocument.uri
            ~diagnostics
            ()
          in
          self#send_notification (Lsp.Server_notification.PublishDiagnostics publish_params)
          
      | Lsp.Client_notification.TextDocumentDidChange params ->
          self#log_info (Printf.sprintf "Document changed: %s"
            (DocumentUri.to_string params.textDocument.uri));
          
          (* Update document content *)
          let new_content = match params.contentChanges with
            | [] -> failwith "No content changes"
            | changes ->
                (* For simplicity, assuming full document sync for now *)
                match List.hd changes with
                | `TextDocumentContentChangeEvent change -> change.text
                | `TextDocumentContentChangeEvent_0 _ ->
                    failwith "Incremental sync not implemented yet"
          in
          
          let _ = Document_manager.update_document
            document_manager
            params.textDocument.uri
            params.textDocument.version
            new_content
          in
          
          (* Re-analyze and publish diagnostics *)
          let* () = Lwt.pause () in
          let diagnostics = self#analyze_document params.textDocument.uri new_content in
          
          let publish_params = PublishDiagnosticsParams.create
            ~uri:params.textDocument.uri
            ~diagnostics
            ()
          in
          self#send_notification (Lsp.Server_notification.PublishDiagnostics publish_params)
          
      | Lsp.Client_notification.TextDocumentDidClose params ->
          self#log_info (Printf.sprintf "Document closed: %s"
            (DocumentUri.to_string params.textDocument.uri));
          
          (* Remove from document manager and state *)
          Document_manager.close_document document_manager params.textDocument.uri;
          Lsp_state.remove_document state params.textDocument.uri;
          
          (* Clear diagnostics *)
          let publish_params = PublishDiagnosticsParams.create
            ~uri:params.textDocument.uri
            ~diagnostics:[]
            ()
          in
          self#send_notification (Lsp.Server_notification.PublishDiagnostics publish_params)
          
      | _ -> super#on_notification_unhandled
    
    (** Document symbols request *)
    method private on_document_symbols params =
      self#log_info "Document symbols request";
      let symbols = Lsp_state.get_document_symbols state params.textDocument.uri in
      Lwt.return (`DocumentSymbol symbols)
    
    (** Hover request *)
    method private on_hover params =
      self#log_info "Hover request";
      match Document_manager.get_document document_manager params.textDocument.uri with
      | None -> Lwt.return None
      | Some doc ->
          match Lsp_state.find_symbol_at_position state params.textDocument.uri params.position with
          | None -> Lwt.return None
          | Some (name, loc) ->
              let contents = Printf.sprintf "**%s**\n\nCABOL identifier" name in
              let range = Lsp_protocol.ast_loc_to_range loc in
              let hover = Lsp_protocol.make_hover ~contents ~range in
              Lwt.return (Some hover)
    
    (** Go to definition request *)
    method private on_definition params =
      self#log_info "Go to definition request";
      match Document_manager.get_document document_manager params.textDocument.uri with
      | None -> Lwt.return []
      | Some doc ->
          match Lsp_state.get_document state params.textDocument.uri with
          | None -> Lwt.return []
          | Some doc_info ->
              match doc_info.ast with
              | None -> Lwt.return []
              | Some ast ->
                  match Lsp_utils.find_identifier_at_pos ast params.position with
                  | None -> Lwt.return []
                  | Some (name, _) ->
                      match Lsp_state.find_definition state params.textDocument.uri name with
                      | None -> Lwt.return []
                      | Some loc -> Lwt.return [loc]
    
    (** Find references request *)
    method private on_references params =
      self#log_info "Find references request";
      match Document_manager.get_document document_manager params.textDocument.uri with
      | None -> Lwt.return []
      | Some doc ->
          match Lsp_state.get_document state params.textDocument.uri with
          | None -> Lwt.return []
          | Some doc_info ->
              match doc_info.ast with
              | None -> Lwt.return []
              | Some ast ->
                  match Lsp_utils.find_identifier_at_pos ast params.position with
                  | None -> Lwt.return []
                  | Some (name, _) ->
                      let refs = Lsp_state.find_references state params.textDocument.uri name in
                      if params.context.includeDeclaration then
                        match Lsp_state.find_definition state params.textDocument.uri name with
                        | None -> Lwt.return refs
                        | Some def -> Lwt.return (def :: refs)
                      else
                        Lwt.return refs
    
    (** Completion request *)
    method private on_completion params =
      self#log_info "Completion request";
      (* Basic keyword completion for now *)
      let keywords = [
        "IDENTIFICATION"; "DIVISION"; "PROGRAM-ID"; "CONTRACT-ID";
        "DATA"; "WORKING-STORAGE"; "SECTION"; "DATUM-RECORD";
        "REDEEMER-RECORD"; "SCRIPT-CONTEXT-RECORD";
        "PROCEDURE"; "PERFORM"; "MOVE"; "TO"; "COMPUTE";
        "IF"; "THEN"; "ELSE"; "END-IF"; "EVALUATE"; "WHEN";
        "END-EVALUATE"; "VARYING"; "FROM"; "BY"; "UNTIL";
        "EXIT"; "VALIDATE"; "TRACE"; "TRUE"; "FALSE";
      ] in
      
      let items = List.map (fun kw ->
        Lsp_protocol.make_completion_item
          ~label:kw
          ~kind:CompletionItemKind.Keyword
          ~detail:"CABOL keyword"
          ~documentation:(Printf.sprintf "The %s keyword" kw)
      ) keywords in
      
      (* Add variable completions if we have an AST *)
      let var_items =
        match Lsp_state.get_document state params.textDocument.uri with
        | None -> []
        | Some doc_info ->
            match doc_info.ast with
            | None -> []
            | Some ast ->
                let symbols = Lsp_utils.collect_symbols ast in
                Hashtbl.fold (fun name sym_info acc ->
                  let item = Lsp_protocol.make_completion_item
                    ~label:name
                    ~kind:(match sym_info.kind with
                      | SymbolKind.Function -> CompletionItemKind.Function
                      | SymbolKind.Variable -> CompletionItemKind.Variable
                      | _ -> CompletionItemKind.Text)
                    ~detail:(match sym_info.kind with
                      | SymbolKind.Function -> "Paragraph"
                      | SymbolKind.Variable -> "Variable"
                      | _ -> "")
                    ~documentation:""
                  in
                  item :: acc
                ) symbols []
      in
      
      let all_items = items @ var_items in
      Lwt.return (`CompletionList (CompletionList.create ~isIncomplete:false ~items:all_items ()))
    
    (** Document formatting request *)
    method private on_formatting params =
      self#log_info "Document formatting request";
      match Document_manager.get_document document_manager params.textDocument.uri with
      | None -> Lwt.return []
      | Some doc ->
          let formatted = Lsp_utils.format_document doc.content in
          if formatted = doc.content then
            Lwt.return []
          else
            let range = Range.create
              ~start:(Position.create ~line:0 ~character:0)
              ~end_:(Position.create ~line:(Array.length doc.lines) ~character:0)
            in
            let edit = Lsp_protocol.make_text_edit ~range ~newText:formatted in
            Lwt.return [edit]
    
    (** Override request handler to add our custom handlers *)
    method on_request : type r. r Lsp.Client_request.t -> r Lwt.t =
      function
      | Lsp.Client_request.DocumentSymbol params ->
          self#on_document_symbols params
      | Lsp.Client_request.Hover params ->
          self#on_hover params
      | Lsp.Client_request.TextDocumentDefinition params ->
          self#on_definition params
      | Lsp.Client_request.TextDocumentReferences params ->
          self#on_references params
      | Lsp.Client_request.TextDocumentCompletion params ->
          self#on_completion params
      | Lsp.Client_request.TextDocumentFormatting params ->
          self#on_formatting params
      | req -> super#on_request req
  end

(** Main entry point *)
let () =
  (* Set up logging *)
  Logs.set_reporter (Logs_fmt.reporter ());
  Logs.set_level (Some Logs.Info);
  
  (* Create and run the server *)
  let server = new cabol_language_server in
  let task = Linol_lwt.run server in
  
  match Lwt_main.run task with
  | () -> ()
  | exception e ->
      Printf.eprintf "Server error: %s\n%!" (Printexc.to_string e);
      exit 1