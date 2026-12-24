(** Complete span-based source mapping with all features
    
    This module provides:
    - COMPUTE expression mapping
    - Reset mappings that indicate context
    - Proper encoding of all mappings in source map
*)

open Uplc_ast

(** Enhanced mapping with context information *)
type enhanced_mapping = Span_flatten_stack.mapping_entry

(** Generate UPLC with complete mappings.

    [synthetic_names] is the set of CPS-minted fresh names whose
    [loc_map] entries point at their USE site (populated via
    [Transform_utils.fresh_var_locs]). The printer uses this set
    to tag each [Var] / [Lambda] parameter span as either
    [LocUseSite] (synthetic name; loc is the using statement) or
    [LocDecl] (source-level name; loc is the declaration line).

    A [TLocated] variable occurrence supplies a use location only when the
    name is absent from [use_locs]. Thus an explicit declaration in [loc_map]
    can coexist with derived occurrence locations, while an explicit use
    queue remains authoritative.

    When [pretty=true], the emitted UPLC has newlines + 2-space indentation
    inserted at lambda boundaries and around Lambda-headed applications.
    Default is [false] so existing callers keep single-line output.

    The propagation pass in [Span_tree_enhanced] then prefers a
    [LocUseSite] sibling over a [LocDecl] parent — promoting the
    most precise loc up the tree instead of pinning every reference
    to its declaration. *)
val generate_complete :
  ?pretty:bool ->
  ?use_locs:(string * Cabol_common.Ast.loc) list ->
  loc_map:(string * Cabol_common.Ast.loc) list ->
  synthetic_names:(string, unit) Hashtbl.t ->
  term ->
  string * enhanced_mapping list

(** Serialize a UPLC constant to text format (list/pair elements are
    bare payloads, mirroring [Uplc_pp]). *)
val string_of_constant : constant -> string

(** Convert enhanced mappings to source map format *)
val enhanced_to_source_map : 
  enhanced_mapping list -> 
  Position_tracker.mapping list
