type span = Cabol_midnight.Checked_input.span

type expression =
  | Boolean of bool * span
  | Integer of string * span
  | Reference of string * span
  | Not of expression * span
  | And of expression * expression * span
  | Or of expression * expression * span
  | Equal of expression * expression * span
  | Not_equal of expression * expression * span
  | Other of span

type declaration = {
  name : string;
  value_type : string;
  initial_value : bool option;
  initial_nonbool : bool;
  span : span;
}

type statement =
  | Require of expression * span
  | Write of { target : string; value : expression; span : span }
  | Return_unit of span

type program = {
  name : string;
  target : string;
  circuit : string;
  ledger : declaration;
  parameter : declaration;
  body : statement list;
  span : span;
}

type diagnostic = Cabol_midnight.Checked_input.diagnostic

val parse : filename:string -> string -> (program, diagnostic list) result
val claims_source : filename:string -> source:string -> bool
