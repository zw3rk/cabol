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
    with KARD-SURFACE-RETIRED naming the retired shape (usually the
    purpose-header retirement; spellings the router cannot classify refuse
    with the generic not-locked-module-form retirement). *)
let assert_retired ?(shape = "purpose: header is retired") ~label src =
  if !Surface.retirement_enabled then
    match compile_auto ~path:(label ^ ".karda") src with
    | Ok _ -> assert_failure (label ^ ": retired route must not compile")
    | Error message ->
        assert_bool (label ^ ": expected KARD-SURFACE-RETIRED, got: " ^ message)
          (contains_sub ~sub:"KARD-SURFACE-RETIRED" message);
        assert_bool
          (label ^ ": expected retired-shape phrase (" ^ shape ^ "), got: "
           ^ message)
          (contains_sub ~sub:shape message)
  else
    (* Retirement OFF: the older route runs as on main — it compiles, or
       refuses with its legacy diagnostic, but never retires. *)
    (match compile_auto ~path:(label ^ ".karda") src with
    | Ok _ -> ()
    | Error message ->
        assert_bool
          (label
         ^ ": older route must refuse with its legacy diagnostic (not retirement) with retirement OFF, got: "
          ^ message)
          (not (contains_sub ~sub:"KARD-SURFACE-RETIRED" message)))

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

let pkh_b = String.concat "" (List.init 28 (fun _ -> "bb"))

let constr tag fields = U.Constr (Z.of_int tag, fields)

let b s = U.B (Bytes.of_string s)

module Dsl = Cabol_backend.Residual_line_dsl

(** Fixture bytes for hex-spelled identities: a view decodes its quoted
    56-hex / even-length-hex arguments to bytes, so the fixture must embed
    the decoded bytes, not the spelling's ASCII. The ADA map keys are the
    empty bytestring. *)

let fb (s : string) : U.data =
  if s = "" then b ""
  else U.B (Option.get (Dsl.decode_hex s))

let i n = U.I (Z.of_int n)

let dlist xs = U.DataList xs

let nothing = constr P.Maybe.nothing_tag []

let no_output_datum = constr P.OutputDatum.no_datum_tag []

let ledger_address pkh = constr 0 [ constr 0 [ fb pkh ]; nothing ]

(** Plutus Map Value: ADA ("", "") plus optional (cs, tn) token entries. *)

let value_map ?(tokens = []) lovelace =
  let ada = (fb "", U.Map [ (fb "", i lovelace) ]) in
  let token_entries =
    List.map (fun (policy, name, qty) -> (fb policy, U.Map [ (fb name, i qty) ]))
      tokens
  in
  U.Map (ada :: token_entries)

(** TxOut = Constr [Address, Value, NoDatum, Nothing]. *)

let txout address value =
  constr P.TxOut.constr_tag
    [ ledger_address address; value; no_output_datum; nothing ]

(** TxInInfo = Constr 0 [TxOutRef = Constr 0 [B txid; I ix], TxOut]. *)

let teaching_txin ?(tx_id = "in_tx") ~(index : int) ~(address : string)
    ~(value : U.data) () =
  constr 0 [ constr 0 [ b tx_id; i index ]; txout address value ]

(** The 16-field TxInfo stub (field layout per Sc_fixture.data_txinfo_stub)
    with caller-built inputs/outputs/mint (and, R4RI, reference inputs). *)

let txinfo ~(inputs : U.data) ~(outputs : U.data) ?(mint : U.data option)
    ?(reference_inputs : U.data option) () =
  let empty_list = dlist [] in
  let empty_map = U.Map [] in
  constr P.TxInfo.constr_tag
    [ inputs; (* 0 inputs *)
      (match reference_inputs with Some r -> r | None -> empty_list);
      (* 1 ref inputs *)
      outputs; (* 2 outputs *)
      i 0; (* 3 fee *)
      (match mint with Some m -> m | None -> empty_map); (* 4 mint *)
      empty_list; (* 5 certs *)
      empty_map; (* 6 wdrl *)
      constr 2 [ i 0; i 0 ]; (* 7 valid range (untraversed placeholder) *)
      dlist []; (* 8 signatories *)
      empty_map; (* 9 redeemers *)
      empty_map; (* 10 datums *)
      b "synthetic-current-tx"; (* 11 tx id *)
      empty_map; (* 12 votes *)
      empty_list; (* 13 proposals *)
      nothing; (* 14 treasury *)
      nothing (* 15 donation *) ]

let script_context txinfo_data =
  let spending_info =
    constr P.ScriptInfo.spending_tag
      [ constr 0 [ b "in_tx"; i 0 ]; nothing ]
  in
  constr P.ScriptContext.constr_tag [ txinfo_data; i 0; spending_info ]

