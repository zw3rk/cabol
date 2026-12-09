(** Explicit compatibility interface for {!module:Transform_v3_helpers}. *)

module Utils = Transform_utils
val fresh_var : string -> Cps_ast.var
val fresh_cont : string -> Cps_ast.cont
val bind_primop :
  ?prefix:string ->
  Cps_ast.primop ->
  Cps_ast.term list ->
  Cps_ast.var -> Cps_ast.term -> Cps_ast.term
val validate_exact_list :
  from_var:Cps_ast.var ->
  expected:int ->
  reject:string -> Cps_ast.term -> Cps_ast.term
val validate_exact_list_explicit :
  ?policy:Cabol_common.Check_policy.t ->
  ?force_explicit:bool ->
  from_var:Cps_ast.var ->
  expected:int ->
  reject:string -> Cps_ast.term -> Cps_ast.term
val validate_exact_list_with_fields_explicit :
  ?policy:Cabol_common.Check_policy.t ->
  ?force_explicit:bool ->
  from_var:Cps_ast.var ->
  expected:int ->
  fields:(int * Cps_ast.var) list ->
  reject:string -> Cps_ast.term -> Cps_ast.term
type data_kind = KConstr | KMap | KList | KInt | KBytes
val require_kind :
  ?policy:Cabol_common.Check_policy.t -> ?unwraps:bool -> ?skip:bool ->
  kind:data_kind -> reject:string -> Cps_ast.var -> Cps_ast.term -> Cps_ast.term
type interval_vars = {
  iv_lb_fields : Cps_ast.var;
  iv_ext_tag : Cps_ast.var;
  iv_ext_fields : Cps_ast.var;
  iv_clos_tag : Cps_ast.var;
}
val boundary_interval_vars : interval_vars
val expect_constr_exact :
  ?policy:Cabol_common.Check_policy.t ->
  ?fields_var:Cps_ast.var -> ?kind_proven:bool -> tag:int -> arity:int ->
  fields:(int * Cps_ast.var) list ->
  reject:string -> Cps_ast.var -> Cps_ast.term -> Cps_ast.term
val check_nested_field :
  ?policy:Cabol_common.Check_policy.t ->
  reject:string ->
  Cabol_common.Purpose_payload.field ->
  Cps_ast.var -> Cps_ast.term -> Cps_ast.term
val expect_bytes28 :
  ?policy:Cabol_common.Check_policy.t ->
  reject:string -> Cps_ast.var -> Cps_ast.term -> Cps_ast.term
val expect_key_hash_list :
  ?policy:Cabol_common.Check_policy.t ->
  ?list_var:Cps_ast.var -> reject:string -> Cps_ast.var -> Cps_ast.term ->
  Cps_ast.term
val expect_fixed_occurs :
  ?policy:Cabol_common.Check_policy.t ->
  ?list_var:Cps_ast.var -> n:int ->
  elem:(Cps_ast.var -> Cps_ast.term -> Cps_ast.term) ->
  reject:string -> Cps_ast.var -> Cps_ast.term -> Cps_ast.term
type elem_kind = EBytes | EInt
val elem_kind_of_decl :
  Cabol_common.Ast.picture_string option ->
  Cabol_common.Ast.declared_type option -> elem_kind
val linkage_chain_in_checked_scope :
  Transform_context.context ->
  outer:string -> Cabol_common.Ast.data_description list -> bool
val expect_interval_lower :
  ?policy:Cabol_common.Check_policy.t -> ?ledger_shape:bool ->
  ?vars:interval_vars -> reject:string -> Cps_ast.var -> Cps_ast.term -> Cps_ast.term
val check_declared :
  ?policy:Cabol_common.Check_policy.t -> ?ledger_shape:bool ->
  ?list_var:Cps_ast.var -> ?interval_vars:interval_vars ->
  Cabol_common.Ast.data_description -> reject:string -> Cps_ast.var ->
  Cps_ast.term -> Cps_ast.term
