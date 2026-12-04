(** Located, additive canonical Karda expression syntax.

    Canonical Syntax is structurally recognized by [Surface.compile_auto], so
    that path can report located type errors and the unsupported-lowering
    diagnostic. This module still provides no public lowering semantics. *)

type position = {
  line : int;
  column : int;
}

type span = {
  start_pos : position;
  end_pos : position;
}
(** Span endpoints use one-based, half-open positions: [start_pos] points at
    the first character and [end_pos] points immediately after the last one. *)

type 'a located = {
  node : 'a;
  span : span;
}

type reduction =
  | Sum
  | All
  | Any

(** One argument of a checked TxInfo value view: the symbolic party
    [View_script_symbol] (`` `script ``) or a quoted hex string
    ([View_hex_arg]).  The datum views (WO D-K) add [View_int_arg] — the
    declared Constr tag / field index — and [View_type_arg], the inline
    declared field-type symbol (`` `int ``).  Widths, signs, and the
    field-type spelling are checked at typing, not here. *)
type view_arg =
  | View_script_symbol
  | View_hex_arg of string * span
  | View_int_arg of Z.t * span
  | View_type_arg of string * span

(** A checked TxInfo value view, `` tx[`domain;`key(args)] `` — the locked
    index-at-depth idiom (`` tx[`validity;`from] ``) applied to value domains:
    output/input sums at a party, minted quantities, output counts, and —
    datum reads — the continuation output's datum tag and Constr fields
    (`` `datum_tag_at `` / `` `datum_field_at ``).  Keys are lowercase
    underscore-spelled backtick symbols (`` `lovelace_at ``); the spelling
    set is checked at access in {!Typed}. *)
type value_view = {
  view_domain : string located;
  view_key : string located;
  view_args : view_arg located list;
}

type alignment = {
  left : expr located;
  right : expr located;
  on : expr located;
  missing : expr located;
}

and expr =
  | String_literal of string
  | Integer_literal of Z.t
  | Array_literal of expr located list
  | Name of string
  | Projection of string list
  | Int_each of expr located
  | Credential_each of expr located
  | Lovelace_of of expr located
  | Sha256_of of expr located
  | Generic_each of string located * expr located list
  | Equality_each of expr located * expr located
  | Mask_where of expr located * expr located
  | Membership of expr located * expr located
  | Reduction of reduction * expr located
  | Scan of expr located
  | Value_view of value_view
      (** `` tx[`domain;`key(args)] `` — a checked TxInfo value view: a scalar
          Integer/Lovelace read refused at access on unknown keys, malformed
          identities, and non-attested consumption. *)
  | Alignment of alignment
  | Greater_equal of expr located * expr located
  | Greater_than of expr located * expr located
  | Mul of expr located * expr located
      (** `` left * right `` — integer-width multiplication (WO-M-K). The
          percent sign is the canonical line comment, so modulo spells
          [mod] and multiplication keeps `` * ``. *)
  | Div of expr located * expr located
      (** `` left / right `` — integer division truncating toward zero
          (UPLC ``quotientInteger``). A `` / `` in infix position (it has a
          left operand on its line) tokenizes as division; a `` / `` that
          opens a line keeps the pre-arithmetic lex error, so the locked
          fixture's q-slash comment header still rejects byte-identically.
          `` // `` keeps its comment reading. *)
  | Mod of expr located * expr located
      (** `` left mod right `` — remainder with the sign of the left operand
          (UPLC ``remainderInteger``): ``(a / b) * b + a mod b = a`` for
          every sign combination. *)
  | Boolean_and of expr located * expr located
  | Boolean_or of expr located * expr located
  | Lookup of expr located * expr located * expr located option

type binding = {
  name : string located;
  value : expr located;
}

type require = {
  message : string located;
  predicate : expr located;
}

(** The enrolled always-accept policy: a require that imposes no predicate
    (see the implementation). The message is the whole payload. *)
type statement =
  | Purpose of Cabol_kernel.Script_context.purpose located
      (** Optional first-line header [purpose: certifying] (GEN-10). Values
          are the six Plutus V3 purposes. Not an FC00/FC04/FC05 name. *)
  | Params of string located list
      (** KRD-29 parameter block, ``params:`fee`minimum``: declared
          script-parameter names in declaration order (SUB-PARAM-1 leading
          binders; values come only from the deployment sidecar at compile
          time). The backtick symbol vector mirrors the locked surface's
          [imports:] idiom; ``params:[a; b]`` keeps parsing as an ordinary
          binding. Name law (duplicates, reserved [ctx], binding collisions,
          at most one block) is {!Typed.check_program}'s. *)
  | Binding of binding
  | Require of require
  | Require_always_accept of string located

type program = statement located list

type parse_error = {
  span : span;
  message : string;
}

val parse : string -> (program, parse_error) result

(** Serialize a validated program to canonical Karda source. Raises
    [Invalid_argument] when the AST has no parser-reachable representation. *)
val serialize : program -> string

(** Parse [source] and return its canonical serialized form, preserving parse
    errors as structured values. *)
val format_source : string -> (string, parse_error) result
val pretty : program -> string
val string_of_position : position -> string
val string_of_span : span -> string
val string_of_parse_error : ?path:string -> parse_error -> string

(** Canonical source spelling of a Plutus V3 purpose ([spending],
    [minting], [certifying], [rewarding], [voting], [proposing]). *)
val source_purpose_name : Cabol_kernel.Script_context.purpose -> string

(** [declared_purpose program] is the GEN-10 header when the first statement
    is [purpose: …], otherwise [None]. Inference (mint/authority → minting,
    headerless always-accept → spending) is Surface's job when this is
    [None]. *)
val declared_purpose :
  program -> (Cabol_kernel.Script_context.purpose * span) option

(** The KRD-29 parameter block when the program declares one: located names in
    declaration order. Returns the FIRST block; the at-most-one law is
    enforced by {!Typed.check_program} (and by {!declared_params_exn} for
    routes that skip the checker). *)
val declared_params : program -> string located list option

(** [declared_params] with the duplicate-block law hard-enforced: raises
    [Invalid_argument] naming KARD-E2007 on a second [params:] block, so a
    route that never runs the checker cannot silently compile only the first
    block's parameters. *)
val declared_params_exn : program -> string located list
