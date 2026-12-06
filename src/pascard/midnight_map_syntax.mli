(** Located PasCard map source syntax.

    The third PasCard Midnight grammar: complete public
    [Map<Bytes32, Uint64>] contracts with one initially empty ledger map
    and entries that are either a same-key disclosed insert followed by
    a read, or a read-only lookup, each returning the exact [Uint64]
    read. This is plain located data; admission lives in
    {!Midnight_map_check}. *)

type span = Pascard_ast.span

type pascal_type =
  | Named of string * span
  | Applied of string * pascal_type list * span
(** Unresolved source type names ([Bytes32], [Map<Bytes32, Uint64>],
    ...). The checker resolves them; unknown names are located checker
    errors, never silent fallback. *)

type init = Init of string * span
(** Any [:=] ledger/param initializer token. Map ledgers must stay
    empty and public map params take no initializers, so every recorded
    initializer is a located checker refusal. *)

type ledger_decl = {
  ledger_name : string;
  ledger_type : pascal_type;
  ledger_init : init option;
  span : span;
}

type param_decl = {
  param_name : string;
  param_type : pascal_type;
  param_init : init option;
  span : span;
}

type expression =
  | Ref of string * span
  | Int_lit of string * span
  | Call of {
      module_name : string;
      func_name : string;
      args : expression list;
      span : span;
    }
  | Equal of expression * expression * span
  | Not_equal of expression * expression * span
(** Call arguments parse only [Ref]/[Int_lit]: computed keys and values
    (arithmetic such as [div]/[mod], nested calls) stay syntax errors
    with original spans. The [return] value additionally admits one
    dotted [MidnightV1.read] call; anything else there is a located
    checker refusal. Integer text is carried verbatim, never an OCaml
    host integer. *)

type call_stmt = {
  module_name : string;
  func_name : string;
  args : expression list;
  disclosed : bool;
  span : span;
}
(** [MidnightV1.insert(map, key, value) with disclosure;]. [disclosed]
    is false when the source omits [with disclosure]; the checker
    refuses undisclosed inserts. *)

type assign_stmt = {
  assign_target : string;
  target_span : span;
  assign_value : expression;
  span : span;
}
(** [name := expr;] parses so the checker can refuse assignments
    (witness fetches, private values, temporaries) with a located
    diagnostic instead of a bare syntax error. *)

type statement =
  | Call of call_stmt
  | Assign of assign_stmt
  | Require of expression * span
  | Return of expression * span

type const_decl = { const_name : string; const_value : string; span : span }
type witness_decl = { witness_name : string; witness_type : pascal_type; span : span }
type local_decl = { local_name : string; local_type : pascal_type; span : span }

type circuit = {
  circuit_name : string;
  params : param_decl list;
  locals : local_decl list;
  body : statement list;
  span : span;
}

type program = {
  program_name : string;
  target : string;
  target_span : span;
  ledger : ledger_decl;
  additional_ledgers : ledger_decl list;
  consts : const_decl list;
  witnesses : witness_decl list;
  circuits : circuit list;
  span : span;
}

type diagnostic = { code : string; message : string; span : span }

val parse : filename:string -> string -> (program, diagnostic list) result
val claims_source : filename:string -> source:string -> bool

val expression_span : expression -> span
val statement_span : statement -> span
(** Lexical map-grammar dispatch over comment/string-free tokens: a
    [circuit] header plus either a [ledger <name> : Map] declaration or
    a [MidnightV1.insert]/[MidnightV1.read] call frame. Either marker
    keeps a malformed map source on this route so this checker reports
    it; Boolean ([write]) and privacy ([write]/witness-callback) shapes
    never match. An identifier name alone never dispatches, and
    lex-broken sources fall back to a comment/string-aware scan. Never
    manufactures typed output. *)
