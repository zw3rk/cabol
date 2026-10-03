exception Invalid
let limit = 16 * 1024 * 1024
let invalid () = raise Invalid
let hex = function '0'..'9' | 'a'..'f' | 'A'..'F' -> true | _ -> false

(* Yojson accepts comments and OCaml-style extensions. Check standard JSON's
   lexical boundary first; Yojson still owns the grammar and numeric parsing. *)
let standard_tokens text =
  let n = String.length text in
  let rec quoted i =
    if i >= n then invalid ();
    match text.[i] with
    | '"' -> i + 1
    | '\\' ->
        if i + 1 >= n then invalid ();
        (match text.[i + 1] with
         | '"' | '\\' | '/' | 'b' | 'f' | 'n' | 'r' | 't' -> quoted (i + 2)
         | 'u' ->
             if i + 5 >= n then invalid ();
             for j = i + 2 to i + 5 do if not (hex text.[j]) then invalid () done;
             quoted (i + 6)
         | _ -> invalid ())
    | c when Char.code c < 32 -> invalid ()
    | _ -> quoted (i + 1)
  in
  let digit i = i < n && text.[i] >= '0' && text.[i] <= '9' in
  let rec digits i = if digit i then digits (i + 1) else i in
  let number i =
    let i = if text.[i] = '-' then i + 1 else i in
    if not (digit i) then invalid ();
    let i = if text.[i] = '0' then begin
        if digit (i + 1) then invalid (); i + 1
      end else digits i in
    let i = if i < n && text.[i] = '.' then begin
        if not (digit (i + 1)) then invalid (); digits (i + 1)
      end else i in
    if i < n && (text.[i] = 'e' || text.[i] = 'E') then begin
      let i = if i + 1 < n && (text.[i + 1] = '+' || text.[i + 1] = '-')
        then i + 2 else i + 1 in
      if not (digit i) then invalid (); digits i
    end else i
  in
  let literal i word =
    let width = String.length word in
    if i + width > n || String.sub text i width <> word then invalid ();
    i + width
  in
  let rec scan i depth =
    if i = n then () else
    match text.[i] with
    | '"' -> scan (quoted (i + 1)) depth
    | '[' | '{' -> if depth >= 256 then invalid (); scan (i + 1) (depth + 1)
    | ']' | '}' -> if depth <= 0 then invalid (); scan (i + 1) (depth - 1)
    | ' ' | '\t' | '\r' | '\n' | ':' | ',' ->
        scan (i + 1) depth
    | '-' | '0'..'9' -> scan (number i) depth
    | 't' -> scan (literal i "true") depth
    | 'f' -> scan (literal i "false") depth
    | 'n' -> scan (literal i "null") depth
    | _ -> invalid ()
  in scan 0 0

let rec unique = function
  | `Assoc xs ->
      let names = List.map fst xs in
      if List.length names <> List.length (List.sort_uniq String.compare names)
      then invalid ();
      List.iter (fun (_, value) -> unique value) xs
  | `List xs -> List.iter unique xs
  | `String value -> if not (String.is_valid_utf_8 value) then invalid ()
  | `Float value -> if not (Float.is_finite value) then invalid ()
  | `Null | `Bool _ | `Int _ | `Intlit _ -> ()
  | _ -> invalid ()

let parse text =
  try
    if String.length text > limit || not (String.is_valid_utf_8 text) then invalid ();
    standard_tokens text;
    let value = Yojson.Safe.from_string text in
    unique value;
    Ok value
  with Invalid | Yojson.Json_error _ -> Error "Invalid JSON input"

let read_file path =
  try
    if (Unix.stat path).Unix.st_kind <> Unix.S_REG then invalid ();
    let channel = open_in_bin path in
    Fun.protect ~finally:(fun () -> close_in_noerr channel) (fun () ->
      let n = in_channel_length channel in
      if n > limit then invalid ();
      let text = really_input_string channel n in
      match input_char channel with
      | _ -> invalid ()
      | exception End_of_file -> parse text)
  with
  | Invalid | End_of_file | Sys_error _ | Unix.Unix_error _ -> Error "Cannot read JSON input"
