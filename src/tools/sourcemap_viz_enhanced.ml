(** Enhanced source map visualization showing all mappings clearly *)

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
  
  let gray = "\027[90m" (* dark gray for no-loc *)
  let get_color idx = colors.(idx mod Array.length colors)
end

(* Read file contents *)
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

(* Mapping info *)
type mapping_info = {
  gen_line: int;
  gen_col: int;
  source_line: int;
  source_col: int;
  source_file: string;
  name: string option;
}

(* Parse mappings *)
let parse_mappings mappings_str names sources =
  let decoded = Vlq_decoder.decode_mappings mappings_str in
  let state = Vlq_decoder.create_decode_state () in
  let mappings = ref [] in
  
  List.iter (fun (line_idx, segments) ->
    state.Vlq_decoder.generated_col <- 0;
    List.iter (fun (_vlq, values, _decoded) ->
      match Vlq_decoder.decode_mapping_segment state values with
      | Some _ ->
          let info = {
            gen_line = line_idx + 1;
            gen_col = state.Vlq_decoder.generated_col;
            source_line = state.Vlq_decoder.source_line + 1;
            source_col = state.Vlq_decoder.source_col;
            source_file = if state.Vlq_decoder.source_file_idx < List.length sources
                         then List.nth sources state.Vlq_decoder.source_file_idx
                         else "unknown";
            name = if state.Vlq_decoder.name_idx >= 0 && 
                     state.Vlq_decoder.name_idx < List.length names
                   then Some (List.nth names state.Vlq_decoder.name_idx)
                   else None;
          } in
          mappings := info :: !mappings
      | None -> ()
    ) segments
  ) decoded;
  
  List.rev !mappings

(* Build color map from source lines *)
let build_color_map mappings =
  let color_idx = ref 0 in
  let source_colors = Hashtbl.create 20 in
  let no_loc_colors = Hashtbl.create 20 in
  
  (* First pass: assign colors to source locations *)
  List.iter (fun info ->
    let key = Printf.sprintf "%s:%d" info.source_file info.source_line in
    if not (Hashtbl.mem source_colors key) then begin
      Hashtbl.add source_colors key (Colors.get_color !color_idx);
      incr color_idx
    end
  ) mappings;
  
  (source_colors, no_loc_colors)

(* Apply colors to UPLC text *)
let colorize_uplc uplc_text mappings =
  let lines = String.split_on_char '\n' uplc_text in
  let (source_colors, _) = build_color_map mappings in
  
  (* Sort mappings by position *)
  let sorted_mappings = List.sort (fun a b ->
    compare (a.gen_line, a.gen_col) (b.gen_line, b.gen_col)
  ) mappings in
  
  (* Process each line *)
  let colored_lines = List.mapi (fun line_idx line ->
    let line_num = line_idx + 1 in
    let line_mappings = List.filter (fun m -> m.gen_line = line_num) sorted_mappings in
    
    if line_mappings = [] then
      line
    else
      let buffer = Buffer.create (String.length line * 2) in
      let pos = ref 0 in
      
      (* Add segments between mappings as gray (no source) *)
      let rec process_mappings = function
        | [] ->
            (* Add remaining text *)
            if !pos < String.length line then begin
              Buffer.add_string buffer Colors.gray;
              Buffer.add_substring buffer line !pos (String.length line - !pos);
              Buffer.add_string buffer Colors.reset
            end
        | m :: rest ->
            (* Add gray text before mapping *)
            if !pos < m.gen_col then begin
              Buffer.add_string buffer Colors.gray;
              Buffer.add_substring buffer line !pos (m.gen_col - !pos);
              Buffer.add_string buffer Colors.reset
            end;
            
            (* Find extent of this mapping *)
            let next_col = match rest with
              | [] -> String.length line
              | next :: _ -> min next.gen_col (String.length line)
            in
            
            (* Add colored mapped text *)
            if m.gen_col < String.length line then begin
              let key = Printf.sprintf "%s:%d" m.source_file m.source_line in
              let color = try Hashtbl.find source_colors key 
                         with Not_found -> Colors.gray in
              Buffer.add_string buffer color;
              Buffer.add_substring buffer line m.gen_col 
                (min (next_col - m.gen_col) (String.length line - m.gen_col));
              Buffer.add_string buffer Colors.reset;
              pos := next_col
            end;
            
            process_mappings rest
      in
      
      process_mappings line_mappings;
      Buffer.contents buffer
  ) lines in
  
  String.concat "\n" colored_lines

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
    
    (* Split content into lines *)
    let cabol_lines = String.split_on_char '\n' cabol_content in
    let _uplc_lines = String.split_on_char '\n' uplc_content in
    
    (* Header *)
    printf "\nEnhanced Source Map Visualization\n";
    printf "=================================\n";
    printf "CABOL: %s\n" cabol_file;
    printf "UPLC:  %s\n" uplc_file;
    printf "Map:   %s\n\n" map_file;
    
    (* Show CABOL source with line numbers and colors *)
    printf "CABOL Source:\n";
    printf "-------------\n";
    let (source_colors, _) = build_color_map mappings in
    List.iteri (fun i line ->
      let line_num = i + 1 in
      let key = Printf.sprintf "%s:%d" cabol_file line_num in
      let color = try Hashtbl.find source_colors key 
                 with Not_found -> "" in
      if color <> "" then
        printf "%s%3d: %s%s\n" color line_num line Colors.reset
      else
        printf "%3d: %s\n" line_num line
    ) cabol_lines;
    
    (* Show UPLC with colors *)
    printf "\nUPLC Output (colored by source mapping):\n";
    printf "---------------------------------------\n";
    printf "%sGray text%s = no source location\n\n" Colors.gray Colors.reset;
    
    let colored_uplc = colorize_uplc uplc_content mappings in
    let colored_lines = String.split_on_char '\n' colored_uplc in
    List.iteri (fun i line ->
      printf "%3d: %s\n" (i + 1) line
    ) colored_lines;
    
    (* Show mappings *)
    printf "\nMappings:\n";
    printf "---------\n";
    List.iter (fun m ->
      let name_str = match m.name with
        | Some n -> Printf.sprintf " [%s]" n
        | None -> ""
      in
      printf "  UPLC %d:%d → CABOL line %d%s\n"
        m.gen_line m.gen_col m.source_line name_str
    ) mappings;
    
    (* Color legend *)
    printf "\nColor Legend:\n";
    printf "-------------\n";
    Hashtbl.iter (fun key color ->
      let parts = String.split_on_char ':' key in
      match parts with
      | [_file; line] ->
          printf "%s████%s → Line %s\n" color Colors.reset line
      | _ -> ()
    ) source_colors;
    printf "%s████%s → No source location\n" Colors.gray Colors.reset
    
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