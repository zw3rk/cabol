(** Convert hierarchical span trees to linear source map format *)

open Span_tree

(** Convert span position to position tracker position *)
let span_pos_to_tracker_pos sp =
  { Position_tracker.line = sp.Span_tree.line; column = sp.Span_tree.column }

(** Convert a flattened span to a mapping *)
let span_to_mapping span =
  Option.map (fun loc ->
    {
      Position_tracker.generated_pos = span_pos_to_tracker_pos span.start_pos;
      source_loc = loc;
      name = span.name;
    }
  ) span.source_loc

(** Convert a span tree to position tracker mappings *)
let span_tree_to_mappings root =
  (* Flatten the span tree first *)
  let flattened = flatten_spans root in
  
  (* Convert each span to a mapping, filtering out those without source locations *)
  List.filter_map span_to_mapping flattened

(** Generate source map from span tree *)
let generate_source_map ~sources ~span =
  let mappings = span_tree_to_mappings span in
  
  (* For now, use the first source as input and output files *)
  let input_file = match sources with
    | [] -> "unknown.cbl"
    | h :: _ -> h
  in
  let output_file = "output.uplc" in
  
  (* Generate using the available function *)
  Source_map_gen.generate ~input_file ~output_file ~mappings