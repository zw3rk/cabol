(** Enhanced span visualization with proper color management *)

open Span_tree
open Printf

type span_color_info = {
  span: span;
  color: string;
  color_index: int;
}

(** ANSI colors *)
let colors = [|
  "\027[91m"; (* bright red *)
  "\027[92m"; (* bright green *)
  "\027[93m"; (* bright yellow *)
  "\027[94m"; (* bright blue *)
  "\027[95m"; (* bright magenta *)
  "\027[96m"; (* bright cyan *)
  "\027[31m"; (* red *)
  "\027[32m"; (* green *)
  "\027[33m"; (* yellow *)
  "\027[34m"; (* blue *)
  "\027[35m"; (* magenta *)
  "\027[36m"; (* cyan *)
|]

let reset = "\027[0m"
let get_color idx = colors.(idx mod Array.length colors)

(** Build color information for all spans in a tree *)
let build_span_colors root =
  let color_idx = ref 0 in
  let rec traverse span =
    let color = get_color !color_idx in
    incr color_idx;
    let info = { span; color; color_index = !color_idx - 1 } in
    info :: List.concat_map traverse span.children
  in
  traverse root

(** Find the most specific (deepest) span at a position *)
let find_deepest_span_at pos color_infos =
  let candidates = List.filter (fun info ->
    position_in_span pos info.span
  ) color_infos in
  (* Sort by depth (more nested = higher priority) *)
  let sorted = List.sort (fun a b ->
    (* Smaller spans (more specific) come first *)
    let size_a = (a.span.end_pos.line - a.span.start_pos.line) * 1000 +
                 (a.span.end_pos.column - a.span.start_pos.column) in
    let size_b = (b.span.end_pos.line - b.span.start_pos.line) * 1000 +
                 (b.span.end_pos.column - b.span.start_pos.column) in
    compare size_a size_b
  ) candidates in
  match sorted with
  | [] -> None
  | h :: _ -> Some h

(** Generate colored text with span boundaries *)
let colorize_with_spans text color_infos =
  let lines = String.split_on_char '\n' text in
  let colored_lines = List.mapi (fun line_idx line ->
    let line_num = line_idx + 1 in
    let buffer = Buffer.create (String.length line * 2) in
    
    (* Process each character *)
    let rec process_chars col =
      if col < String.length line then begin
        let pos = { line = line_num; column = col } in
        
        (* Find active span at this position *)
        match find_deepest_span_at pos color_infos with
        | None -> 
            Buffer.add_char buffer line.[col];
            process_chars (col + 1)
        | Some info ->
            (* Find extent of this span on current line *)
            let rec find_span_end c =
              if c >= String.length line then c
              else
                let next_pos = { line = line_num; column = c } in
                match find_deepest_span_at next_pos color_infos with
                | Some next_info when next_info.color_index = info.color_index -> 
                    find_span_end (c + 1)
                | _ -> c
            in
            let span_end = find_span_end (col + 1) in
            
            (* Add colored segment *)
            Buffer.add_string buffer info.color;
            Buffer.add_substring buffer line col (span_end - col);
            Buffer.add_string buffer reset;
            
            process_chars span_end
      end
    in
    
    process_chars 0;
    Buffer.contents buffer
  ) lines in
  
  String.concat "\n" colored_lines

(** Print span tree with color legend *)
let print_span_tree_with_colors root =
  let color_infos = build_span_colors root in
  
  printf "Span Tree with Colors:\n";
  printf "====================\n\n";
  
  (* Print tree structure *)
  let rec print_tree indent info =
    let span = info.span in
    printf "%s%s[Span %d:%d-%d:%d]%s" 
      indent
      info.color
      span.start_pos.line span.start_pos.column
      span.end_pos.line span.end_pos.column
      reset;
    
    (* Print source location or no-loc *)
    (match span.source_loc with
     | Some loc -> 
         printf " → %s:%d:%d" 
           loc.Cabol_common.Ast.filename loc.Cabol_common.Ast.line_start loc.Cabol_common.Ast.col_start
     | None -> 
         printf " → [no source location]");
    
    (* Print name if present *)
    (match span.name with
     | Some n -> printf " (%s)" n
     | None -> ());
    
    printf "\n";
    
    (* Print children *)
    let child_infos = List.filter (fun ci ->
      match ci.span.parent with
      | Some p -> p == span
      | None -> false
    ) color_infos in
    List.iter (print_tree (indent ^ "  ")) child_infos
  in
  
  (* Find root info *)
  match List.find_opt (fun info -> info.span.parent = None) color_infos with
  | Some root_info -> print_tree "" root_info
  | None -> printf "No root span found\n"