(** Canonical hexadecimal decoding shared across the compiler and the
    language-family frontends. See the implementation for the exact
    contract (M56). *)

val decode : string -> bytes option
(** [decode s] is [Some bytes] iff [s] is a nonempty, even-length hex
    string with valid digits ([0-9a-fA-F]); [None] otherwise. *)
