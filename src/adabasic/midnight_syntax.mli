(** Additive parser for the approved AdaBasic Midnight scalar-state syntax.
    This produces a language-owned, located surface tree; it does not type
    check or lower the program. *)
type name = { spelling : string; span : Syntax.span }
type type_name = { spelling : string; span : Syntax.span }
type ledger = { name : name; value_type : type_name; initial : Syntax_ast.expr; span : Syntax.span }
type statement = { node : statement_node; span : Syntax.span }
and statement_node =
  | If of Syntax_ast.expr * statement list * statement list
  | Require of Syntax_ast.expr
  | Reject of Syntax_ast.expr
  | Write of name * Syntax_ast.expr
  | Return_unit

type program = {
  contract_name : name;
  target : name;
  ledger : ledger;
  validator_name : name;
  argument_name : name;
  argument_type : type_name;
  body : statement list;
  span : Syntax.span;
}
type error = Syntax.error
val parse : filename:string -> string -> (program, error) result
val parse_lines : filename:string -> Syntax.logical_line list -> (program, error) result
val error_to_string : error -> string
val claims_source : filename:string -> source:string -> bool
