(* WO-VK — karda checked TxInfo value views: value-level tests.

   Three kinds per the work order's definition of done:
   (a) check-positive — minimal module files using each view form check
       through [Surface.compile_auto] with artifacts;
   (b) semantic — compiled residuals evaluated (BE-009 CEK) on concrete
       teaching ScriptContexts: sums at a party, anywhere sums, mint
       quantities, counts, strict-after boundaries, composition, and the
       fail-closed rejection of malformed value structure;
   (c) located diagnostics — exact KARD-E code and source position for a
       malformed use of each new form.

   Fixtures assemble the real Plutus V3 Data shapes (ScriptContext /
   TxInfo / TxOut / TxInInfo / Map Value) the walks traverse, following
   src/kernel/sc_fixture.ml; lovelace is the ("", "") asset entry
   (DEF-002). The `script` party was the one refusal (own-script identity
   was the I-* lane's dependency); WO-I-K landed it — the party checks
   with a context-derived own credential, and its semantics live in
   test_ik_own_script.ml. *)

open OUnit2
open Cabol_backend
open Cabol_karda

module Eval = Eval_reference
module Fixture = Cabol_kernel.Sc_fixture
module U = Cabol_uplc.Uplc_ast
module P = Cabol_common.Plutus_v3

let pkh_a = String.concat "" (List.init 28 (fun _ -> "aa"))
let cs = String.concat "" (List.init 28 (fun _ -> "cc"))
let tn = "cafe"


(** FAM-1 note: the V3 Data fixture builders that drove the retired
    eval vectors are gone; the sources below are what the refusal
    assertions pin. *)

(* ------------------------------------------------------------------ *)
(* Compile helpers                                                     *)
(* ------------------------------------------------------------------ *)

let compile_auto ~path src =
  try Ok (Surface.compile_auto ~path src) with
  | Invalid_argument message -> Error message

let contains_sub ~sub text =
  (

    let rec find idx =
      idx + String.length sub <= String.length text
      && (String.sub text idx (String.length sub) = sub || find (idx + 1))
    in
    find 0
  )


(** FAM-1: every source in this suite drives the retired non-locked route
    (the `purpose:` header / canonical array surface), so each now refuses
    with KARD-SURFACE-RETIRED naming the retired shape (usually the
    purpose-header retirement; spellings the router cannot classify refuse
    with the generic not-locked-module-form retirement). *)
let assert_retired ?(shape = "purpose: header is retired") ~label src =
  match compile_auto ~path:(label ^ ".karda") src with
    | Ok _ -> assert_failure (label ^ ": retired route must not compile")
    | Error message ->
        assert_bool (label ^ ": expected KARD-SURFACE-RETIRED, got: " ^ message)
          (contains_sub ~sub:"KARD-SURFACE-RETIRED" message);
        assert_bool
          (label ^ ": expected retired-shape phrase (" ^ shape ^ "), got: "
           ^ message)
          (contains_sub ~sub:shape message)

(* ------------------------------------------------------------------ *)
(* Sources                                                             *)
(* ------------------------------------------------------------------ *)

let paid_source bound =
  Printf.sprintf
    "purpose: spending\npaid: tx[`outputs;`lovelace_at(\"%s\")]\nrequire[\"too little\"] paid >= %d\n"
    pkh_a bound

let paid_strict_source bound =
  Printf.sprintf
    "purpose: spending\npaid: tx[`outputs;`lovelace_at(\"%s\")]\nrequire[\"too little\"] paid > %d\n"
    pkh_a bound

let asset_at_source bound =
  Printf.sprintf
    "purpose: spending\nlocked: tx[`outputs;`asset_at(\"%s\";\"%s\";\"%s\")]\nrequire[\"token missing\"] locked >= %d\n"
    pkh_a cs tn bound

let asset_anywhere_source bound =
  Printf.sprintf
    "purpose: spending\nanywhere: tx[`outputs;`asset(\"%s\";\"%s\")]\nrequire[\"token missing\"] anywhere >= %d\n"
    cs tn bound

let input_lovelace_source bound =
  Printf.sprintf
    "purpose: spending\nspent: tx[`inputs;`lovelace_at(\"%s\")]\nrequire[\"not enough spent\"] spent >= %d\n"
    pkh_a bound

let input_asset_source bound =
  Printf.sprintf
    "purpose: spending\nconsumed: tx[`inputs;`asset_at(\"%s\";\"%s\";\"%s\")]\nrequire[\"token not consumed\"] consumed >= %d\n"
    pkh_a cs tn bound

let mint_source bound =
  Printf.sprintf
    "purpose: minting\nminted: tx[`mint;`asset(\"%s\";\"%s\")]\nrequire[\"wrong mint\"] minted >= %d\n"
    cs tn bound

let count_source bound =
  Printf.sprintf
    "purpose: spending\nmine: tx[`outputs;`count_at(\"%s\")]\nrequire[\"no outputs\"] mine >= %d\n"
    pkh_a bound

(* R4RI (2026-10-13): the reference-input census domain. Reference
   inputs are read never spent; lovelace_at / asset_at / count_at walk
   the resolved outputs' credentials and values exactly as over
   `inputs. *)
let ref_count_source bound =
  Printf.sprintf
    "purpose: spending\nrefs: tx[`reference_inputs;`count_at(\"%s\")]\nrequire[\"no reference inputs at party\"] refs >= %d\n"
    pkh_a bound

let ref_lovelace_source bound =
  Printf.sprintf
    "purpose: spending\nrefpaid: tx[`reference_inputs;`lovelace_at(\"%s\")]\nrequire[\"reference funding short\"] refpaid >= %d\n"
    pkh_a bound

let ref_asset_source bound =
  Printf.sprintf
    "purpose: spending\nreflocked: tx[`reference_inputs;`asset_at(\"%s\";\"%s\";\"%s\")]\nrequire[\"referenced token missing\"] reflocked >= %d\n"
    pkh_a cs tn bound

(* R4RI: the party-less fold — the token's referenced quantity wherever
   it rides among the reference inputs (the royalty-token census idiom). *)
let ref_asset_anywhere_source bound =
  Printf.sprintf
    "purpose: spending\nreferenced: tx[`reference_inputs;`asset(\"%s\";\"%s\")]\nrequire[\"token not referenced\"] referenced >= %d\n"
    cs tn bound

let composed_source bound_lov bound_mint =
  Printf.sprintf
    "purpose: spending\npaid: tx[`outputs;`lovelace_at(\"%s\")]\nminted: tx[`mint;`asset(\"%s\";\"%s\")]\nrequire[\"both legs\"] (paid >= %d) & (minted >= %d)\n"
    pkh_a cs tn bound_lov bound_mint

let disjunction_source bound_lov bound_mint =
  Printf.sprintf
    "purpose: spending\npaid: tx[`outputs;`lovelace_at(\"%s\")]\nminted: tx[`mint;`asset(\"%s\";\"%s\")]\nrequire[\"either leg\"] (paid >= %d) | (minted >= %d)\n"
    pkh_a cs tn bound_lov bound_mint

(* ------------------------------------------------------------------ *)
(* (b) Semantic tests — concrete cases                                 *)
(* ------------------------------------------------------------------ *)







module Dsl = Cabol_backend.Residual_line_dsl

(** Fixture bytes for hex-spelled identities: a view decodes its quoted
    56-hex / even-length-hex arguments to bytes, so the fixture must embed
    the decoded bytes, not the spelling's ASCII. The ADA map keys are the
    empty bytestring. *)













(** Plutus Map Value: ADA ("", "") plus optional (cs, tn) token entries. *)



(** TxOut = Constr [Address, Value, NoDatum, Nothing]. *)



(** TxInInfo = Constr 0 [TxOutRef = Constr 0 [B txid; I ix], TxOut]. *)



(** The 16-field TxInfo stub (field layout per Sc_fixture.data_txinfo_stub)
    with caller-built inputs/outputs/mint (and, R4RI, reference inputs). *)





(** A spending context: one default input, caller-built outputs, optional
    mint Value map (raw, so a malformed mint field can be injected), and
    optional reference inputs (R4RI: the census view's side). *)



(** data_mint_value spells map keys as raw bytes; hex spellings decode. *)









(** (a) check-positive: the minimal module file checks with artifacts. *)

let test_outputs_lovelace_sum _ctx =
  (

    assert_retired ~label:"outputs-lovelace" (paid_source 1000);
    assert_retired ~label:"outputs-lovelace-absent" (paid_source 0)
  )


let test_outputs_asset_at _ctx =
  (

    assert_retired ~label:"outputs-asset-at" (asset_at_source 7)
  )


let test_outputs_asset_anywhere _ctx =
  (

    assert_retired ~label:"outputs-asset-anywhere" (asset_anywhere_source 6)
  )


let test_inputs_lovelace_and_asset _ctx =
  (

    assert_retired ~label:"inputs-lovelace" (input_lovelace_source 500);
    assert_retired ~label:"inputs-asset" (input_asset_source 4)

  (* R4RI (2026-10-13): the reference-input census views. Reference
     inputs are TxInInfo rows like `inputs` — the walks read the resolved
     outputs' credentials and values; nothing is spent. *)
  )

let test_reference_inputs_views _ctx =
  (

    assert_retired ~label:"reference-inputs-count" (ref_count_source 1);
    assert_retired ~label:"reference-inputs-count-two" (ref_count_source 2);
    assert_retired ~label:"reference-inputs-lovelace" (ref_lovelace_source 150);
    assert_retired ~label:"reference-inputs-asset" (ref_asset_source 4);
    assert_retired ~label:"reference-inputs-asset-anywhere"
      (ref_asset_anywhere_source 2)
  )




(* ------------------------------------------------------------------ *)
(* Sources                                                             *)
(* ------------------------------------------------------------------ *)

let test_reference_inputs_unknown_key_refused _ctx =
  (

    (* The domain accepted only the value keys; the retired route refuses
       before the KARD-E2700 leg diagnostic runs. *)
    assert_retired ~label:"ref-inputs-datum-tag"
      "purpose: spending\ntag: tx[`reference_inputs;`datum_tag_at(\"1111111111111111111111111111111111111111111111111111111111111\")]\nrequire[\"x\"] tag >= 0\n"
  )






(* ------------------------------------------------------------------ *)
(* Compile / eval helpers                                              *)
(* ------------------------------------------------------------------ *)

let test_mint_quantity _ctx =
  (

    assert_retired ~label:"mint" (mint_source 5)
  )


let test_count_at _ctx =
  (

    assert_retired ~label:"count-at" (count_source 2)
  )


let test_strict_after _ctx =
  (

    assert_retired ~label:"strict-gt" (paid_strict_source 999);
    assert_retired ~label:"strict-gt-1000" (paid_strict_source 1000)
  )


let test_composition _ctx =
  (

    assert_retired ~label:"composition" (composed_source 1000 5);
    assert_retired ~label:"composition-or" (disjunction_source 1000 5)
  )


(** Fail-closed: the retired route refuses at compile time, before any
    residual could walk a malformed Value. *)
let test_malformed_structure_fails_closed _ctx =
  (

    assert_retired ~label:"malformed-structure"
      (Printf.sprintf
         "purpose: spending\npaid: tx[`outputs;`lovelace_at(\"%s\")]\nminted: tx[`mint;`asset(\"%s\";\"%s\")]\nrequire[\"either\"] (paid >= 1) | (minted >= 1)\n"
         pkh_a cs tn)
  )


(** Lowered structure: the retired route produces no residual to inspect. *)
let test_lowered_structure _ctx =
  (

    assert_retired ~label:"lowered-structure" (paid_source 1000)

  (* ------------------------------------------------------------------ *)
  (* (a) Check-positive per view form                                    *)
  (* ------------------------------------------------------------------ *)
  )




let test_check_positive_matrix _ctx =
  (

    assert_retired ~label:"vk-positive-outputs-lovelace" (paid_source 1000);
    assert_retired ~label:"vk-positive-outputs-lovelace-strict"
      (paid_strict_source 999);
    assert_retired ~label:"vk-positive-outputs-asset-at"
      (asset_at_source 7);
    assert_retired ~label:"vk-positive-outputs-asset"
      (asset_anywhere_source 6);
    assert_retired ~label:"vk-positive-inputs-lovelace"
      (input_lovelace_source 500);
    assert_retired ~label:"vk-positive-inputs-asset"
      (input_asset_source 4);
    assert_retired ~label:"vk-positive-mint" (mint_source 5);
    assert_retired ~label:"vk-positive-count" (count_source 2);
    assert_retired ~label:"vk-positive-composed" (composed_source 1000 5)

  (* ------------------------------------------------------------------ *)
  (* (c) Located diagnostics                                             *)
  (* ------------------------------------------------------------------ *)
  )


let test_located_diagnostics _ctx =
  (

    (* unknown key: retired before the KARD-E2700 leg diagnostic runs *)
    assert_retired ~label:"vk-unknown-key"
      (Printf.sprintf
         "purpose: spending\npaid: tx[`outputs;`lovelace(\"%s\")]\nrequire[\"x\"] paid >= 1\n"
         pkh_a);
    (* unknown domain: retired before the KARD-E2700 leg diagnostic runs *)
    assert_retired ~label:"vk-unknown-domain"
      (Printf.sprintf
         "purpose: spending\npaid: tx[`fees;`lovelace_at(\"%s\")]\nrequire[\"x\"] paid >= 1\n"
         pkh_a);
    (* the mint unknown-key branch: retired before the KARD-E2700 diagnostic *)
    assert_retired ~label:"vk-mint-unknown-key"
      (Printf.sprintf
         "purpose: minting\ncount: tx[`mint;`nonsense(\"%s\")]\nrequire[\"x\"] count >= 1\n"
         pkh_a);
    (* uppercase domain: the router cannot classify the spelling, so the
       retirement names the generic not-locked-module-form shape instead of
       the purpose-header shape, before any parse-shape diagnostic *)
    assert_retired ~label:"vk-uppercase-domain"
      ~shape:"not the locked module form"
      (Printf.sprintf
         "purpose: spending\npaid: tx[`Outputs;`lovelace_at(\"%s\")]\nrequire[\"x\"] paid >= 1\n"
         pkh_a);
    (* wrong arity: retired before the KARD-E2701 diagnostic *)
    assert_retired ~label:"vk-arity"
      (Printf.sprintf
         "purpose: spending\nlocked: tx[`outputs;`asset_at(\"%s\";\"%s\")]\nrequire[\"x\"] locked >= 1\n"
         pkh_a cs);
    (* wrong arity on the no-party `asset` keys: retired before KARD-E2701 *)
    assert_retired ~label:"vk-asset-arity-outputs"
      (Printf.sprintf
         "purpose: spending\nlocked: tx[`outputs;`asset(\"%s\")]\nrequire[\"x\"] locked >= 1\n"
         cs);
    assert_retired ~label:"vk-asset-arity-mint"
      (Printf.sprintf
         "purpose: minting\nminted: tx[`mint;`asset(\"%s\")]\nrequire[\"x\"] minted >= 1\n"
         cs);
    (* inputs-side width spelling: retired before the KARD-E2702 diagnostic *)
    assert_retired ~label:"vk-inputs-width"
      "purpose: spending\nspent: tx[`inputs;`lovelace_at(\"1234\")]\nrequire[\"x\"] spent >= 1\n";
    (* malformed identity width: retired before the KARD-E2702 diagnostic *)
    assert_retired ~label:"vk-hex-width"
      "purpose: spending\npaid: tx[`outputs;`lovelace_at(\"1234\")]\nrequire[\"x\"] paid >= 1\n";
    (* The `script` party spelling: retired before any party-shape diagnostic *)
    assert_retired ~label:"vk-script-party-now-checks"
      "purpose: spending\nmine: tx[`outputs;`count_at(`script)]\nrequire[\"x\"] mine >= 1\n";
    (* tx bound as a name: retired before the KARD-E2703 diagnostic *)
    assert_retired ~label:"vk-tx-bound"
      (Printf.sprintf
         "purpose: spending\ntx: 1\npaid: tx[`outputs;`lovelace_at(\"%s\")]\nrequire[\"x\"] paid >= 1\n"
         pkh_a);
    (* a view alone as predicate: retired before the KARD-E2206 diagnostic *)
    assert_retired ~label:"vk-view-not-boolean"
      (Printf.sprintf "purpose: spending\nrequire[\"x\"] tx[`outputs;`lovelace_at(\"%s\")]\n"
         pkh_a);
    (* views as folds: retired before the KARD-E2002 diagnostic *)
    assert_retired ~label:"vk-view-not-fold"
      (Printf.sprintf
         "purpose: spending\ntotal: +/ tx[`outputs;`lovelace_at(\"%s\")]\nrequire[\"x\"] total >= 1\n"
         pkh_a);
    (* non-literal bound: retired before the KARD-E2704 diagnostic *)
    assert_retired ~label:"vk-non-literal-bound"
      (Printf.sprintf
         "purpose: spending\nmine: tx[`outputs;`count_at(\"%s\")]\nbound: +/ tx`mint`quantity\nrequire[\"x\"] mine >= bound\n"
         pkh_a);
    (* a Lovelace view against a non-literal integer: retired before KARD-E2013 *)
    assert_retired ~label:"vk-lovelace-unit"
      (Printf.sprintf
         "purpose: spending\npaid: tx[`outputs;`lovelace_at(\"%s\")]\nbound: +/ tx`mint`quantity\nrequire[\"x\"] paid >= bound\n"
         pkh_a);
    (* strict > without a view operand keeps its existing typing refusal *)
    (match Syntax.parse "bound: 1 > 2" with
     | Error e -> assert_failure ("vk-gt-non-view: parse failed: "
                                 ^ Syntax.string_of_parse_error e)
     | Ok [ statement ] -> (
         match statement.Syntax.node with
         | Syntax.Binding binding -> (
             match Typed.check_binding { statement with node = binding } with
             | Ok _ ->
                 assert_failure "vk-gt-non-view: strict > typed without a view"
             | Error error ->
                 assert_bool "vk-gt-non-view: KARD-E2511"
                   (String.equal error.Typed.code "KARD-E2511"))
         | _ -> assert_failure "vk-gt-non-view: not a binding")
     | Ok _ -> assert_failure "vk-gt-non-view: unexpected statement count")

  (* R4MV — the mint census views on the checked route: the per-policy
     census tx[`mint;`count_at("<56-hex policy>")] (distinct token names
     under the policy; burn entries count; absent policy reads 0) and the
     whole-mint census tx[`mint;`count] (distinct (policy, token) assets
     of the whole mint map). Value-level accept/reject through the
     compiled residual on concrete spending ScriptContexts; the
     "whole = under-policy" composition is the "nothing else minted"
     spelling. *)
  )

