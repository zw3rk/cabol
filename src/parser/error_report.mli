(** Enhanced error reporting with source line display *)

type error_info = {
  filename : string;
  line : int;
  column : int;
  message : string;
}
(** Error information type *)

val format_error_with_context : ?source_line:string -> error_info -> string
(** Format error with source context and helpful hints.
    @param source_line when present (a snapshot of the actual parsed
    buffer's line, e.g. from [Parse.parse_string]), it is shown in
    preference to re-reading [filename] from the filesystem, which may
    not exist or may no longer match the buffer. [None] keeps the
    previous behaviour: read the line from [filename], falling back to
    the single-line header when it cannot be read. *)

val print_error_enhanced : ?source_line:string -> error_info -> unit
(** Print enhanced error to stderr (same snapshot preference as
    [format_error_with_context]). *)

val get_error_help : string -> string option
(** Get contextual help message for common errors *)
