(** Parameterised flagship honesty-envelope core shared by the language
    frontends (M61, controller-full-code-review-2026-09-12).

    Since the DEBT-SURF1 de-duplication the pluc transport — subprocess with
    timeout, argv construction, cost-line parsing, and the
    text/compact/flat/double-CBOR size metrics — already lives in
    [Pluc_process].  This module adds the canonical envelope vocabulary and
    decision arithmetic above that harness so each lane's pinned
    [Flagship_envelope] facade maps its language-spelled interface onto one
    shared implementation instead of drifting private copies.  Lanes that
    need no further vocabulary can alias [size] and [exunits] directly.

    Deliberately lane-side (pinned public interfaces and per-language
    policy): flagship/decision vocabulary spellings, ceiling tables,
    fixture tables, report records, JSON/text codecs, and each lane's
    evaluation orchestration.  Karda additionally keeps its own lenient
    Source Map v3 metrics decoder — it tolerates empty mapping segments,
    requires the [file] field, and pins its own diagnostic vocabulary.
    That is a recorded divergence from the canonical
    [Source_map_v3_reader] validation (see REMEDIATION-LOG M61), left
    lane-side rather than silently unified. *)

(** Canonical artifact size vocabulary; identical to [Pluc_process.size]. *)
type size = Pluc_process.size = Available of int | Unavailable of string

(** Canonical execution-units vocabulary for envelope reports. *)
type exunits = Measured of { cpu : int; memory : int } | Uncosted of string

(** Canonical strict Source Map v3 metrics (over [Source_map_v3_reader]). *)
type source_map_metrics = {
  byte_count : int;
  source_count : int;
  name_count : int;
  segment_count : int;
}

(** Ceiling verdict for an available numeric metric. *)
type ceiling_verdict = Within | Exceeded

(** [check_ceiling ~ceiling ~actual] is [Within] iff [actual <= ceiling]. *)
val check_ceiling : ceiling:int -> actual:int -> ceiling_verdict

(** [check_optional_ceiling ~ceiling size] applies [check_ceiling] to an
    available size and keeps [Unavailable] reasons explicit, so an optional
    metric never enters the numeric comparison. *)
val check_optional_ceiling :
  ceiling:int -> size -> (ceiling_verdict, string) result

(** [validate_source_map text] fully validates a Source Map v3 JSON document
    (including every mapping segment) and rejects zero-segment maps. *)
val validate_source_map : string -> (source_map_metrics, string) result

(** [mapped_source_map_names text] returns the entries in [names] that are
    referenced by validated five-field mapping segments. *)
val mapped_source_map_names : string -> (string list, string) result
