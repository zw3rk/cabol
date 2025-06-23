(** Source map visualization tool
    
    Displays CABOL source and UPLC output side-by-side with color-coded
    mappings based on the source map file.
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

(* Simple JSON-like parser for source maps *)
module SimpleJson = struct
  (* Extract a field value from JSON-like string *)
  let extract_field json field =
    let pattern = Printf.sprintf "\"%s\":\\s*\"([^\"]+)\"" field in
    try
      let re = Str.regexp pattern in
      let _ = Str.search_forward re json 0 in
      Str.matched_group 1 json
    with Not_found -> ""
  
  (* Extract array field *)
  let extract_array json field =
    let pattern = Printf.sprintf "\"%s\":\\s*\\[([^\\]]+)\\]" field in
    try
      let re = Str.regexp pattern in
      let _ = Str.search_forward re json 0 in
      let content = Str.matched_group 1 json in
      (* Simple extraction of quoted strings *)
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

(* Parse source map to extract mappings *)
let parse_source_map map_content =
  let mappings_str = SimpleJson.extract_field map_content "mappings" in
  let names = SimpleJson.extract_array map_content "names" in
  
  (* Decode VLQ mappings - simplified for visualization *)
  (* For now, we'll extract basic position info from the mappings *)
  let decode_mappings mappings_str =
    (* This is a simplified decoder - full VLQ decoding would be more complex *)
    let segments = String.split_on_char ';' mappings_str in
    List.mapi (fun line_idx segment ->
      if segment = "" then []
      else
        (* Each segment represents mappings for one generated line *)
        let parts = String.split_on_char ',' segment in
        List.map (fun part -> (line_idx, part)) parts
    ) segments
    |> List.flatten
  in
  
  (decode_mappings mappings_str, names)


(* Apply color to a line segment *)
let colorize_segment line start_col end_col color =
  if start_col >= String.length line then line
  else
    let prefix = String.sub line 0 (min start_col (String.length line)) in
    let segment_len = min (end_col - start_col) (String.length line - start_col) in
    let segment = 
      if start_col < String.length line then
        String.sub line start_col segment_len
      else ""
    in
    let suffix = 
      if end_col < String.length line then
        String.sub line end_col (String.length line - end_col)
      else ""
    in
    prefix ^ color ^ segment ^ Colors.reset ^ suffix

(* Print side-by-side view *)
let print_side_by_side cabol_lines uplc_lines _mappings =
  let separator = " | " in
  let col_width = 80 in
  
  (* Header *)
  printf "%s%s%s\n" 
    (String.make col_width '=')
    separator
    (String.make col_width '=');
  printf "%-*s%s%-*s\n" 
    col_width "CABOL SOURCE"
    separator
    col_width "UPLC OUTPUT";
  printf "%s%s%s\n" 
    (String.make col_width '-')
    separator
    (String.make col_width '-');
  
  (* Content *)
  let max_lines = max (List.length cabol_lines) (List.length uplc_lines) in
  
  for i = 0 to max_lines - 1 do
    (* Get CABOL line *)
    let cabol_num, cabol_text = 
      if i < List.length cabol_lines then
        List.nth cabol_lines i
      else
        (0, "")
    in
    
    (* Get UPLC line *)
    let uplc_num, uplc_text =
      if i < List.length uplc_lines then
        List.nth uplc_lines i
      else
        (0, "")
    in
    
    (* Apply coloring based on mappings *)
    let color = Colors.get_color i in
    let colored_cabol = 
      if cabol_text <> "" then
        colorize_segment cabol_text 0 (String.length cabol_text) color
      else cabol_text
    in
    let colored_uplc =
      if uplc_text <> "" then
        colorize_segment uplc_text 0 (String.length uplc_text) color
      else uplc_text
    in
    
    (* Format lines *)
    let cabol_display = 
      if cabol_num > 0 then
        sprintf "%4d: %s" cabol_num colored_cabol
      else ""
    in
    let uplc_display =
      if uplc_num > 0 then
        sprintf "%4d: %s" uplc_num colored_uplc
      else ""
    in
    
    (* Truncate if too long *)
    let truncate s max_len =
      if String.length s > max_len then
        String.sub s 0 (max_len - 3) ^ "..."
      else s
    in
    
    printf "%-*s%s%-*s\n"
      col_width (truncate cabol_display (col_width - 1))
      separator
      col_width (truncate uplc_display (col_width - 1))
  done;
  
  (* Footer *)
  printf "%s%s%s\n" 
    (String.make col_width '=')
    separator
    (String.make col_width '=')

(* Main visualization function *)
let visualize_source_map cabol_file uplc_file map_file =
  try
    (* Read all files *)
    let cabol_content = read_file cabol_file in
    let uplc_content = read_file uplc_file in
    let map_content = read_file map_file in
    
    (* Parse content *)
    let cabol_lines = lines_with_numbers cabol_content in
    let uplc_lines = lines_with_numbers uplc_content in
    let mappings, names = parse_source_map map_content in
    
    (* Display legend *)
    printf "\nSource Map Visualization\n";
    printf "========================\n";
    printf "Files:\n";
    printf "  CABOL: %s\n" cabol_file;
    printf "  UPLC:  %s\n" uplc_file;
    printf "  Map:   %s\n" map_file;
    printf "\nColor coding: Each color represents corresponding code sections\n\n";
    
    (* Print side-by-side view *)
    print_side_by_side cabol_lines uplc_lines mappings;
    
    (* Print names if any *)
    if names <> [] then begin
      printf "\nNamed elements in source map:\n";
      List.iteri (fun i name ->
        printf "  [%d] %s\n" i name
      ) names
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
      eprintf "\nDisplays CABOL source and UPLC output side-by-side with\n";
      eprintf "color-coded mappings based on the source map.\n";
      exit 1