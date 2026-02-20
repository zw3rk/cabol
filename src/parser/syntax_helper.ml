(** Syntax helper for improved error messages and suggestions *)

open Lexing

type error_context = {
  expected: string list;
  got: string option;
  suggestions: string list;
}

(** Common syntax patterns and their corrections *)
let syntax_patterns = [
  (* OCCURS without TIMES *)
  ("OCCURS\\s+(\\d+)\\s*\\.", "OCCURS $1 TIMES.");
  
  (* Missing dots *)
  ("CONTRACT-ID\\s+(\\w+)\\s*$", "CONTRACT-ID. $1.");
  ("IDENTIFICATION DIVISION\\s*$", "IDENTIFICATION DIVISION.");
  ("PROCEDURE DIVISION\\s*$", "PROCEDURE DIVISION.");
  
  (* Wrong comparison operators *)
  ("<", "IS LESS THAN");
  (">", "IS GREATER THAN");
  ("<=", "IS LESS THAN OR EQUAL TO");
  (">=", "IS GREATER THAN OR EQUAL TO");
  ("==", "=");
  
  (* Common typos *)
  ("IDENTIFICAITON", "IDENTIFICATION");
  ("ENVIORNMENT", "ENVIRONMENT");
  ("PROCEEDURE", "PROCEDURE");
  ("DEVISION", "DIVISION");
  ("OCCURES", "OCCURS");
]

(** Get suggestions based on partial input *)
let get_keyword_suggestions partial =
  let keywords = [
    "IDENTIFICATION"; "DIVISION"; "CONTRACT-ID"; "AUTHOR"; "VERSION";
    "ENVIRONMENT"; "CONFIGURATION"; "SECTION"; "DATA"; "WORKING-STORAGE";
    "LINKAGE"; "DATUM-RECORD"; "REDEEMER-RECORD"; "SCRIPT-CONTEXT-RECORD";
    "PROCEDURE"; "PERFORM"; "MOVE"; "ADD"; "SUBTRACT"; "COMPUTE";
    "IF"; "ELSE"; "END-IF"; "EVALUATE"; "WHEN"; "END-EVALUATE";
    "VALIDATE"; "REJECT"; "TRANSACTION"; "GO-BACK"; "OCCURS"; "TIMES";
    "PIC"; "PICTURE"; "USAGE"; "DISPLAY"; "COMP-5"; "BINARY";
  ] in
  
  let partial_upper = String.uppercase_ascii partial in
  List.filter (fun kw -> 
    String.length kw >= String.length partial_upper &&
    String.sub kw 0 (String.length partial_upper) = partial_upper
  ) keywords

(** Levenshtein distance for fuzzy matching *)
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

(** Find closest matching keyword *)
let find_closest_keyword word =
  let keywords = [
    "IDENTIFICATION"; "DIVISION"; "CONTRACT-ID"; "AUTHOR"; "VERSION";
    "ENVIRONMENT"; "CONFIGURATION"; "SECTION"; "DATA"; "WORKING-STORAGE";
    "LINKAGE"; "DATUM-RECORD"; "REDEEMER-RECORD"; "SCRIPT-CONTEXT-RECORD";
    "PROCEDURE"; "PERFORM"; "MOVE"; "ADD"; "SUBTRACT"; "COMPUTE";
    "IF"; "ELSE"; "END-IF"; "EVALUATE"; "WHEN"; "END-EVALUATE";
    "VALIDATE"; "REJECT"; "TRANSACTION"; "GO-BACK"; "OCCURS"; "TIMES";
    "PIC"; "PICTURE"; "USAGE"; "DISPLAY"; "COMP-5"; "BINARY";
  ] in
  
  let word_upper = String.uppercase_ascii word in
  let distances = List.map (fun kw -> (kw, levenshtein word_upper kw)) keywords in
  let sorted = List.sort (fun (_, d1) (_, d2) -> compare d1 d2) distances in
  
  match sorted with
  | (kw, dist) :: _ when dist <= 2 -> Some kw
  | _ -> None

(** Get context-specific error help *)
let get_context_help lexbuf =
  let pos = lexbuf.lex_curr_p in
  let line_start = pos.pos_bol in
  let current_pos = pos.pos_cnum in
  let current_line = 
    try
      let len = current_pos - line_start in
      Bytes.sub_string lexbuf.lex_buffer line_start len
    with _ -> ""
  in
  
  (* Check for common patterns *)
  let suggestions = ref [] in
  
  (* OCCURS without TIMES *)
  if Str.string_match (Str.regexp ".*OCCURS\\s+\\([0-9]+\\)\\s*$") current_line 0 then
    suggestions := "Add TIMES after the number (e.g., OCCURS 10 TIMES)" :: !suggestions;
  
  (* Missing period *)
  if Str.string_match (Str.regexp ".*\\(DIVISION\\|CONTRACT-ID\\)\\s*$") current_line 0 then
    suggestions := "Add a period (.) after the keyword" :: !suggestions;
  
  (* Wrong operator *)
  if String.contains current_line '<' || String.contains current_line '>' then
    suggestions := "Use IS LESS THAN or IS GREATER THAN instead of < or >" :: !suggestions;
  
  !suggestions

(** Enhanced error message formatter *)
let format_syntax_error filename pos _message source_line =
  let line = pos.pos_lnum in
  let column = pos.pos_cnum - pos.pos_bol in
  
  let buffer = Buffer.create 256 in
  
  (* Error location *)
  Buffer.add_string buffer (Printf.sprintf "%s:%d:%d: Syntax error\n" filename line column);
  
  (* Source line with error pointer *)
  if source_line <> "" then begin
    Buffer.add_string buffer (Printf.sprintf "\n%4d | %s\n" line source_line);
    Buffer.add_string buffer "     | ";
    Buffer.add_string buffer (String.make (column - 1) ' ');
    Buffer.add_string buffer "^\n";
  end;
  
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
  
  if Str.string_match (Str.regexp ".*OCCURS\\s+[0-9]+") source_line 0 then begin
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

(** Get expected tokens at current parser state *)
let get_expected_tokens () =
  (* This would ideally interface with Menhir's error recovery *)
  ["IDENTIFICATION"; "DIVISION"; "CONTRACT-ID"; "DATA"; "PROCEDURE"]

(** Create detailed error for undefined identifiers *)
let format_undefined_error identifier defined_identifiers =
  let buffer = Buffer.create 256 in
  
  Buffer.add_string buffer (Printf.sprintf "Undefined identifier: '%s'\n\n" identifier);
  
  (* Find similar identifiers *)
  let similar = List.filter (fun id ->
    let dist = levenshtein (String.uppercase_ascii identifier) (String.uppercase_ascii id) in
    dist <= 2 && dist > 0
  ) defined_identifiers in
  
  if similar <> [] then begin
    Buffer.add_string buffer "Did you mean one of these?\n";
    List.iter (fun id ->
      Buffer.add_string buffer (Printf.sprintf "  - %s\n" id)
    ) similar;
  end else begin
    Buffer.add_string buffer "No similar identifiers found.\n";
    Buffer.add_string buffer "\nMake sure to declare the variable in the DATA DIVISION:\n";
    Buffer.add_string buffer "  WORKING-STORAGE SECTION.\n";
    Buffer.add_string buffer (Printf.sprintf "  01 %s PIC X(10).\n" identifier);
  end;
  
  Buffer.contents buffer