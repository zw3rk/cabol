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
  | Zero_bytes of int * span
  | Other of span

type init =
  | IBool of bool * span
  | IZero of int * span
  | IStr of string * span
  | IUint of string * span
  | INone

type decl = { name : string; typ : string; init : init; span : span }

type fetch_stmt = { target : string; span : span }
type hash_stmt = { target : string; args : expression list; span : span }
type assign_stmt = { target : string; value : expression; span : span }
type write_stmt = { target : string; value : expression; span : span }

type statement =
  | Require of expression * span
  | Fetch of fetch_stmt
  | Hash_assign of hash_stmt
  | Assign of assign_stmt
  | Write_disc of write_stmt
  | Return_unit of span

type circuit = {
  name : string;
  params : decl list;
  locals : decl list;
  body : statement list;
  span : span;
}

type program = {
  name : string;
  target : string;
  consts : decl list;
  ledgers : decl list;
  witnesses : decl list;
  circuits : circuit list;
  span : span;
}

type diagnostic = Cabol_midnight.Checked_input.diagnostic

val parse : filename:string -> string -> (program, diagnostic list) result
val claims_source : filename:string -> source:string -> bool
