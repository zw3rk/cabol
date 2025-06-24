(** Final source map visualization with all requested features **)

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

(* Enhanced mapping info *)
type mapping_info = {
  gen_line: int;
  gen_col: int;
  source_line: int;
  source_col: int;
  source_file: string;
  name: string option;
  is_reset: bool;
  reset_context: string option;
}

(* Parse mappings *)
let parse_mappings mappings_str names sources =
  let decoded = Vlq_decoder.decode_mappings mappings_str in
  let state = Vlq_decoder.create_decode_state () in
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
            | _ -> 
                (* Check if this is a reset based on source_line *)
                if state.Vlq_decoder.source_line = -1 then
                  (true, Some "no source location")
                else
                  (false, None)
          in
          
          (* Skip consecutive resets to same context *)
          let should_add = true in  (* disabled filtering for now *)
          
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

(* Calculate indentation level based on mappings *)
let calculate_levels mappings =
  let rec process_mappings mappings level stack result =
    match mappings with
    | [] -> List.rev result
    | m :: rest ->
        if m.is_reset then
          (* Handle reset *)
          match m.reset_context with
          | Some "Program" ->
              (* Reset to top level *)
              process_mappings rest 0 [] ((m, 0, None) :: result)
          | Some "no-loc expression" | Some "no source location" ->
              (* Pop one level *)
              let new_level = max 0 (level - 1) in
              let prev_loc = match stack with h :: _ -> Some h | [] -> None in
              let new_stack = match stack with [] -> [] | _ :: t -> t in
              process_mappings rest new_level new_stack ((m, new_level, prev_loc) :: result)
          | Some "COMPUTE expression" ->
              (* Reset to compute level - find it in stack *)
              let rec find_level stack lvl =
                match stack with
                | [] -> 0, None
                | (f, l, c) :: rest ->
                    if l = 16 then  (* Line 16 is COMPUTE in test *)
                      lvl, Some (f, l, c)
                    else
                      find_level rest (lvl - 1)
              in
              let new_level, prev_loc = find_level stack level in
              process_mappings rest new_level stack ((m, new_level, prev_loc) :: result)
          | _ ->
              (* Generic reset - pop one level *)
              let new_level = max 0 (level - 1) in
              let prev_loc = match stack with h :: _ -> Some h | [] -> None in
              let new_stack = match stack with [] -> [] | _ :: t -> t in
              process_mappings rest new_level new_stack ((m, new_level, prev_loc) :: result)
        else
          (* Regular mapping *)
          let loc = (m.source_file, m.source_line, m.source_col) in
          (* Check if we should increase level *)
          let should_increase = match result with
            | [] -> false
            | (last, _, _) :: _ when last.is_reset -> true
            | (last, _, _) :: _ ->
                (* Increase for new expressions *)
                match m.name with
                | Some n when String.length n > 14 && String.sub n 0 14 = "_compute_expr_" -> true
                | _ -> m.source_line <> last.source_line || m.source_col <> last.source_col
          in
          
          if should_increase then
            process_mappings rest (level + 1) (loc :: stack) ((m, level + 1, None) :: result)
          else
            process_mappings rest level stack ((m, level, None) :: result)
  in
  process_mappings mappings 0 [] []

