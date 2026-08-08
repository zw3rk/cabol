(** Bounded Source Map v3 parsing shared by PasCard evidence envelopes. *)

type parsed = {
  byte_count : int;
  source_count : int;
  name_count : int;
  decoded_vlq_segments : int;
  mapped_names : string list;
}

val parse : string -> (parsed, string) result
