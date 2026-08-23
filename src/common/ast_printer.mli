(** Human-readable labels for AST values.

    This is the compatibility interface of the current placeholder printer.
    The implementation does not inspect its arguments. *)

val string_of_type : 'a -> string
val string_of_binop : 'a -> string
val string_of_unop : 'a -> string
val string_of_pattern : 'a -> string
val string_of_expr : 'a -> string
val string_of_stmt : 'a -> string
val string_of_decl : 'a -> string
val string_of_program : 'a -> string
