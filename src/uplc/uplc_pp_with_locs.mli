(** UPLC pretty printer with location tracking *)

open Cabol_common

(** Pretty print a UPLC term while tracking positions *)
val pp_term_with_locs : 
  loc_map:(string * Ast.loc) list ->
  Uplc_ast.term -> 
  string * Position_tracker.mapping list