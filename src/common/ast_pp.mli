(** Pretty-printer for CABOL AST *)

val show_contract : Ast.program -> string
(** Pretty-print a contract/program *)

val show_statement : Ast.statement -> string
(** Pretty-print a statement *)

val show_condition : Ast.condition -> string
(** Pretty-print a condition *)

val decimal_literal_text : int -> int -> string
val decimal_literal_text_z : Z.t -> int -> string
val show_operand : Ast.operand -> string
(** Pretty-print an operand *)

val show_arithmetic_expr : Ast.arithmetic_expr -> string
(** Pretty-print an arithmetic expression *)
