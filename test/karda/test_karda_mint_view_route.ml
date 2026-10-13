(* Residual-closure R3 lane MK — the karda minting policy leg (WO-R3-MK
   step 1): the locked route's mint value view

     tx[`mint;`asset(`script;"<even-length-hex token name>")]

   — the minted quantity of one token under the CONTEXT-DERIVED own policy
   id (FAM-2: identity from the ScriptInfo, never a literal; KRD-12's
   literal posture stands, so a literal policy slot refuses located).

   The lane's definition of done, per test kind (mirrors the XR rewarding
   exemplar test_karda_rewarding_route.ml):

   (a) check-positive — spending-hosted artifacts reading the mint view in
       a cap policy, an exact-quantity policy, through a bound name, and
       with the empty token name;
   (b) located diagnostics — the exact KARD-E28xx code AND source line for
       a malformed use of the new form: a literal policy slot (the FAM-2
       wording), a non-script symbol slot, a non-hex / odd-length / too-long
       token name, the parser's token-name refusal, and the +/ reduction
       refusal (a view is a read, not a fold);
   (c) value semantics — compiled residuals evaluated (BE-009 CEK) on
       concrete teaching V3 ScriptContexts: the accept/reject matrix over
       minted quantities (own policy, other policy, absent), the empty
       token name, the own-identity derivation fail-closed (own reference
       not among the inputs; a PubKey credential at the own address; the
       rewarding purpose carries no derivable own policy id), and the
       INERTNESS pin — a policy without a mint view never derives the own
       identity (a program with an unresolvable own reference still
       evaluates exactly as before the lane).

   V3 Data shapes (src/common/plutus_v3.ml): TxInfo field 4 = mint, a
   nested Map CurrencySymbol (Map TokenName Integer); spending ScriptInfo =
   Constr 1 [TxOutRef; Maybe Datum]; the own TxOutRef resolves against
   TxInfo.inputs and the resolved output's payment credential must be the
   Script credential Constr 1 [B hash] whose payload is the own policy id. *)

open OUnit2
open Cabol_backend
open Cabol_karda

module Eval = Eval_reference
module U = Cabol_uplc.Uplc_ast
module P = Cabol_common.Plutus_v3

let pkh_a = String.concat "" (List.init 28 (fun _ -> "aa"))

(* the teaching policy id: arbitrary bytes carried by the own input's script
   credential (the derivation is bytewise; no hex spelling is involved) *)
let own_policy = "own-policy-id"

(* the token name "nft", spelled hex on the surface (6e6674) *)
let tn_nft = Option.get (Residual_line_dsl.decode_hex "6e6674")

(* ------------------------------------------------------------------ *)
(* V3 Data fixture builders (the XR exemplar's shapes)                 *)
(* ------------------------------------------------------------------ *)

let constr tag fields = U.Constr (Z.of_int tag, fields)
let b s = U.B (Bytes.of_string s)
let fb (s : string) = U.B (Option.get (Residual_line_dsl.decode_hex s))
let i n = U.I (Z.of_int n)
let dlist xs = U.DataList xs
let nothing = constr P.Maybe.nothing_tag []
let just d = constr P.Maybe.just_tag [ d ]

type extended = Finite of int

let bound_data ~closed (extended : extended) =
  let ext =
    match extended with
    | Finite t -> constr P.Interval.Extended.finite_tag [ i t ]
  in
  constr P.Interval.Bound.constr_tag [ ext; constr (if closed then 1 else 0) [] ]

let interval_data ~(lower_closed : bool) (lower : extended) =
  let lower_bound = bound_data ~closed:lower_closed lower in
  let upper_bound =
    (* the teaching interval is always unbounded above (PosInf, closed) *)
    constr P.Interval.Bound.constr_tag
      [ constr P.Interval.Extended.pos_inf_tag []; constr 1 [] ]
  in
  constr P.Interval.constr_tag [ lower_bound; upper_bound ]

let value_map lovelace = U.Map [ (b "", U.Map [ (b "", i lovelace) ]) ]
let no_output_datum = constr P.OutputDatum.no_datum_tag []
let ledger_address cred = constr 0 [ cred; nothing ]

(* a PubKey credential address (the derive must REFUSE this at the own
   address — only the Script credential payload is the own policy id) *)
let pubkey_address = ledger_address (constr 0 [ fb pkh_a ])

(* a Script credential address whose payload IS the teaching policy id *)
let script_address payload = ledger_address (constr 1 [ b payload ])

let txout address value =
  constr P.TxOut.constr_tag
    [ address; value; no_output_datum; nothing ]

(* TxInInfo = Constr 0 [TxOutRef; TxOut]. *)
let txin ~ref_id ~ref_idx address value =
  constr 0 [ constr 0 [ b ref_id; i ref_idx ]; txout address value ]

(** The 16-field teaching TxInfo: [inputs] is the input list (the own
    reference resolvable or not), [mint] the field-4 mint map. *)
let txinfo ~(inputs : U.data) ~(mint : U.data) ~(signatories : U.data list)
    () =
  let empty_list = dlist [] in
  constr P.TxInfo.constr_tag
    [ inputs;
      (* 0 inputs *)
      empty_list; (* 1 ref inputs *)
      dlist [ txout pubkey_address (value_map 5) ];
      (* 2 outputs *)
      i 0; (* 3 fee *)
      mint; (* 4 mint — the lane's read *)
      empty_list; (* 5 certs *)
      U.Map []; (* 6 wdrl *)
      interval_data ~lower_closed:true (Finite 2000);
      (* 7 valid range *)
      dlist signatories; (* 8 signatories *)
      U.Map []; (* 9 redeemers *)
      U.Map []; (* 10 datums *)
      b "mint-view-route-teaching-tx"; (* 11 tx id *)
      U.Map []; (* 12 votes *)
      empty_list; (* 13 proposals *)
      nothing; (* 14 treasury *)
      nothing (* 15 donation *) ]

(** The minted value under one policy id: [(policy_bytes, [(name, qty)])]. *)
let mint_of (policy_bytes : bytes) (assets : (bytes * int) list) : U.data =
  U.Map
    [ (U.B policy_bytes,
       U.Map (List.map (fun (name, qty) -> (U.B name, i qty)) assets)) ]

(** A spending ScriptContext: ScriptInfo = Constr 1 [own TxOutRef; Just
    datum].  [~own_resolvable:false] points the own reference OUTSIDE the
    input list (the derivation fails closed); [~own_pubkey] resolves it to
    a PubKey-credential address (also fail-closed). *)
let spending_ctx ~(mint : U.data) ~(own_resolvable : bool)
    ~(own_pubkey : bool) ~(signatories : U.data list) () =
  let inputs =
    if not own_resolvable then
      dlist
        [ txin ~ref_id:"unrelated" ~ref_idx:7 pubkey_address (value_map 1) ]
    else if own_pubkey then
      dlist [ txin ~ref_id:"own_tx" ~ref_idx:0 pubkey_address (value_map 10) ]
    else
      dlist
        [ txin ~ref_id:"own_tx" ~ref_idx:0 (script_address own_policy)
            (value_map 10) ]
  in
  let script_info =
    constr P.ScriptInfo.spending_tag
      [ constr 0 [ b "own_tx"; i 0 ]; just (constr 0 [ fb pkh_a; i 2000 ]) ]
  in
  constr P.ScriptContext.constr_tag
    [ txinfo ~inputs ~mint ~signatories (); i 0; script_info ]

(* ------------------------------------------------------------------ *)
(* Compile / eval helpers (the XR exemplar)                            *)
(* ------------------------------------------------------------------ *)

let compile_auto ~path src =
  try Ok (Surface.compile_auto ~path src) with
  | Invalid_argument message -> Error message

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

let contains_sub ~sub text =
  let rec find idx =
    idx + String.length sub <= String.length text
    && (String.sub text idx (String.length sub) = sub || find (idx + 1))
  in
  find 0

let assert_refusal_at ~label ~code ~line ~contains src =
  match compile_auto ~path:(label ^ ".karda") src with
  | Ok _ -> assert_failure (label ^ ": expected refusal, compiled cleanly")
  | Error message ->
      assert_bool
        (label ^ ": expected code " ^ code ^ " in: " ^ message)
        (contains_sub ~sub:code message);
      let expect = Printf.sprintf "line %d," line in
      assert_bool
        (label ^ ": expected located span at " ^ expect ^ " in: " ^ message)
        (contains_sub ~sub:expect message);
      assert_bool
        (label ^ ": expected " ^ contains ^ " in: " ^ message)
        (contains_sub ~sub:contains message)

(* ------------------------------------------------------------------ *)
(* Sources (this lane's own minimal programs)                          *)
(* ------------------------------------------------------------------ *)

(** A spending four-part module whose policy body is [body]. *)
let spending_source ?(policy = "mintCap") ?(body =
    "  require[\"mint cap\";tx[`mint;`asset(`script;\"6e6674\")] <= 1];\n  1b\n")
    () =
  String.concat "\n"
    [ "/ the mint view under the spending host: the own policy's minted value.";
      "imports:`PlutusV3`VestingDatumV1;";
      policy ^ ":{[tx;datum]";
      body;
      " };";
      "/ The combinator fixes purpose, raw ABI, datum presence, and datum type.";
      "compiledValidator:PlutusV3.spendingValidator[";
      "  VestingDatumV1.VestingDatum;";
      "  " ^ policy;
      " ];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let cap_source = spending_source ()

let exact_source =
  spending_source ~policy:"mustMint"
    ~body:"  require[\"must mint exactly one\";tx[`mint;`asset(`script;\"6e6674\")] = 1];\n  1b\n"
    ()

let bound_source =
  spending_source ~policy:"boundCap"
    ~body:"  minted:tx[`mint;`asset(`script;\"6e6674\")];\n  require[\"mint cap\";minted <= 1];\n  1b\n"
    ()

let empty_name_source =
  spending_source ~policy:"nftCap"
    ~body:"  require[\"nft cap\";tx[`mint;`asset(`script;\"\")] = 1];\n  1b\n"
    ()

(* ------------------------------------------------------------------ *)
(* (a) Check-positives                                                 *)
(* ------------------------------------------------------------------ *)

let assert_check_positive label src =
  match compile_auto ~path:(label ^ ".karda") src with
  | Error message ->
      assert_failure (label ^ ": expected check-positive, refused: " ^ message)
  | Ok outcome ->
      assert_bool (label ^ ": artifacts present")
        (Option.is_some outcome.Compile.artifacts)

let test_form_mint_cap _ = assert_check_positive "form-mint-cap" cap_source

let test_form_mint_exact _ =
  assert_check_positive "form-mint-exact" exact_source

let test_form_mint_bound _ =
  assert_check_positive "form-mint-bound" bound_source

let test_form_mint_empty_name _ =
  assert_check_positive "form-mint-empty-name" empty_name_source

(* ------------------------------------------------------------------ *)
(* (b) Located diagnostics                                             *)
(* ------------------------------------------------------------------ *)

let test_diag_literal_policy_slot _ =
  (* a 56-hex policy literal in the policy slot: identity literals are
     unspelled on this surface (KRD-12), identity comes from the context
     only (FAM-2) *)
  assert_refusal_at ~label:"diag-mint-literal-slot" ~code:"KARD-E2827" ~line:4
    ~contains:"the mint view's policy slot is the symbolic `script"
    (spending_source
       ~body:
         "  require[\"cap\";tx[`mint;`asset(\"aabbccddeeff00112233445566778899aabbccddeeff00112233445566778899\";\"6e6674\")] <= 1];\n  1b\n"
       ())

let test_diag_other_symbol_slot _ =
  assert_refusal_at ~label:"diag-mint-symbol-slot" ~code:"KARD-E2827" ~line:4
    ~contains:"would fabricate one"
    (spending_source
       ~body:"  require[\"cap\";tx[`mint;`asset(`policy;\"6e6674\")] <= 1];\n  1b\n"
       ())

let test_diag_non_hex_token_name _ =
  assert_refusal_at ~label:"diag-mint-non-hex" ~code:"KARD-E2827" ~line:4
    ~contains:"even-length hex"
    (spending_source
       ~body:"  require[\"cap\";tx[`mint;`asset(`script;\"nft\")] <= 1];\n  1b\n"
       ())

let test_diag_odd_hex_token_name _ =
  assert_refusal_at ~label:"diag-mint-odd-hex" ~code:"KARD-E2827" ~line:4
    ~contains:"even-length hex"
    (spending_source
       ~body:"  require[\"cap\";tx[`mint;`asset(`script;\"6e6\")] <= 1];\n  1b\n"
       ())

let test_diag_too_long_token_name _ =
  let long_tn = String.concat "" (List.init 33 (fun _ -> "61")) in
  assert_refusal_at ~label:"diag-mint-long-tn" ~code:"KARD-E2827" ~line:4
    ~contains:"even-length hex"
    (spending_source
       ~body:
         (Printf.sprintf
            "  require[\"cap\";tx[`mint;`asset(`script;\"%s\")] <= 1];\n  1b\n"
            long_tn)
       ())

let test_diag_missing_token_name _ =
  (* the parser: the second asset argument must be the token-name string *)
  assert_refusal_at ~label:"diag-mint-no-tn" ~code:"KARD-E2801" ~line:4
    ~contains:"expected the token name string in the mint view"
    (spending_source
       ~body:"  require[\"cap\";tx[`mint;`asset(`script;`x)] <= 1];\n  1b\n"
       ())

let test_diag_reduce_over_view _ =
  (* a view is a READ, not a fold (KRD-20's law): +/ over the integer view
     refuses at the reduce law (the operand view is an Integer width, not a
     Boolean vector or an integer list) *)
  assert_refusal_at ~label:"diag-mint-reduce" ~code:"KARD-E2828" ~line:4
    ~contains:"reduces a Boolean vector or an integer list"
    (spending_source
       ~body:
         "  require[\"cap\";+/tx[`mint;`asset(`script;\"6e6674\")]];\n  1b\n"
       ())

(* ------------------------------------------------------------------ *)
(* (c) Value semantics — the accept/reject matrix on real V3 contexts   *)
(* ------------------------------------------------------------------ *)

let test_eval_cap_matrix _ =
  let label = "eval-mint-cap" in
  let arts = artifacts_of ~label (compile_auto ~path:(label ^ ".karda") cap_source) in
  let ctx ?(own_resolvable = true) ?(own_pubkey = false) ~(mint : U.data)
      () =
    spending_ctx ~mint ~own_resolvable ~own_pubkey ~signatories:[] ()
  in
  (* one token minted under the own policy: within the cap — accept *)
  assert_accept ~label:(label ^ "-one") arts
    (ctx ~mint:(mint_of (Bytes.of_string own_policy) [ (tn_nft, 1) ]) ());
  (* nothing minted: 0 <= 1 — accept (absent assets read 0, the KRD-20
     value law) *)
  assert_accept ~label:(label ^ "-absent") arts (ctx ~mint:(U.Map []) ());
  (* two tokens minted: the cap is violated — reject on the VALUE *)
  assert_reject ~label:(label ^ "-two") arts
    (ctx ~mint:(mint_of (Bytes.of_string own_policy) [ (tn_nft, 2) ]) ());
  (* the same quantity minted under a DIFFERENT policy id: the view reads
     the own policy's slice only — 0 <= 1 accepts *)
  assert_accept ~label:(label ^ "-other-policy") arts
    (ctx ~mint:(mint_of (Bytes.of_string "someone-else") [ (tn_nft, 99) ]) ())

let test_eval_exact_matrix _ =
  let label = "eval-mint-exact" in
  let arts = artifacts_of ~label (compile_auto ~path:(label ^ ".karda") exact_source) in
  (* exactly one under the own policy: accept *)
  assert_accept ~label:(label ^ "-one") arts
    (spending_ctx
       ~mint:(mint_of (Bytes.of_string own_policy) [ (tn_nft, 1) ])
       ~own_resolvable:true ~own_pubkey:false ~signatories:[] ());
  (* minted under another policy: the own slice is 0, 0 = 1 fails — reject *)
  assert_reject ~label:(label ^ "-other-policy") arts
    (spending_ctx
       ~mint:(mint_of (Bytes.of_string "someone-else") [ (tn_nft, 1) ])
       ~own_resolvable:true ~own_pubkey:false ~signatories:[] ());
  (* nothing minted: reject *)
  assert_reject ~label:(label ^ "-absent") arts
    (spending_ctx ~mint:(U.Map []) ~own_resolvable:true ~own_pubkey:false
       ~signatories:[] ())

let test_eval_bound_name _ =
  (* the decode-at-use law through a binding: the mint view bound to a name
     reads identically (repr RInt, no second decode) *)
  let label = "eval-mint-bound" in
  let arts = artifacts_of ~label (compile_auto ~path:(label ^ ".karda") bound_source) in
  assert_accept ~label:(label ^ "-one") arts
    (spending_ctx
       ~mint:(mint_of (Bytes.of_string own_policy) [ (tn_nft, 1) ])
       ~own_resolvable:true ~own_pubkey:false ~signatories:[] ());
  assert_reject ~label:(label ^ "-two") arts
    (spending_ctx
       ~mint:(mint_of (Bytes.of_string own_policy) [ (tn_nft, 2) ])
       ~own_resolvable:true ~own_pubkey:false ~signatories:[] ())

let test_eval_empty_token_name _ =
  let label = "eval-mint-empty-name" in
  let arts =
    artifacts_of ~label (compile_auto ~path:(label ^ ".karda") empty_name_source)
  in
  let empty = Bytes.empty in
  (* the NFT's empty token name minted once under the own policy: accept *)
  assert_accept ~label:(label ^ "-one") arts
    (spending_ctx
       ~mint:(mint_of (Bytes.of_string own_policy) [ (empty, 1) ])
       ~own_resolvable:true ~own_pubkey:false ~signatories:[] ());
  (* two: reject *)
  assert_reject ~label:(label ^ "-two") arts
    (spending_ctx
       ~mint:(mint_of (Bytes.of_string own_policy) [ (empty, 2) ])
       ~own_resolvable:true ~own_pubkey:false ~signatories:[] ())

let test_eval_identity_failclosed _ =
  (* the FAM-2 derivation never guesses: an own reference not among the
     inputs, a PubKey credential at the own address, and the rewarding
     purpose (no derivable own policy id) all fail closed *)
  let label = "eval-mint-identity" in
  let arts = artifacts_of ~label (compile_auto ~path:(label ^ ".karda") cap_source) in
  let mint = mint_of (Bytes.of_string own_policy) [ (tn_nft, 1) ] in
  assert_reject ~label:(label ^ "-ref-missing") arts
    (spending_ctx ~mint ~own_resolvable:false ~own_pubkey:false
       ~signatories:[] ());
  assert_reject ~label:(label ^ "-pubkey-own") arts
    (spending_ctx ~mint ~own_resolvable:true ~own_pubkey:true ~signatories:[] ());
  (* the same fail-closed under the rewarding host: it carries no own
     policy id, so the mint view's derivation errors *)
  let rewarding_source =
    String.concat "\n"
      [ "/ the mint view under the rewarding host: fail-closed identity.";
        "imports:`PlutusV3`BeneficiaryDatumV1;";
        "r:{[tx;cred]";
        "  require[\"cap\";tx[`mint;`asset(`script;\"6e6674\")] <= 1];";
        "  1b";
        " };";
        "compiledValidator:PlutusV3.rewardingValidator[";
        "  BeneficiaryDatumV1.BeneficiaryDatum;";
        "  r";
        " ];";
        "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]
  in
  let reward_arts =
    artifacts_of ~label:(label ^ "-reward")
      (compile_auto ~path:(label ^ "-reward.karda") rewarding_source)
  in
  let reward_ctx =
    let txinfo_data =
      txinfo ~inputs:(dlist []) ~mint ~signatories:[ fb pkh_a ] ()
    in
    constr P.ScriptContext.constr_tag
      [ txinfo_data; i 0;
        constr P.ScriptInfo.rewarding_tag [ constr 0 [ fb pkh_a ] ] ]
  in
  assert_reject ~label:(label ^ "-rewarding-host") reward_arts reward_ctx

let test_eval_inert_without_view _ =
  (* the additivity pin: a policy that never reads the mint NEVER derives
     the own identity — the same unresolvable-own-reference context that
     fails the mint-view policy evaluates the membership policy exactly as
     before this lane *)
  let label = "eval-mint-inert" in
  let membership_source =
    spending_source ~policy:"signerOnly"
      ~body:
        (Printf.sprintf
           "  require[\"unauthorized\";(datum`beneficiary) in tx`signatories];\n  1b\n")
      ()
  in
  let arts =
    artifacts_of ~label
      (compile_auto ~path:(label ^ ".karda") membership_source)
  in
  let signer = fb pkh_a in
  let ctx ~(signers : U.data list) ~(own_resolvable : bool) () =
    let base =
      spending_ctx ~mint:(U.Map []) ~own_resolvable ~own_pubkey:false
        ~signatories:signers ()
    in
    (* the spending_ctx's ScriptInfo datum is Just (Constr 0 [pkh_a; 2000]),
       so the beneficiary read decodes pkh_a — matching the signatory; this
       builder only re-points the ScriptInfo's own reference *)
    match base with
    | U.Constr (_, [ txinfo_data; redeemer; script_info ]) -> (
        match script_info with
        | U.Constr (si_tag, [ own_ref_field; maybe_field ]) ->
            let own_ref =
              if own_resolvable then own_ref_field
              else constr 0 [ b "unrelated"; i 7 ]
            in
            U.Constr
              ( Z.of_int P.ScriptContext.constr_tag,
                [ txinfo_data; redeemer;
                  U.Constr (si_tag, [ own_ref; maybe_field ]) ] )
        | _ -> assert false)
    | _ -> assert false
  in
  assert_accept ~label:(label ^ "-signed") arts
    (ctx ~signers:[ signer ] ~own_resolvable:false ());
  assert_reject ~label:(label ^ "-unsigned") arts
    (ctx ~signers:[] ~own_resolvable:false ())

(* ------------------------------------------------------------------ *)
(* R4MV — the mint census views on the locked route:                    *)
(*   tx[`mint;`count_at(`script)]  — distinct token names under the     *)
(*     context-derived own policy id (FAM-2; the per-policy census),    *)
(*   tx[`mint;`count]              — distinct (policy, token) assets of *)
(*     the whole mint map.  The whole-map census leg R3-MK deferred to  *)
(*     this wave ("nothing else minted under the policy").              *)
(* ------------------------------------------------------------------ *)

let r4mv_census_count_at_source expected =
  spending_source ~policy:"mintCensus"
    ~body:(Printf.sprintf
             "  require[\"single-name census\";tx[`mint;`count_at(`script)] = %d];\n  1b\n"
             expected)
    ()

let r4mv_census_whole_source expected =
  spending_source ~policy:"mintWhole"
    ~body:(Printf.sprintf
             "  require[\"nothing else minted\";tx[`mint;`count] = %d];\n  1b\n"
             expected)
    ()

let test_r4mv_census_forms_check _ =
  assert_check_positive "r4mv-census-count-at"
    (r4mv_census_count_at_source 1);
  assert_check_positive "r4mv-census-count-at-two"
    (r4mv_census_count_at_source 2);
  assert_check_positive "r4mv-census-whole" (r4mv_census_whole_source 1)

let test_r4mv_census_literal_slot_refuses _ =
  (* the census is a mint view: identity from context ONLY (FAM-2) — a
     literal policy slot refuses with the mint view's own wording *)
  assert_refusal_at ~label:"r4mv-census-literal-slot" ~code:"KARD-E2827"
    ~line:4
    ~contains:"the mint census's policy slot is the symbolic `script"
    (spending_source
       ~body:
         "  require[\"c\";tx[`mint;`count_at(\"aabbccddeeff00112233445566778899aabbccddeeff00112233445566778899\")] = 1];\n  1b\n"
       ())

let test_r4mv_eval_census_matrix _ =
  let label = "r4mv-eval-census" in
  let arts_1 =
    artifacts_of ~label (compile_auto ~path:"r4mv1.karda" (r4mv_census_count_at_source 1))
  in
  let arts_2 =
    artifacts_of ~label (compile_auto ~path:"r4mv2.karda" (r4mv_census_count_at_source 2))
  in
  let arts_whole_1 =
    artifacts_of ~label (compile_auto ~path:"r4mvw.karda" (r4mv_census_whole_source 1))
  in
  let ctx ?(own_resolvable = true) ?(own_pubkey = false) ~(mint : U.data)
      () =
    spending_ctx ~mint ~own_resolvable ~own_pubkey ~signatories:[] ()
  in
  (* count_at(`script) = 1: exactly one name under the own policy
     accepts; a second name, a foreign-policy mint, and an absent mint
     each reject *)
  assert_accept ~label:(label ^ "-one") arts_1
    (ctx ~mint:(mint_of (Bytes.of_string own_policy) [ (tn_nft, 1) ]) ());
  assert_reject ~label:(label ^ "-two-names") arts_1
    (ctx
       ~mint:
         (mint_of (Bytes.of_string own_policy)
            [ (tn_nft, 1); (Bytes.of_string "ffee", -1) ])
       ());
  assert_reject ~label:(label ^ "-foreign-only") arts_1
    (ctx ~mint:(mint_of (Bytes.of_string "someone-else") [ (tn_nft, 1) ]) ());
  assert_reject ~label:(label ^ "-absent") arts_1 (ctx ~mint:(U.Map []) ());
  (* count_at(`script) = 2: two names accept, one rejects *)
  assert_accept ~label:(label ^ "-two-exact") arts_2
    (ctx
       ~mint:
         (mint_of (Bytes.of_string own_policy)
            [ (tn_nft, 1); (Bytes.of_string "ffee", -1) ])
       ());
  assert_reject ~label:(label ^ "-two-vs-one") arts_2
    (ctx ~mint:(mint_of (Bytes.of_string own_policy) [ (tn_nft, 1) ]) ());
  (* whole-mint census = 1: the own-policy singleton accepts; a
     foreign-policy asset added to the SAME tx rejects (the
     nothing-else leg), an own-policy second name likewise *)
  assert_accept ~label:(label ^ "-whole-singleton") arts_whole_1
    (ctx ~mint:(mint_of (Bytes.of_string own_policy) [ (tn_nft, 1) ]) ());
  assert_reject ~label:(label ^ "-whole-foreign") arts_whole_1
    (ctx
       ~mint:
         (U.Map
            [ ( U.B (Bytes.of_string own_policy),
                U.Map [ (U.B tn_nft, i 1) ] );
              ( U.B (Bytes.of_string "someone-else"),
                U.Map [ (U.B tn_nft, i 1) ] ) ])
       ());
  assert_reject ~label:(label ^ "-whole-second-name") arts_whole_1
    (ctx
       ~mint:
         (mint_of (Bytes.of_string own_policy)
            [ (tn_nft, 1); (Bytes.of_string "ffee", 1) ])
       ())

(* ------------------------------------------------------------------ *)

let () =
  run_test_tt_main
    (TestList
       [ TestList
           [ "mint-cap-form" >:: test_form_mint_cap;
             "mint-exact-form" >:: test_form_mint_exact;
             "mint-bound-form" >:: test_form_mint_bound;
             "mint-empty-name-form" >:: test_form_mint_empty_name ];
         TestList
           [ "literal-policy-slot" >:: test_diag_literal_policy_slot;
             "other-symbol-slot" >:: test_diag_other_symbol_slot;
             "non-hex-token-name" >:: test_diag_non_hex_token_name;
             "odd-hex-token-name" >:: test_diag_odd_hex_token_name;
             "too-long-token-name" >:: test_diag_too_long_token_name;
             "missing-token-name" >:: test_diag_missing_token_name;
             "reduce-over-view" >:: test_diag_reduce_over_view ];
         TestList
           [ "cap-matrix" >:: test_eval_cap_matrix;
             "exact-matrix" >:: test_eval_exact_matrix;
             "bound-name" >:: test_eval_bound_name;
             "empty-token-name" >:: test_eval_empty_token_name;
             "identity-fail-closed" >:: test_eval_identity_failclosed;
             "inert-without-view" >:: test_eval_inert_without_view ];
         TestList
           [ "r4mv-census-forms-check" >:: test_r4mv_census_forms_check;
             "r4mv-census-literal-slot-refuses" >::
             test_r4mv_census_literal_slot_refuses;
             "r4mv-census-eval-matrix" >:: test_r4mv_eval_census_matrix ] ])
