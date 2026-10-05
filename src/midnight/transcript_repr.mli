(** Midnight transcript-VM op programs and their [field_repr] encoding.

    Lane M3 of the map-membership reverse-engineering campaign (2026-10-05).
    Normative inputs: ANALYSIS.md §2.1/§2.2
    ([lode/critical-review/midnight-membership-reverse-eng-2026-10-04]),
    [SCRATCH/.../analysis/op-tables.json] (op shapes read from compactc
    0.31.1 index.js), the C1 [read.zkir]/[insert.zkir] load_imm multisets,
    and the gathered transcripts under [SCRATCH/.../scenarios/].

    {e Provenance of the opcode table}: Popeq/Push/Member/Dup/Idx/Ins (and
    Ckpt = 0xff, not modeled here) were read verbatim from upstream
    [onchain-vm/src/ops.rs] FieldRepr and are quoted in ANALYSIS §2.2.
    [Size] = 0x04 and [Eq] = 0x02 come from the M3 work-order brief; they
    are NOT enumerated in ANALYSIS §2.2 (upstream emits them as the bare
    string ops "size"/"eq" in the auto-generated map accessors, per
    op-tables.json anomalies). Flagged for controller confirmation. *)

(** A field element of the Midnight proof field, as a canonical
    non-negative [Z.t] magnitude. Opcode/tag fields are small ints;
    value-chunk fields are at most 248-bit magnitudes. *)
type field = Z.t

(** One wire alignment atom: a byte container of the given width.
    [Boolean] values ride as [Bytes 1] atoms (observed in the C2 member
    capture: result alignment = atom bytes 1). *)
type shape_atom = Bytes of int

(** AlignedValue, wire form. [leaves] carries one minimal big-endian byte
    magnitude per atom (leading zero bytes stripped — the gathered C1/C2
    transcripts carry e.g. [[]] for the Uint8 zero field index); [atoms]
    is the parallel flat atom list. Only flat atom lists occur in the
    captured artifacts; a nested (pair/either) alignment tree is not
    representable yet. *)
type aligned_value = {
  leaves : int list list;   (** one byte-magnitude leaf per atom *)
  atoms : shape_atom list;  (** wire alignment, parallel to [leaves] *)
}

(** One [Idx] path entry. [Key::Value] contributes its AlignedValue
    fields; [Key::Stack] contributes nothing extra (ANALYSIS §2.2). *)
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

(** [value_fields v] is the field list of one AlignedValue: per atom, a
    width-tag field (the atom's byte width — the 01/20/08 constants of the
    C1 ZKIR load_imm multisets), then the atom's magnitude chunked
    most-significant-first into at most 31-byte (248-bit) fields (a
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

(** constructor map-field init (exec-IR map-initial cell; C1 initialState
    shape): [Push fieldIdx; Push empty map{storage}; Ins{cached=false,
    n=1}]. The empty map has no atoms, so its Push contributes no fields
    after the 0x11 opcode. *)
val map_init_program : cell:int -> op list

(** member guard (ANALYSIS §2.1 C2 shape; no exec-IR step exists yet):
    [Dup 0; Idx(field); Push key; Member; Popeq{cached=true}]. Member
    booleans claim through a CACHED popeq. *)
val member_program :
  cell:int -> key:aligned_value -> claimed:aligned_value -> op list

(** {1 Gathered-transcript JSON} *)

(** [of_json json] parses the gathered op-array form ([queryLedgerState]
    ops as dumped by the M2 scenario drivers, e.g. transcript.json):
    [dup/idx/push/popeq/ins] objects plus the bare string ops
    [member/size/eq]. Rejects (as [Error] with the op named): the
    unsupported [ckpt] op, unknown bare strings, and malformed shapes. *)
val of_json : Yojson.Safe.t -> (op list, string) result
