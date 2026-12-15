val hex_string : string -> string

val hex_bytes : bytes -> string

(** {2 Additional UPLC builtin digests}

    Raw (non-hex) digests for the UPLC hash builtins the reference
    evaluator reduces. Keccak-256 is the pre-SHA3 padding variant
    (Ethereum / UPLC [keccak_256]), distinct from [sha3_256_bytes].
    All are wrappers over digestif; no hand-rolled cryptography. *)

val sha256_bytes : bytes -> bytes
(** SHA-256 digest of [value], as raw bytes. *)

val sha3_256_bytes : bytes -> bytes
(** SHA3-256 (FIPS-202) digest of [value], as raw bytes. *)

val keccak_256_bytes : bytes -> bytes
(** Keccak-256 (original Keccak padding) digest of [value], raw bytes. *)

val blake2b_256_bytes : bytes -> bytes
(** BLAKE2b with a 32-byte digest (UPLC [blake2b_256]), raw bytes. *)

val blake2b_224_bytes : bytes -> bytes
(** BLAKE2b with a 28-byte digest (UPLC [blake2b_224]), raw bytes. *)

val ripemd160_bytes : bytes -> bytes
(** RIPEMD-160 digest (UPLC [ripemd_160], PV11), raw 20 bytes, via
    digestif's [RMD160]. *)
