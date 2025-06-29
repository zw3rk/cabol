(** CABOL Preprocessor Implementation *)

open Printf

(* Global cache instance *)
let cache = Preprocessor_cache.create ()

type copy_stmt = {
  filename : string;
  replacing : (string * string) list option;
  suppressing : string list option;
}

exception CopyFileNotFound of string
exception CircularCopy of string list

(** Regular expression for matching COPY statements *)
let copy_stmt_re = Str.regexp 
  "\\(^\\|\n\\)[ \t]*COPY[ \t]+\\([^ \t.\n]+\\)\\([ \t\n]+\\(REPLACING\\|SUPPRESSING\\)[^.]*\\)?\\."

(** Regular expression for REPLACING clause pairs *)
let replacing_pair_re = Str.regexp 
  "==\\([^=]+\\)==[ \t\n]+BY[ \t\n]+==\\([^=]+\\)=="

(** Regular expression for SUPPRESSING clause items *)
let suppressing_item_re = Str.regexp 
  "==\\([^=]+\\)=="

(** Regular expression for REPLACE directive - matches the whole directive *)
let replace_directive_re = Str.regexp
  "\\(^\\|\n\\)[ \t]*REPLACE[ \t]+\\([^.]+\\)\\."

(** Regular expression for REPLACE OFF directive *)
let replace_off_re = Str.regexp
  "\\(^\\|\n\\)[ \t]*REPLACE[ \t]+OFF[ \t]*\\."

(** Find a copybook file by trying different extensions *)
let find_copybook ~copy_dirs name =
  let extensions = [".cpy"; ".copy"; ".cabol"; ""] in
  let try_path dir =
    List.find_map (fun ext ->
      let path = Filename.concat dir (name ^ ext) in
      if Sys.file_exists path then Some path else None
    ) extensions
  in
  
  (* Try current directory first *)
  match try_path "." with
  | Some path -> path
  | None ->
      (* Try each copy directory *)
      match List.find_map try_path copy_dirs with
      | Some path -> path
      | None -> raise (CopyFileNotFound name)

(** Read a file - use cached version *)
let read_file filename =
  Preprocessor_cache.read_file_cached cache filename

(** Parse REPLACING clause to extract pairs *)
let parse_replacing replacing_text =
  let rec find_all_matches acc pos =
    try
      let _ = Str.search_forward replacing_pair_re replacing_text pos in
      let pattern = Str.matched_group 1 replacing_text in
      let replacement = Str.matched_group 2 replacing_text in
      let new_pos = Str.match_end () in
      find_all_matches ((String.trim pattern, String.trim replacement) :: acc) new_pos
    with 
    | Not_found -> List.rev acc
    | Invalid_argument _ -> List.rev acc  (* Handle regex match failures *)
  in
  find_all_matches [] 0

(** Parse SUPPRESSING clause to extract items *)
let parse_suppressing suppressing_text =
  let rec find_all_matches acc pos =
    try
      let _ = Str.search_forward suppressing_item_re suppressing_text pos in
      let item = Str.matched_group 1 suppressing_text in
      let new_pos = Str.match_end () in
      find_all_matches (String.trim item :: acc) new_pos
    with 
    | Not_found -> List.rev acc
    | Invalid_argument _ -> List.rev acc
  in
  find_all_matches [] 0

(** Apply replacements to content *)
let apply_replacements replacements content =
  List.fold_left (fun text (pattern, replacement) ->
    (* Just replace the pattern directly *)
    let pattern_re = Str.regexp (Str.quote pattern) in
    Str.global_replace pattern_re replacement text
  ) content replacements

(** Apply suppressions by removing lines containing the suppressed text *)
let apply_suppressing suppressions content =
  let lines = String.split_on_char '\n' content in
  let filtered_lines = List.filter (fun line ->
    not (List.exists (fun pattern ->
      (* Check if the line contains the pattern with == delimiters *)
      let pattern_with_delims = "==" ^ pattern ^ "==" in
      try
        let _ = Str.search_forward (Str.regexp (Str.quote pattern_with_delims)) line 0 in
        true
      with Not_found -> false
    ) suppressions)
  ) lines in
  String.concat "\n" filtered_lines

