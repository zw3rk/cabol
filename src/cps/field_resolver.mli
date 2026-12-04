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

(** One step of the descent from an OCCURS-group element to a nested leaf. *)
type occurs_descent_step =
  | Field of int
      (** Select the subordinate at this 0-based Constr position. *)
  | Table of string
      (** Index into a nested static OCCURS group (name). *)

(** Descent from an OCCURS-group element to a nested leaf. *)
type occurs_parent_info = {
  group_result : resolution_result;
      (** Resolution to the outermost static OCCURS group strictly
          above the leaf. *)
  sub_field_position : int;
      (** Leaf's raw 0-based position within its direct parent group. *)
  steps : occurs_descent_step list;
      (** From the group element to the leaf: [Field] selects walk one
          Constr level; each [Table] consumes one more subscript. *)
}

(** How a subscripted read resolves against the OCCURS structure. *)
type occurs_resolution =
  | No_occurs_above
      (** No static OCCURS group strictly above the read name: the
          legacy flat path applies. *)
  | Supported of occurs_parent_info
  | Unsupported of string
      (** A static OCCURS group sits above the leaf but the descent is
          not supportable. Carries the CBL-82 diagnostic body. *)

(** Descent from the outermost static OCCURS group above [field_name]
    to its first same-named leaf occurrence. For a leaf directly under
    a single static OCCURS group the answer is the group, raw position
    and single [Field] step the old direct-child search returned. *)
val find_occurs_descent :
  (string * loc * data_entry node list) list ->
  string list ->
  string ->
  occurs_resolution

(** Descent from the outermost static OCCURS group above the
    qualifier-selected declaration of [field_name] to that leaf.
    [qualifiers] (nearest first, as COBOL writes them; empty selects
    the first same-named occurrence, as [find_occurs_descent]) must
    match the occurrence's ancestor chain (see [qualifiers_match]);
    non-matching same-named occurrences are skipped. A qualified read
    whose declaration is a flat leaf resolves to [No_occurs_above],
    keeping the legacy lowering. *)
val find_occurs_descent_qualified :
  (string * loc * data_entry node list) list ->
  string list ->
  string ->
  string list ->
  occurs_resolution

(** Convert old-style flat field info to be used with hierarchical resolver *)
val flatten_linkage_fields :
  (string * loc * data_entry node list) list ->
  (string * (string * int) list) list
