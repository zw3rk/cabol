(** Browser entrypoint for the unified 5-language engine (Lane C Part 2).

    Registers, on [globalThis]:

    - [CabolWasmEngine.dispatch(jsonRequestString) -> jsonResponseString]
    - typed methods [compile] / [check] / [eval] / [test] / [dapStep]
      (thin JSON adapters over the same dispatch core)
    - [module.exports] when loaded as CommonJS

    and, when running inside a Web Worker, a standard
    [self.onmessage] / [self.postMessage] handler: each message is a
    JSON request string (or a structured-cloneable request object)
    and the reply is the JSON response string.

    All semantics live in [Cabol_browser_core]; this file is only the
    JS binding layer. In Node.js the worker-global check is false and
    only the [CabolWasmEngine] global is installed. *)

open Js_of_ocaml

(* ── Crypto provider override (Wave 2) ────────────────────────────────
   Install, before any request is served, a [Crypto_provider] backed
   by the standalone [cabol_crypto.wasm] module through the
   [cabol_wasm_crypto_*] hooks in [browser_stubs.js] (23 hooks:
   6 hashes, 3 verifiers, 5 G1 ops, 5 G2 ops, shared equal, 3 pairing
   ops; compress/uncompress share the canonical hook, G1/G2 equal
   share the length-dispatched hook). BLS point hooks return empty
   bytes on invalid encoding; the wrappers below map that to
   [Invalid_encoding]. Verifier hooks return the Wasm integer codes
   (1 valid / 0 invalid / -1 length / -2 malformed signature /
   -3 malformed public key); lengths and ranges were pre-checked by
   [Eval_reference], so -1 cannot occur here. *)

(* The JS hooks operate on JS strings (charCode = byte), so the
   externals are declared over [string] -- js_of_ocaml passes OCaml
   [bytes] as wrapper objects ({t,c,l}), never as JS strings, while
   [string] values arrive as genuine JS strings. [bs]/[sb] convert
   at the provider seam below. *)

external js_sha2_256 : string -> string = "cabol_wasm_crypto_sha2_256"
external js_sha3_256 : string -> string = "cabol_wasm_crypto_sha3_256"
external js_keccak_256 : string -> string = "cabol_wasm_crypto_keccak_256"
external js_blake2b_256 : string -> string = "cabol_wasm_crypto_blake2b_256"
external js_blake2b_224 : string -> string = "cabol_wasm_crypto_blake2b_224"
external js_ripemd_160 : string -> string = "cabol_wasm_crypto_ripemd_160"

external js_verify_ed25519 : string -> string -> string -> int
  = "cabol_wasm_crypto_verify_ed25519"

external js_verify_ecdsa : string -> string -> string -> int
  = "cabol_wasm_crypto_verify_ecdsa_secp256k1"

external js_verify_schnorr : string -> string -> string -> int
  = "cabol_wasm_crypto_verify_schnorr_secp256k1"

external js_g1_add : string -> string -> string = "cabol_wasm_crypto_bls_g1_add"
external js_g1_neg : string -> string = "cabol_wasm_crypto_bls_g1_neg"

external js_g1_scalar_mul : string -> string -> string
  = "cabol_wasm_crypto_bls_g1_scalar_mul"

external js_g1_canonical : string -> string
  = "cabol_wasm_crypto_bls_g1_canonical"

external js_g1_hash_to_group : string -> string -> string
  = "cabol_wasm_crypto_bls_g1_hash_to_group"

external js_g2_add : string -> string -> string = "cabol_wasm_crypto_bls_g2_add"
external js_g2_neg : string -> string = "cabol_wasm_crypto_bls_g2_neg"

external js_g2_scalar_mul : string -> string -> string
  = "cabol_wasm_crypto_bls_g2_scalar_mul"

external js_g2_canonical : string -> string
  = "cabol_wasm_crypto_bls_g2_canonical"

external js_g2_hash_to_group : string -> string -> string
  = "cabol_wasm_crypto_bls_g2_hash_to_group"

external js_bls_equal : string -> string -> int = "cabol_wasm_crypto_bls_equal"

external js_miller_loop : string -> string -> string
  = "cabol_wasm_crypto_bls_miller_loop"

external js_mul_ml_result : string -> string -> string
  = "cabol_wasm_crypto_bls_mul_ml_result"

external js_final_verify : string -> string -> int
  = "cabol_wasm_crypto_bls_final_verify"

let bs (b : bytes) : string = Bytes.to_string b
let sb (s : string) : bytes = String.to_bytes s
let hash_of f b = sb (f (bs b))

let point_result expected_len b =
  if Bytes.length b = expected_len then Ok b
  else Error Cabol_backend.Crypto_provider.Invalid_encoding

let ml_result b =
  if Bytes.length b > 0 then Ok b
  else Error Cabol_backend.Crypto_provider.Invalid_encoding

let equal_result code =
  match code with
  | 1 -> Ok true
  | 0 -> Ok false
  | _ -> Error Cabol_backend.Crypto_provider.Invalid_encoding

let status_of_code = function
  | 1 -> Cabol_backend.Crypto_provider.Valid
  | 0 -> Cabol_backend.Crypto_provider.Invalid
  | -3 -> Cabol_backend.Crypto_provider.Invalid_pubkey
  | _ -> Cabol_backend.Crypto_provider.Invalid_signature

