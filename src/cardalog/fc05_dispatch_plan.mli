(** C6b — one checked CardaLog source owns the two FC05 dispatch tags. *)

type error = { code : string; span : Syntax.span; message : string }

type bounds = {
  tx_signatory : Z.t;
  tx_redeemer_int : Z.t;
  claim_tag : Z.t;
  cancel_tag : Z.t;
  selected_claim : Z.t;
  selected_cancel : Z.t;
}

type spans = {
  claim_fact : Syntax.span;
  cancel_fact : Syntax.span;
  claim_rule : Syntax.span;
  cancel_rule : Syntax.span;
  projection : Syntax.span;
  claim_branch : Syntax.span;
  cancel_branch : Syntax.span;
  dispatch : Syntax.span;
}

type association = {
  analysis : Cardano_relations.t;
  reference : Reference_executor.t;
  rule_plan : Planner.rule_plan;
  source_goals : Checked.goal list;
  redeemer_row : Cardano_relations.typed_external_row;
  final_row : Reference_executor.row;
  final_proof : Reference_types.proof;
}

type t = {
  filename : string;
  source : string;
  bounds : bounds;
  checked_program : Checked.program;
  tx_signatory : Checked.declaration;
  tx_redeemer_int : Checked.declaration;
  claim_tag_decl : Checked.declaration;
  cancel_tag_decl : Checked.declaration;
  selected_claim : Checked.declaration;
  selected_cancel : Checked.declaration;
  claim_tag_fact : Checked.atom;
  cancel_tag_fact : Checked.atom;
  claim_tag : Z.t;
  cancel_tag : Z.t;
  claim_plan : Fc05_claim_plan.candidate;
  cancel_plan : Fc05_cancel_plan.candidate;
  claim : association;
  cancel : association;
  spans : spans;
}

type candidate = t

val canonical_filename : string
val canonical_source : string
val default_bounds : bounds
val build : unit -> (candidate, error) result
val validate_and_rebuild : candidate -> (candidate, error) result
val validate_candidate : candidate -> (unit, error) result
val validate : candidate -> (unit, error) result
val explain : candidate -> string
val format_error : error -> string
val string_of_error : error -> string
