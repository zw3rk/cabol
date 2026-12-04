(** Opaque A4g-S2b checked-source live-context residual compiler. *)

type validator = Claim | Cancel
type error = Syntax.error
type availability = Available of int | Unavailable of string
type measured_cost = { cpu : int; memory : int }
type execution_cost = Measured of measured_cost | Cost_unavailable of string
type runtime_verdict =
  | Unit_success
  | Real_failure of string
  | Unsupported of string
type site = { name : string; span : Syntax.span }
type sizes = {
  pretty_uplc_bytes : int;
  compact_uplc_bytes : availability;
  source_map_bytes : availability;
  flat_uplc_bytes : availability;
  double_cbor_bytes : availability;
}
type evidence = private {
  validator_name : string;
  purpose : string;
  residual_mode : string;
  runtime_parameters : string list;
  configured_parameters : string list;
  source_bound : Z.t option;
  semantic_sites : site list;
  unemitted_sites : site list;
  generated_names : string list;
  generated_locations : site list;
  generated_use_names : string list;
  generated_use_locations : site list;
  policy_identity : string;
  source_filename : string;
  source_content : string;
  fingerprint : string;
  cps_text : string;
  uplc_text : string;
  compact_uplc_text : string;
  source_map : string option;
  sizes : sizes;
}
type compiled
type output_artifacts = private {
  pretty_uplc : string;
  compact_uplc : string;
  source_map : string;
  flat : bytes option;
  double_cbor_hex : string option;
  build_fingerprint : string;
  policy_identity : string;
  validator_name : string;
  residual_stamp : string;
}
type measurement = private {
  evidence : evidence;
  runtime_verdict : runtime_verdict;
  execution_cost : execution_cost;
  sizes : sizes;
}
type evaluation = Cabol_backend.Eval_reference.t

val backend_failure : string
val malformed_core : string
val parameter_error : string
val unsupported_validator : string
val canonical_envelope : string

(** Lane 50 (r2 R2): the FC05 factory envelope predicate, reused by the
    plain-[compile] contract-route hint gate so the hint only names a
    [--validator Claim/Cancel] command the factory envelope would admit. *)
val check_canonical_envelope : Basic_core.contract -> (unit, error) result
val error_to_string : error -> string
val compile_claim_source :
  filename:string -> source:string -> beneficiary:bytes -> deadline:Z.t ->
  minimum:Z.t -> (compiled, error) result

(** [compile_claim_source] with an explicit optimization request for this call (None = as before). *)
val compile_claim_source_with :
  requested_optimization:Cabol_common.Optimization_level.t option ->
  filename:string -> source:string -> beneficiary:bytes -> deadline:Z.t ->
  minimum:Z.t -> (compiled, error) result
val compile_cancel_source :
  filename:string -> source:string -> custodian:bytes ->
  (compiled, error) result

(** [compile_cancel_source] with an explicit optimization request for this call (None = as before). *)
val compile_cancel_source_with :
  requested_optimization:Cabol_common.Optimization_level.t option ->
  filename:string -> source:string -> custodian:bytes ->
  (compiled, error) result
val compile_outcome : compiled -> Cabol_backend.Compile.compile_outcome
val validator_kind : compiled -> validator
val artifact_evidence : compiled -> evidence
val output_artifacts :
  ?emit_flat:bool -> compiled -> (output_artifacts, string) result
val flat_measure : string -> (bytes, string) result
val evaluate_data :
  compiled -> Cabol_uplc.Uplc_ast.data -> (evaluation, error) result
val measure_data :
  compiled -> Cabol_uplc.Uplc_ast.data -> (measurement, error) result
