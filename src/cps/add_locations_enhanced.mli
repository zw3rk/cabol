(** Enhanced location tracking for accurate source mapping
    
    This module improves on add_locations.ml by:
    - Tracking COMPUTE statements as whole expressions
    - Mapping arithmetic operators to their exact source positions
    - Properly distinguishing GOBACK RETURNING references
*)

open Cabol_common

type loc_map = (string * Ast.loc) list

(** Build comprehensive location map from program *)
val build_enhanced_loc_map : Ast.program -> loc_map

(** Special markers for different contexts *)
val compute_expr_marker : string -> string
val goback_return_marker : string -> string