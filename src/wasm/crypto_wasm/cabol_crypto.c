/* cabol_crypto.c — standalone-Wasm C facade over the established crypto
   libraries backing CABOL's native reference evaluator
   (src/backend/eval_reference.ml):

     - hashes + RIPEMD-160: digestif 1.3.0 C primitives (src-c/native),
       the same code Cabol_common.Sha256 calls natively. SHA3-256 uses
       FIPS-202 padding 0x06; Keccak-256 uses legacy padding 0x01.
     - Ed25519: HACL* (Hacl_Ed25519_verify), as Hacl_star natively.
     - ECDSA / BIP-340 Schnorr secp256k1: libsecp256k1 0.6.0 with the
       extrakeys + schnorrsig modules, as src/backend/secp256k1_stubs.c.
     - BLS12-381 (all 17 Plutus V3/PV11 builtins): blst built with
       -D__BLST_NO_ASM__ (portable C), as ocamlPackages.bls12-381 natively.

   ABI: every argument is a byte offset into linear memory. Hashes write
   the digest to `out` and return nothing. Verifiers return 1 (valid),
   0 (invalid) or a negative code mirroring Eval_reference's Step_fail
   distinctions:
     -1  wrong argument length
     -2  malformed signature (ECDSA: r/s >= n or unparsable)
     -3  malformed public key (unparsable / not on curve)
   BLS point inputs/outputs are compressed encodings (G1 48 bytes,
   G2 96 bytes). BLS functions return 0 on success, -1 on invalid input
   (bad encoding, off-curve, wrong subgroup, DST > 255 bytes), except
   *_equal (1/0/-1) and cabol_bls_final_verify (1 equal after final
   exponentiation, 0 unequal, -1 zero MlResult — matching
   Eval_reference's "zero MlResult" Step_fail). Scalars for
   *_scalar_mul are 32-byte big-endian Fr elements (the caller reduces
   modulo r, exactly as Eval_reference's Fr.of_z does).

   Memory: cabol_crypto_scratch_* is a JS-facing bump region — call
   cabol_crypto_scratch_reset() before each top-level call, allocate
   inputs/outputs with cabol_crypto_scratch_alloc(), and read outputs
   before the next reset. C-internal malloc (libsecp256k1 contexts)
   uses a separate never-freed bump heap, only used for the lazily
   created verify contexts.

   No multiScalarMul: Eval_reference/pluc PV11 has no such builtin in
   this tree's Uplc_ast, so no ABI entry is exposed for it. */

#include <stddef.h>
#include <stdint.h>
#include <string.h>

#include "blst.h"
#include "Hacl_Ed25519.h"
#include "sha256.h"
#include "sha3.h"
#include "blake2b.h"
#include "ripemd160.h"
#include "secp256k1.h"
#include "secp256k1_extrakeys.h"
#include "secp256k1_schnorrsig.h"

/* ------------------------------------------------------------------ */
/* libc shims (only linked in the -nostdlib clang build; emcc's libc  */
/* provides these, guarded by CABOL_CRYPTO_NOSTDLIB).                 */
/* ------------------------------------------------------------------ */
#ifdef CABOL_CRYPTO_NOSTDLIB
static unsigned char cabol_heap[32u << 20];
static size_t cabol_heap_used = 0;

