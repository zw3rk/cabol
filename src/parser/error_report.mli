(** Enhanced error reporting with source line display *)

(** Error information type *)
type error_info = {
  filename : string;
  line : int;
  column : int;
  message : string;
}

(** Format error with source context and helpful hints *)
val format_error_with_context : error_info -> string

(** Print enhanced error to stderr *)
val print_error_enhanced : error_info -> unit

(** Get contextual help message for common errors *)
val get_error_help : string -> string option