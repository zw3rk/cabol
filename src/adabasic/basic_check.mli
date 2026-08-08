(** Pure scoped/type/flow checking from the located AdaBasic AST. *)

type error = Syntax.error

val unknown_type : string
val duplicate_binding : string
val shadowed_binding : string
val undefined_name : string
val use_before_assignment : string
val type_mismatch : string
val invalid_operator : string
val invalid_condition : string
val immutable_assignment : string
val unsupported_surface : string
val missing_terminal : string
val unreachable_statement : string

val error_to_string : error -> string

val check :
  Syntax_ast.program -> (Basic_core.contract, error) result

val check_program :
  Syntax_ast.program -> (Basic_core.contract, error) result

val check_source :
  filename:string -> string ->
  (Basic_core.contract, error) result