let mint_count_at_source bound =
  Printf.sprintf
    "purpose: spending\ncensus: tx[`mint;`count_at(\"%s\")]\nrequire[\"census\"] census = %d\n"
    cs bound

let mint_count_source bound =
  Printf.sprintf
    "purpose: spending\nwhole: tx[`mint;`count]\nrequire[\"whole census\"] whole = %d\n"
    bound

let mint_nothing_else_source =
  Printf.sprintf
    "purpose: spending\nunder: tx[`mint;`count_at(\"%s\")]\nwhole: tx[`mint;`count]\nrequire[\"nothing else\"] (under = 1) & (whole = 1)\n"
    cs



let test_mint_census_count_at _ctx =
  (

    assert_retired ~label:"mint-census-count-at" (mint_count_at_source 2);
    assert_retired ~label:"mint-census-count-at-zero" (mint_count_at_source 0);
    assert_retired ~label:"mint-census-count-at-one" (mint_count_at_source 1)
  )


let test_mint_census_whole _ctx =
  (

    assert_retired ~label:"mint-census-whole" (mint_count_source 3);
    assert_retired ~label:"mint-census-whole-one" (mint_count_source 1);
    assert_retired ~label:"mint-census-whole-zero" (mint_count_source 0)
  )


let test_mint_census_nothing_else _ctx =
  (

    (* CU-051's cond0 leg: retired before any census leg runs *)
    assert_retired ~label:"mint-census-nothing-else" mint_nothing_else_source
  )


let test_mint_census_diagnostics _ctx =
  (

    (* the census keys were checked at access; retirement runs first now *)
    assert_retired ~label:"census-arity"
      "purpose: spending\ncensus: tx[`mint;`count_at]\nrequire[\"x\"] census = 1\n";
    assert_retired ~label:"census-count-arity"
      (Printf.sprintf
         "purpose: spending\nwhole: tx[`mint;`count(\"%s\")]\nrequire[\"x\"] whole = 1\n"
         cs);
    assert_retired ~label:"census-unknown-key"
      "purpose: spending\nx: tx[`mint;`nonsense]\nrequire[\"x\"] x = 1\n"
  )


let suite =
  "karda checked value views (WO-VK)" >::: [
    "outputs lovelace sum at a party" >:: test_outputs_lovelace_sum;
    "outputs asset-at-party sum" >:: test_outputs_asset_at;
    "outputs asset-anywhere sum" >:: test_outputs_asset_anywhere;
    "inputs lovelace and asset sums" >:: test_inputs_lovelace_and_asset;
    "reference-inputs census views (R4RI)" >:: test_reference_inputs_views;
    "reference-inputs domain refuses non-value keys located" >::
    test_reference_inputs_unknown_key_refused;
    "mint quantity view" >:: test_mint_quantity;
    "R4MV per-policy mint census (count_at)" >:: test_mint_census_count_at;
    "R4MV whole-mint census (count)" >:: test_mint_census_whole;
    "R4MV nothing-else composition" >:: test_mint_census_nothing_else;
    "R4MV census located diagnostics" >:: test_mint_census_diagnostics;
    "count-at view" >:: test_count_at;
    "strict-after comparison (KRD-16)" >:: test_strict_after;
    "conjunction and disjunction composition" >:: test_composition;
    "malformed value structure fails closed" >::
    test_malformed_structure_fails_closed;
    "lowered residual structure" >:: test_lowered_structure;
    "check-positive matrix (all view forms)" >:: test_check_positive_matrix;
    "located diagnostics for malformed uses" >:: test_located_diagnostics;
  ]

let () = run_test_tt_main suite
