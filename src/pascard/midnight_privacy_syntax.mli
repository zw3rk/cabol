(** Located PasCard privacy source syntax.

    The second PasCard Midnight grammar: complete post/clear privacy
    circuits with three public ledger cells, witness callbacks, typed
    persistent hashing and explicit ordered disclosures. This is plain
    located data; admission lives in {!Midnight_privacy_check}. *)

type span = Pascard_ast.span

type pascal_type_name = { type_name : string; type_span : span }
(** Unresolved source type name ([Boolean], [Bytes64], ...). The checker
    resolves it; unknown names are located checker errors, not silent
    fallback. *)

type init =
  | Init_bool of bool * span
  | Init_zero_bytes of int * span
  | Init_string of string * span
  | Init_int of string * span
(** Ledger/const initializers. Integer literals parse so the checker can
    refuse numeric widening with a located diagnostic. *)

type const_decl = {
  const_name : string;
  const_value : string;
  span : span;
  value_span : span;
}
(** [const BoardDomain = "bboard:pk:";]: an ordinary typed byte-domain
    constant. Any contents are admitted; fixture domains are reference
    tests only, never admission rules. *)

type ledger_decl = {
  ledger_name : string;
  ledger_type : pascal_type_name;
  ledger_init : init option;
  span : span;
}

type witness_decl = {
  witness_name : string;
  witness_type : pascal_type_name;
  witness_init : init option;
  span : span;
}

type param_decl = {
  param_name : string;
  param_type : pascal_type_name;
  param_init : init option;
  span : span;
}

type var_decl = {
  var_name : string;
  var_type : pascal_type_name;
  var_init : init option;
  span : span;
}
(** Circuit-local working storage. Never crosses entries. *)

type expression =
  | Bool_lit of bool * span
  | Int_lit of string * span
  | String_lit of string * span
  | Zero_bytes of int * span
  | Ref of string * span
  | Not of expression * span
  | And of expression * expression * span
  | Or of expression * expression * span
  | Equal of expression * expression * span
  | Not_equal of expression * expression * span
  | Hash of { func_span : span; args : expression list; span : span }
(** [PersistentHash(domain, secret)]: typed persistent hashing over any
    byte-domain arguments. *)

type fetch_stmt = {
  fetch_target : string;
  target_span : span;
  func_name : string;
  func_span : span;
  arg_count : int;
  span : span;
}
(** [secretKey := MidnightV1.getLocalWitness();]. Unsupported callbacks
    parse so the checker can refuse them with a located diagnostic. *)

type write_stmt = {
  func_name : string;
  write_target : string;
  write_value : expression;
  disclosed : bool;
  span : span;
}
(** [MidnightV1.write(cell, value) with disclosure;]. [disclosed] is
    false when the source omits [with disclosure]. *)

type assign_stmt = {
  assign_target : string;
  target_span : span;
  assign_value : expression;
  span : span;
}

type statement =
  | Require of expression * span
  | Assign of assign_stmt
  | Fetch of fetch_stmt
  | Write of write_stmt
  | If of {
      condition : expression;
      then_body : statement list;
      else_body : statement list;
      span : span;
    }
  | Return_unit of span

type circuit = {
  circuit_name : string;
  params : param_decl list;
  vars : var_decl list;
  body : statement list;
  span : span;
}

type program = {
  program_name : string;
  target : string;
  target_span : span;
  consts : const_decl list;
  ledgers : ledger_decl list;
  witnesses : witness_decl list;
  circuits : circuit list;
  span : span;
}

type diagnostic = { code : string; message : string; span : span }

val parse : filename:string -> string -> (program, diagnostic list) result
val claims_source : filename:string -> source:string -> bool

val suffix_width_bytes : string -> int option
(** Case-insensitive [Bytes<N>] width, if the name has that shape. *)

val expression_span : expression -> span
val statement_span : statement -> span
(** Lexical privacy-grammar dispatch over comment/string-free tokens:
    a [circuit] header and a [MidnightV1] call, plus a privacy
    declaration: a [witness] declaration at a declaration boundary or a
    byte-typed [ledger]. Partial programs missing one declaration form
    still dispatch; an identifier name alone never does. Disclosure,
    target and validation markers are never dispatch rules, and
    lex-broken sources fall back to a comment/string-aware scan. Never
    manufactures typed output. *)