void *malloc(size_t n) {
  size_t start = (cabol_heap_used + 15u) & ~(size_t)15u;
  if (start + n > sizeof(cabol_heap)) return NULL;
  cabol_heap_used = start + n;
  return cabol_heap + start;
}
void *calloc(size_t nmemb, size_t size) {
  size_t n = nmemb * size;
  void *p = malloc(n ? n : 1);
  if (p) memset(p, 0, n);
  return p;
}
void *realloc(void *ptr, size_t n) {
  void *p = malloc(n);
  if (p && ptr) memcpy(p, ptr, n); /* sizes here are small/append-only */
  return p;
}
void free(void *ptr) { (void)ptr; /* bump heap: contexts live forever */ }
void explicit_bzero(void *p, size_t n) { memset(p, 0, n); }
void *memcpy(void *dst, const void *src, size_t n) {
  unsigned char *d = dst; const unsigned char *s = src; size_t i;
  for (i = 0; i < n; i++) d[i] = s[i];
  return dst;
}
void *memmove(void *dst, const void *src, size_t n) {
  unsigned char *d = dst; const unsigned char *s = src; size_t i;
  if (d < s) { for (i = 0; i < n; i++) d[i] = s[i]; }
  else { for (i = n; i > 0; i--) d[i - 1] = s[i - 1]; }
  return dst;
}
void *memset(void *dst, int c, size_t n) {
  unsigned char *d = dst; size_t i;
  for (i = 0; i < n; i++) d[i] = (unsigned char)c;
  return dst;
}
int memcmp(const void *a, const void *b, size_t n) {
  const unsigned char *x = a, *y = b; size_t i;
  for (i = 0; i < n; i++) if (x[i] != y[i]) return (int)x[i] - (int)y[i];
  return 0;
}
/* libsecp256k1 default callbacks (USE_EXTERNAL_DEFAULT_CALLBACKS):
   illegal-argument / internal-error paths must never fire (callers
   pre-check lengths and ranges exactly as Eval_reference does);
   trap (wasm unreachable) if one somehow does. abort/fprintf/stderr
   shims satisfy the remaining stdio references from CHECK sites. */
void secp256k1_default_illegal_callback_fn(const char *str, void *data) {
  (void)str; (void)data; __builtin_trap();
}
void secp256k1_default_error_callback_fn(const char *str, void *data) {
  (void)str; (void)data; __builtin_trap();
}
void abort(void) { __builtin_trap(); }
void exit(int code) { (void)code; __builtin_trap(); }
int atexit(void (*fn)(void)) { (void)fn; return 0; }
#include <stdio.h>
static unsigned char cabol_stderr_obj[64];
FILE *const stderr = (FILE *)cabol_stderr_obj;
int fprintf(FILE *stream, const char *fmt, ...) {
  (void)stream; (void)fmt; return 0;
}
#endif

/* ------------------------------------------------------------------ */
/* JS-facing scratch bump allocator.                                   */
/* ------------------------------------------------------------------ */
static unsigned char cabol_scratch[1u << 20];
static size_t cabol_scratch_used = 0;

int cabol_crypto_scratch_ptr(void) { return (int)(uintptr_t)cabol_scratch; }
int cabol_crypto_scratch_size(void) { return (int)sizeof(cabol_scratch); }
void cabol_crypto_scratch_reset(void) { cabol_scratch_used = 0; }
int cabol_crypto_scratch_alloc(int n) {
  size_t start = (cabol_scratch_used + 15u) & ~(size_t)15u;
  if (n < 0 || start + (size_t)n > sizeof(cabol_scratch)) return -1;
  cabol_scratch_used = start + (size_t)n;
  return (int)(uintptr_t)(cabol_scratch + start);
}

static const uint8_t *bytes_at(int ptr) {
  return (const uint8_t *)(uintptr_t)ptr;
}
static uint8_t *bytes_out(int ptr) { return (uint8_t *)(uintptr_t)ptr; }

/* ------------------------------------------------------------------ */
/* Hashes (digestif primitives — identical to native Sha256 module).   */
/* ------------------------------------------------------------------ */
void cabol_sha2_256(int msg, int msg_len, int out) {
  struct sha256_ctx ctx;
  digestif_sha256_init(&ctx);
  digestif_sha256_update(&ctx, (uint8_t *)bytes_at(msg), (uint32_t)msg_len);
  digestif_sha256_finalize(&ctx, bytes_out(out));
}

void cabol_sha3_256(int msg, int msg_len, int out) {
  struct sha3_ctx ctx;
  digestif_sha3_init(&ctx, 256);
  digestif_sha3_update(&ctx, (uint8_t *)bytes_at(msg), (uint32_t)msg_len);
  digestif_sha3_finalize(&ctx, bytes_out(out), 0x06);
}

void cabol_keccak_256(int msg, int msg_len, int out) {
  struct sha3_ctx ctx;
  digestif_sha3_init(&ctx, 256);
  digestif_sha3_update(&ctx, (uint8_t *)bytes_at(msg), (uint32_t)msg_len);
  digestif_sha3_finalize(&ctx, bytes_out(out), 0x01);
}

