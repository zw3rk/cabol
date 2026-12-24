// Browser crypto-provider separation (v0.5.0 Lane C Part 2).
//
// Native builds link the real C libraries (blst, hacl-star,
// libsecp256k1, digestif.c, libsecp256k1 stubs in src/backend,
// secure_os stubs in src/common) and are 100% untouched by this file.
//
// The js_of_ocaml bundle cannot link C objects, so every C primitive
// reached from the linked libraries is provided here:
//
//   - Zarith is NOT stubbed here: it comes from zarith_stubs_js
//     (BigInt-backed runtime.js), passed to js_of_ocaml alongside
//     this file (see the dune rule in src/wasm/dune).
//   - caml_blit_string_to_bigstring is implemented for real below.
//   - Plutus V3/PV11 crypto executed by Eval_reference no longer goes
//     through the per-primitive C stubs below: Crypto_provider's
//     browser override (cabol_wasm_crypto_* hooks at the end of this
//     file) runs the standalone cabol_crypto.wasm module, so hashes,
//     Ed25519/ECDSA/Schnorr verification, and all 17 BLS12-381
//     builtins execute at full fidelity. The historical per-primitive
//     throws remain only for library-internal primitives the
//     evaluator's provider seam never calls (plus load-time no-ops).
//   - Every remaining primitive (HACL* P256/K256 internals, digestif
//     C beyond the evaluator's digests, libsecp256k1 stubs reached
//     outside Crypto_provider, ctypes/Integers) fails closed with a
//     structured Unsupported_in_browser error, which
//     Cabol_browser_core.dispatch maps to
//     {ok:false, error:{kind:"unsupported_in_browser", ...}}.
//
// The Provides table below was generated from js_of_ocaml's
// "Missing primitives" report for cabol_browser_worker.bc; regenerate
// it by running js_of_ocaml on the stripped-shebang bytecode without
// this file and re-listing the reported names (minus ml_z_*).

//Provides: caml_blit_string_to_bigstring
function caml_blit_string_to_bigstring(s, s_pos, ba, ba_pos, len) {
  var data = ba.data || ba;
  for (var i = 0; i < len; i++) {
    data[ba_pos + i] = s.charCodeAt(s_pos + i) & 0xff;
  }
  return 0;
}

//Provides: _10_EverCrypt_AutoConfig2_has_rdrand
function _10_EverCrypt_AutoConfig2_has_rdrand() { throw new Error("Unsupported_in_browser: _10_EverCrypt_AutoConfig2_has_rdrand"); }

//Provides: _10_Hacl_Blake2s_32_blake2s_finish
function _10_Hacl_Blake2s_32_blake2s_finish() { throw new Error("Unsupported_in_browser: _10_Hacl_Blake2s_32_blake2s_finish"); }

//Provides: _10_Hacl_Impl_Ed25519_PointEqual_point_equal
function _10_Hacl_Impl_Ed25519_PointEqual_point_equal() { throw new Error("Unsupported_in_browser: _10_Hacl_Impl_Ed25519_PointEqual_point_equal"); }

//Provides: _10_Hacl_K256_ECDSA_ecdsa_verify_hashed_msg
function _10_Hacl_K256_ECDSA_ecdsa_verify_hashed_msg() { throw new Error("Unsupported_in_browser: _10_Hacl_K256_ECDSA_ecdsa_verify_hashed_msg"); }

//Provides: _10_Hacl_P256_ecdsa_verif_without_hash
function _10_Hacl_P256_ecdsa_verif_without_hash() { throw new Error("Unsupported_in_browser: _10_Hacl_P256_ecdsa_verif_without_hash"); }

//Provides: _10_Hacl_SHA2_Scalar32_sha512_finish
function _10_Hacl_SHA2_Scalar32_sha512_finish() { throw new Error("Unsupported_in_browser: _10_Hacl_SHA2_Scalar32_sha512_finish"); }

//Provides: _10_Hacl_Streaming_Keccak_squeeze
function _10_Hacl_Streaming_Keccak_squeeze() { throw new Error("Unsupported_in_browser: _10_Hacl_Streaming_Keccak_squeeze"); }

//Provides: _11_EverCrypt_AutoConfig2_has_avx512
function _11_EverCrypt_AutoConfig2_has_avx512() { throw new Error("Unsupported_in_browser: _11_EverCrypt_AutoConfig2_has_avx512"); }

//Provides: _11_Hacl_Blake2s_32_blake2s_byte6
function _11_Hacl_Blake2s_32_blake2s_byte6() { throw new Error("Unsupported_in_browser: _11_Hacl_Blake2s_32_blake2s_byte6"); }

//Provides: _11_Hacl_Impl_Ed25519_PointNegate_point_negate
function _11_Hacl_Impl_Ed25519_PointNegate_point_negate() { throw new Error("Unsupported_in_browser: _11_Hacl_Impl_Ed25519_PointNegate_point_negate"); }

//Provides: _11_Hacl_K256_ECDSA_ecdsa_verify_sha256
function _11_Hacl_K256_ECDSA_ecdsa_verify_sha256() { throw new Error("Unsupported_in_browser: _11_Hacl_K256_ECDSA_ecdsa_verify_sha256"); }

//Provides: _11_Hacl_P256_validate_public_key
function _11_Hacl_P256_validate_public_key() { throw new Error("Unsupported_in_browser: _11_Hacl_P256_validate_public_key"); }

//Provides: _11_Hacl_SHA2_Scalar32_sha384_init
function _11_Hacl_SHA2_Scalar32_sha384_init() { throw new Error("Unsupported_in_browser: _11_Hacl_SHA2_Scalar32_sha384_init"); }

//Provides: _11_Hacl_Streaming_Keccak_block_len
function _11_Hacl_Streaming_Keccak_block_len() { throw new Error("Unsupported_in_browser: _11_Hacl_Streaming_Keccak_block_len"); }

//Provides: _12_EverCrypt_AutoConfig2_recall
function _12_EverCrypt_AutoConfig2_recall() { throw new Error("Unsupported_in_browser: _12_EverCrypt_AutoConfig2_recall"); }

//Provides: _12_Hacl_Blake2s_32_blake2s_malloc
function _12_Hacl_Blake2s_32_blake2s_malloc() { throw new Error("Unsupported_in_browser: _12_Hacl_Blake2s_32_blake2s_malloc"); }

//Provides: _12_Hacl_Impl_Ed25519_Ladder_point_mul
function _12_Hacl_Impl_Ed25519_Ladder_point_mul() { throw new Error("Unsupported_in_browser: _12_Hacl_Impl_Ed25519_Ladder_point_mul"); }

//Provides: _12_Hacl_K256_ECDSA_secp256k1_ecdsa_signature_normalize
function _12_Hacl_K256_ECDSA_secp256k1_ecdsa_signature_normalize() { throw new Error("Unsupported_in_browser: _12_Hacl_K256_ECDSA_secp256k1_ecdsa_signature_normalize"); }

//Provides: _12_Hacl_P256_validate_private_key
function _12_Hacl_P256_validate_private_key() { throw new Error("Unsupported_in_browser: _12_Hacl_P256_validate_private_key"); }

//Provides: _12_Hacl_SHA2_Scalar32_sha384_update_nblocks
function _12_Hacl_SHA2_Scalar32_sha384_update_nblocks() { throw new Error("Unsupported_in_browser: _12_Hacl_SHA2_Scalar32_sha384_update_nblocks"); }

//Provides: _12_Hacl_Streaming_Keccak_hash_len
function _12_Hacl_Streaming_Keccak_hash_len() { throw new Error("Unsupported_in_browser: _12_Hacl_Streaming_Keccak_hash_len"); }

//Provides: _13_EverCrypt_AutoConfig2_init
//Requires: _cabol_bls_init
function _13_EverCrypt_AutoConfig2_init() { return _cabol_bls_init("_13_EverCrypt_AutoConfig2_init", 0); } // AutoConfig2.ml: let () = init () at load; no-op during init, runtime HACL ops throw below

//Provides: _13_Hacl_Ed25519_secret_to_public
function _13_Hacl_Ed25519_secret_to_public() { throw new Error("Unsupported_in_browser: _13_Hacl_Ed25519_secret_to_public"); }

//Provides: _13_Hacl_K256_ECDSA_secp256k1_ecdsa_is_signature_normalized
function _13_Hacl_K256_ECDSA_secp256k1_ecdsa_is_signature_normalized() { throw new Error("Unsupported_in_browser: _13_Hacl_K256_ECDSA_secp256k1_ecdsa_is_signature_normalized"); }

//Provides: _13_Hacl_P256_uncompressed_to_raw
function _13_Hacl_P256_uncompressed_to_raw() { throw new Error("Unsupported_in_browser: _13_Hacl_P256_uncompressed_to_raw"); }

//Provides: _13_Hacl_SHA2_Scalar32_sha384_finish
function _13_Hacl_SHA2_Scalar32_sha384_finish() { throw new Error("Unsupported_in_browser: _13_Hacl_SHA2_Scalar32_sha384_finish"); }

//Provides: _13_Hacl_Streaming_Keccak_is_shake
function _13_Hacl_Streaming_Keccak_is_shake() { throw new Error("Unsupported_in_browser: _13_Hacl_Streaming_Keccak_is_shake"); }

//Provides: _14_EverCrypt_AutoConfig2_disable_avx2
function _14_EverCrypt_AutoConfig2_disable_avx2() { throw new Error("Unsupported_in_browser: _14_EverCrypt_AutoConfig2_disable_avx2"); }

//Provides: _14_Hacl_Ed25519_expand_keys
function _14_Hacl_Ed25519_expand_keys() { throw new Error("Unsupported_in_browser: _14_Hacl_Ed25519_expand_keys"); }

//Provides: _14_Hacl_K256_ECDSA_secp256k1_ecdsa_sign_hashed_msg
function _14_Hacl_K256_ECDSA_secp256k1_ecdsa_sign_hashed_msg() { throw new Error("Unsupported_in_browser: _14_Hacl_K256_ECDSA_secp256k1_ecdsa_sign_hashed_msg"); }

//Provides: _14_Hacl_P256_compressed_to_raw
function _14_Hacl_P256_compressed_to_raw() { throw new Error("Unsupported_in_browser: _14_Hacl_P256_compressed_to_raw"); }

//Provides: _14_Hacl_SHA3_shake128_hacl
function _14_Hacl_SHA3_shake128_hacl() { throw new Error("Unsupported_in_browser: _14_Hacl_SHA3_shake128_hacl"); }

//Provides: _14_Hacl_Streaming_SHA2_create_in_256
function _14_Hacl_Streaming_SHA2_create_in_256() { throw new Error("Unsupported_in_browser: _14_Hacl_Streaming_SHA2_create_in_256"); }

//Provides: _15_EverCrypt_AutoConfig2_disable_avx
function _15_EverCrypt_AutoConfig2_disable_avx() { throw new Error("Unsupported_in_browser: _15_EverCrypt_AutoConfig2_disable_avx"); }

//Provides: _15_Hacl_Ed25519_sign_expanded
function _15_Hacl_Ed25519_sign_expanded() { throw new Error("Unsupported_in_browser: _15_Hacl_Ed25519_sign_expanded"); }

//Provides: _15_Hacl_K256_ECDSA_secp256k1_ecdsa_sign_sha256
function _15_Hacl_K256_ECDSA_secp256k1_ecdsa_sign_sha256() { throw new Error("Unsupported_in_browser: _15_Hacl_K256_ECDSA_secp256k1_ecdsa_sign_sha256"); }

//Provides: _15_Hacl_P256_raw_to_uncompressed
function _15_Hacl_P256_raw_to_uncompressed() { throw new Error("Unsupported_in_browser: _15_Hacl_P256_raw_to_uncompressed"); }

//Provides: _15_Hacl_SHA3_shake256_hacl
function _15_Hacl_SHA3_shake256_hacl() { throw new Error("Unsupported_in_browser: _15_Hacl_SHA3_shake256_hacl"); }

//Provides: _15_Hacl_Streaming_SHA2_copy_256
function _15_Hacl_Streaming_SHA2_copy_256() { throw new Error("Unsupported_in_browser: _15_Hacl_Streaming_SHA2_copy_256"); }

//Provides: _16_EverCrypt_AutoConfig2_disable_bmi2
function _16_EverCrypt_AutoConfig2_disable_bmi2() { throw new Error("Unsupported_in_browser: _16_EverCrypt_AutoConfig2_disable_bmi2"); }

//Provides: _16_Hacl_Ed25519_sign
function _16_Hacl_Ed25519_sign() { throw new Error("Unsupported_in_browser: _16_Hacl_Ed25519_sign"); }

//Provides: _16_Hacl_K256_ECDSA_secp256k1_ecdsa_verify_hashed_msg
function _16_Hacl_K256_ECDSA_secp256k1_ecdsa_verify_hashed_msg() { throw new Error("Unsupported_in_browser: _16_Hacl_K256_ECDSA_secp256k1_ecdsa_verify_hashed_msg"); }

//Provides: _16_Hacl_P256_raw_to_compressed
function _16_Hacl_P256_raw_to_compressed() { throw new Error("Unsupported_in_browser: _16_Hacl_P256_raw_to_compressed"); }

//Provides: _16_Hacl_SHA3_sha3_224
function _16_Hacl_SHA3_sha3_224() { throw new Error("Unsupported_in_browser: _16_Hacl_SHA3_sha3_224"); }

//Provides: _16_Hacl_Streaming_SHA2_init_256
function _16_Hacl_Streaming_SHA2_init_256() { throw new Error("Unsupported_in_browser: _16_Hacl_Streaming_SHA2_init_256"); }

//Provides: _17_EverCrypt_AutoConfig2_disable_adx
function _17_EverCrypt_AutoConfig2_disable_adx() { throw new Error("Unsupported_in_browser: _17_EverCrypt_AutoConfig2_disable_adx"); }

//Provides: _17_Hacl_Ed25519_verify
function _17_Hacl_Ed25519_verify() { throw new Error("Unsupported_in_browser: _17_Hacl_Ed25519_verify"); }

//Provides: _17_Hacl_K256_ECDSA_secp256k1_ecdsa_verify_sha256
function _17_Hacl_K256_ECDSA_secp256k1_ecdsa_verify_sha256() { throw new Error("Unsupported_in_browser: _17_Hacl_K256_ECDSA_secp256k1_ecdsa_verify_sha256"); }