(** A spending context: one default input, caller-built outputs, optional
    mint Value map (raw, so a malformed mint field can be injected), and
    optional reference inputs (R4RI: the census view's side). *)

let spending_ctx ?(mint = None) ?(inputs = []) ?(reference_inputs = [])
    ~(outputs : U.data list) () =
  let input_rows =
    match inputs with
    | [] -> [ teaching_txin ~index:0 ~address:pkh_a ~value:(value_map 10) () ]
    | rows -> rows
  in
  let reference_rows =
    match reference_inputs with [] -> None | rows -> Some (dlist rows)
  in
  script_context
    (txinfo ~inputs:(dlist input_rows) ~outputs:(dlist outputs) ?mint
       ?reference_inputs:reference_rows ())

(** data_mint_value spells map keys as raw bytes; hex spellings decode. *)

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

(** (a) check-positive: the minimal module file checks with artifacts. *)

let test_outputs_lovelace_sum _ctx =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"outputs-lovelace" (paid_source 1000);
    assert_retired ~label:"outputs-lovelace-absent" (paid_source 0)
  ) else (

    let label = "outputs-lovelace" in
    let arts =
      artifacts_of ~label (compile_auto ~path:"vk.karda" (paid_source 1000))
    in
    (* one output at the party carries 1000 *)
    assert_accept ~label:(label ^ "-exact") arts
      (spending_ctx ~outputs:[ txout pkh_a (value_map 1000); txout pkh_b (value_map 5) ] ());
    (* split across two outputs at the party sums to 1000 *)
    assert_accept ~label:(label ^ "-split") arts
      (spending_ctx ~outputs:[
         txout pkh_a (value_map 400);
         txout pkh_b (value_map 6000);
         txout pkh_a (value_map 600);
       ] ());
    (* one lovelace short rejects *)
    assert_reject ~label:(label ^ "-short") arts
      (spending_ctx ~outputs:[
         txout pkh_a (value_map 400);
         txout pkh_a (value_map 599);
       ] ());
    (* other parties never count *)
    assert_reject ~label:(label ^ "-foreign") arts
      (spending_ctx ~outputs:[ txout pkh_b (value_map 100000) ] ());
    (* absent party = 0 *)
    let arts_zero =
      artifacts_of ~label:"-absent-src"
        (compile_auto ~path:"vk0.karda" (paid_source 0))
    in
    assert_accept ~label:(label ^ "-absent-zero") arts_zero
      (spending_ctx ~outputs:[ txout pkh_b (value_map 5) ] ())
  )


let test_outputs_asset_at _ctx =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"outputs-asset-at" (asset_at_source 7)
  ) else (

    let label = "outputs-asset-at" in
    let arts =
      artifacts_of ~label (compile_auto ~path:"vk.karda" (asset_at_source 7))
    in
    assert_accept ~label:(label ^ "-exact") arts
      (spending_ctx ~outputs:[
         txout pkh_a (value_map ~tokens:[ (cs, tn, 7) ] 100);
       ] ());
    assert_reject ~label:(label ^ "-short") arts
      (spending_ctx ~outputs:[
         txout pkh_a (value_map ~tokens:[ (cs, tn, 6) ] 100);
       ] ());
    (* wrong token name = absent asset = 0 *)
    assert_reject ~label:(label ^ "-wrong-tn") arts
      (spending_ctx ~outputs:[
         txout pkh_a (value_map ~tokens:[ (cs, "beef", 70) ] 100);
       ] ());
    (* the token at another party does not count *)
    assert_reject ~label:(label ^ "-foreign") arts
      (spending_ctx ~outputs:[
         txout pkh_b (value_map ~tokens:[ (cs, tn, 70) ] 100);
       ] ())
  )


let test_outputs_asset_anywhere _ctx =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"outputs-asset-anywhere" (asset_anywhere_source 6)
  ) else (

    let label = "outputs-asset-anywhere" in
    let arts =
      artifacts_of ~label
        (compile_auto ~path:"vk.karda" (asset_anywhere_source 6))
    in
    assert_accept ~label:(label ^ "-split") arts
      (spending_ctx ~outputs:[
         txout pkh_a (value_map ~tokens:[ (cs, tn, 3) ] 1);
         txout pkh_b (value_map ~tokens:[ (cs, tn, 3) ] 1);
       ] ());
    assert_reject ~label:(label ^ "-short") arts
      (spending_ctx ~outputs:[
         txout pkh_a (value_map ~tokens:[ (cs, tn, 3) ] 1);
         txout pkh_b (value_map ~tokens:[ (cs, tn, 2) ] 1);
       ] ())
  )


