(** Explicit compatibility interface for {!module:Transform_expr}. *)

module Error = Transform_error
module Utils = Transform_utils
val fresh_var : string -> Cps_ast.var
val fresh_cont : string -> Cps_ast.cont
val mk_var : Cps_ast.var -> Cps_ast.term
val mk_value : Cps_ast.value -> Cps_ast.term
val is_empty_literal_operand : Cabol_common.Ast.operand -> bool
val same_ident : string -> string -> bool
val bind_primop :
  Cps_ast.primop ->
  Cps_ast.term list ->
  Cps_ast.var -> Cps_ast.term -> Cps_ast.term
val select_from_cached_fields :
  Cps_ast.term -> int list -> Cps_ast.term
val cached_linkage_field_access :
  Transform_context.context ->
  Field_resolver.resolution_result -> Cps_ast.term option
val field_access_from_result :
  Transform_context.context ->
  Field_resolver.resolution_result -> Cps_ast.term
type occurs_shape = OccursList | OccursMap | OccursMap2
val classify_occurs_group :
  Transform_context.context -> string -> occurs_shape

(** [generate_numeric_extraction base total_len offset length] extracts
    the left-anchored digit window [offset, offset+length) of a
    total_len-digit numeric base (DEF-B-03). *)
val generate_numeric_extraction :
  Cps_ast.term -> int -> int -> int -> Cps_ast.term

(** True when the identifier is registered as a REDEFINES of a base. *)
val is_redefines_field : Transform_context.context -> string -> bool

(** DEF-B-03: write path for numeric REDEFINES — splice [value_term]
    into the base field's digits; [None] when the target is not a
    REDEFINES field. *)
val redefines_splice_write :
  Transform_context.context ->
  string -> Cps_ast.term -> Cps_ast.term option
val find_pic :
  Transform_context.context ->
  string -> Cabol_common.Ast.picture_string option

(** Shared array-element unwrap decision (DEBT-CBL-DATA-ARRAY-
    BUILTIN-ARGS R3): [Some primop] exactly when [op] is an OCCURS
    element read, [None] otherwise. *)
val array_elem_unwrap_primop :
  Transform_context.context ->
  Cabol_common.Ast.operand -> Cps_ast.primop option

(** Wrap-side sibling of the item above (DEBT-CBL-DATA-ARRAY-
    REMAINDER G3): [Some primop] exactly when [op] is an OCCURS
    element, the [PIData]/[PBData] constructor for the array's
    declared PIC. *)
val array_elem_wrap_primop :
  Transform_context.context ->
  Cabol_common.Ast.operand -> Cps_ast.primop option
val find_data_desc :
  Transform_context.context ->
  string -> Cabol_common.Ast.data_description option
val find_datum_description :
  (Cabol_common.Ast.identifier * Cabol_common.Ast.loc
   * Cabol_common.Ast.data_entry Cabol_common.Ast.node list) list ->
  string -> Cabol_common.Ast.data_description option
val transform_identifier :
  Transform_context.context ->
  Cabol_common.Ast.identifier -> Cps_ast.term
val transform_operand :
  Transform_context.context ->
  Cabol_common.Ast.operand -> Cps_ast.term
val transform_arith_op :
  Cabol_common.Ast.arithmetic_op -> Cps_ast.primop
val is_linkage_field_expr :
  Transform_context.context ->
  Cabol_common.Ast.arithmetic_expr Cabol_common.Ast.node -> bool
val is_bytestring_expr :
  Transform_context.context ->
  Cabol_common.Ast.arithmetic_expr Cabol_common.Ast.node -> bool
val is_txoutref_data_expr :
  Transform_context.context ->
  Cabol_common.Ast.arithmetic_expr Cabol_common.Ast.node -> bool
val maybe_unwrap_int :
  bool ->
  Cps_ast.var ->
  (Cps_ast.var -> Cps_ast.term) -> Cps_ast.term
val maybe_unwrap_bs :
  bool ->
  Cps_ast.var ->
  (Cps_ast.var -> Cps_ast.term) -> Cps_ast.term
val lift_operand_to_data :
  Transform_context.context ->
  Cabol_common.Ast.operand -> Cps_ast.term
val transform_arith_expr :
  Transform_context.context ->
  Cabol_common.Ast.arithmetic_expr Cabol_common.Ast.node ->
  Cps_ast.term
val cond_contains_walker :
  Transform_context.context ->
  Cabol_common.Ast.identifier ->
  Cps_ast.term -> Cps_ast.term
val transform_condition :
  Transform_context.context ->
  Cabol_common.Ast.condition Cabol_common.Ast.node -> Cps_ast.term
