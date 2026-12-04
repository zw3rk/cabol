(** Deterministic honesty report for the three Karda fixture flagships. *)

type flagship = FC01 | FC03 | FC05

type decision = Accept | Reject

type artifact_size = Available of int | Unavailable of string

type source_map_metrics = {
  byte_size : int;
  source_count : int;
  name_count : int;
  mapping_segment_count : int;
}

type source_map = Present of source_map_metrics | Unavailable of string

type exunits = Measured of { cpu : int; memory : int } | Uncosted of string

type ceiling_metric =
  | Text
  | Compact
  | Flat
  | Double_cbor
  | Source_map

type ceiling_status =
  | Within of { actual : int; ceiling : int }
  | Exceeded of { actual : int; ceiling : int }
  | Optional_unavailable of string

type ceiling_check = {
  metric : ceiling_metric;
  status : ceiling_status;
}

type ceilings = {
  text_bytes : int;
  compact_bytes : int;
  flat_bytes : int;
  double_cbor_bytes : int;
  source_map_bytes : int;
}

type t = {
  flagship : flagship;
  scenario : string;
  honesty_mode : string;
  observed_decision : decision;
  expected_decision : decision;
  expected_decision_agrees : bool;
  uplc_text_bytes : int;
  uplc_compact_text_bytes : artifact_size;
  flat_serialized : artifact_size;
  double_cbor : artifact_size;
  source_map : source_map;
  build_fingerprint : string;
  exunits : exunits;
  tool : string;
  detected_version : string;
  supported_target : string;
  protocol_target : string;
  cost_model : string;
  execution_input : string;
}

(** Language-owned in-process witness for one immutable backend artifact and
    its measured report.  The representation is intentionally abstract: a
    caller can obtain a witness only by measuring an artifact through
    [make_evidence], then validate that exact artifact later.  This is byte
    provenance, not a cryptographic provenance claim. *)
type evidence

val string_of_flagship : flagship -> string
val string_of_decision : decision -> string
val string_of_ceiling_metric : ceiling_metric -> string
val string_of_artifact_size : artifact_size -> string
val string_of_source_map : source_map -> string
val string_of_exunits : exunits -> string

val make :
  ?pluc_path:string ->
  flagship:flagship ->
  scenario:string ->
  expected:decision ->
  Cabol_backend.Backend_artifacts.t ->
  Cabol_backend.Eval_reference.t ->
  (t, string) result

val make_evidence :
  ?pluc_path:string ->
  flagship:flagship ->
  scenario:string ->
  expected:decision ->
  Cabol_backend.Backend_artifacts.t ->
  Cabol_backend.Eval_reference.t ->
  (evidence, string) result

val report : evidence -> t

(** Return the witness report only when every identity-bearing artifact field
    matches exactly, including optional raw text/map bytes and residual mode. *)
val validate_evidence :
  evidence -> Cabol_backend.Backend_artifacts.t -> (t, string) result

(** Validate and summarize Source Map v3 JSON without reconstructing its
    source/name indices. Invalid maps are represented as [Unavailable]. *)
val source_map_of_text : string -> source_map

val ceilings : flagship -> ceilings
val ceiling_checks : t -> ceiling_check list
val string_of_ceiling_check : ceiling_check -> string

val to_compact_json : t -> string
val to_text : t -> string