let test_inputs_lovelace_and_asset _ctx =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"inputs-lovelace" (input_lovelace_source 500);
    assert_retired ~label:"inputs-asset" (input_asset_source 4)

  (* R4RI (2026-10-13): the reference-input census views. Reference
     inputs are TxInInfo rows like `inputs` — the walks read the resolved
     outputs' credentials and values; nothing is spent. *)
  ) else (

    let label = "inputs" in
    let lov_arts =
      artifacts_of ~label
        (compile_auto ~path:"vk.karda" (input_lovelace_source 500))
    in
    assert_accept ~label:(label ^ "-lov-exact") lov_arts
      (spending_ctx
         ~inputs:[ teaching_txin ~index:0 ~address:pkh_a ~value:(value_map 500) () ]
         ~outputs:[ txout pkh_b (value_map 5) ] ());
    assert_reject ~label:(label ^ "-lov-short") lov_arts
      (spending_ctx
         ~inputs:[ teaching_txin ~index:0 ~address:pkh_a ~value:(value_map 499) () ]
         ~outputs:[ txout pkh_b (value_map 5) ] ());
    assert_reject ~label:(label ^ "-lov-foreign") lov_arts
      (spending_ctx
         ~inputs:[ teaching_txin ~index:0 ~address:pkh_b ~value:(value_map 9000) () ]
         ~outputs:[ txout pkh_b (value_map 5) ] ());
    let asset_arts =
      artifacts_of ~label:"-asset-src"
        (compile_auto ~path:"vk2.karda" (input_asset_source 4))
    in
    assert_accept ~label:(label ^ "-asset-exact") asset_arts
      (spending_ctx
         ~inputs:[
           teaching_txin ~index:0 ~address:pkh_a
             ~value:(value_map ~tokens:[ (cs, tn, 4) ] 10)
             ();
         ]
         ~outputs:[ txout pkh_b (value_map 5) ] ());
    assert_reject ~label:(label ^ "-asset-short") asset_arts
      (spending_ctx
         ~inputs:[
           teaching_txin ~index:0 ~address:pkh_a
             ~value:(value_map ~tokens:[ (cs, tn, 3) ] 10)
             ();
         ]
         ~outputs:[ txout pkh_b (value_map 5) ] ())

  (* R4RI (2026-10-13): the reference-input census views. Reference
     inputs are TxInInfo rows like `inputs` — the walks read the resolved
     outputs' credentials and values; nothing is spent. *)
  )

let test_reference_inputs_views _ctx =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"reference-inputs-count" (ref_count_source 1);
    assert_retired ~label:"reference-inputs-count-two" (ref_count_source 2);
    assert_retired ~label:"reference-inputs-lovelace" (ref_lovelace_source 150);
    assert_retired ~label:"reference-inputs-asset" (ref_asset_source 4);
    assert_retired ~label:"reference-inputs-asset-anywhere"
      (ref_asset_anywhere_source 2)
  ) else (

    let label = "reference-inputs" in
    let ref_txin ?(address = pkh_a) ?(tokens = []) ~lovelace ~index () =
      teaching_txin ~index ~address ~value:(value_map ~tokens lovelace) ()
    in
    (* count_at *)
    let count_arts =
      artifacts_of ~label (compile_auto ~path:"vk_ref.karda" (ref_count_source 1))
    in
    assert_accept ~label:(label ^ "-count-exact") count_arts
      (spending_ctx
         ~reference_inputs:[
           ref_txin ~lovelace:100 ~index:0 ();
           ref_txin ~address:pkh_b ~lovelace:50 ~index:1 ();
         ]
         ~outputs:[ txout pkh_b (value_map 5) ] ());
    (* two at the party when the bound demands >= 2 *)
    let count2_arts =
      artifacts_of ~label:"-src2"
        (compile_auto ~path:"vk_ref2.karda" (ref_count_source 2))
    in
    assert_accept ~label:(label ^ "-count-two") count2_arts
      (spending_ctx
         ~reference_inputs:[
           ref_txin ~lovelace:100 ~index:0 ();
           ref_txin ~lovelace:50 ~index:1 ();
         ]
         ~outputs:[ txout pkh_b (value_map 5) ] ());
    assert_reject ~label:(label ^ "-count-short") count2_arts
      (spending_ctx
         ~reference_inputs:[ ref_txin ~lovelace:100 ~index:0 () ]
         ~outputs:[ txout pkh_b (value_map 5) ] ());
    (* a pubkey reference input at another party never counts *)
    assert_reject ~label:(label ^ "-count-foreign") count_arts
      (spending_ctx
         ~reference_inputs:[ ref_txin ~address:pkh_b ~lovelace:9000 ~index:0 () ]
         ~outputs:[ txout pkh_b (value_map 5) ] ());
    (* an empty reference-input side reads 0 *)
    assert_reject ~label:(label ^ "-count-empty") count_arts
      (spending_ctx ~outputs:[ txout pkh_b (value_map 5) ] ());
    (* lovelace_at sums the referenced values at the party *)
    let lov_arts =
      artifacts_of ~label:"-lov-src"
        (compile_auto ~path:"vk_reflov.karda" (ref_lovelace_source 150))
    in
    assert_accept ~label:(label ^ "-lov-split") lov_arts
      (spending_ctx
         ~reference_inputs:[
           ref_txin ~lovelace:100 ~index:0 ();
           ref_txin ~lovelace:50 ~index:1 ();
         ]
         ~outputs:[ txout pkh_b (value_map 5) ] ());
    assert_reject ~label:(label ^ "-lov-short") lov_arts
      (spending_ctx
         ~reference_inputs:[
           ref_txin ~lovelace:100 ~index:0 ();
           ref_txin ~lovelace:49 ~index:1 ();
         ]
         ~outputs:[ txout pkh_b (value_map 5) ] ());
    (* asset_at walks the referenced Values' token maps *)
    let asset_arts =
      artifacts_of ~label:"-asset-src"
        (compile_auto ~path:"vk_refasset.karda" (ref_asset_source 4))
    in
    assert_accept ~label:(label ^ "-asset-exact") asset_arts
      (spending_ctx
         ~reference_inputs:[
           ref_txin ~lovelace:10 ~tokens:[ (cs, tn, 4) ] ~index:0 ();
         ]
         ~outputs:[ txout pkh_b (value_map 5) ] ());
    assert_reject ~label:(label ^ "-asset-short") asset_arts
      (spending_ctx
         ~reference_inputs:[
           ref_txin ~lovelace:10 ~tokens:[ (cs, tn, 3) ] ~index:0 ();
         ]
         ~outputs:[ txout pkh_b (value_map 5) ] ());
    (* the same token spent in `inputs does NOT satisfy the reference
       read — the census is over the reference side only *)
    assert_reject ~label:(label ^ "-asset-not-from-spent") asset_arts
      (spending_ctx
         ~inputs:[
           teaching_txin ~index:0 ~address:pkh_a
             ~value:(value_map ~tokens:[ (cs, tn, 40) ] 10)
             ();
         ]
         ~outputs:[ txout pkh_b (value_map 5) ] ());
    (* the party-less fold: the token counts wherever it rides among the
       reference inputs (royalty-token census idiom), party-independent *)
    let any_arts =
      artifacts_of ~label:"-any-src"
        (compile_auto ~path:"vk_refany.karda" (ref_asset_anywhere_source 2))
    in
    assert_accept ~label:(label ^ "-any-at-other-party") any_arts
      (spending_ctx
         ~reference_inputs:[
           ref_txin ~address:pkh_b ~lovelace:10 ~tokens:[ (cs, tn, 2) ]
             ~index:0 ();
         ]
         ~outputs:[ txout pkh_b (value_map 5) ] ());
    assert_reject ~label:(label ^ "-any-short") any_arts
      (spending_ctx
         ~reference_inputs:[
           ref_txin ~address:pkh_b ~lovelace:10 ~tokens:[ (cs, tn, 1) ]
             ~index:0 ();
         ]
         ~outputs:[ txout pkh_b (value_map 5) ] ())
  )


let assert_refusal ~label ~code ~contains src =
  match compile_auto ~path:(label ^ ".karda") src with
  | Ok _ -> assert_failure (label ^ ": expected refusal, compiled cleanly")
  | Error message ->
      assert_bool
        (label ^ ": expected code " ^ code ^ " in: " ^ message)
        (contains_sub ~sub:code message);
      assert_bool
        (label ^ ": expected " ^ contains ^ " in: " ^ message)
        (contains_sub ~sub:contains message)

(* ------------------------------------------------------------------ *)
(* Sources                                                             *)
(* ------------------------------------------------------------------ *)

let test_reference_inputs_unknown_key_refused _ctx =
  if !Surface.retirement_enabled then (

    (* The domain accepted only the value keys; the retired route refuses
       before the KARD-E2700 leg diagnostic runs. *)
    assert_retired ~label:"ref-inputs-datum-tag"
      "purpose: spending\ntag: tx[`reference_inputs;`datum_tag_at(\"1111111111111111111111111111111111111111111111111111111111111\")]\nrequire[\"x\"] tag >= 0\n"
  ) else (

    (* The domain accepts only the value keys: an outputs-only key refuses
       located, naming the domain (KRD-06: no fallback). *)
    assert_refusal ~label:"ref-inputs-datum-tag" ~code:"KARD-E2700"
      ~contains:"for `reference_inputs`"
      "purpose: spending\ntag: tx[`reference_inputs;`datum_tag_at(\"1111111111111111111111111111111111111111111111111111111111111\")]\nrequire[\"x\"] tag >= 0\n"
  )


let decoded_entries entries =
  let decoded (policy, names) =
    (Bytes.to_string (Option.get (Dsl.decode_hex policy)),
     List.map
       (fun (name, qty) ->
          (Bytes.to_string (Option.get (Dsl.decode_hex name)), qty))
       names)
  in
  List.map decoded entries

let mint_ctx entries =
  Fixture.to_script_context_data
    ~mint:(Fixture.data_mint_value (decoded_entries entries))
    (Fixture.Minting
       { currency_symbol = cs; redeemer_int = 0; lovelace_have = 0;
         lovelace_need = 0 })

(* ------------------------------------------------------------------ *)
(* Compile / eval helpers                                              *)
(* ------------------------------------------------------------------ *)

let test_mint_quantity _ctx =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"mint" (mint_source 5)
  ) else (

    let label = "mint" in
    let arts =
      artifacts_of ~label (compile_auto ~path:"vk.karda" (mint_source 5))
    in
    assert_accept ~label:(label ^ "-exact") arts (mint_ctx [ (cs, [ (tn, 5) ]) ]);
    assert_reject ~label:(label ^ "-short") arts (mint_ctx [ (cs, [ (tn, 4) ]) ]);
    assert_reject ~label:(label ^ "-absent") arts
      (mint_ctx [ (cs, [ ("beef", 50) ]) ]);
    assert_reject ~label:(label ^ "-other-policy") arts
      (mint_ctx [ (pkh_b, [ (tn, 50) ]) ])
  )


let test_count_at _ctx =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"count-at" (count_source 2)
  ) else (

    let label = "count-at" in
    let arts =
      artifacts_of ~label (compile_auto ~path:"vk.karda" (count_source 2))
    in
    assert_accept ~label:(label ^ "-two") arts
      (spending_ctx ~outputs:[
         txout pkh_a (value_map 1);
         txout pkh_b (value_map 2);
         txout pkh_a (value_map 3);
       ] ());
    assert_reject ~label:(label ^ "-one") arts
      (spending_ctx ~outputs:[ txout pkh_a (value_map 1); txout pkh_b (value_map 2) ] ())
  )


let test_strict_after _ctx =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"strict-gt" (paid_strict_source 999);
    assert_retired ~label:"strict-gt-1000" (paid_strict_source 1000)
  ) else (

    let label = "strict-gt" in
    let arts =
      artifacts_of ~label
        (compile_auto ~path:"vk.karda" (paid_strict_source 999))
    in
    assert_accept ~label:(label ^ "-999") arts
      (spending_ctx ~outputs:[ txout pkh_a (value_map 1000) ] ());
    let arts_1000 =
      artifacts_of ~label:"-1000-src"
        (compile_auto ~path:"vk2.karda" (paid_strict_source 1000))
    in
    assert_reject ~label:(label ^ "-1000") arts_1000
      (spending_ctx ~outputs:[ txout pkh_a (value_map 1000) ] ())
  )


let test_composition _ctx =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"composition" (composed_source 1000 5);
    assert_retired ~label:"composition-or" (disjunction_source 1000 5)
  ) else (

    let label = "composition" in
    let both =
      artifacts_of ~label
        (compile_auto ~path:"vk.karda" (composed_source 1000 5))
    in
    let mint_value entries = Fixture.data_mint_value (decoded_entries entries) in
    let ctx_both =
      spending_ctx ~outputs:[ txout pkh_a (value_map 1000) ]
        ~mint:(Some (mint_value [ (cs, [ (tn, 5) ]) ]))
        ()
    in
    assert_accept ~label:(label ^ "-both") both ctx_both;
    let ctx_mint_short =
      spending_ctx ~outputs:[ txout pkh_a (value_map 1000) ]
        ~mint:(Some (Fixture.data_mint_value [ (cs, [ (tn, 4) ]) ]))
        ()
    in
    assert_reject ~label:(label ^ "-conj-short") both ctx_mint_short;
    let either =
      artifacts_of ~label:"-or-src"
        (compile_auto ~path:"vk2.karda" (disjunction_source 1000 5))
    in
    assert_accept ~label:(label ^ "-disj-lov-only") either
      (spending_ctx ~outputs:[ txout pkh_a (value_map 1000) ]
         ~mint:(Some (mint_value [ (cs, [ (tn, 4) ]) ]))
         ());
    assert_reject ~label:(label ^ "-disj-both-short") either
      (spending_ctx ~outputs:[ txout pkh_a (value_map 999) ]
         ~mint:(Some (mint_value [ (cs, [ (tn, 4) ]) ]))
         ())
  )


(** Fail-closed: the retired route refuses at compile time, before any
    residual could walk a malformed Value. *)
let test_malformed_structure_fails_closed _ctx =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"malformed-structure"
      (Printf.sprintf
         "purpose: spending\npaid: tx[`outputs;`lovelace_at(\"%s\")]\nminted: tx[`mint;`asset(\"%s\";\"%s\")]\nrequire[\"either\"] (paid >= 1) | (minted >= 1)\n"
         pkh_a cs tn)
  ) else (

    let label = "malformed-structure" in
    let arts =
      artifacts_of ~label
        (compile_auto ~path:"vk.karda"
           (Printf.sprintf
              "purpose: spending\npaid: tx[`outputs;`lovelace_at(\"%s\")]\nminted: tx[`mint;`asset(\"%s\";\"%s\")]\nrequire[\"either\"] (paid >= 1) | (minted >= 1)\n"
              pkh_a cs tn))
    in
    (* Comparisons short-circuit, so the broken mint arm is made reachable:
       the left arm is false (nothing at the party), forcing the mint walk.
       The mint field is an integer, not a Map — the walk must fail the
       transaction (unMapData of a non-Map) rather than read a quantity. *)
    let broken_ctx =
      spending_ctx ~mint:(Some (i 5))
        ~outputs:[ txout pkh_b (value_map 1) ]
        ()
    in
    assert_reject ~label arts broken_ctx;
    (* short-circuit: with the left arm true (an output at the party), the
       broken mint arm is never walked and the transaction accepts *)
    assert_accept ~label:(label ^ "-unreached") arts
      (spending_ctx ~mint:(Some (i 5))
         ~outputs:[ txout pkh_a (value_map 1) ]
         ())
  )


(** Lowered structure: the retired route produces no residual to inspect. *)
let test_lowered_structure _ctx =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"lowered-structure" (paid_source 1000)

  (* ------------------------------------------------------------------ *)
  (* (a) Check-positive per view form                                    *)
  (* ------------------------------------------------------------------ *)
  ) else (

    let label = "lowered-structure" in
    let arts =
      artifacts_of ~label (compile_auto ~path:"vk.karda" (paid_source 1000))
    in
    assert_bool (label ^ ": residual stamp")
      (arts.Backend_artifacts.residual_mode = Some Backend_artifacts.Residual);
    assert_bool (label ^ ": walks the outputs list (headList)")
      (contains_sub ~sub:"headList" arts.Backend_artifacts.uplc_text);
    assert_bool (label ^ ": compares with the literal bound")
      (contains_sub ~sub:"lessThanEqualsInteger"
         arts.Backend_artifacts.uplc_text);
    assert_bool (label ^ ": unmaps Value entries")
      (contains_sub ~sub:"unMapData" arts.Backend_artifacts.uplc_text)

  (* ------------------------------------------------------------------ *)
  (* (a) Check-positive per view form                                    *)
  (* ------------------------------------------------------------------ *)
  )


let assert_check_positive ~label src =
  match compile_auto ~path:(label ^ ".karda") src with
  | Error message ->
      assert_failure (label ^ ": expected check-positive, refused: " ^ message)
  | Ok outcome ->
      assert_bool (label ^ ": artifacts present")
        (Option.is_some outcome.Compile.artifacts)

let test_check_positive_matrix _ctx =
  if !Surface.retirement_enabled then (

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
  ) else (

    assert_check_positive ~label:"vk-positive-outputs-lovelace" (paid_source 1000);
    assert_check_positive ~label:"vk-positive-outputs-lovelace-strict"
      (paid_strict_source 999);
    assert_check_positive ~label:"vk-positive-outputs-asset-at"
      (asset_at_source 7);
    assert_check_positive ~label:"vk-positive-outputs-asset"
      (asset_anywhere_source 6);
    assert_check_positive ~label:"vk-positive-inputs-lovelace"
      (input_lovelace_source 500);
    assert_check_positive ~label:"vk-positive-inputs-asset"
      (input_asset_source 4);
    assert_check_positive ~label:"vk-positive-mint" (mint_source 5);
    assert_check_positive ~label:"vk-positive-count" (count_source 2);
    assert_check_positive ~label:"vk-positive-composed" (composed_source 1000 5)

  (* ------------------------------------------------------------------ *)
  (* (c) Located diagnostics                                             *)
  (* ------------------------------------------------------------------ *)
  )


let test_located_diagnostics _ctx =
  if !Surface.retirement_enabled then (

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
  ) else (

    (* unknown key fails checking with no fallback (KRD-06) *)
    assert_refusal ~label:"vk-unknown-key" ~code:"KARD-E2700"
      ~contains:"line 2, column"
      (Printf.sprintf
         "purpose: spending\npaid: tx[`outputs;`lovelace(\"%s\")]\nrequire[\"x\"] paid >= 1\n"
         pkh_a);
    (* unknown domain *)
    assert_refusal ~label:"vk-unknown-domain" ~code:"KARD-E2700"
      ~contains:"line 2, column"
      (Printf.sprintf
         "purpose: spending\npaid: tx[`fees;`lovelace_at(\"%s\")]\nrequire[\"x\"] paid >= 1\n"
         pkh_a);
    (* the mint domain has its own unknown-key branch (typed.ml), distinct
       from the outputs/inputs message; exact span pinned.  (R4MV: the
       spelling below was `count_at` — sanctioned by the mint-census wave
       — so the pin moved to a still-unknown key; the assertion strength
       is unchanged.) *)
    assert_refusal ~label:"vk-mint-unknown-key" ~code:"KARD-E2700"
      ~contains:
        "line 2, column 18-line 2, column 26: unknown checked-view key \
         `nonsense` for `mint`"
      (Printf.sprintf
         "purpose: minting\ncount: tx[`mint;`nonsense(\"%s\")]\nrequire[\"x\"] count >= 1\n"
         pkh_a);
    (* uppercase (non-lowercase) domain is a parse refusal at its own span *)
    assert_refusal ~label:"vk-uppercase-domain" ~code:"karda syntax"
      ~contains:"must be a lowercase backtick symbol"
      (Printf.sprintf
         "purpose: spending\npaid: tx[`Outputs;`lovelace_at(\"%s\")]\nrequire[\"x\"] paid >= 1\n"
         pkh_a);
    (* wrong arity *)
    assert_refusal ~label:"vk-arity" ~code:"KARD-E2701"
      ~contains:"takes 3 arguments"
      (Printf.sprintf
         "purpose: spending\nlocked: tx[`outputs;`asset_at(\"%s\";\"%s\")]\nrequire[\"x\"] locked >= 1\n"
         pkh_a cs);
    (* wrong arity on the no-party `asset` key: the outputs arm and the mint
       arm are distinct match branches in Typed.infer, so both are pinned;
       exact spans pinned against regressions *)
    assert_refusal ~label:"vk-asset-arity-outputs" ~code:"KARD-E2701"
      ~contains:
        "line 2, column 22-line 2, column 27: checked view `outputs;asset \
         takes 2 arguments, got 1"
      (Printf.sprintf
         "purpose: spending\nlocked: tx[`outputs;`asset(\"%s\")]\nrequire[\"x\"] locked >= 1\n"
         cs);
    assert_refusal ~label:"vk-asset-arity-mint" ~code:"KARD-E2701"
      ~contains:
        "line 2, column 19-line 2, column 24: checked view `mint;asset takes \
         2 arguments, got 1"
      (Printf.sprintf
         "purpose: minting\nminted: tx[`mint;`asset(\"%s\")]\nrequire[\"x\"] minted >= 1\n"
         cs);
    (* an inputs-side spelling through the shared side-parameterized arm:
       the width check fires with its exact span on `inputs` too *)
    assert_refusal ~label:"vk-inputs-width" ~code:"KARD-E2702"
      ~contains:
        "line 2, column 32-line 2, column 38: checked-view party credential \
         must be exactly 56 hexadecimal characters (28 bytes), got 4 characters"
      "purpose: spending\nspent: tx[`inputs;`lovelace_at(\"1234\")]\nrequire[\"x\"] spent >= 1\n";
    (* malformed identity width on the outputs domain *)
    assert_refusal ~label:"vk-hex-width" ~code:"KARD-E2702"
      ~contains:"must be exactly 56 hexadecimal characters"
      "purpose: spending\npaid: tx[`outputs;`lovelace_at(\"1234\")]\nrequire[\"x\"] paid >= 1\n";
    (* The `script` party was refused here under WO-VK (KARD-E2705, the
       provisional own-script dependency); WO-I-K sanctioned it — the party
       checks and lowers with a context-derived own credential. Its positive
       semantics, fail-closed derivation, and the retired-refusal flip are
       pinned in test_ik_own_script.ml (ik-script-party-checks). *)
    assert_check_positive ~label:"vk-script-party-now-checks"
      "purpose: spending\nmine: tx[`outputs;`count_at(`script)]\nrequire[\"x\"] mine >= 1\n";
    (* tx bound as a name *)
    assert_refusal ~label:"vk-tx-bound" ~code:"KARD-E2703"
      ~contains:"`tx` is a bound name"
      (Printf.sprintf
         "purpose: spending\ntx: 1\npaid: tx[`outputs;`lovelace_at(\"%s\")]\nrequire[\"x\"] paid >= 1\n"
         pkh_a);
    (* a view alone is not a Boolean predicate *)
    assert_refusal ~label:"vk-view-not-boolean" ~code:"KARD-E2206"
      ~contains:"scalar Boolean"
      (Printf.sprintf "purpose: spending\nrequire[\"x\"] tx[`outputs;`lovelace_at(\"%s\")]\n"
         pkh_a);
    (* views are reads, not folds *)
    assert_refusal ~label:"vk-view-not-fold" ~code:"KARD-E2002"
      ~contains:"sum reduction requires"
      (Printf.sprintf
         "purpose: spending\ntotal: +/ tx[`outputs;`lovelace_at(\"%s\")]\nrequire[\"x\"] total >= 1\n"
         pkh_a);
    (* non-literal bound: an Integer view may type against an integer array
       sum, but the route only lowers literal bounds — KARD-E2704 *)
    assert_refusal ~label:"vk-non-literal-bound" ~code:"KARD-E2704"
      ~contains:"integer literal"
      (Printf.sprintf
         "purpose: spending\nmine: tx[`outputs;`count_at(\"%s\")]\nbound: +/ tx`mint`quantity\nrequire[\"x\"] mine >= bound\n"
         pkh_a);
    (* a Lovelace view against a non-literal integer stays a typing refusal
       (units: KRD-09) *)
    assert_refusal ~label:"vk-lovelace-unit" ~code:"KARD-E2013"
      ~contains:"greater-equal requires matching scalar"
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

let mint_census_ctx entries =
  spending_ctx ~outputs:[]
    ~mint:(Some (Fixture.data_mint_value (decoded_entries entries)))
    ()

let test_mint_census_count_at _ctx =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"mint-census-count-at" (mint_count_at_source 2);
    assert_retired ~label:"mint-census-count-at-zero" (mint_count_at_source 0);
    assert_retired ~label:"mint-census-count-at-one" (mint_count_at_source 1)
  ) else (

    let label = "mint-census-count-at" in
    let arts =
      artifacts_of ~label (compile_auto ~path:"r4mv.karda" (mint_count_at_source 2))
    in
    (* two distinct names under the queried policy (a mint and a burn
       entry): accept *)
    assert_accept ~label:(label ^ "-two-names") arts
      (mint_census_ctx [ (cs, [ (tn, 1); ("beef", -1) ]) ]);
    (* one name: reject *)
    assert_reject ~label:(label ^ "-one-name") arts
      (mint_census_ctx [ (cs, [ (tn, 5) ]) ]);
    (* the census is keyed: the same shape under another policy reads 0 *)
    assert_reject ~label:(label ^ "-other-policy") arts
      (mint_census_ctx [ (pkh_b, [ (tn, 5) ]) ]);
    (* an absent policy reads 0: the zero census accepts *)
    let arts_0 =
      artifacts_of ~label:"-0-src"
        (compile_auto ~path:"r4mv0.karda" (mint_count_at_source 0))
    in
    assert_accept ~label:(label ^ "-absent-zero") arts_0 (mint_census_ctx []);
    (* burn entries count as mint-map entries: one burn-only name accepts
       the =1 census (the CU-016/CU-092 burn-posture shape) *)
    let arts_1 =
      artifacts_of ~label:"-1-src"
        (compile_auto ~path:"r4mv1.karda" (mint_count_at_source 1))
    in
    assert_accept ~label:(label ^ "-burn-counts") arts_1
      (mint_census_ctx [ (cs, [ (tn, -1) ]) ])
  )


let test_mint_census_whole _ctx =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"mint-census-whole" (mint_count_source 3);
    assert_retired ~label:"mint-census-whole-one" (mint_count_source 1);
    assert_retired ~label:"mint-census-whole-zero" (mint_count_source 0)
  ) else (

    let label = "mint-census-whole" in
    let arts =
      artifacts_of ~label (compile_auto ~path:"r4mv.karda" (mint_count_source 3))
    in
    (* three distinct (policy, token) assets across two policies: accept *)
    assert_accept ~label:(label ^ "-three") arts
      (mint_census_ctx [ (cs, [ (tn, 1); ("beef", 2) ]); (pkh_b, [ ("abcd", 1) ]) ]);
    (* the nothing-else leg: whole = 1 over a single-asset mint *)
    let arts_1 =
      artifacts_of ~label:"-1-src"
        (compile_auto ~path:"r4mv1.karda" (mint_count_source 1))
    in
    assert_accept ~label:(label ^ "-singleton") arts_1
      (mint_census_ctx [ (cs, [ (tn, 1) ]) ]);
    (* a foreign-policy asset breaks the nothing-else leg *)
    assert_reject ~label:(label ^ "-foreign") arts_1
      (mint_census_ctx [ (cs, [ (tn, 1) ]); (pkh_b, [ ("abcd", 1) ]) ]);
    (* an empty mint reads 0 *)
    let arts_0 =
      artifacts_of ~label:"-0-src"
        (compile_auto ~path:"r4mv0.karda" (mint_count_source 0))
    in
    assert_accept ~label:(label ^ "-empty") arts_0 (mint_census_ctx [])
  )


let test_mint_census_nothing_else _ctx =
  if !Surface.retirement_enabled then (

    (* CU-051's cond0 leg: retired before any census leg runs *)
    assert_retired ~label:"mint-census-nothing-else" mint_nothing_else_source
  ) else (

    (* CU-051's cond0 leg: exactly one name under the policy AND nothing
       minted under any other policy, as the whole-count composition *)
    let label = "mint-census-nothing-else" in
    let arts =
      artifacts_of ~label
        (compile_auto ~path:"r4mv.karda" mint_nothing_else_source)
    in
    assert_accept ~label:(label ^ "-singleton") arts
      (mint_census_ctx [ (cs, [ (tn, 1) ]) ]);
    assert_reject ~label:(label ^ "-foreign-policy") arts
      (mint_census_ctx [ (cs, [ (tn, 1) ]); (pkh_b, [ ("abcd", 1) ]) ]);
    assert_reject ~label:(label ^ "-second-name") arts
      (mint_census_ctx [ (cs, [ (tn, 1); ("beef", 1) ]) ])
  )


let test_mint_census_diagnostics _ctx =
  if !Surface.retirement_enabled then (

    (* the census keys were checked at access; retirement runs first now *)
    assert_retired ~label:"census-arity"
      "purpose: spending\ncensus: tx[`mint;`count_at]\nrequire[\"x\"] census = 1\n";
    assert_retired ~label:"census-count-arity"
      (Printf.sprintf
         "purpose: spending\nwhole: tx[`mint;`count(\"%s\")]\nrequire[\"x\"] whole = 1\n"
         cs);
    assert_retired ~label:"census-unknown-key"
      "purpose: spending\nx: tx[`mint;`nonsense]\nrequire[\"x\"] x = 1\n"
  ) else (

    (* the census keys are checked at access: a wrong arity and an unknown
       key refuse located (KARD-E2701 / KARD-E2700) *)
    assert_refusal ~label:"census-arity" ~code:"KARD-E2701"
      ~contains:"checked view `mint;count_at takes 1 argument, got 0"
      "purpose: spending\ncensus: tx[`mint;`count_at]\nrequire[\"x\"] census = 1\n";
    assert_refusal ~label:"census-count-arity" ~code:"KARD-E2701"
      ~contains:"checked view `mint;count takes 0 arguments, got 1"
      (Printf.sprintf
         "purpose: spending\nwhole: tx[`mint;`count(\"%s\")]\nrequire[\"x\"] whole = 1\n"
         cs);
    assert_refusal ~label:"census-unknown-key" ~code:"KARD-E2700"
      ~contains:"the sanctioned keys are `asset`, `count_at`, `count`"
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
