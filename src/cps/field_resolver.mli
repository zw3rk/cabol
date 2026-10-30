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

(** Resolve the positional field chain for a hierarchical field result.
    Explicit [FIELD-INDEX] positions take precedence over declaration order. *)
val position_chain_for_result :
  (string * loc * data_entry node list) list ->
  string list ->
  resolution_result ->
  int list option

(** DEF-B-12: true when [record] names a top-level LINKAGE record. *)
val base_record_exists :
  (string * loc * data_entry node list) list ->
  string list ->
  string ->
  bool

(** Does any LINKAGE item, at any depth, carry this name? *)
val linkage_name_exists :
  (string * loc * data_entry node list) list ->
  string list ->
  string ->
  bool

(** Is [qualifiers] (nearest first, as COBOL writes them) an in-order
    subsequence of [ancestors] (outermost first)? Any ancestor may
    qualify a descendant and levels may be skipped. Shared by the CBL-77
    candidacy (WORKING-STORAGE and LINKAGE) and the qualified fallback
    so the check and the lowering use one COBOL rule. *)
val qualifiers_match : ancestors:string list -> string list -> bool

(** Every declaration of [field_name] in the LINKAGE records, in source
    order, with its ancestor names (outermost first, the 01 record
    included) and the path from the record's children. A record can be
    an exploded root (a script-info child lifted to a record of its
    own): its ancestors in the declared tree sit above it, in the 01
    record that nests it. Shared by the qualified fallback and the
    CBL-62 check so both classify the same declaration. *)
val linkage_declarations :
  (string * loc * data_entry node list) list ->
  string list ->
  string ->
  (string * string list * string list) list

(** Resolve a qualified field (e.g., "TX-FEE OF TX-INFO OF SCRIPT-CTX").
    The exact chain from a 01 record resolves first; otherwise the
    qualifiers may name any ancestors of one declaration of the field,
    in order, skipping levels (COBOL qualification), and the result is
    the path the bare name resolves to. [None] when no declaration of
    the field has the given ancestors (DEF-B-12). *)
val resolve_qualified_field :
  (string * loc * data_entry node list) list ->
  string list ->
  string ->
  string list ->
  resolution_result option

(** Info about a field that is a direct child of an OCCURS group *)
type occurs_parent_info = {
  group_result : resolution_result;  (** Resolution to the OCCURS group *)
  sub_field_position : int;          (** Leaf's 0-based position within group *)
}

(** Find if a field is a direct child of an OCCURS group.
    Returns the group resolution and child's 0-based position within the group. *)
val find_occurs_parent :
  (string * loc * data_entry node list) list ->
  string list ->
  string ->
  occurs_parent_info option

(** Convert old-style flat field info to be used with hierarchical resolver *)
val flatten_linkage_fields :
  (string * loc * data_entry node list) list ->
  (string * (string * int) list) list
