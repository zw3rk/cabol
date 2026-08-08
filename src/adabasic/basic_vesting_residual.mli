(** Canonical A4f FC01 vesting fixture seam.

    The signer list, beneficiary, lower validity bound, and deadline are
    fixture-injected and embedded in the generated program.  The [ctx]
    parameter is intentionally ignored.  This module does not decode live
    ScriptContext signatories or validity intervals and is not deployment-ready
    general vesting. *)

type error = Syntax.error

val unknown_validator : string
val unsupported_purpose : string
val fixture_arity : string
val fixture_nominal_mismatch : string
val residual_bound_exceeded : string
val unsupported_core_expression : string
val unsupported_core_statement : string
val malformed_core : string
val fixture_missing_signer_present : string
val fixture_missing_validity : string
val fixture_time_range : string
val backend_failure : string
val validity_starts_at_or_after_arity : string
val validity_starts_at_or_after_lower_type : string
val validity_starts_at_or_after_deadline_type : string
val validity_starts_at_or_after_function_collision : string

val error_to_string : error -> string

type prepared = private {
  contract : Basic_core.contract;
  validator : Basic_core.validator;
  source_filename : string;
  source_content : string;
  list_type_name : string;
  declared_max : Z.t;
  signer_bytes : string list;
  beneficiary_bytes : string;
  validity_lower : Z.t;
  deadline : Z.t;
}

type lowering = private {
  program : Cabol_cps.Cps_ast.program;
  source_map_locs : Cabol_backend.Backend_input.source_map_locs;
}

type compiled = private {
  prepared : prepared;
  lowering : lowering;
  input : Cabol_backend.Backend_input.t;
  config : Cabol_backend.Backend_config.t;
  outcome : Cabol_backend.Compile.compile_outcome;
}

val check_source : filename:string -> string -> (Basic_core.contract, error) result

val prepare_source :
  ?validator:string -> filename:string -> source:string ->
  Basic_eval.value list -> (prepared, error) result

val prepare_core :
  ?validator:string -> filename:string -> source:string ->
  Basic_core.contract -> Basic_eval.value list -> (prepared, error) result

val lower : prepared -> (lowering, error) result

val lower_core :
  ?validator:string -> filename:string -> source:string ->
  Basic_core.contract -> Basic_eval.value list -> (lowering, error) result

val backend_input : prepared -> lowering -> Cabol_backend.Backend_input.t
val backend_config : unit -> Cabol_backend.Backend_config.t

val compile_prepared : prepared -> (compiled, error) result

val compile_source :
  ?validator:string -> filename:string -> source:string ->
  Basic_eval.value list -> (compiled, error) result

val compile_core :
  ?validator:string -> filename:string -> source:string ->
  Basic_core.contract -> Basic_eval.value list -> (compiled, error) result

val evaluate_compiled : compiled -> Cabol_backend.Eval_reference.t

val compile_and_evaluate :
  ?validator:string -> filename:string -> source:string ->
  Basic_eval.value list ->
  (compiled * Cabol_backend.Eval_reference.t, error) result
