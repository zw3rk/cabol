(** Private structured Menhir/lexer diagnostics.

    Codes and spans are supplied explicitly at the raise site (lexer
    positions or Menhir [$startpos]/[$endpos]), never recovered by scanning
    formatted exception text. Test-only legacy parsing formats with [to_string]
    after a [t] exists. *)

type t = {
  code : string;
  message : string;
  filename : string;
  line_start : int;
  line_end : int;
  col_start : int;
  col_end : int;
}

exception Error of t

let resolve_filename ~filename (pos : Lexing.position) =
  if String.trim filename <> "" then filename
  else if String.trim pos.Lexing.pos_fname <> "" then pos.Lexing.pos_fname
  else "<input>"

(** Menhir end positions point at the first character *after* the construct;
    both start and end columns are stored as 1-based indices so
    [[col_start, col_end)] is half-open over the source. *)
let of_positions ~code ~message ~(start_p : Lexing.position)
    ~(end_p : Lexing.position) ?(filename = "") () : t =
  let col p = p.Lexing.pos_cnum - p.Lexing.pos_bol + 1 in
  let c0 = col start_p in
  let c1 = col end_p in
  {
    code;
    message;
    filename = resolve_filename ~filename start_p;
    line_start = start_p.pos_lnum;
    line_end = end_p.pos_lnum;
    col_start = c0;
    col_end = max (c0 + 1) c1;
  }

let raise_at ~code ~message ~start_p ~end_p ?(filename = "") () : 'a =
  raise (Error (of_positions ~code ~message ~start_p ~end_p ~filename ()))

(** [Parser.Error] / [Lexer.Error]: span from the live lexbuf cursor (owned
    syntax faults such as incomplete subrange bounds). *)
let of_lexbuf_cursor ~code ~message ?(filename = "") (lexbuf : Lexing.lexbuf) :
    t =
  let pos = lexbuf.Lexing.lex_curr_p in
  let col0 = pos.pos_cnum - pos.pos_bol in
  let col_start = col0 + 1 in
  {
    code;
    message;
    filename = resolve_filename ~filename pos;
    line_start = pos.pos_lnum;
    line_end = pos.pos_lnum;
    col_start;
    col_end = col_start + 1;
  }

let io_error ~filename message : t =
  {
    code = "PC-PARSE";
    message;
    filename;
    line_start = 1;
    line_end = 1;
    col_start = 1;
    col_end = 2;
  }

let to_diagnostic ?(language_id = "pascard") (e : t) :
    Cabol_backend.Diagnostic.t =
  Cabol_backend.Diagnostic.error ~code:e.code ~message:e.message ~language_id
    ~origin:Cabol_backend.Diagnostic.Parser
    ~primary:
      {
        Cabol_backend.Diagnostic.filename = e.filename;
        line_start = e.line_start;
        line_end = e.line_end;
        col_start = e.col_start;
        col_end = e.col_end;
      }
    ()

let to_string (e : t) : string =
  Printf.sprintf "PasCard parse: %s: line %d, column %d: %s" e.code
    e.line_start e.col_start e.message
