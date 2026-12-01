(** Located surface tree for AdaBasic's approved Midnight C1/C2 map subset
    and the additive private-key C3 guard prelude.

    This produces a language-owned, located surface tree; it does not type
    check or lower the program. The checker in {!Midnight_map_check} resolves
    declarations and lowers to {!Cabol_midnight.Map_input}.

    Grammar (one statement per line, BASIC idioms preserved):

    - [CONTRACT name], [TARGET name]
    - [LEDGER cell AS MAP<BYTES32, UINT64> INITIAL EMPTY-MAP] (exactly one)
    - [VALIDATOR name] ... [END VALIDATOR] (one or more), each with zero or
      more [ARGUMENT name AS type] lines ([BYTES32] or [UINT64]; the checker
      enforces the admitted per-entry shapes)
    - Statements: [WRITE cell(key) := value WITH DISCLOSURE],
      [RETURN cell(key)]

    Hyphenated source words ([EMPTY-MAP]) lex as separate tokens and are
    folded here into single identifiers; the map grammar has no standalone
    subtraction statement, so folding is unambiguous. Subtraction is an
    expression operator inside a WRITE value. *)
type name = { spelling : string; span : Syntax.span }
type type_name = { spelling : string; span : Syntax.span }
type ledger_type =
  | Map_type of { key_type : type_name; value_type : type_name; span : Syntax.span }
  | Other_type of type_name
      (** A non-map ledger type phrase, kept with its span so the checker
          can refuse it with a located type diagnostic. *)
type ledger_decl = {
  name : name; ledger_type : ledger_type; initial : Syntax_ast.expr; span : Syntax.span;
}
type const_decl = { name : name; value_type : type_name; initial : Syntax_ast.expr; span : Syntax.span }
type witness_decl = { name : name; value_type : type_name; span : Syntax.span }
type argument_decl = { name : name; value_type : type_name; span : Syntax.span }
type statement = { node : statement_node; span : Syntax.span }
and statement_node =
  | Dim of { name : name; value_type : type_name; initial : Syntax_ast.expr }
  | Require_else_reject of { condition : Syntax_ast.expr; message : string }
  | Write of { cell : name; key : Syntax_ast.expr; value : Syntax_ast.expr; disclosed : bool }
      (** Target map cell, key/value sub-expressions, and whether
          [WITH DISCLOSURE] was present. A missing disclosure is a checker
          rejection, not a default. *)
  | Return_read of { cell : name; key : Syntax_ast.expr; read_span : Syntax.span }
      (** Map cell read: [read_span] covers the full [cell(key)] expression
          from the cell name through the closing paren, so lowering keeps
          the whole read expression rather than just the key span. *)
type validator = {
  name : name; arguments : argument_decl list; body : statement list; span : Syntax.span;
}
type program = {
  contract_name : name;
  target : name;
  ledger : ledger_decl;
  additional_ledgers : ledger_decl list;
  consts : const_decl list;
  witnesses : witness_decl list;
  validators : validator list;
  span : Syntax.span;
}
type error = Syntax.error
val parse : filename:string -> string -> (program, error) result
val parse_lines : filename:string -> Syntax.logical_line list -> (program, error) result
val error_to_string : error -> string