//Provides: _17_Hacl_P256_dh_initiator
function _17_Hacl_P256_dh_initiator() { throw new Error("Unsupported_in_browser: _17_Hacl_P256_dh_initiator"); }

//Provides: _17_Hacl_SHA3_sha3_256
function _17_Hacl_SHA3_sha3_256() { throw new Error("Unsupported_in_browser: _17_Hacl_SHA3_sha3_256"); }

//Provides: _17_Hacl_Streaming_SHA2_update_256
function _17_Hacl_Streaming_SHA2_update_256() { throw new Error("Unsupported_in_browser: _17_Hacl_Streaming_SHA2_update_256"); }

//Provides: _18_EverCrypt_AutoConfig2_disable_shaext
function _18_EverCrypt_AutoConfig2_disable_shaext() { throw new Error("Unsupported_in_browser: _18_EverCrypt_AutoConfig2_disable_shaext"); }

//Provides: _18_Hacl_K256_ECDSA_public_key_uncompressed_to_raw
function _18_Hacl_K256_ECDSA_public_key_uncompressed_to_raw() { throw new Error("Unsupported_in_browser: _18_Hacl_K256_ECDSA_public_key_uncompressed_to_raw"); }

//Provides: _18_Hacl_P256_dh_responder
function _18_Hacl_P256_dh_responder() { throw new Error("Unsupported_in_browser: _18_Hacl_P256_dh_responder"); }

//Provides: _18_Hacl_SHA3_sha3_384
function _18_Hacl_SHA3_sha3_384() { throw new Error("Unsupported_in_browser: _18_Hacl_SHA3_sha3_384"); }

//Provides: _18_Hacl_Streaming_SHA2_finish_256
function _18_Hacl_Streaming_SHA2_finish_256() { throw new Error("Unsupported_in_browser: _18_Hacl_Streaming_SHA2_finish_256"); }

//Provides: _19_EverCrypt_AutoConfig2_disable_aesni
function _19_EverCrypt_AutoConfig2_disable_aesni() { throw new Error("Unsupported_in_browser: _19_EverCrypt_AutoConfig2_disable_aesni"); }

//Provides: _19_Hacl_K256_ECDSA_public_key_uncompressed_from_raw
function _19_Hacl_K256_ECDSA_public_key_uncompressed_from_raw() { throw new Error("Unsupported_in_browser: _19_Hacl_K256_ECDSA_public_key_uncompressed_from_raw"); }

//Provides: _19_Hacl_SHA3_sha3_512
function _19_Hacl_SHA3_sha3_512() { throw new Error("Unsupported_in_browser: _19_Hacl_SHA3_sha3_512"); }

//Provides: _19_Hacl_Streaming_SHA2_free_256
function _19_Hacl_Streaming_SHA2_free_256() { throw new Error("Unsupported_in_browser: _19_Hacl_Streaming_SHA2_free_256"); }

//Provides: _1_EverCrypt_AutoConfig2_has_shaext
function _1_EverCrypt_AutoConfig2_has_shaext() { throw new Error("Unsupported_in_browser: _1_EverCrypt_AutoConfig2_has_shaext"); }

//Provides: _1_Hacl_Bignum25519_reduce_513
function _1_Hacl_Bignum25519_reduce_513() { throw new Error("Unsupported_in_browser: _1_Hacl_Bignum25519_reduce_513"); }

//Provides: _1_Hacl_Blake2b_32_blake2b_init
function _1_Hacl_Blake2b_32_blake2b_init() { throw new Error("Unsupported_in_browser: _1_Hacl_Blake2b_32_blake2b_init"); }

//Provides: _1_Hacl_Hash_SHA3_update_multi_sha3
function _1_Hacl_Hash_SHA3_update_multi_sha3() { throw new Error("Unsupported_in_browser: _1_Hacl_Hash_SHA3_update_multi_sha3"); }

//Provides: _1_Hacl_Impl_K256_Point_make_point_at_inf
function _1_Hacl_Impl_K256_Point_make_point_at_inf() { throw new Error("Unsupported_in_browser: _1_Hacl_Impl_K256_Point_make_point_at_inf"); }

//Provides: _1_Hacl_Impl_P256_DH_ecp256dh_i
function _1_Hacl_Impl_P256_DH_ecp256dh_i() { throw new Error("Unsupported_in_browser: _1_Hacl_Impl_P256_DH_ecp256dh_i"); }

//Provides: _1_Hacl_SHA2_Scalar32_sha256_init
function _1_Hacl_SHA2_Scalar32_sha256_init() { throw new Error("Unsupported_in_browser: _1_Hacl_SHA2_Scalar32_sha256_init"); }

//Provides: _20_EverCrypt_AutoConfig2_disable_pclmulqdq
function _20_EverCrypt_AutoConfig2_disable_pclmulqdq() { throw new Error("Unsupported_in_browser: _20_EverCrypt_AutoConfig2_disable_pclmulqdq"); }

//Provides: _20_Hacl_Impl_SHA3_state_permute
function _20_Hacl_Impl_SHA3_state_permute() { throw new Error("Unsupported_in_browser: _20_Hacl_Impl_SHA3_state_permute"); }

//Provides: _20_Hacl_K256_ECDSA_public_key_compressed_to_raw
function _20_Hacl_K256_ECDSA_public_key_compressed_to_raw() { throw new Error("Unsupported_in_browser: _20_Hacl_K256_ECDSA_public_key_compressed_to_raw"); }

//Provides: _20_Hacl_Streaming_SHA2_hash_256
function _20_Hacl_Streaming_SHA2_hash_256() { throw new Error("Unsupported_in_browser: _20_Hacl_Streaming_SHA2_hash_256"); }

//Provides: _21_EverCrypt_AutoConfig2_disable_sse
function _21_EverCrypt_AutoConfig2_disable_sse() { throw new Error("Unsupported_in_browser: _21_EverCrypt_AutoConfig2_disable_sse"); }

//Provides: _21_Hacl_Impl_SHA3_loadState
function _21_Hacl_Impl_SHA3_loadState() { throw new Error("Unsupported_in_browser: _21_Hacl_Impl_SHA3_loadState"); }

//Provides: _21_Hacl_K256_ECDSA_public_key_compressed_from_raw
function _21_Hacl_K256_ECDSA_public_key_compressed_from_raw() { throw new Error("Unsupported_in_browser: _21_Hacl_K256_ECDSA_public_key_compressed_from_raw"); }

//Provides: _21_Hacl_Streaming_SHA2_create_in_224
function _21_Hacl_Streaming_SHA2_create_in_224() { throw new Error("Unsupported_in_browser: _21_Hacl_Streaming_SHA2_create_in_224"); }

//Provides: _22_EverCrypt_AutoConfig2_disable_movbe
function _22_EverCrypt_AutoConfig2_disable_movbe() { throw new Error("Unsupported_in_browser: _22_EverCrypt_AutoConfig2_disable_movbe"); }

//Provides: _22_Hacl_Impl_SHA3_absorb_inner
function _22_Hacl_Impl_SHA3_absorb_inner() { throw new Error("Unsupported_in_browser: _22_Hacl_Impl_SHA3_absorb_inner"); }

//Provides: _22_Hacl_K256_ECDSA_is_public_key_valid
function _22_Hacl_K256_ECDSA_is_public_key_valid() { throw new Error("Unsupported_in_browser: _22_Hacl_K256_ECDSA_is_public_key_valid"); }

//Provides: _22_Hacl_Streaming_SHA2_init_224
function _22_Hacl_Streaming_SHA2_init_224() { throw new Error("Unsupported_in_browser: _22_Hacl_Streaming_SHA2_init_224"); }

//Provides: _23_EverCrypt_AutoConfig2_disable_rdrand
function _23_EverCrypt_AutoConfig2_disable_rdrand() { throw new Error("Unsupported_in_browser: _23_EverCrypt_AutoConfig2_disable_rdrand"); }

//Provides: _23_Hacl_Impl_SHA3_squeeze
function _23_Hacl_Impl_SHA3_squeeze() { throw new Error("Unsupported_in_browser: _23_Hacl_Impl_SHA3_squeeze"); }

//Provides: _23_Hacl_K256_ECDSA_is_private_key_valid
function _23_Hacl_K256_ECDSA_is_private_key_valid() { throw new Error("Unsupported_in_browser: _23_Hacl_K256_ECDSA_is_private_key_valid"); }

//Provides: _23_Hacl_Streaming_SHA2_update_224
function _23_Hacl_Streaming_SHA2_update_224() { throw new Error("Unsupported_in_browser: _23_Hacl_Streaming_SHA2_update_224"); }

//Provides: _24_EverCrypt_AutoConfig2_disable_avx512
function _24_EverCrypt_AutoConfig2_disable_avx512() { throw new Error("Unsupported_in_browser: _24_EverCrypt_AutoConfig2_disable_avx512"); }

//Provides: _24_Hacl_Impl_SHA3_keccak_byte7
function _24_Hacl_Impl_SHA3_keccak_byte7() { throw new Error("Unsupported_in_browser: _24_Hacl_Impl_SHA3_keccak_byte7"); }

//Provides: _24_Hacl_K256_ECDSA_secret_to_public
function _24_Hacl_K256_ECDSA_secret_to_public() { throw new Error("Unsupported_in_browser: _24_Hacl_K256_ECDSA_secret_to_public"); }

//Provides: _24_Hacl_Streaming_SHA2_finish_224
function _24_Hacl_Streaming_SHA2_finish_224() { throw new Error("Unsupported_in_browser: _24_Hacl_Streaming_SHA2_finish_224"); }

//Provides: _25_EverCrypt_AutoConfig2_has_vec128
function _25_EverCrypt_AutoConfig2_has_vec128() { throw new Error("Unsupported_in_browser: _25_EverCrypt_AutoConfig2_has_vec128"); }

//Provides: _25_Hacl_K256_ECDSA_ecdh
function _25_Hacl_K256_ECDSA_ecdh() { throw new Error("Unsupported_in_browser: _25_Hacl_K256_ECDSA_ecdh"); }

//Provides: _25_Hacl_Streaming_SHA2_free_224
function _25_Hacl_Streaming_SHA2_free_224() { throw new Error("Unsupported_in_browser: _25_Hacl_Streaming_SHA2_free_224"); }

//Provides: _26_EverCrypt_AutoConfig2_has_vec256
function _26_EverCrypt_AutoConfig2_has_vec256() { throw new Error("Unsupported_in_browser: _26_EverCrypt_AutoConfig2_has_vec256"); }

//Provides: _26_Hacl_Streaming_SHA2_hash_224
function _26_Hacl_Streaming_SHA2_hash_224() { throw new Error("Unsupported_in_browser: _26_Hacl_Streaming_SHA2_hash_224"); }

//Provides: _27_Hacl_Streaming_SHA2_create_in_512
function _27_Hacl_Streaming_SHA2_create_in_512() { throw new Error("Unsupported_in_browser: _27_Hacl_Streaming_SHA2_create_in_512"); }

//Provides: _28_Hacl_Streaming_SHA2_copy_512
function _28_Hacl_Streaming_SHA2_copy_512() { throw new Error("Unsupported_in_browser: _28_Hacl_Streaming_SHA2_copy_512"); }

//Provides: _29_Hacl_Streaming_SHA2_init_512
function _29_Hacl_Streaming_SHA2_init_512() { throw new Error("Unsupported_in_browser: _29_Hacl_Streaming_SHA2_init_512"); }

//Provides: _2_EverCrypt_AutoConfig2_has_aesni
function _2_EverCrypt_AutoConfig2_has_aesni() { throw new Error("Unsupported_in_browser: _2_EverCrypt_AutoConfig2_has_aesni"); }

//Provides: _2_Hacl_Bignum25519_inverse
function _2_Hacl_Bignum25519_inverse() { throw new Error("Unsupported_in_browser: _2_Hacl_Bignum25519_inverse"); }

//Provides: _2_Hacl_Blake2b_32_blake2b_update_key
function _2_Hacl_Blake2b_32_blake2b_update_key() { throw new Error("Unsupported_in_browser: _2_Hacl_Blake2b_32_blake2b_update_key"); }

//Provides: _2_Hacl_Hash_SHA3_update_last_sha3
function _2_Hacl_Hash_SHA3_update_last_sha3() { throw new Error("Unsupported_in_browser: _2_Hacl_Hash_SHA3_update_last_sha3"); }

//Provides: _2_Hacl_Impl_K256_Point_point_negate
function _2_Hacl_Impl_K256_Point_point_negate() { throw new Error("Unsupported_in_browser: _2_Hacl_Impl_K256_Point_point_negate"); }

//Provides: _2_Hacl_Impl_P256_DH_ecp256dh_r
function _2_Hacl_Impl_P256_DH_ecp256dh_r() { throw new Error("Unsupported_in_browser: _2_Hacl_Impl_P256_DH_ecp256dh_r"); }

//Provides: _2_Hacl_SHA2_Scalar32_sha256_update_nblocks
function _2_Hacl_SHA2_Scalar32_sha256_update_nblocks() { throw new Error("Unsupported_in_browser: _2_Hacl_SHA2_Scalar32_sha256_update_nblocks"); }

//Provides: _30_Hacl_Streaming_SHA2_update_512
function _30_Hacl_Streaming_SHA2_update_512() { throw new Error("Unsupported_in_browser: _30_Hacl_Streaming_SHA2_update_512"); }

//Provides: _31_Hacl_Streaming_SHA2_finish_512
function _31_Hacl_Streaming_SHA2_finish_512() { throw new Error("Unsupported_in_browser: _31_Hacl_Streaming_SHA2_finish_512"); }

//Provides: _32_Hacl_Streaming_SHA2_free_512
function _32_Hacl_Streaming_SHA2_free_512() { throw new Error("Unsupported_in_browser: _32_Hacl_Streaming_SHA2_free_512"); }

//Provides: _33_Hacl_Streaming_SHA2_hash_512
function _33_Hacl_Streaming_SHA2_hash_512() { throw new Error("Unsupported_in_browser: _33_Hacl_Streaming_SHA2_hash_512"); }

//Provides: _34_Hacl_Streaming_SHA2_create_in_384
function _34_Hacl_Streaming_SHA2_create_in_384() { throw new Error("Unsupported_in_browser: _34_Hacl_Streaming_SHA2_create_in_384"); }

