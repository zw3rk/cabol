(** Complete UPLC pretty printer with all source mapping features
    
    Provides:
    - Full COMPUTE expression mapping
    - Reset context tracking
    - Complete source map generation
*)

open Uplc_ast

(** Pretty-print with complete source mapping *)
val pp_term_complete : 
  loc_map:(string * Cabol_common.Ast.loc) list -> 
  term -> 
  string * Position_tracker.mapping list