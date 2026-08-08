(** A4g-S1 — composable, source-attributed ScriptContext CPS fragments.

    This module is deliberately compile-free: it only constructs CPS terms
    and the exact name/location tables that a frontend can put into
    [Backend_input].  The supported teaching projection is:

    - ScriptContext field 0 is TxInfo;
    - TxInfo field 2 is [List Data] outputs;
    - a TxOut is [Constr [B pubkey_credential; Value; ...]];
    - Value is [Constr [I lovelace]].

    It is live evaluation over supplied ScriptContext Data, not a full ledger
    Address/Value decoder. *)

type site = {
  stable_name : string;
  loc : Cabol_common.Ast.loc;
}

type scope

type error = {
  code : string;
  message : string;
}

type fragment

val make_scope : string -> (scope, error) result
val scope : string -> (scope, error) result

val error_code : error -> string
val error_message : error -> string

(** Validate a CPS term before it is used as a supplied [No_fields]
    continuation.  This small seam is exposed so callers can test the same
    total recursive invariant enforced by every composing constructor. *)
val validate_no_fields_term :
  Cabol_cps.Cps_ast.term -> (unit, error) result

(** A successful fragment that halts with unit.  Its [site] is retained in
    the source-map evidence even though it introduces no CPS binder. *)
val unit_success : scope:scope -> site:site -> (fragment, error) result

val signer_present :
  scope:scope ->
  context_var:string ->
  pkh:bytes ->
  site:site ->
  reject:string ->
  success:fragment ->
  (fragment, error) result

(** Count the distinct compile-time [authorized] axis whose members occur in
    the bounded live [TxInfo.signatories] list, then require the count to be at
    least [threshold].  Each authorized key contributes at most one even when
    the runtime list contains duplicates.  The runtime list is validated and
    bounded before membership evaluation, so an element at M+1 is rejected
    before it is decoded.  Both ceilings are 8. *)
val bounded_authorized_signer_count_at_least :
  scope:scope ->
  context_var:string ->
  authorized:bytes list ->
  threshold:int ->
  max_signatories:int ->
  loop_site:site ->
  membership_site:site ->
  sum_site:site ->
  threshold_site:site ->
  overflow_site:site ->
  reject:string ->
  overflow_reject:string ->
  success:fragment ->
  (fragment, error) result

val validity_starts_at_or_after :
  scope:scope ->
  context_var:string ->
  deadline:int ->
  site:site ->
  reject:string ->
  success:fragment ->
  (fragment, error) result

(** [max_outputs] is total for 0..8.  The generated fold performs M+1 null
    checks and rejects a non-empty remainder before projecting element M+1. *)
val bounded_value_paid_to_at_least :
  scope:scope ->
  context_var:string ->
  beneficiary_credential:bytes ->
  minimum:int ->
  max_outputs:int ->
  loop_site:site ->
  projection_site:site ->
  filter_site:site ->
  sum_site:site ->
  threshold_site:site ->
  overflow_site:site ->
  reject:string ->
  overflow_reject:string ->
  success:fragment ->
  (fragment, error) result

(** The CPS body, with the frontend-supplied context variable expected as its
    sole parameter. *)
val term : fragment -> Cabol_cps.Cps_ast.term

(** Convert the retained evidence to the backend input shape.  This validates
    [output_file] and never synthesizes or overwrites mappings. *)
val to_source_map_locs :
  output_file:string -> fragment -> (Backend_input.source_map_locs, error) result