//Provides: _35_Hacl_Streaming_SHA2_init_384
function _35_Hacl_Streaming_SHA2_init_384() { throw new Error("Unsupported_in_browser: _35_Hacl_Streaming_SHA2_init_384"); }

//Provides: _36_Hacl_Streaming_SHA2_update_384
function _36_Hacl_Streaming_SHA2_update_384() { throw new Error("Unsupported_in_browser: _36_Hacl_Streaming_SHA2_update_384"); }

//Provides: _37_Hacl_Streaming_SHA2_finish_384
function _37_Hacl_Streaming_SHA2_finish_384() { throw new Error("Unsupported_in_browser: _37_Hacl_Streaming_SHA2_finish_384"); }

//Provides: _38_Hacl_Streaming_SHA2_free_384
function _38_Hacl_Streaming_SHA2_free_384() { throw new Error("Unsupported_in_browser: _38_Hacl_Streaming_SHA2_free_384"); }

//Provides: _39_Hacl_Streaming_SHA2_hash_384
function _39_Hacl_Streaming_SHA2_hash_384() { throw new Error("Unsupported_in_browser: _39_Hacl_Streaming_SHA2_hash_384"); }

//Provides: _3_EverCrypt_AutoConfig2_has_pclmulqdq
function _3_EverCrypt_AutoConfig2_has_pclmulqdq() { throw new Error("Unsupported_in_browser: _3_EverCrypt_AutoConfig2_has_pclmulqdq"); }

//Provides: _3_Hacl_Bignum25519_load_51
function _3_Hacl_Bignum25519_load_51() { throw new Error("Unsupported_in_browser: _3_Hacl_Bignum25519_load_51"); }

//Provides: _3_Hacl_Blake2b_32_blake2b_finish
function _3_Hacl_Blake2b_32_blake2b_finish() { throw new Error("Unsupported_in_browser: _3_Hacl_Blake2b_32_blake2b_finish"); }

//Provides: _3_Hacl_Impl_K256_Point_point_store
function _3_Hacl_Impl_K256_Point_point_store() { throw new Error("Unsupported_in_browser: _3_Hacl_Impl_K256_Point_point_store"); }

//Provides: _3_Hacl_P256_ecdsa_sign_p256_sha2
function _3_Hacl_P256_ecdsa_sign_p256_sha2() { throw new Error("Unsupported_in_browser: _3_Hacl_P256_ecdsa_sign_p256_sha2"); }

//Provides: _3_Hacl_SHA2_Scalar32_sha256_update_last
function _3_Hacl_SHA2_Scalar32_sha256_update_last() { throw new Error("Unsupported_in_browser: _3_Hacl_SHA2_Scalar32_sha256_update_last"); }

//Provides: _3_Hacl_Streaming_Keccak_get_alg
function _3_Hacl_Streaming_Keccak_get_alg() { throw new Error("Unsupported_in_browser: _3_Hacl_Streaming_Keccak_get_alg"); }

//Provides: _4_EverCrypt_AutoConfig2_has_avx2
function _4_EverCrypt_AutoConfig2_has_avx2() { throw new Error("Unsupported_in_browser: _4_EverCrypt_AutoConfig2_has_avx2"); }

//Provides: _4_Hacl_Bignum25519_store_51
function _4_Hacl_Bignum25519_store_51() { throw new Error("Unsupported_in_browser: _4_Hacl_Bignum25519_store_51"); }

//Provides: _4_Hacl_Blake2b_32_blake2b_byte6
function _4_Hacl_Blake2b_32_blake2b_byte6() { throw new Error("Unsupported_in_browser: _4_Hacl_Blake2b_32_blake2b_byte6"); }

//Provides: _4_Hacl_Impl_K256_Point_aff_point_load_vartime
function _4_Hacl_Impl_K256_Point_aff_point_load_vartime() { throw new Error("Unsupported_in_browser: _4_Hacl_Impl_K256_Point_aff_point_load_vartime"); }

//Provides: _4_Hacl_P256_ecdsa_sign_p256_sha384
function _4_Hacl_P256_ecdsa_sign_p256_sha384() { throw new Error("Unsupported_in_browser: _4_Hacl_P256_ecdsa_sign_p256_sha384"); }

//Provides: _4_Hacl_SHA2_Scalar32_sha256_finish
function _4_Hacl_SHA2_Scalar32_sha256_finish() { throw new Error("Unsupported_in_browser: _4_Hacl_SHA2_Scalar32_sha256_finish"); }

//Provides: _4_Hacl_Streaming_Keccak_malloc
function _4_Hacl_Streaming_Keccak_malloc() { throw new Error("Unsupported_in_browser: _4_Hacl_Streaming_Keccak_malloc"); }

//Provides: _5_EverCrypt_AutoConfig2_has_avx
function _5_EverCrypt_AutoConfig2_has_avx() { throw new Error("Unsupported_in_browser: _5_EverCrypt_AutoConfig2_has_avx"); }

//Provides: _5_Hacl_Blake2b_32_blake2b_malloc
function _5_Hacl_Blake2b_32_blake2b_malloc() { throw new Error("Unsupported_in_browser: _5_Hacl_Blake2b_32_blake2b_malloc"); }

//Provides: _5_Hacl_Impl_Ed25519_PointDouble_point_double
function _5_Hacl_Impl_Ed25519_PointDouble_point_double() { throw new Error("Unsupported_in_browser: _5_Hacl_Impl_Ed25519_PointDouble_point_double"); }

//Provides: _5_Hacl_Impl_K256_PointDouble_point_double
function _5_Hacl_Impl_K256_PointDouble_point_double() { throw new Error("Unsupported_in_browser: _5_Hacl_Impl_K256_PointDouble_point_double"); }

//Provides: _5_Hacl_P256_ecdsa_sign_p256_sha512
function _5_Hacl_P256_ecdsa_sign_p256_sha512() { throw new Error("Unsupported_in_browser: _5_Hacl_P256_ecdsa_sign_p256_sha512"); }

//Provides: _5_Hacl_SHA2_Scalar32_sha224_init
function _5_Hacl_SHA2_Scalar32_sha224_init() { throw new Error("Unsupported_in_browser: _5_Hacl_SHA2_Scalar32_sha224_init"); }

//Provides: _5_Hacl_Streaming_Keccak_free
function _5_Hacl_Streaming_Keccak_free() { throw new Error("Unsupported_in_browser: _5_Hacl_Streaming_Keccak_free"); }

//Provides: _6_EverCrypt_AutoConfig2_has_bmi2
function _6_EverCrypt_AutoConfig2_has_bmi2() { throw new Error("Unsupported_in_browser: _6_EverCrypt_AutoConfig2_has_bmi2"); }

//Provides: _6_Hacl_Blake2s_32_blake2s_init
function _6_Hacl_Blake2s_32_blake2s_init() { throw new Error("Unsupported_in_browser: _6_Hacl_Blake2s_32_blake2s_init"); }

//Provides: _6_Hacl_Impl_Ed25519_PointAdd_point_add
function _6_Hacl_Impl_Ed25519_PointAdd_point_add() { throw new Error("Unsupported_in_browser: _6_Hacl_Impl_Ed25519_PointAdd_point_add"); }

//Provides: _6_Hacl_Impl_K256_PointAdd_point_add
function _6_Hacl_Impl_K256_PointAdd_point_add() { throw new Error("Unsupported_in_browser: _6_Hacl_Impl_K256_PointAdd_point_add"); }

//Provides: _6_Hacl_P256_ecdsa_sign_p256_without_hash
function _6_Hacl_P256_ecdsa_sign_p256_without_hash() { throw new Error("Unsupported_in_browser: _6_Hacl_P256_ecdsa_sign_p256_without_hash"); }

//Provides: _6_Hacl_SHA2_Scalar32_sha224_update_last
function _6_Hacl_SHA2_Scalar32_sha224_update_last() { throw new Error("Unsupported_in_browser: _6_Hacl_SHA2_Scalar32_sha224_update_last"); }

//Provides: _6_Hacl_Streaming_Keccak_copy
function _6_Hacl_Streaming_Keccak_copy() { throw new Error("Unsupported_in_browser: _6_Hacl_Streaming_Keccak_copy"); }

//Provides: _7_EverCrypt_AutoConfig2_has_adx
function _7_EverCrypt_AutoConfig2_has_adx() { throw new Error("Unsupported_in_browser: _7_EverCrypt_AutoConfig2_has_adx"); }

//Provides: _7_Hacl_Blake2s_32_blake2s_update_key
function _7_Hacl_Blake2s_32_blake2s_update_key() { throw new Error("Unsupported_in_browser: _7_Hacl_Blake2s_32_blake2s_update_key"); }

//Provides: _7_Hacl_Impl_Ed25519_PointConstants_make_point_inf
function _7_Hacl_Impl_Ed25519_PointConstants_make_point_inf() { throw new Error("Unsupported_in_browser: _7_Hacl_Impl_Ed25519_PointConstants_make_point_inf"); }

//Provides: _7_Hacl_Impl_K256_PointMul_point_mul
function _7_Hacl_Impl_K256_PointMul_point_mul() { throw new Error("Unsupported_in_browser: _7_Hacl_Impl_K256_PointMul_point_mul"); }

//Provides: _7_Hacl_P256_ecdsa_verif_p256_sha2
function _7_Hacl_P256_ecdsa_verif_p256_sha2() { throw new Error("Unsupported_in_browser: _7_Hacl_P256_ecdsa_verif_p256_sha2"); }

//Provides: _7_Hacl_SHA2_Scalar32_sha224_finish
function _7_Hacl_SHA2_Scalar32_sha224_finish() { throw new Error("Unsupported_in_browser: _7_Hacl_SHA2_Scalar32_sha224_finish"); }

//Provides: _7_Hacl_Streaming_Keccak_reset
function _7_Hacl_Streaming_Keccak_reset() { throw new Error("Unsupported_in_browser: _7_Hacl_Streaming_Keccak_reset"); }

//Provides: _8_EverCrypt_AutoConfig2_has_sse
function _8_EverCrypt_AutoConfig2_has_sse() { throw new Error("Unsupported_in_browser: _8_EverCrypt_AutoConfig2_has_sse"); }

//Provides: _8_Hacl_Blake2s_32_blake2s_update_multi_byte6
function _8_Hacl_Blake2s_32_blake2s_update_multi_byte6() { throw new Error("Unsupported_in_browser: _8_Hacl_Blake2s_32_blake2s_update_multi_byte6"); }

//Provides: _8_Hacl_Impl_Ed25519_PointDecompress_point_decompress
function _8_Hacl_Impl_Ed25519_PointDecompress_point_decompress() { throw new Error("Unsupported_in_browser: _8_Hacl_Impl_Ed25519_PointDecompress_point_decompress"); }

//Provides: _8_Hacl_K256_ECDSA_ecdsa_sign_hashed_msg
function _8_Hacl_K256_ECDSA_ecdsa_sign_hashed_msg() { throw new Error("Unsupported_in_browser: _8_Hacl_K256_ECDSA_ecdsa_sign_hashed_msg"); }

//Provides: _8_Hacl_P256_ecdsa_verif_p256_sha384
function _8_Hacl_P256_ecdsa_verif_p256_sha384() { throw new Error("Unsupported_in_browser: _8_Hacl_P256_ecdsa_verif_p256_sha384"); }

//Provides: _8_Hacl_SHA2_Scalar32_sha512_init
function _8_Hacl_SHA2_Scalar32_sha512_init() { throw new Error("Unsupported_in_browser: _8_Hacl_SHA2_Scalar32_sha512_init"); }

//Provides: _8_Hacl_Streaming_Keccak_update
function _8_Hacl_Streaming_Keccak_update() { throw new Error("Unsupported_in_browser: _8_Hacl_Streaming_Keccak_update"); }

//Provides: _9_EverCrypt_AutoConfig2_has_movbe
function _9_EverCrypt_AutoConfig2_has_movbe() { throw new Error("Unsupported_in_browser: _9_EverCrypt_AutoConfig2_has_movbe"); }

//Provides: _9_Hacl_Blake2s_32_blake2s_update_last_byte6
function _9_Hacl_Blake2s_32_blake2s_update_last_byte6() { throw new Error("Unsupported_in_browser: _9_Hacl_Blake2s_32_blake2s_update_last_byte6"); }

//Provides: _9_Hacl_Impl_Ed25519_PointCompress_point_compress
function _9_Hacl_Impl_Ed25519_PointCompress_point_compress() { throw new Error("Unsupported_in_browser: _9_Hacl_Impl_Ed25519_PointCompress_point_compress"); }

//Provides: _9_Hacl_K256_ECDSA_ecdsa_sign_sha256
function _9_Hacl_K256_ECDSA_ecdsa_sign_sha256() { throw new Error("Unsupported_in_browser: _9_Hacl_K256_ECDSA_ecdsa_sign_sha256"); }

//Provides: _9_Hacl_P256_ecdsa_verif_p256_sha512
function _9_Hacl_P256_ecdsa_verif_p256_sha512() { throw new Error("Unsupported_in_browser: _9_Hacl_P256_ecdsa_verif_p256_sha512"); }

//Provides: _9_Hacl_SHA2_Scalar32_sha512_update_nblocks
function _9_Hacl_SHA2_Scalar32_sha512_update_nblocks() { throw new Error("Unsupported_in_browser: _9_Hacl_SHA2_Scalar32_sha512_update_nblocks"); }

//Provides: _9_Hacl_Streaming_Keccak_finish
function _9_Hacl_Streaming_Keccak_finish() { throw new Error("Unsupported_in_browser: _9_Hacl_Streaming_Keccak_finish"); }

// The allocate_*_stubs below are NOT operations: bls12-381's module
// initializers call them at load time to create its zero/one/generator
// constants (mirroring upstream blst_bindings_stubs.js, which returns a
// fresh Blst_fp/Fp2/Fp12/P1/P2 buffer object). Returning a dummy buffer
// lets those constants exist; every actual BLS12-381 operation stub
// further down still throws Unsupported_in_browser, so no BLS value
// built from them can ever be used to produce a result in the browser.
//Provides: _cabol_bls_buffer
function _cabol_bls_buffer() { return { v: new globalThis.Uint8Array(0) }; }

//Provides: _cabol_bls_init
function _cabol_bls_init(name, init_value) {
  if (typeof globalThis.CabolWasmEngine === "undefined") return init_value;
  throw new Error("Unsupported_in_browser: " + name);
}