static void blake2b_digest(int msg, int msg_len, int out, size_t outlen) {
  struct blake2b_ctx ctx;
  digestif_blake2b_init_with_outlen_and_key(&ctx, outlen, NULL, 0);
  digestif_blake2b_update(&ctx, (uint8_t *)bytes_at(msg), (uint32_t)msg_len);
  digestif_blake2b_finalize(&ctx, bytes_out(out));
}
void cabol_blake2b_256(int msg, int msg_len, int out) {
  blake2b_digest(msg, msg_len, out, 32);
}
void cabol_blake2b_224(int msg, int msg_len, int out) {
  blake2b_digest(msg, msg_len, out, 28);
}

void cabol_ripemd_160(int msg, int msg_len, int out) {
  struct rmd160_ctx ctx;
  digestif_rmd160_init(&ctx);
  digestif_rmd160_update(&ctx, (uint8_t *)bytes_at(msg), (uint32_t)msg_len);
  digestif_rmd160_finalize(&ctx, bytes_out(out));
}

/* ------------------------------------------------------------------ */
/* Signatures. Pre-checks mirror Eval_reference exactly (see header).  */
/* ------------------------------------------------------------------ */
static const uint8_t secp_n_be[32] = {
    0xff, 0xff, 0xff, 0xff, 0xff, 0xff, 0xff, 0xff,
    0xff, 0xff, 0xff, 0xff, 0xff, 0xff, 0xff, 0xfe,
    0xba, 0xae, 0xdc, 0xe6, 0xaf, 0x48, 0xa0, 0x3b,
    0xbf, 0xd2, 0x5e, 0x8c, 0xd0, 0x36, 0x41, 0x41};

static int be32_geq(const uint8_t *a, const uint8_t *b) {
  int i;
  for (i = 0; i < 32; i++) {
    if (a[i] != b[i]) return a[i] > b[i];
  }
  return 1;
}
static int be32_is_zero(const uint8_t *a) {
  int i;
  for (i = 0; i < 32; i++)
    if (a[i]) return 0;
  return 1;
}
/* s > n/2  <=>  s >= (n/2)+1; n is odd, low-S bound is floor(n/2). */
static int be32_gt_half_n(const uint8_t *s) {
  static const uint8_t half_n_be[32] = {
      0x7f, 0xff, 0xff, 0xff, 0xff, 0xff, 0xff, 0xff,
      0xff, 0xff, 0xff, 0xff, 0xff, 0xff, 0xff, 0xff,
      0x5d, 0x57, 0x6e, 0x73, 0x57, 0xa4, 0x50, 0x1d,
      0xbf, 0xe9, 0x2f, 0x46, 0x68, 0x1b, 0x20, 0xa0};
  int i;
  for (i = 0; i < 32; i++) {
    if (s[i] != half_n_be[i]) return s[i] > half_n_be[i];
  }
  return 0;
}

int cabol_verify_ed25519(int pk, int pk_len, int msg, int msg_len, int sig,
                         int sig_len) {
  if (pk_len != 32 || sig_len != 64) return -1;
  return Hacl_Ed25519_verify((uint8_t *)bytes_at(pk), (uint32_t)msg_len,
                              (uint8_t *)bytes_at(msg),
                              (uint8_t *)bytes_at(sig))
             ? 1
             : 0;
}

static secp256k1_context *cabol_secp_ctx(void) {
  static secp256k1_context *ctx = NULL;
  if (!ctx) ctx = secp256k1_context_create(SECP256K1_CONTEXT_VERIFY);
  return ctx;
}

