(** Unified 7-language dispatch seam for the LSP server.

    CABOL keeps its dedicated implementation (AST, validator chain,
    [Diagnostics], [Compile_helper.compile_to_uplc]'s CABOL path) —
    this module never re-implements it. The sibling frontends
    (PasCard, AdaBasic, CardaLog, Karda, CardaQL, uplC) are exposed through the
    shared surface below: live diagnostics, in-memory UPLC +
    Source Map V3 compilation (via each frontend's route to the
    shared [Cardano_ir.program] and [Cardano_ir_lower.compile]),
    hover, document/workspace symbols, go-to-definition,
    references, completion, semantic tokens and folding ranges.

    All positions returned are LSP positions (0-based line and
    character). Column-base differences between frontends are
    normalised here: PasCard and AdaBasic locations are 1-based in
    both line and column; CardaLog, Karda, CardaQL and uplC locations are
    1-based in line and 0-based in column. *)

open Lsp.Types

include module type of Frontend_kind

(** Dispatch by file name/extension (CABOL fallback). *)
val frontend_of_filename : string -> frontend

(** Dispatch by LSP [languageId]. *)
val frontend_of_language_id : string -> frontend option

(** A documented name extracted from a sibling source. *)
type symbol = {
  name : string;
  kind : SymbolKind.t;
  (** Human-readable kind for hover text, e.g. ["function"]. *)
  kind_text : string;
  (** Extra hover detail (signature / declaration prose). *)
  detail : string;
  (** Full declaration range (0-based LSP). *)
  range : Range.t;
  (** The name token's own range (0-based LSP). *)
  selection_range : Range.t;
  (** Name of the enclosing declaration, for outline nesting. *)
  parent : string option;
}

(** Keyword table [(word, documentation)] used for hover/completion. *)
val keywords : frontend -> (string * string) list

(** Plutus V3 builtin/intrinsic table for the language. *)
val builtins : frontend -> (string * string) list

(** The word at a 0-based [(line, character)] position, using the
    frontend's identifier characters (Karda dotted paths included).
    [None] outside a word. Never raises. *)
val word_at :
  frontend -> content:string -> line:int -> character:int -> string option

(** Parse-only symbol extraction. Empty on parse failure (partial
    edits must never crash the server). CABOL: always empty — the
    CABOL path uses [Lsp_utils] instead. *)
val extract_symbols : frontend -> filename:string -> string -> symbol list

(** Nested outline symbols built from [extract_symbols]. *)
val document_symbols :
  frontend -> filename:string -> string -> DocumentSymbol.t list

(** Flat [workspace/symbol] entries for one source file. *)
val workspace_symbols_of_source :
  frontend -> filename:string -> string -> SymbolInformation.t list

(** [Lsp_types.symbol_info] table entries (definition + references)
    for the shared symbol-table lookups in [Lsp_state]. Sibling
    server handlers prefer the [~_at] functions above; this keeps
    the generic table populated for cross-feature consistency. *)
val symbol_infos :
  frontend -> filename:string -> string -> Lsp_types.symbol_info list

(** Live diagnostics: parse + semantic/typecheck + lowering stage.
    Never raises; a frontend crash becomes one diagnostic at 1:1. *)
val diagnostics : frontend -> filename:string -> string -> Diagnostic.t list

(** Backend-to-LSP diagnostic conversion: preserves [notes]/[help]
    in the message and [related] spans as [relatedInformation];
    stored 0-based columns pass through clamped (Wave P0). *)
val diag_of_backend :
  frontend -> Cabol_backend.Diagnostic.t -> Diagnostic.t

(** [diagnostics] plus parse-only symbols, in one call. *)
val analyze :
  frontend -> filename:string -> string -> Diagnostic.t list * symbol list

(** Hover markdown for the word at the position, or [None].
    Covers declared symbols, Plutus V3 builtins and keywords. *)
val hover_at :
  frontend ->
  filename:string ->
  content:string ->
  line:int ->
  character:int ->
  string option

(** Go-to-definition for the word at the position. For CardaLog
    variables this is clause-local (first binding occurrence in the
    clause containing the position). *)
val definition_at :
  frontend ->
  filename:string ->
  content:string ->
  line:int ->
  character:int ->
  Location.t option

(** All word occurrences of the name at the position. *)
val references_at :
  frontend ->
  filename:string ->
  content:string ->
  line:int ->
  character:int ->
  Location.t list

(** Completion items for the document: keywords, Plutus V3 builtins
    and declared document symbols. *)
val completions :
  frontend -> filename:string -> string -> CompletionItem.t list

(** Semantic tokens encoded against [Lsp_semantic_tokens.legend]
    (extended tail: keyword/string/number/comment). *)
val semantic_tokens :
  frontend -> filename:string -> string -> SemanticTokens.t

(** Folding ranges from AST spans plus block-comment blocks. *)
val folding_ranges :
  frontend -> filename:string -> string -> FoldingRange.t list

(** Lower source to the shared IR (no backend run). CABOL is not
    supported here — [Compile_helper] owns the CABOL route. *)
val to_ir_program :
  frontend ->
  filename:string ->
  string ->
  (Cabol_backend.Cardano_ir.program, Cabol_backend.Diagnostic.t list) result

(** True when a sibling source claims a MIDNIGHT-ZKIR-V1 target
    through any of its family's Midnight selectors (bounded-vector,
    MapPrivacy composition, Map, Privacy, Checked). [Cabol] is
    [false] here — the CABOL route is owned by [Compile_helper] and
    [Diagnostics]. Never raises. *)
val claims_midnight : frontend -> filename:string -> string -> bool

(** Admit and prepare a sibling Midnight source through its own
    checker and the shared [Cabol_midnight.Product_service], in the
    same dispatch order as [<lang> midnight]. A source claiming no
    Midnight target yields one [MIDNIGHT-PRODUCT-INPUT] diagnostic;
    a claimed-but-invalid source yields its family's located
    diagnostics. [Cabol] yields one [LSP-FRONTEND] diagnostic. *)
val prepare_midnight :
  frontend ->
  filename:string ->
  string ->
  (Cabol_midnight.Product_service.prepared,
   Cabol_midnight.Checked_input.diagnostic list)
  result

(** Code-lens command/title for a sibling document:
    [cabol.compileToMidnight] / ["$(zap) Show generated Midnight"]
    when the source claims Midnight, the UPLC pair otherwise. *)
val code_lens_command : frontend -> filename:string -> string -> string
val code_lens_title : frontend -> filename:string -> string -> string

(** Compile in-memory at O1 with source maps: textual UPLC plus the
    Source Map V3 JSON, through the same
    [Cardano_ir_lower.compile] path the sibling CLIs use. *)
val compile_to_uplc :
  frontend ->
  filename:string ->
  string ->
  (string * string, Cabol_backend.Diagnostic.t list) result