let wasm_crypto_provider : Cabol_backend.Crypto_provider.t =
  let open Cabol_backend.Crypto_provider in
  {
    sha2_256 = hash_of js_sha2_256;
    sha3_256 = hash_of js_sha3_256;
    blake2b_256 = hash_of js_blake2b_256;
    blake2b_224 = hash_of js_blake2b_224;
    keccak_256 = hash_of js_keccak_256;
    ripemd_160 = hash_of js_ripemd_160;
    verify_ed25519 =
      (fun ~pk ~msg ~signature -> js_verify_ed25519 (bs pk) (bs msg) (bs signature) = 1);
    verify_ecdsa_secp256k1 =
      (fun ~pk ~msg ~signature ->
        status_of_code (js_verify_ecdsa (bs pk) (bs msg) (bs signature)));
    verify_schnorr_secp256k1 =
      (fun ~pk ~msg ~signature ->
        status_of_code (js_verify_schnorr (bs pk) (bs msg) (bs signature)));
    bls_g1_add = (fun a b -> point_result 48 (sb (js_g1_add (bs a) (bs b))));
    bls_g1_neg = (fun a -> point_result 48 (sb (js_g1_neg (bs a))));
    bls_g1_scalar_mul =
      (fun n a ->
        point_result 48 (sb (js_g1_scalar_mul (bs (scalar_to_be32 n)) (bs a))));
    bls_g1_equal = (fun a b -> equal_result (js_bls_equal (bs a) (bs b)));
    bls_g1_canonical = (fun a -> point_result 48 (sb (js_g1_canonical (bs a))));
    bls_g1_hash_to_group =
      (fun msg dst -> point_result 48 (sb (js_g1_hash_to_group (bs msg) (bs dst))));
    bls_g2_add = (fun a b -> point_result 96 (sb (js_g2_add (bs a) (bs b))));
    bls_g2_neg = (fun a -> point_result 96 (sb (js_g2_neg (bs a))));
    bls_g2_scalar_mul =
      (fun n a ->
        point_result 96 (sb (js_g2_scalar_mul (bs (scalar_to_be32 n)) (bs a))));
    bls_g2_equal = (fun a b -> equal_result (js_bls_equal (bs a) (bs b)));
    bls_g2_canonical = (fun a -> point_result 96 (sb (js_g2_canonical (bs a))));
    bls_g2_hash_to_group =
      (fun msg dst -> point_result 96 (sb (js_g2_hash_to_group (bs msg) (bs dst))));
    bls_miller_loop = (fun a b -> ml_result (sb (js_miller_loop (bs a) (bs b))));
    bls_mul_ml_result = (fun a b -> ml_result (sb (js_mul_ml_result (bs a) (bs b))));
    bls_final_verify =
      (fun a b ->
        match js_final_verify (bs a) (bs b) with
        | 1 -> Ok true
        | 0 -> Ok false
        | _ -> Error Zero_ml_result);
  }

let _ = Cabol_backend.Crypto_provider.install wasm_crypto_provider

let dispatch_js =
  Js.wrap_callback (fun (s : Js.js_string Js.t) ->
      Js.string (Cabol_browser_core.dispatch (Js.to_string s)))

let _ = Js.Unsafe.set Js.Unsafe.global "__cabol_dispatch" dispatch_js

(* [eval_string], not [pure_js_expr]: the latter is marked pure and
   js_of_ocaml dead-code-eliminates it when its value is unused, which
   silently dropped the whole engine installation below. *)
let _ =
  Js.Unsafe.eval_string
    {js|
(globalThis.CabolWasmEngine = {
  dispatch: function (s) { return globalThis.__cabol_dispatch(String(s)); },
  compile: function (lang, source, opts) {
    return JSON.parse(globalThis.__cabol_dispatch(JSON.stringify(
      {method: 'compile', lang: lang, source: source, params: opts || {}})));
  },
  check: function (lang, source, opts) {
    return JSON.parse(globalThis.__cabol_dispatch(JSON.stringify(
      {method: 'check', lang: lang, source: source, params: opts || {}})));
  },
  eval: function (lang, source, opts) {
    return JSON.parse(globalThis.__cabol_dispatch(JSON.stringify(
      {method: 'eval', lang: lang, source: source, params: opts || {}})));
  },
  test: function (lang, source, opts) {
    return JSON.parse(globalThis.__cabol_dispatch(JSON.stringify(
      {method: 'test', lang: lang, source: source, params: opts || {}})));
  },
  dapStep: function (req) {
    return JSON.parse(globalThis.__cabol_dispatch(JSON.stringify(
      {method: 'dapStep', params: req || {}})));
  },
  evalUplc: function (uplc) {
    return JSON.parse(globalThis.__cabol_dispatch(JSON.stringify(
      {method: 'evalUplc', params: {uplc: String(uplc)}})));
  }
});
if (typeof module !== 'undefined' && module && module.exports) {
  module.exports = globalThis.CabolWasmEngine;
}
if (typeof addEventListener === 'function' &&
    typeof importScripts === 'function') {
  addEventListener('message', function (e) {
    var d = e.data;
    var s = (typeof d === 'string') ? d : JSON.stringify(d);
    postMessage(globalThis.__cabol_dispatch(s));
  });
}
|js}