val bind_declared_fields :
  ?policy:Cabol_common.Check_policy.t -> ?ledger:bool ->
  from_var:Cps_ast.var -> expected:int ->
  fields:(int * Cps_ast.var) list -> reject:string ->
  Cps_ast.term -> Cps_ast.term
val project_fields_unchecked :
  from_var:Cps_ast.var -> expected:int ->
  fields:(int * Cps_ast.var) list ->
  Cps_ast.term -> Cps_ast.term
val validate_exact_typed :
  ?policy:Cabol_common.Check_policy.t -> ?ledger_shape:bool ->
  ?shape_on:bool ->
  ?var_for:(int -> Cabol_common.Ast.data_description -> Cps_ast.var) ->
  ?list_var_for:(int -> Cps_ast.var option) ->
  ?interval_vars_for:(int -> Cabol_common.Ast.data_description ->
                      interval_vars option) ->
  from_var:Cps_ast.var -> expected:int ->
  positioned:(int * Cabol_common.Ast.data_description) list ->
  reject:string ->
  reject_for:(Cabol_common.Ast.data_description -> string) ->
  Cps_ast.term -> Cps_ast.term
val validate_exact_list_with_fields :
  from_var:Cps_ast.var ->
  expected:int ->
  fields:(int * Cps_ast.var) list ->
  reject:string -> Cps_ast.term -> Cps_ast.term
val access_field_at :
  Cps_ast.var ->
  int ->
  Cps_ast.var -> Cps_ast.term -> Cps_ast.term
val find_txinfo_var : Transform_context.context -> string
val unpack_constr_fields :
  Cps_ast.var ->
  Cps_ast.var -> Cps_ast.term -> Cps_ast.term
val extract_txinfo_field :
  Cps_ast.var ->
  int ->
  Cps_ast.var -> Cps_ast.term -> Cps_ast.term
val txinfo_field_data_cache_var : int -> string
val txinfo_field_list_cache_var : int -> string
val cached_txinfo_field :
  Transform_context.context ->
  int -> Transform_context.txinfo_field_cache option
val cached_txinfo_list :
  Transform_context.context ->
  int -> Transform_context.txinfo_list_cache option
val txinfo_typed_children :
  Transform_context.context -> (int * Cabol_common.Ast.data_description) list
val check_txinfo_positions : Transform_context.context -> unit
val refuse_unsupported_occurs : Transform_context.context -> unit
val boundary_field_var : Transform_context.context -> int -> Cps_ast.var
val range_boundary : Transform_context.context -> bool
val sigs_boundary : Transform_context.context -> bool
val boundary_sig_list : Cps_ast.var
val with_signatory_list :
  Transform_context.context -> Cps_ast.var -> data_var:Cps_ast.var ->
  list_var:Cps_ast.var -> Cps_ast.term -> Cps_ast.term
val extract_txinfo_field_cached :
  Transform_context.context ->
  Cps_ast.var ->
  int ->
  Cps_ast.var -> Cps_ast.term -> Cps_ast.term
val preamble_txinfo_fields_var : Cps_ast.var
val resolve_txinfo_sharing :
  txinfo_name:Cps_ast.var -> Cps_ast.term -> Cps_ast.term
val cached_indexed_value_pair_list :
  Transform_context.context ->
  int -> int -> Transform_context.indexed_value_pair_cache option
val cached_indexed_txout_fields :
  Transform_context.context ->
  int -> int -> Transform_context.indexed_txout_fields_cache option
val with_txinfo_list_field :
  Transform_context.context ->
  Cps_ast.var ->
  int ->
  Cps_ast.var ->
  Cps_ast.var -> Cps_ast.term -> Cps_ast.term
val construct_script_credential :
  Cps_ast.var ->
  Cps_ast.var -> Cps_ast.term -> Cps_ast.term
val cached_script_credential :
  Transform_context.context ->
  Cps_ast.term ->
  Transform_context.script_credential_cache option
val replace_var_ref :
  Cps_ast.var ->
  Cps_ast.var -> Cps_ast.term -> Cps_ast.term
