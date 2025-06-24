(** LSP protocol types and utilities for CABOL language server *)

open Lsp
open Lsp.Types

(** CABOL-specific capabilities *)
type cabol_server_capabilities = {
  standard_capabilities : ServerCapabilities.t;
  cabol_specific : Yojson.Safe.t option;
}

(** Create default server capabilities *)
let make_server_capabilities () =
  ServerCapabilities.create
    ~textDocumentSync:(`TextDocumentSyncOptions
        (TextDocumentSyncOptions.create
           ~openClose:true
           ~change:TextDocumentSyncKind.Incremental
           ~save:(`SaveOptions (SaveOptions.create ~includeText:false ()))
           ()))
    ~hoverProvider:(`Bool true)
    ~definitionProvider:(`Bool true)
    ~referencesProvider:(`Bool true)
    ~documentSymbolProvider:(`Bool true)
    ~completionProvider:(CompletionOptions.create
        ~triggerCharacters:[".";" ";"OF";"PERFORM";"MOVE";"COMPUTE"]
        ~resolveProvider:false
        ())
    ~documentHighlightProvider:(`Bool true)
    ~documentFormattingProvider:(`Bool true)
    ~renameProvider:(`Bool true)
    ~diagnosticProvider:(`DiagnosticOptions
        (DiagnosticOptions.create
           ~interFileDependencies:false
           ~workspaceDiagnostics:false
           ()))
    ()

(** Convert CABOL AST location to LSP range *)
let ast_loc_to_range (loc : Cabol_common.Ast.loc) : Range.t =
  let start_pos = Position.create
    ~line:(loc.line_start - 1)  (* LSP is 0-based, AST is 1-based *)
    ~character:(loc.col_start - 1)
  in
  let end_pos = Position.create
    ~line:(loc.line_end - 1)
    ~character:(loc.col_end - 1)
  in
  Range.create ~start:start_pos ~end:end_pos

(** Convert parser error to LSP diagnostic *)
let parse_error_to_diagnostic (err : Cabol_parser.Parse.parse_error) : Diagnostic.t =
  let range = Range.create
    ~start:(Position.create ~line:(err.line - 1) ~character:(err.column - 1))
    ~end:(Position.create ~line:(err.line - 1) ~character:err.column)
  in
  Diagnostic.create
    ~range
    ~severity:DiagnosticSeverity.Error
    ~source:"cabol"
    ~message:err.message
    ()

(** Convert CPS transformation error to diagnostic *)
let cps_error_to_diagnostic ~loc (err : Cabol_cps.Transform_error.t) : Diagnostic.t =
  let range = ast_loc_to_range loc in
  let message = Cabol_cps.Transform_error.to_string err in
  Diagnostic.create
    ~range
    ~severity:DiagnosticSeverity.Error
    ~source:"cabol-cps"
    ~message
    ()

(** Document symbol information *)
let make_document_symbol ~name ~kind ~range ~selection_range ~children =
  DocumentSymbol.create
    ~name
    ~kind
    ~range
    ~selectionRange:selection_range
    ~children
    ()

(** Symbol kinds for CABOL elements *)
let symbol_kind_of_data_entry = function
  | Cabol_common.Ast.DataDescription _ -> SymbolKind.Variable
  | Cabol_common.Ast.ConditionName _ -> SymbolKind.Boolean

let symbol_kind_paragraph = SymbolKind.Function
let symbol_kind_division = SymbolKind.Namespace

(** Hover information *)
let make_hover ~contents ~range =
  Hover.create
    ~contents:(`MarkupContent (MarkupContent.create ~kind:MarkupKind.Markdown ~value:contents))
    ~range
    ()

(** Completion item for CABOL *)
let make_completion_item ~label ~kind ~detail ~documentation =
  CompletionItem.create
    ~label
    ~kind
    ~detail
    ~documentation:(`MarkupContent (MarkupContent.create ~kind:MarkupKind.Markdown ~value:documentation))
    ()

(** Location for go-to-definition *)
let make_location ~uri ~range =
  Location.create ~uri ~range

(** Text edit for formatting/rename *)
let make_text_edit ~range ~newText =
  TextEdit.create ~range ~newText

(** Workspace edit for rename *)
let make_workspace_edit ~changes =
  WorkspaceEdit.create ~changes ()

(** Document highlight *)
let make_document_highlight ~range ~kind =
  DocumentHighlight.create ~range ~kind ()

(** Initialize error response *)
let make_error_response ~id ~code ~message =
  let error = ResponseError.create ~code ~message () in
  `ResponseError error

(** Success response *)
let make_success_response ~id ~result =
  `Response result