(** Syntax helper for improved error messages and suggestions *)

(** M8: located semantic error raised by parser.mly grammar actions
    instead of raw [failwith]. The payload is
    [Semantic_error (code, message, startpos, endpos)] — a stable
    diagnostic code (see the code registry in parser.mly) plus the
    [Lexing] span of the offending production. [Parse] maps it to a
    located [parse_error] carrying the code.

    This lives in [Syntax_helper] rather than the generated [Parser]
    because menhir generates an abstract [parser.mli] that would hide a
    header-declared exception from [Parse].

    (YAGNI-3: the [open Lexing] went away with [get_context_help],
    its last unqualified user; the [Lexing.position] references above
    stay qualified.) *)
exception Semantic_error of string * string * Lexing.position * Lexing.position

(** QR integer-level source table (route landing 2026-10-03): maps a
    [data_description] to its source integer level when the level was
    spelled as a bare integer (02..06). Grammar actions record
    ([qr_note_source_level]) and read ([qr_check_level_shape]) this
    during one parse.

    It lives here rather than in the generated [Parser] (whose .mli
    is abstract) so [Lexer.reset_state] can clear it at the start of
    every parse. The table uses structural hashing, so without the
    reset a structurally identical entry from an earlier parse (same
    level mapping, name and clauses) would answer a later parse's
    lookup with a stale source level and misfire PARSE-041. *)
let qr_source_levels : (Cabol_common.Ast.data_description, int) Hashtbl.t =
  Hashtbl.create 64

let qr_reset_source_levels () = Hashtbl.clear qr_source_levels

(** Shared keyword list used by completion suggestions and the
    Levenshtein typo finder. Single source of truth so both stay
    in sync when the grammar grows new keywords.
    (YAGNI-1: the [syntax_patterns] regex/correction table lived here
    but nothing in [src/], [test/] or [scripts/] ever read it — and its
    [\s]/[\d]/[\w] classes do not exist in OCaml [Str] ([\s] matches a
    literal "s"), so the table was broken as well as unused. Removed.
    YAGNI-3: the [error_context] record lived here unconstructed and
    unmatched for the same reason. Removed.) *)
let known_keywords = [
  "IDENTIFICATION"; "DIVISION"; "CONTRACT-ID"; "AUTHOR"; "VERSION";
  "ENVIRONMENT"; "CONFIGURATION"; "SECTION"; "DATA"; "WORKING-STORAGE";
  "LINKAGE"; "DATUM-RECORD"; "REDEEMER-RECORD"; "SCRIPT-CONTEXT-RECORD";
  "PROCEDURE"; "PERFORM"; "MOVE"; "ADD"; "SUBTRACT"; "COMPUTE";
  "IF"; "ELSE"; "END-IF"; "EVALUATE"; "WHEN"; "END-EVALUATE";
  "VALIDATE"; "REJECT"; "TRANSACTION"; "FEE"; "GO-BACK"; "OCCURS"; "TIMES";
  "PIC"; "PICTURE"; "USAGE"; "DISPLAY"; "COMP-5"; "BINARY";
]

(** Levenshtein distance for fuzzy matching (YAGNI-2: the
    [get_keyword_suggestions] prefix filter over [known_keywords] had
    no call site — [find_closest_keyword] below is what the formatter
    actually uses — so it is removed). *)
let levenshtein s1 s2 =
  let len1 = String.length s1 in
  let len2 = String.length s2 in
  let matrix = Array.make_matrix (len1 + 1) (len2 + 1) 0 in
  
  for i = 0 to len1 do matrix.(i).(0) <- i done;
  for j = 0 to len2 do matrix.(0).(j) <- j done;
  
  for i = 1 to len1 do
    for j = 1 to len2 do
      let cost = if s1.[i-1] = s2.[j-1] then 0 else 1 in
      matrix.(i).(j) <- min (min 
        (matrix.(i-1).(j) + 1)      (* deletion *)
        (matrix.(i).(j-1) + 1))      (* insertion *)
        (matrix.(i-1).(j-1) + cost)  (* substitution *)
    done
  done;
  matrix.(len1).(len2)

(** Find closest matching keyword. Skips the input itself so a typo
    like END-IFF doesn't get the useless "Did you mean END-IFF?"
    suggestion when the input already matches a real keyword and the
    parse failure is structural (e.g. nested IFs needing additional
    END-IF tokens). *)
let find_closest_keyword word =
  let word_upper = String.uppercase_ascii word in
  let distances =
    List.filter_map (fun kw ->
      if kw = word_upper then None
      else Some (kw, levenshtein word_upper kw)) known_keywords
  in
  let sorted = List.sort (fun (_, d1) (_, d2) -> compare d1 d2) distances in

  match sorted with
  | (kw, dist) :: _ when dist <= 2 -> Some kw
  | _ -> None

