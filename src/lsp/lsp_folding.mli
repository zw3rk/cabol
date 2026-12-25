(* CABOL LSP Folding Range Support *)

open Lsp.Types

(* Get folding ranges for a CABOL document *)
val get_folding_ranges : string -> FoldingRange.t list
(** [L22] Folding ranges from an already-parsed AST — the primary entry
    when the caller holds the document AST (avoids re-parsing). *)
val get_folding_ranges_ast : Cabol_common.Ast.program -> FoldingRange.t list
(** Legacy byte-column form; prefer the content-aware forms below so
    start/end characters are UTF-16 code units. *)
val folding_range_of_location : Cabol_common.Ast.loc -> FoldingRange.t
val folding_range_of_location_in_content :
  string -> Cabol_common.Ast.loc -> FoldingRange.t
val extract_folding_ranges : Cabol_common.Ast.program -> FoldingRange.t list
val extract_folding_ranges_in_content :
  string -> Cabol_common.Ast.program -> FoldingRange.t list
val get_folding_ranges_ast_in_content :
  string -> Cabol_common.Ast.program -> FoldingRange.t list
