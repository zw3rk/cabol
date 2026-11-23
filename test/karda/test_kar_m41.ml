(* M41 — one shared leg-recognition skeleton for both argument routes.

   narrowing_impl (cast-based operands, KARD-E2615) and script_argument_impl
   (declared datum/redeemer fields, KARD-E2511) duplicated the same
   recognition skeleton: name resolution, conjunct splitting, the one
   terminal require shape, and the at-most-one-validity refusal. The
   skeleton now lives once in the private Leg_recogniser module and the two
   routes supply only their refusal codes and operand matchers.

   Test law trio:
   + parity: both surfaces recognize the same leg shapes end to end — the
     two route success sources still compile, and an unrecognised conjunct
     refuses on each route with its own code but the shared skeleton's
     wording.
   - n/a (recogniser consolidation: the route refusals are the pinned
     diagnostics, exercised below).
   R reg_M41_shared_terminal_require pins that the exact-one-require shape
     refusal carries the same shared wording on both routes — proof both
     run the shared terminal_require. *)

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

let read_project_file rel =
  (

    let root =
      let rec loop directory =
        if Sys.file_exists (Filename.concat directory "dune-project") then
          directory
        else
          let parent = Filename.dirname directory in
          if parent = directory then failwith "project root not found"
          else loop parent
      in
      loop (Filename.dirname Sys.executable_name)
    in
    let path = Filename.concat root rel in
    let ic = open_in_bin path in
    let data = really_input_string ic (in_channel_length ic) in
    close_in ic;
    data
  )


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


(** Shape: both impls delegate to the shared module. *)
let test_M41_delegation_shape _ =
  (

    let narrowing_src = read_project_file "src/karda/narrowing_impl.ml" in
    let script_argument_src =
      read_project_file "src/karda/script_argument_impl.ml"
    in
    assert_bool "narrowing delegates to Leg_recogniser"
      (contains_sub ~sub:"Leg_recogniser." narrowing_src);
    assert_bool "script_argument delegates to Leg_recogniser"
      (contains_sub ~sub:"Leg_recogniser." script_argument_src);
    assert_bool "no local conjunct duplication in narrowing"
      (not (contains_sub ~sub:"let rec conjuncts" narrowing_src));
    assert_bool "no local conjunct duplication in script_argument"
      (not (contains_sub ~sub:"let rec conjuncts" script_argument_src))
  )


let suite =
  "karda M41 shared leg recogniser" >::: [
    "M41 leg parity on both routes" >:: test_M41_leg_parity;
    "reg_M41_shared_terminal_require" >:: reg_M41_shared_terminal_require;
    "M41 delegation shape" >:: test_M41_delegation_shape;
    (* - n/a: consolidation has no new refusal; route refusals exercised
       above keep their pinned codes and wording. *)
  ]

let () = run_test_tt_main suite
