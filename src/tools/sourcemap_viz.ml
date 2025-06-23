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
    let pattern = Printf.sprintf "\"%s\"[ \t\n\r]*:[ \t\n\r]*\"\\([^\"]+\\)\"" field in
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
  
  (decode_mappings mappings_str, names, mappings_str)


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

(* Calculate visible length of a string (excluding ANSI codes) *)
let visible_length s =
  let ansi_re = Str.regexp "\027\\[[0-9;]*m" in
  let cleaned = Str.global_replace ansi_re "" s in
  String.length cleaned

(* Wrap text to fit within width, returns list of line segments *)
let wrap_text text width =
  let rec wrap_lines text acc =
    if String.length text <= width then
      List.rev (text :: acc)
    else
      (* Find a good break point *)
      let break_at = 
        let last_break = ref width in
        try
          (* Try to break at space, bracket, or parenthesis *)
          for i = width downto width / 2 do
            match text.[i] with
            | ' ' | '[' | ']' | '(' | ')' | ',' ->
                last_break := i + 1;  (* Break after the character *)
                raise Exit
            | _ -> ()
          done;
          !last_break
        with Exit -> !last_break | Invalid_argument _ -> width
      in
      let line = String.sub text 0 break_at in
      let rest = String.sub text break_at (String.length text - break_at) in
      let rest = String.trim rest in  (* Remove leading whitespace from wrapped line *)
      wrap_lines rest (line :: acc)
  in
  wrap_lines text []

(* Build mapping from source lines to colors *)
let build_source_color_map decoded_mappings =
  let color_map = Hashtbl.create 100 in
  let color_idx = ref 0 in
  
  (* Assign colors based on source positions *)
  List.iter (fun (_line_idx, segments) ->
    List.iter (fun (_vlq, values, _decoded) ->
      match values with
      | _ :: _ :: source_line_delta :: _ :: _ ->
          let key = source_line_delta in
          if not (Hashtbl.mem color_map key) then begin
            Hashtbl.add color_map key (Colors.get_color !color_idx);
            incr color_idx
          end
      | _ -> ()
    ) segments
  ) decoded_mappings;
  
  color_map