//Provides: allocate_fp12_stubs
//Requires: _cabol_bls_buffer
function allocate_fp12_stubs() { return _cabol_bls_buffer(); }

//Provides: allocate_fp2_stubs
//Requires: _cabol_bls_buffer
function allocate_fp2_stubs() { return _cabol_bls_buffer(); }

//Provides: allocate_fp_stubs
//Requires: _cabol_bls_buffer
function allocate_fp_stubs() { return _cabol_bls_buffer(); }

//Provides: allocate_p1_affine_stubs
//Requires: _cabol_bls_buffer
function allocate_p1_affine_stubs() { return _cabol_bls_buffer(); }

//Provides: allocate_p1_stubs
//Requires: _cabol_bls_buffer
function allocate_p1_stubs() { return _cabol_bls_buffer(); }

//Provides: allocate_p2_affine_stubs
//Requires: _cabol_bls_buffer
function allocate_p2_affine_stubs() { return _cabol_bls_buffer(); }

//Provides: allocate_p2_stubs
//Requires: _cabol_bls_buffer
function allocate_p2_stubs() { return _cabol_bls_buffer(); }

//Provides: caml_blst_final_exponentiation_stubs
//Requires: _cabol_bls_init
function caml_blst_final_exponentiation_stubs() { return _cabol_bls_init("caml_blst_final_exponentiation_stubs", 0); } // init-only: Bls12_381 load-time constants; runtime BLS operations throw Unsupported_in_browser

//Provides: caml_blst_fp12_in_group_stubs
//Requires: _cabol_bls_init
function caml_blst_fp12_in_group_stubs() { return _cabol_bls_init("caml_blst_fp12_in_group_stubs", 1); } // init-only: Bls12_381 load-time constants; runtime BLS operations throw Unsupported_in_browser

//Provides: caml_blst_fp12_is_equal_stubs
//Requires: _cabol_bls_init
function caml_blst_fp12_is_equal_stubs() { return _cabol_bls_init("caml_blst_fp12_is_equal_stubs", 0); } // init-only: Bls12_381 load-time constants; runtime BLS operations throw Unsupported_in_browser

//Provides: caml_blst_fp12_mul_stubs
//Requires: _cabol_bls_init
function caml_blst_fp12_mul_stubs() { return _cabol_bls_init("caml_blst_fp12_mul_stubs", 0); } // init-only: Bls12_381 load-time constants; runtime BLS operations throw Unsupported_in_browser

// Construction stubs (of_bytes/one/zero at load time build the
// bls12-381 constants above): leave the dummy buffer untouched and
// report success. Any later use of such a value goes through an
// operation stub below, which throws Unsupported_in_browser.
//Provides: _cabol_bls_construct
//Requires: _cabol_bls_init
function _cabol_bls_construct(name) { return _cabol_bls_init(name, 0); }

//Provides: caml_blst_fp12_of_bytes_stubs
//Requires: _cabol_bls_construct
function caml_blst_fp12_of_bytes_stubs() { return _cabol_bls_construct("caml_blst_fp12_of_bytes_stubs"); }

//Provides: caml_blst_fp12_one_stubs
//Requires: _cabol_bls_construct
function caml_blst_fp12_one_stubs() { return _cabol_bls_construct("caml_blst_fp12_one_stubs"); }

//Provides: caml_blst_fp2_of_bytes_components_stubs
//Requires: _cabol_bls_construct
function caml_blst_fp2_of_bytes_components_stubs() { return _cabol_bls_construct("caml_blst_fp2_of_bytes_components_stubs"); }

//Provides: caml_blst_fp2_one_stubs
//Requires: _cabol_bls_construct
function caml_blst_fp2_one_stubs() { return _cabol_bls_construct("caml_blst_fp2_one_stubs"); }

//Provides: caml_blst_fp2_zero_stubs
//Requires: _cabol_bls_construct
function caml_blst_fp2_zero_stubs() { return _cabol_bls_construct("caml_blst_fp2_zero_stubs"); }

//Provides: caml_blst_fp_add_stubs
//Requires: _cabol_bls_init
function caml_blst_fp_add_stubs() { return _cabol_bls_init("caml_blst_fp_add_stubs", 0); } // init-only: Bls12_381 top-level constants; runtime Fq arithmetic unsupported

//Provides: caml_blst_fp_of_bytes_stubs
//Requires: _cabol_bls_construct
function caml_blst_fp_of_bytes_stubs() { return _cabol_bls_construct("caml_blst_fp_of_bytes_stubs"); }

//Provides: caml_blst_fp_mul_stubs
//Requires: _cabol_bls_init
function caml_blst_fp_mul_stubs() { return _cabol_bls_init("caml_blst_fp_mul_stubs", 0); } // init-only (see caml_blst_fp_add_stubs)

//Provides: caml_blst_fp_sqrt_stubs
//Requires: _cabol_bls_init
function caml_blst_fp_sqrt_stubs() { return _cabol_bls_init("caml_blst_fp_sqrt_stubs", 1); } // init-only: OCaml true (sqrt_opt Some); runtime unsupported

//Provides: caml_blst_fp_cneg_stubs
//Requires: _cabol_bls_init
function caml_blst_fp_cneg_stubs() { return _cabol_bls_init("caml_blst_fp_cneg_stubs", 0); } // init-only (see caml_blst_fp_add_stubs)

//Provides: caml_blst_fp2_add_stubs
//Requires: _cabol_bls_init
function caml_blst_fp2_add_stubs() { return _cabol_bls_init("caml_blst_fp2_add_stubs", 0); } // init-only (see caml_blst_fp_add_stubs)

//Provides: caml_blst_fp2_mul_stubs
//Requires: _cabol_bls_init
function caml_blst_fp2_mul_stubs() { return _cabol_bls_init("caml_blst_fp2_mul_stubs", 0); } // init-only (see caml_blst_fp_add_stubs)

//Provides: caml_blst_fp2_sqrt_stubs
//Requires: _cabol_bls_init
function caml_blst_fp2_sqrt_stubs() { return _cabol_bls_init("caml_blst_fp2_sqrt_stubs", 1); } // init-only: OCaml true (sqrt_opt Some); runtime unsupported

//Provides: caml_blst_fp2_cneg_stubs
//Requires: _cabol_bls_init
function caml_blst_fp2_cneg_stubs() { return _cabol_bls_init("caml_blst_fp2_cneg_stubs", 0); } // init-only (see caml_blst_fp_add_stubs)

//Provides: caml_blst_fp_to_bytes_stubs
//Requires: _cabol_bls_init
function caml_blst_fp_to_bytes_stubs() { return _cabol_bls_init("caml_blst_fp_to_bytes_stubs", 0); } // init-only: Bls12_381 load-time constants; runtime BLS operations throw Unsupported_in_browser

//Provides: caml_blst_fr_cneg_stubs
//Requires: _cabol_bls_init
function caml_blst_fr_cneg_stubs() { return _cabol_bls_init("caml_blst_fr_cneg_stubs", 0); } // init-only: Bls12_381 load-time constants; runtime BLS operations throw Unsupported_in_browser

//Provides: caml_blst_fr_from_lendian_stubs
//Requires: _cabol_bls_init
function caml_blst_fr_from_lendian_stubs() { return _cabol_bls_init("caml_blst_fr_from_lendian_stubs", 1); } // init: Fr zero/one/cofactor (OCaml true)

//Provides: caml_blst_lendian_from_fr_stubs
//Requires: _cabol_bls_init
function caml_blst_lendian_from_fr_stubs() { return _cabol_bls_init("caml_blst_lendian_from_fr_stubs", 0); } // init-only: Bls12_381 load-time constants; runtime BLS operations throw Unsupported_in_browser

//Provides: caml_blst_miller_loop_stubs
//Requires: _cabol_bls_init
function caml_blst_miller_loop_stubs() { return _cabol_bls_init("caml_blst_miller_loop_stubs", 0); } // init-only: Bls12_381 load-time constants; runtime BLS operations throw Unsupported_in_browser

//Provides: caml_blst_p1_add_or_double_stubs
//Requires: _cabol_bls_init
function caml_blst_p1_add_or_double_stubs() { return _cabol_bls_init("caml_blst_p1_add_or_double_stubs", 0); } // init-only: Bls12_381 load-time constants; runtime BLS operations throw Unsupported_in_browser

//Provides: caml_blst_p1_cneg_stubs
//Requires: _cabol_bls_init
function caml_blst_p1_cneg_stubs() { return _cabol_bls_init("caml_blst_p1_cneg_stubs", 0); } // init-only: Bls12_381 load-time constants; runtime BLS operations throw Unsupported_in_browser

//Provides: caml_blst_p1_compress_stubs
//Requires: _cabol_bls_init
function caml_blst_p1_compress_stubs() { return _cabol_bls_init("caml_blst_p1_compress_stubs", 0); } // init-only: Bls12_381 load-time constants; runtime BLS operations throw Unsupported_in_browser

//Provides: caml_blst_p1_deserialize_stubs
//Requires: _cabol_bls_init
function caml_blst_p1_deserialize_stubs() { return _cabol_bls_init("caml_blst_p1_deserialize_stubs", 0); } // init: G1 zero/one

//Provides: caml_blst_p1_is_inf_stubs
//Requires: _cabol_bls_init
function caml_blst_p1_is_inf_stubs() { return _cabol_bls_init("caml_blst_p1_is_inf_stubs", 0); }

//Provides: caml_blst_p1_set_coordinates_stubs
//Requires: _cabol_bls_init
function caml_blst_p1_set_coordinates_stubs() { return _cabol_bls_init("caml_blst_p1_set_coordinates_stubs", 0); }

//Provides: caml_blst_p1_equal_stubs
//Requires: _cabol_bls_init
function caml_blst_p1_equal_stubs() { return _cabol_bls_init("caml_blst_p1_equal_stubs", 0); } // init-only: Bls12_381 load-time constants; runtime BLS operations throw Unsupported_in_browser

//Provides: caml_blst_p1_from_affine_stubs
//Requires: _cabol_bls_init
function caml_blst_p1_from_affine_stubs() { return _cabol_bls_init("caml_blst_p1_from_affine_stubs", 0); }

//Provides: caml_blst_p1_hash_to_curve_stubs_bytecode
//Requires: _cabol_bls_init
function caml_blst_p1_hash_to_curve_stubs_bytecode() { return _cabol_bls_init("caml_blst_p1_hash_to_curve_stubs_bytecode", 0); } // init-only: Bls12_381 load-time constants; runtime BLS operations throw Unsupported_in_browser

//Provides: caml_blst_p1_in_g1_stubs
//Requires: _cabol_bls_init
function caml_blst_p1_in_g1_stubs() { return _cabol_bls_init("caml_blst_p1_in_g1_stubs", 1); }

//Provides: caml_blst_p1_memcpy_stubs
//Requires: _cabol_bls_init
function caml_blst_p1_memcpy_stubs() { return _cabol_bls_init("caml_blst_p1_memcpy_stubs", 0); } // init-only: Bls12_381 load-time constants; runtime BLS operations throw Unsupported_in_browser

//Provides: caml_blst_p1_mult_stubs
//Requires: _cabol_bls_init
function caml_blst_p1_mult_stubs() { return _cabol_bls_init("caml_blst_p1_mult_stubs", 0); } // init-only: Bls12_381 load-time constants; runtime BLS operations throw Unsupported_in_browser

//Provides: caml_blst_p1_to_affine_stubs
//Requires: _cabol_bls_init
function caml_blst_p1_to_affine_stubs() { return _cabol_bls_init("caml_blst_p1_to_affine_stubs", 0); } // init-only: Bls12_381 load-time constants; runtime BLS operations throw Unsupported_in_browser

//Provides: caml_blst_p1_uncompress_stubs
//Requires: _cabol_bls_init
function caml_blst_p1_uncompress_stubs() { return _cabol_bls_init("caml_blst_p1_uncompress_stubs", 0); }

//Provides: caml_blst_p2_add_or_double_stubs
//Requires: _cabol_bls_init
function caml_blst_p2_add_or_double_stubs() { return _cabol_bls_init("caml_blst_p2_add_or_double_stubs", 0); } // init-only: Bls12_381 load-time constants; runtime BLS operations throw Unsupported_in_browser

//Provides: caml_blst_p2_cneg_stubs
//Requires: _cabol_bls_init
function caml_blst_p2_cneg_stubs() { return _cabol_bls_init("caml_blst_p2_cneg_stubs", 0); } // init-only: Bls12_381 load-time constants; runtime BLS operations throw Unsupported_in_browser

//Provides: caml_blst_p2_compress_stubs
//Requires: _cabol_bls_init
function caml_blst_p2_compress_stubs() { return _cabol_bls_init("caml_blst_p2_compress_stubs", 0); } // init-only: Bls12_381 load-time constants; runtime BLS operations throw Unsupported_in_browser

//Provides: caml_blst_p2_deserialize_stubs
//Requires: _cabol_bls_init
function caml_blst_p2_deserialize_stubs() { return _cabol_bls_init("caml_blst_p2_deserialize_stubs", 0); }

//Provides: caml_blst_p2_is_inf_stubs
//Requires: _cabol_bls_init
function caml_blst_p2_is_inf_stubs() { return _cabol_bls_init("caml_blst_p2_is_inf_stubs", 0); }

//Provides: caml_blst_p2_set_coordinates_stubs
//Requires: _cabol_bls_init
function caml_blst_p2_set_coordinates_stubs() { return _cabol_bls_init("caml_blst_p2_set_coordinates_stubs", 0); }

//Provides: caml_blst_p2_equal_stubs
//Requires: _cabol_bls_init
function caml_blst_p2_equal_stubs() { return _cabol_bls_init("caml_blst_p2_equal_stubs", 0); } // init-only: Bls12_381 load-time constants; runtime BLS operations throw Unsupported_in_browser

//Provides: caml_blst_p2_from_affine_stubs
//Requires: _cabol_bls_init
function caml_blst_p2_from_affine_stubs() { return _cabol_bls_init("caml_blst_p2_from_affine_stubs", 0); }

//Provides: caml_blst_p2_hash_to_curve_stubs_bytecode
//Requires: _cabol_bls_init
function caml_blst_p2_hash_to_curve_stubs_bytecode() { return _cabol_bls_init("caml_blst_p2_hash_to_curve_stubs_bytecode", 0); } // init-only: Bls12_381 load-time constants; runtime BLS operations throw Unsupported_in_browser

