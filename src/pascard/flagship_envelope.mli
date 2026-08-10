(** Native PasCard flagship artifact and cost honesty envelopes. *)

type flagship = Fc01 | Fc03 | Fc05
type expectation = Accept | Reject

type metric =
  | Measured_bytes of int
  | Unavailable_bytes of string

type source_map_metrics = {
  byte_count : int;
  source_count : int;
  name_count : int;
  decoded_vlq_segments : int;
}

type source_map_status =
  | Source_map_present of source_map_metrics
  | Source_map_unavailable of string
  | Source_map_invalid of string

type artifact_metrics = {
  pretty_text_bytes : metric;
  compact_text_bytes : metric;
  flat_bytes : metric;
  double_cbor_bytes : metric;
  source_map : source_map_status;
}

type ceiling_status =
  | Within_ceiling
  | Ceiling_exceeded of { observed : int; ceiling : int }
  | Ceiling_unavailable of string

type ceilings = {
  pretty_text : int;
  compact_text : int;
  flat : int;
  double_cbor : int;
}

type ceiling_checks = {
  pretty_text : ceiling_status;
  compact_text : ceiling_status;
  flat : ceiling_status;
  double_cbor : ceiling_status;
}

type observation =
  | Observed_accept
  | Observed_reject of string
  | Observed_evaluation_error of string

type pluc_cost =
  | Measured_cost of { cpu : int; memory : int }
  | Uncosted of string

type available_report = {
  flagship : flagship;
  scenario : string;
  route : string;
  residual_mode : string;
  residual_stamp : string;
  expected : expectation;
  observed : observation;
  agreement : bool;
  artifact : artifact_metrics;
  build_fingerprint : string;
  ceilings : ceilings;
  ceiling_checks : ceiling_checks;
  fixture_script_context_data : string;
  pluc_version : string option;
  supported_plc_target : string;
  plutus_version : string;
  purpose : string;
  provisional_units : string;
  cost : pluc_cost;
}

type unavailable_report = {
  flagship : flagship;
  scenario : string;
  reason : string;
}

type report =
  | Native_report of available_report
  | Unavailable_report of unavailable_report

val fc01_source : string
val fc03_source : string

val flagship_name : flagship -> string
val expectation_name : expectation -> string
val observation_name : observation -> string
val residual_route : string

(** Parse and conservatively validate a Source Map v3 JSON document. *)
val validate_source_map_v3 : string -> (source_map_metrics, string) result

(** Return the entries in [names] that are referenced by validated five-field
    mapping segments.  Names that are merely present in the names array are
    not returned. *)
val mapped_source_map_names : string -> (string list, string) result

val parse_cost_line : string -> (int * int) option

val check_ceiling_status : ceiling:int -> metric -> ceiling_status

(** Inspect only the ordinary artifact fields. This does not create a native
    flagship report or assign a route, residual label, or cost. *)
val inspect_artifact : Cabol_backend.Backend_artifacts.t -> artifact_metrics

val admit_artifact : artifact_metrics -> (unit, string) result

val flat_encode :
  ?command:string -> ?timeout_seconds:float -> string -> (bytes, string) result

val flat_encode_validated :
  ?command:string -> ?timeout_seconds:float -> string -> (bytes, string) result

val pluc_info :
  ?command:string -> unit -> string option * string

val cost_with_data :
  ?command:string -> ?timeout_seconds:float -> data:string -> string -> pluc_cost

(** Measure only the exact canonical source for the selected native flagship.
    The Data argument must come from [Sc_fixture.to_script_context_data]. *)
val measure :
  flagship:flagship ->
  scenario:string ->
  expected:expectation ->
  source:string ->
  fixture_data:Cabol_uplc.Uplc_ast.data ->
  (report, string) result

val unavailable_fc05 : scenario:string -> report

val to_json : report -> string
val to_text : report -> string
