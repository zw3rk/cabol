(** Total, validated {b decoder} for Source Map v3 JSON artifacts.

    The generating half lives in [Cabol_uplc.Source_map_v3_writer]; the
    two deliberately no longer share the name [Source_map_v3] across
    libraries. [Cabol_backend.Source_map_v3_reader] is the sole decoder; the former
    [Source_map_v3] alias is removed.

    Only names referenced by decoded five-field mapping segments appear in
    [mapped_names]; names merely retained in the JSON [names] array do
    not. *)

type empty_policy = Allow_empty | Require_nonempty

type stats = {
  byte_count : int;
  source_count : int;
  name_count : int;
  segment_count : int;
  located_segment_count : int;
  named_segment_count : int;
  distinct_mapped_name_count : int;
}

type named_mapping = {
  name : string;
  source : string;
  original_line : int;
  original_column : int;
}

type decoded = {
  stats : stats;
  named_mappings : named_mapping list;
  (** One record, in generated-map order, for every valid five-field segment.
      Records are raw evidence and are not deduplicated. Coordinates are
      Source Map v3 zero-based original coordinates. *)
  mapped_names : string list;
  (** Sorted, deduplicated names projected from [named_mappings]. *)
}

type error = { code : string; message : string }

(** [decode ~empty_policy text] validates the complete JSON document and every
    mapping segment before returning evidence. Generated columns reset on each
    generated line; source, original-position, and name deltas persist across
    lines. Duplicate top-level fields are rejected.

    Error codes are stable within the [SMAP-E001]--[SMAP-E021] namespace;
    messages add actionable field or generated-line/segment context. The
    default [Allow_empty] policy accepts a valid map with zero segments, while
    [Require_nonempty] rejects it with [SMAP-E018]. *)
val decode :
  ?empty_policy:empty_policy -> string -> (decoded, error) result

(** [validate_generated_text ~generated_text text] performs the complete
    [decode] validation and also requires every mapping segment's generated
    line and column to exist in the exact emitted document. Columns are byte
    offsets and may point exactly at the end of a line. A final newline creates
    a final empty generated line. Generated-line and generated-column failures
    use stable codes [SMAP-E020] and [SMAP-E021]. *)
val validate_generated_text :
  ?empty_policy:empty_policy ->
  generated_text:string ->
  string ->
  (decoded, error) result

(** Render a stable code followed by its diagnostic message. *)
val error_to_string : error -> string
