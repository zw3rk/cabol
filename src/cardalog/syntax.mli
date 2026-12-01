(** Located, additive CardaLog Horn syntax.

    This parser is intentionally independent of [Surface], [Relcore], and the
    compiler route. It describes source structure only; mode safety,
    determinism, stratification, and finite-plan checks belong to [Relcore]. *)

type position = {
  filename : string;
  line : int;
  column : int;
}

type span = {
  start_pos : position;
  end_pos : position;
}

type 'a located = {
  node : 'a;
  span : span;
}

type type_name =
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

type multiplicity_annotation =
  | Bag

type argument = {
  typ : type_name located;
  mode : mode located;
}

type term =
  | Atom of string
  | Variable of string
  | Integer_literal of Z.t
  | String_literal of string
  | Compound of {
      name : string located;
      arguments : term located list;
    }

type atom = {
  predicate : string located;
  arguments : term located list;
}

type aggregate =
  | Count of {
      name : string located;
      result : term located;
    }
  | Sum of {
      name : string located;
      value : term located;
      result : term located;
    }

type comparison_operator = Greater_equal | Less_equal

type comparison = {
  left : term located;
  operator : comparison_operator located;
  right : term located;
}

(** M-L (gap-closure 2026-10-03): the reserved integer arithmetic evaluation
    builtins. [Mul] is [mul(Left, Right, Result)]; [Div] truncates toward
    zero (UPLC [divideInteger] semantics); [Mod] is the remainder of that
    truncating division — the sign follows the dividend (UPLC
    [remainderInteger] semantics), so [(A div B)*B + (A mod B) = A] always
    holds. *)
type arithmetic_operator = Mul | Div | Mod

type arithmetic = {
  left : term located;
  operator : arithmetic_operator located;
  right : term located;
  result : term located;
}

type goal = {
  negated : bool;
  atom : atom located;
  aggregate : aggregate located option;
  comparison : comparison located option;
  arithmetic : arithmetic located option;
}

type predicate_decl = {
  name : string located;
  arguments : argument located list;
  determinism : determinism located;
  multiplicity : multiplicity_annotation located option;
}

type rule = {
  head : atom located;
  body : goal located list;
}

type statement =
  | Predicate of predicate_decl
  | Fact of atom located
  | Rule of rule
  | Query of goal located list

type program = statement located list

type parse_error = {
  span : span;
  message : string;
}

(** Q-R route landing (gap-closure 2026-10-04): the token stream, shared by
    the pre-lock reader above and the locked-surface reader in
    [Locked_surface]. The lexer is additive — tokens that did not lex
    before ([`[`], [`]`], [`/`], [`>`], single-quoted atoms) were lexical
    refusals; nothing that lexed before changed. *)
type token_kind =
  | Ident of string
  | Integer_token of string
  | String_token of string
  | Left_bracket
  | Right_bracket
  | Slash
  | Greater
  | Quoted_atom of string
  | Left_paren
  | Right_paren
  | Comma
  | Dot
  | Neck
  | Query_mark
  | Colon
  | Double_colon
  | Question
  | Greater_equal_token
  | Less_equal_token
  | Equals_token
  | Eof

type token = {
  kind : token_kind;
  span : span;
}

(** Lex a source into tokens ending with [Eof]. [Error] carries the located
    lexical refusal. *)
val lex_tokens : ?filename:string -> string -> (token list, parse_error) result

val looks_like_typed_declaration : string -> bool
val is_lower_identifier : string -> bool

val parse : ?filename:string -> string -> (program, parse_error) result
val parse_string : ?filename:string -> string -> (program, parse_error) result
val pretty : program -> string
val string_of_term : term located -> string
val string_of_comparison_operator : comparison_operator -> string
val string_of_arithmetic_operator : arithmetic_operator -> string
val string_of_position : position -> string
val string_of_span : span -> string

(* Q-R route landing: a 1x1 span at a source point, shared with the
   locked-surface reader's located refusals. *)
val point_span : string -> int -> int -> span
val format_error : parse_error -> string
val string_of_parse_error : parse_error -> string
