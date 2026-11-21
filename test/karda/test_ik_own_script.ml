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
  if !Surface.retirement_enabled then (

    let rec find idx =
      idx + String.length sub <= String.length text
      && (String.sub text idx (String.length sub) = sub || find (idx + 1))
    in
    find 0
  ) else (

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
  if !Surface.retirement_enabled then (

    match compile_auto ~path:(label ^ ".karda") src with
    | Ok _ -> assert_failure (label ^ ": retired route must not compile")
    | Error message ->
        assert_bool (label ^ ": expected KARD-SURFACE-RETIRED, got: " ^ message)
          (contains_sub ~sub:"KARD-SURFACE-RETIRED" message);
        assert_bool
          (label ^ ": expected purpose-header phrase, got: " ^ message)
          (contains_sub ~sub:"purpose: header is retired" message)
  ) else (

    (* Retirement OFF: the older route runs as on main — it compiles, or
       refuses with its own legacy diagnostic, but never retires. Callers
       with main counterparts pin the exact legacy behaviour in their own
       OFF branches; this generic pin covers the lane-new callers. *)
    (match compile_auto ~path:(label ^ ".karda") src with
    | Ok _ -> ()
    | Error message ->
        assert_bool
          (label
         ^ ": older route must refuse with its legacy diagnostic (not retirement) with retirement OFF, got: "
         ^ message)
          (not (contains_sub ~sub:"KARD-SURFACE-RETIRED" message))))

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
let own_hash = String.concat "" (List.init 28 (fun _ -> "7e"))

let pkh_b = String.concat "" (List.init 28 (fun _ -> "bb"))

let constr tag fields = U.Constr (Z.of_int tag, fields)

let b s = U.B (Bytes.of_string s)

module Dsl = Cabol_backend.Residual_line_dsl

let fb (s : string) : U.data =
  if s = "" then b "" else U.B (Option.get (Dsl.decode_hex s))

let i n = U.I (Z.of_int n)

let dlist xs = U.DataList xs

let nothing = constr P.Maybe.nothing_tag []

let no_output_datum = constr P.OutputDatum.no_datum_tag []

(** A ScriptInfo with a tag no purpose owns: no derivable own credential.
    Main-verbatim (cf. main's fixture): the lane dropped the V3 Data
    builders, so this is restored here by hand for the older-route OFF
    branches below. *)
let unknown_script_info = constr 9 [ i 1 ]

let pubkey_address pkh = constr 0 [ constr 0 [ fb pkh ]; nothing ]

(** A Script-credential address: payment credential Constr 1 [B hash]. *)

let script_address hash = constr 0 [ constr 1 [ fb hash ]; nothing ]

let value_map ?(tokens = []) lovelace =
  let ada = (fb "", U.Map [ (fb "", i lovelace) ]) in
  let token_entries =
    List.map (fun (policy, name, qty) -> (fb policy, U.Map [ (fb name, i qty) ]))
      tokens
  in
  U.Map (ada :: token_entries)

let txout_at address value =
  constr P.TxOut.constr_tag [ address; value; no_output_datum; nothing ]

(** TxInInfo = Constr 0 [TxOutRef = Constr 0 [B txid; I ix]; TxOut]. *)

let txin ?(tx_id = "in_tx") ~(index : int) ~(address : U.data)
    ~(value : U.data) () =
  constr 0 [ constr 0 [ b tx_id; i index ]; txout_at address value ]

let txinfo ~(inputs : U.data) ~(outputs : U.data) ?(mint : U.data option) () =
  let empty_list = dlist [] in
  let empty_map = U.Map [] in
  constr P.TxInfo.constr_tag
    [ inputs; empty_list; outputs; i 0;
      (match mint with Some m -> m | None -> empty_map);
      empty_list; empty_map; constr 2 [ i 0; i 0 ]; dlist []; empty_map;
      empty_map; b "synthetic-current-tx"; empty_map; empty_list; nothing;
      nothing ]

(** ScriptContext with a caller-built ScriptInfo (field 2). *)

let script_context_with_info script_info txinfo_data =
  constr P.ScriptContext.constr_tag [ txinfo_data; i 0; script_info ]

(** The spending ScriptInfo the teaching fixtures use: own ref ("in_tx", 0),
    no datum — the reference [own_script_ctx]'s input must carry. *)

let spending_script_info =
  constr P.ScriptInfo.spending_tag [ constr 0 [ b "in_tx"; i 0 ]; nothing ]

(** A spending context whose own reference resolves to a script-credential
    input: the own hash is derivable. *)

let own_script_ctx ?(mint : U.data option = None) ?(extra_inputs : U.data list = [])
    ~(outputs : U.data list) () =
  let own_input =
    txin ~index:0 ~address:(script_address own_hash) ~value:(value_map 10) ()
  in
  script_context_with_info spending_script_info
    (txinfo ~inputs:(dlist (own_input :: extra_inputs))
       ~outputs:(dlist outputs) ?mint ())

(** A spending context whose own reference is NOT among the inputs. *)

let artifacts_of ~label = function
  | Error message ->
      assert_failure (label ^ ": compile_auto refused: " ^ message)
  | Ok (outcome : Compile.compile_outcome) -> (
      match outcome.artifacts with
      | Some arts ->
          assert_bool (label ^ ": no Error diagnostics")
            (not (Diagnostic.has_error outcome.diagnostics));
          arts
      | None ->
          assert_failure
            (label ^ ": no artifacts: "
            ^ String.concat "; "
                (List.map Diagnostic.to_string outcome.diagnostics)))

let eval arts ctx = Eval.evaluate_validator_with_data arts ctx

let assert_accept ~label arts ctx =
  let outcome = eval arts ctx in
  assert_bool
    (Printf.sprintf "%s: expected accept, got %s" label
       (Eval.string_of_outcome outcome))
    (Eval.is_unit_success outcome)

let assert_reject ~label arts ctx =
  let outcome = eval arts ctx in
  assert_bool
    (Printf.sprintf "%s: expected reject, got %s" label
       (Eval.string_of_outcome outcome))
    (Eval.is_failure outcome)

let test_own_outputs_party _ctx =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"own-outputs-count-1" (own_count_source 1);
    assert_retired ~label:"own-outputs-count-2" (own_count_source 2);
    assert_retired ~label:"own-outputs-lovelace-7" (own_lovelace_source 7);
    assert_retired ~label:"own-outputs-lovelace-8" (own_lovelace_source 8)
  ) else (

    let label = "own-outputs" in
    let own_output = txout_at (script_address own_hash) (value_map 7) in
    let other_output = txout_at (pubkey_address pkh_b) (value_map 3) in
    let count_arts =
      artifacts_of ~label (compile_auto ~path:"ik.karda" (own_count_source 1))
    in
    assert_accept ~label:(label ^ "-count-one") count_arts
      (own_script_ctx ~outputs:[ own_output; other_output ] ());
    let count_arts_2 =
      artifacts_of ~label:"-src2"
        (compile_auto ~path:"ik2.karda" (own_count_source 2))
    in
    assert_reject ~label:(label ^ "-count-two") count_arts_2
      (own_script_ctx ~outputs:[ own_output; other_output ] ());
    let lov_arts =
      artifacts_of ~label:"-lov-src"
        (compile_auto ~path:"ik3.karda" (own_lovelace_source 7))
    in
    assert_accept ~label:(label ^ "-lovelace-7") lov_arts
      (own_script_ctx ~outputs:[ own_output ] ());
    let lov_arts_8 =
      artifacts_of ~label:"-lov8-src"
        (compile_auto ~path:"ik4.karda" (own_lovelace_source 8))
    in
    assert_reject ~label:(label ^ "-lovelace-8") lov_arts_8
      (own_script_ctx ~outputs:[ own_output ] ())
  )


(** Role token at MY script: asset_at(`script; cs; tn) sums the (cs, tn)
    quantity across outputs addressed to the own script credential. *)
let test_own_asset_at _ctx =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"own-asset-at-3" (own_asset_at_source 3);
    assert_retired ~label:"own-asset-at-4" (own_asset_at_source 4)
  ) else (

    let label = "own-asset-at" in
    let arts =
      artifacts_of ~label (compile_auto ~path:"ik.karda" (own_asset_at_source 3))
    in
    assert_accept ~label:(label ^ "-three") arts
      (own_script_ctx
         ~outputs:[
           txout_at (script_address own_hash)
             (value_map ~tokens:[ (cs, tn, 3) ] 1);
         ] ());
    let arts_4 =
      artifacts_of ~label:"-src4"
        (compile_auto ~path:"ik2.karda" (own_asset_at_source 4))
    in
    assert_reject ~label:(label ^ "-four") arts_4
      (own_script_ctx
         ~outputs:[
           txout_at (script_address own_hash)
             (value_map ~tokens:[ (cs, tn, 3) ] 1);
         ] ());
    (* the token somewhere else (a pubkey output) is not "at my script" *)
    assert_reject ~label:(label ^ "-elsewhere") arts
      (own_script_ctx
         ~outputs:[
           txout_at (pubkey_address pkh_b)
             (value_map ~tokens:[ (cs, tn, 3) ] 1);
         ] ())
  )


(** Inputs at MY script: the spent output IS the own input, so the input
    count at the own script is 1 (the CU-026 findOwnInput shape). *)
let test_own_inputs_party _ctx =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"own-inputs-1" (own_input_count_source 1);
    assert_retired ~label:"own-inputs-2" (own_input_count_source 2)
  ) else (

    let label = "own-inputs" in
    let arts =
      artifacts_of ~label
        (compile_auto ~path:"ik.karda" (own_input_count_source 1))
    in
    assert_accept ~label:(label ^ "-one") arts
      (own_script_ctx ~outputs:[] ());
    let arts_2 =
      artifacts_of ~label:"-src2"
        (compile_auto ~path:"ik2.karda" (own_input_count_source 2))
    in
    assert_reject ~label:(label ^ "-two") arts_2 (own_script_ctx ~outputs:[] ())
  )


(** My own policy's token: `script as the currency symbol reads the
    running script's own hash as the policy id — across outputs and in
    the mint field. *)
let test_own_policy_token _ctx =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"own-policy-asset-2" (own_policy_asset_source 2);
    assert_retired ~label:"own-policy-asset-3" (own_policy_asset_source 3);
    assert_retired ~label:"own-policy-mint-5" (own_policy_mint_source 5);
    assert_retired ~label:"own-policy-mint-6" (own_policy_mint_source 6)
  ) else (

    let label = "own-policy" in
    let arts =
      artifacts_of ~label
        (compile_auto ~path:"ik.karda" (own_policy_asset_source 2))
    in
    assert_accept ~label:(label ^ "-asset-two") arts
      (own_script_ctx
         ~outputs:[
           txout_at (pubkey_address pkh_b)
             (value_map ~tokens:[ (own_hash, tn, 2) ] 1);
         ] ());
    let arts_3 =
      artifacts_of ~label:"-src3"
        (compile_auto ~path:"ik2.karda" (own_policy_asset_source 3))
    in
    assert_reject ~label:(label ^ "-asset-three") arts_3
      (own_script_ctx
         ~outputs:[
           txout_at (pubkey_address pkh_b)
             (value_map ~tokens:[ (own_hash, tn, 2) ] 1);
         ] ());
    (* a different policy's token is not MY policy's token (bytewise) *)
    assert_reject ~label:(label ^ "-other-policy") arts
      (own_script_ctx
         ~outputs:[
           txout_at (pubkey_address pkh_b)
             (value_map ~tokens:[ (cs, tn, 9) ] 1);
         ] ());
    let mint_arts =
      artifacts_of ~label:"-mint-src"
        (compile_auto ~path:"ik3.karda" (own_policy_mint_source 5))
    in
    let own_mint =
      U.Map [ (fb own_hash, U.Map [ (fb tn, i 5) ]) ]
    in
    assert_accept ~label:(label ^ "-mint-five") mint_arts
      (own_script_ctx ~mint:(Some own_mint) ~outputs:[] ());
    let mint_arts_6 =
      artifacts_of ~label:"-mint6-src"
        (compile_auto ~path:"ik4.karda" (own_policy_mint_source 6))
    in
    assert_reject ~label:(label ^ "-mint-six") mint_arts_6
      (own_script_ctx ~mint:(Some own_mint) ~outputs:[] ())
  )


(** Strict > composes with own views (KRD-16's attested operator over the
    new view kind), and two own views in one require share one derived
    hash. *)
let test_own_strict_and_shared_derivation _ctx =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"own-strict-0" (own_strict_source 0);
    assert_retired ~label:"own-strict-1" (own_strict_source 1);
    assert_retired ~label:"own-strict-composed" own_composed_source

  (* ------------------------------------------------------------------ *)
  (* (b) Fail-closed own-identity derivation                             *)
  (* ------------------------------------------------------------------ *)
  ) else (

    let label = "own-strict" in
    let arts =
      artifacts_of ~label
        (compile_auto ~path:"ik.karda" (own_strict_source 0))
    in
    assert_accept ~label:(label ^ "-gt-zero-at-one") arts
      (own_script_ctx
         ~outputs:[ txout_at (script_address own_hash) (value_map 1) ] ());
    let arts_1 =
      artifacts_of ~label:"-src1"
        (compile_auto ~path:"ik2.karda" (own_strict_source 1))
    in
    assert_reject ~label:(label ^ "-gt-one-at-one") arts_1
      (own_script_ctx
         ~outputs:[ txout_at (script_address own_hash) (value_map 1) ] ());
    let both =
      artifacts_of ~label:"-composed"
        (compile_auto ~path:"ik3.karda" own_composed_source)
    in
    assert_accept ~label:(label ^ "-composed") both
      (own_script_ctx
         ~outputs:[ txout_at (script_address own_hash) (value_map 7) ] ());
    assert_reject ~label:(label ^ "-composed-short") both
      (own_script_ctx
         ~outputs:[ txout_at (script_address own_hash) (value_map 6) ] ())

  (* ------------------------------------------------------------------ *)
  (* (b) Fail-closed own-identity derivation                             *)
  (* ------------------------------------------------------------------ *)
  )


(** The own credential is never approximated: an own reference absent from
    the inputs, a PubKey credential at the own address, and an unknown
    ScriptInfo tag all fail the transaction (CEK failure), even though the
    predicate would otherwise accept. *)
let own_ref_absent_ctx ~(outputs : U.data list) () =
  let unrelated =
    txin ~tx_id:"other_tx" ~index:5 ~address:(pubkey_address pkh_b)
      ~value:(value_map 1) ()
  in
  script_context_with_info spending_script_info
    (txinfo ~inputs:(dlist [ unrelated ]) ~outputs:(dlist outputs) ())

(** A spending context whose own reference resolves to a PubKey-credential
    input (the teaching default): the own credential is NOT derivable —
    fail-closed. *)

let own_ref_pubkey_ctx ~(outputs : U.data list) () =
  let pubkey_own_input =
    txin ~index:0 ~address:(pubkey_address pkh_b) ~value:(value_map 10) ()
  in
  script_context_with_info spending_script_info
    (txinfo ~inputs:(dlist [ pubkey_own_input ]) ~outputs:(dlist outputs) ())

(** A ScriptInfo with a tag no purpose owns: no derivable own credential. *)

let test_own_derivation_fails_closed _ctx =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"own-fail-closed" (own_count_source 1)

  (* ------------------------------------------------------------------ *)
  (* (c) Typed credential equality                                       *)
  (* ------------------------------------------------------------------ *)
  ) else (

    let label = "own-fail-closed" in
    let arts =
      artifacts_of ~label (compile_auto ~path:"ik.karda" (own_count_source 1))
    in
    (* own reference not among the inputs *)
    assert_reject ~label:(label ^ "-ref-absent") arts
      (own_ref_absent_ctx
         ~outputs:[ txout_at (script_address own_hash) (value_map 1) ] ());
    (* own address carries a PubKey credential: not derivable as a script
       credential (and the pubkey output must not match the own party) *)
    assert_reject ~label:(label ^ "-pubkey-at-own") arts
      (own_ref_pubkey_ctx
         ~outputs:[ txout_at (pubkey_address own_hash) (value_map 1) ] ());
    let unknown_arts =
      artifacts_of ~label:"-unknown-src"
        (compile_auto ~path:"ik2.karda" (own_count_source 1))
    in
    assert_reject ~label:(label ^ "-unknown-script-info") unknown_arts
      (script_context_with_info unknown_script_info
         (txinfo ~inputs:(dlist []) ~outputs:(dlist []) ()))

  (* ------------------------------------------------------------------ *)
  (* (c) Typed credential equality                                       *)
  (* ------------------------------------------------------------------ *)
  )


