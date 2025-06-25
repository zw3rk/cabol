(* CABOL Language Server Protocol implementation *)

open Lsp.Types
open Linol_lwt

(* CABOL LSP Server class *)
class cabol_lsp_server =
  object (self)
    inherit Linol_lwt.Jsonrpc2.server as super
    
    (* Server state *)
    val mutable state = Lsp_state.create ()
    
    (* Initialize method *)
    method on_request_init init_params =
      (* Store client capabilities *)
      state <- Lsp_state.set_client_capabilities state init_params.InitializeParams.capabilities;
      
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
      in
      
      let result = InitializeResult.create ()
        ~capabilities
        ~serverInfo:(InitializeResult.create_serverInfo ()
          ~name:"CABOL Language Server"
          ~version:"0.1.0")
      in
      Linol_lwt.return result
    
    (* Text document synchronization *)
    method on_notification_doc_did_open params =
      match Document_manager.on_document_open state params with
      | Some (uri, diagnostics) ->
          let params = PublishDiagnosticsParams.create ()
            ~uri
            ~diagnostics
          in
          self#send_diagnostic params
      | None -> Linol_lwt.return ()
    
    method on_notification_doc_did_change params =
      match Document_manager.on_document_change state params with
      | Some (uri, diagnostics) ->
          let params = PublishDiagnosticsParams.create ()
            ~uri
            ~diagnostics
          in
          self#send_diagnostic params
      | None -> Linol_lwt.return ()
    
    method on_notification_doc_did_close params =
      match Document_manager.on_document_close state params with
      | Some (uri, diagnostics) ->
          let params = PublishDiagnosticsParams.create ()
            ~uri
            ~diagnostics
          in
          self#send_diagnostic params
      | None -> Linol_lwt.return ()
    
    (* Hover request *)
    method on_request_hover (params : HoverParams.t) =
      let uri = params.textDocument.uri in
      let pos = params.position in
      
      match Lsp_state.get_document state uri with
      | None -> Linol_lwt.return None
      | Some doc ->
          (* Get word at position *)
          match Lsp_state.get_word_at_position doc pos with
          | None -> Linol_lwt.return None
          | Some word ->
              (* Find symbol info *)
              match List.find_opt (fun sym -> sym.Lsp_state.name = word) doc.symbols with
              | None -> Linol_lwt.return None
              | Some sym ->
                  let content = match sym.detail with
                    | Some detail -> Printf.sprintf "**%s**\n\n%s" word detail
                    | None -> Printf.sprintf "**%s**" word
                  in
                  let markup = Lsp_protocol.markup_content_of_string content in
                  let hover = Hover.create ~contents:(`MarkupContent markup) () in
                  Linol_lwt.return (Some hover)
    
    (* Go to definition *)
    method on_request_definition (params : DefinitionParams.t) =
      let uri = params.textDocument.uri in
      let pos = params.position in
      
      match Lsp_state.get_document state uri with
      | None -> Linol_lwt.return None
      | Some doc ->
          match doc.ast with
          | None -> Linol_lwt.return None
          | Some ast ->
              (* Get word at position *)
              match Lsp_state.get_word_at_position doc pos with
              | None -> Linol_lwt.return None
              | Some word ->
                  (* Find definition *)
                  match Lsp_utils.find_definition ast word with
                  | None -> Linol_lwt.return None
                  | Some loc ->
                      let location = Lsp_protocol.location_of_loc uri loc in
                      Linol_lwt.return (Some (`Location location))
    
    (* Find references *)
    method on_request_references (params : ReferenceParams.t) =
      let uri = params.textDocument.uri in
      let pos = params.position in
      let include_decl = params.context.includeDeclaration in
      
      match Lsp_state.get_document state uri with
      | None -> Linol_lwt.return None
      | Some doc ->
          match doc.ast with
          | None -> Linol_lwt.return None
          | Some ast ->
              (* Get word at position *)
              match Lsp_state.get_word_at_position doc pos with
              | None -> Linol_lwt.return None
              | Some word ->
                  (* Find all references *)
                  let refs = Lsp_utils.find_references ast word in
                  let locations = List.map (Lsp_protocol.location_of_loc uri) refs in
                  (* Filter out definition if not requested *)
                  let locations = 
                    if include_decl then locations
                    else
                      match Lsp_utils.find_definition ast word with
                      | None -> locations
                      | Some def_loc ->
                          List.filter (fun loc ->
                            loc.Location.range <> Lsp_protocol.range_of_loc def_loc
                          ) locations
                  in
                  Linol_lwt.return (Some locations)
    
    (* Document symbols *)
    method on_request_symbol (params : DocumentSymbolParams.t) =
      let uri = params.textDocument.uri in
      let symbols = Document_manager.get_document_symbols state uri in
      Linol_lwt.return (Some (`DocumentSymbol symbols))
    
    (* Completion *)
    method on_request_completion (params : CompletionParams.t) =
      let uri = params.textDocument.uri in
      let pos = params.position in
      
      (* Basic keyword completion for now *)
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
          ~detail:(Some "CABOL keyword")
      ) keywords in
      
      (* Add variables and paragraphs from current document *)
      let items = match Lsp_state.get_document state uri with
        | None -> items
        | Some doc ->
            let var_items = List.filter_map (fun sym ->
              match sym.Lsp_state.kind with
              | SymbolKind.Variable | SymbolKind.Function ->
                  Some (CompletionItem.create ()
                    ~label:sym.name
                    ~kind:(if sym.kind = SymbolKind.Variable then
                             CompletionItemKind.Variable
                           else
                             CompletionItemKind.Function)
                    ~detail:sym.detail)
              | _ -> None
            ) doc.symbols in
            items @ var_items
      in
      
      let result = CompletionList.create ()
        ~isIncomplete:false
        ~items
      in
      Linol_lwt.return (Some result)
    
    (* Document formatting *)
    method on_request_formatting (params : DocumentFormattingParams.t) =
      let uri = params.textDocument.uri in
      
      match Lsp_state.get_document state uri with
      | None -> Linol_lwt.return None
      | Some doc ->
          (* Simple CABOL formatting rules *)
          let lines = String.split_on_char '\n' doc.content in
          let formatted_lines = List.map (fun line ->
            let trimmed = String.trim line in
            if trimmed = "" then ""
            else if String.ends_with ~suffix:"DIVISION." trimmed then
              trimmed  (* No indent for divisions *)
            else if String.ends_with ~suffix:"SECTION." trimmed then
              "  " ^ trimmed  (* 2 spaces for sections *)
            else if List.exists (fun kw -> String.starts_with ~prefix:kw trimmed)
                      ["01 "; "05 "; "10 "; "15 "] then
              "  " ^ trimmed  (* 2 spaces for data items *)
            else if List.exists (fun kw -> String.starts_with ~prefix:(kw ^ ".") trimmed)
                      ["MAIN"; "VALIDATE"] then
              trimmed  (* No indent for paragraph names *)
            else
              "    " ^ trimmed  (* 4 spaces for statements *)
          ) lines in
          
          let formatted = String.concat "\n" formatted_lines in
          let full_range = Range.create
            ~start:(Position.create ~line:0 ~character:0)
            ~end_:(Position.create ~line:(List.length lines) ~character:0)
          in
          let edit = Lsp_protocol.text_edit_of_range_and_text full_range formatted in
          Linol_lwt.return (Some [edit])
  end