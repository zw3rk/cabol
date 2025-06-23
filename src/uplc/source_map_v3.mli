(** Source Map v3 format generator 
    
    Generates standard JavaScript Source Map v3 format with VLQ-encoded mappings
*)

open Position_tracker

(** Generate a v3 source map from position mappings *)
val generate : 
  input_file:string -> 
  output_file:string -> 
  mappings:mapping list -> 
  string

(** Convert position mappings to VLQ segments *)
val mappings_to_segments : mapping list -> int list list list