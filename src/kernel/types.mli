(** KERN-001 — nominal Cardano host types.

    These are language-neutral host types shared by CABOL and future
    frontends. They are intentionally {e not} type aliases: a
    [Policy_id.t] cannot be passed where a [Pub_key_hash.t] is expected,
    even though both are string-backed at runtime.

    Byte widths (hex character counts for CABOL PIC surface) are
    documented next to each type for alignment with
    [Cabol_common.Type_expansion]; the kernel does not enforce PIC widths
    here (validation belongs to encoders / FE surface).

    Map from [Ast.blockchain_usage]:
    - PKH → [Pub_key_hash]
    - PolicyId → [Policy_id] (alias [Currency_symbol])
    - AssetName → [Token_name]
    - TxHash → [Tx_id]
    - ScriptHash → [Script_hash]
    - DatumHash → [Datum_hash]
    - Lovelace → [Lovelace]
    - TokenAmount → [Token_amount]
    - Timestamp → [Posix_time]
    - Slot / Epoch / Bps → [Slot] / [Epoch] / [Bps]
    - StakeCredential / RewardAddress → deferred to KERN-006 *)

(** String-backed nominal identity (hashes, names, ids). *)
module type STRING_NOMINAL = sig
  type t
  val of_string : string -> t
  val to_string : t -> string
  val equal : t -> t -> bool
  val compare : t -> t -> int
end

(** Integer-backed nominal quantity / time (Plutus [Integer] / [Z.t]). *)
module type Z_NOMINAL = sig
  type t
  val of_z : Z.t -> t
  val to_z : t -> Z.t
  val of_string : string -> t
  val to_string : t -> string
  val equal : t -> t -> bool
  val compare : t -> t -> int
end

(** Minting policy id / currency symbol (28 raw bytes; CABOL PIC X(56) hex). *)
module Policy_id : STRING_NOMINAL

(** Plutus [CurrencySymbol] — same host type as [Policy_id]. *)
module Currency_symbol : STRING_NOMINAL
  with type t = Policy_id.t

(** Asset / token name (≤32 raw bytes; CABOL PIC X(64) hex). *)
module Token_name : STRING_NOMINAL

(** Payment / public key hash (28 raw bytes; CABOL PIC X(56) hex). *)
module Pub_key_hash : STRING_NOMINAL

(** Script hash (28 raw bytes; CABOL PIC X(56) hex). *)
module Script_hash : STRING_NOMINAL

(** Transaction id (32 raw bytes; CABOL PIC X(64) hex). *)
module Tx_id : STRING_NOMINAL

(** Datum hash (32 raw bytes; CABOL PIC X(64) hex). *)
module Datum_hash : STRING_NOMINAL

(** ADA amount in lovelace (CABOL PIC S9(18) signed at surface; on-chain non-negativity is an encoder concern, not enforced by [of_z]). *)
module Lovelace : Z_NOMINAL

(** Fungible token quantity (CABOL PIC S9(18)). *)
module Token_amount : Z_NOMINAL

(** POSIX milliseconds (CABOL TIMESTAMP / PIC S9(18)). *)
module Posix_time : Z_NOMINAL

(** Slot number (CABOL PIC 9(10)). *)
module Slot : Z_NOMINAL

(** Epoch number (CABOL PIC 9(5)). *)
module Epoch : Z_NOMINAL

(** Basis points (CABOL PIC S9(18)). *)
module Bps : Z_NOMINAL