//Provides: caml_blst_p2_in_g2_stubs
//Requires: _cabol_bls_init
function caml_blst_p2_in_g2_stubs() { return _cabol_bls_init("caml_blst_p2_in_g2_stubs", 1); }

//Provides: caml_blst_p2_memcpy_stubs
//Requires: _cabol_bls_init
function caml_blst_p2_memcpy_stubs() { return _cabol_bls_init("caml_blst_p2_memcpy_stubs", 0); } // init-only: Bls12_381 load-time constants; runtime BLS operations throw Unsupported_in_browser

//Provides: caml_blst_p2_mult_stubs
//Requires: _cabol_bls_init
function caml_blst_p2_mult_stubs() { return _cabol_bls_init("caml_blst_p2_mult_stubs", 0); } // init-only: Bls12_381 load-time constants; runtime BLS operations throw Unsupported_in_browser

//Provides: caml_blst_p2_to_affine_stubs
//Requires: _cabol_bls_init
function caml_blst_p2_to_affine_stubs() { return _cabol_bls_init("caml_blst_p2_to_affine_stubs", 0); } // init-only: Bls12_381 load-time constants; runtime BLS operations throw Unsupported_in_browser

//Provides: caml_blst_p2_uncompress_stubs
//Requires: _cabol_bls_init
function caml_blst_p2_uncompress_stubs() { return _cabol_bls_init("caml_blst_p2_uncompress_stubs", 0); }

//Provides: caml_built_with_blst_portable_stubs
//Requires: _cabol_bls_init
function caml_built_with_blst_portable_stubs() { return _cabol_bls_init("caml_built_with_blst_portable_stubs", 1); } // init-only: Bls12_381 load-time constants; runtime BLS operations throw Unsupported_in_browser

//Provides: caml_digestif_blake2b_ba_finalize
function caml_digestif_blake2b_ba_finalize() { throw new Error("Unsupported_in_browser: caml_digestif_blake2b_ba_finalize"); }

//Provides: caml_digestif_blake2b_ba_init_with_outlen_and_key
function caml_digestif_blake2b_ba_init_with_outlen_and_key() { return 0; } // no-op: ctx buffer is preallocated; update/finalize throw Unsupported_in_browser if a hash is actually computed

//Provides: caml_digestif_blake2b_ba_update
function caml_digestif_blake2b_ba_update() { throw new Error("Unsupported_in_browser: caml_digestif_blake2b_ba_update"); }

//Provides: caml_digestif_blake2b_ctx_size
function caml_digestif_blake2b_ctx_size() { return 4096; } // ctx buffer size only; digestif C init/update/finalize still throw Unsupported_in_browser if a hash is actually computed

//Provides: caml_digestif_blake2b_key_size
function caml_digestif_blake2b_key_size() { return 64; } // digestif algorithm constant

//Provides: caml_digestif_blake2b_max_outlen
function caml_digestif_blake2b_max_outlen() { return 64; } // digestif algorithm constant

//Provides: caml_digestif_blake2b_st_finalize
function caml_digestif_blake2b_st_finalize() { throw new Error("Unsupported_in_browser: caml_digestif_blake2b_st_finalize"); }

//Provides: caml_digestif_blake2b_st_init_with_outlen_and_key
function caml_digestif_blake2b_st_init_with_outlen_and_key() { return 0; } // no-op: ctx buffer is preallocated; update/finalize throw Unsupported_in_browser if a hash is actually computed

//Provides: caml_digestif_blake2b_st_update
function caml_digestif_blake2b_st_update() { throw new Error("Unsupported_in_browser: caml_digestif_blake2b_st_update"); }

//Provides: caml_digestif_blake2s_ba_finalize
function caml_digestif_blake2s_ba_finalize() { throw new Error("Unsupported_in_browser: caml_digestif_blake2s_ba_finalize"); }

//Provides: caml_digestif_blake2s_ba_init_with_outlen_and_key
function caml_digestif_blake2s_ba_init_with_outlen_and_key() { return 0; } // no-op: ctx buffer is preallocated; update/finalize throw Unsupported_in_browser if a hash is actually computed

//Provides: caml_digestif_blake2s_ba_update
function caml_digestif_blake2s_ba_update() { throw new Error("Unsupported_in_browser: caml_digestif_blake2s_ba_update"); }

//Provides: caml_digestif_blake2s_ctx_size
function caml_digestif_blake2s_ctx_size() { return 4096; } // ctx buffer size only; digestif C init/update/finalize still throw Unsupported_in_browser if a hash is actually computed

//Provides: caml_digestif_blake2s_key_size
function caml_digestif_blake2s_key_size() { return 32; } // digestif algorithm constant

//Provides: caml_digestif_blake2s_max_outlen
function caml_digestif_blake2s_max_outlen() { return 32; } // digestif algorithm constant

//Provides: caml_digestif_blake2s_st_finalize
function caml_digestif_blake2s_st_finalize() { throw new Error("Unsupported_in_browser: caml_digestif_blake2s_st_finalize"); }

//Provides: caml_digestif_blake2s_st_init_with_outlen_and_key
function caml_digestif_blake2s_st_init_with_outlen_and_key() { return 0; } // no-op: ctx buffer is preallocated; update/finalize throw Unsupported_in_browser if a hash is actually computed

//Provides: caml_digestif_blake2s_st_update
function caml_digestif_blake2s_st_update() { throw new Error("Unsupported_in_browser: caml_digestif_blake2s_st_update"); }

//Provides: caml_digestif_keccak_256_ba_finalize
function caml_digestif_keccak_256_ba_finalize() { throw new Error("Unsupported_in_browser: caml_digestif_keccak_256_ba_finalize"); }

//Provides: caml_digestif_keccak_256_st_finalize
function caml_digestif_keccak_256_st_finalize() { throw new Error("Unsupported_in_browser: caml_digestif_keccak_256_st_finalize"); }

//Provides: caml_digestif_md5_ba_finalize
function caml_digestif_md5_ba_finalize() { throw new Error("Unsupported_in_browser: caml_digestif_md5_ba_finalize"); }

//Provides: caml_digestif_md5_ba_init
function caml_digestif_md5_ba_init() { return 0; } // no-op: ctx buffer is preallocated; update/finalize throw Unsupported_in_browser if a hash is actually computed

//Provides: caml_digestif_md5_ba_update
function caml_digestif_md5_ba_update() { throw new Error("Unsupported_in_browser: caml_digestif_md5_ba_update"); }

//Provides: caml_digestif_md5_ctx_size
function caml_digestif_md5_ctx_size() { return 4096; } // ctx buffer size only; digestif C init/update/finalize still throw Unsupported_in_browser if a hash is actually computed

//Provides: caml_digestif_md5_st_finalize
function caml_digestif_md5_st_finalize() { throw new Error("Unsupported_in_browser: caml_digestif_md5_st_finalize"); }

//Provides: caml_digestif_md5_st_init
function caml_digestif_md5_st_init() { return 0; } // no-op: ctx buffer is preallocated; update/finalize throw Unsupported_in_browser if a hash is actually computed

//Provides: caml_digestif_md5_st_update
function caml_digestif_md5_st_update() { throw new Error("Unsupported_in_browser: caml_digestif_md5_st_update"); }

//Provides: caml_digestif_rmd160_ba_finalize
function caml_digestif_rmd160_ba_finalize() { throw new Error("Unsupported_in_browser: caml_digestif_rmd160_ba_finalize"); }

//Provides: caml_digestif_rmd160_ba_init
function caml_digestif_rmd160_ba_init() { return 0; } // no-op: ctx buffer is preallocated; update/finalize throw Unsupported_in_browser if a hash is actually computed

//Provides: caml_digestif_rmd160_ba_update
function caml_digestif_rmd160_ba_update() { throw new Error("Unsupported_in_browser: caml_digestif_rmd160_ba_update"); }

//Provides: caml_digestif_rmd160_ctx_size
function caml_digestif_rmd160_ctx_size() { return 4096; } // ctx buffer size only; digestif C init/update/finalize still throw Unsupported_in_browser if a hash is actually computed

//Provides: caml_digestif_rmd160_st_finalize
function caml_digestif_rmd160_st_finalize() { throw new Error("Unsupported_in_browser: caml_digestif_rmd160_st_finalize"); }

//Provides: caml_digestif_rmd160_st_init
function caml_digestif_rmd160_st_init() { return 0; } // no-op: ctx buffer is preallocated; update/finalize throw Unsupported_in_browser if a hash is actually computed

//Provides: caml_digestif_rmd160_st_update
function caml_digestif_rmd160_st_update() { throw new Error("Unsupported_in_browser: caml_digestif_rmd160_st_update"); }

//Provides: caml_digestif_sha1_ba_finalize
function caml_digestif_sha1_ba_finalize() { throw new Error("Unsupported_in_browser: caml_digestif_sha1_ba_finalize"); }

//Provides: caml_digestif_sha1_ba_init
function caml_digestif_sha1_ba_init() { return 0; } // no-op: ctx buffer is preallocated; update/finalize throw Unsupported_in_browser if a hash is actually computed

//Provides: caml_digestif_sha1_ba_update
function caml_digestif_sha1_ba_update() { throw new Error("Unsupported_in_browser: caml_digestif_sha1_ba_update"); }

//Provides: caml_digestif_sha1_ctx_size
function caml_digestif_sha1_ctx_size() { return 4096; } // ctx buffer size only; digestif C init/update/finalize still throw Unsupported_in_browser if a hash is actually computed

//Provides: caml_digestif_sha1_st_finalize
function caml_digestif_sha1_st_finalize() { throw new Error("Unsupported_in_browser: caml_digestif_sha1_st_finalize"); }

//Provides: caml_digestif_sha1_st_init
function caml_digestif_sha1_st_init() { return 0; } // no-op: ctx buffer is preallocated; update/finalize throw Unsupported_in_browser if a hash is actually computed

//Provides: caml_digestif_sha1_st_update
function caml_digestif_sha1_st_update() { throw new Error("Unsupported_in_browser: caml_digestif_sha1_st_update"); }


// =====================================================================
// digestif SHA-256/SHA-224 in pure JS (streaming, digestif C ABI).
//
// The compile-time path reached by minting-policy contracts (own-policy
// hashing in the shared lowering) computes SHA-256 via digestif's
// Bytes/Bigstring externals: init(ctx), update(ctx, src, off, len),
// finalize(ctx, dst, off). The historical stubs threw
// Unsupported_in_browser on update/finalize; these implement the real
// compression function so browser compilation matches native exactly.
// Verified against Node crypto (empty/55/56/64/1000-byte vectors,
// odd-chunk streaming, string-src offsets).
// =====================================================================
var __cabolSha256K = [
  0x428a2f98,0x71374491,0xb5c0fbcf,0xe9b5dba5,0x3956c25b,0x59f111f1,0x923f82a4,0xab1c5ed5,
  0xd807aa98,0x12835b01,0x243185be,0x550c7dc3,0x72be5d74,0x80deb1fe,0x9bdc06a7,0xc19bf174,
  0xe49b69c1,0xefbe4786,0x0fc19dc6,0x240ca1cc,0x2de92c6f,0x4a7484aa,0x5cb0a9dc,0x76f988da,
  0x983e5152,0xa831c66d,0xb00327c8,0xbf597fc7,0xc6e00bf3,0xd5a79147,0x06ca6351,0x14292967,
  0x27b70a85,0x2e1b2138,0x4d2c6dfc,0x53380d13,0x650a7354,0x766a0abb,0x81c2c92e,0x92722c85,
  0xa2bfe8a1,0xa81a664b,0xc24b8b70,0xc76c51a3,0xd192e819,0xd6990624,0xf40e3585,0x106aa070,
  0x19a4c116,0x1e376c08,0x2748774c,0x34b0bcb5,0x391c0cb3,0x4ed8aa4a,0x5b9cca4f,0x682e6ff3,
  0x748f82ee,0x78a5636f,0x84c87814,0x8cc70208,0x90befffa,0xa4506ceb,0xbef9a3f7,0xc67178f2];
