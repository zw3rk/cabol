(** CABOL Language Server Protocol implementation *)

open Lwt.Syntax
open Lsp
open Lsp.Types
open Jsonrpc

module State = Lsp_state

(** Logger *)
let log_error msg = prerr_endline ("[CABOL-LSP] Error: " ^ msg)
let log_info msg = prerr_endline ("[CABOL-LSP] Info: " ^ msg)

(** Parse and analyze a document *)
let analyze_document state uri content =
  let filename = DocumentUri.to_path uri in
  match Cabol_parser.Parse.parse_string ~filename content with
  | Error err ->
      let diagnostics = [Lsp_protocol.parse_error_to_diagnostic err] in
      State.update_document state uri ~version:0 ~content ~ast:None ~diagnostics ~symbols:[];
      diagnostics
  | Ok ast ->
      (* Collect symbols and references *)
      let symbol_table = Lsp_utils.collect_symbols ast in
      Lsp_utils.collect_references ast symbol_table;
      State.update_symbols state uri symbol_table;
      
      (* Build document symbols *)
      let symbols = Lsp_utils.build_document_symbols ast in
      
      (* TODO: Run additional validation and generate more diagnostics *)
      let diagnostics = [] in
      
      State.update_document state uri ~version:0 ~content ~ast:(Some ast) ~diagnostics ~symbols;
      diagnostics

(** Handle text document did open *)
let handle_did_open state (params : DidOpenTextDocumentParams.t) =
  let doc = params.textDocument in
  let uri = doc.uri in
  let content = doc.text in
  let version = doc.version in
  
  log_info (Printf.sprintf "Opened document: %s" (DocumentUri.to_path uri));
  
  (* Analyze document *)
  let diagnostics = analyze_document state uri content in
  
  (* Update state with version *)
  (match State.get_document state uri with
  | Some doc_info ->
      State.update_document state uri ~version ~content:doc_info.content
        ~ast:doc_info.ast ~diagnostics:doc_info.diagnostics ~symbols:doc_info.symbols
  | None -> ());
  
  (* Publish diagnostics *)
  Server_notification.PublishDiagnostics (PublishDiagnosticsParams.create ~uri ~diagnostics ())

(** Handle text document did change *)
let handle_did_change state (params : DidChangeTextDocumentParams.t) =
  let uri = params.textDocument.uri in
  let version = params.textDocument.version in
  let changes = params.contentChanges in
  
  (* Apply changes - for now we only support full document sync *)
  match changes with
  | [] -> None
  | change :: _ ->
      let content = match change with
        | `TextDocumentContentChangeEvent evt -> evt.text
        | `TextDocumentContentChangeWholeDocument doc -> doc.text
      in
      
      (* Re-analyze document *)
      let diagnostics = analyze_document state uri content in
      
      (* Update version *)
      (match State.get_document state uri with
      | Some doc_info ->
          State.update_document state uri ~version ~content
            ~ast:doc_info.ast ~diagnostics:doc_info.diagnostics ~symbols:doc_info.symbols
      | None -> ());
      
      (* Publish diagnostics *)
      Some (Server_notification.PublishDiagnostics 
        (PublishDiagnosticsParams.create ~uri ~diagnostics ()))

(** Handle hover request *)
let handle_hover state (params : HoverParams.t) =
  let uri = params.textDocument.uri in
  let position = params.position in
  
  match State.get_document state uri with
  | None -> None
  | Some doc_info ->
      match doc_info.ast with
      | None -> None
      | Some ast ->
          (* Find identifier at position *)
          match Lsp_utils.find_identifier_at_pos ast position with
          | None -> None
          | Some (name, loc) ->
              (* Look up symbol info *)
              match State.find_definition state uri name with
              | None -> None
              | Some _def_loc ->
                  (* Build hover content *)
                  let content = Printf.sprintf "**%s**\n\nCABOL identifier" name in
                  let range = Lsp_protocol.ast_loc_to_range loc in
                  Some (Lsp_protocol.make_hover ~contents:content ~range)

