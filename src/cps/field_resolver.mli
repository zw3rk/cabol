(** Hierarchical field resolution for CABOL programs *)

open Cabol_common.Ast
open Cps_ast

(** Field resolution result *)
type resolution_result = {
  param_name : string;      (* The parameter containing the field *)
  field_path : string list; (* Path to the field from the parameter *)
}

(** Find a field in linkage records with hierarchical support *)
val find_field_hierarchical : 
  (string * loc * data_entry node list) list -> 
  string list -> 
  string -> 
  resolution_result option

(** Build nested field access from a resolution result *)
val build_field_access_from_result : resolution_result -> term

(** Resolve a qualified field (e.g., "TX-FEE OF TX-INFO OF SCRIPT-CTX") *)
val resolve_qualified_field :
  (string * loc * data_entry node list) list ->
  string list ->
  string ->
  string list ->
  resolution_result option

(** Convert old-style flat field info to be used with hierarchical resolver *)
val flatten_linkage_fields :
  (string * loc * data_entry node list) list ->
  (string * (string * int) list) list