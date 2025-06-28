(** CABOL Preprocessor Implementation *)

open Printf

type copy_stmt = {
  filename : string;
  replacing : (string * string) list option;
}

exception CopyFileNotFound of string
exception CircularCopy of string list

(** Regular expression for matching COPY statements *)
let copy_stmt_re = Str.regexp 
  "\\(^\\|\n\\)[ \t]*COPY[ \t]+\\([^ \t.\n]+\\)\\([ \t\n]+REPLACING[^.]*\\)?\\."

(** Regular expression for REPLACING clause pairs *)
let replacing_pair_re = Str.regexp 
  "==\\([^=]+\\)==[ \t\n]+BY[ \t\n]+==\\([^=]+\\)=="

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

(** Read entire file content *)
let read_file filename =
  let ic = open_in filename in
  let content = really_input_string ic (in_channel_length ic) in
  close_in ic;
  content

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

(** Apply replacements using pseudo-text delimiters *)
let apply_replacements replacements content =
  List.fold_left (fun text (pattern, replacement) ->
    (* Create regex that matches the pattern with == delimiters *)
    let pattern_with_delims = "==" ^ pattern ^ "==" in
    let pattern_re = Str.regexp (Str.quote pattern_with_delims) in
    Str.global_replace pattern_re replacement text
  ) content replacements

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
      let replacing = 
        try
          (* Try to get the REPLACING group - it might not exist *)
          let replacing_clause = Str.matched_group 3 content in
          (* Extract just the REPLACING part without the "REPLACING" keyword *)
          let replacing_text = 
            try
              let re = Str.regexp "REPLACING[ \t\n]+" in
              if Str.string_match re replacing_clause 0 then
                String.sub replacing_clause (Str.match_end ()) 
                  (String.length replacing_clause - Str.match_end ())
              else
                (* Try with leading whitespace *)
                let re2 = Str.regexp "[ \t\n]+REPLACING[ \t\n]+" in
                if Str.string_match re2 replacing_clause 0 then
                  String.sub replacing_clause (Str.match_end ()) 
                    (String.length replacing_clause - Str.match_end ())
                else
                  replacing_clause
            with _ -> replacing_clause
          in
          Some (parse_replacing replacing_text)
        with Not_found | Invalid_argument _ -> None
      in
      let stmt = { filename = String.trim filename; replacing } in
      find_all ((stmt, match_start, match_end, matched) :: acc) match_end
    with Not_found | Invalid_argument _ -> List.rev acc
  in
  find_all [] 0

(** Expand a single COPY statement *)
let rec expand_copy ~copy_dirs ~seen stmt =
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
  
  (* Recursively expand any COPY statements in the copybook *)
  preprocess_content ~copy_dirs ~seen:(filepath :: seen) content

(** Preprocess content by expanding all COPY statements *)
and preprocess_content ~copy_dirs ~seen content =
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