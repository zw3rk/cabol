(* CABOL Language Server Protocol implementation *)

open Lsp.Types
open Linol_lwt
open Cabol_common

let () = Lsp_logger.init_log_file ()

(* CABOL LSP Server class *)
class cabol_lsp_server =
  object (self)
    inherit Linol_lwt.Jsonrpc2.server as super
    
    initializer
      Lsp_logger.log "CABOL LSP Server class initialized"
    
    (* Override to see all incoming messages *)
    method! on_unknown_request ~id (req : Jsonrpc.Request.t) =
      Lsp_logger.log (Printf.sprintf "Unknown request: method=%s id=%s" 
        (Jsonrpc.Request.method_ req)
        (match id with Some id -> Jsonrpc.Id.to_string id | None -> "none"));
      super#on_unknown_request ~id req
    
    (* Helper to get word at position *)
    method private get_word_at_position content pos =
      let lines = String.split_on_char '\n' content in
      if pos.Position.line >= 0 && pos.line < List.length lines then
        let line = List.nth lines pos.line in
        let col = pos.character in
        if col >= 0 && col < String.length line then
          (* Simple word extraction *)
          let is_word_char c = 
            (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || 
            (c >= '0' && c <= '9') || c = '-' || c = '_' 
          in
          let start = ref col in
          let end_ = ref col in
          while !start > 0 && is_word_char line.[!start - 1] do
            decr start
          done;
          while !end_ < String.length line && is_word_char line.[!end_] do
            incr end_
          done;
          if !start < !end_ then
            Some (String.sub line !start (!end_ - !start))
          else None
        else None
      else None
    
    (* Server state *)
    val mutable state = Lsp_state.create ()
    val mutable notify_back_ref : Linol_lwt.Jsonrpc2.notify_back option = None
    
    (* Helper to send diagnostics *)
    method private send_diagnostics uri diagnostics =
      match notify_back_ref with
      | None -> Linol_lwt.return ()
      | Some notify_back ->
          let params = PublishDiagnosticsParams.create ()
            ~uri
            ~diagnostics
          in
          notify_back#send_notification (PublishDiagnostics params)
    
    (* Required virtual methods *)
    method spawn_query_handler f = 
      Lsp_logger.log "spawn_query_handler called";
      Lwt.async f
      
    method on_notif_doc_did_open ~notify_back doc ~content =
      notify_back_ref <- Some notify_back;
      let params = DidOpenTextDocumentParams.create ~textDocument:doc in
      self#on_notification_doc_did_open params
      
    method on_notif_doc_did_close ~notify_back doc =
      notify_back_ref <- Some notify_back;
      let params = DidCloseTextDocumentParams.create ~textDocument:doc in
      self#on_notification_doc_did_close params
      
    method on_notif_doc_did_change ~notify_back doc changes ~old_content ~new_content =
      notify_back_ref <- Some notify_back;
      let params = DidChangeTextDocumentParams.create ~textDocument:doc ~contentChanges:changes in
      self#on_notification_doc_did_change params
    
    (* Initialize method - try Linol's expected name *)
    method on_req_initialize init_params =
      Lsp_logger.log "on_req_initialize called";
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
      Lsp_logger.log "Returning initialization result with capabilities";
      Lsp_logger.log (Printf.sprintf "Capabilities: hover=%b, definition=%b, formatting=%b" 
        true true true);
      Linol_lwt.return result
    
    (* Text document synchronization *)
    method on_notification_doc_did_open params =
      Lsp_logger.log "on_notification_doc_did_open called";
      match Document_manager.on_document_open state params with
      | Some (uri, diagnostics) ->
          let params = PublishDiagnosticsParams.create ()
            ~uri
            ~diagnostics
          in
          self#send_diagnostics uri diagnostics
      | None -> Linol_lwt.return ()
    
    method on_notification_doc_did_change params =
      match Document_manager.on_document_change state params with
      | Some (uri, diagnostics) ->
          let params = PublishDiagnosticsParams.create ()
            ~uri
            ~diagnostics
          in
          self#send_diagnostics uri diagnostics
      | None -> Linol_lwt.return ()
    
    method on_notification_doc_did_close params =
      match Document_manager.on_document_close state params with
      | Some (uri, diagnostics) ->
          let params = PublishDiagnosticsParams.create ()
            ~uri
            ~diagnostics
          in
          self#send_diagnostics uri diagnostics
      | None -> Linol_lwt.return ()
    
    (* Hover request - using Linol's interface *)
    method on_req_hover ~id:_ ~uri ~pos () =
      Lsp_logger.log (Printf.sprintf "on_req_hover called for %s at %d:%d" 
        (DocumentUri.to_path uri) pos.line pos.character);
      
      match Lsp_state.get_document state uri with
      | None -> 
          Lsp_logger.log "No document found in state";
          Linol_lwt.return None
      | Some doc ->
          Lsp_logger.log "Document found, processing hover";
          (* Get word at position *)
          match self#get_word_at_position doc.content pos with
          | None -> Linol_lwt.return None
          | Some word ->
              let content = Printf.sprintf "**%s**\n\nCABOL identifier" word in
              let markup = MarkupContent.create ~kind:MarkupKind.Markdown ~value:content in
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
              match self#get_word_at_position doc.content pos with
              | None -> Linol_lwt.return None
              | Some word ->
                  (* Find definition *)
                  match Lsp_state.find_definition state uri word with
                  | None -> Linol_lwt.return None
                  | Some location ->
                      Linol_lwt.return (Some location)
    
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
              match self#get_word_at_position doc.content pos with
              | None -> Linol_lwt.return None
              | Some word ->
                  (* Find all references using state *)
                  let locations = Lsp_state.find_references state uri word in
                  (* Filter out definition if not requested *)
                  let locations = 
                    if include_decl then locations
                    else
                      match Lsp_state.find_definition state uri word with
                      | None -> locations
                      | Some def_loc ->
                          List.filter (fun loc ->
                            loc <> def_loc
                          ) locations
                  in
                  Linol_lwt.return (Some locations)
    
    (* Document symbols *)
    method on_request_symbol (params : DocumentSymbolParams.t) =
      let uri = params.textDocument.uri in
      let symbols = Document_manager.get_document_symbols state uri in
      Linol_lwt.return (Some (`DocumentSymbol symbols : [ `DocumentSymbol of DocumentSymbol.t list | `SymbolInformation of SymbolInformation.t list ]))
    
    (* Completion *)
    method on_request_completion (params : CompletionParams.t) =
      let uri = params.textDocument.uri in
      let pos = params.position in
      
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
          Linol_lwt.return (Some result)
      | Some doc ->
          (* Analyze context to provide intelligent completions *)
          let lines = String.split_on_char '\n' doc.content in
          let current_line = 
            if pos.line < List.length lines then 
              List.nth lines pos.line 
            else "" 
          in
          let prefix = 
            if pos.character > 0 && pos.character <= String.length current_line then
              String.sub current_line 0 pos.character
            else current_line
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
                 let symbols = Lsp_utils.collect_symbols ast in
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
                 let symbols = Lsp_utils.collect_symbols ast in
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
                   let symbols = Lsp_utils.collect_symbols ast in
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
                ("ACCEPT", "Accept transaction");
                ("GOBACK", "Return from contract");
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
          Linol_lwt.return (Some result)
    
    
    (* Document formatting *)
    method on_request_formatting (params : DocumentFormattingParams.t) =
      let uri = params.textDocument.uri in
      Lsp_logger.log (Printf.sprintf "on_request_formatting called for %s" 
        (DocumentUri.to_path uri));
      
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
          let edit = Lsp_protocol.make_text_edit ~range:full_range ~newText:formatted in
          Linol_lwt.return (Some [edit])
  end