var __cabolSha256IV = [0x6a09e667,0xbb67ae85,0x3c6ef372,0xa54ff53a,0x510e527f,0x9b05688c,0x1f83d9ab,0x5be0cd19];
var __cabolSha224IV = [0xc1059ed8,0x367cd507,0x3070dd17,0xf70e5939,0xffc00b31,0x68581511,0x64f98fa7,0xbefa4fa4];
function __cabolShaInit(iv) { return { h: iv.slice(), buf: new Uint8Array(64), bufLen: 0, total: 0 }; }
function __cabolShaBlock(st, block, off) {
  var w = new Array(64), i;
  for (i = 0; i < 16; i++)
    w[i] = ((block[off + i * 4] << 24) | (block[off + i * 4 + 1] << 16) |
            (block[off + i * 4 + 2] << 8) | block[off + i * 4 + 3]) >>> 0;
  for (i = 16; i < 64; i++) {
    var s0 = (((w[i-15] >>> 7) | (w[i-15] << 25)) ^ ((w[i-15] >>> 18) | (w[i-15] << 14)) ^ (w[i-15] >>> 3)) >>> 0;
    var s1 = (((w[i-2] >>> 17) | (w[i-2] << 15)) ^ ((w[i-2] >>> 19) | (w[i-2] << 13)) ^ (w[i-2] >>> 10)) >>> 0;
    w[i] = (w[i-16] + s0 + w[i-7] + s1) >>> 0;
  }
  var a = st.h[0], b = st.h[1], c = st.h[2], d = st.h[3],
      e = st.h[4], f = st.h[5], g = st.h[6], hh = st.h[7];
  for (i = 0; i < 64; i++) {
    var S1 = (((e >>> 6) | (e << 26)) ^ ((e >>> 11) | (e << 21)) ^ ((e >>> 25) | (e << 7))) >>> 0;
    var ch = ((e & f) ^ (~e & g)) >>> 0;
    var t1 = (hh + S1 + ch + __cabolSha256K[i] + w[i]) >>> 0;
    var S0 = (((a >>> 2) | (a << 30)) ^ ((a >>> 13) | (a << 19)) ^ ((a >>> 22) | (a << 10))) >>> 0;
    var maj = ((a & b) ^ (a & c) ^ (b & c)) >>> 0;
    var t2 = (S0 + maj) >>> 0;
    hh = g; g = f; f = e; e = (d + t1) >>> 0;
    d = c; c = b; b = a; a = (t1 + t2) >>> 0;
  }
  st.h[0] = (st.h[0] + a) >>> 0; st.h[1] = (st.h[1] + b) >>> 0;
  st.h[2] = (st.h[2] + c) >>> 0; st.h[3] = (st.h[3] + d) >>> 0;
  st.h[4] = (st.h[4] + e) >>> 0; st.h[5] = (st.h[5] + f) >>> 0;
  st.h[6] = (st.h[6] + g) >>> 0; st.h[7] = (st.h[7] + hh) >>> 0;
}
function __cabolShaUpdate(st, bytes) {
  st.total += bytes.length;
  var off = 0;
  if (st.bufLen > 0) {
    var take = Math.min(64 - st.bufLen, bytes.length);
    st.buf.set(bytes.subarray(0, take), st.bufLen);
    st.bufLen += take; off += take;
    if (st.bufLen === 64) { __cabolShaBlock(st, st.buf, 0); st.bufLen = 0; }
  }
  while (off + 64 <= bytes.length) { __cabolShaBlock(st, bytes, off); off += 64; }
  if (off < bytes.length) {
    st.buf.set(bytes.subarray(off), 0);
    st.bufLen = bytes.length - off;
  }
}
function __cabolShaFinalize(st, outWords) {
  var bitLenHi = Math.floor(st.total / 0x20000000) >>> 0;
  var bitLenLo = ((st.total % 0x20000000) * 8) >>> 0;
  st.buf[st.bufLen++] = 0x80;
  if (st.bufLen > 56) {
    while (st.bufLen < 64) st.buf[st.bufLen++] = 0;
    __cabolShaBlock(st, st.buf, 0);
    st.bufLen = 0;
  }
  while (st.bufLen < 56) st.buf[st.bufLen++] = 0;
  st.buf[56] = (bitLenHi >>> 24) & 0xff; st.buf[57] = (bitLenHi >>> 16) & 0xff;
  st.buf[58] = (bitLenHi >>> 8) & 0xff; st.buf[59] = bitLenHi & 0xff;
  st.buf[60] = (bitLenLo >>> 24) & 0xff; st.buf[61] = (bitLenLo >>> 16) & 0xff;
  st.buf[62] = (bitLenLo >>> 8) & 0xff; st.buf[63] = bitLenLo & 0xff;
  __cabolShaBlock(st, st.buf, 0);
  var out = new Uint8Array(outWords * 4);
  for (var i = 0; i < outWords; i++) {
    out[i * 4] = (st.h[i] >>> 24) & 0xff; out[i * 4 + 1] = (st.h[i] >>> 16) & 0xff;
    out[i * 4 + 2] = (st.h[i] >>> 8) & 0xff; out[i * 4 + 3] = st.h[i] & 0xff;
  }
  return out;
}
function __cabolSrcData(src) {
  if (src && typeof src === "object" && "data" in src) return src.data;
  return src;
}
function __cabolReadBytes(src, off, len) {
  var data = __cabolSrcData(src), out = new Uint8Array(len), i;
  if (typeof data === "string") {
    for (i = 0; i < len; i++) out[i] = data.charCodeAt(off + i) & 0xff;
  } else {
    for (i = 0; i < len; i++) out[i] = data[off + i] & 0xff;
  }
  return out;
}
function __cabolWriteBytes(dst, off, bytes) {
  var data = __cabolSrcData(dst), i;
  if (typeof data === "string") {
    throw new Error("Unsupported_in_browser: digestif finalize into immutable string dst");
  }
  for (i = 0; i < bytes.length; i++) data[off + i] = bytes[i];
}
function __cabolDigestifState(alg, ctx, iv) {
  var wm = (__cabolDigestifState._wm || (__cabolDigestifState._wm = new WeakMap()));
  var slot = alg === "sha224" ? "_s224" : "_s256";
  if (ctx && (typeof ctx === "object" || typeof ctx === "function")) {
    if (!iv) return wm.get(ctx);
    var st = __cabolShaInit(iv); wm.set(ctx, st); return st;
  }
  if (!iv) return __cabolDigestifState[slot];
  var st2 = __cabolShaInit(iv); __cabolDigestifState[slot] = st2; return st2;
}
function __cabolDigestifShaInit(alg, ctx) {
  return __cabolDigestifState(alg, ctx, alg === "sha224" ? __cabolSha224IV : __cabolSha256IV);
}
function __cabolDigestifShaUpdate(alg, ctx, src, off, len) {
  var st = __cabolDigestifState(alg, ctx, null) || __cabolDigestifShaInit(alg, ctx);
  __cabolShaUpdate(st, __cabolReadBytes(src, off, len));
}
function __cabolDigestifShaFinalize(alg, ctx, dst, off) {
  var st = __cabolDigestifState(alg, ctx, null) || __cabolDigestifShaInit(alg, ctx);
  __cabolWriteBytes(dst, off, __cabolShaFinalize(st, alg === "sha224" ? 7 : 8));
}

//Provides: caml_digestif_sha224_ba_finalize
function caml_digestif_sha224_ba_finalize(ctx, dst, off) { return __cabolDigestifShaFinalize("sha224", ctx, dst, off); }

//Provides: caml_digestif_sha224_ba_init
function caml_digestif_sha224_ba_init(ctx) { __cabolDigestifShaInit("sha224", ctx); return 0; }

//Provides: caml_digestif_sha224_ba_update
function caml_digestif_sha224_ba_update(ctx, src, off, len) { __cabolDigestifShaUpdate("sha224", ctx, src, off, len); return 0; }

//Provides: caml_digestif_sha224_ctx_size
function caml_digestif_sha224_ctx_size() { return 4096; } // ctx buffer size only; digestif C init/update/finalize still throw Unsupported_in_browser if a hash is actually computed

//Provides: caml_digestif_sha224_st_finalize
function caml_digestif_sha224_st_finalize(ctx, dst, off) { return __cabolDigestifShaFinalize("sha224", ctx, dst, off); }

//Provides: caml_digestif_sha224_st_init
function caml_digestif_sha224_st_init(ctx) { __cabolDigestifShaInit("sha224", ctx); return 0; }

//Provides: caml_digestif_sha224_st_update
function caml_digestif_sha224_st_update(ctx, src, off, len) { __cabolDigestifShaUpdate("sha224", ctx, src, off, len); return 0; }

//Provides: caml_digestif_sha256_ba_finalize
function caml_digestif_sha256_ba_finalize(ctx, dst, off) { return __cabolDigestifShaFinalize("sha256", ctx, dst, off); }

//Provides: caml_digestif_sha256_ba_init
function caml_digestif_sha256_ba_init(ctx) { __cabolDigestifShaInit("sha256", ctx); return 0; }

//Provides: caml_digestif_sha256_ba_update
function caml_digestif_sha256_ba_update(ctx, src, off, len) { __cabolDigestifShaUpdate("sha256", ctx, src, off, len); return 0; }

//Provides: caml_digestif_sha256_ctx_size
function caml_digestif_sha256_ctx_size() { return 4096; } // ctx buffer size only; digestif C init/update/finalize still throw Unsupported_in_browser if a hash is actually computed

//Provides: caml_digestif_sha256_st_finalize
function caml_digestif_sha256_st_finalize(ctx, dst, off) { return __cabolDigestifShaFinalize("sha256", ctx, dst, off); }

//Provides: caml_digestif_sha256_st_init
function caml_digestif_sha256_st_init(ctx) { __cabolDigestifShaInit("sha256", ctx); return 0; }

//Provides: caml_digestif_sha256_st_update
function caml_digestif_sha256_st_update(ctx, src, off, len) { __cabolDigestifShaUpdate("sha256", ctx, src, off, len); return 0; }

//Provides: caml_digestif_sha384_ba_finalize
function caml_digestif_sha384_ba_finalize() { throw new Error("Unsupported_in_browser: caml_digestif_sha384_ba_finalize"); }

//Provides: caml_digestif_sha384_ba_init
function caml_digestif_sha384_ba_init() { return 0; } // no-op: ctx buffer is preallocated; update/finalize throw Unsupported_in_browser if a hash is actually computed

//Provides: caml_digestif_sha384_ba_update
function caml_digestif_sha384_ba_update() { throw new Error("Unsupported_in_browser: caml_digestif_sha384_ba_update"); }

//Provides: caml_digestif_sha384_ctx_size
function caml_digestif_sha384_ctx_size() { return 4096; } // ctx buffer size only; digestif C init/update/finalize still throw Unsupported_in_browser if a hash is actually computed

//Provides: caml_digestif_sha384_st_finalize
function caml_digestif_sha384_st_finalize() { throw new Error("Unsupported_in_browser: caml_digestif_sha384_st_finalize"); }

//Provides: caml_digestif_sha384_st_init
function caml_digestif_sha384_st_init() { return 0; } // no-op: ctx buffer is preallocated; update/finalize throw Unsupported_in_browser if a hash is actually computed

//Provides: caml_digestif_sha384_st_update
function caml_digestif_sha384_st_update() { throw new Error("Unsupported_in_browser: caml_digestif_sha384_st_update"); }

//Provides: caml_digestif_sha3_224_ba_finalize
function caml_digestif_sha3_224_ba_finalize() { throw new Error("Unsupported_in_browser: caml_digestif_sha3_224_ba_finalize"); }

//Provides: caml_digestif_sha3_224_ba_init
function caml_digestif_sha3_224_ba_init() { return 0; } // no-op: ctx buffer is preallocated; update/finalize throw Unsupported_in_browser if a hash is actually computed

//Provides: caml_digestif_sha3_224_ba_update
function caml_digestif_sha3_224_ba_update() { throw new Error("Unsupported_in_browser: caml_digestif_sha3_224_ba_update"); }

//Provides: caml_digestif_sha3_224_ctx_size
function caml_digestif_sha3_224_ctx_size() { return 4096; } // ctx buffer size only; digestif C init/update/finalize still throw Unsupported_in_browser if a hash is actually computed

//Provides: caml_digestif_sha3_224_st_finalize
function caml_digestif_sha3_224_st_finalize() { throw new Error("Unsupported_in_browser: caml_digestif_sha3_224_st_finalize"); }

//Provides: caml_digestif_sha3_224_st_init
function caml_digestif_sha3_224_st_init() { return 0; } // no-op: ctx buffer is preallocated; update/finalize throw Unsupported_in_browser if a hash is actually computed

//Provides: caml_digestif_sha3_224_st_update
function caml_digestif_sha3_224_st_update() { throw new Error("Unsupported_in_browser: caml_digestif_sha3_224_st_update"); }

//Provides: caml_digestif_sha3_256_ba_finalize
function caml_digestif_sha3_256_ba_finalize() { throw new Error("Unsupported_in_browser: caml_digestif_sha3_256_ba_finalize"); }

//Provides: caml_digestif_sha3_256_ba_init
function caml_digestif_sha3_256_ba_init() { return 0; } // no-op: ctx buffer is preallocated; update/finalize throw Unsupported_in_browser if a hash is actually computed

//Provides: caml_digestif_sha3_256_ba_update
function caml_digestif_sha3_256_ba_update() { throw new Error("Unsupported_in_browser: caml_digestif_sha3_256_ba_update"); }

//Provides: caml_digestif_sha3_256_ctx_size
function caml_digestif_sha3_256_ctx_size() { return 4096; } // ctx buffer size only; digestif C init/update/finalize still throw Unsupported_in_browser if a hash is actually computed

//Provides: caml_digestif_sha3_256_st_finalize
function caml_digestif_sha3_256_st_finalize() { throw new Error("Unsupported_in_browser: caml_digestif_sha3_256_st_finalize"); }

//Provides: caml_digestif_sha3_256_st_init
function caml_digestif_sha3_256_st_init() { return 0; } // no-op: ctx buffer is preallocated; update/finalize throw Unsupported_in_browser if a hash is actually computed

//Provides: caml_digestif_sha3_256_st_update
function caml_digestif_sha3_256_st_update() { throw new Error("Unsupported_in_browser: caml_digestif_sha3_256_st_update"); }

//Provides: caml_digestif_sha3_384_ba_finalize
function caml_digestif_sha3_384_ba_finalize() { throw new Error("Unsupported_in_browser: caml_digestif_sha3_384_ba_finalize"); }

//Provides: caml_digestif_sha3_384_ba_init
function caml_digestif_sha3_384_ba_init() { return 0; } // no-op: ctx buffer is preallocated; update/finalize throw Unsupported_in_browser if a hash is actually computed

//Provides: caml_digestif_sha3_384_ba_update
function caml_digestif_sha3_384_ba_update() { throw new Error("Unsupported_in_browser: caml_digestif_sha3_384_ba_update"); }

//Provides: caml_digestif_sha3_384_ctx_size
function caml_digestif_sha3_384_ctx_size() { return 4096; } // ctx buffer size only; digestif C init/update/finalize still throw Unsupported_in_browser if a hash is actually computed

//Provides: caml_digestif_sha3_384_st_finalize
function caml_digestif_sha3_384_st_finalize() { throw new Error("Unsupported_in_browser: caml_digestif_sha3_384_st_finalize"); }

//Provides: caml_digestif_sha3_384_st_init
function caml_digestif_sha3_384_st_init() { return 0; } // no-op: ctx buffer is preallocated; update/finalize throw Unsupported_in_browser if a hash is actually computed

//Provides: caml_digestif_sha3_384_st_update
function caml_digestif_sha3_384_st_update() { throw new Error("Unsupported_in_browser: caml_digestif_sha3_384_st_update"); }

//Provides: caml_digestif_sha3_512_ba_finalize
function caml_digestif_sha3_512_ba_finalize() { throw new Error("Unsupported_in_browser: caml_digestif_sha3_512_ba_finalize"); }

//Provides: caml_digestif_sha3_512_ba_init
function caml_digestif_sha3_512_ba_init() { return 0; } // no-op: ctx buffer is preallocated; update/finalize throw Unsupported_in_browser if a hash is actually computed

//Provides: caml_digestif_sha3_512_ba_update
function caml_digestif_sha3_512_ba_update() { throw new Error("Unsupported_in_browser: caml_digestif_sha3_512_ba_update"); }

