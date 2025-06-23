(** Enhanced source map visualization with span boundary display
    
    This tool visualizes source maps with clear span boundaries and
    hierarchical structure when debugging is enabled.
*)

open Printf

(* ANSI color codes for terminal highlighting *)
module Colors = struct
  let reset = "\027[0m"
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
  
  let boundary_marker = "\027[90m" (* dark gray for boundaries *)
  let get_color idx = colors.(idx mod Array.length colors)
end

(* Read file contents *)
let read_file filename =
  let ic = open_in filename in
  let contents = really_input_string ic (in_channel_length ic) in
  close_in ic;
  contents

(* Split text into lines with line numbers *)
let lines_with_numbers text =
  let lines = String.split_on_char '\n' text in
  List.mapi (fun i line -> (i + 1, line)) lines

(* Simple JSON parser for source maps *)
module SimpleJson = struct
  let extract_field json field =
    let pattern = Printf.sprintf "\"%s\"[ \t\n\r]*:[ \t\n\r]*\"\\([^\"]+\\)\"" field in
    try
      let re = Str.regexp pattern in
      let _ = Str.search_forward re json 0 in
      Str.matched_group 1 json
    with Not_found -> ""
  
  let extract_array json field =
    let pattern = Printf.sprintf "\"%s\":\\s*\\[([^\\]]+)\\]" field in
    try
      let re = Str.regexp pattern in
      let _ = Str.search_forward re json 0 in
      let content = Str.matched_group 1 json in
      let string_re = Str.regexp "\"\\([^\"]+\\)\"" in
      let rec extract_strings s pos acc =
        try
          let _ = Str.search_forward string_re s pos in
          let str = Str.matched_group 1 s in
          let next_pos = Str.match_end () in
          extract_strings s next_pos (str :: acc)
        with Not_found -> List.rev acc
      in
      extract_strings content 0 []
    with Not_found -> []
end

(* Span information for visualization *)
type span_info = {
  start_col: int;
  end_col: int;
  source_line: int;
  color: string;
  depth: int;
}

(* Build span information from decoded mappings *)
let build_span_infos decoded_mappings =
  let spans = ref [] in
  let color_idx = ref 0 in
  let source_line_colors = Hashtbl.create 20 in
  let state = Vlq_decoder.create_decode_state () in
  
  List.iter (fun (line_idx, segments) ->
    state.Vlq_decoder.generated_col <- 0;
    let line_spans = ref [] in
    let prev_col = ref 0 in
    
    List.iter (fun (_vlq, values, _decoded) ->
      match Vlq_decoder.decode_mapping_segment state values with
      | Some _ ->
          let source_line = state.Vlq_decoder.source_line in
          let color = 
            try Hashtbl.find source_line_colors source_line
            with Not_found ->
              let c = Colors.get_color !color_idx in
              incr color_idx;
              Hashtbl.add source_line_colors source_line c;
              c
          in
          
          (* Create span from previous position to current *)
          if !prev_col < state.Vlq_decoder.generated_col then begin
            let new_span = {
              start_col = !prev_col;
              end_col = state.Vlq_decoder.generated_col;
              source_line = source_line;
              color = color;
              depth = 0
            } in
            line_spans := new_span :: !line_spans
          end;
          
          prev_col := state.Vlq_decoder.generated_col
      | None -> ()
    ) segments;
    
    if line_idx = 0 && !line_spans <> [] then
      spans := (line_idx, List.rev !line_spans) :: !spans
  ) decoded_mappings;
  
  List.rev !spans

(* Colorize text with span boundaries *)
let colorize_with_boundaries text spans =
  let sorted_spans = List.sort (fun s1 s2 -> 
    compare s1.start_col s2.start_col
  ) spans in
  
  let buffer = Buffer.create (String.length text * 2) in
  let pos = ref 0 in
  
  List.iter (fun span ->
    (* Add uncolored text before span *)
    if !pos < span.start_col && span.start_col <= String.length text then begin
      Buffer.add_substring buffer text !pos (span.start_col - !pos);
      pos := span.start_col
    end;
    
    (* Add colored span with boundaries *)
    if !pos < span.end_col && span.end_col <= String.length text then begin
      Buffer.add_string buffer Colors.boundary_marker;
      Buffer.add_string buffer "[";
      Buffer.add_string buffer Colors.reset;
      Buffer.add_string buffer span.color;
      Buffer.add_substring buffer text !pos (span.end_col - !pos);
      Buffer.add_string buffer Colors.reset;
      Buffer.add_string buffer Colors.boundary_marker;
      Buffer.add_string buffer "]";
      Buffer.add_string buffer Colors.reset;
      pos := span.end_col
    end
  ) sorted_spans;
  
  (* Add remaining text *)
  if !pos < String.length text then
    Buffer.add_substring buffer text !pos (String.length text - !pos);
  
  Buffer.contents buffer

