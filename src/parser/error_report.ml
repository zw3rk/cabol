(** Enhanced error reporting with source line display *)

(* We need to define a type-compatible error record *)
type error_info = {
  filename : string;
  line : int;
  column : int;
  message : string;
}

(** Read a specific line from a file. Never raises: any failure
    (missing file, read error) yields [None] so diagnostic rendering
    stays total. The channel is always closed (ERROR-1: the old shape
    skipped [close_in] on any non-[End_of_file] failure and swallowed
    it), and the scan is iterative (the old recursion sat under a
    [try/with], which blocks tail-call elimination, so a very deep line
    number overflowed the stack instead of returning the line). *)
let read_line filename line_num =
  try
    let ic = open_in filename in
    Fun.protect
      ~finally:(fun () -> close_in_noerr ic)
      (fun () ->
        let n = ref line_num in
        let result = ref None in
        (try
           while !n > 1 do
             ignore (input_line ic);
             decr n
           done;
           if !n = 1 then result := Some (input_line ic)
         with End_of_file -> ());
        !result)
  with _ -> None

(** Create a string of spaces *)
let spaces n = String.make n ' '

(** Get contextual help for common errors. This is the single source of
    help text (DRY-1): [format_error_with_context] calls it instead of
    keeping its own help arms. Defined before the renderer, which uses it. *)
let get_error_help error_msg =
  match error_msg with
  | "Syntax error" ->
      Some "Check for missing keywords, operators, or punctuation"
  | msg
    when try
           let _ = Str.search_forward (Str.regexp "Unbound") msg 0 in
           true
         with Not_found -> false ->
      Some "Undefined identifier - check spelling and declaration"
  | msg
    when try
           let _ = Str.search_forward (Str.regexp "COMPUTE") msg 0 in
           true
         with Not_found -> false ->
      Some "COMPUTE syntax: COMPUTE var = expression"
  | msg
    when try
           let _ = Str.search_forward (Str.regexp "Lexical error") msg 0 in
           true
         with Not_found -> false ->
      Some "Check for invalid characters or malformed tokens"
  | _ -> None

(** Render the caret line pointing at a 0-based [column] of the source
    line: the ["     | "] gutter plus exactly [column] spaces, so the
    caret sits under the (column+1)-th character — the same character
    the 1-based header column names (D4). Stored columns are 0-based
    throughout the parser ([Parse.position_info]: the first character
    is column 0), and a negative column clamps to 0. This is the single
    place caret layout lives (CORRECTNESS-1/SOLID-1/DRY-1/BOUNDS-1: the
    syntax helper no longer renders its own caret block, and [Parse] no
    longer stores a pre-rendered diagnostic as the error message). *)
let render_caret column =
  "     | " ^ spaces (max 0 column) ^ "^\n"

(** Split a message into its first line (the header summary) and the
    rest (detail lines, without the leading newline). Syntax-error
    messages carry multi-line details after a one-line ["Syntax error"]
    summary; every other diagnostic is one line. *)
let split_first_line message =
  match String.index_opt message '\n' with
  | None -> (message, "")
  | Some i ->
      ( String.sub message 0 i,
        String.sub message (i + 1) (String.length message - i - 1) )

(** Format error with source context.

    R1 (defects-review round 1): when the caller supplies the actual
    parsed buffer's line, it wins over re-reading the file — the
    filename may not exist (unsaved buffer) or its disk contents may
    differ from what was parsed. [None] keeps the file-read behaviour
    with the single-line fallback for synthetic errors with no source. *)
let format_error_with_context ?source_line err =
  let first_line, details = split_first_line err.message in
  let basic_msg =
    (* D4 (user decision 2026-10-27): the header column is 1-based;
     the caret below still uses the 0-based column, which addresses
     the same character. *)
  Printf.sprintf "%s:%d:%d: %s" err.filename err.line (err.column + 1)
    first_line
  in

  let shown_line =
    match source_line with
    | Some _ as snapshot -> snapshot
    | None -> read_line err.filename err.line
  in
  match shown_line with
  | None ->
      if details = "" then basic_msg else basic_msg ^ "\n" ^ details
  | Some source_line ->
      (* Build the error display *)
      let lines = Buffer.create 256 in

      (* Error location *)
      Buffer.add_string lines basic_msg;
      Buffer.add_char lines '\n';
      Buffer.add_char lines '\n';

      (* Line number and source *)
      Buffer.add_string lines (Printf.sprintf "%4d | %s\n" err.line source_line);

      (* Caret under the reported column *)
      Buffer.add_string lines (render_caret err.column);

      (* Detail lines carried in the message (syntax-error analysis) *)
      if details <> "" then begin
        Buffer.add_string lines details;
        Buffer.add_char lines '\n'
      end;

      (* Help text, from the single help source above *)
      (match get_error_help first_line with
      | Some help ->
          Buffer.add_string lines "     | ";
          Buffer.add_string lines help;
          Buffer.add_string lines "\n"
      | None -> ());

      Buffer.contents lines

(** Enhanced error printer *)
let print_error_enhanced ?source_line err =
  prerr_endline (format_error_with_context ?source_line err)
