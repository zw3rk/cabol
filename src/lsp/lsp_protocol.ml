(* LSP Protocol helpers and type conversions *)

open Lsp.Types

(* CABOL-specific server capabilities *)
type cabol_server_capabilities = {
  standard_capabilities : ServerCapabilities.t;
  cabol_specific : Yojson.Safe.t option;
}

(* Convert CABOL AST location to LSP range *)
let range_of_loc (loc : Cabol_common.Ast.loc) : Range.t =
  (* CABOL uses 1-based lines but 0-based columns *)
  let start_pos = Position.create ~line:(loc.line_start - 1) ~character:loc.col_start in
  let end_pos = Position.create ~line:(loc.line_end - 1) ~character:loc.col_end in
  Range.create ~start:start_pos ~end_:end_pos

(* Alias for interface compatibility *)
let ast_loc_to_range = range_of_loc

(* Convert CABOL parser error to LSP diagnostic *)
let diagnostic_of_error (error : string) (loc : Cabol_common.Ast.loc) : Diagnostic.t =
  let range = range_of_loc loc in
  let severity = DiagnosticSeverity.Error in
  Diagnostic.create ()
    ~range
    ~severity
    ~source:"cabol"
    ~message:error

(* Convert CPS error to diagnostic *)
let cps_error_to_diagnostic ~loc _error =
  diagnostic_of_error "CPS transformation error" loc

(* Create a location from a CABOL location *)
let _location_of_loc (uri : DocumentUri.t) (loc : Cabol_common.Ast.loc) : Location.t =
  let range = range_of_loc loc in
  Location.create ~uri ~range

(* Convert position to line/column (1-based) for CABOL *)
let _position_to_line_col (pos : Position.t) : int * int =
  (pos.line + 1, pos.character + 1)

(* Symbol kind mapping for CABOL constructs *)
let _symbol_kind_of_ast_node = function
  | `Division -> SymbolKind.Module
  | `Section -> SymbolKind.Namespace
  | `Paragraph -> SymbolKind.Function
  | `DataItem -> SymbolKind.Variable
  | `Condition -> SymbolKind.Boolean
  | `Contract -> SymbolKind.Class
  | _ -> SymbolKind.Object

(* Symbol kind for data entry - stub *)
let symbol_kind_of_data_entry _entry = SymbolKind.Variable

(* Predefined symbol kinds *)
let symbol_kind_paragraph = SymbolKind.Function
let symbol_kind_division = SymbolKind.Module

(* Completion item kind for CABOL *)
let _completion_kind_of_item = function
  | `Keyword -> CompletionItemKind.Keyword
  | `Variable -> CompletionItemKind.Variable
  | `Paragraph -> CompletionItemKind.Function
  | `Snippet -> CompletionItemKind.Snippet
  | _ -> CompletionItemKind.Text

(* Create a text edit *)
let _text_edit_of_range_and_text (range : Range.t) (text : string) : TextEdit.t =
  TextEdit.create ~range ~newText:text

(* Create markup content for hover *)
let markup_content_of_string ?(kind = MarkupKind.Markdown) (content : string) : MarkupContent.t =
  MarkupContent.create ~kind ~value:content

(* Create default server capabilities *)
let make_server_capabilities () : ServerCapabilities.t =
  let sync_options = TextDocumentSyncOptions.create ~openClose:true ~change:Full ~save:(`SaveOptions (SaveOptions.create ~includeText:false ())) () in
  ServerCapabilities.create
    ~textDocumentSync:(`TextDocumentSyncOptions sync_options)
    ~hoverProvider:(`Bool true)
    ~completionProvider:(CompletionOptions.create ~triggerCharacters:[".";"O";"o"] ())
    ~definitionProvider:(`Bool true)
    ~referencesProvider:(`Bool true)
    ~documentSymbolProvider:(`Bool true)
    ~documentFormattingProvider:(`Bool true)
    ()

(* Create document symbol *)
let make_document_symbol ~name ~kind ~range ~selection_range ~children =
  DocumentSymbol.create ~name ~kind ~range ~selectionRange:selection_range ~children ()

(* Create hover *)
let make_hover ~contents ~range =
  let markup = markup_content_of_string contents in
  Hover.create ~contents:(`MarkupContent markup) ~range ()

(* Create completion item *)
let make_completion_item ~label ~kind ~detail ~documentation =
  CompletionItem.create
    ~label
    ~kind
    ~detail
    ~documentation:(`String documentation)
    ()

(* Create location *)
let make_location ~uri ~range =
  Location.create ~uri ~range

(* Create text edit *)
let make_text_edit ~range ~newText =
  TextEdit.create ~range ~newText

(* Create workspace edit *)
let make_workspace_edit ~changes =
  (* [WorkspaceEdit.create] accepts either [~changes] (a (uri, edits)
     list — the classic shape) or [~documentChanges] (the typed
     shape with TextDocumentEdit values + version anchors). The
     callers we serve today only need the classic shape; if a future
     caller needs version anchoring it should call WorkspaceEdit.create
     directly. *)
  WorkspaceEdit.create ~changes ()

(* Create document highlight *)
let make_document_highlight ~range ~kind =
  DocumentHighlight.create ~range ~kind ()

(* Create error response *)
let make_error_response ~id:_ ~code ~message =
  let error = Jsonrpc.Response.Error.make ~code ~message () in
  `ResponseError error

(* Create success response *)
let make_success_response ~id:_ ~result =
  `Response result