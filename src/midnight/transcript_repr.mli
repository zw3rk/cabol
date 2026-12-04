(** Midnight transcript-VM op programs and their [field_repr] encoding.

    Authority: midnight-ledger revision b355195, upstream
    [transient-crypto/src/fab.rs], [onchain-vm/src/ops.rs] and
    [onchain-state/src/state.rs]. Independent upstream Rust aligned-value
    vectors and asymmetric Compact captures live in
    [lode/critical-review/midnight-membership-reverse-eng-2026-10-04/captured].
    This module supports flat byte atoms and pushed Cell values only. *)

(** A field element of the Midnight proof field, as a canonical
    non-negative [Z.t] magnitude. Opcode/tag fields are small ints;
    value-chunk fields are at most 248-bit magnitudes. *)
type field = Z.t

(** One wire alignment atom: a byte container of the given width.
    [Boolean] values ride as [Bytes 1] atoms (observed in the C2 member
    capture: result alignment = atom bytes 1). *)
type shape_atom = Bytes of int

(** AlignedValue, wire form. [leaves] carries one minimal little-endian byte
    magnitude per atom (trailing zero bytes stripped — the gathered C1/C2
    transcripts carry e.g. [[]] for the Uint8 zero field index); [atoms]
    is the parallel flat atom list. Only flat atom lists occur in the
    captured artifacts; a nested (pair/either) alignment tree is not
    representable yet. *)
type aligned_value = {
  leaves : int list list;   (** one byte-magnitude leaf per atom *)
  atoms : shape_atom list;  (** wire alignment, parallel to [leaves] *)
}

(** One [Idx] path entry. [Key::Value] contributes its AlignedValue
    fields; [Key::Stack] contributes -1 modulo the selected proof field. *)
type path_entry =
  | Value of aligned_value
  | Stack

(** The transcript-VM op vocabulary (upstream [Op] field_repr arms that
    the gathered programs exercise). Ckpt is deliberately absent: this
    module cannot emit 0xff, and [of_json] rejects it explicitly. *)
type op =
  | Dup of int  (** n; 0x30 | n, 0 <= n <= 15 *)
  | Idx of {
      cached : bool;
      push_path : bool;
      path : path_entry list;  (** 1 <= length <= 16 *)
    }
  | Push of { storage : bool; value : aligned_value }
  | Popeq of { cached : bool; result : aligned_value }
  | Member
  | Ins of { cached : bool; n : int }  (** 0x90|n / 0xa0|n, 0 <= n <= 15 *)
  | Size
  | Eq
  | Noop of int
      (** Counted no-op padding in gathered transcripts. Counts must be
          positive; [of_json] and [validate_transcript_for_ledger_v9]
          reject [n <= 0] as non-normalized in ledger-v9. Noops carry no
          field payload in [encode]. *)

(** [value_fields v] starts with the atom count, then all byte-width tags,
    then all payload fields. Each payload is split into 31-byte chunks
    from the little-endian leaf and emitted most-significant-chunk first (a
    Bytes<32> leaf is the IR's 8-bit + 248-bit public-input pair, in that
    order). Raises [Invalid_argument] on a malformed value. *)
val value_fields : aligned_value -> field list

(** [encode_op op] is the field list of a single op per the opcode table.
    Raises [Invalid_argument] on out-of-range Dup n / Ins n / path
    length. *)
val encode_op : op -> field list

(** [encode ops] concatenates [encode_op] over the program. This is the
    public_transcript_inputs content: [field_repr] of every op in order. *)
val encode : op list -> field list

(** {1 Program builders — the exec-IR step vocabulary (SCHEMA §3.1)} *)

