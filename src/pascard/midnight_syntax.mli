type span = Pascard_ast.span

type expression =
  | Boolean of bool * span
  | Integer of string * span
  | Reference of string * span
  | Not of expression * span
  | And of expression * expression * span
  | Or of expression * expression * span
  | Equal of expression * expression * span
  | Not_equal of expression * expression * span

type initial_value =
  | Boolean_initializer of bool
  | Integer_initializer of string
  | Other_initializer

type declaration = {
  name : string;
  value_type : string;
  initial_value : initial_value option;
  span : span;
}

type statement =
  | Require of expression * span
  | Write of {
      module_name : string;
      function_name : string;
      target : string;
      value : expression;
      span : span;
    }
  | Return_unit of span

type program = {
  name : string;
  target : string;
  circuit : string;
  ledger : declaration;
  parameters : declaration;
  body : statement list;
  span : span;
}

type diagnostic = { code : string; message : string; span : span }

val parse : filename:string -> string -> (program, diagnostic list) result
val claims_source : filename:string -> source:string -> bool
