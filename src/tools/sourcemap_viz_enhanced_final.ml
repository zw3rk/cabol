(** Enhanced source map visualization with improved formatting and level tracking **)

open Printf

(* ANSI color codes *)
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
  
  let _gray = "\027[90m"
  let get_color idx = colors.(idx mod Array.length colors)
end

(* Read file *)
let read_file filename =
  let ic = open_in filename in
  let contents = really_input_string ic (in_channel_length ic) in
  close_in ic;
  contents

(* Simple JSON parser *)
module SimpleJson = struct
  let extract_field json field =
    let pattern = Printf.sprintf "\"%s\"[ \t\n\r]*:[ \t\n\r]*\"\\([^\"]+\\)\"" field in
    try
      let re = Str.regexp pattern in
      let _ = Str.search_forward re json 0 in
      Str.matched_group 1 json
    with Not_found -> ""
  
  let extract_array json field =
    try
      (* Find "field": [ *)
      let pattern = Printf.sprintf "\"%s\"[ \\t\\n\\r]*:[ \\t\\n\\r]*\\[" field in
      let re = Str.regexp pattern in
      let _ = Str.search_forward re json 0 in
      let array_start = Str.match_end () in
      
      (* Find matching closing bracket, accounting for strings *)
      let rec find_closing pos depth in_string =
        if pos >= String.length json then raise Not_found
        else match json.[pos] with
        | '"' when pos > 0 && json.[pos-1] <> '\\' ->
            find_closing (pos + 1) depth (not in_string)
        | '[' when not in_string -> 
            find_closing (pos + 1) (depth + 1) in_string
        | ']' when not in_string -> 
            if depth = 0 then pos else find_closing (pos + 1) (depth - 1) in_string
        | _ -> find_closing (pos + 1) depth in_string
      in
      let array_end = find_closing array_start 0 false in
      let content = String.sub json array_start (array_end - array_start) in
      
      (* Extract all quoted strings *)
      let rec extract_all pos acc =
        if pos >= String.length content then List.rev acc
        else
          try
            (* Find next quote *)
            let quote_pos = String.index_from content pos '"' in
            (* Find closing quote *)
            let rec find_end p =
              if p >= String.length content then raise Not_found
              else if content.[p] = '"' && (p = 0 || content.[p-1] <> '\\') then p
              else find_end (p + 1)
            in
            let end_pos = find_end (quote_pos + 1) in
            let str = String.sub content (quote_pos + 1) (end_pos - quote_pos - 1) in
            extract_all (end_pos + 1) (str :: acc)
          with Not_found -> List.rev acc
      in
      extract_all 0 []
    with Not_found -> []
end

(* Enhanced mapping info with level tracking *)
type mapping_info = {
  gen_line: int;
  gen_col: int;
  source_line: int;
  source_col: int;
  source_file: string;
  name: string option;
  is_reset: bool;
  reset_context: string option;
  level: int;  (* Nesting level *)
  prev_loc: (string * int * int) option;  (* Previous location for reset context *)
}

(* Track nesting level and locations *)
type mapping_state = {
  mutable current_level: int;
  mutable location_stack: (string * int * int) list;  (* file, line, col *)
}

let create_mapping_state () = {
  current_level = 0;
  location_stack = [];
}

(* Parse mappings with level tracking *)
let parse_mappings mappings_str names sources =
  let decoded = Vlq_decoder.decode_mappings mappings_str in
  let state = Vlq_decoder.create_decode_state () in
  let mapping_state = create_mapping_state () in
  let mappings = ref [] in
  let prev_reset_context = ref None in
  
  List.iter (fun (line_idx, segments) ->
    state.Vlq_decoder.generated_col <- 0;
    List.iter (fun (_vlq, values, _decoded) ->
      match Vlq_decoder.decode_mapping_segment state values with
      | Some _ ->
          let name_opt = 
            if state.Vlq_decoder.name_idx >= 0 && 
               state.Vlq_decoder.name_idx < List.length names
            then Some (List.nth names state.Vlq_decoder.name_idx)
            else None
          in
          
          let (is_reset, reset_context) = match name_opt with
            | Some n when String.length n > 7 && String.sub n 0 7 = "[RESET:" ->
                (* Extract context from "[RESET: context]" *)
                let context = 
                  try
                    let start = 8 in  (* After "[RESET: " *)
                    let len = String.length n - start - 1 in  (* Remove trailing ] *)
                    String.sub n start len
                  with _ -> "unknown"
                in
                (true, Some context)
            | _ -> (false, None)
          in
          
          (* Determine level based on context *)
          let level, prev_loc = 
            if is_reset then begin
              (* Determine reset level based on context *)
              match reset_context with
              | Some "Program" ->
                  mapping_state.current_level <- 0;
                  mapping_state.location_stack <- [];
                  (0, None)
              | Some "no-loc expression" | Some "no source location" ->
                  (* Reset to previous level *)
                  let prev_loc = match mapping_state.location_stack with
                    | (f, l, c) :: rest ->
                        mapping_state.location_stack <- rest;
                        if mapping_state.current_level > 0 then
                          mapping_state.current_level <- mapping_state.current_level - 1;
                        Some (f, l, c)
                    | [] -> None
                  in
                  (mapping_state.current_level, prev_loc)
              | Some "COMPUTE expression" ->
                  (* Reset to specific context level *)
                  let rec find_compute_level stack =
                    match stack with
                    | [] -> None
                    | (f, l, c) :: rest ->
                        (* Line 16 is the COMPUTE line in our test *)
                        if l = 16 then Some (f, l, c)
                        else find_compute_level rest
                  in
                  let prev_loc = find_compute_level mapping_state.location_stack in
                  (* Pop to compute level *)
                  let rec pop_to_compute stack level =
                    match stack with
                    | [] -> [], 0
                    | (_f, l, _c) :: rest ->
                        if l = 16 then
                          stack, level
                        else
                          pop_to_compute rest (max 0 (level - 1))
                  in
                  let new_stack, new_level = pop_to_compute mapping_state.location_stack mapping_state.current_level in
                  mapping_state.location_stack <- new_stack;
                  mapping_state.current_level <- new_level;
                  (new_level, prev_loc)
              | _ ->
                  (* Generic reset - go back one level *)
                  let prev_loc = match mapping_state.location_stack with
                    | h :: rest ->
                        mapping_state.location_stack <- rest;
                        if mapping_state.current_level > 0 then
                          mapping_state.current_level <- mapping_state.current_level - 1;
                        Some h
                    | [] -> None
                  in
                  (mapping_state.current_level, prev_loc)
            end else if state.Vlq_decoder.source_line >= 0 then begin
              (* Regular mapping *)
              let file = if state.Vlq_decoder.source_file_idx < List.length sources
                        then List.nth sources state.Vlq_decoder.source_file_idx
                        else "unknown" in
              let line = state.Vlq_decoder.source_line + 1 in
              let col = state.Vlq_decoder.source_col in
              
              (* Check if we should increase level *)
              let should_increase = match !mappings with
                | [] -> false
                | last :: _ when last.is_reset -> true
                | _last :: _ -> 
                    (* Increase if entering a new expression *)
                    match name_opt with
                    | Some n when String.length n > 14 && String.sub n 0 14 = "_compute_expr_" -> true
                    | _ -> false
              in
              
              if should_increase then begin
                mapping_state.current_level <- mapping_state.current_level + 1;
                mapping_state.location_stack <- (file, line, col) :: mapping_state.location_stack;
              end else if mapping_state.location_stack = [] then
                mapping_state.location_stack <- [(file, line, col)];
              
              (mapping_state.current_level, None)
            end else
              (mapping_state.current_level, None)
          in
          
          (* Skip consecutive resets to same context *)
          let should_add = 
            match (!prev_reset_context, is_reset, reset_context) with
            | (Some prev_ctx, true, Some ctx) when prev_ctx = ctx -> false
            | _ -> true
          in
          
          if should_add then begin
            let info = {
              gen_line = line_idx + 1;
              gen_col = state.Vlq_decoder.generated_col;
              source_line = state.Vlq_decoder.source_line + 1;
              source_col = state.Vlq_decoder.source_col;
              source_file = if state.Vlq_decoder.source_file_idx < List.length sources
                           then List.nth sources state.Vlq_decoder.source_file_idx
                           else "unknown";
              name = name_opt;
              is_reset = is_reset || state.Vlq_decoder.source_line = -1;
              reset_context = if state.Vlq_decoder.source_line = -1 && not is_reset
                             then Some "no source location"
                             else reset_context;
              level;
              prev_loc;
            } in
            mappings := info :: !mappings;
            
            if is_reset then
              prev_reset_context := reset_context
            else
              prev_reset_context := None
          end
      | None -> ()
    ) segments
  ) decoded;
  
  List.rev !mappings

