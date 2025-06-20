(** Pretty-printer for CABOL AST *)

(** Pretty-print a contract/program *)
val show_contract : Ast.program -> string

(** Pretty-print a statement *)
val show_statement : Ast.statement -> string

(** Pretty-print a condition *)
val show_condition : Ast.condition -> string

(** Pretty-print an operand *)
val show_operand : Ast.operand -> string

(** Pretty-print an arithmetic expression *)
val show_arithmetic_expr : Ast.arithmetic_expr -> string