(** Credential equality is TYPED: an output whose PubKey credential carries
    the own hash bytes does not match `script (the match requires the
    Script credential tag); a Script credential with different payload
    bytes does not match either (bytewise). *)
let other_hash = String.concat "" (List.init 28 (fun _ -> "3d"))

let test_own_typed_equality _ctx =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"own-typed-equality" (own_count_source 1)

  (* ------------------------------------------------------------------ *)
  (* (d) Located diagnostics                                             *)
  (* ------------------------------------------------------------------ *)
  ) else (

    let label = "own-typed-equality" in
    let arts =
      artifacts_of ~label (compile_auto ~path:"ik.karda" (own_count_source 1))
    in
    assert_reject ~label:(label ^ "-pubkey-tag-with-own-bytes") arts
      (own_script_ctx
         ~outputs:[ txout_at (pubkey_address own_hash) (value_map 1) ] ());
    assert_reject ~label:(label ^ "-other-script-hash") arts
      (own_script_ctx
         ~outputs:[ txout_at (script_address other_hash) (value_map 1) ] ());
    assert_accept ~label:(label ^ "-exact-own") arts
      (own_script_ctx
         ~outputs:[ txout_at (script_address own_hash) (value_map 1) ] ())

  (* ------------------------------------------------------------------ *)
  (* (d) Located diagnostics                                             *)
  (* ------------------------------------------------------------------ *)
  )


let assert_check_positive ~label src =
  match compile_auto ~path:(label ^ ".karda") src with
  | Error message ->
      assert_failure (label ^ ": expected check-positive, refused: " ^ message)
  | Ok outcome ->
      assert_bool (label ^ ": artifacts present")
        (Option.is_some outcome.Compile.artifacts)

let assert_refusal ~label ~code ~contains src =
  match compile_auto ~path:(label ^ ".karda") src with
  | Ok _ -> assert_failure (label ^ ": expected refusal, compiled cleanly")
  | Error message ->
      assert_bool
        (label ^ ": expected code " ^ code ^ " in: " ^ message)
        (contains_sub ~sub:code message);
      assert_bool
        (label ^ ": expected text " ^ contains ^ " in: " ^ message)
        (contains_sub ~sub:contains message)

(* ------------------------------------------------------------------ *)
(* Sources                                                             *)
(* ------------------------------------------------------------------ *)

let test_own_located_diagnostics _ctx =
  if !Surface.retirement_enabled then (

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
  ) else (

    (* `script in the token-name slot: a token name is data, never identity.
       Exact span pinned (the third argument of asset_at, line 2). *)
    assert_refusal ~label:"ik-tn-script" ~code:"KARD-E2701"
      ~contains:"a token name is data, never the running script's identity"
      ("purpose: spending\nlocked: tx[`outputs;`asset_at(\"" ^ cs ^ "\";\"" ^ cs
      ^ "\";`script)]\nrequire[\"x\"] locked >= 1\n");
    (* the retired provisional refusal: the `script party now checks (the
       KARD-E2705 code no longer exists); pin the flip here so a regression
       back to the refusal is caught *)
    assert_check_positive ~label:"ik-script-party-checks"
      "purpose: spending\nmine: tx[`outputs;`count_at(`script)]\nrequire[\"x\"] mine >= 1\n"
  )