(** True when the line mentions [OCCURS <number>] without a following
    TIMES. The single detector (DRY-3) behind both the one-line
    suggestion below and the detail text in [syntax_error_details]:
    the old pair disagreed (end-anchored here, prefix match there that
    fired even when TIMES was present) — and both were dead in practice,
    because OCaml [Str] has no [\s] class: [\s] matches the literal
    letter "s", never a space (probed: [a\sb] rejects "a b", accepts
    "asb"). The shared predicate spells whitespace out as [[ \t]]. *)
let occurs_without_times line =
  let has_occurs_num =
    try
      ignore (Str.search_forward (Str.regexp "OCCURS[ \t]+[0-9]+") line 0);
      true
    with Not_found -> false
  in
  let has_occurs_num_times =
    try
      ignore
        (Str.search_forward (Str.regexp "OCCURS[ \t]+[0-9]+[ \t]*TIMES")
           line 0);
      true
    with Not_found -> false
  in
  has_occurs_num && not has_occurs_num_times

(** Get context-specific error help *)
(* Line-based suggestions for a failing parse (L5: these live here —
   the old [get_context_help] lexbuf wrapper had no callers and is
   gone (YAGNI-3) — so tests pin the hints through
   [suggestions_for_line] directly). *)
let suggestions_for_line current_line =
  let suggestions = ref [] in
  
  (* OCCURS without TIMES *)
  if occurs_without_times current_line then
    suggestions := "Add TIMES after the number (e.g., OCCURS 10 TIMES)" :: !suggestions;
  
  (* Missing period *)
  if Str.string_match (Str.regexp ".*\\(DIVISION\\|CONTRACT-ID\\)\\s*$") current_line 0 then
    suggestions := "Add a period (.) after the keyword" :: !suggestions;
  
  (* Wrong operator *)
  if String.contains current_line '<' || String.contains current_line '>' then
    suggestions := "Use IS LESS THAN or IS GREATER THAN instead of < or >" :: !suggestions;

  (* L5 (revised 2026-10-02): a '*' that is the FIRST non-whitespace
     character on its line starts a COBOL-style full-line comment, so
     a leading '*' eats the rest of the line and the failure shows up
     later as something unrelated. Say so when the failing line LEADS
     with '*'. A '*' after any token is always MULTIPLY at any column
     (DEF-C-10) — never hint the comment rule for it. *)
  (try
     let star = String.index current_line '*' in
     let before = String.sub current_line 0 star in
     let only_ws =
       let ok = ref true in
       String.iter
         (fun c -> if c <> ' ' && c <> '\t' && c <> '\r' then ok := false)
         before;
       !ok
     in
     if only_ws then
       suggestions :=
         Printf.sprintf
           "A '*' at column %d starts a comment line (a '*' that is the first non-whitespace character on its line comments out the rest of the line). Remove the leading '*' if you meant multiplication"
           (star + 1)
         :: !suggestions
   with Not_found -> ());

  !suggestions

(** Syntax-error analysis for a failing source line. Returns the detail
    text (starting with ["\nError: "]) that [Parse] stores after the
    one-line ["Syntax error"] summary in the error message; the single
    renderer ([Error_report.format_error_with_context]) lays it out under
    its own location header and caret (CORRECTNESS-1/SOLID-1/DRY-1: this
    module no longer formats headers or carets). *)

(* Lane 44 r3 (B5): unsupported jumps stay unsupported, but the
   parser reports an error naming the structured alternative
   instead of a generic syntax error. Grammar rules for these
   would add `statement` alternatives and move the Menhir
   conflict count, so recognition happens here on the failing
   line. String literals are blanked first (a message text must
   not trigger the hint) and `*>` comments cut, then whole words
   match case-insensitively. *)
let is_b5_word_char = function
  | 'a' .. 'z' | 'A' .. 'Z' | '0' .. '9' | '-' | '_' -> true
  | _ -> false

let blank_b5_strings line =
  let n = String.length line in
  let buf = Bytes.of_string line in
  let rec skip quote i =
    if i >= n then i
    else if line.[i] = quote then i + 1
    else skip quote (i + 1)
  in
  let rec go i =
    if i >= n then ()
    else if line.[i] = '"' || line.[i] = '\'' then (
      let j = skip line.[i] (i + 1) in
      for k = i to min (n - 1) (max i (j - 1)) do
        Bytes.set buf k ' '
      done;
      go j)
    else go (i + 1)
  in
  go 0;
  Bytes.to_string buf

(** Lane 44 r7 (N2): like [contains_b5_phrase], but the phrase
    must also open a statement: at the start of the trimmed code,
    or right after a `.` statement terminator (only whitespace
    between). A bare `GO` / `TO` can be an ordinary data name
    mid-statement (`MOVE GO TO N M.`), which is a syntax error but
    not a jump — hinting GO TO there misleads. *)