(** Handle go to definition request *)
let handle_definition state (params : DefinitionParams.t) =
  let uri = params.textDocument.uri in
  let position = params.position in
  
  match State.get_document state uri with
  | None -> None
  | Some doc_info ->
      match doc_info.ast with
      | None -> None
      | Some ast ->
          match Lsp_utils.find_identifier_at_pos ast position with
          | None -> None
          | Some (name, _loc) ->
              match State.find_definition state uri name with
              | None -> None
              | Some def_loc -> Some (`Location def_loc)

(** Handle find references request *)
let handle_references state (params : ReferenceParams.t) =
  let uri = params.textDocument.uri in
  let position = params.position in
  let include_declaration = params.context.includeDeclaration in
  
  match State.get_document state uri with
  | None -> []
  | Some doc_info ->
      match doc_info.ast with
      | None -> []
      | Some ast ->
          match Lsp_utils.find_identifier_at_pos ast position with
          | None -> []
          | Some (name, _loc) ->
              let refs = State.find_references state uri name in
              if include_declaration then
                match State.find_definition state uri name with
                | None -> refs
                | Some def_loc -> def_loc :: refs
              else refs

(** Handle document symbols request *)
let handle_document_symbols state (params : DocumentSymbolParams.t) =
  let uri = params.textDocument.uri in
  State.get_document_symbols state uri

(** Handle completion request *)
let handle_completion state (params : CompletionParams.t) =
  let uri = params.textDocument.uri in
  let _position = params.position in
  
  match State.get_document state uri with
  | None -> []
  | Some doc_info ->
      match doc_info.ast with
      | None -> []
      | Some ast ->
          (* Collect all identifiers for completion *)
          let identifiers = Cabol_parser.Parse.collect_identifiers ast in
          List.map (fun id ->
            CompletionItem.create
              ~label:id
              ~kind:CompletionItemKind.Variable
              ()
          ) identifiers

(** Handle rename request *)
let handle_rename state (params : RenameParams.t) =
  let uri = params.textDocument.uri in
  let position = params.position in
  let new_name = params.newName in
  
  match State.get_document state uri with
  | None -> None
  | Some doc_info ->
      match doc_info.ast with
      | None -> None
      | Some ast ->
          match Lsp_utils.find_identifier_at_pos ast position with
          | None -> None
          | Some (old_name, _loc) ->
              (* Find all occurrences *)
              let refs = State.find_references state uri old_name in
              let def_loc = State.find_definition state uri old_name in
              let all_locs = match def_loc with
                | None -> refs
                | Some loc -> loc :: refs
              in
              
              (* Create text edits *)
              let edits = List.map (fun loc ->
                TextEdit.create ~range:loc.range ~newText:new_name
              ) all_locs in
              
              (* Create workspace edit *)
              let changes = [(uri, edits)] in
              Some (Lsp_protocol.make_workspace_edit ~changes)

(** Handle formatting request *)
let handle_formatting state (params : DocumentFormattingParams.t) =
  let uri = params.textDocument.uri in
  
  match State.get_document state uri with
  | None -> []
  | Some doc_info ->
      let formatted = Lsp_utils.format_document doc_info.content in
      if formatted = doc_info.content then []
      else
        let range = Range.create
          ~start:(Position.create ~line:0 ~character:0)
          ~end:(Position.create ~line:9999 ~character:0)
        in
        [TextEdit.create ~range ~newText:formatted]

(** Main message handler *)
let handle_message state =
  let open Server_request in
  function
  | Initialize params ->
      log_info "Initialize request received";
      let state = State.set_client_capabilities state params.capabilities in
      let state = State.set_initialization_options state params.initializationOptions in
      let capabilities = Lsp_protocol.make_server_capabilities () in
      let server_info = InitializeResult.create_serverInfo
        ~name:"cabol-lsp"
        ~version:"0.1.0"
        ()
      in
      let result = InitializeResult.create ~capabilities ~serverInfo () in
      (state, Server_request.Reply (result))
      
  | Initialized ->
      log_info "Initialized notification received";
      (state, Server_request.Reply ())
      
  | Shutdown ->
      log_info "Shutdown request received";
      (state, Server_request.Reply ())
      
  | TextDocumentHover params ->
      let result = handle_hover state params in
      (state, Server_request.Reply result)
      
  | TextDocumentDefinition params ->
      let result = handle_definition state params in
      (state, Server_request.Reply result)
      
  | TextDocumentReferences params ->
      let result = handle_references state params in
      (state, Server_request.Reply result)
      
  | TextDocumentDocumentSymbol params ->
      let result = `DocumentSymbol (handle_document_symbols state params) in
      (state, Server_request.Reply result)
      
  | TextDocumentCompletion params ->
      let items = handle_completion state params in
      let result = `CompletionList (CompletionList.create ~isIncomplete:false ~items ()) in
      (state, Server_request.Reply result)
      
  | TextDocumentRename params ->
      let result = handle_rename state params in
      (state, Server_request.Reply result)
      
  | TextDocumentFormatting params ->
      let result = handle_formatting state params in
      (state, Server_request.Reply result)
      
  | _ ->
      (state, Server_request.Reply ())

(** Handle client notification *)
let handle_notification state =
  let open Client_notification in
  function
  | TextDocumentDidOpen params ->
      let notification = handle_did_open state params in
      (state, Some notification)
      
  | TextDocumentDidChange params ->
      let notification = handle_did_change state params in
      (state, notification)
      
  | TextDocumentDidClose params ->
      State.remove_document state params.textDocument.uri;
      (state, None)
      
  | Exit ->
      log_info "Exit notification received";
      exit 0
      
  | _ ->
      (state, None)

(** Create and run the language server *)
let run () =
  let state = ref (State.create ()) in
  
  let handler =
    let on_request req =
      match req with
      | { Request.id; method_; params } ->
          let (new_state, response) = handle_message !state (method_, params) in
          state := new_state;
          match response with
          | Server_request.Reply result ->
              Lwt.return (Ok (Response.ok id result))
          | _ ->
              Lwt.return (Ok (Response.error id
                (Response.Error.make ~code:Response.Error.Code.MethodNotFound
                   ~message:"Method not found" ())))
    in
    
    let on_notification notif =
      match notif with
      | { Notification.method_; params } ->
          let (new_state, server_notif) = handle_notification !state (method_, params) in
          state := new_state;
          match server_notif with
          | None -> Lwt.return ()
          | Some n ->
              (* TODO: Send notification back to client *)
              Lwt.return ()
    in
    
    { Handler.on_request; on_notification }
  in
  
  (* Create JSON-RPC server *)
  let server = Jsonrpc.Server.create ~handler () in
  
  (* Run the server on stdin/stdout *)
  let ic = Lwt_io.stdin in
  let oc = Lwt_io.stdout in
  
  let rec loop () =
    let* line = Lwt_io.read_line ic in
    (* TODO: Properly parse JSON-RPC messages *)
    loop ()
  in
  
  Lwt_main.run (loop ())

(** Main entry point *)
let main () =
  log_info "CABOL Language Server starting...";
  run ()