val with_script_credential :
  Transform_context.context ->
  hash_data_term:Cps_ast.term ->
  hash_var:Cps_ast.var ->
  script_cred:Cps_ast.var ->
  Cps_ast.term -> Cps_ast.term
val script_credential_equals :
  Cps_ast.var ->
  Cps_ast.var ->
  Cps_ast.var -> Cps_ast.term -> Cps_ast.term
val with_ada_data :
  Transform_context.context ->
  Cps_ast.var -> Cps_ast.term -> Cps_ast.term
val txinfo_field_is_cache_candidate : int -> int -> bool
val txinfo_field_is_list_cache_candidate : int -> bool
val count_signatures_in_lookup :
  Transform_context.context ->
  (Cps_ast.term * Cps_ast.term) list ->
  Cps_ast.term
val find_field_index :
  ('a * 'b * Cabol_common.Ast.data_entry Cabol_common.Ast.node list) list ->
  string -> int option
val txinfo_occurs_bound :
  ('a * 'b * Cabol_common.Ast.data_entry Cabol_common.Ast.node list) list ->
  int -> Cabol_common.Ast.integer option
val linkage_occurs_bound_by_name :
  ('a * 'b * Cabol_common.Ast.data_entry Cabol_common.Ast.node list) list ->
  string list -> Cabol_common.Ast.integer option
val output_value_map_bounds :
  ('a * 'b * Cabol_common.Ast.data_entry Cabol_common.Ast.node list) list ->
  (Cabol_common.Ast.integer * Cabol_common.Ast.integer) option
val input_value_map_bounds :
  ('a * 'b * Cabol_common.Ast.data_entry Cabol_common.Ast.node list) list ->
  (Cabol_common.Ast.integer * Cabol_common.Ast.integer) option
val mint_value_map_bounds :
  ('a * 'b * Cabol_common.Ast.data_entry Cabol_common.Ast.node list) list ->
  (Cabol_common.Ast.integer * Cabol_common.Ast.integer) option
val txinfo_field_caches_for_linkage_records :
  ('a * 'b * Cabol_common.Ast.data_entry Cabol_common.Ast.node list) list ->
  Transform_context.txinfo_field_cache list
val txinfo_list_caches_for_field_caches :
  Transform_context.txinfo_field_cache list ->
  Transform_context.txinfo_list_cache list
val with_iter_list :
  Transform_context.context ->
  Cabol_common.Ast.identifier ->
  (Cps_ast.var -> Cps_ast.term) -> Cps_ast.term
val selected_declaration_has_occurs :
  ('a * 'b * Cabol_common.Ast.data_entry Cabol_common.Ast.node list) list ->
  string list -> Field_resolver.resolution_result -> bool
val bind_pair_lookup :
  Cps_ast.var ->
  Cps_ast.term ->
  Cps_ast.var ->
  Cps_ast.term -> Cps_ast.term -> Cps_ast.term
val value_of_asset_lookup :
  policy_data_term:Cps_ast.term ->
  name_data_term:Cps_ast.term ->
  Cps_ast.term -> Cps_ast.term
val bounded_value_of_asset_lookup :
  policy_data_term:Cps_ast.term ->
  name_data_term:Cps_ast.term ->
  policy_limit:int ->
  token_limit:int -> Cps_ast.term -> Cps_ast.term
val bounded_asset_lookup_key :
  policy_data_term:Cps_ast.term ->
  name_data_term:Cps_ast.term ->
  policy_limit:'a ->
  token_limit:'b ->
  (Cps_ast.var * Cps_ast.var * 'a * 'b) option
val cached_bounded_asset_lookup_fn :
  Transform_context.context ->
  policy_data_term:Cps_ast.term ->
  name_data_term:Cps_ast.term ->
  policy_limit:int ->
  token_limit:int ->
  Transform_context.bounded_asset_lookup_fn_cache option
val bounded_value_of_asset_lookup_lambda :
  policy_data_term:Cps_ast.term ->
  name_data_term:Cps_ast.term ->
  policy_limit:int -> token_limit:int -> Cps_ast.term
