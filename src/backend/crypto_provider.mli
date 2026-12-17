(** Runtime-selectable crypto provider for the UPLC reference evaluator
    ([Eval_reference]).

    Every cryptographic Plutus V3 / PV11 builtin the evaluator reduces
    goes through this interface:

    - hashes / RIPEMD-160: [sha2_256], [sha3_256], [blake2b_256],
      [blake2b_224], [keccak_256], [ripemd_160];
    - signature verification: [verify_ed25519],
      [verify_ecdsa_secp256k1], [verify_schnorr_secp256k1];
    - BLS12-381 (all 17 builtins, at compressed-bytes level):
      [bls_g1_add] / [bls_g1_neg] / [bls_g1_scalar_mul] /
      [bls_g1_equal] / [bls_g1_canonical] (compress and uncompress
      alike: decode, validate, re-emit canonical compressed form) /
      [bls_g1_hash_to_group], the [bls_g2_*] counterparts, and
      [bls_miller_loop] / [bls_mul_ml_result] / [bls_final_verify].

    The default provider ([native]) is exactly the historical native
    wiring — [Digestif] via [Cabol_common.Sha256], [Hacl_star]
    Ed25519, [Secp256k1_verify] (libsecp256k1 0.6.0 stubs), and
    [Bls12_381] (blst) — with zero overhead and zero behaviour change
    in native builds. The browser worker
    ([src/wasm/cabol_browser_worker.ml]) installs an override backed
    by the standalone [cabol_crypto.wasm] module (see
    [src/wasm/crypto_wasm]) at startup, before any request is handled.

    BLS points cross this interface as compressed encodings (G1 48
    bytes, G2 96 bytes, canonical and subgroup-validated) and
    [MlResult] values as opaque Fp12 encodings (576 bytes under the
    Wasm provider; the native provider's own encoding under [native]).
    An [MlResult] is only ever produced and consumed inside one
    evaluator run under one provider, so the encodings need not agree
    across providers — only observable results (compressed points,
    booleans) must, and do.

    Length/range pre-checks that pin the evaluator's [Step_fail]
    messages (Ed25519 32/64, ECDSA 33/32/64 plus r/s range and low-S,
    Schnorr 32/64, G1/G2 uncompress sizes, hash-to-group DST bound)
    stay in [Eval_reference]; provider functions assume them and
    report malformed encodings as an [bls_error]. *)

(** Verification outcome, mirroring [Secp256k1_verify.status]. *)
type verify_status =
  | Valid
  | Invalid
  | Invalid_pubkey
  | Invalid_signature

(** How a BLS operation failed. [Invalid_encoding] covers bad length
    (defensively), non-canonical/off-curve/wrong-subgroup encodings;
    [Zero_ml_result] is [bls_final_verify] on a zero [MlResult]. *)
type bls_error = Invalid_encoding | Library_failure | Zero_ml_result

type t = {
  sha2_256 : bytes -> bytes;
  sha3_256 : bytes -> bytes;
  blake2b_256 : bytes -> bytes;
  blake2b_224 : bytes -> bytes;
  keccak_256 : bytes -> bytes;
  ripemd_160 : bytes -> bytes;
  verify_ed25519 : pk:bytes -> msg:bytes -> signature:bytes -> bool;
  verify_ecdsa_secp256k1 : pk:bytes -> msg:bytes -> signature:bytes -> verify_status;
  verify_schnorr_secp256k1 : pk:bytes -> msg:bytes -> signature:bytes -> verify_status;
  bls_g1_add : bytes -> bytes -> (bytes, bls_error) result;
  bls_g1_neg : bytes -> (bytes, bls_error) result;
  bls_g1_scalar_mul : Z.t -> bytes -> (bytes, bls_error) result;
  bls_g1_equal : bytes -> bytes -> (bool, bls_error) result;
  bls_g1_canonical : bytes -> (bytes, bls_error) result;
  bls_g1_hash_to_group : bytes -> bytes -> (bytes, bls_error) result;
  bls_g2_add : bytes -> bytes -> (bytes, bls_error) result;
  bls_g2_neg : bytes -> (bytes, bls_error) result;
  bls_g2_scalar_mul : Z.t -> bytes -> (bytes, bls_error) result;
  bls_g2_equal : bytes -> bytes -> (bool, bls_error) result;
  bls_g2_canonical : bytes -> (bytes, bls_error) result;
  bls_g2_hash_to_group : bytes -> bytes -> (bytes, bls_error) result;
  bls_miller_loop : bytes -> bytes -> (bytes, bls_error) result;
  bls_mul_ml_result : bytes -> bytes -> (bytes, bls_error) result;
  bls_final_verify : bytes -> bytes -> (bool, bls_error) result;
}

(** The native provider: [Digestif] / [Hacl_std] Ed25519 /
    [Secp256k1_verify] / [Bls12_381] (blst). *)
val native : t

(** The currently installed provider ([native] until [install]). *)
val current : unit -> t

(** Install [t] as the current provider (browser startup installs the
    [cabol_crypto.wasm]-backed provider before serving requests). *)
val install : t -> unit

(** BLS12-381 scalar field order [r]. *)
val bls_r : Z.t

(** [scalar_to_be32 z] is [z mod r] as a 32-byte big-endian string,
    matching [Bls12_381.Fr.of_z]'s reduction (negative scalars wrap).
    The Wasm provider's scalar hooks take this encoding. *)
val scalar_to_be32 : Z.t -> bytes
