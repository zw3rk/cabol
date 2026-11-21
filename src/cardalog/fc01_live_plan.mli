(** C4i — one canonical typed FC01 plan for the live residual frontend. *)

type error = {
  code : string;
  span : Syntax.span;
  message : string;
}

type bounds = {
  tx_signatory : Z.t;
  tx_validity_lower : Z.t;
  tx_output : Z.t;
  fc01_vested : Z.t;
}

type spans = {
  finish : Syntax.span;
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
  paid_sum_goal : Planner.scheduled_goal;
  paid_sum : Planner.aggregate_evidence;
  payout_comparison : Planner.comparison_evidence;
  validity_goal : Planner.scheduled_goal;
  validity_comparison : Planner.comparison_evidence;
  beneficiary : string;
  minimum : Z.t;
  deadline : Z.t;
  max_outputs : Z.t;
  spans : spans;
}

(** Candidate plans are intentionally forgeable records.  [validate] rebuilds
    the complete canonical plan and compares every pure field. *)
type candidate = t

val canonical_filename : string
val canonical_source : string
val default_bounds : bounds

(** FAM-2 canonical beneficiary: validated 28-byte key bytes and its
    56-hex source spelling. *)
val beneficiary_key : string
val beneficiary_hex : string

val build : unit -> (candidate, error) result
val validate_candidate : candidate -> (unit, error) result
val validate : candidate -> (unit, error) result

(** Validate a candidate and return the freshly rebuilt plan.  Lowering must
    consume this returned value rather than unchecked candidate fields. *)
val validate_and_rebuild : candidate -> (candidate, error) result

val format_error : error -> string
val string_of_error : error -> string