val bounded_or_cached_value_of_asset_lookup :
  Transform_context.context ->
  policy_data_term:Cps_ast.term ->
  name_data_term:Cps_ast.term ->
  policy_limit:int ->
  token_limit:int -> Cps_ast.term -> Cps_ast.term
val lovelace_of_value_pairs_lookup :
  ada_data_term:Cps_ast.term ->
  Cps_ast.term -> Cps_ast.term
val outputs_txout_fields_uncached :
  Transform_context.context -> int -> Cps_ast.term
val outputs_txout_fields :
  Transform_context.context -> int -> Cps_ast.term
val outputs_value_pair_list_uncached :
  Transform_context.context -> int -> Cps_ast.term
val outputs_value_pair_list :
  Transform_context.context -> int -> Cps_ast.term
val output_lovelace_value_at_index_lookup :
  Transform_context.context -> int -> Cps_ast.term
val output_asset_value_at_index_lookup :
  Transform_context.context ->
  int ->
  policy_data_term:Cps_ast.term ->
  name_data_term:Cps_ast.term -> Cps_ast.term
val inputs_txout_fields_uncached :
  Transform_context.context -> int -> Cps_ast.term
val inputs_txout_fields :
  Transform_context.context -> int -> Cps_ast.term
val inputs_value_pair_list_uncached :
  Transform_context.context -> int -> Cps_ast.term
val inputs_value_pair_list :
  Transform_context.context -> int -> Cps_ast.term
val indexed_value_pair_list_uncached :
  Transform_context.context -> int -> int -> Cps_ast.term
val indexed_txout_fields_uncached :
  Transform_context.context -> int -> int -> Cps_ast.term
val input_lovelace_value_at_index_lookup :
  Transform_context.context -> int -> Cps_ast.term
val input_asset_value_at_index_lookup :
  Transform_context.context ->
  int ->
  policy_data_term:Cps_ast.term ->
  name_data_term:Cps_ast.term -> Cps_ast.term
val mint_value_pair_list :
  Transform_context.context -> Cps_ast.term
val mint_asset_value_lookup :
  Transform_context.context ->
  policy_data_term:Cps_ast.term ->
  name_data_term:Cps_ast.term -> Cps_ast.term
val value_paid_to_pubkey_lookup :
  Transform_context.context ->
  pkh_data_term:Cps_ast.term ->
  policy_data_term:Cps_ast.term ->
  name_data_term:Cps_ast.term -> Cps_ast.term
val bounded_count_inputs_at_script_lookup :
  ?side:int -> Transform_context.context ->
  hash_data_term:Cps_ast.term -> int -> Cps_ast.term
val bounded_inputs_at_script_count_is_limit_lookup :
  Transform_context.context ->
  hash_data_term:Cps_ast.term -> int -> Cps_ast.term
val input_zero_at_script_exact_one_guard_with_fields :
  Transform_context.context ->
  hash_data_term:Cps_ast.term ->
  fields_var:Cps_ast.var ->
  success_term:Cps_ast.term ->
  failure_term:Cps_ast.term -> Cps_ast.term
val bounded_inputs_at_script_count_equals_lookup :
  Transform_context.context ->
  hash_data_term:Cps_ast.term ->
  expected:int -> int -> Cps_ast.term
val bounded_two_inputs_at_script_count_one_status_lookup :
  Transform_context.context ->
  first_hash_data_term:Cps_ast.term ->
  second_hash_data_term:Cps_ast.term -> Cps_ast.term
val bounded_two_inputs_at_script_count_one_value_status_lookup :
  Transform_context.context ->
  first_hash_data_term:Cps_ast.term ->
  second_hash_data_term:Cps_ast.term ->
  value_for_first:bool ->
  policy_data_term:Cps_ast.term ->
  name_data_term:Cps_ast.term ->
  expected:int -> Cps_ast.term
val count_inputs_at_script_lookup :
  ?side:int -> Transform_context.context ->
  hash_data_term:Cps_ast.term -> Cps_ast.term
