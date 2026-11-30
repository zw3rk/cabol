(** Private structured Menhir/lexer diagnostics. Not installed. *)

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

val of_positions :
  code:string ->
  message:string ->
  start_p:Lexing.position ->
  end_p:Lexing.position ->
  ?filename:string ->
  unit ->
  t

val raise_at :
  code:string ->
  message:string ->
  start_p:Lexing.position ->
  end_p:Lexing.position ->
  ?filename:string ->
  unit ->
  'a

val of_lexbuf_cursor :
  code:string ->
  message:string ->
  ?filename:string ->
  Lexing.lexbuf ->
  t

val io_error : filename:string -> string -> t

val to_diagnostic :
  ?language_id:string -> t -> Cabol_backend.Diagnostic.t

val to_string : t -> string
