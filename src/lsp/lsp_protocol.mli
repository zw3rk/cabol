(* LSP Protocol helpers and type conversions (M18: live surface only) *)

open Lsp.Types

(** Convert CABOL AST location to LSP range *)
val ast_loc_to_range : Cabol_common.Ast.loc -> Range.t

(** Convert CABOL AST location to LSP range (primary name) *)
val range_of_loc : Cabol_common.Ast.loc -> Range.t
