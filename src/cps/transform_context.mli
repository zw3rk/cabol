(** Explicit compatibility interface for {!module:Transform_context}. *)

type txinfo_field_cache = {
  txinfo_field_index : int;
  txinfo_field_data_var : Cps_ast.var;
}
type txinfo_list_cache = {
  txinfo_list_field_index : int;
  txinfo_list_var : Cps_ast.var;
}
type indexed_value_pair_cache = {
  value_pair_txinfo_field_index : int;
  value_pair_position : int;
  value_pair_list_var : Cps_ast.var;
}
type indexed_txout_fields_cache = {
  txout_fields_txinfo_field_index : int;
  txout_fields_position : int;
  txout_fields_var : Cps_ast.var;
}
type script_credential_cache = {
  script_credential_hash_var : Cps_ast.var;
  script_credential_var : Cps_ast.var;
}
type bounded_asset_lookup_fn_cache = {
  bounded_asset_policy_var : Cps_ast.var;
  bounded_asset_name_var : Cps_ast.var;
  bounded_asset_policy_limit : int;
  bounded_asset_token_limit : int;
  bounded_asset_lookup_fn_var : Cps_ast.var;
}
type linkage_record_fields_cache = {
  linkage_record_param_name : Cabol_common.Ast.identifier;
  linkage_record_fields_var : Cps_ast.var;
}
type proven_output_script_hash = {
  proven_output_index : int;
  proven_output_script_hash : Cabol_common.Ast.identifier;
}
type proven_output_script_count_one = {
  proven_count_one_script_hash : Cabol_common.Ast.identifier;
}
type context = {
  vars : (Cabol_common.Ast.identifier * Cps_ast.var) list;
  linkage_fields : (string * (Cabol_common.Ast.identifier * int) list) list;
  linkage_param_names : string list;
  script_params : (string * Cabol_common.Ast.loc) list;
  (** SCRIPT-PARAMETERS SECTION declarations (CBL-41, R4-P1), in
      declaration order: the LEADING binders of the compiled entry,
      above the ctx binder. Each is a compile-time constant whose value
      arrives from the deployment sidecar through
      [Backend_config.script_params] (SUB-PARAM-1) — never from source
      text. References resolve to the leading lambda binder as raw
      Plutus Data (the name is data-bound); procedures may read but
      never write a parameter. *)
  script_purpose : Cabol_common.Ast.program_purpose;
  reference_input_names : string list;
  linkage_pieces : Cabol_common.Linkage_role.pieces;
  omitted_flags : (string * Cps_ast.var) list;
  linkage_records :
    (string * Cabol_common.Ast.loc *
     Cabol_common.Ast.data_entry Cabol_common.Ast.node list)
    list;
  condition_values : (string * (string * string) list) list;
  redefines :
    (string * (string * Redefines_types.redefines_info)) list;
  paragraph_names : string list;
  working_storage_entries :
    Cabol_common.Ast.data_entry Cabol_common.Ast.node list;
  select_utxo_names : string list;
  select_script_names : string list;
  local_overrides :
    (Cabol_common.Ast.identifier * Cps_ast.var) list;
  paragraph_bodies :
    (Cabol_common.Ast.identifier * Cps_ast.term) list;
  map_fields : (Cabol_common.Ast.identifier * Cabol_common.Ast.map_decl) list;
  txinfo_field_caches : txinfo_field_cache list;
  txinfo_list_caches : txinfo_list_cache list;
  indexed_value_pair_caches : indexed_value_pair_cache list;
  indexed_txout_fields_caches : indexed_txout_fields_cache list;
  script_credential_caches : script_credential_cache list;
  bounded_asset_lookup_fn_caches : bounded_asset_lookup_fn_cache list;
  ada_data_cache_var : Cps_ast.var option;
  linkage_record_fields_caches : linkage_record_fields_cache list;
  proven_output_script_hashes : proven_output_script_hash list;
  proven_output_script_count_ones : proven_output_script_count_one list;
  current_loop_exit_flag : Cps_ast.var option;
  in_scriptinfo_match : bool;
      (** Set while transforming the arm bodies of an [EVALUATE
          MATCHING <script-info item>] under [Any_purpose], where
          purpose-specific CURRENT-* names are allowed. *)
  check_policy : Cabol_common.Check_policy.t;
      (** Run-time check classes. Default [all_on]. The preamble drops a
          class only when it is off, so the default term stays the one
          compiled with every check. *)
  v3_preamble_binds_txinfo_fields : bool;
      (** Explicit evidence that this caller's scope binds the shared
          decoded-TxInfo field list ([v3_txinfo_fields], bound by
          CABOL's [generate_v3_preamble]). Only the CABOL
          preamble-producing path sets this; every other caller
          (Karda value_view, generic helper callers) keeps the default
          [false] and gets the legacy per-read decode. *)
  txinfo_root_reassigned : bool;
      (** True when the TxInfo root (or any name the preamble sharing
          uses) can be assigned anywhere in this program. Computed by
          the CABOL program entry from a whole-program write scan;
          default [true] (fail closed). While true, TxInfo field reads
          decode at their original read location. *)
}
val empty_context : context
val lookup_var :
  context -> Cabol_common.Ast.identifier -> Cps_ast.var

(** The six-way purpose the preamble and gates lower against: the
    named purpose, or Spending for validation-bypassed programs (the
    CLI validation step rejects a context without a paragraph, and
    Any_purpose programs lower their body against Spending while the
    preamble stays raw). *)
val lowering_purpose : context -> Cabol_common.Ast.script_purpose

(** [is_r1] holds for a program with no paragraph and no LINKAGE
    context record: it must not read the ledger. *)
val is_r1 : context -> bool