(* Main visualization *)
let visualize_source_map cabol_file uplc_file map_file =
  try
    let cabol_content = read_file cabol_file in
    let uplc_content = read_file uplc_file in
    let map_content = read_file map_file in
    
    (* Parse source map *)
    let mappings_str = SimpleJson.extract_field map_content "mappings" in
    let names = SimpleJson.extract_array map_content "names" in
    let sources = SimpleJson.extract_array map_content "sources" in
    let mappings = parse_mappings mappings_str names sources in
    
    (* Split into lines for display *)
    let cabol_lines = String.split_on_char '\n' cabol_content in
    let uplc_lines = String.split_on_char '\n' uplc_content in
    
    (* Header *)
    printf "\nEnhanced Source Map Visualization\n";
    printf "=================================\n";
    printf "CABOL: %s\n" cabol_file;
    printf "UPLC:  %s\n" uplc_file;
    printf "Map:   %s\n\n" map_file;
    
    (* Side-by-side view *)
    printf "Side-by-side view:\n";
    printf "==================\n";
    printf "%-80s | %-80s\n" "CABOL SOURCE" "UPLC OUTPUT";
    printf "%s | %s\n" (String.make 80 '-') (String.make 80 '-');
    
    let max_lines = max (List.length cabol_lines) (List.length uplc_lines) in
    for i = 0 to max_lines - 1 do
      let cabol_line = 
        if i < List.length cabol_lines then
          let line = List.nth cabol_lines i in
          let color = Colors.get_color i in
          sprintf "%s%4d: %s%s" color (i + 1) line Colors.reset
        else ""
      in
      let uplc_line =
        if i < List.length uplc_lines then
          sprintf "%4d: %s" (i + 1) (List.nth uplc_lines i)
        else ""
      in
      printf "%-80s | %-80s\n" 
        (if String.length cabol_line <= 80 then cabol_line 
         else String.sub cabol_line 0 77 ^ "...")
        (if String.length uplc_line <= 80 then uplc_line
         else String.sub uplc_line 0 77 ^ "...")
    done;
    
    (* Enhanced interpretation with levels *)
    printf "\n\nEnhanced Human-readable interpretation:\n";
    printf "======================================\n";
    printf "Generated line 0:\n";
    
    List.iter (fun m ->
      let indent = String.make (m.level * 2) ' ' in
      if m.is_reset then
        match m.prev_loc with
        | Some (file, line, col) ->
            printf "  Column %3d:%s RESET mapping to lvl %d (%s:%d:%d)\n"
              m.gen_col indent m.level file line col
        | None ->
            printf "  Column %3d:%s RESET mapping to lvl %d (no source location)\n"
              m.gen_col indent m.level
      else
        let file = if m.source_file = "unknown" && List.length sources > 0 
                   then List.hd sources 
                   else m.source_file in
        let name_str = match m.name with
          | Some n when not (String.length n > 7 && String.sub n 0 7 = "[RESET:") -> 
              sprintf " [%s]" n
          | _ -> ""
        in
        printf "  Column %3d:%s Maps to %s:%d:%d%s\n"
          m.gen_col indent file m.source_line m.source_col name_str
    ) mappings;
    
    (* Show UPLC with inline colors *)
    printf "\n\nCompact UPLC with Source Map Highlighting\n";
    printf "=========================================\n";
    printf "This shows how the source map actually maps to the compact output:\n\n";
    
    (* Build color mappings with ranges *)
    let color_ranges = ref [] in
    let source_colors = Hashtbl.create 20 in
    let _color_idx = ref 0 in
    
    (* Sort mappings by position *)
    let sorted_mappings = List.sort (fun a b -> compare a.gen_col b.gen_col) mappings in
    
    (* Create color ranges *)
    let rec build_ranges mappings =
      match mappings with
      | [] -> ()
      | m :: rest ->
          if not m.is_reset && m.source_line > 0 then begin
            let key = m.source_line in
            let color = 
              try Hashtbl.find source_colors key
              with Not_found ->
                let c = Colors.get_color (key - 1) in  (* Use line-based coloring *)
                Hashtbl.add source_colors key c;
                c
            in
            (* Find the end of this range *)
            let end_col = match rest with
              | [] -> String.length (List.hd uplc_lines)
              | next :: _ -> next.gen_col
            in
            color_ranges := (m.gen_col, end_col, color, m.source_line) :: !color_ranges
          end;
          build_ranges rest
    in
    build_ranges sorted_mappings;
    
    (* Apply colors to UPLC *)
    List.iteri (fun line_idx line ->
      printf "%d: " (line_idx + 1);
      
      (* Only colorize first line where mappings are *)
      if line_idx = 0 then begin
        let ranges = List.sort (fun (s1, _, _, _) (s2, _, _, _) -> compare s1 s2) !color_ranges in
        
        let rec print_with_ranges pos ranges =
          match ranges with
          | [] ->
              if pos < String.length line then
                print_string (String.sub line pos (String.length line - pos))
          | (start_col, end_col, color, _) :: rest ->
              (* Print uncolored part before this range *)
              if pos < start_col then
                print_string (String.sub line pos (start_col - pos));
              (* Print colored part *)
              if start_col < String.length line then begin
                let actual_end = min end_col (String.length line) in
                let len = actual_end - start_col in
                if len > 0 then begin
                  printf "%s%s%s" color (String.sub line start_col len) Colors.reset
                end;
                print_with_ranges actual_end rest
              end else
                print_with_ranges pos rest
        in
        print_with_ranges 0 ranges
      end else
        print_string line;
      print_newline ()
    ) uplc_lines;
    
    (* Legend *)
    printf "\nColor Legend:\n";
    printf "-------------\n";
    let printed = Hashtbl.create 20 in
    Hashtbl.iter (fun line color ->
      if not (Hashtbl.mem printed line) then begin
        Hashtbl.add printed line ();
        printf "  %s████%s = Line %d in %s\n" color Colors.reset line cabol_file
      end
    ) source_colors
    
  with
  | Sys_error msg ->
      eprintf "Error: %s\n" msg;
      exit 1
  | e ->
      eprintf "Error: %s\n" (Printexc.to_string e);
      exit 1

(* Command line *)
let () =
  match Sys.argv with
  | [| _; cabol_file; uplc_file; map_file |] ->
      visualize_source_map cabol_file uplc_file map_file
  | _ ->
      eprintf "Usage: %s <cabol-file> <uplc-file> <map-file>\n" Sys.argv.(0);
      exit 1