(** Check-positive across every sanctioned own-identity spelling. *)
let test_own_check_positive_matrix _ctx =
  if !Surface.retirement_enabled then (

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
  ) else (

    assert_check_positive ~label:"ik-positive-outputs-count" (own_count_source 1);
    assert_check_positive ~label:"ik-positive-outputs-lovelace"
      (own_lovelace_source 1);
    assert_check_positive ~label:"ik-positive-outputs-asset-at"
      (own_asset_at_source 1);
    assert_check_positive ~label:"ik-positive-inputs-count"
      (own_input_count_source 1);
    assert_check_positive ~label:"ik-positive-own-policy-asset"
      (own_policy_asset_source 1);
    assert_check_positive ~label:"ik-positive-own-policy-mint"
      (own_policy_mint_source 1);
    assert_check_positive ~label:"ik-positive-strict" (own_strict_source 0);
    assert_check_positive ~label:"ik-positive-composed" own_composed_source;
    (* the inputs-side party spellings beyond count *)
    assert_check_positive ~label:"ik-positive-inputs-lovelace"
      "purpose: spending\nspent: tx[`inputs;`lovelace_at(`script)]\nrequire[\"x\"] spent >= 1\n";
    assert_check_positive ~label:"ik-positive-inputs-asset-at"
      ("purpose: spending\nlocked: tx[`inputs;`asset_at(`script;\"" ^ cs ^ "\";\""
      ^ tn ^ "\")]\nrequire[\"x\"] locked >= 1\n")
  )


(** Lowered structure: an own view derives the own credential (the
    script-info unpack + input walk) and the residual keeps the view
    route's walk shape. *)
let test_own_lowered_structure _ctx =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"own-lowered-structure" (own_count_source 1)
  ) else (

    let label = "own-lowered-structure" in
    let arts =
      artifacts_of ~label (compile_auto ~path:"ik.karda" (own_count_source 1))
    in
    assert_bool (label ^ ": residual stamp")
      (arts.Backend_artifacts.residual_mode = Some Backend_artifacts.Residual);
    assert_bool (label ^ ": walks the inputs list (headList)")
      (contains_sub ~sub:"headList" arts.Backend_artifacts.uplc_text);
    assert_bool (label ^ ": compares credentials as Data (equalsData)")
      (contains_sub ~sub:"equalsData" arts.Backend_artifacts.uplc_text);
    assert_bool (label ^ ": counts (adds the deltas)")
      (contains_sub ~sub:"addInteger" arts.Backend_artifacts.uplc_text)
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
