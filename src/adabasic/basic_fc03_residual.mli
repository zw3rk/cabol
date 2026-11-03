(** A4g-S4 checked-source live-context FC03 residual compiler. *)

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
  threshold : int;
  max_signatories : int;
      (** Enrolled live-list MAX (S=8). *)
  semantic_sites : site list;
  unemitted_sites : site list;
  generated_names : string list;
  generated_locations : site list;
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

type policy = { signer_a : bytes; signer_b : bytes; signer_c : bytes }

(** The exact-parameter shape check behind [compile_source]: FC03 requires
    exactly the three distinct policy identities as declared parameters.
    Exposed for the DEF-I-04 regression — the empty-parameter arm must
    return a located error, never raise. *)
val configured_parameters :
  Basic_core.binding list -> policy -> (unit, error) result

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

(** Lane 50 (r2 R2): the FC03 multisig validator-envelope predicate, reused
    by the plain-[compile] contract-route hint gate so the hint only names a
    [--validator Authorize] command the multisig envelope would admit. *)
val exact_validator : Basic_core.contract -> (Basic_core.validator, error) result
val unsupported_validator : string
val backend_failure : string
val error_to_string : error -> string

val compile_source :
  filename:string -> source:string -> signer_a:bytes -> signer_b:bytes ->
  signer_c:bytes -> (compiled, error) result

(** [compile_source] with an explicit optimization request for this call (None = as before). *)
val compile_source_with :
  requested_optimization:Cabol_common.Optimization_level.t option ->
  filename:string -> source:string -> signer_a:bytes -> signer_b:bytes ->
  signer_c:bytes -> (compiled, error) result

val compile_outcome : compiled -> Cabol_backend.Compile.compile_outcome

val artifact_evidence : compiled -> evidence
val output_artifacts :
  ?emit_flat:bool -> compiled -> (output_artifacts, string) result
val evaluate_data :
  compiled -> Cabol_uplc.Uplc_ast.data -> (evaluation, error) result
val measure_data :
  compiled -> Cabol_uplc.Uplc_ast.data -> (measurement, error) result
