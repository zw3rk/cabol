(** Enhanced UPLC pretty printer with comprehensive span-based source mapping
    
    This module provides the most accurate source mapping by:
    - Tracking all expressions including constants from MOVE statements
    - Mapping GOBACK RETURNING statements
    - Assigning colors to all spans (including no-loc)
    - Properly resetting colors between spans
*)

open Uplc_ast

(** Pretty-print UPLC term with enhanced span-based source mapping *)
val pp_term_enhanced : 
  loc_map:(string * Cabol_common.Ast.loc) list -> 
  term -> 
  string * Position_tracker.mapping list