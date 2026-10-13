(** CABOL Preprocessor Implementation *)

(* Global cache instance *)
let cache = Preprocessor_cache.create ()

type copy_stmt = {
  filename : string;
  replacing : (string * string) list option;
  suppressing : string list option;
}

exception CopyFileNotFound of string
(* M55: a REPLACING/SUPPRESSING clause that parses to zero pairs is a
   malformed COPY — refuse loudly instead of silently proceeding with no
   replacements applied. *)
exception InvalidReplacingClause of string
exception CircularCopy of string list

(** Regular expression for matching COPY statements.
    DEF-C-09: the name group admits ONE dotted extension
    ("[^\t\n .]+\.[^\t\n .]+"), so "COPY foo.cpy." consumes the whole
    statement instead of matching "COPY foo." and leaving a stray
    "cpy." in the text (which could then parse as a paragraph label).
    Group layout: 1 = (^|\n), 2 = name (optional group 3 = ".ext"),
    4 = REPLACING/SUPPRESSING clause. [Str] has no non-capturing
    groups, which is why the clause moved from group 3 to group 4. *)
let copy_stmt_re = Str.regexp
  "\\(^\\|\n\\)[ \t]*COPY[ \t]+\\([^ \t.\n]+\\(\\.[^ \t.\n]+\\)?\\)\\([ \t\n]+\\(REPLACING\\|SUPPRESSING\\)[^.]*\\)?\\."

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

(** Find a copybook file by trying different extensions. LD-C7: the
    containing file's directory first, then the [-I] directories, never
    the working directory. [containing_dir] is [None] only for
    freestanding strings, which have no containing file. *)
let find_copybook ~copy_dirs ~containing_dir name =
  let extensions = [".cpy"; ".copy"; ".cabol"; ""] in
  let try_path dir =
    List.find_map (fun ext ->
      let path = Filename.concat dir (name ^ ext) in
      if Sys.file_exists path then Some path else None
    ) extensions
  in
  let dirs =
    match containing_dir with
    | Some dir -> dir :: copy_dirs
    | None -> copy_dirs
  in
  match List.find_map try_path dirs with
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

(** M9: the plain-string transformations ([apply_replacements],
    [apply_suppressing], [process_replace_directives], [expand_copy],
    [preprocess_content_uncached]) used to duplicate the located pipeline
    function-by-function. They are now derived from the located pipeline
    at the bottom of this file; the located pipeline is authoritative. *)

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
          (* Try to get the REPLACING/SUPPRESSING clause (group 4 since
             DEF-C-09 added the optional dotted-extension group 3) *)
          let clause = Str.matched_group 4 content in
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
            let pairs = parse_replacing replacing_text in
            if pairs = [] then
              raise
                (InvalidReplacingClause
                   (Printf.sprintf
                      "COPY %s declares REPLACING but no pattern => replacement                        pairs could be parsed"
                      (String.trim filename)));
            (Some pairs, None)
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
            let suppressing = parse_suppressing suppressing_text in
            if suppressing = [] then
              raise
                (InvalidReplacingClause
                   (Printf.sprintf
                      "COPY %s declares SUPPRESSING but it could not be parsed"
                      (String.trim filename)));
            (None, Some suppressing)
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


(** A byte-boundary origin table for preprocessed text.  Each table has
    [String.length text + 1] entries.  A transformed boundary can join two
    discontinuous physical spans, so its left and right origins must remain
    distinct: token ends use [left_origins], while token starts use
    [right_origins]. *)
type origin = {
  filename : string;
  line : int;
  column : int;
}

type preprocessed = {
  text : string;
  left_origins : origin array;
  right_origins : origin array;
}

let source_text ~filename text =
  let line = ref 1 in
  let column = ref 0 in
  let origins =
    Array.make (String.length text + 1) { filename; line = 1; column = 0 }
  in
  for offset = 0 to String.length text do
    origins.(offset) <- { filename; line = !line; column = !column };
    if offset < String.length text then
      if text.[offset] = '\n' then begin
        incr line;
        column := 0
      end else
        incr column
  done;
  { text; left_origins = Array.copy origins; right_origins = origins }

let constant_origin_text origin text =
  {
    text;
    left_origins = Array.make (String.length text + 1) origin;
    right_origins = Array.make (String.length text + 1) origin;
  }

let sub_text located offset length =
  if offset < 0 || length < 0 || offset + length > String.length located.text then
    invalid_arg "Preprocessor.sub_text";
  {
    text = String.sub located.text offset length;
    left_origins = Array.sub located.left_origins offset (length + 1);
    right_origins = Array.sub located.right_origins offset (length + 1);
  }

