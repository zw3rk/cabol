(** Transform context — shared types and utilities for CPS transformation.

    The transformation context tracks variable bindings, LINKAGE field
    mappings, condition names, and REDEFINES information needed throughout
    the CPS pipeline. *)

open Cabol_common.Ast
open Cps_ast

type txinfo_field_cache = {
  txinfo_field_index : int;
  txinfo_field_data_var : var;
}

type txinfo_list_cache = {
  txinfo_list_field_index : int;
  txinfo_list_var : var;
}

type indexed_value_pair_cache = {
  value_pair_txinfo_field_index : int;
  value_pair_position : int;
  value_pair_list_var : var;
}

type indexed_txout_fields_cache = {
  txout_fields_txinfo_field_index : int;
  txout_fields_position : int;
  txout_fields_var : var;
}

type script_credential_cache = {
  script_credential_hash_var : var;
  script_credential_var : var;
}

type bounded_asset_lookup_fn_cache = {
  bounded_asset_policy_var : var;
  bounded_asset_name_var : var;
  bounded_asset_policy_limit : int;
  bounded_asset_token_limit : int;
  bounded_asset_lookup_fn_var : var;
}

type linkage_record_fields_cache = {
  linkage_record_param_name : identifier;
  linkage_record_fields_var : var;
}

type proven_output_script_hash = {
  proven_output_index : int;
  proven_output_script_hash : identifier;
}

type proven_output_script_count_one = {
  proven_count_one_script_hash : identifier;
}

(** Transformation context passed through all CPS transforms *)
type context = {
  vars : (identifier * var) list;
  (** Variable name mappings *)
  cont : cont option;
  (** Current continuation *)
  linkage_fields : (string * (identifier * int) list) list;
  (** Linkage record field mappings: record name -> (field name -> position) *)
  linkage_param_names : string list;
  (** Actual parameter names from LINKAGE SECTION in declaration order *)
  linkage_records : (string * loc * data_entry node list) list;
  (** Full linkage records for hierarchical field resolution *)
  condition_values : (string * (string * string) list) list;
  (** Condition name mappings: variable -> (condition name, value) list *)
  redefines : (string * (string * Redefines_types.redefines_info)) list;
  (** REDEFINES mappings: redefining field -> (base field, extraction info) *)
  paragraph_names : string list;
  (** Paragraph names in declaration order — needed for PERFORM THRU *)
  working_storage_entries : data_entry node list;
  (** Raw WORKING-STORAGE data entries — needed for MOVE CORRESPONDING *)
  select_utxo_names : string list;
  (** Identifiers bound by SELECT ... ASSIGN TO UTXO-REFERENCE.
      Values bound to these names are TxOutRef Data constants —
      INSPECT TALLYING uses this to project field 0 of TxInInfo
      list elements before comparing via equalsData. *)
  select_script_names : string list;
  (** Identifiers bound by SELECT ... ASSIGN TO byte-string constants.
      Values bound to these names are [B bytes] Data ByteStrings.
      [lift_identifier_to_data] consults this set to skip the
      re-lift that would otherwise crash pluc with a type
      mismatch when comparing an already-Data binding. *)
  local_overrides : (identifier * var) list;
  (** Highest-priority name bindings, checked BEFORE LINKAGE field
      resolution. Used by PERFORM VARYING / UNTIL to shadow a
      LINKAGE-bound accumulator with the loop's lambda parameter, so
      [ADD I TO TOTAL] inside the body reads/writes the threaded local
      rather than the immutable LINKAGE field. *)
  paragraph_bodies : (identifier * Cps_ast.term) list;
  (** Pre-transformed CPS bodies of named paragraphs, indexed by name.
      [PERFORM] and [PERFORM ... THRU] retrieve these and splice them
      inline at the call site so that ADD / MOVE / etc. mutations
      threaded through TLet shadows survive across the PERFORM into
      subsequent statements. *)
  map_fields : (identifier * map_decl) list;
  (** Identifiers declared with [MAP-OF KEY-TYPE TO VALUE-TYPE].
      Used by OpArrayAccess lowering to dispatch onto a Plutus
      Map walker rather than an OCCURS positional access, and by
      FOR EACH iteration to decide which leaf-unwrap to apply. *)
  txinfo_field_caches : txinfo_field_cache list;
  (** TxInfo fields declared bounded in LINKAGE metadata and bound once
      by the V3 preamble. Helper lowerings can reuse these bindings
      instead of repeatedly decoding the same ScriptContext field. *)
  txinfo_list_caches : txinfo_list_cache list;
  (** List-valued TxInfo fields whose cached Data value is also decoded
      once by the V3 preamble. Bounded scan helpers reuse these lists
      instead of repeatedly applying [UnListData] to the cached field. *)
  indexed_value_pair_caches : indexed_value_pair_cache list;
  (** Indexed [TxOut.value] pair lists that have already been decoded
      at a previous statement in the same reachable sequence. These are
      first-use caches, so they do not move possibly-failing list/field
      reads before the program point that originally performed them. *)
  indexed_txout_fields_caches : indexed_txout_fields_cache list;
  (** Indexed [TxOut] field lists decoded at a previous statement in the
      same reachable sequence. These let value/datum/assertion helpers
      share the same output/input-resolved field list once a statement has
      already reached that exact indexed [TxOut]. *)
  script_credential_caches : script_credential_cache list;
  (** [ScriptCredential] Data values constructed once for selected
      script-hash constants. Bounded script-hash scans reuse these instead
      of rebuilding [Constr 1 [hash]] at every helper call. *)
  bounded_asset_lookup_fn_caches : bounded_asset_lookup_fn_cache list;
  (** Shared bounded Value lookup functions keyed by already-bound Data
      policy/token variables and declared map bounds. These factor repeated
      non-lovelace asset scans without hoisting operand evaluation. *)
  ada_data_cache_var : var option;
  (** Shared [B ""] Data value for repeated lovelace lookups. This avoids
      rebuilding the ADA policy/token empty bytestring key across multiple
      direct lovelace scans. *)
  linkage_record_fields_caches : linkage_record_fields_cache list;
  (** LINKAGE record Constr field lists decoded at a previous statement in
      the same reachable sequence. These are first-use caches: they share
      sibling field access without moving the partial [UnConstrData] decode
      before the first source statement that reads that record. *)
  proven_output_script_hashes : proven_output_script_hash list;
  (** Flow facts established by earlier bounded exact-count guards.
      [count-tx-outputs-at-script X == 1] with [OUTPUTS OCCURS 1] proves
      that output index 0 is at immutable selected script hash [X] for
      subsequent statements in the same reachable sequence. *)
  proven_output_script_count_ones : proven_output_script_count_one list;
  (** Flow facts established by earlier successful
      [count-tx-outputs-at-script X == 1] guards for immutable selected
      script hashes. Later sum guards for the same hash may use this to
      replace aggregate-at-script checks with single matching-output checks
      inside the already-guarded branch. *)
  current_loop_exit_flag : var option;
  (** When transforming the body of a PERFORM whose static body
      contains EXIT PERFORM, set to [Some flag_var] — the CPS var
      threaded through the fix combinator as an additional
      accumulator. EXIT PERFORM in the body lowers to a TLet that
      shadows [flag_var] to 1, and the loop's until-cond
      short-circuits on the next iteration when the flag is set.
      Nested PERFORMs override this with their own flag (innermost
      wins), so EXIT PERFORM only escapes the closest enclosing
      loop — matching COBOL semantics. *)
}

