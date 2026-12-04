(** Enhanced location tracking for accurate source mapping
    
    This module improves on add_locations.ml by:
    - Tracking COMPUTE statements as whole expressions
    - Mapping arithmetic operators to their exact source positions
    - Properly distinguishing GOBACK RETURNING references
*)

open Cabol_common

type loc_map = (string * Ast.loc) list

val cps_binding_locations : Cps_ast.term -> loc_map
(** Snapshot located CPS bindings in traversal order. Raw bindings have no
    fact. Each name uses its first binding's nearest enclosing location.
    Call after optimization when describing a compiled program. Occurrence
    locations travel on CPS/UPLC nodes, not in a name-ordered use queue. *)

(** Build comprehensive location map from program *)
val build_enhanced_loc_map : Ast.program -> loc_map

(** Same as [build_enhanced_loc_map] but split into two halves:
    declarations (program / data divisions) and use-sites
    (procedure-division references). Lets the source-map layer
    distinguish which kind of loc was returned for a given name
    and prefer use-site over declaration. *)
val build_split_loc_map : Ast.program -> loc_map * loc_map

(** Special markers for different contexts *)
val compute_expr_marker : string -> string
val goback_return_marker : string -> string
