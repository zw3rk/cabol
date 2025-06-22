(** Add location information to CPS terms *)

open Cabol_common

(** Location map from identifiers to source locations *)
type loc_map = (string * Ast.loc) list

(** Build location map from AST *)
val build_loc_map : Ast.program -> loc_map

(** Add locations to a CPS program using the location map *)
val add_locations : loc_map -> Cps_ast.program -> Cps_loc_ast.program