(** Enhanced error reporting with column ranges *)

type error_info = {
  filename : string;
  line : int;
  column : int;
  column_end : int option;  (** Optional end column for ranges *)
  message : string;
}
(** Error information with optional column range *)

val format_error_with_context : error_info -> string
(** Format error with source context and column range highlighting *)

val print_error_enhanced : error_info -> unit
(** Print enhanced error to stderr *)

val get_error_help : string -> string option
(** Get contextual help message for common errors *)

val from_simple : Error_report.error_info -> error_info
(** Convert simple error_info to enhanced version *)