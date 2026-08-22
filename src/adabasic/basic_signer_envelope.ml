(** Deterministic A4c/A4d artifact and teaching-cost envelopes.

    The compiler path remains ordinary located source → checked Core →
    [Basic_signer_residual.compile_source] → shared backend.  This module is
    deliberately only an effect boundary around the already compiled
    artifact: no signer membership, threshold, or ScriptContext value is
    computed here. *)

module Signer_residual = Basic_signer_residual
module Backend_artifacts = Cabol_backend.Backend_artifacts
module Compile = Cabol_backend.Compile
module Eval_reference = Cabol_backend.Eval_reference
module Uplc_ast = Cabol_uplc.Uplc_ast
module Uplc_pp = Cabol_uplc.Uplc_pp

type flagship =
  | A4c_signer_present
  | A4d_fc03

let flagship_label = function
  | A4c_signer_present -> "AdaBasic A4c SIGNER_PRESENT"
  | A4d_fc03 -> "AdaBasic A4d FC03 pairwise 2-of-3"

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

type execution_cost =
  | Measured of measured_cost
  | Cost_unavailable of string

type measurement_error =
  | Missing_backend_artifacts
  | Unexpected_residual_mode of Backend_artifacts.residual_mode option

type error =
  | Compilation_error of Signer_residual.error
  | Measurement_error of measurement_error

let measurement_error_to_string = function
  | Missing_backend_artifacts ->
      "measurement: compiled result has no backend artifacts"
  | Unexpected_residual_mode mode ->
      Printf.sprintf "measurement: expected Fixture_residual, got %s"
        (match mode with
         | None -> "no residual mode"
         | Some mode -> Backend_artifacts.string_of_residual_mode mode)

let error_to_string = function
  | Compilation_error error -> Syntax.error_to_string error
  | Measurement_error error -> measurement_error_to_string error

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
  residual_mode : Backend_artifacts.residual_mode;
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

(* process_status / process_capture moved to [Basic_pluc_measurement] with
   the rest of the pluc harness (2026-08-22 dedup). *)

(* 2026-08-22 adversarial review S5: the pluc subprocess + cost-parsing
   harness that used to be duplicated here now lives once in
   [Basic_pluc_measurement] (operation-labeled run_pluc, cost-line parser,
   Data-constant spelling, unified timeout spelling). This module keeps its
   public types — they appear in the envelope record consumers match on —
   and delegates with small structural adapters. *)
module Pluc = Basic_pluc_measurement

let parse_cost_line line : measured_cost option =
  Option.map
    (fun (cost : Pluc.measured_cost) -> { cpu = cost.cpu; memory = cost.memory })
    (Pluc.parse_cost_line line)

let flat_encode uplc_text : (bytes, string) result =
  Pluc.flat_encode uplc_text

let availability_of_option ~missing = function
  | Some value -> Available value
  | None -> Unavailable missing

let measure_cost uplc_text context : execution_cost =
  match Pluc.measure_cost uplc_text context with
  | Pluc.Measured cost -> Measured { cpu = cost.cpu; memory = cost.memory }
  | Pluc.Cost_unavailable reason -> Cost_unavailable reason


let runtime_verdict artifacts context : runtime_verdict =
  match Eval_reference.evaluate_validator_with_data artifacts context with
  | Eval_reference.Success value ->
      (match value with
       | Eval_reference.VConst Uplc_ast.Unit -> Unit_success
       | _ -> Unsupported "reference evaluator returned non-unit success")
  | Eval_reference.Failure message -> Real_failure message
  | Eval_reference.Unsupported message -> Unsupported message

let honesty =
  {
    actual_script_context_data_supplied = true;
    fixture_signer_values_embedded = true;
    live_context_signer_decode = false;
    general_n_of_m = false;
    deployment_cost_model_pin = false;
    deployment_cost_model_label =
      "absent: pluc 0.2.0 teaching measure, not a deployment/cost-model pin";
    residual_context_limitation =
      "the current Fixture_residual ignores ctx; signer values are fixture-injected";
    limitations =
      [ "actual ScriptContext Data argument supplied";
        "fixture signer values embedded";
        "live context signer decode: false";
        "general N-of-M: false";
        "deployment/cost-model pin: absent (pluc 0.2.0 teaching measure)" ];
  }

let measure_compiled flagship ~context
    (compiled : Signer_residual.compiled) : (t, measurement_error) result =
  match compiled.outcome.Compile.artifacts with
  | None -> Error Missing_backend_artifacts
  | Some artifacts ->
      (match artifacts.residual_mode with
       | Some Backend_artifacts.Fixture_residual ->
      let flat_result = flat_encode artifacts.Backend_artifacts.uplc_text in
      let flat_uplc_bytes, double_cbor_bytes =
        match flat_result with
        | Error reason -> (Unavailable reason, Unavailable reason)
        | Ok flat_bytes ->
            let double_cbor_hex =
              Cabol_common.Cip57.double_cbor_wrap_hex flat_bytes
            in
            if String.length double_cbor_hex mod 2 <> 0 then
              ( Available (Bytes.length flat_bytes),
                Unavailable "double-CBOR wrapper produced odd hex length" )
            else
              ( Available (Bytes.length flat_bytes),
                Available (String.length double_cbor_hex / 2) )
      in
      let runtime_verdict = runtime_verdict artifacts context in
      let execution_cost =
        match runtime_verdict with
        | Unit_success -> measure_cost artifacts.uplc_text context
        | Real_failure _ ->
            Cost_unavailable
              "not measured: compiled UPLC returned a real Failure"
        | Unsupported _ ->
            Cost_unavailable
              "not measured: compiled UPLC evaluation was unsupported"
      in
      Ok
        {
          flagship;
          flagship_label = flagship_label flagship;
          residual_mode = Backend_artifacts.Fixture_residual;
          build_fingerprint = artifacts.build_fingerprint;
          uplc_pretty_text_bytes = String.length artifacts.uplc_text;
          uplc_compact_text_bytes =
            availability_of_option ~missing:"backend emitted no compact UPLC text"
              (Option.map String.length artifacts.uplc_compact_text);
          flat_uplc_bytes;
          double_cbor_bytes;
          source_map_json_bytes =
            availability_of_option ~missing:"backend emitted no source-map JSON"
              (Option.map String.length artifacts.source_map_v3);
          runtime_verdict;
          execution_cost;
          honesty;
        }
       | mode -> Error (Unexpected_residual_mode mode))

let measure_source ?validator ~flagship ~filename ~source ~arguments ~context () =
  match Signer_residual.compile_source ?validator ~filename ~source arguments with
  | Error error -> Error (Compilation_error error)
  | Ok compiled ->
      (match measure_compiled flagship ~context compiled with
       | Ok envelope -> Ok envelope
       | Error error -> Error (Measurement_error error))
