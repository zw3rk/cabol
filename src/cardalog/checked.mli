(** Typed and source-order-checked CardaLog IR.

    This layer is deliberately independent of [Relcore], [Surface], and all
    compiler routes. It establishes nominal scalar types, declaration
    signatures, source-order binding safety, and located diagnostics only. *)

type typ =
  | Integer
  | String
  | Named of string

type mode =
  | In
  | Out

type determinism =
  | Det
  | Semidet
  | Multi
  | Nondet

type declaration_argument = {
  source : Syntax.argument;
  span : Syntax.span;
  typ : typ;
  mode : mode;
}

type declaration = {
  source : Syntax.predicate_decl;
  span : Syntax.span;
  name : string;
  arguments : declaration_argument list;
  determinism : determinism;
}

type term = {
  source : Syntax.term;
  span : Syntax.span;
  typ : typ;
}

type atom = {
  source : Syntax.atom;
  span : Syntax.span;
  predicate : string;
  arguments : term list;
}

type binding_state = string list

type goal = {
  source : Syntax.goal;
  span : Syntax.span;
  negated : bool;
  atom : atom;
  binding_before : binding_state;
  binding_after : binding_state;
}

type rule = {
  source : Syntax.rule;
  span : Syntax.span;
  head : atom;
  body : goal list;
}

type query = {
  source : Syntax.goal Syntax.located list;
  span : Syntax.span;
  goals : goal list;
}

type statement_form =
  | Predicate of declaration
  | Fact of atom
  | Rule of rule
  | Query of query

type statement = {
  source : Syntax.statement;
  span : Syntax.span;
  form : statement_form;
}

type program = statement list

type error = {
  code : string;
  span : Syntax.span;
  message : string;
}

val string_of_typ : typ -> string
val string_of_mode : mode -> string
val string_of_determinism : determinism -> string
val format_error : error -> string
val string_of_error : error -> string

val check_program : Syntax.program -> (program, error) result
