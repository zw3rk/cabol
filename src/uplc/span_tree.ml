(** Hierarchical span tree for source mapping *)

open Cabol_common

type position = {
  line: int;
  column: int;
}

type span = {
  start_pos: position;
  mutable end_pos: position;
  source_loc: Ast.loc option;
  name: string option;
  mutable children: span list;
  mutable parent: span option;
}

let create_span ?source_loc ?name start_pos end_pos = {
  start_pos;
  end_pos;
  source_loc;
  name;
  children = [];
  parent = None;
}

let add_child ~parent ~child =
  (* Update parent's children list *)
  parent.children <- parent.children @ [child];
  (* Set child's parent reference *)
  child.parent <- Some parent

let position_before p1 p2 =
  p1.line < p2.line || (p1.line = p2.line && p1.column < p2.column)

let position_equal p1 p2 =
  p1.line = p2.line && p1.column = p2.column

let position_in_span pos span =
  (position_before span.start_pos pos || position_equal span.start_pos pos) &&
  (position_before pos span.end_pos || position_equal pos span.end_pos)

let spans_at_position root pos =
  let rec collect acc span =
    if position_in_span pos span then
      let acc' = span :: acc in
      List.fold_left collect acc' span.children
    else
      acc
  in
  collect [] root |> List.rev

let rec pp_span_tree fmt span =
  let pp_loc fmt = function
    | None -> Format.fprintf fmt "no-loc"
    | Some loc -> Format.fprintf fmt "%s:%d:%d-%d:%d" 
        loc.Ast.filename loc.Ast.line_start loc.Ast.col_start loc.Ast.line_end loc.Ast.col_end
  in
  let pp_name fmt = function
    | None -> ()
    | Some name -> Format.fprintf fmt " [%s]" name
  in
  Format.fprintf fmt "@[<v 2>Span %d:%d-%d:%d%a @ %a"
    span.start_pos.line span.start_pos.column
    span.end_pos.line span.end_pos.column
    pp_name span.name
    pp_loc span.source_loc;
  List.iter (fun child ->
    Format.fprintf fmt "@,";
    pp_span_tree fmt child
  ) span.children;
  Format.fprintf fmt "@]"

(** Flatten span tree to non-overlapping spans using a priority system *)
let flatten_spans root =
  (* Collect all spans with their nesting depth *)
  let rec collect_with_depth depth acc span =
    let acc' = (span, depth) :: acc in
    List.fold_left (collect_with_depth (depth + 1)) acc' span.children
  in
  let all_spans = collect_with_depth 0 [] root in
  
  (* Sort by start position, then by depth (deeper = higher priority) *)
  let sorted_spans = List.sort (fun (s1, d1) (s2, d2) ->
    let pos_cmp = compare (s1.start_pos.line, s1.start_pos.column) 
                          (s2.start_pos.line, s2.start_pos.column) in
    if pos_cmp <> 0 then pos_cmp
    else compare d2 d1  (* Higher depth first *)
  ) all_spans in
  
  (* Build non-overlapping spans *)
  let rec build_segments current_pos acc = function
    | [] -> List.rev acc
    | (span, _depth) :: rest ->
        if position_before current_pos span.start_pos then
          (* Gap before this span - skip it *)
          build_segments span.start_pos acc ((span, _depth) :: rest)
        else if position_before current_pos span.end_pos then
          (* This span extends past current position *)
          let segment = {
            span with
            start_pos = current_pos;
            children = []  (* Flattened spans have no children *)
          } in
          (* Find next boundary (either this span's end or next span's start) *)
          let next_boundary = match rest with
            | [] -> span.end_pos
            | (next_span, _) :: _ ->
                if position_before next_span.start_pos span.end_pos &&
                   position_before current_pos next_span.start_pos then
                  next_span.start_pos
                else
                  span.end_pos
          in
          let segment = { segment with end_pos = next_boundary } in
          build_segments next_boundary (segment :: acc) rest
        else
          (* This span is entirely before current position, skip it *)
          build_segments current_pos acc rest
  in
  
  build_segments { line = 1; column = 0 } [] sorted_spans