(** The ledger field-index path entry: a Bytes<1> atom holding [cell]
    (compactc's Uint<8> literal, minimal leaf — [[]] for cell 0). *)
val field_index_value : int -> aligned_value

(** scalar ledger read (exec-IR [query-read]; C0 shape):
    [Dup 0; Idx(field); Popeq{cached=false}]. *)
val scalar_read_program :
  cell:int -> claimed:aligned_value -> op list

(** map read, present key (exec-IR [query-map-read]; C1 shape): [Dup 0;
    Idx(field); Idx(key as Value); Popeq{cached=false}]. The SECOND Idx —
    the key in the path as a disclosed [Value] — is the defining map
    property: a scalar read has exactly one Idx. *)
val map_read_program :
  cell:int -> key:aligned_value -> claimed:aligned_value -> op list

(** map insert (exec-IR [query-map-insert]; C1 shape):
    [Idx{pushPath, field}; Push key; Push value{storage};
    Ins{cached=false,n=1}; Ins{cached=true,n=1}]. *)
val map_insert_program :
  cell:int -> key:aligned_value -> value:aligned_value -> op list

(** Unsupported constructor map initialization. Raises [Invalid_argument]:
    upstream empty Map is a distinct StateValue, not an empty Cell. This
    flat Cell vocabulary must not fabricate its representation. *)
val map_init_program : cell:int -> op list

(** member guard (ANALYSIS §2.1 C2 shape; no exec-IR step exists yet):
    [Dup 0; Idx(field); Push key; Member; Popeq{cached=true}]. Member
    booleans claim through a CACHED popeq. *)
val member_program :
  cell:int -> key:aligned_value -> claimed:aligned_value -> op list

(** {1 Gathered-transcript JSON} *)

(** [of_json json] parses the gathered op-array form ([queryLedgerState]
    ops as dumped by the M2 scenario drivers, e.g. transcript.json):
    [dup/idx/push/popeq/ins/noop] objects plus the bare string ops
    [member/size/eq]. Rejects (as [Error] with the op named): the
    unsupported [ckpt] op, unknown bare strings, malformed shapes, and a
    non-positive [noop] count. With [ledger_v9:true], the parsed program
    must additionally satisfy [validate_transcript_for_ledger_v9]. *)
val of_json : ?ledger_v9:bool -> Yojson.Safe.t -> (op list, string) result

(** {1 WP5: ledger-v9 conformance (onchain-vm 4.0.1 / onchain-runtime 4.0.1)} *)

(** Backstop for [public_inputs_len]: calls over 65536 public inputs are
    rejected ([TooManyPublicInputs]). *)
val max_call_public_inputs : int

(** Field count of the encoded program (the [public_inputs_len] accounting
    the fee path memoizes). Raises [Invalid_argument] on malformed ops. *)
val public_inputs_len : op list -> int

(** Rejects calls over {!max_call_public_inputs} ([TooManyPublicInputs]).
    Raises [Invalid_argument] on excess. *)
val check_public_inputs_limit : op list -> unit

(** A zero (or negative) [Noop] count is rejected as non-normalized in
    ledger-v9. Raises [Invalid_argument] on [count <= 0]. *)
val check_noop_count : int -> unit

(** Array type bound: lengths over 16 are rejected per onchain-runtime
    4.0.0/4.0.1. *)
val max_array_type_length : int

(** Raises [Invalid_argument] on lengths outside [0..16]. *)
val check_array_type_length : int -> unit

(** Canonical field check ([InvalidBuiltinDecode]): [0 <= v < modulus].
    Raises [Invalid_argument] on non-canonical elements. *)
val validate_canonical_field_z : Z.t -> unit

(** Canonical check over an [Idx] path entry. Raises [Invalid_argument]
    on non-canonical value fields. *)
val validate_canonical_path_entry : path_entry -> unit

(** Canonical check over the value payload of an op. Raises
    [Invalid_argument] on non-canonical value fields. *)
val validate_canonical_op : op -> unit

(** Raw canonical check over an op's full-width leaf magnitudes, before
    any chunking or modular reduction (a multi-byte leaf such as a
    32-byte key is only caught here). Raises [Invalid_argument] on
    non-canonical magnitudes. *)
val validate_canonical_op_raw : op -> unit

(** Array bound over an op's aligned values (at most
    {!max_array_type_length} atoms/leaves per value). Raises
    [Invalid_argument] on excess. *)
val check_op_array_lengths : op -> unit

(** ledger-v9 transcript conformance for one parsed program: noop counts,
    canonical fields (chunked and raw magnitudes), the per-value array
    bound, and the {!max_call_public_inputs} backstop. Raises
    [Invalid_argument]. This is the bundle wired into [of_json] under
    [ledger_v9:true] and into the Backend replay parser in v9 mode. *)
val validate_transcript_for_ledger_v9 : op list -> unit

(** ledger-v8 / ledger-v9 state/deploy/operation/event tags. The WP6
    pin-consistency test asserts these equal the
    [Official_external_contract] authority. *)
val contract_deploy_tag_v8 : string
val contract_state_tag_v8 : string
val contract_operation_tag_v8 : string
val event_tag_v8 : string
val contract_deploy_tag_v9 : string
val contract_state_tag_v9 : string
val contract_operation_tag_v9 : string
val event_tag_v9 : string
val versioned_verifier_key_v4 : string
val ledger_v8_tags : string list
val ledger_v9_tags : string list

(** Value payload fields without the count/width alignment tags: the
    ledger-v9 value-only communication-commitment representation.
    Raises [Invalid_argument] on a malformed value. *)
val value_only_fields : aligned_value -> field list
