(** UPLC AST with source location annotations *)

open Cabol_common

(** UPLC term with location *)
type term = term_desc Source_map.with_loc
and term_desc = Uplc_ast.term

(** Create a located UPLC term *)
val mk_loc : ?source:Source_map.source_info -> Uplc_ast.term -> term

(** Strip locations from a term *)
val strip_locs : term -> Uplc_ast.term

(** Collect all source mappings from a located term *)
val collect_mappings : term -> Source_map.mapping list