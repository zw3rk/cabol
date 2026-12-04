(** C4j — canonical native FC05 cancel authority plan. *)

type error = {
  code : string;
  span : Syntax.span;
  message : string;
}

type bounds = {
  tx_signatory : Z.t;
  custodian : Z.t;
  fc05_cancel : Z.t;
}

type spans = {
  rule : Syntax.span;
  head : Syntax.span;
  fact : Syntax.span;
  signer_goal : Syntax.span;
}

type t = {
  filename : string;
  source : string;
  bounds : bounds;
  checked_program : Checked.program;
  analysis : Cardano_relations.t;
  reference : Reference_executor.t;
  tx_signatory : Checked.declaration;
  custodian : Checked.declaration;
  fc05_cancel : Checked.declaration;
  custodian_fact : Checked.atom;
  source_goals : Checked.goal list;
  rule_plan : Planner.rule_plan;
  signer_goal : Planner.scheduled_goal;
  custodian_goal : Planner.scheduled_goal;
  final_row : Reference_executor.row;
  final_proof : Reference_types.proof;
  custodian_authority : string;
  spans : spans;
}

type candidate = t

val canonical_filename : string
val canonical_source : string
val default_bounds : bounds

(** FAM-2 canonical custodian: validated 28-byte key bytes and its
    56-hex source spelling. *)
val custodian_key : string
val custodian_hex : string

val build : unit -> (candidate, error) result
val validate_candidate : candidate -> (unit, error) result
val validate : candidate -> (unit, error) result
val validate_and_rebuild : candidate -> (candidate, error) result

val format_error : error -> string
val string_of_error : error -> string
