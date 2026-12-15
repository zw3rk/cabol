(** secp256k1 signature verification for the UPLC reference evaluator,
    backed by the established [libsecp256k1] C library (Bitcoin Core,
    nixpkgs 0.6.0) through thin stubs in [secp256k1_stubs.c]. All curve
    arithmetic is libsecp256k1's; no EC math is implemented in-tree.

    Callers enforce the UPLC builtins' length/range failure contract
    (see [Eval_reference]); these functions assume, and defensively
    re-check, the canonical lengths: ECDSA public key 33 bytes,
    message 32 bytes, signature 64 bytes; Schnorr (BIP-340) public
    key 32 bytes, signature 64 bytes, message arbitrary length. *)

type status =
  | Valid (** Signature verifies under the public key. *)
  | Invalid (** Well-formed inputs; the signature does not verify. *)
  | Invalid_pubkey (** The public key encoding does not parse. *)
  | Invalid_signature (** The signature encoding does not parse. *)

val ecdsa_verify : pk:bytes -> msg:bytes -> signature:bytes -> status
(** [verifyEcdsaSecp256k1Signature] (CIP-0049) via
    [secp256k1_ecdsa_verify]. *)

val schnorr_verify : pk:bytes -> msg:bytes -> signature:bytes -> status
(** [verifySchnorrSecp256k1Signature] (BIP-340) via
    [secp256k1_schnorrsig_verify] over the x-only public key. *)