//Provides: caml_digestif_sha3_512_ctx_size
function caml_digestif_sha3_512_ctx_size() { return 4096; } // ctx buffer size only; digestif C init/update/finalize still throw Unsupported_in_browser if a hash is actually computed

//Provides: caml_digestif_sha3_512_st_finalize
function caml_digestif_sha3_512_st_finalize() { throw new Error("Unsupported_in_browser: caml_digestif_sha3_512_st_finalize"); }

//Provides: caml_digestif_sha3_512_st_init
function caml_digestif_sha3_512_st_init() { return 0; } // no-op: ctx buffer is preallocated; update/finalize throw Unsupported_in_browser if a hash is actually computed

//Provides: caml_digestif_sha3_512_st_update
function caml_digestif_sha3_512_st_update() { throw new Error("Unsupported_in_browser: caml_digestif_sha3_512_st_update"); }

//Provides: caml_digestif_sha512_ba_finalize
function caml_digestif_sha512_ba_finalize() { throw new Error("Unsupported_in_browser: caml_digestif_sha512_ba_finalize"); }

//Provides: caml_digestif_sha512_ba_init
function caml_digestif_sha512_ba_init() { return 0; } // no-op: ctx buffer is preallocated; update/finalize throw Unsupported_in_browser if a hash is actually computed

//Provides: caml_digestif_sha512_ba_update
function caml_digestif_sha512_ba_update() { throw new Error("Unsupported_in_browser: caml_digestif_sha512_ba_update"); }

//Provides: caml_digestif_sha512_ctx_size
function caml_digestif_sha512_ctx_size() { return 4096; } // ctx buffer size only; digestif C init/update/finalize still throw Unsupported_in_browser if a hash is actually computed

//Provides: caml_digestif_sha512_st_finalize
function caml_digestif_sha512_st_finalize() { throw new Error("Unsupported_in_browser: caml_digestif_sha512_st_finalize"); }

//Provides: caml_digestif_sha512_st_init
function caml_digestif_sha512_st_init() { return 0; } // no-op: ctx buffer is preallocated; update/finalize throw Unsupported_in_browser if a hash is actually computed

//Provides: caml_digestif_sha512_st_update
function caml_digestif_sha512_st_update() { throw new Error("Unsupported_in_browser: caml_digestif_sha512_st_update"); }

//Provides: caml_digestif_whirlpool_ba_finalize
function caml_digestif_whirlpool_ba_finalize() { throw new Error("Unsupported_in_browser: caml_digestif_whirlpool_ba_finalize"); }

//Provides: caml_digestif_whirlpool_ba_init
function caml_digestif_whirlpool_ba_init() { return 0; } // no-op: ctx buffer is preallocated; update/finalize throw Unsupported_in_browser if a hash is actually computed

//Provides: caml_digestif_whirlpool_ba_update
function caml_digestif_whirlpool_ba_update() { throw new Error("Unsupported_in_browser: caml_digestif_whirlpool_ba_update"); }

//Provides: caml_digestif_whirlpool_ctx_size
function caml_digestif_whirlpool_ctx_size() { return 4096; } // ctx buffer size only; digestif C init/update/finalize still throw Unsupported_in_browser if a hash is actually computed

//Provides: caml_digestif_whirlpool_st_finalize
function caml_digestif_whirlpool_st_finalize() { throw new Error("Unsupported_in_browser: caml_digestif_whirlpool_st_finalize"); }

//Provides: caml_digestif_whirlpool_st_init
function caml_digestif_whirlpool_st_init() { return 0; } // no-op: ctx buffer is preallocated; update/finalize throw Unsupported_in_browser if a hash is actually computed

//Provides: caml_digestif_whirlpool_st_update
function caml_digestif_whirlpool_st_update() { throw new Error("Unsupported_in_browser: caml_digestif_whirlpool_st_update"); }

//Provides: caml_secp256k1_ecdsa_verify
function caml_secp256k1_ecdsa_verify() { throw new Error("Unsupported_in_browser: caml_secp256k1_ecdsa_verify"); }

//Provides: caml_secp256k1_schnorr_verify
function caml_secp256k1_schnorr_verify() { throw new Error("Unsupported_in_browser: caml_secp256k1_schnorr_verify"); }

//Provides: ctypes_block_address
function ctypes_block_address() { throw new Error("Unsupported_in_browser: ctypes_block_address"); }

//Provides: ctypes_cstring_of_string
function ctypes_cstring_of_string() { throw new Error("Unsupported_in_browser: ctypes_cstring_of_string"); }

//Provides: ctypes_memcpy
function ctypes_memcpy() { throw new Error("Unsupported_in_browser: ctypes_memcpy"); }

//Provides: ctypes_string_of_cstring
function ctypes_string_of_cstring() { throw new Error("Unsupported_in_browser: ctypes_string_of_cstring"); }

//Provides: integers_intptr_t_size
function integers_intptr_t_size() { return 4; } // ctypes/Integers type size (32-bit JS ints; 64-bit ulonglong type width)

//Provides: integers_ptrdiff_t_size
function integers_ptrdiff_t_size() { return 4; } // ctypes/Integers type size (32-bit JS ints; 64-bit ulonglong type width)

//Provides: integers_size_t_size
function integers_size_t_size() { return 4; } // ctypes/Integers type size (32-bit JS ints; 64-bit ulonglong type width)

//Provides: integers_uint16_of_string
function integers_uint16_of_string() { return parseInt(arguments[0],10) & 0xffff; }

//Provides: integers_uint32_add
function integers_uint32_add() { return (arguments[0] + arguments[1]) | 0; }

//Provides: integers_uint32_div
function integers_uint32_div() { return (arguments[1] === 0 ? 0 : ((arguments[0] >>> 0) / (arguments[1] >>> 0)) | 0); }

//Provides: integers_uint32_logand
function integers_uint32_logand() { return arguments[0] & arguments[1]; }

//Provides: integers_uint32_logor
function integers_uint32_logor() { return arguments[0] | arguments[1]; }

//Provides: integers_uint32_logxor
function integers_uint32_logxor() { return arguments[0] ^ arguments[1]; }

//Provides: integers_uint32_max
function integers_uint32_max() { return ((arguments[0]>>>0) >= (arguments[1]>>>0) ? arguments[0] : arguments[1]) | 0; }

//Provides: integers_uint32_mul
function integers_uint32_mul() { return Math.imul(arguments[0], arguments[1]); }

//Provides: integers_uint32_of_int
function integers_uint32_of_int() { return arguments[0] | 0; }

//Provides: integers_uint32_of_int32
function integers_uint32_of_int32() { return arguments[0] | 0; }

//Provides: integers_uint32_of_int64
function integers_uint32_of_int64() { var x=arguments[0]; return (typeof x==="bigint" ? Number(x & 0xffffffffn) : (typeof x==="number" ? x|0 : 0)) | 0; }

//Provides: integers_uint32_of_string
function integers_uint32_of_string() { return (parseInt(arguments[0], arguments[0] && arguments[0].startsWith("0x") ? 16 : 10) | 0); }

//Provides: integers_uint32_rem
function integers_uint32_rem() { return (arguments[1] === 0 ? arguments[0] : ((arguments[0] >>> 0) % (arguments[1] >>> 0))) | 0; }

//Provides: integers_uint32_shift_left
function integers_uint32_shift_left() { return arguments[0] << arguments[1]; }

//Provides: integers_uint32_shift_right
function integers_uint32_shift_right() { return arguments[0] >>> arguments[1]; }

//Provides: integers_uint32_sub
function integers_uint32_sub() { return (arguments[0] - arguments[1]) | 0; }

//Provides: integers_uint32_to_hexstring
function integers_uint32_to_hexstring() { return "0x" + (arguments[0] >>> 0).toString(16); }

//Provides: integers_uint32_to_int
function integers_uint32_to_int() { return arguments[0] | 0; }

//Provides: integers_uint32_to_int64
function integers_uint32_to_int64() { return arguments[0] >>> 0; }

//Provides: integers_uint32_to_string
function integers_uint32_to_string() { return String(arguments[0] >>> 0); }

//Provides: integers_uint64_add
function integers_uint64_add() { var bx=function(x){return typeof x==="bigint"?x:(typeof x==="number"?BigInt(Math.trunc(x)):0n);}; return (bx(arguments[0]) + bx(arguments[1])) & 0xffffffffffffffffn; }

//Provides: integers_uint64_div
function integers_uint64_div() { var bx=function(x){return typeof x==="bigint"?x:(typeof x==="number"?BigInt(Math.trunc(x)):0n);}; var d=bx(arguments[1]); return d===0n?0n:bx(arguments[0])/d; }

//Provides: integers_uint64_logand
function integers_uint64_logand() { var bx=function(x){return typeof x==="bigint"?x:(typeof x==="number"?BigInt(Math.trunc(x)):0n);}; return bx(arguments[0]) & bx(arguments[1]); }

//Provides: integers_uint64_logor
function integers_uint64_logor() { var bx=function(x){return typeof x==="bigint"?x:(typeof x==="number"?BigInt(Math.trunc(x)):0n);}; return bx(arguments[0]) | bx(arguments[1]); }

//Provides: integers_uint64_logxor
function integers_uint64_logxor() { var bx=function(x){return typeof x==="bigint"?x:(typeof x==="number"?BigInt(Math.trunc(x)):0n);}; return bx(arguments[0]) ^ bx(arguments[1]); }

//Provides: integers_uint64_max
function integers_uint64_max() { var bx=function(x){return typeof x==="bigint"?x:(typeof x==="number"?BigInt(Math.trunc(x)):0n);}; var a=bx(arguments[0]),b=bx(arguments[1]); return a>=b?a:b; }

//Provides: integers_uint64_mul
function integers_uint64_mul() { var bx=function(x){return typeof x==="bigint"?x:(typeof x==="number"?BigInt(Math.trunc(x)):0n);}; return (bx(arguments[0]) * bx(arguments[1])) & 0xffffffffffffffffn; }

//Provides: integers_uint64_of_int
function integers_uint64_of_int() { var bx=function(x){return typeof x==="bigint"?x:(typeof x==="number"?BigInt(Math.trunc(x)):0n);}; return bx(arguments[0]); }

//Provides: integers_uint64_of_int64
function integers_uint64_of_int64() { var bx=function(x){return typeof x==="bigint"?x:(typeof x==="number"?BigInt(Math.trunc(x)):0n);}; return bx(arguments[0]); }

//Provides: integers_uint64_of_string
function integers_uint64_of_string() { var bx=function(x){return typeof x==="bigint"?x:(typeof x==="number"?BigInt(Math.trunc(x)):0n);}; return bx(parseInt(arguments[0],10)||0); }

//Provides: integers_uint64_rem
function integers_uint64_rem() { var bx=function(x){return typeof x==="bigint"?x:(typeof x==="number"?BigInt(Math.trunc(x)):0n);}; var d=bx(arguments[1]); return d===0n?bx(arguments[0]):bx(arguments[0])%d; }

//Provides: integers_uint64_shift_left
function integers_uint64_shift_left() { var bx=function(x){return typeof x==="bigint"?x:(typeof x==="number"?BigInt(Math.trunc(x)):0n);}; return (bx(arguments[0]) << BigInt(arguments[1])) & 0xffffffffffffffffn; }

//Provides: integers_uint64_shift_right
function integers_uint64_shift_right() { var bx=function(x){return typeof x==="bigint"?x:(typeof x==="number"?BigInt(Math.trunc(x)):0n);}; return bx(arguments[0]) >> BigInt(arguments[1]); }

//Provides: integers_uint64_sub
function integers_uint64_sub() { var bx=function(x){return typeof x==="bigint"?x:(typeof x==="number"?BigInt(Math.trunc(x)):0n);}; return (bx(arguments[0]) - bx(arguments[1])) & 0xffffffffffffffffn; }

//Provides: integers_uint64_to_hexstring
function integers_uint64_to_hexstring() { var bx=function(x){return typeof x==="bigint"?x:(typeof x==="number"?BigInt(Math.trunc(x)):0n);}; return "0x" + bx(arguments[0]).toString(16); }

//Provides: integers_uint64_to_int
function integers_uint64_to_int() { var bx=function(x){return typeof x==="bigint"?x:(typeof x==="number"?BigInt(Math.trunc(x)):0n);}; return Number(bx(arguments[0]) & 0xffffffffn) | 0; }

//Provides: integers_uint64_to_int64
function integers_uint64_to_int64() { var bx=function(x){return typeof x==="bigint"?x:(typeof x==="number"?BigInt(Math.trunc(x)):0n);}; return bx(arguments[0]); }

//Provides: integers_uint64_to_string
function integers_uint64_to_string() { var bx=function(x){return typeof x==="bigint"?x:(typeof x==="number"?BigInt(Math.trunc(x)):0n);}; return bx(arguments[0]).toString(10); }

//Provides: integers_uint8_of_string
function integers_uint8_of_string() { return parseInt(arguments[0],10) & 0xff; }

//Provides: integers_uint_size
function integers_uint_size() { return 4; } // ctypes/Integers type size (32-bit JS ints; 64-bit ulonglong type width)

//Provides: integers_uintptr_t_size
function integers_uintptr_t_size() { return 4; } // ctypes/Integers type size (32-bit JS ints; 64-bit ulonglong type width)

//Provides: integers_ulong_size
function integers_ulong_size() { return 4; } // ctypes/Integers type size (32-bit JS ints; 64-bit ulonglong type width)

//Provides: integers_ulonglong_size
function integers_ulonglong_size() { return 8; } // ctypes/Integers type size (32-bit JS ints; 64-bit ulonglong type width)

//Provides: integers_unsigned_init
function integers_unsigned_init() { return 0; } // no-op registration at module init

//Provides: integers_ushort_size
function integers_ushort_size() { return 2; } // ctypes/Integers type size (32-bit JS ints; 64-bit ulonglong type width)

//Provides: mallocate_fr_stubs
//Requires: _cabol_bls_buffer
function mallocate_fr_stubs() { return _cabol_bls_buffer(); } // allocate-family (see allocate_fp_stubs): dummy buffer for load-time constants; Fr operations throw

