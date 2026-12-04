(** AdaBasic retro-control non-goal classifier (OX-F07). *)

val line_number_control : string
val unstructured_jump : string
val on_error_resume : string
val variant_typing : string
val runtime_io : string
val unbounded_loop : string

val variant_type_error : Syntax.token -> Syntax.error

val detect_statement : Syntax.token list -> Syntax.error option

val detect_line :
  filename:string -> line_number:int -> string -> Syntax.error option
