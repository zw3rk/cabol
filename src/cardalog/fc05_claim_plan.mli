(** C5 — canonical native FC05 claim authority and finite proof. *)

type error = { code : string; span : Syntax.span; message : string }

type bounds = {
  tx_signatory : Z.t;
  beneficiary : Z.t;
  tx_validity_lower : Z.t;
  tx_output : Z.t;
  fc05_claim : Z.t;
}

type spans = {
  finish : Syntax.span;
  signer : Syntax.span;
  beneficiary_fact : Syntax.span;
  paid_loop : Syntax.span;
  projection : Syntax.span;
  filter : Syntax.span;
  sum : Syntax.span;
  payout_threshold : Syntax.span;
  overflow : Syntax.span;
  validity : Syntax.span;
}

type t = {
  filename : string;
  source : string;
  bounds : bounds;
  checked_program : Checked.program;
  analysis : Cardano_relations.t;
  reference : Reference_executor.t;
  tx_signatory : Checked.declaration;
  beneficiary : Checked.declaration;
  tx_validity_lower : Checked.declaration;
  tx_output : Checked.declaration;
  fc05_claim : Checked.declaration;
  beneficiary_fact : Checked.atom;
  source_goals : Checked.goal list;
  rule_plan : Planner.rule_plan;
  signer_goal : Planner.scheduled_goal;
  beneficiary_goal : Planner.scheduled_goal;
  paid_sum_goal : Planner.scheduled_goal;
  payout_goal : Planner.scheduled_goal;
  validity_goal : Planner.scheduled_goal;
  validity_comparison_goal : Planner.scheduled_goal;
  paid_sum : Planner.aggregate_evidence;
  payout_comparison : Planner.comparison_evidence;
  validity_comparison : Planner.comparison_evidence;
  external_signer : Cardano_relations.external_row;
  matched_outputs : Cardano_relations.typed_external_row list;
  validity_row : Cardano_relations.typed_external_row;
  final_row : Reference_executor.row;
  final_proof : Reference_types.proof;
  beneficiary_atom : string;
  minimum : Z.t;
  deadline : Z.t;
  max_outputs : Z.t;
  spans : spans;
}

type candidate = t

val canonical_filename : string
val canonical_source : string
val default_bounds : bounds

(** FAM-2 canonical beneficiary: validated 28-byte key bytes and its
    56-hex source spelling. *)
val beneficiary_key : string
val beneficiary_hex : string

val build : unit -> (candidate, error) result
val validate_and_rebuild : candidate -> (candidate, error) result
val validate : candidate -> (unit, error) result
val validate_candidate : candidate -> (unit, error) result
val format_error : error -> string
val string_of_error : error -> string