// =====================================================================
// cabol_crypto.wasm provider (Wave 2) — real Plutus V3/PV11 crypto.
//
// The standalone zero-import Wasm module (crypto_wasm/cabol_crypto.c:
// blst + libsecp256k1 + HACL* Ed25519 + digestif C) is embedded as
// base64 by cabol_crypto_wasm_embed.js (loaded before this file) and
// instantiated synchronously below, so there is no async race in
// Node or Web Workers. A host may preset
// globalThis.__CABOL_CRYPTO_WASM_BYTES__ (Uint8Array) before loading
// the bundle to override the embedded sibling copy. If instantiation
// fails, hooks throw Unsupported_in_browser-style errors and the rest
// of the engine (compile/check of non-crypto programs) is unaffected.
//
// OCaml bytes arrive as JS strings (charCode = byte). Hooks marshal
// them into cabol_crypto.wasm scratch memory, call the exported
// function, and marshal results back. BLS point hooks return the
// empty string on invalid encoding (the OCaml wrapper maps wrong
// lengths to Invalid_encoding); equal/finalVerify return the Wasm
// integer code (1/0/-1) directly.
// =====================================================================
var __cabolCrypto = null;
var __cabolCryptoError = null;
(function () {
  try {
    var bytes = null;
    if (typeof globalThis !== "undefined" &&
        globalThis.__CABOL_CRYPTO_WASM_BYTES__ instanceof Uint8Array) {
      bytes = globalThis.__CABOL_CRYPTO_WASM_BYTES__;
    } else if (typeof globalThis !== "undefined" &&
               globalThis.__CABOL_CRYPTO_WASM_BASE64__) {
      var bin = atob(globalThis.__CABOL_CRYPTO_WASM_BASE64__);
      bytes = new Uint8Array(bin.length);
      for (var i = 0; i < bin.length; i++) bytes[i] = bin.charCodeAt(i) & 0xff;
    }
    if (bytes) {
      var mod = new WebAssembly.Module(bytes);
      __cabolCrypto = new WebAssembly.Instance(mod, {}).exports;
    }
  } catch (e) {
    __cabolCryptoError = e;
  }
})();

function __cabolCryptoOrThrow() {
  if (!__cabolCrypto) {
    throw new Error("Unsupported_in_browser: cabol_crypto.wasm unavailable" +
      (__cabolCryptoError ? " (" + __cabolCryptoError + ")" : ""));
  }
  return __cabolCrypto;
}
function __cabolOcamlBytes(s) {
  var out = new Uint8Array(s.length);
  for (var i = 0; i < s.length; i++) out[i] = s.charCodeAt(i) & 0xff;
  return out;
}
function __cabolToOcamlBytes(u8) {
  var s = "";
  var CH = 0x8000;
  for (var i = 0; i < u8.length; i += CH) {
    s += String.fromCharCode.apply(null, u8.subarray(i, i + CH));
  }
  return s;
}
function __cabolMem() { return new Uint8Array(__cabolCrypto.memory.buffer); }
function __cabolAllocWrite(u8) {
  var p = __cabolCrypto.cabol_crypto_scratch_alloc(u8.length);
  if (p < 0) throw new Error("Unsupported_in_browser: cabol_crypto scratch exhausted");
  __cabolMem().set(u8, p);
  return p;
}
// Checked output allocation (wave-5A 1b): scratch_alloc returns -1 on
// overflow; passing -1 to C as an out-pointer traps in WASM and kills
// the worker. Hash hooks throw (the __cabolAllocWrite convention);
// point hooks use __cabolAllocOutOrNeg, which returns -1 so the caller
// maps it to its empty-result failure value.
function __cabolAllocOut(n) {
  var p = __cabolCrypto.cabol_crypto_scratch_alloc(n);
  if (p < 0) throw new Error("Unsupported_in_browser: cabol_crypto scratch exhausted");
  return p;
}
function __cabolAllocOutOrNeg(n) {
  return __cabolCrypto.cabol_crypto_scratch_alloc(n);
}
function __cabolRead(ptr, len) { return __cabolMem().slice(ptr, ptr + len); }
function __cabolHash1(fn, outlen, dataOcaml) {
  var ex = __cabolCryptoOrThrow();
  ex.cabol_crypto_scratch_reset();
  var data = __cabolOcamlBytes(dataOcaml);
  var m = __cabolAllocWrite(data);
  var o = __cabolAllocOut(outlen);
  ex[fn](m, data.length, o);
  return __cabolToOcamlBytes(__cabolRead(o, outlen));
}
function __cabolVerify3(fn, pkO, msgO, sigO) {
  var ex = __cabolCryptoOrThrow();
  ex.cabol_crypto_scratch_reset();
  var pk = __cabolOcamlBytes(pkO), msg = __cabolOcamlBytes(msgO), sig = __cabolOcamlBytes(sigO);
  var p = __cabolAllocWrite(pk), m = __cabolAllocWrite(msg), s = __cabolAllocWrite(sig);
  return ex[fn](p, pk.length, m, msg.length, s, sig.length);
}

//Provides: cabol_wasm_crypto_sha2_256
function cabol_wasm_crypto_sha2_256(data) { return __cabolHash1("cabol_sha2_256", 32, data); }
//Provides: cabol_wasm_crypto_sha3_256
function cabol_wasm_crypto_sha3_256(data) { return __cabolHash1("cabol_sha3_256", 32, data); }
//Provides: cabol_wasm_crypto_keccak_256
function cabol_wasm_crypto_keccak_256(data) { return __cabolHash1("cabol_keccak_256", 32, data); }
//Provides: cabol_wasm_crypto_blake2b_256
function cabol_wasm_crypto_blake2b_256(data) { return __cabolHash1("cabol_blake2b_256", 32, data); }
//Provides: cabol_wasm_crypto_blake2b_224
function cabol_wasm_crypto_blake2b_224(data) { return __cabolHash1("cabol_blake2b_224", 28, data); }
//Provides: cabol_wasm_crypto_ripemd_160
function cabol_wasm_crypto_ripemd_160(data) { return __cabolHash1("cabol_ripemd_160", 20, data); }
//Provides: cabol_wasm_crypto_verify_ed25519
function cabol_wasm_crypto_verify_ed25519(pk, msg, sig) { return __cabolVerify3("cabol_verify_ed25519", pk, msg, sig); }
//Provides: cabol_wasm_crypto_verify_ecdsa_secp256k1
function cabol_wasm_crypto_verify_ecdsa_secp256k1(pk, msg, sig) { return __cabolVerify3("cabol_verify_ecdsa_secp256k1", pk, msg, sig); }
//Provides: cabol_wasm_crypto_verify_schnorr_secp256k1
function cabol_wasm_crypto_verify_schnorr_secp256k1(pk, msg, sig) { return __cabolVerify3("cabol_verify_schnorr_secp256k1", pk, msg, sig); }

function __cabolG1Bin(fn, aO, bO) {
  var ex = __cabolCryptoOrThrow();
  var a = __cabolOcamlBytes(aO), b = __cabolOcamlBytes(bO);
  if (a.length !== 48 || b.length !== 48) return "";
  ex.cabol_crypto_scratch_reset();
  var pa = __cabolAllocWrite(a), pb = __cabolAllocWrite(b);
  var o = __cabolAllocOutOrNeg(48);
  if (o < 0) return "";
  return ex[fn](pa, pb, o) === 0 ? __cabolToOcamlBytes(__cabolRead(o, 48)) : "";
}
function __cabolG2Bin(fn, aO, bO) {
  var ex = __cabolCryptoOrThrow();
  var a = __cabolOcamlBytes(aO), b = __cabolOcamlBytes(bO);
  if (a.length !== 96 || b.length !== 96) return "";
  ex.cabol_crypto_scratch_reset();
  var pa = __cabolAllocWrite(a), pb = __cabolAllocWrite(b);
  var o = __cabolAllocOutOrNeg(96);
  if (o < 0) return "";
  return ex[fn](pa, pb, o) === 0 ? __cabolToOcamlBytes(__cabolRead(o, 96)) : "";
}
function __cabolGUnary(fn, ptO, ptlen) {
  var ex = __cabolCryptoOrThrow();
  var a = __cabolOcamlBytes(ptO);
  if (a.length !== ptlen) return "";
  ex.cabol_crypto_scratch_reset();
  var pa = __cabolAllocWrite(a);
  var o = __cabolAllocOutOrNeg(ptlen);
  if (o < 0) return "";
  return ex[fn](pa, o) === 0 ? __cabolToOcamlBytes(__cabolRead(o, ptlen)) : "";
}
function __cabolGScalarMul(fn, scalarO, ptO, ptlen) {
  var ex = __cabolCryptoOrThrow();
  var s = __cabolOcamlBytes(scalarO), a = __cabolOcamlBytes(ptO);
  if (s.length !== 32 || a.length !== ptlen) return "";
  ex.cabol_crypto_scratch_reset();
  var ps = __cabolAllocWrite(s), pa = __cabolAllocWrite(a);
  var o = __cabolAllocOutOrNeg(ptlen);
  if (o < 0) return "";
  return ex[fn](ps, pa, o) === 0 ? __cabolToOcamlBytes(__cabolRead(o, ptlen)) : "";
}
function __cabolGHash(fn, msgO, dstO, ptlen) {
  var ex = __cabolCryptoOrThrow();
  var msg = __cabolOcamlBytes(msgO), dst = __cabolOcamlBytes(dstO);
  if (dst.length > 255) return "";
  ex.cabol_crypto_scratch_reset();
  var pm = __cabolAllocWrite(msg), pd = __cabolAllocWrite(dst);
  var o = __cabolAllocOutOrNeg(ptlen);
  if (o < 0) return "";
  return ex[fn](pm, msg.length, pd, dst.length, o) === 0
    ? __cabolToOcamlBytes(__cabolRead(o, ptlen)) : "";
}

//Provides: cabol_wasm_crypto_bls_g1_add
function cabol_wasm_crypto_bls_g1_add(a, b) { return __cabolG1Bin("cabol_bls_g1_add", a, b); }
//Provides: cabol_wasm_crypto_bls_g1_neg
function cabol_wasm_crypto_bls_g1_neg(a) { return __cabolGUnary("cabol_bls_g1_neg", a, 48); }
//Provides: cabol_wasm_crypto_bls_g1_scalar_mul
function cabol_wasm_crypto_bls_g1_scalar_mul(s, a) { return __cabolGScalarMul("cabol_bls_g1_scalar_mul", s, a, 48); }
//Provides: cabol_wasm_crypto_bls_g1_canonical
function cabol_wasm_crypto_bls_g1_canonical(a) { return __cabolGUnary("cabol_bls_g1_compress", a, 48); }
//Provides: cabol_wasm_crypto_bls_g1_hash_to_group
function cabol_wasm_crypto_bls_g1_hash_to_group(m, d) { return __cabolGHash("cabol_bls_g1_hash_to_group", m, d, 48); }
//Provides: cabol_wasm_crypto_bls_g2_add
function cabol_wasm_crypto_bls_g2_add(a, b) { return __cabolG2Bin("cabol_bls_g2_add", a, b); }
//Provides: cabol_wasm_crypto_bls_g2_neg
function cabol_wasm_crypto_bls_g2_neg(a) { return __cabolGUnary("cabol_bls_g2_neg", a, 96); }
//Provides: cabol_wasm_crypto_bls_g2_scalar_mul
function cabol_wasm_crypto_bls_g2_scalar_mul(s, a) { return __cabolGScalarMul("cabol_bls_g2_scalar_mul", s, a, 96); }
//Provides: cabol_wasm_crypto_bls_g2_canonical
function cabol_wasm_crypto_bls_g2_canonical(a) { return __cabolGUnary("cabol_bls_g2_compress", a, 96); }
//Provides: cabol_wasm_crypto_bls_g2_hash_to_group
function cabol_wasm_crypto_bls_g2_hash_to_group(m, d) { return __cabolGHash("cabol_bls_g2_hash_to_group", m, d, 96); }

//Provides: cabol_wasm_crypto_bls_equal
function cabol_wasm_crypto_bls_equal(aO, bO) {
  var ex = __cabolCryptoOrThrow();
  var a = __cabolOcamlBytes(aO), b = __cabolOcamlBytes(bO);
  var fn = a.length === 48 ? "cabol_bls_g1_equal"
    : a.length === 96 ? "cabol_bls_g2_equal" : null;
  if (!fn || b.length !== a.length) return -1;
  ex.cabol_crypto_scratch_reset();
  return ex[fn](__cabolAllocWrite(a), __cabolAllocWrite(b));
}
//Provides: cabol_wasm_crypto_bls_miller_loop
function cabol_wasm_crypto_bls_miller_loop(g1O, g2O) {
  var ex = __cabolCryptoOrThrow();
  var g1 = __cabolOcamlBytes(g1O), g2 = __cabolOcamlBytes(g2O);
  if (g1.length !== 48 || g2.length !== 96) return "";
  ex.cabol_crypto_scratch_reset();
  var p1 = __cabolAllocWrite(g1), p2 = __cabolAllocWrite(g2);
  var n = ex.cabol_bls_fp12_size();
  var o = __cabolAllocOutOrNeg(n);
  if (o < 0) return "";
  return ex.cabol_bls_miller_loop(p1, p2, o) === 0
    ? __cabolToOcamlBytes(__cabolRead(o, n)) : "";
}
//Provides: cabol_wasm_crypto_bls_mul_ml_result
function cabol_wasm_crypto_bls_mul_ml_result(aO, bO) {
  var ex = __cabolCryptoOrThrow();
  var n = ex.cabol_bls_fp12_size();
  var a = __cabolOcamlBytes(aO), b = __cabolOcamlBytes(bO);
  if (a.length !== n || b.length !== n) return "";
  ex.cabol_crypto_scratch_reset();
  var pa = __cabolAllocWrite(a), pb = __cabolAllocWrite(b);
  var o = __cabolAllocOutOrNeg(n);
  if (o < 0) return "";
  return ex.cabol_bls_mul_ml_result(pa, pb, o) === 0
    ? __cabolToOcamlBytes(__cabolRead(o, n)) : "";
}
//Provides: cabol_wasm_crypto_bls_final_verify
function cabol_wasm_crypto_bls_final_verify(aO, bO) {
  var ex = __cabolCryptoOrThrow();
  var n = ex.cabol_bls_fp12_size();
  var a = __cabolOcamlBytes(aO), b = __cabolOcamlBytes(bO);
  if (a.length !== n || b.length !== n) return -1;
  ex.cabol_crypto_scratch_reset();
  return ex.cabol_bls_final_verify(__cabolAllocWrite(a), __cabolAllocWrite(b));
}
