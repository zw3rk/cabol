/* Thin OCaml stubs over libsecp256k1 (Bitcoin Core, nixpkgs 0.6.0)
   for the UPLC reference evaluator's secp256k1 builtins.
   All curve arithmetic is done by libsecp256k1 itself
   (secp256k1_ecdsa_verify / secp256k1_schnorrsig_verify); this file
   only marshals bytes and return codes. No cryptography is
   implemented here. */

#include <caml/mlvalues.h>
#include <caml/memory.h>
#include <caml/alloc.h>
#include <caml/fail.h>

#include <secp256k1.h>
#include <secp256k1_extrakeys.h>
#include <secp256k1_schnorrsig.h>

#include <string.h>

#define CODE_VALID 0
#define CODE_INVALID 1
#define CODE_INVALID_PUBKEY 2
#define CODE_INVALID_SIGNATURE 3

static secp256k1_context *cx = NULL;

static secp256k1_context *get_ctx(void) {
  if (cx == NULL) {
    cx = secp256k1_context_create(SECP256K1_CONTEXT_VERIFY);
    if (cx == NULL) caml_failwith("secp256k1: context_create failed");
  }
  return cx;
}

/* Lengths are enforced by the OCaml caller; the C side re-checks
   defensively and reports CODE_INVALID_SIGNATURE on any mismatch. */
CAMLprim value caml_secp256k1_ecdsa_verify(value pk, value msg, value sig) {
  CAMLparam3(pk, msg, sig);
  CAMLlocal1(result);
  secp256k1_context *ctx = get_ctx();
  secp256k1_pubkey pubkey;
  secp256k1_ecdsa_signature parsed;
  int code;
  if (caml_string_length(pk) != 33 || caml_string_length(msg) != 32 ||
      caml_string_length(sig) != 64) {
    CAMLreturn(Val_int(CODE_INVALID_SIGNATURE));
  }
  if (!secp256k1_ec_pubkey_parse(ctx, &pubkey,
                                   (const unsigned char *)String_val(pk), 33)) {
    CAMLreturn(Val_int(CODE_INVALID_PUBKEY));
  }
  if (!secp256k1_ecdsa_signature_parse_compact(
          ctx, &parsed, (const unsigned char *)String_val(sig))) {
    CAMLreturn(Val_int(CODE_INVALID_SIGNATURE));
  }
  code = secp256k1_ecdsa_verify(ctx, &parsed,
                                  (const unsigned char *)String_val(msg),
                                  &pubkey)
             ? CODE_VALID
             : CODE_INVALID;
  result = Val_int(code);
  CAMLreturn(result);
}

CAMLprim value caml_secp256k1_schnorr_verify(value pk, value msg, value sig) {
  CAMLparam3(pk, msg, sig);
  CAMLlocal1(result);
  secp256k1_context *ctx = get_ctx();
  secp256k1_xonly_pubkey pubkey;
  int code;
  if (caml_string_length(pk) != 32 || caml_string_length(sig) != 64) {
    CAMLreturn(Val_int(CODE_INVALID_SIGNATURE));
  }
  if (!secp256k1_xonly_pubkey_parse(ctx, &pubkey,
                                      (const unsigned char *)String_val(pk))) {
    CAMLreturn(Val_int(CODE_INVALID_PUBKEY));
  }
  code = secp256k1_schnorrsig_verify(ctx,
                                       (const unsigned char *)String_val(sig),
                                       (const unsigned char *)String_val(msg),
                                       caml_string_length(msg), &pubkey)
             ? CODE_VALID
             : CODE_INVALID;
  result = Val_int(code);
  CAMLreturn(result);
}
