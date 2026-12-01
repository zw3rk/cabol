(** The second frontend-neutral Midnight boundary: typed privacy input.

    Frontends retain their own parser, resolver, and type checker. This
    boundary independently checks private values and effects before native
    generation. It sits alongside {!Checked_input} (first-wave public
    Boolean state), which is unchanged: the Boolean one-write law and
    initializer defaults keep their existing meaning there.

    The admitted slice mirrors the shipped privacy bulletin-board source:
    Boolean, bounded unsigned scalar and fixed-bytes values; witness
    callbacks from an enrolled set; typed persistent hashing; ordered local
    assignment; explicit disclosure writes. Maps, arbitrary host calls,
    arithmetic, loops and private (valued) returns stay outside this slice
    and remain on the existing CABOL route. *)

type declaration_id = { frontend : string; ordinal : int }
type span = {
  filename : string;
  line_start : int; col_start : int;
  line_end : int; col_end : int;
}
type bytes_policy = Exact | Padded
(** [Exact]: OCTET-VECTOR semantics — the value must fill the whole width
    (keys, hashes). [Padded]: PIC X(N) message semantics — the value may be
    shorter than the width and is zero-right-padded at lowering (the native
    [pad] fills with zero bytes, matching the zero-initialized runtime; the
    canonical SPACES reset of a message cell is 64 zero bytes, not spaces).
    The policy is part of the type so the message boundary is explicit,
    never inferred. *)

type value_type =
  | Boolean
  | Uint of { bits : int; max : int }
  (** Bounded unsigned scalar on this boundary: exactly [Uint<64>] with a
      picture-expressible bound (a run of 9s, e.g. [max = 9] for PIC 9, so
      the lowering renders the original picture). Other widths or bounds
      stay on the existing route rather than being silently narrowed to a
      single native shape; no host integer truncation is performed.
      Unsigned public arguments are refused: the native descriptor keeps
      the full [Uint<64>] range with no runtime narrower-bound check, so an
      external unsigned input cannot be proven bounded. Reachable
      ledger/local Uint values originate only from in-bound literals and
      same-bound copies (the reference board status is only
      initialized/written [0]/[1]); the bound is a static admission
      invariant, not a runtime check. *)
  | Bytes of { width : int; policy : bytes_policy }
  | Unit

type target = Midnight_zkir_v1 | Unsupported_target of string

type storage = Public_ledger | Public_argument | Local | Witness
(** [Local] is private working storage; [Witness] is private
    callback/hash-derived storage. Both are tainted by construction. *)

type initial_value =
  | Bool of bool
  | Uint_lit of int
  | Bytes_lit of string
  | Absent

type declaration = {
  id : declaration_id; name : string; value_type : value_type;
  storage : storage; initial_value : initial_value; span : span;
}

type expression =
  | Bool_lit of bool * span
  | Uint_lit of int * span
  | Bytes_lit of string * span
  | Reference of declaration_id * span
  | Equal of expression * expression * span
  | Not of expression * span
  | And of expression * expression * span
  | Or of expression * expression * span
  | Hash of { args : expression list; span : span }
  (** Typed PERSISTENT-HASH: every argument is fixed bytes, the result is
      Bytes\<32\>. A hash of tainted inputs stays tainted: hashing alone
      never declassifies. *)

type statement =
  | Require of { condition : expression; code : string; message : string; span : span }
  | Reject_if of { condition : expression; code : string; message : string; span : span }
  | Reject of { code : string; message : string; span : span }
  | If of { condition : expression; then_body : statement list; else_body : statement list; span : span }
  | Fetch_witness of { callback : string; target : declaration_id; span : span }
  (** Ordered witness callback invocation. [callback] must be enrolled
      (initially exactly ["GET-LOCAL-WITNESS"]); circuits cannot enroll new
      IDs. The enrolled signature is pinned: GET-LOCAL-WITNESS takes zero
      arguments and returns exactly [Bytes<32>] with [Exact] policy, so a
      single call with any other width is refused rather than learned.
      Repeating a callback with an incompatible signature fails. *)
  | Assign_local of { target : declaration_id; value : expression; span : span }
  (** Private working/witness assignment. Never targets ledger storage. *)
  | Write_public of { target : declaration_id; value : expression; span : span }
  (** Explicit disclosure: the only private-to-public flow. A tainted value
      written here is disclosed by construction. *)
  | Return_unit of span

type entry = {
  id : declaration_id; name : string; arguments : declaration_id list;
  effects : statement list; result_type : value_type; span : span;
}
type contract = {
  frontend : string; name : string; target : target;
  declarations : declaration list; entries : entry list; span : span;
}
type diagnostic = { code : string; message : string; span : span }
type checked

val enrolled_callbacks : string list
(** The exact callback IDs this boundary admits. Circuits cannot extend it. *)

val check : contract -> (checked, diagnostic list) result
(** Typed privacy admission: Boolean/bounded-scalar/fixed-bytes/Unit only
    (scalars are exactly [Uint<64>] with a picture-expressible bound);
    witness declarations are uninitialized fixed bytes; ledger cells and
    constant locals carry initializers; entry arguments are Boolean or
    fixed-bytes public inputs (unsigned public arguments are refused, since
    no runtime check enforces the declared picture bound); inferred kinds
    retain exact bytes widths/policies and scalar bounds, so unlike widths
    never compare or assign and equality needs exact-width literals (short
    literals against padded cells are refused; zero-right-padding applies
    only to assignment); guard,
    branch and logical conditions must be Boolean; definite assignment
    dominates every private read; taint propagates through assignment,
    equality and hashing without hash declassification; program-counter
    taint marks every assignment under a private condition, so secret
    control cannot launder a public literal into a later public write;
    rejecting private guards are admitted while a private condition
    enclosing a public write is refused and a private early unit return is
    refused as secret control over the continuation; public reads after a
    public write on one path are refused; entries return unit. Unlike the
    Boolean boundary, several ordered public writes may appear on one
    successful path. *)

val contract : checked -> contract
(** Immutable checked source metadata. References remain declaration IDs. *)

val compact_name : string -> string
(** The shared source-to-native base name convention. *)

val native_name : checked -> declaration_id -> string
(** Stable native name for a checked declaration. Source names remain
    unchanged; colliding non-ledger declarations receive an ID suffix while
    ledger names remain unchanged. *)

val provenance : checked -> Yojson.Safe.t
(** Declaration IDs, original names, value types and
    declaration/entry/expression locations retained as ABI metadata alongside
    the legacy lowering. No source text or runtime values are included. *)
