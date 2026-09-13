(* M43 — the E2216 composition holes are verified and named.

   The redeem-policy arm has exactly three unsupported compositions, and
   each refusal now names its own composition and the nearest lowering
   (documented-known; implementing them is not mechanical):
   1. sha256' + datum-projected deadline + an N-of-M threshold;
   2. exact redeemer message + a datum-projected deadline;
   3. redeemer message/sha256' + an N-of-M threshold.
   The implemented compositions (sha256' + datum deadline at the
   all-authorized threshold; N-of-M + a literal validity bound) stay green.

   Test law trio:
   - each hole refuses loudly with KARD-E2216 and its own named composition.
   + the neighbouring implemented compositions still lower.
   R reg_M43_threshold_composition pins the original review repro
     (message + N-of-M threshold) with its full refusal. *)

open OUnit2
open Cabol_karda
open Cabol_backend

module Diag = Cabol_backend.Diagnostic

let sole_error (outcome : Compile.compile_outcome) =
  assert_bool "no artifacts on E2216 refusal"
    (match outcome.artifacts with None -> true | Some _ -> false);
  match outcome.diagnostics with
  | [ diagnostic ] when diagnostic.severity = Diag.Error -> diagnostic
  | diagnostics ->
      assert_failure
        (Printf.sprintf "expected exactly one Error diagnostic, got %d (%s)"
           (List.length diagnostics)
           (String.concat "; " (List.map Diag.to_string diagnostics)))

let contains_sub ~sub value =
  let length = String.length sub in
  let limit = String.length value - length in
  let rec loop index =
    index <= limit && (String.sub value index length = sub || loop (index + 1))
  in
  length = 0 || loop 0

let digest = String.make 64 'a'

(** A sha256' hashlock program, optionally with an N-of-M threshold
    (signer_ok requires 2 of 3 instead of at-least-one). *)
let hashlock_program ~threshold_two ~datum_deadline =
  let count_test = if threshold_two then "count >= 2" else "count >= 3" in
  let validity =
    if datum_deadline then "tx`validity`from >= datum`deadline"
    else "tx`validity`from >= 1000"
  in
  String.concat "\n"
    [ "authorized: [\"a1\"; \"a2\"; \"a3\"]";
      "signed: authorized in tx`signatories";
      "flags: int' signed";
      "count: +/ flags";
      "signer_ok: " ^ count_test;
      "hash_ok: sha256' redeemer`message = \"" ^ digest ^ "\"";
      "unlocked: " ^ validity;
      "ok: signer_ok & hash_ok & unlocked";
      "require[\"claim\"] ok" ]

(** - M43 hole 1: sha256' + datum deadline + N-of-M threshold refuses,
    naming the composition. *)
let test_M43_sha256_datum_threshold_hole _ =
  let outcome =
    Surface.compile_located ~path:"m43-sha-datum-threshold.karda"
      (hashlock_program ~threshold_two:true ~datum_deadline:true)
  in
  let d = sole_error outcome in
  assert_equal "KARD-E2216" d.code;
  assert_bool "names the sha256 + datum deadline + threshold composition"
    (contains_sub
       ~sub:"sha256' + a datum-projected deadline + an N-of-M threshold"
       d.message)

(** - M43 hole 3: message + N-of-M threshold (no datum validity) refuses,
    naming the composition. *)
let test_M43_message_threshold_hole _ =
  let outcome =
    Surface.compile_located ~path:"m43-msg-threshold.karda"
      (String.concat "\n"
         [ "authorized: [\"a1\"; \"a2\"; \"a3\"]";
           "signed: authorized in tx`signatories";
           "flags: int' signed";
           "count: +/ flags";
           "signer_ok: count >= 2";
           "msg_ok: redeemer`message = \"hi\"";
           "ok: signer_ok & msg_ok";
           "require[\"x\"] ok" ])
  in
  let d = sole_error outcome in
  assert_equal "KARD-E2216" d.code;
  assert_bool "names the message + N-of-M threshold composition"
    (contains_sub
       ~sub:"composes a redeemer message or sha256' leg with an N-of-M threshold"
       d.message)

(** + M43: the implemented neighbouring compositions still lower —
    sha256' + literal validity, and the all-authorized hashlock. *)
let test_M43_implemented_compositions_still_lower _ =
  let plain_hashlock = hashlock_program ~threshold_two:false ~datum_deadline:false in
  let outcome =
    Surface.compile_located ~path:"m43-hashlock-ok.karda" plain_hashlock
  in
  assert_bool "all-authorized hashlock still lowers"
    (match outcome.artifacts with Some _ -> true | None -> false);
  let threshold_validity =
    String.concat "\n"
      [ "authorized: [\"a1\"; \"a2\"; \"a3\"]";
        "signed: authorized in tx`signatories";
        "flags: int' signed";
        "count: +/ flags";
        "signer_ok: count >= 2";
        "unlocked: tx`validity`from >= 1000";
        "ok: signer_ok & unlocked";
        "require[\"claim\"] ok" ]
  in
  let outcome2 =
    Surface.compile_located ~path:"m43-threshold-validity.karda"
      threshold_validity
  in
  assert_bool "N-of-M + literal validity still lowers"
    (match outcome2.artifacts with Some _ -> true | None -> false)

(** R reg_M43_threshold_composition — the review's repro (message + N-of-M
    threshold) with its full, composition-naming refusal. *)
let reg_M43_threshold_composition _ =
  let outcome =
    Surface.compile_located ~path:"reg-m43.karda"
      (String.concat "\n"
         [ "authorized: [\"a1\"; \"a2\"; \"a3\"]";
           "signed: authorized in tx`signatories";
           "flags: int' signed";
           "count: +/ flags";
           "signer_ok: count >= 2";
           "msg_ok: redeemer`message = \"hi\"";
           "ok: signer_ok & msg_ok";
           "require[\"x\"] ok" ])
  in
  let d = sole_error outcome in
  assert_equal "KARD-E2216" d.code;
  assert_equal Diag.Lowering d.origin;
  assert_bool "the refusal is the composition-naming sentence"
    (contains_sub ~sub:"is not yet lowered;" d.message);
  assert_bool "the refusal names the threshold alone as the alternative"
    (contains_sub ~sub:"the threshold lowers alone" d.message)

let suite =
  "karda M43 composition holes" >::: [
    "M43 sha256 + datum + threshold hole" >::
      test_M43_sha256_datum_threshold_hole;
    "M43 message + threshold hole" >:: test_M43_message_threshold_hole;
    "M43 implemented compositions still lower" >::
      test_M43_implemented_compositions_still_lower;
    "reg_M43_threshold_composition" >:: reg_M43_threshold_composition;
  ]

let () = run_test_tt_main suite
