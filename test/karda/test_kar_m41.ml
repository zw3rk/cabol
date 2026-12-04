(* M41 — retired route parity for both argument routes.

   FAM-1 RETIREMENT (ADDENDUM 12, lane 90 r26): the narrowing and
   script-argument compile routes (with their shared Leg_recogniser
   skeleton) are deleted. The tests below pin the live retired verdicts:
   every source on either retired surface refuses with the located
   KARD-SURFACE-RETIRED diagnostic naming its retired shape — before any
   leg diagnostic (no KARD-E2615/KARD-E2511) could run. *)

open OUnit2
open Cabol_karda

module Diag = Cabol_backend.Diagnostic

let contains_sub ~sub value =
  let length = String.length sub in
  let limit = String.length value - length in
  let rec loop index =
    index <= limit && (String.sub value index length = sub || loop (index + 1))
  in
  length = 0 || loop 0

(* FAM-1 RETIREMENT (ADDENDUM 12, lane 90 r26): read_project_file served
   only the deleted delegation-shape source-text match; gone with it. *)


(** FAM-1: every non-locked route is retired. A retired source produces no
    artifact; the outcome carries the located KARD-SURFACE-RETIRED refusal
    naming the retired shape and the locked forward surface. *)
let assert_retired ~shape label source =
  (

    let outcome = Surface.compile_located ~path:label source in
    assert_bool (label ^ ": retired source must not compile")
      (match outcome.artifacts with None -> true | Some _ -> false);
    match outcome.diagnostics with
    | [ diagnostic ] when diagnostic.Diag.severity = Diag.Error ->
        assert_equal ~msg:(label ^ ": retirement code") "KARD-SURFACE-RETIRED"
          diagnostic.Diag.code;
        assert_bool
          (label ^ ": retirement names the retired shape (" ^ shape ^ "): "
         ^ diagnostic.Diag.message)
          (contains_sub ~sub:shape diagnostic.Diag.message)
    | diagnostics ->
        assert_failure
          (Printf.sprintf "%s: expected exactly one Error diagnostic, got %d (%s)"
             label
             (List.length diagnostics)
             (String.concat "; " (List.map Diag.to_string diagnostics)))
  )

(* The two route success sources (same leg shapes: one signer membership). *)
let narrowing_success_src =
  "plutus: v3\nctx: ScriptContext\n\
   VaultDatum: [beneficiary: PaymentKeyHash]\n\
   s: Spending $ ctx`script\n\
   d: VaultDatum $ s`datum\n\
   require[\"claim\"] d`beneficiary in ctx`tx`signatories\n"

let script_argument_success_src =
  "plutus: v3\npurpose: spending\n\
   datum: [beneficiary: PaymentKeyHash]\n\
   redeemer: _\n\
   require[\"claim\"] datum`beneficiary in tx`signatories\n"

(* An unrecognised conjunct on each route (require predicate is a scalar). *)
let narrowing_refuse_src =
  "plutus: v3\nctx: ScriptContext\ns: Spending $ ctx`script\nrequire[\"x\"] 1\n"

let script_argument_refuse_src =
  (

    "plutus: v3\npurpose: spending\ndatum: _\nredeemer: _\nrequire[\"x\"] 1\n"
  )


(** + M41: both retired surfaces refuse at the shared front door — each
    source pins KARD-SURFACE-RETIRED naming its retired shape. *)


(* The two route success sources (same leg shapes: one signer membership). *)

let test_M41_leg_parity _ =
  (

    assert_retired ~shape:"narrowing surface" "m41-narrowing.karda"
      narrowing_success_src;
    assert_retired ~shape:"script-argument surface" "m41-script-arg.karda"
      script_argument_success_src;
    (* And an unrecognised conjunct on a retired route is retired before the
       skeleton's leg refusal runs — no KARD-E2615/KARD-E2511. *)
    assert_retired ~shape:"narrowing surface" "m41-narrowing-refuse.karda"
      narrowing_refuse_src;
    assert_retired ~shape:"script-argument surface" "m41-script-arg-refuse.karda"
      script_argument_refuse_src
  )


(** R reg_M41_shared_terminal_require — both retired routes refuse a
    two-require program at the shared front door, each naming its retired
    shape. *)
let reg_M41_shared_terminal_require _ =
  (

    let two_requires (route_header, signatories) =
      route_header ^ Printf.sprintf
          "require[\"a\"] \"ben\" in %s\n\
           require[\"b\"] \"amy\" in %s\n" signatories signatories
    in
    assert_retired ~shape:"narrowing surface" "m41-two-requires-na.karda"
      (two_requires
         ("plutus: v3\nctx: ScriptContext\ns: Spending $ ctx`script\n",
          "ctx`tx`signatories"));
    assert_retired ~shape:"script-argument surface" "m41-two-requires-sa.karda"
      (two_requires
         ("plutus: v3\npurpose: spending\ndatum: _\nredeemer: _\n",
          "tx`signatories"))
  )


(* FAM-1 RETIREMENT (ADDENDUM 12, lane 90 r26): the delegation-shape test
   pinned the deleted compile-half Leg_recogniser call sites (source-text
   match on the impl files); gone with the deleted internals. The parity
   tests above pin the live retired verdicts. *)

let suite =
  "karda M41 shared leg recogniser" >::: [
    "M41 leg parity on both routes" >:: test_M41_leg_parity;
    "reg_M41_shared_terminal_require" >:: reg_M41_shared_terminal_require;
    (* - n/a: consolidation has no new refusal; route refusals exercised
       above keep their pinned codes and wording. *)
  ]

let () = run_test_tt_main suite
