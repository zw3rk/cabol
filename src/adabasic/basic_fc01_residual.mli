(** A4h checked-source live-context FC01 residual compiler. *)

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
  list_type_name : string;
  max_signatories : int;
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

type measurement = private {
  evidence : evidence;
  runtime_verdict : runtime_verdict;
  execution_cost : execution_cost;
  sizes : sizes;
}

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

type evaluation = Cabol_backend.Eval_reference.t

val parameter_error : string
val malformed_core : string
val canonical_envelope : string

(** Lane 50 (r2 R2): the FC01 vesting envelope predicate, reused by the
    plain-[compile] contract-route hint gate so the hint only names a
    [--validator Vesting] command the vesting envelope would admit (a lone
    validator that is not exactly Claim never admits it). *)
val exact_envelope :
  Basic_core.contract -> (string * int * Basic_core.validator, error) result
val unsupported_validator : string
val bound_error : string
val backend_failure : string
val specialize_error : string
val error_to_string : error -> string

val compile_source :
  filename:string -> source:string -> beneficiary:bytes -> deadline:Z.t ->
  (compiled, error) result

(** [compile_source] with an explicit optimization request for this call (None = as before). *)
val compile_source_with :
  requested_optimization:Cabol_common.Optimization_level.t option ->
  filename:string -> source:string -> beneficiary:bytes -> deadline:Z.t ->
  (compiled, error) result

val compile_outcome : compiled -> Cabol_backend.Compile.compile_outcome

val artifact_evidence : compiled -> evidence
val output_artifacts :
  ?emit_flat:bool -> compiled -> (output_artifacts, string) result
val evaluate_data :
  compiled -> Cabol_uplc.Uplc_ast.data -> (evaluation, error) result
val measure_data :
  compiled -> Cabol_uplc.Uplc_ast.data -> (measurement, error) result
