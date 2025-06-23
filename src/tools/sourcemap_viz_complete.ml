(** Complete source map visualization showing reset contexts *)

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
  
  let gray = "\027[90m"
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
  is_reset: bool;
  reset_context: string option;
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
          
          let info = {
            gen_line = line_idx + 1;
            gen_col = state.Vlq_decoder.generated_col;
            source_line = state.Vlq_decoder.source_line + 1;
            source_col = state.Vlq_decoder.source_col;
            source_file = if state.Vlq_decoder.source_file_idx < List.length sources
                         then List.nth sources state.Vlq_decoder.source_file_idx
                         else "unknown";
            name = name_opt;
            is_reset;
            reset_context;
          } in
          mappings := info :: !mappings
      | None -> ()
    ) segments
  ) decoded;
  
  (* Debug: print names *)
  if false then begin
    Printf.eprintf "Names array: ";
    List.iter (fun n -> Printf.eprintf "\"%s\" " n) names;
    Printf.eprintf "\n"
  end;
  List.rev !mappings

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
    
    (* Header *)
    printf "\nComplete Source Map Visualization\n";
    printf "=================================\n";
    printf "CABOL: %s\n" cabol_file;
    printf "UPLC:  %s\n" uplc_file;
    printf "Map:   %s\n\n" map_file;
    
    (* Show mappings with reset contexts *)
    printf "All Mappings (including resets):\n";
    printf "--------------------------------\n";
    List.iter (fun m ->
      (* Debug each mapping *)
      if false then
        Printf.eprintf "Debug: col=%d line=%d name=%s is_reset=%b\n"
          m.gen_col m.source_line 
          (Option.value m.name ~default:"none")
          m.is_reset;
      
      if m.is_reset then
        printf "  UPLC %d:%d → %s[RESET to %s]%s\n"
          m.gen_line m.gen_col
          Colors.gray
          (Option.value m.reset_context ~default:"unknown")
          Colors.reset
      else
        let name_str = match m.name with
          | Some n -> Printf.sprintf " [%s]" n
          | None -> ""
        in
        let file = if m.source_file = "unknown" && List.length sources > 0 
                   then List.hd sources 
                   else m.source_file in
        printf "  UPLC %d:%d → CABOL %s:%d%s\n"
          m.gen_line m.gen_col
          file m.source_line name_str
    ) mappings;
    
    (* Show UPLC with inline annotations *)
    printf "\nUPLC with inline annotations:\n";
    printf "-----------------------------\n";
    let uplc_lines = String.split_on_char '\n' uplc_content in
    List.iteri (fun line_idx line ->
      let line_num = line_idx + 1 in
      printf "%3d: " line_num;
      
      (* Get mappings for this line *)
      let line_mappings = List.filter (fun m -> m.gen_line = line_num) mappings in
      let sorted = List.sort (fun a b -> compare a.gen_col b.gen_col) line_mappings in
      
      (* Print line with annotations *)
      let rec print_with_annotations col mappings =
        match mappings with
        | [] -> 
            if col < String.length line then
              print_string (String.sub line col (String.length line - col))
        | m :: rest ->
            (* Print text before mapping *)
            if col < m.gen_col && m.gen_col <= String.length line then
              print_string (String.sub line col (m.gen_col - col));
            
            (* Print annotation *)
            if m.is_reset then
              printf "%s«RESET:%s»%s" 
                Colors.gray 
                (Option.value m.reset_context ~default:"?")
                Colors.reset
            else if m.source_line > 0 then
              printf "%s«L%d»%s" 
                (Colors.get_color m.source_line)
                m.source_line
                Colors.reset;
            
            print_with_annotations m.gen_col rest
      in
      
      print_with_annotations 0 sorted;
      print_newline ()
    ) uplc_lines;
    
    (* Legend *)
    printf "\nLegend:\n";
    printf "-------\n";
    printf "  «L#» = Maps to CABOL line #\n";
    printf "  «RESET:context» = Reset to parent context\n"
    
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