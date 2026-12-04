(** Typed CardaLog IR.

    This layer is deliberately independent of [Relcore], [Surface], and all
    compiler routes. It establishes nominal scalar types, declaration
    signatures, and located diagnostics. [check_program] additionally retains
    source-order binding safety; [check_declarative_program] does not schedule
    rule bodies. Queries remain subject to strict source-order validation. *)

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

type multiplicity =
  | Set
  | Bag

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
  multiplicity : multiplicity;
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

type aggregate =
  | Count of {
      source : Syntax.aggregate;
      span : Syntax.span;
      result : term;
    }
  | Sum of {
      source : Syntax.aggregate;
      span : Syntax.span;
      value : term;
      result : term;
    }

type comparison = {
  source : Syntax.comparison;
  span : Syntax.span;
  left : term;
  operator : Syntax.comparison_operator;
  right : term;
}

(** M-L (gap-closure 2026-10-03): the checked [mul]/[div]/[mod] evaluation
    goal. Operands are ground-before Integer terms; [result] is the fresh
    Integer variable the goal binds. [Div] truncates toward zero; [Mod] is
    the remainder of that truncating division (sign follows the dividend). *)
type arithmetic = {
  source : Syntax.arithmetic;
  span : Syntax.span;
  left : term;
  operator : Syntax.arithmetic_operator;
  right : term;
  result : term;
}

type binding_state = string list

type goal = {
  source : Syntax.goal;
  span : Syntax.span;
  negated : bool;
  atom : atom;
  aggregate : aggregate option;
  comparison : comparison option;
  arithmetic : arithmetic option;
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

(** [check_declarative_program] performs declaration, predicate, arity, type,
    and source-node validation without treating rule-body order as semantic.
    Rule binding snapshots are intentionally neutral and non-authoritative:
    they are valid only as input to [Planner] scheduling. Direct callers must
    consume the [Planner.rule_plan.goals] scheduled-goal bindings rather than
    rule input-goal snapshots. Queries retain strict mode and groundness
    validation. *)
val check_declarative_program : Syntax.program -> (program, error) result

(** Decode a quoted [payment_key_hash] literal: exact 56 hex characters → 28
    bytes as a string. Any other shape is [Error] with a diagnostic message. *)
val decode_payment_key_hash_literal : string -> (string, string) result

(** The nominal types whose quoted literals are hex-decoded exactly like
    [payment_key_hash]: [payment_key_hash], [currency_symbol] (56 hex), and
    [token_name] (0-64 even-length hex). V-L, gap-closure 2026-10-03. *)
val nominal_accepts_hex_literal : string -> bool

(** [decode_hex_nominal_literal type_name literal] decodes a quoted literal
    for one of the [nominal_accepts_hex_literal] types under that type's
    exact length law, returning the decoded bytes. Any other shape is
    [Error] with the type's located-diagnostic message. The empty [token_name]
    spelling decodes to the empty byte string (the ledger allows an empty
    token name); every other nominal refuses the empty spelling. *)
val decode_hex_nominal_literal : string -> string -> (string, string) result

val is_hex_digit : char -> bool