(** Empty context for initialization *)
let empty_context =
  {
    vars = [];
    cont = None;
    linkage_fields = [];
    linkage_param_names = [];
    linkage_records = [];
    condition_values = [];
    redefines = [];
    paragraph_names = [];
    working_storage_entries = [];
    select_utxo_names = [];
    select_script_names = [];
    local_overrides = [];
    paragraph_bodies = [];
    map_fields = [];
    txinfo_field_caches = [];
    txinfo_list_caches = [];
    indexed_value_pair_caches = [];
    indexed_txout_fields_caches = [];
    script_credential_caches = [];
    bounded_asset_lookup_fn_caches = [];
    ada_data_cache_var = None;
    linkage_record_fields_caches = [];
    proven_output_script_hashes = [];
    proven_output_script_count_ones = [];
    current_loop_exit_flag = None;
  }

(** {2 LINKAGE parameter role classification}

    The convention itself lives in {!Cabol_common.Linkage_role}, because the
    validator needs the same answer to refuse a name that claims the wrong
    role. These are aliases so the transform reads as it did. *)

type linkage_role = Cabol_common.Linkage_role.t

let ldatum : linkage_role = Cabol_common.Linkage_role.Datum
let classify_linkage_param = Cabol_common.Linkage_role.classify

(** Assign LINKAGE parameters to V3 ScriptContext roles.
    Phase 1: classify all params by name suffix (DATUM/REDEEMER/TRANSACTION).
    Phase 2: for unmatched params, assign from unclaimed roles in default
    order [LDatum; LRedeemer; LTransaction].

    The default order is the historical CABOL declaration convention —
    datum, redeemer, transaction — which is the V1/V2 argument order rather
    than the V3 field order [TxInfo; Redeemer; ScriptInfo]. It survives only
    as a fallback for items whose names claim no role. *)
let assign_linkage_roles param_names =
  let classified = List.map (fun name ->
    (name, classify_linkage_param name)
  ) param_names in
  let claimed = List.filter_map snd classified in
  let default_order = Cabol_common.Linkage_role.default_order in
  let unclaimed = List.filter (fun r -> not (List.mem r claimed)) default_order in
  let _remaining, result = List.fold_left (fun (avail, acc) (name, matched) ->
    match matched with
    | Some role -> (avail, (name, role) :: acc)
    | None ->
      match avail with
      | role :: rest -> (rest, (name, role) :: acc)
      | [] -> ([], (name, ldatum) :: acc)
  ) (unclaimed, []) classified in
  List.rev result

(** Find the parameter name assigned to a given role, with a default fallback *)
let find_role_name assignments role default =
  match List.find_opt (fun (_, r) -> r = role) assignments with
  | Some (name, _) -> name
  | None -> default

(** Look up a variable in context, falling back to the original name *)
let lookup_var ctx id =
  try List.assoc id ctx.vars
  with Not_found -> id