let concat_text pieces =
  let length =
    List.fold_left (fun total piece -> total + String.length piece.text) 0 pieces
  in
  match pieces with
  | [] -> invalid_arg "Preprocessor.concat_text: no origin-bearing pieces"
  | first :: _ ->
      let buffer = Buffer.create length in
      let left_origins = Array.make (length + 1) first.left_origins.(0) in
      let right_origins = Array.make (length + 1) first.right_origins.(0) in
      let offset = ref 0 in
      let first_piece = ref true in
      List.iter
        (fun piece ->
          Buffer.add_string buffer piece.text;
          let piece_length = String.length piece.text in
          if !first_piece then begin
            left_origins.(0) <- piece.left_origins.(0);
            right_origins.(0) <- piece.right_origins.(0);
            first_piece := false
          end else
            (* Keep the origin immediately before the join, but replace the
               origin immediately after it.  This also handles zero-length
               pieces that retain a removed directive or suppressed suffix's
               physical EOF. *)
            right_origins.(!offset) <- piece.right_origins.(0);
          if piece_length > 0 then begin
            Array.blit piece.left_origins 1 left_origins (!offset + 1)
              piece_length;
            Array.blit piece.right_origins 1 right_origins (!offset + 1)
              piece_length
          end;
          offset := !offset + String.length piece.text)
        pieces;
      { text = Buffer.contents buffer; left_origins; right_origins }

let replacement_text located start_pos end_pos replacement =
  let old_length = end_pos - start_pos in
  let new_length = String.length replacement in
  let left_origins =
    Array.make (new_length + 1) located.left_origins.(start_pos)
  in
  let right_origins =
    Array.make (new_length + 1) located.right_origins.(start_pos)
  in
  for offset = 0 to new_length do
    let old_offset =
      if new_length = 0 then 0 else (offset * old_length) / new_length
    in
    left_origins.(offset) <- located.left_origins.(start_pos + old_offset);
    right_origins.(offset) <- located.right_origins.(start_pos + old_offset)
  done;
  { text = replacement; left_origins; right_origins }

let apply_replacements_located replacements located =
  List.fold_left
    (fun located (pattern, replacement) ->
      if pattern = "" then located
      else
        let regexp = Str.regexp (Str.quote pattern) in
        let rec collect pieces position =
          try
            let start_pos = Str.search_forward regexp located.text position in
            let end_pos = Str.match_end () in
            let prefix = sub_text located position (start_pos - position) in
            let replacement =
              replacement_text located start_pos end_pos replacement
            in
            collect (replacement :: prefix :: pieces) end_pos
          with Not_found ->
            List.rev
              (sub_text located position
                 (String.length located.text - position)
               :: pieces)
        in
        concat_text (collect [] 0))
    located replacements

let apply_suppressing_located suppressions located =
  let suppressed line =
    List.exists
      (fun pattern ->
        let delimited = "==" ^ pattern ^ "==" in
        try
          ignore
            (Str.search_forward (Str.regexp (Str.quote delimited)) line 0);
          true
        with Not_found -> false)
      suppressions
  in
  let rec lines pieces start_pos position =
    if position = String.length located.text then
      let line = sub_text located start_pos (position - start_pos) in
      let piece =
        if suppressed line.text then sub_text located position 0 else line
      in
      List.rev (piece :: pieces)
    else if located.text.[position] = '\n' then
      let line = sub_text located start_pos (position - start_pos + 1) in
      let next_position = position + 1 in
      let piece =
        if suppressed line.text then sub_text located next_position 0 else line
      in
      lines (piece :: pieces) next_position next_position
    else
      lines pieces start_pos (position + 1)
  in
  match lines [] 0 0 with
  | [] -> sub_text located (String.length located.text) 0
  | pieces -> concat_text pieces

let process_replace_directives_located located =
  let rec process_sections pieces current_replacements position =
    let off_match =
      try
        ignore (Str.search_forward replace_off_re located.text position);
        Some (Str.match_beginning (), Str.match_end ())
      with Not_found -> None
    in
    let replace_match =
      try
        ignore (Str.search_forward replace_directive_re located.text position);
        Some
          ( Str.match_beginning (),
            Str.match_end (),
            Str.matched_group 2 located.text )
      with Not_found -> None
    in
    let emit_section stop =
      apply_replacements_located current_replacements
        (sub_text located position (stop - position))
    in
    match off_match, replace_match with
    | None, None ->
        concat_text
          (List.rev
             (emit_section (String.length located.text) :: pieces))
    | Some (off_start, off_end), None ->
        process_sections (emit_section off_start :: pieces) [] off_end
    | Some (off_start, off_end), Some (replace_start, _, _)
      when off_start < replace_start ->
        process_sections (emit_section off_start :: pieces) [] off_end
    | None, Some (replace_start, replace_end, replace_text) ->
        process_sections (emit_section replace_start :: pieces)
          (extract_replace_pairs replace_text) replace_end
    | Some _, Some (replace_start, replace_end, replace_text) ->
        process_sections (emit_section replace_start :: pieces)
          (extract_replace_pairs replace_text) replace_end
  in
  process_sections [] [] 0

