(* CABOL LSP Folding Range Support *)

open Lsp.Types

(* Get folding ranges for a CABOL document *)
val get_folding_ranges : string -> FoldingRange.t list