(** Field position analysis for CABOL programs *)

(** Field path representing hierarchical structure *)
type field_path = string list

(** Field entry with full path and position *)
type field_entry = {
  path: field_path;        (* Full path from root, e.g., ["TX-INFO"; "TX-VALID-RANGE"; "VALID-FROM"] *)
  name: string;            (* Just the field name, e.g., "VALID-FROM" *)
  position: int;           (* Position within parent structure *)
  level: int;              (* COBOL level number *)
}

type field_info = {
  (* Map from record name to its hierarchical field structure *)
  linkage_fields : (string * field_entry list) list;
  (* Parameter names in order *)
  linkage_param_names : string list;
  (* Encoding for each variable — determines field access pattern in codegen *)
  var_encodings : (string * Cps_ast.value_encoding) list;
}
(** Field information for code generation *)

val empty_field_info : field_info
(** Empty field information *)

val collect_field_info : Cabol_common.Ast.program -> field_info
(** Collect field information from a CABOL AST program *)

val analyze_field_access : Cps_ast.term -> (string * field_path) list
(** Analyze a CPS program to determine which fields are accessed Returns a list
    of (record_name, field_path) pairs *)

val find_field_by_path : field_info -> string -> field_path -> field_entry option
(** Find a field entry by its hierarchical path *)

val get_field_position : field_info -> string -> field_path -> int option
(** Get field position from a hierarchical path *)

val get_field_position_chain : field_info -> string -> field_path -> int list option
(** Get position chain for multi-level hierarchical field access.
    Returns [group_pos; ...; leaf_pos] for chained UnConstrData destructuring. *)

val analyze_program : Cabol_common.Ast.program -> Cps_ast.program -> field_info
(** Analyze a CABOL program and CPS term to get field information This combines
    field collection from the AST with usage analysis from CPS *)

(** L11: single canonical level-to-number mapping (shared with
    redefines_utils, which aliases it). *)
val level_to_int : Cabol_common.Ast.level_number -> int
