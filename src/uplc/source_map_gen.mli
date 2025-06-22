(** Generate source maps from position mappings *)

(** Generate source map JSON from mappings *)
val generate : 
  input_file:string -> 
  output_file:string -> 
  mappings:Position_tracker.mapping list -> 
  string