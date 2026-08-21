(** Source Map v3 format {b writer} (generator).

    Generates standard JavaScript Source Map v3 format with VLQ-encoded
    mappings. The decoding half lives in
    [Cabol_backend.Source_map_v3_reader]; the two deliberately no longer
    share the name [Source_map_v3] across libraries. *)

open Position_tracker

(** Generate a v3 source map from position mappings *)
val generate : 
  input_file:string -> 
  output_file:string -> 
  mappings:mapping list -> 
  string

(** Convert position mappings to VLQ segments *)
val mappings_to_segments : mapping list -> int list list list