int cabol_verify_ecdsa_secp256k1(int pk, int pk_len, int msg, int msg_len,
                                 int sig, int sig_len) {
  const uint8_t *r, *s;
  secp256k1_context *ctx;
  secp256k1_pubkey pubkey;
  secp256k1_ecdsa_signature parsed;
  if (pk_len != 33) return -1;
  if (msg_len != 32) return -1;
  if (sig_len != 64) return -1;
  r = bytes_at(sig);
  s = bytes_at(sig) + 32;
  if (be32_geq(r, secp_n_be) || be32_geq(s, secp_n_be)) return -2;
  if (be32_is_zero(r) || be32_is_zero(s)) return 0;
  if (be32_gt_half_n(s)) return 0;
  ctx = cabol_secp_ctx();
  if (!ctx) return -3;
  if (!secp256k1_ec_pubkey_parse(ctx, &pubkey, bytes_at(pk), 33)) return -3;
  if (!secp256k1_ecdsa_signature_parse_compact(ctx, &parsed, bytes_at(sig)))
    return -2;
  return secp256k1_ecdsa_verify(ctx, &parsed, bytes_at(msg), &pubkey) ? 1 : 0;
}

int cabol_verify_schnorr_secp256k1(int pk, int pk_len, int msg, int msg_len,
                                   int sig, int sig_len) {
  secp256k1_context *ctx;
  secp256k1_xonly_pubkey pubkey;
  if (pk_len != 32) return -1;
  if (sig_len != 64) return -1;
  ctx = cabol_secp_ctx();
  if (!ctx) return -3;
  if (!secp256k1_xonly_pubkey_parse(ctx, &pubkey, bytes_at(pk))) return -3;
  return secp256k1_schnorrsig_verify(ctx, bytes_at(sig), bytes_at(msg),
                                      (size_t)msg_len, &pubkey)
             ? 1
             : 0;
}

/* ------------------------------------------------------------------ */
/* BLS12-381 (blst). Point inputs are compressed; subgroup membership  */
/* is checked on decode exactly as ocaml bls12-381's                  */
/* of_compressed_bytes_opt does (uncompress + in_g1/in_g2).            */
/* ------------------------------------------------------------------ */
static int g1_decode(int in, blst_p1 *out) {
  blst_p1_affine aff;
  if (blst_p1_uncompress(&aff, bytes_at(in)) != BLST_SUCCESS) return -1;
  blst_p1_from_affine(out, &aff);
  if (!blst_p1_in_g1(out)) return -1;
  return 0;
}
static int g2_decode(int in, blst_p2 *out) {
  blst_p2_affine aff;
  if (blst_p2_uncompress(&aff, bytes_at(in)) != BLST_SUCCESS) return -1;
  blst_p2_from_affine(out, &aff);
  if (!blst_p2_in_g2(out)) return -1;
  return 0;
}

int cabol_bls_g1_add(int a, int b, int out) {
  blst_p1 x, y, r;
  if (g1_decode(a, &x) || g1_decode(b, &y)) return -1;
  blst_p1_add_or_double(&r, &x, &y); /* complete add, as native dadd */
  blst_p1_compress(bytes_out(out), &r);
  return 0;
}
int cabol_bls_g1_neg(int a, int out) {
  blst_p1 x;
  if (g1_decode(a, &x)) return -1;
  blst_p1_cneg(&x, 1);
  blst_p1_compress(bytes_out(out), &x);
  return 0;
}
/* ABI scalars are big-endian; blst_p*_mult takes little-endian. */
static void be_to_le32(const uint8_t *be, uint8_t *le) {
  int i;
  for (i = 0; i < 32; i++) le[i] = be[31 - i];
}
int cabol_bls_g1_scalar_mul(int scalar, int a, int out) {
  blst_p1 x, r;
  uint8_t le[32];
  if (g1_decode(a, &x)) return -1;
  be_to_le32(bytes_at(scalar), le);
  blst_p1_mult(&r, &x, le, 256);
  blst_p1_compress(bytes_out(out), &r);
  return 0;
}
int cabol_bls_g1_equal(int a, int b) {
  blst_p1 x, y;
  if (g1_decode(a, &x) || g1_decode(b, &y)) return -1;
  return blst_p1_is_equal(&x, &y) ? 1 : 0;
}
int cabol_bls_g1_compress(int a, int out) {
  blst_p1 x;
  if (g1_decode(a, &x)) return -1;
  blst_p1_compress(bytes_out(out), &x);
  return 0;
}
int cabol_bls_g1_uncompress(int a, int out) {
  /* Validate (encoding + subgroup) and emit canonical compressed form. */
  return cabol_bls_g1_compress(a, out);
}
int cabol_bls_g1_hash_to_group(int msg, int msg_len, int dst, int dst_len,
                               int out) {
  blst_p1 r;
  if (dst_len < 0 || dst_len > 255) return -1;
  blst_hash_to_g1(&r, bytes_at(msg), (size_t)msg_len, bytes_at(dst),
                  (size_t)dst_len, NULL, 0);
  blst_p1_compress(bytes_out(out), &r);
  return 0;
}