let rec preprocess_located_content ~copy_dirs ~containing_dir ~seen located =
  let located = process_replace_directives_located located in
  let copy_stmts = extract_copy_stmts located.text in
  List.fold_right
    (fun (stmt, start_pos, end_pos, _) current ->
      let prefix = sub_text current 0 start_pos in
      let suffix =
        sub_text current end_pos (String.length current.text - end_pos)
      in
      let statement_origin = current.right_origins.(start_pos) in
      let expanded = expand_copy_located ~copy_dirs ~containing_dir ~seen stmt
      in
      let separator =
        if
          String.length prefix.text > 0
          && prefix.text.[String.length prefix.text - 1] <> '\n'
          && String.length expanded.text > 0
          && expanded.text.[0] <> '\n'
        then [ constant_origin_text statement_origin "\n" ]
        else []
      in
      concat_text ([ prefix ] @ separator @ [ expanded; suffix ]))
    copy_stmts located

and expand_copy_located ~copy_dirs ~containing_dir ~seen stmt =
  let filepath = find_copybook ~copy_dirs ~containing_dir stmt.filename in
  if List.mem filepath seen then raise (CircularCopy (filepath :: seen));
  let located = source_text ~filename:filepath (read_file filepath) in
  let located =
    match stmt.replacing with
    | Some replacements -> apply_replacements_located replacements located
    | None -> located
  in
  let located =
    match stmt.suppressing with
    | Some suppressions -> apply_suppressing_located suppressions located
    | None -> located
  in
  (* Nested COPYs resolve from the copybook's own directory first. *)
  let containing_dir = Some (Filename.dirname filepath) in
  preprocess_located_content ~copy_dirs ~containing_dir
    ~seen:(filepath :: seen) located

(* ── M9: the plain-string pipeline is DERIVED from the located one ────

   The located pipeline above is authoritative: it performs exactly the
   REPLACE / COPY / REPLACING / SUPPRESSING transformations while
   threading a byte-boundary origin table. The historical plain-string
   entry points run the located pipeline and drop the origins, so there
   is exactly one implementation of each transformation.

   Behavioral notes against the deleted plain implementation:
   - [apply_replacements] with an EMPTY pattern used to insert the
     replacement at every character boundary (the plain regex path);
     the located pipeline — now the only implementation — skips empty
     patterns. Empty patterns are meaningless and M55 already rejects
     REPLACING clauses that parse to zero usable pairs.
   - The located pipeline inserts replacement text literally, while the
     old [Str.global_replace] path interpreted [\1]-style backreference
     templates in the replacement. [Str.quote]ed literal patterns never
     have groups, so those templates were already broken.
   - Nested copybook expansions are no longer memoized; DEF-C-13
     removed the top-level processed-text cache as well (its
     (content, seen) key could not account for copybook edits or
     different --copy-dirs, so it could return stale expansions).
     Copybook reads stay mtime-cached. Output text is unchanged. *)

let plain_origin_text = source_text ~filename:"<preprocessor-string>"

let apply_replacements replacements content =
  (apply_replacements_located replacements (plain_origin_text content)).text

let apply_suppressing suppressions content =
  (apply_suppressing_located suppressions (plain_origin_text content)).text

let process_replace_directives content =
  (process_replace_directives_located (plain_origin_text content)).text

let expand_copy ~copy_dirs ~containing_dir ~seen stmt =
  (expand_copy_located ~copy_dirs ~containing_dir ~seen stmt).text

let preprocess_content_uncached ~copy_dirs ~containing_dir ~seen content =
  (preprocess_located_content ~copy_dirs ~containing_dir ~seen
     (plain_origin_text content))
    .text

(** Preprocess content by expanding all COPY statements and processing
    REPLACE directives. DEF-C-13: no processed-text memo — the expansion
    depends on the resolved copybooks' on-disk contents (containing dir,
    --copy-dirs, edits), which no cheap key can capture; copybook READS
    stay mtime-cached in [Preprocessor_cache]. *)
let preprocess_content ~copy_dirs ~containing_dir ~seen content =
  preprocess_content_uncached ~copy_dirs ~containing_dir ~seen content

(** Main preprocessing functions *)
let preprocess_string ~copy_dirs content =
  preprocess_content ~copy_dirs ~containing_dir:None ~seen:[] content

let preprocess_file ~copy_dirs ~filename ~content =
  preprocess_content ~copy_dirs
    ~containing_dir:(Some (Filename.dirname filename))
    ~seen:[filename] content

let preprocess_file_with_origins ~copy_dirs ~filename ~content =
  preprocess_located_content ~copy_dirs
    ~containing_dir:(Some (Filename.dirname filename))
    ~seen:[ filename ] (source_text ~filename content)

let preprocessed_text preprocessed = preprocessed.text

let check_origin_offset preprocessed offset =
  if offset < 0 || offset >= Array.length preprocessed.right_origins then
    invalid_arg "Preprocessor.origin_at";
  offset

let start_origin_at preprocessed offset =
  preprocessed.right_origins.(check_origin_offset preprocessed offset)

let end_origin_at preprocessed offset =
  preprocessed.left_origins.(check_origin_offset preprocessed offset)

let origin_at = start_origin_at

(** Clear the cache *)
let clear_cache () =
  Preprocessor_cache.clear cache

(** Get cache statistics *)
let cache_stats () =
  Preprocessor_cache.stats cache
