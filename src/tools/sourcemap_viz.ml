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
  (* For single-line UPLC with colors, we need special handling *)
  let ansi_re = Str.regexp "\027\\[[0-9;]*m" in
  let visible_text = Str.global_replace ansi_re "" text in
  
  if String.length visible_text <= width then
    [text]
  else
    (* Simple wrapping that preserves overall structure *)
    (* Just break at reasonable points without trying to preserve colors *)
    let rec wrap pos acc =
      if pos >= String.length text then
        List.rev acc
      else
        let remaining = String.length text - pos in
        let chunk_size = min width remaining in
        let chunk = String.sub text pos chunk_size in
        wrap (pos + chunk_size) (chunk :: acc)
    in
    wrap 0 []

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
  let _source_color_map = build_source_color_map decoded_mappings in
  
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
          (* Use consistent color based on line number *)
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
          
          (* For single-line UPLC, build color map from source map data *)
          let color_mappings = 
            if List.length uplc_lines = 1 && decoded_mappings <> [] then begin
              (* Build color map from decoded mappings *)
              let mappings = ref [] in
              let source_line_colors = Hashtbl.create 20 in
              let state = Vlq_decoder.create_decode_state () in
              
              List.iter (fun (_line_idx, segments) ->
                state.Vlq_decoder.generated_col <- 0;
                List.iter (fun (_vlq, values, _decoded) ->
                  match Vlq_decoder.decode_mapping_segment state values with
                  | Some _ ->
                      (* Get color based on source line *)
                      let source_line = state.Vlq_decoder.source_line in
                      (* Skip reset mappings (source_line = -1) *)
                      if source_line >= 0 then begin
                        let color = 
                          try
                            Hashtbl.find source_line_colors source_line
                          with Not_found ->
                            let c = Colors.get_color source_line in
                            Hashtbl.add source_line_colors source_line c;
                            c
                        in
                        mappings := (state.Vlq_decoder.generated_col, color) :: !mappings
                      end;
                      ()
                  | None -> ()
                ) segments
              ) decoded_mappings;
              
              let sorted = List.sort (fun (c1, _) (c2, _) -> compare c1 c2) !mappings in
              (* Debug: print mappings *)
              if false then begin
                Printf.eprintf "Color mappings:\n";
                List.iter (fun (col, _color) ->
                  let char_at = if col < String.length text then String.sub text col 1 else "EOF" in
                  Printf.eprintf "  Column %d: '%s'\n" col char_at
                ) sorted;
                Printf.eprintf "Text length: %d\n" (String.length text)
              end;
              sorted
            end else
              []
          in
          
          (* First wrap the plain text *)
          let wrap_with_positions text width =
            let rec wrap pos acc =
              if pos >= String.length text then
                List.rev acc
              else
                let chunk_end = min (pos + width) (String.length text) in
                
                (* Try to find a better break point *)
                let break_pos = 
                  if chunk_end >= String.length text then
                    chunk_end
                  else
                    (* First, try to find a good syntactic break point *)
                    let rec find_break p =
                      if p <= pos + width / 2 then chunk_end
                      else match text.[p] with
                        | ' ' -> p  (* Break before space, not after *)
                        | '[' | '(' -> p  (* Break before opening brackets *)
                        | ']' | ')' -> p + 1  (* Break after closing brackets *)
                        | _ -> find_break (p - 1)
                    in
                    find_break (chunk_end - 1)
                in
                
                let chunk = String.sub text pos (break_pos - pos) in
                let segment_info = (chunk, pos, break_pos) in
                wrap break_pos (segment_info :: acc)
            in
            wrap 0 []
          in
          
          let wrapped_segments = wrap_with_positions text (col_width - 7) in
          
          (* Colorize all segments with proper continuity across wraps *)
          let colorize_all_segments segments mappings =
            (* Create an array to store color at each position *)
            let color_array = Array.make (String.length text) None in
            
            (* Fill the array based on mappings *)
            let rec fill_colors = function
              | [] -> ()
              | [(col, color)] ->
                  (* Last mapping colors to the end *)
                  for i = col to String.length text - 1 do
                    color_array.(i) <- Some color
                  done
              | (col, color) :: ((next_col, _) :: _ as rest) ->
                  (* Color from this position to the next *)
                  for i = col to min (next_col - 1) (String.length text - 1) do
                    color_array.(i) <- Some color
                  done;
                  fill_colors rest
            in
            fill_colors mappings;
            
            (* Function to find active color at a position *)
            let find_color_at pos =
              if pos >= 0 && pos < Array.length color_array then
                color_array.(pos)
              else
                None
            in
            
            (* Colorize each segment, tracking color continuation *)
            let rec colorize_segments segs carry_color acc =
              match segs with
              | [] -> List.rev acc
              | (segment, start_pos, end_pos) :: rest ->
                  let colored_text = Buffer.create (String.length segment * 2) in
                  
                  (* We'll track if we need to start with a color *)
                  let initial_color = if carry_color <> None then carry_color else None in
                  
                  let rec process_segment pos current_color need_color =
                    if pos >= String.length segment then ()
                    else
                      let abs_pos = start_pos + pos in
                      let color_here = find_color_at abs_pos in
                      
                      (* Find how far this color extends *)
                      let rec find_color_end p =
                        if p >= String.length segment then p
                        else if find_color_at (start_pos + p) <> color_here then p
                        else find_color_end (p + 1)
                      in
                      let region_end = find_color_end pos in
                      
                      match color_here with
                      | Some c when need_color || (current_color <> Some c) ->
                          (* Need to apply color *)
                          if current_color <> None && current_color <> Some c then
                            Buffer.add_string colored_text Colors.reset;
                          Buffer.add_string colored_text c;
                          Buffer.add_substring colored_text segment pos (region_end - pos);
                          process_segment region_end (Some c) false
                      | None when current_color <> None ->
                          (* Need to reset color *)
                          Buffer.add_string colored_text Colors.reset;
                          Buffer.add_substring colored_text segment pos (region_end - pos);
                          process_segment region_end None false
                      | _ ->
                          (* No color change needed *)
                          Buffer.add_substring colored_text segment pos (region_end - pos);
                          process_segment region_end current_color false
                  in
                  
                  process_segment 0 initial_color (carry_color <> None);
                  
                  (* Determine color to carry to next segment *)
                  let next_carry = find_color_at (end_pos - 1) in
                  
                  (* Add reset at end of line if there's an active color *)
                  let final_text = 
                    match next_carry with
                    | Some _ -> Buffer.contents colored_text ^ Colors.reset
                    | None -> Buffer.contents colored_text
                  in
                  
                  colorize_segments rest next_carry (final_text :: acc)
            in
            
            colorize_segments segments None []
          in
          
          let colored_segments = colorize_all_segments wrapped_segments color_mappings in
          let formatted_segments =
            List.mapi (fun i seg ->
              if i = 0 then
                sprintf "%4d: %s" num seg
              else
                sprintf "      %s" seg
            ) colored_segments
          in
          match formatted_segments with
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
              (* Check for reset mappings (source_line = -1 means line 0 in 1-based) *)
              if state.Vlq_decoder.source_line = -1 then
                printf "  Column %d: RESET mapping (no source location)\n"
                  state.Vlq_decoder.generated_col
              else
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
      List.length uplc_lines >= 1 &&  (* Single line or more *)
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
              (* Skip reset mappings (source_line = -1) *)
              if state.Vlq_decoder.source_line >= 0 then begin
                let color = Colors.get_color !color_idx in
                Hashtbl.add color_map 
                  (line_idx, state.Vlq_decoder.generated_col) 
                  (color, state.Vlq_decoder.source_line + 1);
                incr color_idx
              end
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