type span = {
  filename : string;
  line_start : int;
  col_start : int;
  line_end : int;
  col_end : int;
}

type expression =
  | Boolean of bool * span
  | Reference of string * span
  | And of expression * expression * span
  | Or of expression * expression * span
  | Equal of expression * expression * span
  | Not_equal of expression * expression * span

type initial_value = Boolean_initial of bool | Invalid_initial of span

type lambda_statement =
  | Require of { message : string; condition : expression; span : span }
  | Write of {
      module_name : string;
      function_name : string;
      ledger_symbol : string;
      value : expression;
      span : span;
    }

type lambda = {
  name : string;
  parameters : (string * span) list;
  statements : lambda_statement list;
  final : lambda_statement option;
  span : span;
}

type binding = {
  name : string;
  combinator_module : string;
  combinator_name : string;
  ledger_symbol : string;
  initial_value : initial_value;
  lambda_name : string;
  span : span;
}

type exported_entry = {
  export_module : string;
  export_name : string;
  export_symbol : string;
  binding_name : string;
  span : span;
}

type program = {
  filename : string;
  import_symbols : string list;
  lambda : lambda;
  binding : binding;
  export : exported_entry;
  span : span;
}

type diagnostic = { code : string; message : string; span : span }

val parse : filename:string -> string -> (program, diagnostic list) result

val claims_source : filename:string -> source:string -> bool
(** Lexical source-family selector for the explicit MidnightV1 Boolean entry
    form. It does not admit or lower the source. *)
