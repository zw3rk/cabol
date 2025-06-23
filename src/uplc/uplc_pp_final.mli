(** Final UPLC pretty printer with complete source mapping
    
    This module provides the most comprehensive source mapping:
    - COMPUTE expressions map to their source statements
    - GOBACK RETURNING maps correctly
    - Reset mappings between spans
    - Accurate operator location tracking
*)

open Uplc_ast

(** Pretty-print UPLC term with final source mapping *)
val pp_term_final : 
  loc_map:(string * Cabol_common.Ast.loc) list -> 
  term -> 
  string * Position_tracker.mapping list