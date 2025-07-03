(** Source Map v3 format generator *)

open Position_tracker

(* Delta encoding state *)
type delta_state = {
  mutable prev_gen_col : int;
  mutable prev_source_idx : int;
  mutable prev_source_line : int;
  mutable prev_source_col : int;
  mutable prev_name_idx : int;
}

let json_escape s =
  let buf = Buffer.create (String.length s) in
  String.iter (function
    | '"' -> Buffer.add_string buf "\\\""
    | '\\' -> Buffer.add_string buf "\\\\"
    | '\n' -> Buffer.add_string buf "\\n"
    | '\r' -> Buffer.add_string buf "\\r"
    | '\t' -> Buffer.add_string buf "\\t"
    | c -> Buffer.add_char buf c
  ) s;
  Buffer.contents buf

(** Remove leading ./ from paths for cleaner sourcemap paths *)
let clean_path path =
  if String.length path >= 2 && String.sub path 0 2 = "./" then
    String.sub path 2 (String.length path - 2)
  else
    path

(** Convert mappings to VLQ segments with delta encoding and names *)
let mappings_to_segments_with_names mappings name_index source_index =
  (* Sort mappings by position *)
  let sorted_mappings = List.sort (fun m1 m2 ->
    let line_cmp = compare m1.generated_pos.line m2.generated_pos.line in
    if line_cmp = 0 then
      compare m1.generated_pos.column m2.generated_pos.column
    else
      line_cmp
  ) mappings in
  
  (* Group by line *)
  let rec group_by_line mappings current_line acc_lines acc_line =
    match mappings with
    | [] -> 
        let lines = if acc_line = [] then acc_lines else acc_line :: acc_lines in
        List.rev lines
    | m :: rest ->
        if m.generated_pos.line = current_line then
          group_by_line rest current_line acc_lines (m :: acc_line)
        else if m.generated_pos.line > current_line then
          (* Fill empty lines with empty arrays *)
          (* Need to account for the current line if it's empty *)
          let gap = m.generated_pos.line - current_line in
          let empty_lines = 
            if acc_line = [] then
              (* Current line is empty, need gap empty lines *)
              List.init gap (fun _ -> [])
            else
              (* Current line has content, need gap-1 empty lines *)
              List.init (gap - 1) (fun _ -> [])
          in
          let new_acc_lines = 
            if acc_line = [] then 
              List.rev_append empty_lines acc_lines
            else 
              List.rev_append empty_lines (List.rev acc_line :: acc_lines)
          in
          group_by_line (m :: rest) m.generated_pos.line new_acc_lines []
        else
          failwith "Mappings not properly sorted"
  in
  
  let line_groups = 
    if sorted_mappings = [] then [[]]
    else group_by_line sorted_mappings 1 [] []
  in
  
  (* State for delta encoding *)
  let state : delta_state = {
    prev_gen_col = 0;
    prev_source_idx = 0;
    prev_source_line = 0;
    prev_source_col = 0;
    prev_name_idx = 0;
  } in
  
  (* Convert each line group to segments *)
  List.map (fun line_mappings ->
    (* Reset column for each new line *)
    state.prev_gen_col <- 0;
    
    List.map (fun m ->
      let gen_col_delta = m.generated_pos.column - state.prev_gen_col in
      
      (* Check if this is a termination mapping (dummy location) *)
      if m.source_loc = Cabol_common.Ast.dummy_loc then begin
        (* Termination mapping - only emit column delta *)
        state.prev_gen_col <- m.generated_pos.column;
        [gen_col_delta]
      end else begin
        (* Regular mapping *)
        (* Look up source file index *)
        let source_idx = 
          try List.assoc m.source_loc.Cabol_common.Ast.filename source_index
          with Not_found -> 0  (* Shouldn't happen *)
        in
        let source_idx_delta = source_idx - state.prev_source_idx in
        
        (* Source position - convert to 0-based *)
        let source_line = m.source_loc.Cabol_common.Ast.line_start - 1 in
        let source_col = m.source_loc.Cabol_common.Ast.col_start in
        let source_line_delta = source_line - state.prev_source_line in
        let source_col_delta = source_col - state.prev_source_col in
        
        (* Check if we have a name *)
        let segment = match m.name with
          | Some n when List.mem_assoc n name_index ->
              let name_idx = List.assoc n name_index in
              let name_idx_delta = name_idx - state.prev_name_idx in
              state.prev_name_idx <- name_idx;
              [gen_col_delta; source_idx_delta; source_line_delta; source_col_delta; name_idx_delta]
          | _ ->
              [gen_col_delta; source_idx_delta; source_line_delta; source_col_delta]
        in
        
        (* Update state *)
        state.prev_gen_col <- m.generated_pos.column;
        state.prev_source_idx <- source_idx;
        state.prev_source_line <- source_line;
        state.prev_source_col <- source_col;
        
        segment
      end
    ) (List.rev line_mappings)  (* Reverse to get original order *)
  ) line_groups

(** Convert mappings to VLQ segments with delta encoding *)
let mappings_to_segments mappings =
  (* Sort mappings by position *)
  let sorted_mappings = List.sort (fun m1 m2 ->
    let line_cmp = compare m1.generated_pos.line m2.generated_pos.line in
    if line_cmp = 0 then
      compare m1.generated_pos.column m2.generated_pos.column
    else
      line_cmp
  ) mappings in
  
  (* Group by line *)
  let rec group_by_line mappings current_line acc_lines acc_line =
    match mappings with
    | [] -> 
        let lines = if acc_line = [] then acc_lines else acc_line :: acc_lines in
        List.rev lines
    | m :: rest ->
        if m.generated_pos.line = current_line then
          group_by_line rest current_line acc_lines (m :: acc_line)
        else if m.generated_pos.line > current_line then
          (* Fill empty lines with empty arrays *)
          (* Need to account for the current line if it's empty *)
          let gap = m.generated_pos.line - current_line in
          let empty_lines = 
            if acc_line = [] then
              (* Current line is empty, need gap empty lines *)
              List.init gap (fun _ -> [])
            else
              (* Current line has content, need gap-1 empty lines *)
              List.init (gap - 1) (fun _ -> [])
          in
          let new_acc_lines = 
            if acc_line = [] then 
              List.rev_append empty_lines acc_lines
            else 
              List.rev_append empty_lines (List.rev acc_line :: acc_lines)
          in
          group_by_line (m :: rest) m.generated_pos.line new_acc_lines []
        else
          failwith "Mappings not properly sorted"
  in
  
  let line_groups = 
    if sorted_mappings = [] then [[]]
    else group_by_line sorted_mappings 1 [] []
  in
  
  (* State for delta encoding *)
  let state : delta_state = {
    prev_gen_col = 0;
    prev_source_idx = 0;
    prev_source_line = 0;
    prev_source_col = 0;
    prev_name_idx = 0;
  } in
  
  (* Convert each line group to segments *)
  List.map (fun line_mappings ->
    (* Reset column for each new line *)
    state.prev_gen_col <- 0;
    
    List.map (fun m ->
      let gen_col_delta = m.generated_pos.column - state.prev_gen_col in
      
      (* For now, always use source index 0 (single source file) *)
      let source_idx = 0 in
      let source_idx_delta = source_idx - state.prev_source_idx in
      
      (* Source position - convert to 0-based *)
      let source_line = m.source_loc.Cabol_common.Ast.line_start - 1 in
      let source_col = m.source_loc.Cabol_common.Ast.col_start in
      let source_line_delta = source_line - state.prev_source_line in
      let source_col_delta = source_col - state.prev_source_col in
      
      (* Update state *)
      state.prev_gen_col <- m.generated_pos.column;
      state.prev_source_idx <- source_idx;
      state.prev_source_line <- source_line;
      state.prev_source_col <- source_col;
      
      (* Create segment: [genCol, sourceIdx, sourceLine, sourceCol] *)
      [gen_col_delta; source_idx_delta; source_line_delta; source_col_delta]
    ) (List.rev line_mappings)  (* Reverse to get original order *)
  ) line_groups

let generate ~input_file:_ ~output_file ~mappings =
  (* Collect unique source files, excluding dummy locations *)
  let sources = 
    let files = List.fold_left (fun acc m ->
      (* Skip dummy locations (empty filename or 0:0 position) *)
      if m.Position_tracker.source_loc = Cabol_common.Ast.dummy_loc then
        acc
      else
        let file = m.Position_tracker.source_loc.Cabol_common.Ast.filename in
        if file = "" || List.mem file acc then acc else file :: acc
    ) [] mappings in
    List.sort String.compare files
  in
  
  (* Collect unique source names (not UPLC builtins) *)
  let names = 
    List.fold_left (fun acc m ->
      match m.Position_tracker.name with
      | Some n when not (List.mem n acc) -> 
          n :: acc
      | _ -> acc
    ) [] mappings |> List.rev
  in
  
  (* Build name index *)
  let name_index = 
    List.mapi (fun i name -> (name, i)) names
  in
  
  (* Build source file index *)
  let source_index = 
    List.mapi (fun i file -> (file, i)) sources
  in
  
  (* Convert mappings to VLQ segments with name indices *)
  let segments = mappings_to_segments_with_names mappings name_index source_index in
  
  (* Encode to VLQ *)
  let encoded_mappings = Vlq_encoder.encode_mappings segments in
  
  (* Generate JSON *)
  Printf.sprintf {|{
  "version": 3,
  "file": "%s",
  "sourceRoot": "",
  "sources": [%s],
  "names": [%s],
  "mappings": "%s"
}|}
    (json_escape (clean_path output_file))
    (String.concat ", " (List.map (fun f -> Printf.sprintf "\"%s\"" (json_escape (clean_path f))) sources))
    (String.concat ", " (List.map (fun n -> Printf.sprintf "\"%s\"" (json_escape n)) names))
    encoded_mappings