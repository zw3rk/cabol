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
open Cabol_backend

module Diag = Cabol_backend.Diagnostic

let contains_sub ~sub value =
  let length = String.length sub in
  let limit = String.length value - length in
  let rec loop index =
    index <= limit && (String.sub value index length = sub || loop (index + 1))
  in
  length = 0 || loop 0

let read_project_file rel =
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

let sole_error_code message_map (outcome : Compile.compile_outcome) =
  assert_bool "no artifacts on refusal"
    (match outcome.artifacts with None -> true | Some _ -> false);
  match outcome.diagnostics with
  | [ diagnostic ] when diagnostic.severity = Diag.Error ->
      assert_bool
        ("message matches the shared wording: " ^ diagnostic.message)
        (message_map diagnostic.message);
      diagnostic.code
  | diagnostics ->
      assert_failure
        (Printf.sprintf "expected exactly one Error diagnostic, got %d (%s)"
           (List.length diagnostics)
           (String.concat "; " (List.map Diag.to_string diagnostics)))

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
  "plutus: v3\npurpose: spending\ndatum: _\nredeemer: _\nrequire[\"x\"] 1\n"

(** + M41: both surfaces recognize the same legs. *)
let test_M41_leg_parity _ =
  let compile label source =
    Surface.compile_located ~path:label source
  in
  List.iter
    (fun (label, source) ->
      let outcome = compile label source in
      match outcome.artifacts with
      | Some _ -> ()
      | None ->
          assert_failure
            (label ^ ": expected artifacts, got "
            ^ String.concat "; "
                (List.map Diag.to_string outcome.diagnostics)))
    [ ("m41-narrowing.karda", narrowing_success_src);
      ("m41-script-arg.karda", script_argument_success_src) ];
  (* And an unrecognised conjunct refuses per route with the skeleton's
     shape wording (route-specific code, shared message shape). *)
  let narrowing_outcome =
    compile "m41-narrowing-refuse.karda" narrowing_refuse_src
  in
  let narrowing_code =
    sole_error_code
      (fun message ->
        contains_sub
          ~sub:"the conjunct is not one of them"
          message)
      narrowing_outcome
  in
  assert_equal "KARD-E2615" narrowing_code;
  let script_argument_outcome =
    compile "m41-script-arg-refuse.karda" script_argument_refuse_src
  in
  let script_argument_code =
    sole_error_code
      (fun message -> contains_sub ~sub:"the conjunct is not one of them" message)
      script_argument_outcome
  in
  assert_equal "KARD-E2511" script_argument_code

(** R reg_M41_shared_terminal_require — both routes refuse a two-require
    program with the same shared wording (their own codes), proving the
    shared terminal_require runs on both. *)
let reg_M41_shared_terminal_require _ =
  let two_requires (route_header, signatories) =
    route_header ^ Printf.sprintf
        "require[\"a\"] \"ben\" in %s\n\
         require[\"b\"] \"amy\" in %s\n" signatories signatories
  in
  let outcome_a =
    Surface.compile_located ~path:"m41-two-requires-na.karda"
      (two_requires
         ("plutus: v3\nctx: ScriptContext\ns: Spending $ ctx`script\n",
          "ctx`tx`signatories"))
  in
  assert_equal "KARD-E2615"
    (sole_error_code
       (fun message ->
         contains_sub
           ~sub:"this route lowers exactly one require; several stated \
                 policies is a different program"
           message)
       outcome_a);
  let outcome_b =
    Surface.compile_located ~path:"m41-two-requires-sa.karda"
      (two_requires
         ("plutus: v3\npurpose: spending\ndatum: _\nredeemer: _\n",
          "tx`signatories"))
  in
  assert_equal "KARD-E2511"
    (sole_error_code
       (fun message ->
         contains_sub
           ~sub:"this route lowers exactly one require; several stated \
                 policies is a different program"
           message)
       outcome_b)

(** Shape: both impls delegate to the shared module. *)
let test_M41_delegation_shape _ =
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

let suite =
  "karda M41 shared leg recogniser" >::: [
    "M41 leg parity on both routes" >:: test_M41_leg_parity;
    "reg_M41_shared_terminal_require" >:: reg_M41_shared_terminal_require;
    "M41 delegation shape" >:: test_M41_delegation_shape;
    (* - n/a: consolidation has no new refusal; route refusals exercised
       above keep their pinned codes and wording. *)
  ]

let () = run_test_tt_main suite