(* Print side-by-side view with source map data *)
let print_side_by_side cabol_lines uplc_lines decoded_mappings mappings_str =
  let separator = " | " in
  let col_width = 80 in
  
  (* Build color map from decoded mappings *)
  let source_color_map = build_source_color_map decoded_mappings in
  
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
  
  (* Note about formatting mismatch if needed *)
  let has_formatting_mismatch = 
    mappings_str <> "" && 
    List.length uplc_lines > 2 && 
    List.for_all (fun (_, segs) -> 
      List.for_all (fun (_, vals, _) -> 
        match vals with
        | gen_col :: _ -> gen_col > 0  (* All mappings after first line *)
        | _ -> false
      ) segs
    ) decoded_mappings
  in
  
  if has_formatting_mismatch then begin
    printf "Note: Source map was generated for compact output\n";
    printf "%s%s%s\n" 
      (String.make col_width '-')
      separator
      (String.make col_width '-')
  end;
  
  (* Process and print lines with wrapping *)
  let cabol_idx = ref 0 in
  let uplc_idx = ref 0 in
  let cabol_wrapped = ref [] in
  let uplc_wrapped = ref [] in
  
  (* Helper to get next line from wrapped buffer or source *)
  let get_next_cabol () =
    match !cabol_wrapped with
    | h :: t -> 
        cabol_wrapped := t;
        h
    | [] ->
        if !cabol_idx < List.length cabol_lines then begin
          let num, text = List.nth cabol_lines !cabol_idx in
          incr cabol_idx;
          (* Use color from source map if available *)
          let color = 
            try Hashtbl.find source_color_map (num - 10)  (* Rough mapping *)
            with Not_found -> Colors.get_color (num - 1)
          in
          (* Wrap the line first, then color each segment *)
          let segments = wrap_text text (col_width - 7) in
          let colored_segments = 
            List.mapi (fun i seg ->
              let colored_seg = 
                if seg <> "" then
                  colorize_segment seg 0 (String.length seg) color
                else seg
              in
              if i = 0 then
                sprintf "%4d: %s" num colored_seg
              else
                sprintf "      %s" colored_seg
            ) segments
          in
          match colored_segments with
          | [] -> ""
          | h :: t ->
              cabol_wrapped := t;
              h
        end else ""
  in
  
  let get_next_uplc () =
    match !uplc_wrapped with
    | h :: t ->
        uplc_wrapped := t;
        h
    | [] ->
        if !uplc_idx < List.length uplc_lines then begin
          let num, text = List.nth uplc_lines !uplc_idx in
          incr uplc_idx;
          (* For UPLC, we can't use source map colors directly due to formatting mismatch *)
          let color = Colors.get_color (num - 1) in
          (* Wrap the line first, then color each segment *)
          let segments = wrap_text text (col_width - 7) in
          let colored_segments =
            List.mapi (fun i seg ->
              let colored_seg =
                if seg <> "" then
                  colorize_segment seg 0 (String.length seg) color
                else seg
              in
              if i = 0 then
                sprintf "%4d: %s" num colored_seg
              else
                sprintf "      %s" colored_seg
            ) segments
          in
          match colored_segments with
          | [] -> ""
          | h :: t ->
              uplc_wrapped := t;
              h
        end else ""
  in
  
  (* Print lines *)
  let continue = ref true in
  while !continue do
    let cabol_line = get_next_cabol () in
    let uplc_line = get_next_uplc () in
    
    if cabol_line = "" && uplc_line = "" then
      continue := false
    else begin
      (* Pad using visible length *)
      let pad_to_width s width =
        let vis_len = visible_length s in
        let padding = max 0 (width - vis_len) in
        s ^ String.make padding ' '
      in
      
      printf "%s%s%s\n"
        (pad_to_width cabol_line col_width)
        separator
        (pad_to_width uplc_line col_width)
    end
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
    let _mappings, names, mappings_str = parse_source_map map_content in
    
    (* Display legend *)
    printf "\nSource Map Visualization\n";
    printf "========================\n";
    printf "Files:\n";
    printf "  CABOL: %s\n" cabol_file;
    printf "  UPLC:  %s\n" uplc_file;
    printf "  Map:   %s\n" map_file;
    printf "\nColor coding: Each color represents corresponding code sections\n\n";
    
    (* Decode mappings first for use in visualization *)
    let decoded_mappings = Vlq_decoder.decode_mappings mappings_str in
    
    (* Print side-by-side view *)
    print_side_by_side cabol_lines uplc_lines decoded_mappings mappings_str;
    
    (* Print names if any *)
    if names <> [] then begin
      printf "\nNamed elements in source map:\n";
      List.iteri (fun i name ->
        printf "  [%d] %s\n" i name
      ) names
    end;
    
    (* Decode and display VLQ mappings *)
    printf "\n\nSource Map Mappings\n";
    printf "===================\n";
    printf "Format: VLQ_SEGMENT: generated:col -> source:line:col [name]\n\n";
    
    printf "Raw mappings string: %s\n\n" mappings_str;
    
    printf "Decoded %d lines\n\n" (List.length decoded_mappings);
    
    List.iter (fun (line_idx, segments) ->
      if segments <> [] then begin
        printf "Generated line %d:\n" line_idx;
        List.iter (fun (vlq, values, decoded) ->
          printf "  %s: [%s] %s\n" 
            vlq 
            (String.concat ", " (List.map string_of_int values))
            decoded
        ) segments;
        printf "\n"
      end
    ) decoded_mappings;
    
    (* Human-readable interpretation *)
    printf "\nHuman-readable interpretation:\n";
    printf "==============================\n";
    let state = Vlq_decoder.create_decode_state () in
    List.iter (fun (line_idx, segments) ->
      state.Vlq_decoder.generated_col <- 0;  (* Reset at each line *)
      if segments <> [] then begin
        printf "\nGenerated line %d:\n" line_idx;
        List.iter (fun (_vlq, values, _decoded) ->
          match Vlq_decoder.decode_mapping_segment state values with
          | Some _ ->
              printf "  Column %d: Maps to %s line %d, column %d\n"
                state.Vlq_decoder.generated_col
                (if state.Vlq_decoder.source_file_idx = 0 then cabol_file else "unknown")
                (state.Vlq_decoder.source_line + 1)  (* Convert to 1-based *)
                state.Vlq_decoder.source_col
          | None -> ()
        ) segments
      end
    ) decoded_mappings;
    
    (* Show compact UPLC with highlighting if there's a mismatch *)
    (* Check if all non-empty mappings are on a single line *)
    let non_empty_lines = List.filter (fun (_, segs) -> segs <> []) decoded_mappings in
    let has_formatting_mismatch = 
      mappings_str <> "" && 
      List.length uplc_lines >= 2 &&  (* Changed from > 2 *)
      List.length non_empty_lines <= 1  (* All mappings on one line or less *)
    in
    
    if has_formatting_mismatch && mappings_str <> "" then begin
      printf "\n\nCompact UPLC with Source Map Highlighting\n";
      printf "=========================================\n";
      printf "This shows how the source map actually maps to the compact output:\n\n";
      
      (* Reconstruct compact UPLC by joining all lines except the first *)
      let compact_uplc = 
        match uplc_lines with
        | [] -> ""
        | [(_, first)] -> first
        | (_, first) :: rest ->
            first ^ "\n" ^ String.concat "" (List.map snd rest)
      in
      
      (* Build position to color map *)
      let color_map = Hashtbl.create 100 in
      let color_idx = ref 0 in
      let state = Vlq_decoder.create_decode_state () in
      
      List.iter (fun (line_idx, segments) ->
        state.Vlq_decoder.generated_col <- 0;
        List.iter (fun (_vlq, values, _decoded) ->
          match Vlq_decoder.decode_mapping_segment state values with
          | Some _ ->
              let color = Colors.get_color !color_idx in
              Hashtbl.add color_map 
                (line_idx, state.Vlq_decoder.generated_col) 
                (color, state.Vlq_decoder.source_line + 1);
              incr color_idx
          | None -> ()
        ) segments
      ) decoded_mappings;
      
      (* Print compact UPLC with colors *)
      let lines = String.split_on_char '\n' compact_uplc in
      List.iteri (fun line_idx line ->
        printf "%d: " (line_idx + 1);
        
        (* Find all mappings for this line *)
        let mappings_for_line = 
          Hashtbl.fold (fun (l, c) (color, src_line) acc ->
            if l = line_idx then (c, color, src_line) :: acc else acc
          ) color_map []
          |> List.sort (fun (c1, _, _) (c2, _, _) -> compare c1 c2)
        in
        
        (* Apply colors to the line *)
        let rec print_colored_line pos mappings line_str =
          match mappings with
          | [] -> 
              (* Print rest of line *)
              if pos < String.length line_str then
                printf "%s" (String.sub line_str pos (String.length line_str - pos))
          | (col, color, _src_line) :: rest ->
              (* Print uncolored part *)
              if pos < col && col <= String.length line_str then begin
                printf "%s" (String.sub line_str pos (col - pos));
                (* Print colored part until next mapping or reasonable length *)
                let next_col = match rest with
                  | (nc, _, _) :: _ -> min nc (String.length line_str)
                  | [] -> min (col + 20) (String.length line_str)
                in
                if col < next_col then begin
                  printf "%s%s%s" 
                    color 
                    (String.sub line_str col (next_col - col))
                    Colors.reset
                end;
                print_colored_line next_col rest line_str
              end else
                print_colored_line pos rest line_str
        in
        
        print_colored_line 0 mappings_for_line line;
        printf "\n"
      ) lines;
      
      (* Print legend *)
      printf "\nColor mapping legend:\n";
      let printed_colors = Hashtbl.create 10 in
      Hashtbl.iter (fun (_line, _col) (color, src_line) ->
        if not (Hashtbl.mem printed_colors src_line) then begin
          Hashtbl.add printed_colors src_line ();
          printf "  %s█████%s → Line %d in %s\n" color Colors.reset src_line cabol_file
        end
      ) color_map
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