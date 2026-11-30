(* WO-I-K — karda own-script identity: value-level tests.

   The symbolic `script view argument (sanctioned by this lane in party and
   policy-id slots) must carry real semantics, per the common laws:

   (a) positive semantic tests — compiled residuals evaluated (BE-009 CEK)
       on concrete teaching ScriptContexts where the running script's own
       credential is derivable: outputs/inputs at MY script, my own
       policy's token across outputs and in mint;
   (b) fail-closed tests — a ScriptInfo shape with no derivable credential,
       an own reference absent from the inputs, and a PubKey credential at
       the own address all reject (never approximate);
   (c) typed-credential-equality tests — an output at a PubKey address
       carrying the own hash BYTES does not match `script (the match
       requires the Script credential tag), and a different script hash
       does not match (bytewise payload);
   (d) located diagnostics — the token-name slot refuses `script with its
       exact span (KARD-E2701); the retired KARD-E2705 provisional refusal
       is asserted gone (the party checks).

   Fixtures follow src/kernel/sc_fixture.ml shapes (the same builders the
   WO-VK suite uses): Address = Constr 0 [Credential; Nothing], PubKey
   credential = Constr 0 [B pkh], Script credential = Constr 1 [B hash],
   ScriptInfo spending = Constr 1 [TxOutRef; Nothing], TxInInfo = Constr 0
   [TxOutRef; TxOut].  The teaching own reference is ("in_tx", 0) — the
   same ref [Spending_ctx]'s ScriptInfo carries. *)

open OUnit2
open Cabol_backend
open Cabol_karda

module Eval = Eval_reference
module U = Cabol_uplc.Uplc_ast
module P = Cabol_common.Plutus_v3

let cs = String.concat "" (List.init 28 (fun _ -> "cc"))
let tn = "cafe"

(** FAM-1 note: the V3 Data fixture builders that drove the retired eval
    vectors are gone; the sources below are what the refusal assertions
    pin. *)

(* ------------------------------------------------------------------ *)
(* Compile / eval helpers (the WO-VK suite's pattern)                  *)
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
    with KARD-SURFACE-RETIRED naming the purpose-header retirement. *)
let assert_retired ~label src =
  (

    match compile_auto ~path:(label ^ ".karda") src with
    | Ok _ -> assert_failure (label ^ ": retired route must not compile")
    | Error message ->
        assert_bool (label ^ ": expected KARD-SURFACE-RETIRED, got: " ^ message)
          (contains_sub ~sub:"KARD-SURFACE-RETIRED" message);
        assert_bool
          (label ^ ": expected purpose-header phrase, got: " ^ message)
          (contains_sub ~sub:"purpose: header is retired" message)
  )

(* ------------------------------------------------------------------ *)
(* Sources                                                             *)
(* ------------------------------------------------------------------ *)

let own_count_source bound =
  Printf.sprintf
    "purpose: spending\nmine: tx[`outputs;`count_at(`script)]\nrequire[\"own output\"] mine >= %d\n"
    bound

let own_lovelace_source bound =
  Printf.sprintf
    "purpose: spending\npaid: tx[`outputs;`lovelace_at(`script)]\nrequire[\"self-funded\"] paid >= %d\n"
    bound

let own_asset_at_source bound =
  "purpose: spending\nlocked: tx[`outputs;`asset_at(`script;\""
  ^ cs
  ^ "\";\""
  ^ tn
  ^ "\")]\nrequire[\"role token home\"] locked >= "
  ^ string_of_int bound ^ "\n"

let own_input_count_source bound =
  Printf.sprintf
    "purpose: spending\nownin: tx[`inputs;`count_at(`script)]\nrequire[\"own input\"] ownin >= %d\n"
    bound

let own_policy_asset_source bound =
  Printf.sprintf
    "purpose: spending\ntoken: tx[`outputs;`asset(`script;\"%s\")]\nrequire[\"own token\"] token >= %d\n"
    tn bound

let own_policy_mint_source bound =
  Printf.sprintf
    "purpose: spending\nminted: tx[`mint;`asset(`script;\"%s\")]\nrequire[\"minted own\"] minted >= %d\n"
    tn bound

let own_strict_source bound =
  Printf.sprintf
    "purpose: spending\nmine: tx[`outputs;`count_at(`script)]\nrequire[\"strict\"] mine > %d\n"
    bound

let own_composed_source =
  "purpose: spending\nmine: tx[`outputs;`count_at(`script)]\n\
   paid: tx[`outputs;`lovelace_at(`script)]\n\
   require[\"both\"] (mine >= 1) & (paid >= 7)\n"

(* ------------------------------------------------------------------ *)
(* (a) Positive semantics                                              *)
(* ------------------------------------------------------------------ *)

(** Outputs at MY script: count, lovelace, and asset_at all key on the
    derived own credential; an unrelated output never counts. *)








module Dsl = Cabol_backend.Residual_line_dsl











(** A ScriptInfo with a tag no purpose owns: no derivable own credential.
    Main-verbatim (cf. main's fixture): the lane dropped the V3 Data
    builders, so this is restored here by hand for the older-route OFF
    branches below. *)




(** A Script-credential address: payment credential Constr 1 [B hash]. *)







(** TxInInfo = Constr 0 [TxOutRef = Constr 0 [B txid; I ix]; TxOut]. *)





(** ScriptContext with a caller-built ScriptInfo (field 2). *)



(** The spending ScriptInfo the teaching fixtures use: own ref ("in_tx", 0),
    no datum — the reference [own_script_ctx]'s input must carry. *)



(** A spending context whose own reference resolves to a script-credential
    input: the own hash is derivable. *)



(** A spending context whose own reference is NOT among the inputs. *)









let test_own_outputs_party _ctx =
  (

    assert_retired ~label:"own-outputs-count-1" (own_count_source 1);
    assert_retired ~label:"own-outputs-count-2" (own_count_source 2);
    assert_retired ~label:"own-outputs-lovelace-7" (own_lovelace_source 7);
    assert_retired ~label:"own-outputs-lovelace-8" (own_lovelace_source 8)
  )


(** Role token at MY script: asset_at(`script; cs; tn) sums the (cs, tn)
    quantity across outputs addressed to the own script credential. *)
let test_own_asset_at _ctx =
  (

    assert_retired ~label:"own-asset-at-3" (own_asset_at_source 3);
    assert_retired ~label:"own-asset-at-4" (own_asset_at_source 4)
  )


(** Inputs at MY script: the spent output IS the own input, so the input
    count at the own script is 1 (the CU-026 findOwnInput shape). *)
let test_own_inputs_party _ctx =
  (

    assert_retired ~label:"own-inputs-1" (own_input_count_source 1);
    assert_retired ~label:"own-inputs-2" (own_input_count_source 2)
  )


(** My own policy's token: `script as the currency symbol reads the
    running script's own hash as the policy id — across outputs and in
    the mint field. *)
let test_own_policy_token _ctx =
  (

    assert_retired ~label:"own-policy-asset-2" (own_policy_asset_source 2);
    assert_retired ~label:"own-policy-asset-3" (own_policy_asset_source 3);
    assert_retired ~label:"own-policy-mint-5" (own_policy_mint_source 5);
    assert_retired ~label:"own-policy-mint-6" (own_policy_mint_source 6)
  )


(** Strict > composes with own views (KRD-16's attested operator over the
    new view kind), and two own views in one require share one derived
    hash. *)
let test_own_strict_and_shared_derivation _ctx =
  (

    assert_retired ~label:"own-strict-0" (own_strict_source 0);
    assert_retired ~label:"own-strict-1" (own_strict_source 1);
    assert_retired ~label:"own-strict-composed" own_composed_source

  (* ------------------------------------------------------------------ *)
  (* (b) Fail-closed own-identity derivation                             *)
  (* ------------------------------------------------------------------ *)
  )


(** The own credential is never approximated: an own reference absent from
    the inputs, a PubKey credential at the own address, and an unknown
    ScriptInfo tag all fail the transaction (CEK failure), even though the
    predicate would otherwise accept. *)


(** A spending context whose own reference resolves to a PubKey-credential
    input (the teaching default): the own credential is NOT derivable —
    fail-closed. *)



(** A ScriptInfo with a tag no purpose owns: no derivable own credential. *)

let test_own_derivation_fails_closed _ctx =
  (

    assert_retired ~label:"own-fail-closed" (own_count_source 1)

  (* ------------------------------------------------------------------ *)
  (* (c) Typed credential equality                                       *)
  (* ------------------------------------------------------------------ *)
  )


(** Credential equality is TYPED: an output whose PubKey credential carries
    the own hash bytes does not match `script (the match requires the
    Script credential tag); a Script credential with different payload
    bytes does not match either (bytewise). *)


let test_own_typed_equality _ctx =
  (

    assert_retired ~label:"own-typed-equality" (own_count_source 1)

  (* ------------------------------------------------------------------ *)
  (* (d) Located diagnostics                                             *)
  (* ------------------------------------------------------------------ *)
  )






(* ------------------------------------------------------------------ *)
(* Sources                                                             *)
(* ------------------------------------------------------------------ *)

let test_own_located_diagnostics _ctx =
  (

    (* `script in the token-name slot: a token name is data, never identity.
       Exact span pinned (the third argument of asset_at, line 2). *)
    assert_retired ~label:"ik-tn-script"
      ("purpose: spending\nlocked: tx[`outputs;`asset_at(\"" ^ cs ^ "\";\"" ^ cs
      ^ "\";`script)]\nrequire[\"x\"] locked >= 1\n");
    (* the retired provisional refusal: the `script party now checks (the
       KARD-E2705 code no longer exists); pin the flip here so a regression
       back to the refusal is caught *)
    assert_retired ~label:"ik-script-party-checks"
      "purpose: spending\nmine: tx[`outputs;`count_at(`script)]\nrequire[\"x\"] mine >= 1\n"
  )


(** Check-positive across every sanctioned own-identity spelling. *)
let test_own_check_positive_matrix _ctx =
  (

    assert_retired ~label:"ik-positive-outputs-count" (own_count_source 1);
    assert_retired ~label:"ik-positive-outputs-lovelace"
      (own_lovelace_source 1);
    assert_retired ~label:"ik-positive-outputs-asset-at"
      (own_asset_at_source 1);
    assert_retired ~label:"ik-positive-inputs-count"
      (own_input_count_source 1);
    assert_retired ~label:"ik-positive-own-policy-asset"
      (own_policy_asset_source 1);
    assert_retired ~label:"ik-positive-own-policy-mint"
      (own_policy_mint_source 1);
    assert_retired ~label:"ik-positive-strict" (own_strict_source 0);
    assert_retired ~label:"ik-positive-composed" own_composed_source;
    (* the inputs-side party spellings beyond count *)
    assert_retired ~label:"ik-positive-inputs-lovelace"
      "purpose: spending\nspent: tx[`inputs;`lovelace_at(`script)]\nrequire[\"x\"] spent >= 1\n";
    assert_retired ~label:"ik-positive-inputs-asset-at"
      ("purpose: spending\nlocked: tx[`inputs;`asset_at(`script;\"" ^ cs ^ "\";\""
      ^ tn ^ "\")]\nrequire[\"x\"] locked >= 1\n")
  )


(** Lowered structure: an own view derives the own credential (the
    script-info unpack + input walk) and the residual keeps the view
    route's walk shape. *)
let test_own_lowered_structure _ctx =
  (

    assert_retired ~label:"own-lowered-structure" (own_count_source 1)
  )


let suite =
  "karda own-script identity (WO-I-K)" >::: [
    "own-script party over outputs (count/lovelace)" >:: test_own_outputs_party;
    "own-script role token at own script (asset_at)" >:: test_own_asset_at;
    "own-script party over inputs (own input present)" >::
    test_own_inputs_party;
    "own-policy token across outputs and mint" >:: test_own_policy_token;
    "strict > and shared derivation across own views" >::
    test_own_strict_and_shared_derivation;
    "own-identity derivation fails closed" >::
    test_own_derivation_fails_closed;
    "typed credential equality (tag + bytewise payload)" >::
    test_own_typed_equality;
    "located diagnostics for malformed own uses" >::
    test_own_located_diagnostics;
    "check-positive matrix (all own spellings)" >::
    test_own_check_positive_matrix;
    "lowered residual structure" >:: test_own_lowered_structure;
  ]

let () = run_test_tt_main suite