val count_reference_inputs_lookup :
  Transform_context.context -> Cps_ast.term
val count_reference_inputs_at_script_lookup :
  Transform_context.context ->
  hash_data_term:Cps_ast.term -> Cps_ast.term
val sum_input_value_at_script_lookup :
  Transform_context.context ->
  hash_data_term:Cps_ast.term ->
  policy_data_term:Cps_ast.term ->
  name_data_term:Cps_ast.term -> Cps_ast.term
val bounded_sum_input_lovelace_at_script_lookup :
  Transform_context.context ->
  hash_data_term:Cps_ast.term -> int -> Cps_ast.term
val bounded_sum_input_value_at_script_lookup :
  Transform_context.context ->
  hash_data_term:Cps_ast.term ->
  policy_data_term:Cps_ast.term ->
  name_data_term:Cps_ast.term -> int -> Cps_ast.term
val bound_closure_bool :
  closure_data:Cps_ast.var ->
  prefix:string ->
  value_var:Cps_ast.var ->
  dir:int ->
  reject:string ->
  (Cps_ast.var -> Cps_ast.term) -> Cps_ast.term
val bound_effective_endpoint :
  bound_fields:Cps_ast.var ->
  prefix:string ->
  value_var:Cps_ast.var ->
  dir:int ->
  (Cps_ast.var -> Cps_ast.term) -> Cps_ast.term
val valid_from_lookup :
  Transform_context.context -> Cps_ast.term
val valid_to_lookup :
  Transform_context.context -> Cps_ast.term
val value_spent_of_asset_lookup :
  Transform_context.context ->
  policy_data_term:Cps_ast.term ->
  name_data_term:Cps_ast.term -> Cps_ast.term
val bounded_read_input_datum_field_lookup :
  Transform_context.context ->
  hash_data_term:Cps_ast.term ->
  field_idx:int ->
  unwrap_op:Cps_ast.primop option -> int -> Cps_ast.term
val read_input_datum_field_lookup :
  Transform_context.context ->
  hash_data_term:Cps_ast.term ->
  field_idx:int ->
  unwrap_op:Cps_ast.primop option -> Cps_ast.term
val bounded_read_reference_input_datum_field_lookup :
  Transform_context.context ->
  hash_data_term:Cps_ast.term ->
  field_idx:int ->
  unwrap_op:Cps_ast.primop option -> int -> Cps_ast.term
val read_reference_input_datum_field_lookup :
  Transform_context.context ->
  hash_data_term:Cps_ast.term ->
  field_idx:int ->
  unwrap_op:Cps_ast.primop option -> Cps_ast.term
val bounded_count_outputs_at_script_lookup :
  Transform_context.context ->
  hash_data_term:Cps_ast.term -> int -> Cps_ast.term
val count_outputs_at_script_lookup :
  Transform_context.context ->
  hash_data_term:Cps_ast.term -> Cps_ast.term
val bounded_outputs_at_script_count_is_limit_lookup :
  Transform_context.context ->
  hash_data_term:Cps_ast.term -> int -> Cps_ast.term
val output_zero_at_script_exact_one_guard_with_fields :
  Transform_context.context ->
  hash_data_term:Cps_ast.term ->
  fields_var:Cps_ast.var ->
  success_term:Cps_ast.term ->
  failure_term:Cps_ast.term -> Cps_ast.term
val bounded_outputs_at_script_count_equals_lookup :
  Transform_context.context ->
  hash_data_term:Cps_ast.term ->
  expected:int -> int -> Cps_ast.term
val bounded_count_outputs_at_address_lovelace_at_least_lookup :
  Transform_context.context ->
  address_data_term:Cps_ast.term ->
  minimum_term:Cps_ast.term -> int -> Cps_ast.term
val count_outputs_at_address_lovelace_at_least_lookup :
  Transform_context.context ->
  address_data_term:Cps_ast.term ->
  minimum_term:Cps_ast.term -> Cps_ast.term
val bounded_outputs_at_address_lovelace_at_least_exists_lookup :
  Transform_context.context ->
  address_data_term:Cps_ast.term ->
  minimum_term:Cps_ast.term -> int -> Cps_ast.term
