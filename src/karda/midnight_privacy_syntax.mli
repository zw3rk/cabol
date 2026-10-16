(** Located Karda privacy source syntax (2026-10-14 approved forms).

    This produces a language-owned, located surface tree for the Karda
    Midnight privacy subset; it does not resolve, type-check, or lower the
    program. Resolution and admission live in {!Midnight_privacy_check},
    and the shared value/effect laws live in
    [Cabol_midnight.Privacy_input].

    Approved shapes (spelling preserved exactly):

    - [imports:`MidnightV1;]
    - ledger cells: [name:MidnightV1.ledgerBoolean[`sym;0b];],
      [name:MidnightV1.ledgerBytes64[`sym;MidnightV1.zeroBytes64[]];],
      [name:MidnightV1.ledgerBytes32[`sym;MidnightV1.zeroBytes32[]];]
    - byte constants: [name:MidnightV1.bytes10["bboard:pk:"];],
      zero constants [name:MidnightV1.zeroBytes64[];],
      callback descriptors [name:MidnightV1.witnessCallback32[];]
    - circuit lambdas [post:{[statusNow;proposed] ... ; tail }] with
      [require["CODE";condition];] guards, [:MidnightV1.fetchWitness],
      [:MidnightV1.persistentHash], [:MidnightV1.disclosedWrite] bindings,
      and a [MidnightV1.seq3[w1;w2;w3]] tail consuming the ordered
      disclosed writes
    - entry binders
      [postEntry:MidnightV1.entry[`post;post;MidnightV1.params[...]];]
      with [MidnightV1.ledgerParam[`p;`ledger]] and
      [MidnightV1.publicBytes64[`p]] binders
    - exports [MidnightV1.export[`post;postEntry];]

    The parser is liberal where the checker is strict: any
    [MidnightV1.combinator[args]] application parses, and the checker
    admits or refuses each combinator. Widths are general ([ledgerBytesN],
    [bytesN], [zeroBytesN], [publicBytesN] split their trailing digits);
    names, domains, and guard codes are ordinary source text, never
    admission keys. *)

type span = {
  filename : string;
  line_start : int;
  col_start : int;
  line_end : int;
  col_end : int;
}
(** Zero-based, half-open columns; the same convention as the Karda
    Boolean Midnight frontend, so spans convert faithfully. *)

type expression =
  | Bool of bool * span
  | Int of int * span
  | String of string * span
  | Backtick of string * span
  (** [`name]: a backtick-symbol reference. *)
  | Name of string * span
  (** [name]: a plain reference. Both spellings resolve in the same
      scope; neither spelling carries meaning. *)
  | And of expression * expression * span
  | Or of expression * expression * span
  | Equal of expression * expression * span
  | Not_equal of expression * expression * span
  | Index of expression * expression * span
  (** Located array/q indexing such as [values[0]]. Generic privacy
      admission refuses this node; the bounded-vector checker owns its
      narrowly static Uint64 use. *)
  | Apply of { module_name : string; combinator : string;
               args : expression list; span : span }
  (** [MidnightV1.combinator[arg;...]] (possibly nested). *)

type statement =
  | Require of { code : string; condition : expression; span : span }
  | Bind of { name : string; name_span : span; value : expression; span : span }
  (** [x:MidnightV1.combinator[...];]: introduces a witness local, a
      derived local, or a disclosed-write action, depending on the
      combinator. *)

type lambda = {
  name : string;
  name_span : span;
  parameters : (string * span) list;
  statements : statement list;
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
(** [name:MidnightV1.combinator[args];]: a ledger cell, byte constant,
    zero constant, callback descriptor, or entry binder (when
    [combinator = "entry"]). The checker classifies each form. *)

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
(** Lexical source-family selector for the Karda Midnight privacy
    grammar: an [imports:`MidnightV1] header plus at least one
    privacy combinator ([ledgerBoolean], [ledgerBytesN], [ledgerUint64],
    [bytesN], [zeroBytesN], [witnessCallbackN], [fetchWitness],
    [persistentHash], [disclosedWrite], [ledgerParam], [publicBytesN],
    [publicBoolean]). It does not admit or lower the source, and it
    does not claim the Boolean [booleanTransition] form or Cardano
    sources. *)
