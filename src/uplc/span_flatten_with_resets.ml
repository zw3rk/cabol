(** Flatten span trees with proper reset mappings *)

open Span_tree
open Position_tracker

type flattened_mapping = {
  mapping: mapping option;
  is_reset: bool;
  position: Span_tree.position;
}

(** Convert span position to position tracker position *)
let span_pos_to_tracker_pos sp =
  { Position_tracker.line = sp.Span_tree.line; column = sp.Span_tree.column }

(** Flatten span tree with reset mappings *)
let flatten_with_resets root =
  let mappings = ref [] in
  
  let rec process_span span =
    (* Add start mapping if span has source location *)
    Option.iter (fun loc ->
      let m = {
        mapping = Some {
          Position_tracker.generated_pos = span_pos_to_tracker_pos span.start_pos;
          source_loc = loc;
          name = span.name;
        };
        is_reset = false;
        position = span.start_pos;
      } in
      mappings := m :: !mappings
    ) span.source_loc;
    
    (* Process children *)
    List.iter process_span span.children;
    
    (* Add reset mapping at end of span if it had a source location *)
    if span.source_loc <> None && span.parent <> None then
      let reset = {
        mapping = None;
        is_reset = true;
        position = span.end_pos;
      } in
      mappings := reset :: !mappings
  in
  
  process_span root;
  
  (* Sort by position *)
  List.sort (fun a b ->
    compare (a.position.line, a.position.column)
            (b.position.line, b.position.column)
  ) !mappings

(** Convert to position tracker mappings *)
let to_position_mappings flattened =
  List.filter_map (fun fm ->
    fm.mapping
  ) flattened