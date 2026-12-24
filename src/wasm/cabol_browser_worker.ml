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

(* Install [globalThis.CabolWasmEngine] without any form of dynamic code
   evaluation: production is served under a strict HTTP
   [Content-Security-Policy] whose [script-src] allows
   ['wasm-unsafe-eval'] but not ['unsafe-eval'], so the previous
   eval-based installation raised an [EvalError] and killed
   the worker on boot. The object is built with [Js.Unsafe.obj] from
   genuine OCaml callbacks and installed with [Js.Unsafe.set] on the
   global object; unlike [pure_js_expr] none of this is marked pure, so
   js_of_ocaml cannot dead-code-eliminate the installation. JSON
   encoding/decoding goes through the global [JSON] object
   ([meth_call]), which needs no evaluation either. *)

let typeof_is (v : Js.Unsafe.any) (t : string) : bool =
  Js.to_string (Js.typeof v) = t

let json_of_any (v : Js.Unsafe.any) : string =
  if typeof_is v "undefined" then "{}"
  else
    let json = Js.Unsafe.get Js.Unsafe.global "JSON" in
    let r : Js.Unsafe.any = Js.Unsafe.meth_call json "stringify" [| v |] in
    if typeof_is r "undefined" then "{}"
    else Js.to_string (Js.Unsafe.coerce r)

let string_json (s : string) : string =
  json_of_any (Js.Unsafe.inject (Js.string s))

let parse_json (s : string) : Js.Unsafe.any =
  let json = Js.Unsafe.get Js.Unsafe.global "JSON" in
  Js.Unsafe.meth_call json "parse" [| Js.Unsafe.inject (Js.string s) |]

let params_json (opts : Js.Unsafe.any) : string =
  if typeof_is opts "undefined" || typeof_is opts "null" then "{}"
  else json_of_any opts

let typed_call (method_ : string) (lang : string) (source : string)
    (opts : Js.Unsafe.any) : Js.Unsafe.any =
  let req =
    Printf.sprintf "{\"method\":%s,\"lang\":%s,\"source\":%s,\"params\":%s}"
      (string_json method_) (string_json lang) (string_json source)
      (params_json opts)
  in
  parse_json (Cabol_browser_core.dispatch req)

let lang_source_cb (method_ : string) =
  Js.Unsafe.callback
    (fun (lang : Js.js_string Js.t) (source : Js.js_string Js.t)
         (opts : Js.Unsafe.any) ->
      typed_call method_ (Js.to_string lang) (Js.to_string source) opts)

let engine_js : Js.Unsafe.any =
  Js.Unsafe.obj
    [| ( "dispatch"
       , Js.Unsafe.inject
           (Js.wrap_callback (fun (s : Js.js_string Js.t) ->
                Js.string (Cabol_browser_core.dispatch (Js.to_string s)))) )
     ; ("compile", Js.Unsafe.inject (lang_source_cb "compile"))
     ; ("check", Js.Unsafe.inject (lang_source_cb "check"))
     ; ("eval", Js.Unsafe.inject (lang_source_cb "eval"))
     ; ("test", Js.Unsafe.inject (lang_source_cb "test"))
     ; ( "dapStep"
       , Js.Unsafe.inject
           (Js.Unsafe.callback (fun (req : Js.Unsafe.any) ->
                let r =
                  Printf.sprintf "{\"method\":\"dapStep\",\"params\":%s}"
                    (params_json req)
                in
                parse_json (Cabol_browser_core.dispatch r))) )
     ; ( "evalUplc"
       , Js.Unsafe.inject
           (Js.Unsafe.callback (fun (uplc : Js.js_string Js.t) ->
                let r =
                  Printf.sprintf
                    "{\"method\":\"evalUplc\",\"params\":{\"uplc\":%s}}"
                    (string_json (Js.to_string uplc))
                in
                parse_json (Cabol_browser_core.dispatch r))) )
    |]

let _ = Js.Unsafe.set Js.Unsafe.global "CabolWasmEngine" engine_js

(* CommonJS consumers ([require(bundle)] in Node): [module] is a
   wrapper-local, not a global, so reach it with a compile-time
   [js_expr] (emitted as a direct identifier test, never evaluated).
   Browsers/workers simply skip this branch. *)
let _ =
  let m : Js.Unsafe.any =
    Js.Unsafe.js_expr
      "(typeof module !== 'undefined' && module && module.exports) ? module : null"
  in
  (* [typeof null] is "object" in JS, so test null by identity. *)
  if not (typeof_is m "undefined"
          || Js.Unsafe.strict_equals m (Js.Unsafe.inject Js.null))
  then Js.Unsafe.set m "exports" engine_js

(* Web Worker message pump: JSON request string (or object) in, JSON
   response string out, exactly as the previous eval-based glue did. *)
let _ =
  let add_event_listener = Js.Unsafe.get Js.Unsafe.global "addEventListener" in
  let import_scripts = Js.Unsafe.get Js.Unsafe.global "importScripts" in
  if typeof_is add_event_listener "function"
     && typeof_is import_scripts "function"
  then
    let handler =
      Js.Unsafe.callback
        (fun (e : Js.Unsafe.any) ->
          let post s =
            ignore
              (Js.Unsafe.meth_call Js.Unsafe.global "postMessage"
                 [| Js.Unsafe.inject (Js.string s) |] : Js.Unsafe.any)
          in
          (* Wave-5A 1b: pre-dispatch decoding (e.g. [JSON.stringify]
             on a circular/BigInt payload) must not throw out of the
             handler and kill the worker silently; reply with a
             structured error instead. *)
          try
            let d : Js.Unsafe.any = Js.Unsafe.get e "data" in
            let s =
              if typeof_is d "string" then Js.to_string (Js.Unsafe.coerce d)
              else json_of_any d
            in
            post (Cabol_browser_core.dispatch s)
          with exn ->
            post
              (Printf.sprintf
                 "{\"ok\":false,\"error\":{\"kind\":\"internal\",\
                  \"message\":%s},\"diagnostics\":[]}"
                 (string_json (Printexc.to_string exn))))
    in
    (* [meth_call] on the global: a detached [fun_call] of
       [addEventListener] throws "Illegal invocation" in workers. *)
    ignore
      (Js.Unsafe.meth_call Js.Unsafe.global "addEventListener"
         [| Js.Unsafe.inject (Js.string "message")
          ; Js.Unsafe.inject handler |]
        : Js.Unsafe.any)