val count_inputs_at_address_lovelace_at_least_lookup :
  Transform_context.context ->
  address_data_term:Cps_ast.term ->
  minimum_term:Cps_ast.term -> Cps_ast.term
val sum_output_value_at_address_lookup :
  Transform_context.context ->
  address_data_term:Cps_ast.term ->
  policy_data_term:Cps_ast.term ->
  name_data_term:Cps_ast.term -> Cps_ast.term
val bounded_sum_output_value_at_address_lookup :
  Transform_context.context ->
  address_data_term:Cps_ast.term ->
  policy_data_term:Cps_ast.term ->
  name_data_term:Cps_ast.term -> int -> Cps_ast.term
val sum_output_lovelace_at_address_lookup :
  Transform_context.context ->
  address_data_term:Cps_ast.term -> Cps_ast.term
val bounded_sum_output_lovelace_at_address_lookup :
  Transform_context.context ->
  address_data_term:Cps_ast.term -> int -> Cps_ast.term
val sum_input_value_at_address_lookup :
  Transform_context.context ->
  address_data_term:Cps_ast.term ->
  policy_data_term:Cps_ast.term ->
  name_data_term:Cps_ast.term -> Cps_ast.term
val sum_output_value_at_script_lookup :
  Transform_context.context ->
  hash_data_term:Cps_ast.term ->
  policy_data_term:Cps_ast.term ->
  name_data_term:Cps_ast.term -> Cps_ast.term
val bounded_sum_output_lovelace_at_script_lookup :
  Transform_context.context ->
  hash_data_term:Cps_ast.term -> int -> Cps_ast.term
val bounded_single_output_lovelace_at_script_equals_lookup :
  Transform_context.context ->
  hash_data_term:Cps_ast.term ->
  expected_term:Cps_ast.term -> int -> Cps_ast.term
val bounded_sum_output_value_at_script_lookup :
  Transform_context.context ->
  hash_data_term:Cps_ast.term ->
  policy_data_term:Cps_ast.term ->
  name_data_term:Cps_ast.term -> int -> Cps_ast.term
val bounded_outputs_at_script_count_one_value_status_lookup :
  Transform_context.context ->
  hash_data_term:Cps_ast.term ->
  policy_data_term:Cps_ast.term ->
  name_data_term:Cps_ast.term ->
  expected:int -> int -> Cps_ast.term
val bounded_read_output_datum_field_lookup :
  Transform_context.context ->
  hash_data_term:Cps_ast.term ->
  field_idx:int ->
  unwrap_op:Cps_ast.primop option -> int -> Cps_ast.term
val read_output_datum_field_lookup :
  Transform_context.context ->
  hash_data_term:Cps_ast.term ->
  field_idx:int ->
  unwrap_op:Cps_ast.primop option -> Cps_ast.term
val read_output_datum_lookup :
  Transform_context.context ->
  hash_data_term:Cps_ast.term -> Cps_ast.term
val read_attested_datum_field_lookup :
  Transform_context.context ->
  outref_data_term:Cps_ast.term ->
  field_idx:int ->
  unwrap_op:Cps_ast.primop option -> Cps_ast.term

(** {2 V-C gap-closure value probes (WO-VC, gap-closure-2026-10-03)} *)

val vc_side_is_wrapped : int -> bool
val vc_txout_fields_of_element :
  side:int ->
  prefix:string ->
  Cps_ast.var -> Cps_ast.var -> Cps_ast.term -> Cps_ast.term
val vc_value_bounds_for :
  int ->
  (string * Cabol_common.Ast.loc *
   Cabol_common.Ast.data_entry Cabol_common.Ast.node list) list ->
  (int * int) option
val vc_asset_delta :
  prefix:string ->
  value_bounds:(int * int) option ->
  policy_ref:Cps_ast.term ->
  name_ref:Cps_ast.term -> Cps_ast.var -> Cps_ast.term
