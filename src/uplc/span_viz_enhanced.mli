(** Enhanced span visualization with proper color management
    
    This module provides visualization of span trees with colors for
    all spans (including no-loc spans) and proper color boundaries.
*)

open Span_tree

(** Color information for a span *)
type span_color_info = {
  span: span;
  color: string;
  color_index: int;
}

(** Build color information for all spans in a tree *)
val build_span_colors : span -> span_color_info list

(** Generate colored text with span boundaries *)
val colorize_with_spans : string -> span_color_info list -> string

(** Print span tree with color legend *)
val print_span_tree_with_colors : span -> unit