(* Main visualization function *)
let visualize_source_map cabol_file uplc_file map_file =
  try
    (* Read all files *)
    let cabol_content = read_file cabol_file in
    let uplc_content = read_file uplc_file in
    let map_content = read_file map_file in
    
    (* Parse content *)
    let _cabol_lines = lines_with_numbers cabol_content in
    let uplc_lines = lines_with_numbers uplc_content in
    let mappings_str = SimpleJson.extract_field map_content "mappings" in
    let names = SimpleJson.extract_array map_content "names" in
    
    (* Display header *)
    printf "\nSpan-Based Source Map Visualization\n";
    printf "===================================\n";
    printf "Files:\n";
    printf "  CABOL: %s\n" cabol_file;
    printf "  UPLC:  %s\n" uplc_file;
    printf "  Map:   %s\n" map_file;
    printf "\nVisualization shows span boundaries with [brackets]\n\n";
    
    (* Decode mappings *)
    let decoded_mappings = Vlq_decoder.decode_mappings mappings_str in
    let span_infos = build_span_infos decoded_mappings in
    
    (* Display UPLC with span boundaries *)
    printf "UPLC Output with Span Boundaries\n";
    printf "================================\n\n";
    
    List.iter (fun (line_num, line_text) ->
      (* Find spans for this line *)
      let line_spans = 
        try List.assoc 0 span_infos  (* For now, assume single-line UPLC *)
        with Not_found -> []
      in
      
      if line_spans = [] then
        printf "%4d: %s\n" line_num line_text
      else
        let colored = colorize_with_boundaries line_text line_spans in
        printf "%4d: %s\n" line_num colored
    ) uplc_lines;
    
    (* Display color legend *)
    printf "\nColor Legend\n";
    printf "============\n";
    let printed_lines = Hashtbl.create 10 in
    List.iter (fun (_line_idx, spans) ->
      List.iter (fun span ->
        if not (Hashtbl.mem printed_lines span.source_line) then begin
          Hashtbl.add printed_lines span.source_line ();
          printf "%s████%s → CABOL line %d\n" 
            span.color Colors.reset (span.source_line + 1)
        end
      ) spans
    ) span_infos;
    
    (* Display names if any *)
    if names <> [] then begin
      printf "\nNamed Elements\n";
      printf "==============\n";
      List.iteri (fun i name ->
        printf "  [%d] %s\n" i name
      ) names
    end;
    
    (* Show debug information if requested *)
    if Sys.getenv_opt "CABOL_DEBUG_SOURCEMAP" <> None then begin
      printf "\n\nDebug: Span Details\n";
      printf "===================\n";
      List.iter (fun (line_idx, spans) ->
        printf "Generated line %d:\n" line_idx;
        List.iter (fun span ->
          printf "  Columns %d-%d: maps to CABOL line %d\n"
            span.start_col span.end_col (span.source_line + 1)
        ) spans
      ) span_infos
    end
    
  with
  | Sys_error msg ->
      eprintf "Error: %s\n" msg;
      exit 1
  | e ->
      eprintf "Error: %s\n" (Printexc.to_string e);
      exit 1

(* Command-line interface *)
let () =
  match Sys.argv with
  | [| _; cabol_file; uplc_file; map_file |] ->
      visualize_source_map cabol_file uplc_file map_file
  | _ ->
      eprintf "Usage: %s <cabol-file> <uplc-file> <map-file>\n" Sys.argv.(0);
      eprintf "\nDisplays UPLC output with span boundaries based on source map.\n";
      exit 1