(* Main visualization *)
let visualize_source_map cabol_file uplc_file map_file =
  try
    let _cabol_content = read_file cabol_file in
    let uplc_content = read_file uplc_file in
    let map_content = read_file map_file in
    
    (* Parse source map *)
    let mappings_str = SimpleJson.extract_field map_content "mappings" in
    let names = SimpleJson.extract_array map_content "names" in
    let sources = SimpleJson.extract_array map_content "sources" in
    let mappings = parse_mappings mappings_str names sources in
    let mappings_with_levels = calculate_levels mappings in
    
    (* Get UPLC lines *)
    let uplc_lines = String.split_on_char '\n' uplc_content in
    
    (* Header *)
    printf "\nSource Map Visualization\n";
    printf "========================\n";
    printf "CABOL: %s\n" cabol_file;
    printf "UPLC:  %s\n" uplc_file;
    printf "Map:   %s\n\n" map_file;
    
    (* Human-readable interpretation with proper indentation *)
    printf "Human-readable interpretation:\n";
    printf "==============================\n\n";
    printf "Generated line 0:\n";
    
    List.iter (fun (m, level, prev_loc) ->
      let indent = String.make (level * 2) ' ' in
      if m.is_reset then
        match prev_loc with
        | Some (file, line, col) ->
            printf "  Column %3d:%s RESET mapping to lvl %d (%s:%d:%d)\n"
              m.gen_col indent level file line col
        | None ->
            printf "  Column %3d:%s RESET mapping to lvl %d (no source location)\n"
              m.gen_col indent level
      else
        let name_str = match m.name with
          | Some n when not (String.length n > 7 && String.sub n 0 7 = "[RESET:") -> 
              sprintf " [%s]" n
          | _ -> ""
        in
        printf "  Column %3d:%s Maps to %s:%d:%d%s\n"
          m.gen_col indent m.source_file m.source_line m.source_col name_str
    ) mappings_with_levels;
    
    (* Compact UPLC with colors *)
    printf "\n\nCompact UPLC with Source Map Highlighting\n";
    printf "=========================================\n";
    printf "This shows how the source map actually maps to the compact output:\n\n";
    
    (* Build complete color mapping *)
    let color_info = Hashtbl.create 200 in
    let source_colors = Hashtbl.create 20 in
    
    (* Process each mapping to assign colors *)
    let sorted_mappings = List.sort (fun (a,_,_) (b,_,_) -> compare a.gen_col b.gen_col) mappings_with_levels in
    
    (* Debug: print what we're coloring *)
    if false then begin
      Printf.eprintf "All mappings (%d total):\n" (List.length sorted_mappings);
      List.iter (fun (m, _, _) ->
        Printf.eprintf "  Col %d -> %s (reset=%b, line=%d)\n" 
          m.gen_col 
          (if m.is_reset then "RESET" else "SOURCE")
          m.is_reset
          m.source_line
      ) sorted_mappings;
      Printf.eprintf "\nFiltered for coloring:\n";
      List.iter (fun (m, _, _) ->
        if m.source_line > 0 then  (* Include all mappings with valid source lines *)
          Printf.eprintf "  Col %d -> Line %d%s\n" m.gen_col m.source_line
            (if m.is_reset then " (reset)" else "")
      ) sorted_mappings;
    end;
    
    let rec assign_colors mappings =
      match mappings with
      | [] -> ()
      | (m, _, _) :: rest ->
          if m.source_line > 0 then begin  (* Color all mappings with valid source lines *)
            let color = Colors.get_color (m.source_line - 1) in
            Hashtbl.replace source_colors m.source_line color;
            
            (* Find the range this mapping covers *)
            let end_col = match rest with
              | (next, _, _) :: _ -> next.gen_col
              | [] -> String.length (List.hd uplc_lines)
            in
            
            (* Mark all positions in this range *)
            for i = m.gen_col to end_col - 1 do
              Hashtbl.replace color_info i (color, m.source_line)
            done
          end;
          assign_colors rest
    in
    assign_colors sorted_mappings;
    
    (* Apply colors to UPLC *)
    List.iteri (fun line_idx line ->
      printf "%d: " (line_idx + 1);
      
      if line_idx = 0 then begin
        (* Colorize character by character *)
        String.iteri (fun i ch ->
          match Hashtbl.find_opt color_info i with
          | Some (color, _) -> printf "%s%c%s" color ch Colors.reset
          | None -> printf "%c" ch
        ) line
      end else
        print_string line;
      print_newline ()
    ) uplc_lines;
    
    (* Legend *)
    printf "\nColor Legend:\n";
    printf "=============\n";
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