(** Span-based UPLC pretty printer with hierarchical source mapping
    
    This module replaces the token-based approach with a hierarchical
    span-based system that provides more accurate source mappings.
*)

open Uplc_ast

(** Pretty-print UPLC term with span-based source mapping *)
val pp_term_span_based : 
  loc_map:(string * Cabol_common.Ast.loc) list -> 
  term -> 
  string * Position_tracker.mapping list