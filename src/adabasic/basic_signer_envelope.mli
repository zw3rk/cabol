(** Deterministic A4c/A4d artifact and teaching-cost envelopes.

    This module measures only the ordinary-source signer fixtures.  It keeps
    fixture argument injection in [Basic_signer_residual] and never decodes
    signers from the supplied ScriptContext Data. *)

type flagship =
  | A4c_signer_present
  | A4d_fc03

val flagship_label : flagship -> string

type availability =
  | Available of int
  | Unavailable of string

type runtime_verdict =
  | Unit_success
  | Real_failure of string
  | Unsupported of string

type measured_cost = {
  cpu : int;
  memory : int;
}

(** Parse exactly one [pluc --costs-stdout] cost line.  The accepted shape is
    [({cpu: N | mem: N})] with positive, bounded decimal integers. *)
val parse_cost_line : string -> measured_cost option

type execution_cost =
  | Measured of measured_cost
  | Cost_unavailable of string

type measurement_error =
  | Missing_backend_artifacts
  | Unexpected_residual_mode of
      Cabol_backend.Backend_artifacts.residual_mode option

type error =
  | Compilation_error of Basic_signer_residual.error
  | Measurement_error of measurement_error

val error_to_string : error -> string

type honesty = {
  actual_script_context_data_supplied : bool;
  fixture_signer_values_embedded : bool;
  live_context_signer_decode : bool;
  general_n_of_m : bool;
  deployment_cost_model_pin : bool;
  deployment_cost_model_label : string;
  residual_context_limitation : string;
  limitations : string list;
}

type t = {
  flagship : flagship;
  flagship_label : string;
  residual_mode : Cabol_backend.Backend_artifacts.residual_mode;
  build_fingerprint : string;
  uplc_pretty_text_bytes : int;
  uplc_compact_text_bytes : availability;
  flat_uplc_bytes : availability;
  double_cbor_bytes : availability;
  source_map_json_bytes : availability;
  runtime_verdict : runtime_verdict;
  execution_cost : execution_cost;
  honesty : honesty;
}

(** Measure a successful ordinary-source compilation with a real Data context.

    [arguments] are the opaque fixture values consumed by the A4c/A4d
    residual compiler.  [context] is independently supplied to both the
    reference evaluator and, for accepted programs, pluc. *)
val measure_source :
  ?validator:string ->
  flagship:flagship ->
  filename:string ->
  source:string ->
  arguments:Basic_eval.value list ->
  context:Cabol_uplc.Uplc_ast.data ->
  unit ->
  (t, error) result

(** Measure an already compiled result.  [Basic_signer_residual.compiled]
    values originate from [compile_source], so this is also useful when a
    caller wants to retain the compiler result alongside the envelope. *)
val measure_compiled :
  flagship ->
  context:Cabol_uplc.Uplc_ast.data ->
  Basic_signer_residual.compiled ->
  (t, measurement_error) result