val vc_lovelace_delta :
  prefix:string -> ada_data_var:Cps_ast.var -> Cps_ast.var -> Cps_ast.term
val vc_bounded_side_fold :
  Transform_context.context ->
  prefix:string ->
  txinfo_field:int ->
  side:int ->
  delta:(Cps_ast.var -> Cps_ast.term) -> int -> Cps_ast.term
val vc_side_fold :
  Transform_context.context ->
  prefix:string ->
  txinfo_field:int ->
  side:int ->
  delta:(Cps_ast.var -> Cps_ast.term) -> Cps_ast.term
val vc_side_fold_bounded_aware :
  Transform_context.context ->
  prefix:string ->
  txinfo_field:int ->
  side:int ->
  delta:(Cps_ast.var -> Cps_ast.term) -> Cps_ast.term
val sum_output_value_of_asset_lookup :
  Transform_context.context ->
  policy_data_term:Cps_ast.term ->
  name_data_term:Cps_ast.term -> Cps_ast.term
val sum_reference_input_value_of_asset_lookup :
  Transform_context.context ->
  policy_data_term:Cps_ast.term ->
  name_data_term:Cps_ast.term -> Cps_ast.term
val reference_input_lovelace_value_at_index_lookup :
  Transform_context.context -> int -> Cps_ast.term
val reference_input_asset_value_at_index_lookup :
  Transform_context.context ->
  int ->
  policy_data_term:Cps_ast.term ->
  name_data_term:Cps_ast.term -> Cps_ast.term
val sum_input_lovelace_lookup : Transform_context.context -> Cps_ast.term
val sum_output_lovelace_lookup : Transform_context.context -> Cps_ast.term
val vc_bounded_count_side_at_script_with_asset :
  Transform_context.context ->
  prefix:string ->
  txinfo_field:int ->
  side:int ->
  hash_data_term:Cps_ast.term ->
  policy_data_term:Cps_ast.term ->
  name_data_term:Cps_ast.term -> int -> Cps_ast.term
val vc_count_side_at_script_with_asset :
  Transform_context.context ->
  prefix:string ->
  txinfo_field:int ->
  side:int ->
  hash_data_term:Cps_ast.term ->
  policy_data_term:Cps_ast.term ->
  name_data_term:Cps_ast.term -> Cps_ast.term
val count_outputs_at_script_with_asset_lookup :
  Transform_context.context ->
  hash_data_term:Cps_ast.term ->
  policy_data_term:Cps_ast.term ->
  name_data_term:Cps_ast.term -> Cps_ast.term
val count_inputs_at_script_with_asset_lookup :
  Transform_context.context ->
  hash_data_term:Cps_ast.term ->
  policy_data_term:Cps_ast.term ->
  name_data_term:Cps_ast.term -> Cps_ast.term
val vc_bounded_count_value_assets :
  prefix:string -> policy_limit:int -> token_limit:int -> Cps_ast.var -> Cps_ast.term
val vc_count_value_assets : prefix:string -> Cps_ast.var -> Cps_ast.term
val vc_count_value_assets_bounded_aware :
  prefix:string ->
  value_map_bounds:(int * int) option -> pairs_var:Cps_ast.var -> Cps_ast.term
val count_output_assets_lookup : Transform_context.context -> int -> Cps_ast.term
val count_input_assets_lookup : Transform_context.context -> int -> Cps_ast.term
val count_mint_assets_lookup : Transform_context.context -> Cps_ast.term
val count_mint_assets_under_policy_lookup :
  Transform_context.context ->
  policy_data_term:Cps_ast.term -> Cps_ast.term
val count_mint_assets_pairs :
  prefix:string -> Cps_ast.term -> Cps_ast.term
val count_mint_assets_under_policy_pairs :
  prefix:string ->
  Cps_ast.term -> policy_data_term:Cps_ast.term -> Cps_ast.term
val vc_nth_side_asset_lookup :
  Transform_context.context ->
  prefix:string ->
  txinfo_field:int ->
  side:int ->
  index_term:Cps_ast.term ->
  policy_data_term:Cps_ast.term ->
  name_data_term:Cps_ast.term -> error_msg:string -> Cps_ast.term
