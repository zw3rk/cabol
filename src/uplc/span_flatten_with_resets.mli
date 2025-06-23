(** Flatten span trees with proper reset mappings
    
    This module converts hierarchical span trees to linear mappings
    including reset points between child spans.
*)

open Span_tree
open Position_tracker

(** Flattened mapping with reset information *)
type flattened_mapping = {
  mapping: mapping option;  (* None for reset mappings *)
  is_reset: bool;
  position: Span_tree.position;
}

(** Convert span tree to mappings with resets *)
val flatten_with_resets : span -> flattened_mapping list

(** Convert to position tracker mappings *)
val to_position_mappings : flattened_mapping list -> mapping list