(* LSP Protocol helpers and type conversions *)

open Lsp.Types

(* Convert CABOL AST location to LSP range *)
let range_of_loc (loc : Cabol_common.Ast.loc) : Range.t =
  let start_pos = Position.create ~line:(loc.start_line - 1) ~character:(loc.start_col - 1) in
  let end_pos = Position.create ~line:(loc.end_line - 1) ~character:(loc.end_col - 1) in
  Range.create ~start:start_pos ~end:end_pos

(* Convert CABOL parser error to LSP diagnostic *)
let diagnostic_of_error (error : string) (loc : Cabol_common.Ast.loc) : Diagnostic.t =
  let range = range_of_loc loc in
  let severity = DiagnosticSeverity.Error in
  Diagnostic.create ()
    ~range
    ~severity
    ~source:"cabol"
    ~message:error

(* Create a location from a CABOL location *)
let location_of_loc (uri : DocumentUri.t) (loc : Cabol_common.Ast.loc) : Location.t =
  let range = range_of_loc loc in
  Location.create ~uri ~range

(* Convert position to line/column (1-based) for CABOL *)
let position_to_line_col (pos : Position.t) : int * int =
  (pos.line + 1, pos.character + 1)

(* Symbol kind mapping for CABOL constructs *)
let symbol_kind_of_ast_node = function
  | `Division -> SymbolKind.Module
  | `Section -> SymbolKind.Namespace
  | `Paragraph -> SymbolKind.Function
  | `DataItem -> SymbolKind.Variable
  | `Condition -> SymbolKind.Boolean
  | `Contract -> SymbolKind.Class
  | _ -> SymbolKind.Object

(* Completion item kind for CABOL *)
let completion_kind_of_item = function
  | `Keyword -> CompletionItemKind.Keyword
  | `Variable -> CompletionItemKind.Variable
  | `Paragraph -> CompletionItemKind.Function
  | `Snippet -> CompletionItemKind.Snippet
  | _ -> CompletionItemKind.Text

(* Create a text edit *)
let text_edit_of_range_and_text (range : Range.t) (text : string) : TextEdit.t =
  TextEdit.create ~range ~newText:text

(* Create markup content for hover *)
let markup_content_of_string ?(kind = MarkupKind.Markdown) (content : string) : MarkupContent.t =
  MarkupContent.create ~kind ~value:content