let contains_b5_jump line phrase =
  let upper = String.uppercase_ascii line in
  let plen = String.length phrase in
  let n = String.length upper in
  let rec boundary j =
    if j < 0 then true
    else
      match upper.[j] with
      | ' ' | '\t' | '\r' -> boundary (j - 1)
      | '.' -> true
      | _ -> false
  in
  let rec search i =
    if i + plen > n then false
    else if String.sub upper i plen <> phrase then search (i + 1)
    else
      let before_ok = i = 0 || not (is_b5_word_char upper.[i - 1]) in
      let after_ok =
        i + plen >= n || not (is_b5_word_char upper.[i + plen])
      in
      if before_ok && after_ok && boundary (i - 1) then true
      else search (i + 1)
  in
  search 0

let contains_b5_phrase = contains_b5_jump

(** Lane 44 r7 (N2): cut at the first comment opener `*>`, not
    at the first `*` — a multiplication star (or any other `*`
    that is not followed by `>`) never starts a comment, so text
    after it (e.g. `COMPUTE N = N * 2 2 *> STOP RUN`) must still
    be scanned. *)
let cut_b5_comment line =
  let marker = "*>" in
  let mlen = String.length marker in
  let n = String.length line in
  let rec search i =
    if i + mlen > n then None
    else if String.sub line i mlen = marker then Some i
    else search (i + 1)
  in
  match search 0 with
  | None -> line
  | Some i -> String.sub line 0 i

let is_b5_comment_line line =
  let n = String.length line in
  let rec skip i =
    if i >= n then false
    else
      match line.[i] with
      | ' ' | '\t' -> skip (i + 1)
      | '*' -> true
      | _ -> false
  in
  skip 0

let b5_jump_hint source_line =
  if is_b5_comment_line source_line then None
  else
    let code = cut_b5_comment (blank_b5_strings source_line) in
    if contains_b5_phrase code "GO TO" then
      Some
        "GO TO is not supported: use PERFORM / EVALUATE instead of \
         jumps"
    else if contains_b5_phrase code "STOP RUN" then
      Some "STOP RUN is not supported: use GOBACK to return from the contract"
    else if contains_b5_phrase code "EXIT PARAGRAPH" then
      Some
        "EXIT PARAGRAPH is not supported: restructure with IF or EXIT \
         PERFORM in the inline loop"
    else if contains_b5_phrase code "EXIT SECTION" then
      Some
        "EXIT SECTION is not supported: restructure with IF or EXIT \
         PERFORM in the inline loop"
    else None

let syntax_error_details_generic source_line =
  let buffer = Buffer.create 256 in

  (* Error details *)
  Buffer.add_string buffer "\nError: ";
  
  (* Try to provide specific error message based on context *)
  let last_token = 
    try
      (* Split by whitespace and punctuation to get actual tokens *)
      let words = Str.split (Str.regexp "[ \t\\.]+") source_line in
      (* Filter out empty strings *)
      let words = List.filter (fun s -> s <> "") words in
      if words = [] then "" else List.nth words (List.length words - 1)
    with _ -> ""
  in
  
  if occurs_without_times source_line then begin
    Buffer.add_string buffer "Missing TIMES keyword after OCCURS\n";
    Buffer.add_string buffer "\nExpected: OCCURS <number> TIMES\n";
    Buffer.add_string buffer "Example:  OCCURS 10 TIMES\n";
  end
  else if last_token <> "" then begin
    match find_closest_keyword last_token with
    | Some suggestion ->
        Buffer.add_string buffer (Printf.sprintf "Unknown keyword '%s'\n" last_token);
        Buffer.add_string buffer (Printf.sprintf "\nDid you mean '%s'?\n" suggestion)
    | None ->
        Buffer.add_string buffer "Unexpected token or missing punctuation\n";
        Buffer.add_string buffer "\nPossible issues:\n";
        Buffer.add_string buffer "  - Missing period (.) at end of statement\n";
        Buffer.add_string buffer "  - Missing keyword (DIVISION, SECTION, etc.)\n";
        Buffer.add_string buffer "  - Incorrect syntax structure\n"
  end
  else begin
    Buffer.add_string buffer "Unexpected end of input\n";
    Buffer.add_string buffer "\nPossible issues:\n";
    Buffer.add_string buffer "  - Incomplete statement\n";
    Buffer.add_string buffer "  - Missing END-IF, END-EVALUATE, or END-PERFORM\n";
    Buffer.add_string buffer "  - Missing END CONTRACT statement\n"
  end;

  Buffer.contents buffer

(** Dispatch: unsupported jumps report the structured alternative
    (B5 above); everything else keeps the generic analysis. *)
let syntax_error_details source_line =
  match b5_jump_hint source_line with
  | Some hint -> "\nError: " ^ hint ^ "\n"
  | None -> syntax_error_details_generic source_line
