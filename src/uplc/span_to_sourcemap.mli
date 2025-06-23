(** Convert hierarchical span trees to linear source map format
    
    This module flattens the hierarchical span representation into
    the linear mapping format required by source maps.
*)

open Span_tree
open Position_tracker

(** Convert a span tree to position tracker mappings *)
val span_tree_to_mappings : span -> mapping list

(** Generate source map from span tree *)
val generate_source_map : 
  sources:string list ->
  span:span ->
  string