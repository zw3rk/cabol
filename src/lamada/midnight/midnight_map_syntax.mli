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

type decl = { name : string; typ : string; span : span }

type insert_stmt = { map : string; key : string; value : string; span : span }
type return_stmt = { map : string; key : string; span : span }

type statement =
  | Insert_disc of insert_stmt
  | Return_read of return_stmt

type circuit = {
  name : string;
  params : decl list;
  body : statement list;
  span : span;
}

type program = {
  name : string;
  target : string;
  ledger : decl;
  additional_ledgers : decl list;
  circuits : circuit list;
  span : span;
}

type diagnostic = Cabol_midnight.Checked_input.diagnostic

val parse : filename:string -> string -> (program, diagnostic list) result
val claims_source : filename:string -> source:string -> bool
