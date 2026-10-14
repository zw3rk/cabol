(** Located surface tree for AdaBasic's approved Midnight privacy subset.

    This produces a language-owned, located surface tree; it does not type
    check or lower the program. The checker in
    {!Midnight_privacy_check} resolves declarations and lowers to
    {!Cabol_midnight.Privacy_input}.

    Grammar (one statement per line, BASIC idioms preserved):

    - [CONTRACT name], [TARGET name]
    - [LEDGER cell AS type INITIAL init] (one or more)
    - [CONST name AS type = "bytes"] (zero or more)
    - [VALIDATOR name] ... [END VALIDATOR] (one or more), each with an
      optional leading [ARGUMENT name AS type] line
    - Statements: [IF cond THEN]/[ELSE]/[END IF] (nestable),
      [REQUIRE cond] / [REQUIRE cond ELSE REJECT "message"],
      [REJECT "message"], [DIM name AS type = expr],
      [WRITE cell := value WITH DISCLOSURE], [RETURN UNIT]

    Hyphenated source words ([GET-LOCAL-WITNESS], [PERSISTENT-HASH],
    [ZERO-BYTES32]/[ZERO-BYTES64]) lex as separate tokens and are folded
    here into single identifiers; the privacy grammar has no subtraction,
    so the fold is total within this grammar. *)
type name = { spelling : string; span : Syntax.span }
type type_name = { spelling : string; span : Syntax.span }
type ledger_decl = {
  name : name; value_type : type_name; initial : Syntax_ast.expr; span : Syntax.span;
}
type const_decl = {
  name : name; value_type : type_name; initial : Syntax_ast.expr; span : Syntax.span;
}
type argument_decl = { name : name; value_type : type_name; span : Syntax.span }
type dim_decl = {
  name : name; value_type : type_name; initial : Syntax_ast.expr; span : Syntax.span;
}
type statement = { node : statement_node; span : Syntax.span }
and statement_node =
  | If of Syntax_ast.expr * statement list * statement list
  | Require of Syntax_ast.expr
  | Require_else_reject of Syntax_ast.expr * string
  | Reject of string
  | Dim of dim_decl
  | Write of name * Syntax_ast.expr * bool
      (** Target cell, value, and whether [WITH DISCLOSURE] was present.
          A missing disclosure is a checker rejection, not a default. *)
  | Return_unit
type validator = {
  name : name; argument : argument_decl option; body : statement list; span : Syntax.span;
}
type program = {
  contract_name : name;
  target : name;
  ledgers : ledger_decl list;
  consts : const_decl list;
  validators : validator list;
  span : Syntax.span;
}
type error = Syntax.error
val parse : filename:string -> string -> (program, error) result
val parse_lines : filename:string -> Syntax.logical_line list -> (program, error) result
val error_to_string : error -> string
