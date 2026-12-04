(** The Plutus V3 ledger vocabulary, as data a frontend can check against.

    {!Plutus_v3} is the single source of truth for the {e layout} — constructor
    tags and field indices — and the backend uses it directly. It is constants,
    though, not a description, so no frontend could consume it as vocabulary.
    Each of the four surfaces hand-copied the parts it needed instead, in four
    spellings: [PubKeyHash] and [PosixTime] in a PasCard builtin list, [KEYHASH]
    and [TIME] as AdaBasic keywords, [Payment_key_hash] in Karda's schema,
    [::bytes] and [::int] in CardaLog's annotations.

    Four spellings are wanted — a BASIC saying [KEYHASH] where a Pascal says
    [PubKeyHash] is the point of having four surfaces. Four definitions are
    not: a ledger change that four frontends had to notice separately is a
    change three of them can miss.

    This module is the definition. It says what {!ScriptContext} contains, what
    variants {!ScriptInfo} has and what each carries, and what the element
    types are, all in terms of {!Plutus_v3}'s indices so the two cannot drift.
    A surface maps its own spelling onto these names.

    It describes V3 only, and deliberately: V1 and V2 pass the datum and
    redeemer as separate arguments against a different context record, so
    supporting them means a second environment rather than a flag here. That
    the version declaration selects an environment is what makes adding one
    cheap. *)

(** A leaf type a field can carry. Names are the ledger's, not any surface's. *)
type element =
  | Bytes  (** an opaque byte string *)
  | Integer
  | Data  (** undecoded; the shape is the contract author's to declare *)
  | PubKeyHash
  | CurrencySymbol
  | PosixTime
  | Lovelace
  | Address
  | Value

(** What a field holds. *)
type ty =
  | Element of element
  | List_of of ty
  | Maybe_of of ty
  | Record of string  (** by name, resolved through {!record} *)
  | Sum of string  (** by name, resolved through {!variants_of} *)

type field = {
  name : string;
  index : int;  (** position in the Constr's field list *)
  ty : ty;
}

type record_def = {
  record_name : string;
  constr_tag : int;
  fields : field list;
}

type variant_def = {
  variant_name : string;
  variant_tag : int;
  variant_fields : field list;
}

(** A Plutus Map container attached to a field. This is separate from [ty] so
    existing frontend value typing stays exhaustive: [ty] describes values a
    surface can currently narrow, while this descriptor records the exact Data
    container that the backend must decode. *)
type map_shape =
  | Flat_map of ty * ty
  | Nested_map of ty * ty * ty

val script_context : record_def
(** [Constr 0 [TxInfo; Redeemer; ScriptInfo]] — the one argument. *)

val tx_info : record_def
(** The sixteen-field TxInfo. *)

val script_info : variant_def list
(** All six purposes, in tag order. Narrowing [ctx.script] selects one. *)

val variants_of : string -> variant_def list option
(** Resolve a named sum. Besides [ScriptInfo], this includes the exact
    [Extended] and [Closure] sums nested under [Interval] bounds. *)

val map_shape_of_field : record_def -> field -> map_shape option
(** The canonical Map container for a field, if it is Map-typed. V3 TxInfo has
    flat Maps at indices 6, 9, and 10, and nested Maps at 4 and 12. *)

val record : string -> record_def option
val variant : string -> variant_def option
val field_of : record_def -> string -> field option
val variant_field_of : variant_def -> string -> field option

(** {2 Lookups}

    This module was written as a description and is used as a lookup service.
    Three lanes each had to add the same accessors on top of it — a
    case-insensitive bridge, because surfaces case-fold and these compared
    exactly, and a way to ask whether a name is the ledger's at all. Four
    copies of that is the multiplication this module exists to prevent, so the
    lookups belong here.

    The case-insensitive forms are what a surface wants: AdaBasic writes
    [CTX.TX.SIGNATORIES] and Karda writes [ctx.tx.signatories] for the same
    field, and neither spelling is more correct than the other. *)

val record_names : unit -> string list
val variant_names : unit -> string list

val is_ledger_type : string -> bool
(** Whether [name] names a ledger record or variant, case-insensitively. A
    surface uses this to refuse a source that tries to declare one: the
    ledger's types are supplied by the version, not the author's to define. *)

val record_ci : string -> record_def option
val variant_ci : string -> variant_def option
val field_ci : record_def -> string -> field option
val variant_field_ci : variant_def -> string -> field option

val element_name : element -> string
(** The ledger's name for an element type, for diagnostics. A surface should
    print its own spelling and may use this to explain it. *)

val string_of_ty : ty -> string