(** Extract COPY statements from content *)
let extract_copy_stmts content =
  let rec find_all acc pos =
    try
      let _ = Str.search_forward copy_stmt_re content pos in
      (* Capture positions before accessing groups *)
      let match_start = Str.match_beginning () in
      let match_end = Str.match_end () in
      let matched = Str.matched_string content in
      let filename = Str.matched_group 2 content in  (* Group 2 is filename *)
      let (replacing, suppressing) = 
        try
          (* Try to get the REPLACING/SUPPRESSING clause *)
          let clause = Str.matched_group 3 content in
          (* Check if it's REPLACING or SUPPRESSING *)
          if Str.string_match (Str.regexp ".*REPLACING") clause 0 then
            (* Extract just the REPLACING part *)
            let replacing_text = 
              try
                let re = Str.regexp "REPLACING[ \t\n]+" in
                if Str.string_match re clause 0 then
                  String.sub clause (Str.match_end ()) 
                    (String.length clause - Str.match_end ())
                else
                  (* Try with leading whitespace *)
                  let re2 = Str.regexp "[ \t\n]+REPLACING[ \t\n]+" in
                  if Str.string_match re2 clause 0 then
                    String.sub clause (Str.match_end ()) 
                      (String.length clause - Str.match_end ())
                  else
                    clause
              with _ -> clause
            in
            (Some (parse_replacing replacing_text), None)
          else if Str.string_match (Str.regexp ".*SUPPRESSING") clause 0 then
            (* Extract just the SUPPRESSING part *)
            let suppressing_text = 
              try
                let re = Str.regexp "SUPPRESSING[ \t\n]+" in
                if Str.string_match re clause 0 then
                  String.sub clause (Str.match_end ()) 
                    (String.length clause - Str.match_end ())
                else
                  (* Try with leading whitespace *)
                  let re2 = Str.regexp "[ \t\n]+SUPPRESSING[ \t\n]+" in
                  if Str.string_match re2 clause 0 then
                    String.sub clause (Str.match_end ()) 
                      (String.length clause - Str.match_end ())
                  else
                    clause
              with _ -> clause
            in
            (None, Some (parse_suppressing suppressing_text))
          else
            (None, None)
        with Not_found | Invalid_argument _ -> (None, None)
      in
      let stmt = { filename = String.trim filename; replacing; suppressing } in
      find_all ((stmt, match_start, match_end, matched) :: acc) match_end
    with Not_found | Invalid_argument _ -> List.rev acc
  in
  find_all [] 0


(** Extract REPLACE directive replacements *)
let extract_replace_pairs text =
  let rec find_all acc pos =
    try
      let _ = Str.search_forward replacing_pair_re text pos in
      let pattern = Str.matched_group 1 text in
      let replacement = Str.matched_group 2 text in
      let new_pos = Str.match_end () in
      find_all ((String.trim pattern, String.trim replacement) :: acc) new_pos
    with Not_found -> List.rev acc
  in
  find_all [] 0

(** Process REPLACE directives in content *)
let rec process_replace_directives content =
  (* Find all REPLACE directives and REPLACE OFF directives *)
  let rec process_sections acc current_replacements pos =
    (* First check for REPLACE OFF *)
    let off_match = 
      try 
        let _ = Str.search_forward replace_off_re content pos in
        Some (Str.match_beginning (), Str.match_end ())
      with Not_found -> None 
    in
    (* Then check for REPLACE directive *)
    let replace_match = 
      try 
        let _ = Str.search_forward replace_directive_re content pos in
        Some (Str.match_beginning (), Str.match_end (), Str.matched_group 2 content)
      with Not_found -> None 
    in
    
    match off_match, replace_match with
    | None, None ->
        (* No more directives, process remaining content *)
        let remaining = String.sub content pos (String.length content - pos) in
        let processed = apply_replacements current_replacements remaining in
        acc ^ processed
    | Some (off_start, off_end), None ->
        (* REPLACE OFF comes first *)
        let section = String.sub content pos (off_start - pos) in
        let processed = apply_replacements current_replacements section in
        (* Don't include the REPLACE OFF directive in output *)
        process_sections (acc ^ processed) [] off_end
    | Some (off_start, off_end), Some (rep_start, _, _) when off_start < rep_start ->
        (* REPLACE OFF comes first *)
        let section = String.sub content pos (off_start - pos) in
        let processed = apply_replacements current_replacements section in
        process_sections (acc ^ processed) [] off_end
    | None, Some (rep_start, rep_end, replace_text) ->
        (* REPLACE directive comes first *)
        let section = String.sub content pos (rep_start - pos) in
        let processed = apply_replacements current_replacements section in
        let new_replacements = extract_replace_pairs replace_text in
        (* Don't include the REPLACE directive in output *)
        process_sections (acc ^ processed) new_replacements rep_end
    | Some (off_start, _), Some (rep_start, rep_end, replace_text) when rep_start <= off_start ->
        (* REPLACE directive comes first *)
        let section = String.sub content pos (rep_start - pos) in
        let processed = apply_replacements current_replacements section in
        let new_replacements = extract_replace_pairs replace_text in
        process_sections (acc ^ processed) new_replacements rep_end
    | _ -> failwith "Unexpected pattern matching case"
  in
  process_sections "" [] 0

(** Preprocess content by expanding all COPY statements and processing REPLACE directives *)
and preprocess_content ~copy_dirs ~seen content =
  (* Check cache first *)
  match Preprocessor_cache.get_processed cache content seen with
  | Some result -> result
  | None ->
      (* Not in cache, process normally *)
      let result = preprocess_content_uncached ~copy_dirs ~seen content in
      Preprocessor_cache.store_processed cache content seen result;
      result

and preprocess_content_uncached ~copy_dirs ~seen content =
  (* First process REPLACE directives *)
  let content = process_replace_directives content in
  
  (* Then expand COPY statements *)
  let copy_stmts = extract_copy_stmts content in
  
  (* Process from end to beginning to maintain positions *)
  List.fold_right (fun (stmt, start_pos, end_pos, _) acc ->
    let prefix = String.sub acc 0 start_pos in
    let suffix = String.sub acc end_pos (String.length acc - end_pos) in
    let expanded = 
      try expand_copy ~copy_dirs ~seen stmt
      with exn ->
        (* Add comment about expansion failure *)
        sprintf "* COPY expansion failed: %s\n" (Printexc.to_string exn)
    in
    (* Ensure proper line breaks: if the prefix doesn't end with a newline
       and the expanded content doesn't start with one, add one *)
    let needs_newline_before = 
      String.length prefix > 0 && 
      prefix.[String.length prefix - 1] <> '\n' &&
      String.length expanded > 0 && 
      expanded.[0] <> '\n' 
    in
    let expanded = if needs_newline_before then "\n" ^ expanded else expanded in
    prefix ^ expanded ^ suffix
  ) copy_stmts content

(** Actual implementation of expand_copy *)
and expand_copy ~copy_dirs ~seen stmt =
  let filepath = find_copybook ~copy_dirs stmt.filename in
  
  (* Check for circular dependencies *)
  if List.mem filepath seen then
    raise (CircularCopy (filepath :: seen));
  
  (* Read copybook content *)
  let content = read_file filepath in
  
  (* Apply replacements if any *)
  let content = match stmt.replacing with
    | Some replacements -> apply_replacements replacements content
    | None -> content
  in
  
  (* Apply suppressions if any *)
  let content = match stmt.suppressing with
    | Some suppressions -> apply_suppressing suppressions content
    | None -> content
  in
  
  (* Recursively expand any COPY statements in the copybook *)
  preprocess_content ~copy_dirs ~seen:(filepath :: seen) content

(** Main preprocessing functions *)
let preprocess_string ~copy_dirs content =
  preprocess_content ~copy_dirs ~seen:[] content

let preprocess_file ~copy_dirs ~filename ~content =
  try
    preprocess_content ~copy_dirs ~seen:[filename] content
  with
  | CopyFileNotFound name ->
      failwith (sprintf "Copybook not found: %s (searched in: %s)" 
        name (String.concat ", " ("." :: copy_dirs)))
  | CircularCopy files ->
      failwith (sprintf "Circular COPY dependency detected: %s" 
        (String.concat " -> " (List.rev files)))

(** Clear the cache *)
let clear_cache () =
  Preprocessor_cache.clear cache

(** Get cache statistics *)
let cache_stats () =
  Preprocessor_cache.stats cache