int cabol_bls_g2_add(int a, int b, int out) {
  blst_p2 x, y, r;
  if (g2_decode(a, &x) || g2_decode(b, &y)) return -1;
  blst_p2_add_or_double(&r, &x, &y);
  blst_p2_compress(bytes_out(out), &r);
  return 0;
}
int cabol_bls_g2_neg(int a, int out) {
  blst_p2 x;
  if (g2_decode(a, &x)) return -1;
  blst_p2_cneg(&x, 1);
  blst_p2_compress(bytes_out(out), &x);
  return 0;
}
int cabol_bls_g2_scalar_mul(int scalar, int a, int out) {
  blst_p2 x, r;
  uint8_t le[32];
  if (g2_decode(a, &x)) return -1;
  be_to_le32(bytes_at(scalar), le);
  blst_p2_mult(&r, &x, le, 256);
  blst_p2_compress(bytes_out(out), &r);
  return 0;
}
int cabol_bls_g2_equal(int a, int b) {
  blst_p2 x, y;
  if (g2_decode(a, &x) || g2_decode(b, &y)) return -1;
  return blst_p2_is_equal(&x, &y) ? 1 : 0;
}
int cabol_bls_g2_compress(int a, int out) {
  blst_p2 x;
  if (g2_decode(a, &x)) return -1;
  blst_p2_compress(bytes_out(out), &x);
  return 0;
}
int cabol_bls_g2_uncompress(int a, int out) {
  return cabol_bls_g2_compress(a, out);
}
int cabol_bls_g2_hash_to_group(int msg, int msg_len, int dst, int dst_len,
                               int out) {
  blst_p2 r;
  if (dst_len < 0 || dst_len > 255) return -1;
  blst_hash_to_g2(&r, bytes_at(msg), (size_t)msg_len, bytes_at(dst),
                  (size_t)dst_len, NULL, 0);
  blst_p2_compress(bytes_out(out), &r);
  return 0;
}

/* ------------------------------------------------------------------ */
/* Pairing. MlResult is the raw blst_fp12 element (576 bytes).         */
/* ------------------------------------------------------------------ */
int cabol_bls_fp12_size(void) { return (int)sizeof(blst_fp12); }

int cabol_bls_miller_loop(int g1, int g2, int out) {
  blst_p1_affine p;
  blst_p2_affine q;
  blst_fp12 r;
  if (blst_p1_uncompress(&p, bytes_at(g1)) != BLST_SUCCESS) return -1;
  if (blst_p2_uncompress(&q, bytes_at(g2)) != BLST_SUCCESS) return -1;
  blst_miller_loop(&r, &q, &p);
  memcpy(bytes_out(out), &r, sizeof(r));
  return 0;
}

int cabol_bls_mul_ml_result(int a, int b, int out) {
  blst_fp12 x, y, r;
  memcpy(&x, bytes_at(a), sizeof(x));
  memcpy(&y, bytes_at(b), sizeof(y));
  blst_fp12_mul(&r, &x, &y);
  memcpy(bytes_out(out), &r, sizeof(r));
  return 0;
}

int cabol_bls_final_verify(int a, int b) {
  blst_fp12 x, y, gx, gy;
  static const unsigned char zero[sizeof(blst_fp12)] = {0};
  memcpy(&x, bytes_at(a), sizeof(x));
  memcpy(&y, bytes_at(b), sizeof(y));
  if (memcmp(&x, zero, sizeof(x)) == 0 || memcmp(&y, zero, sizeof(y)) == 0)
    return -1; /* Eval_reference: Step_fail "zero MlResult" */
  blst_final_exp(&gx, &x);
  blst_final_exp(&gy, &y);
  return blst_fp12_is_equal(&gx, &gy) ? 1 : 0;
}
