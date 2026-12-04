(** Test-only honest dual-artifact vesting claim/refund portfolio.

    [build] is the only admission entry point. It admits the two fixed Wirth
    programs, retains and reuses one first artifact for all scenarios of each
    leg, and performs one additional compile only for deterministic comparison.
    It then evaluates the fixed ScriptContext matrix against those retained
    artifacts. *)

type expectation = Accept | Reject

type observation =
  | Observed_accept
  | Observed_reject of string
  | Observed_evaluation_error of string

type source_map_status = private
  | Source_map_present of { text : string; byte_count : int }
  | Source_map_unavailable of string

type byte_sizes = private {
  uplc_text_bytes : int;
  uplc_compact_text_bytes : int option;
}

type deterministic_proof = private {
  repeated_compile_matches : bool;
  compared_fields : string list;
}

type structural_report = Cabol_backend.Backend_artifacts.structural_report

type artifact = private {
  uplc_text : string;
  uplc_compact_text : string option;
  source_map : source_map_status;
  structural_report : structural_report;
  build_fingerprint : string;
  residual_mode : string;
  residual_stamp : string;
  byte_sizes : byte_sizes;
}

type scenario = private {
  label : string;
  expected : expectation;
  observed : observation;
  agreement : bool;
  artifact_fingerprint : string;
  signatories : string list;
  validity_lower : int;
  script_context_data : string;
}

type leg = private {
  label : string;
  name : string;
  source : string;
  formatted_source : string;
  route : string;
  plan_label : string;
  artifact : artifact;
  deterministic_compilation : deterministic_proof;
  scenarios : scenario list;
}

type t = private {
  portfolio_label : string;
  representation_label : string;
  action_dispatch : bool;
  explanation : string;
  claim : leg;
  refund : leg;
}

val claim_source : string
val refund_source : string
val source_map_unavailable_reason : string
val build : unit -> (t, string) result
val to_json : t -> string
val to_text : t -> string