val nth_input_asset_lookup :
  Transform_context.context ->
  index_term:Cps_ast.term ->
  policy_data_term:Cps_ast.term ->
  name_data_term:Cps_ast.term -> Cps_ast.term
val nth_output_asset_lookup :
  Transform_context.context ->
  index_term:Cps_ast.term ->
  policy_data_term:Cps_ast.term ->
  name_data_term:Cps_ast.term -> Cps_ast.term
val nth_reference_input_asset_lookup :
  Transform_context.context ->
  index_term:Cps_ast.term ->
  policy_data_term:Cps_ast.term ->
  name_data_term:Cps_ast.term -> Cps_ast.term
val sum_reference_input_lovelace_lookup :
  Transform_context.context -> Cps_ast.term

(** {2 I-C gap-closure own-script identity (WO-I-C, gap-closure-2026-10-03)}

    The running validator's own Plutus credential, always derived
    from the transaction context — never from a source literal. *)

val own_spending_credential_lookup :
  Transform_context.context ->
  Cps_ast.var -> Cps_ast.term -> Cps_ast.term

val own_script_credential_lookup :
  Transform_context.context ->
  Cps_ast.var -> Cps_ast.term -> Cps_ast.term

val own_script_hash_data_lookup :
  Transform_context.context ->
  prefix:string ->
  (Cps_ast.term -> Cps_ast.term) -> Cps_ast.term

val own_script_hash_bytes_lookup :
  Transform_context.context ->
  Cps_ast.var -> Cps_ast.term -> Cps_ast.term

val script_credential_hash_payload :
  prefix:string ->
  Cps_ast.var -> (Cps_ast.term -> Cps_ast.term) -> Cps_ast.term

val script_credentials_equal_lookup :
  cred_a_term:Cps_ast.term ->
  cred_b_term:Cps_ast.term -> Cps_ast.term

(** {2 XR gap-closure rewarding boundary (WO-XR-cabol, gap-closure-2026-10-03)}

    The REWARDING purpose's stake credential and the transaction's
    withdrawals view ([txInfo.wdrl], a Map of Credential -> Lovelace).
    Missing keys aggregate 0; malformed keys compare unequal
    ([PEqualsData], total); malformed lovelace payloads fault
    [UnIData] — fail-closed. *)

val reward_credential_lookup :
  Cps_ast.var -> Cps_ast.term -> Cps_ast.term

val withdrawals_pair_list : Transform_context.context -> Cps_ast.term

val count_withdrawals_lookup : Transform_context.context -> Cps_ast.term
val votes_pair_list : Transform_context.context -> Cps_ast.term
val count_votes_lookup : Transform_context.context -> Cps_ast.term
val count_inputs_at_own_address_lookup :
  Transform_context.context -> Cps_ast.term
val value_geq_lookup :
  Transform_context.context ->
  payee_data_term:Cps_ast.term ->
  expecting_data_term:Cps_ast.term -> Cps_ast.term
val value_entry_count_lookup : value_data_term:Cps_ast.term -> Cps_ast.term

val sum_withdrawal_lovelace_lookup :
  Transform_context.context -> Cps_ast.term

val count_withdrawals_at_credential_lookup :
  Transform_context.context ->
  cred_data_term:Cps_ast.term -> Cps_ast.term

val withdrawal_lovelace_at_credential_lookup :
  Transform_context.context ->
  cred_data_term:Cps_ast.term -> Cps_ast.term

(** {2 R4CL list-traversal class (residual-closure 2026-10-05)}

    The total-count probes: the list-length walk proper over a TxInfo
    list field.  Elements are never inspected (a count is a length,
    not a validation); a non-list field faults [UnListData] —
    fail-closed.  The context stays the apply seam: the at-script /
    address-keyed count family keys entries, these count the side. *)

val txinfo_list_count_lookup :
  Transform_context.context ->
  prefix:string ->
  txinfo_field:int -> Cps_ast.term
