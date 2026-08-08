(** Private additive CLI tooling. *)

val run_plan : string list -> int

module For_test : sig
  type source_map_stats = {
    source_count : int;
    name_count : int;
    segment_count : int;
    located_segment_count : int;
    named_segment_count : int;
    distinct_mapped_name_count : int;
    mapped_names : string list;
  }

  val decode_source_map : string -> (source_map_stats, string) result
  val source_map_site_status : source_map_stats -> string -> string
  val semantic_checked_program : Checked.program -> string
  val require_source_map_locs : flagship:string -> 'a option -> ('a, string) result
end
