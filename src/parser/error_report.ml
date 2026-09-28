(** Enhanced error reporting with source line display *)

(* We need to define a type-compatible error record *)
type error_info = {
  filename : string;
  line : int;
  column : int;
  message : string;
}

(** Read a specific line from a file *)
let read_line filename line_num =
  try
    let ic = open_in filename in
    let rec read_to_line n =
      if n <= 0 then None
      else
        try
          let line = input_line ic in
          if n = 1 then Some line else read_to_line (n - 1)
        with End_of_file -> None
    in
    let result = read_to_line line_num in
    close_in ic;
    result
  with _ -> None

(** Create a string of spaces *)
let spaces n = String.make n ' '

(** Format error with source context *)
let format_error_with_context err =
  let basic_msg =
    Printf.sprintf "%s:%d:%d: %s" err.filename err.line err.column err.message
  in

  match read_line err.filename err.line with
  | None -> basic_msg
  | Some source_line ->
      (* Build the error display *)
      let lines = Buffer.create 256 in

      (* Error location *)
      Buffer.add_string lines basic_msg;
      Buffer.add_char lines '\n';
      Buffer.add_char lines '\n';

      (* Line number and source *)
      Buffer.add_string lines (Printf.sprintf "%4d | %s\n" err.line source_line);

      (* Caret pointing to error column. DEF-C-01: a diagnostic at
         column 0 (e.g. a token starting at the very beginning of a
         line) would compute [column - 1 = -1] and crash [String.make]
         with Invalid_argument before the curated message could render;
         clamp the caret offset to 0 instead. *)
      let caret_pad = max 0 (err.column - 1) in
      Buffer.add_string lines "     | ";
      Buffer.add_string lines (spaces caret_pad);
      Buffer.add_string lines "^\n";

      (* Help text if available *)
      (match err.message with
      | "Syntax error" ->
          Buffer.add_string lines "     | ";
          Buffer.add_string lines (spaces caret_pad);
          Buffer.add_string lines "Expected: statement or end of block\n"
      | msg
        when try
               let _ = Str.search_forward (Str.regexp "Unbound") msg 0 in
               true
             with Not_found -> false ->
          Buffer.add_string lines "     | ";
          Buffer.add_string lines (spaces caret_pad);
          Buffer.add_string lines
            "Undefined identifier - check spelling and declaration\n"
      | _ -> ());

      Buffer.contents lines

(** Enhanced error printer *)
let print_error_enhanced err = prerr_endline (format_error_with_context err)

(** Get contextual help for common errors *)
let get_error_help error_msg =
  match error_msg with
  | "Syntax error" ->
      Some "Check for missing keywords, operators, or punctuation"
  | msg
    when try
           let _ = Str.search_forward (Str.regexp "< TOTAL-PRICE") msg 0 in
           true
         with Not_found -> false ->
      Some
        "The < operator might not be recognized here. Try 'IS LESS THAN' \
         instead"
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
