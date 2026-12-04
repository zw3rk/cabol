module Pluc = Pluc_process
module Smap = Source_map_v3_reader

type size = Pluc.size = Available of int | Unavailable of string

type exunits = Measured of { cpu : int; memory : int } | Uncosted of string

type source_map_metrics = {
  byte_count : int;
  source_count : int;
  name_count : int;
  segment_count : int;
}

type ceiling_verdict = Within | Exceeded

let check_ceiling ~ceiling ~actual =
  if actual <= ceiling then Within else Exceeded

let check_optional_ceiling ~ceiling = function
  | Available actual -> Ok (check_ceiling ~ceiling ~actual)
  | Unavailable reason -> Error reason

let decode_strict text =
  Smap.decode ~empty_policy:Smap.Require_nonempty text

let validate_source_map text =
  match decode_strict text with
  | Error error -> Error (Smap.error_to_string error)
  | Ok parsed ->
      Ok
        { byte_count = parsed.stats.byte_count;
          source_count = parsed.stats.source_count;
          name_count = parsed.stats.name_count;
          segment_count = parsed.stats.segment_count }

let mapped_source_map_names text =
  match decode_strict text with
  | Error error -> Error (Smap.error_to_string error)
  | Ok parsed -> Ok parsed.mapped_names
