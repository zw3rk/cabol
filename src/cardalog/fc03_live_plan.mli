(** C7 — canonical FC03 N-of-M live CardaLog plan. *)

type error = { code : string; span : Syntax.span; message : string }

type bounds = {
  tx_signatory : Z.t;
  authorized_signer : Z.t;
  present : Z.t;
  threshold_met : Z.t;
}

type spans = {
  finish : Syntax.span;
  present_rule : Syntax.span;
  authorized_goal : Syntax.span;
  signatory_goal : Syntax.span;
  threshold_count : Syntax.span;
  threshold_comparison : Syntax.span;
  overflow : Syntax.span;
}

type t = {
  filename : string;
  source : string;
  bounds : bounds;
  checked_program : Checked.program;
  authorized_facts : Checked.atom list;
  authorized_fact_spans : Syntax.span list;
  authorized_catalog_rows : Fact_catalog.admitted_row list;
  authorized_source_proofs : Reference_types.proof list;
  analysis : Cardano_relations.t;
  reference : Reference_executor.t;
  tx_signatory : Checked.declaration;
  authorized_signer : Checked.declaration;
  present : Checked.declaration;
  threshold_met : Checked.declaration;
  present_rule : Planner.rule_plan;
  threshold_rule : Planner.rule_plan;
  present_authorized_goal : Planner.scheduled_goal;
  present_signatory_goal : Planner.scheduled_goal;
  threshold_count_goal : Planner.scheduled_goal;
  threshold_comparison_goal : Planner.scheduled_goal;
  threshold_count : Planner.aggregate_evidence;
  threshold_comparison : Planner.comparison_evidence;
  external_signatories : Cardano_relations.external_relation;
  present_rows : Reference_executor.row list;
  count_observation : Reference_types.aggregate_check;
  comparison_observation : Reference_types.comparison_check;
  threshold_row : Reference_executor.row;
  threshold_proof : Reference_types.proof;
  authorized_bytes : bytes list;
  threshold : Z.t;
  max_signatories : Z.t;
  spans : spans;
}

type candidate = t

val canonical_filename : string
val canonical_source : string
val default_bounds : bounds

(** FAM-2 canonical signers: printable 28-byte keys (short name padded
    with '_'), their 56-hex spelling, and the quoted literal form. *)
val padded_key : string -> string
val key_hex : string -> string
val key_lit : string -> string

val build : unit -> (candidate, error) result
val validate_candidate : candidate -> (unit, error) result
val validate : candidate -> (unit, error) result
val validate_and_rebuild : candidate -> (candidate, error) result

val explain : candidate -> string
val limitations : string
val format_error : error -> string
val string_of_error : error -> string
