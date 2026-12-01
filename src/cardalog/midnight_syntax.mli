(** Located parser for CardaLog's approved finite Boolean Midnight relation
    subset. It preserves ordinary CardaLog names, variables, terms, clauses,
    and directive positions without borrowing the Cardano lowering AST. *)

type span = Syntax.span
type position = Syntax.position
type 'a located = 'a Syntax.located

type term =
  | Atom of string
  | Variable of string
  | Integer of Z.t
  | String of string
  | Indicator of string * Z.t
  | Call of string located * term located list
  | List of term located list

type directive = {
  name : string located;
  arguments : term located list;
  span : span;
}

type clause = {
  head : term located;
  body : term located list;
  span : span;
}

type statement =
  | Directive of directive
  | Clause of clause
  | Query of term located list * span
type program = statement located list
type parse_error = Syntax.parse_error
val is_lower_identifier : string -> bool

val parse : ?filename:string -> string -> (program, parse_error) result

(** Lexically identify a CardaLog source-level target or public ledger
    declaration before the Cardano frontend elaborates the source. *)
val claims_source : filename:string -> source:string -> bool
