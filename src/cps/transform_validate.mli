(** Explicit compatibility interface for {!module:Transform_validate}. *)

module Utils = Transform_utils
module Error = Transform_error
val fresh_var : string -> Cps_ast.var
val fresh_cont : string -> Cps_ast.cont
val mk_var : Cps_ast.var -> Cps_ast.term
val mk_value : Cps_ast.value -> Cps_ast.term
val bind_primop :
  ?prefix:string ->
  Cps_ast.primop ->
  Cps_ast.term list ->
  Cps_ast.var -> Cps_ast.term -> Cps_ast.term
val access_field_at :
  Cps_ast.var ->
  int ->
  Cps_ast.var -> Cps_ast.term -> Cps_ast.term
val find_txinfo_var : Transform_context.context -> string
val unpack_constr_fields :
  Cps_ast.var ->
  Cps_ast.var -> Cps_ast.term -> Cps_ast.term
val extract_txinfo_field :
  Transform_context.context ->
  Cps_ast.var ->
  int ->
  Cps_ast.var -> Cps_ast.term -> Cps_ast.term
val find_field_index :
  ('a * 'b * Cabol_common.Ast.data_entry Cabol_common.Ast.node list) list ->
  string -> int option
val with_iter_list :
  Transform_context.context ->
  Cabol_common.Ast.identifier ->
  (Cps_ast.var -> Cps_ast.term) -> Cps_ast.term
val is_empty_literal_operand : Cabol_common.Ast.operand -> bool
val bound_effective_endpoint :
  ?closure_tag:string ->
  bound_fields:string ->
  prefix:string ->
  value_var:string ->
  dir:int -> (string -> Cps_ast.term) -> Cps_ast.term
val signatories_occurs_bound :
  ('a * 'b * Cabol_common.Ast.data_entry Cabol_common.Ast.node list) list ->
  Cabol_common.Ast.integer option
val bounded_list_contains :
  Cps_ast.term ->
  Cps_ast.var -> int -> Cps_ast.term
val transform_validate :
  Transform_context.context ->
  Cabol_common.Ast.validate_type -> Cps_ast.term

(** [validate_time_at_or_before_fence ctx bound_op] — lowering of the
    inclusive upper-bound fence [VALIDATE TIME-RANGE IS AT OR BEFORE
    <operand>] (desugared by the parser to the
    [validate-time-at-or-before] CALL-registry primitive). Accepts iff
    the tx validity range's effective inclusive upper endpoint is
    <= [bound_op]; a non-finite (NegInf / PosInf) upper bound fails
    closed via [TError] at the statement location. *)
val validate_time_at_or_before_fence :
  Transform_context.context ->
  Cabol_common.Ast.operand -> Cps_ast.term

(** [validate_time_at_or_after_fence ctx bound_op] — lowering of the
    inclusive lower-bound fence [VALIDATE TIME-RANGE ... IS AT OR
    AFTER <operand>] (desugared by the parser to the
    [validate-time-at-or-after] CALL-registry primitive, QR route
    landing 2026-10-03). Accepts iff the tx validity range's effective
    inclusive lower endpoint is >= [bound_op]; a non-finite
    (NegInf / PosInf) lower bound fails closed via [TError] at the
    statement location. *)
val validate_time_at_or_after_fence :
  Transform_context.context ->
  Cabol_common.Ast.operand -> Cps_ast.term
val lift_identifier_to_data :
  Transform_context.context ->
  Cabol_common.Ast.identifier ->
  Cps_ast.var -> Cps_ast.term -> Cps_ast.term
val output_script_hash_already_proven :
  Transform_context.context -> int -> string -> bool
val transform_assert :
  Transform_context.context ->
  Cabol_common.Ast.assert_type -> Cps_ast.term
val transform_inspect :
  Transform_context.context ->
  Cabol_common.Ast.identifier Cabol_common.Ast.node ->
  Cabol_common.Ast.identifier Cabol_common.Ast.node ->
  Cabol_common.Ast.inspect_for -> Cps_ast.term
val transform_inspect_replacing :
  Transform_context.context ->
  Cabol_common.Ast.identifier Cabol_common.Ast.node ->
  Cabol_common.Ast.inspect_replacing ->
  Cabol_common.Ast.operand ->
  Cabol_common.Ast.operand -> Cps_ast.term
