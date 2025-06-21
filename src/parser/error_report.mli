(** Enhanced error reporting with source line display *)

type error_info = {
  filename : string;
  line : int;
  column : int;
  message : string;
}
(** Error information type *)

val format_error_with_context : error_info -> string
(** Format error with source context and helpful hints *)

val print_error_enhanced : error_info -> unit
(** Print enhanced error to stderr *)

val get_error_help : string -> string option
(** Get contextual help message for common errors *)
