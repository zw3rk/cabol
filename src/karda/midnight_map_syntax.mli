(** Located Karda map source syntax (2026-10-14 approved forms).

    This produces a language-owned, located surface tree for the Karda
    Midnight map subset; it does not resolve, type-check, or lower the
    program. Resolution and admission live in {!Midnight_map_check},
    and the shared value/effect laws live in
    [Cabol_midnight.Map_input].

    Approved shapes (spelling preserved exactly):

    - [imports:`MidnightV1;]
    - one ledger cell
      [name:MidnightV1.ledgerMap[`cell;MidnightV1.emptyMap[]];]
    - store lambdas [{[k;v]
        ins:MidnightV1.disclosedInsert[`cell;k;v];
        MidnightV1.insertThenRead[ins;`cell;k] };]
      where the [disclosedInsert] binding is an action, not an
      immediate mutation, and [insertThenRead] consumes it
    - read lambdas [{[k]
        MidnightV1.mapRead[`cell;k] };]
    - entry binders
      [storeEntry:MidnightV1.mapEntry[`store;storeAndRead;
        MidnightV1.params[MidnightV1.publicBytes32[`k];
          MidnightV1.publicUint64[`v]]];]
    - exports [MidnightV1.export[`store;storeEntry];]

    The parser is liberal where the checker is strict: any
    [MidnightV1.combinator[args]] application parses, and the checker
    admits or refuses each combinator. Integer literals keep their raw
    decimal text so the full unsigned64 range lexes without an OCaml
    host-integer cast; the checker refuses constants in this slice.
    Names, cell symbols, and entry symbols are ordinary source text,
    never admission keys. Arrays, dictionaries, and ledger maps are
    distinct: only the [ledgerMap]/[disclosedInsert]/[insertThenRead]/
    [mapRead] vocabulary parses as map effects here. *)

type span = {
  filename : string;
  line_start : int;
  col_start : int;
  line_end : int;
  col_end : int;
}
(** Zero-based, half-open columns; the same convention as the Karda
    Boolean and privacy Midnight frontends, so spans convert
    faithfully. *)

type expression =
  | Int of string * span
  (** Raw decimal literal text; never narrowed to a host integer. *)
  | Backtick of string * span
  (** [`name]: a backtick-symbol reference (ledger cells, entry
      symbols, parameter names inside binder positions). *)
  | Name of string * span
  (** [name]: a plain reference (lambda parameters, action bindings).
      Both spellings resolve in the same scope; neither spelling
      carries meaning. *)
  | Apply of { module_name : string; combinator : string;
               args : expression list; span : span }
  (** [MidnightV1.combinator[arg;...]] (possibly nested). *)

type binding = {
  name : string;
  name_span : span;
  value : expression;
  span : span;
}
(** [x:MidnightV1.combinator[...];]: the disclosed-insert action. *)

type lambda = {
  name : string;
  name_span : span;
  parameters : (string * span) list;
  statements : binding list;
  tail : expression;
  span : span;
}

type top_declaration = {
  name : string;
  name_span : span;
  module_name : string;
  combinator : string;
  args : expression list;
  span : span;
}
(** [name:MidnightV1.combinator[args];]: the ledger cell or an entry
    binder (when [combinator = "mapEntry"]). The checker classifies
    each form. *)

type export_decl = {
  symbol : string;
  symbol_span : span;
  entry_name : string;
  entry_span : span;
  span : span;
}

type program = {
  filename : string;
  import_symbol : string;
  import_span : span;
  declarations : top_declaration list;
  lambdas : lambda list;
  exports : export_decl list;
  span : span;
}

type diagnostic = { code : string; message : string; span : span }

val parse : filename:string -> string -> (program, diagnostic list) result

val claims_source : filename:string -> source:string -> bool
(** Lexical source-family selector for the Karda Midnight map grammar:
    an [imports:`MidnightV1] header plus at least one qualified
    [MidnightV1.<map-combinator>[] application ([ledgerMap],
    [emptyMap], [disclosedInsert], [insertThenRead], [mapRead],
    [mapEntry]), matched structurally in the token stream. Bare
    identifiers never select, so a Boolean contract whose lambda
    happens to be named [mapRead] stays unclaimed. It does not admit
    or lower the source, and it does not claim the Boolean
    [booleanTransition] form, the privacy combinator forms, or Cardano
    sources. *)
