(** Located SQL lexer. SQL comments, doubled quote escapes and SQL hex byte
    literals are recognised before identifier case folding. *)
open Cardaql_ast

type kind = Ident of string | Number of Z.t | Text of string | Blob of bytes
  | Symbol of string | Eof
type token = { kind : kind; span : span }

let tokenize ~path source =
  let len = String.length source in
  let pos = ref 0 and line = ref 1 and col = ref 0 in
  let peek n = if !pos + n < len then Some source.[!pos + n] else None in
  let advance () =
    if !pos < len then (
      if source.[!pos] = '\n' then (incr line; col := 0) else incr col;
      incr pos)
  in
  let location l c =
    { Cabol_backend.Diagnostic.filename = path; line_start = l;
      col_start = c; line_end = !line; col_end = !col }
  in
  let fail l c message = raise (Refuse ("CQL-E3001", location l c, message, None)) in
  let rec spaces () =
    match peek 0, peek 1 with
    | Some (' ' | '\t' | '\r' | '\n'), _ -> advance (); spaces ()
    | Some '-', Some '-' ->
        while !pos < len && source.[!pos] <> '\n' do advance () done;
        spaces ()
    | Some '/', Some '*' ->
        let l = !line and c = !col in
        advance (); advance ();
        let rec comment depth =
          match peek 0, peek 1 with
          | None, _ -> fail l c "unterminated SQL block comment"
          | Some '/', Some '*' -> advance (); advance (); comment (depth + 1)
          | Some '*', Some '/' ->
              advance (); advance (); if depth > 1 then comment (depth - 1)
          | _ -> advance (); comment depth
        in
        comment 1; spaces ()
    | _ -> ()
  in
  let quoted quote l c =
    advance ();
    let b = Buffer.create 32 in
    let rec body () =
      match peek 0 with
      | None -> fail l c "unterminated quoted literal"
      | Some ch when ch = quote ->
          advance ();
          if peek 0 = Some quote then (advance (); Buffer.add_char b quote; body ())
          else Buffer.contents b
      | Some ch -> Buffer.add_char b ch; advance (); body ()
    in body ()
  in
  let is_first = function 'a'..'z' | 'A'..'Z' | '_' -> true | _ -> false in
  let is_rest = function 'a'..'z' | 'A'..'Z' | '_' | '0'..'9' -> true | _ -> false in
  let hex l c s =
    let digit = function
      | '0'..'9' as x -> Char.code x - Char.code '0'
      | 'a'..'f' as x -> 10 + Char.code x - Char.code 'a'
      | 'A'..'F' as x -> 10 + Char.code x - Char.code 'A'
      | _ -> fail l c "byte literals must contain hexadecimal digits"
    in
    if String.length s mod 2 <> 0 then fail l c "byte literal has an odd number of hexadecimal digits";
    Bytes.init (String.length s / 2) (fun i ->
      Char.chr ((digit s.[2*i] lsl 4) lor digit s.[2*i+1]))
  in
  let rec loop acc =
    spaces ();
    let l = !line and c = !col in
    let kind = match peek 0, peek 1 with
      | None, _ -> Eof
      | Some ('x' | 'X'), Some '\'' ->
          advance (); Blob (hex l c (quoted '\'' l c))
      | Some '\'', _ -> Text (quoted '\'' l c)
      | Some '"', _ -> Ident (String.lowercase_ascii (quoted '"' l c))
      | Some ch, _ when is_first ch ->
          let start = !pos in
          while !pos < len && is_rest source.[!pos] do advance () done;
          Ident (String.lowercase_ascii (String.sub source start (!pos - start)))
      | Some ('0'..'9'), _ ->
          let start = !pos in
          while !pos < len && (match source.[!pos] with '0'..'9' -> true | _ -> false) do advance () done;
          Number (Z.of_string (String.sub source start (!pos - start)))
      | Some '<', Some ('=' | '>') | Some '>', Some '=' | Some '!', Some '='
      | Some '|', Some '|' ->
          let s = String.sub source !pos 2 in advance (); advance (); Symbol s
      | Some ('(' | ')' | ',' | ';' | ':' | '.' | '+' | '-' | '*' | '/' | '%'
        | '=' | '<' | '>' | '[' | ']' | '|'), _ ->
          let s = String.make 1 source.[!pos] in advance (); Symbol s
      | Some ch, _ -> advance (); fail l c (Printf.sprintf "unexpected character %C" ch)
    in
    let tok = {kind; span = location l c} in
    match kind with Eof -> Array.of_list (List.rev (tok :: acc)) | _ -> loop (tok :: acc)
  in loop []
