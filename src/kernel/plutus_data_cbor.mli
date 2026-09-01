(** Independent Plutus Data CBOR decoder.

    This module does not depend on cardano-ledger or Plutus libraries. It
    accepts the constructor alternatives and bignum encodings defined for
    Plutus Data, including the indefinite arrays/maps/byte strings emitted by
    the official ledger serializer. Unsupported CBOR values, malformed
    containers, unknown tags, and trailing bytes fail closed. *)

type error

(** Human-readable error with the exact zero-based decoded-byte offset. For
    odd-length hexadecimal input, this names the incomplete final byte. *)
val error_to_string : error -> string

(** Decode exactly one Plutus Data value. Trailing bytes are an error. *)
val decode : bytes -> (Cabol_uplc.Uplc_ast.data, error) result

(** Decode hexadecimal bytes. Spaces, horizontal tabs, CR, and LF are
    ignored. Error positions count decoded bytes, not source characters. *)
val bytes_of_hex : string -> (bytes, error) result

(** [decode_hex source] is [bytes_of_hex source] followed by [decode]. *)
val decode_hex : string -> (Cabol_uplc.Uplc_ast.data, error) result
