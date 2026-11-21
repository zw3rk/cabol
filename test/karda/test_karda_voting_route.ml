(* Residual-closure R3 lane XK — the karda voting purpose boundary
   (WO-R3-XK): the locked four-part module form extends additively with
   the votingValidator combinator —

     name:{[tx;voter] ...};
     c:PlutusV3.votingValidator[Module.Type; policy];

   The declared record Module.Type is the DATUM-DECLARED VOTER: the voting
   ScriptInfo is Constr 4 [Voter] (src/common/plutus_v3.ml
   ScriptInfo.voting_tag), the combinator fixes the ScriptInfo shape
   (tag 4, exact arity 1) and the declared record's Constr tag + exact
   arity against the Voter (field 0) — "which role voted" is the declared
   shape (CommitteeVoter Constr 0 [PubKeyHash], DRepVoter Constr 1
   [ScriptHash], StakePoolVoter Constr 2 [PubKeyHash]; the declared shape
   IS the runtime predicate, the rewarding credential law), and the
   policy's second parameter reads the Voter's declared fields — the
   voter's key hash is a B cell, so the context-only identity leg is the
   signatory membership: voter`key in tx`signatories.

   Per test kind (the MK minting exemplar test_karda_minting_route.ml):

   (a) check-positive — minimal votingValidator module files (Boolean
       atoms, the declared-field membership leg);
   (b) located diagnostics — the exact KARD-E28xx code (AND line where
       span-located): unknown voter key (the voter noun), unknown name,
       undeclared declared record, policy arity ≠ 2 ("exactly
       [tx;voter]"), wrong export binding, missing combinator (the
       message names the voting spelling), missing export, double
       purpose combinator, cross-unit ordering;
   (c) value semantics — compiled residuals evaluated (BE-009 CEK) on
       concrete teaching V3 ScriptContexts carrying a REAL voting
       ScriptInfo: the role matrix (a declared CommitteeVoter-shape
       record under committee/DRep/stake-pool voter contexts), the
       context-only identity leg (the voter's key among the tx
       signatories: accept/reject on concrete keys), the 0b boundary,
       the WRONG-PURPOSE cases in BOTH directions (the voting residual
       rejects spending/rewarding/minting/certifying/proposing
       ScriptInfos; the spending residual rejects a voting ScriptInfo),
       a declared arity the voting shape cannot have (a two-field record
       under the one-field Voter) rejecting on every context, and a
       malformed (non-Constr) ScriptInfo failing the decode. *)

open OUnit2
open Cabol_backend
open Cabol_karda

module Eval = Eval_reference
module U = Cabol_uplc.Uplc_ast
module P = Cabol_common.Plutus_v3

let pkh_a = String.concat "" (List.init 28 (fun _ -> "aa"))
let pkh_b = String.concat "" (List.init 28 (fun _ -> "bb"))

(* ------------------------------------------------------------------ *)
(* V3 Data fixture builders                                            *)
(* ------------------------------------------------------------------ *)

let constr tag fields = U.Constr (Z.of_int tag, fields)
let b s = U.B (Bytes.of_string s)
let fb (s : string) = U.B (Option.get (Residual_line_dsl.decode_hex s))
let i n = U.I (Z.of_int n)
let dlist xs = U.DataList xs
let nothing = constr P.Maybe.nothing_tag []
let just d = constr P.Maybe.just_tag [ d ]

let bound_data ~closed (t : int) =
  let ext = constr P.Interval.Extended.finite_tag [ i t ] in
  constr P.Interval.Bound.constr_tag [ ext; constr (if closed then 1 else 0) [] ]

let interval_data ~(lower_closed : bool) (lower : int) =
  let lower_bound = bound_data ~closed:lower_closed lower in
  let upper_bound =
    constr P.Interval.Bound.constr_tag
      [ constr P.Interval.Extended.pos_inf_tag []; constr 1 [] ]
  in
  constr P.Interval.constr_tag [ lower_bound; upper_bound ]

let value_map lovelace = U.Map [ (b "", U.Map [ (b "", i lovelace) ]) ]
let no_output_datum = constr P.OutputDatum.no_datum_tag []
let ledger_address pkh = constr 0 [ constr 0 [ fb pkh ]; nothing ]
let txout address value =
  constr P.TxOut.constr_tag
    [ address; value; no_output_datum; nothing ]
let txin address value =
  constr 0 [ constr 0 [ b "in_tx"; i 0 ]; txout address value ]

(** The 16-field teaching TxInfo; signatories parameterized per case (the
    voting identity leg reads them). *)
let txinfo ~(signatories : U.data list) () =
  let empty_list = dlist [] in
  constr P.TxInfo.constr_tag
    [ dlist [ txin (ledger_address pkh_b) (value_map 10) ];
      (* 0 inputs *)
      empty_list; (* 1 ref inputs *)
      dlist [ txout (ledger_address pkh_b) (value_map 5) ];
      (* 2 outputs *)
      i 0; (* 3 fee *)
      U.Map []; (* 4 mint *)
      empty_list; (* 5 certs *)
      U.Map []; (* 6 wdrl *)
      interval_data ~lower_closed:true 2000;
      (* 7 valid range *)
      dlist signatories; (* 8 signatories *)
      U.Map []; (* 9 redeemers *)
      U.Map []; (* 10 datums *)
      b "voting-route-teaching-tx"; (* 11 tx id *)
      U.Map []; (* 12 votes *)
      empty_list; (* 13 proposals *)
      nothing; (* 14 treasury *)
      nothing (* 15 donation *) ]

(** V3 Voter teaching shapes (PlutusLedgerApi.V3 order): CommitteeVoter =
    Constr 0 [PubKeyHash], DRepVoter = Constr 1 [ScriptHash],
    StakePoolVoter = Constr 2 [PubKeyHash]. *)
let committee_voter key = constr 0 [ b key ]
let voter_key = String.make 28 'v'
let other_key = String.make 28 'o'
let drep_voter key = constr 1 [ b key ]
let stake_pool_voter key = constr 2 [ b key ]

(** A voting ScriptContext: ScriptInfo = Constr 4 [Voter].
    [script_info_tag] swaps the whole purpose tag for the wrong-purpose
    fail-closed cases. *)
let voting_ctx ~(voter : U.data) ~(script_info_tag : int option)
    ~(signatories : U.data list) () =
  let txinfo_data = txinfo ~signatories () in
  let script_info =
    match script_info_tag with
    | None -> constr P.ScriptInfo.voting_tag [ voter ]
    | Some wrong_tag -> constr wrong_tag [ voter ]
  in
  constr P.ScriptContext.constr_tag [ txinfo_data; i 0; script_info ]

let ctx_of_script_info (script_info : U.data) : U.data =
  constr P.ScriptContext.constr_tag
    [ txinfo ~signatories:[] (); i 0; script_info ]

let minting_script_info = constr P.ScriptInfo.minting_tag [ fb pkh_a ]
let spending_script_info =
  constr P.ScriptInfo.spending_tag
    [ constr 0 [ b "in_tx"; i 0 ]; just (constr 0 [ fb pkh_a; i 2000 ]) ]
let rewarding_script_info =
  constr P.ScriptInfo.rewarding_tag [ constr 0 [ fb pkh_a ] ]
let certifying_script_info =
  constr P.ScriptInfo.certifying_tag [ i 0; constr 0 [ fb pkh_a; nothing ] ]
let proposing_script_info =
  constr P.ScriptInfo.proposing_tag [ i 0; constr 0 [ i 1_000_000; fb pkh_a ] ]

(* ------------------------------------------------------------------ *)
(* Compile / eval helpers (the MK exemplar)                            *)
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

let assert_refusal ~label ~code ~contains src =
  match compile_auto ~path:(label ^ ".karda") src with
  | Ok outcome when outcome.artifacts <> None ->
      assert_failure (label ^ ": expected refusal, compiled cleanly")
  | Ok _ -> assert_failure (label ^ ": expected refusal, no refusal raised")
  | Error message ->
      assert_bool
        (label ^ ": expected code " ^ code ^ " in: " ^ message)
        (contains_sub ~sub:code message);
      assert_bool
        (label ^ ": expected " ^ contains ^ " in: " ^ message)
        (contains_sub ~sub:contains message)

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
(* Sources (this lane's own minimal voting programs)                   *)
(* ------------------------------------------------------------------ *)

(** The voting four-part module form, parameterized per test.  The
    declared record BeneficiaryDatumV1.BeneficiaryDatum = Constr 0, one
    PubKeyHash field — exactly the CommitteeVoter Voter's own Constr
    shape (Constr 0 [PubKeyHash]). *)
let voting_source ?(comment = "/ voting policy: the voter is of this declared shape.")
    ?(imports = "imports:`PlutusV3`BeneficiaryDatumV1;")
    ?(body = "  1b\n")
    ?(combinator = "")
    ?(export = "PlutusV3.exportValidator[`compiledValidator;compiledValidator];")
    ?(policy_name = "votePolicy") () =
  let combinator =
    if combinator = "" then
      "compiledValidator:PlutusV3.votingValidator[\n  BeneficiaryDatumV1.BeneficiaryDatum;\n  "
      ^ policy_name ^ "\n ];"
    else combinator
  in
  String.concat "\n"
    [ comment; imports; policy_name ^ ":{[tx;voter]"; body; " };"; "";
      "/ The combinator fixes the voting purpose and the declared voter record.";
      combinator; "";
      "/ Entry selection is explicit; the binding name has no special meaning.";
      export ]

let atoms_source = voting_source ()

let signer_source =
  (* the context-only identity leg: the voter's declared key must be
     among the transaction's signatories *)
  voting_source ~policy_name:"voterSigns"
    ~body:"  require[\"the voter did not sign\";voter`beneficiary in tx`signatories];\n  1b\n"
    ()

let arity2_source =
  (* a TWO-field declared record under the one-field Voter: the declared
     shape can never match — fail-closed on every context *)
  voting_source
    ~imports:"imports:`PlutusV3`VestingDatumV1;"
    ~combinator:
      "compiledValidator:PlutusV3.votingValidator[\n  VestingDatumV1.VestingDatum;\n  votePolicy\n ];"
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

let test_form_voting_atoms _ =
  assert_check_positive "form-vote-1b" atoms_source;
  assert_check_positive "form-vote-0b" (voting_source ~body:"  0b\n" ())

let test_form_voting_signer_leg _ =
  assert_check_positive "form-vote-signer" signer_source

(* ------------------------------------------------------------------ *)
(* (b) Located diagnostics                                             *)
(* ------------------------------------------------------------------ *)

let test_diag_unknown_voter_key _ =
  assert_refusal_at ~label:"diag-vote-key" ~code:"KARD-E2826" ~line:4
    ~contains:"unknown voter key `nosuchfield"
    (voting_source ~body:"  require[\"x\";voter`nosuchfield];\n  1b\n" ());
  match compile_auto ~path:"diag-vote-key-wording.karda"
          (voting_source ~body:"  require[\"x\";voter`nosuchfield];\n  1b\n" ())
  with
  | Error message ->
      assert_bool
        ("expected the declared voter record wording in: " ^ message)
        (contains_sub ~sub:"the declared voter record BeneficiaryDatum" message)
  | Ok _ -> assert_failure "diag-vote-key-wording: expected refusal"

let test_diag_unknown_name _ =
  assert_refusal_at ~label:"diag-vote-name" ~code:"KARD-E2821" ~line:4
    ~contains:"unknown name `ghost"
    (voting_source ~body:"  require[\"x\";ghost];\n  1b\n" ())

let test_diag_undeclared_record _ =
  assert_refusal ~label:"diag-vote-record" ~code:"KARD-E2830"
    ~contains:"type NoSuchType is not declared by the imported module"
    (voting_source
       ~combinator:
         "compiledValidator:PlutusV3.votingValidator[\n  BeneficiaryDatumV1.NoSuchType;\n  votePolicy\n ];"
       ())

let test_diag_policy_arity _ =
  assert_refusal ~label:"diag-vote-arity" ~code:"KARD-E2830"
    ~contains:"exactly [tx;voter]"
    (String.concat "\n"
       [ "/ one-parameter policy under the voting combinator";
         "imports:`PlutusV3`BeneficiaryDatumV1;";
         "votePolicy:{[tx]";
         "  1b";
         " };";
         "compiledValidator:PlutusV3.votingValidator[";
         "  BeneficiaryDatumV1.BeneficiaryDatum;";
         "  votePolicy";
         " ];";
         "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ])

let test_diag_wrong_export_value _ =
  assert_refusal ~label:"diag-vote-export" ~code:"KARD-E2831"
    ~contains:"the registered value must be the votingValidator binding"
    (voting_source
       ~export:"PlutusV3.exportValidator[`compiledValidator;votePolicy];" ())

let test_diag_missing_combinator _ =
  assert_refusal ~label:"diag-vote-missing-combinator" ~code:"KARD-E2832"
    ~contains:"votingValidator"
    (String.concat "\n"
       [ "/ the four parts minus the combinator";
         "imports:`PlutusV3`BeneficiaryDatumV1;";
         "votePolicy:{[tx;voter]";
         "  1b";
         " };";
         "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ])

let test_diag_missing_export _ =
  assert_refusal ~label:"diag-vote-missing-export" ~code:"KARD-E2832"
    ~contains:"registers no entry"
    (String.concat "\n"
       [ "/ the four parts minus the registration";
         "imports:`PlutusV3`BeneficiaryDatumV1;";
         "votePolicy:{[tx;voter]";
         "  1b";
         " };";
         "compiledValidator:PlutusV3.votingValidator[";
         "  BeneficiaryDatumV1.BeneficiaryDatum;";
         "  votePolicy";
         " ];" ])

let test_diag_double_purpose_combinator _ =
  assert_refusal ~label:"diag-vote-double" ~code:"KARD-E2831"
    ~contains:"more than once"
    (String.concat "\n"
       [ "/ two purpose combinators: exactly one entry (KRD-05)";
         "imports:`PlutusV3`BeneficiaryDatumV1;";
         "votePolicy:{[tx;voter]";
         "  1b";
         " };";
         "other:PlutusV3.votingValidator[";
         "  BeneficiaryDatumV1.BeneficiaryDatum;";
         "  votePolicy";
         " ];";
         "compiledValidator:PlutusV3.votingValidator[";
         "  BeneficiaryDatumV1.BeneficiaryDatum;";
         "  votePolicy";
         " ];";
         "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ])

let test_diag_cross_unit_ordering _ =
  (* the voter's declared PubKeyHash field never orders against an
     integer (the like-units law names the key type under FAM-2) *)
  assert_refusal_at ~label:"diag-vote-cross-order" ~code:"KARD-E2823" ~line:4
    ~contains:"this comparison joins a payment key hash (PubKeyHash) with Integer"
    (voting_source ~body:"  require[\"x\";voter`beneficiary>=5];\n  1b\n" ())

(* ------------------------------------------------------------------ *)
(* (c) Value semantics — the accept/reject matrix on real V3 contexts  *)
(* ------------------------------------------------------------------ *)

let test_eval_role_matrix _ =
  (* the declared record (Constr 0, arity 1) IS the role predicate: a
     committee-member voter accepts; a DRep voter (Constr 1) and a stake
     pool voter (Constr 2) fail the declared shape *)
  let label = "eval-vote-role" in
  let arts = artifacts_of ~label (compile_auto ~path:(label ^ ".karda") atoms_source) in
  assert_accept ~label:(label ^ "-committee") arts
    (voting_ctx ~voter:(committee_voter voter_key) ~script_info_tag:None
       ~signatories:[] ());
  assert_reject ~label:(label ^ "-drep") arts
    (voting_ctx ~voter:(drep_voter "drep-key") ~script_info_tag:None
       ~signatories:[] ());
  assert_reject ~label:(label ^ "-stake-pool") arts
    (voting_ctx ~voter:(stake_pool_voter "pool-key") ~script_info_tag:None
       ~signatories:[] ())

let test_eval_signer_leg _ =
  (* the context-only identity leg: the voter's key hash read (the
     declared BeneficiaryDatum field) is a B cell — membership against
     the tx signatories runs on the REAL bytes *)
  let label = "eval-vote-signer" in
  let arts = artifacts_of ~label (compile_auto ~path:(label ^ ".karda") signer_source) in
  assert_accept ~label:(label ^ "-signs") arts
    (voting_ctx ~voter:(committee_voter voter_key) ~script_info_tag:None
       ~signatories:[ b other_key; b voter_key ] ());
  assert_reject ~label:(label ^ "-did-not-sign") arts
    (voting_ctx ~voter:(committee_voter voter_key) ~script_info_tag:None
       ~signatories:[ b other_key ] ())

let test_eval_boolean_boundary _ =
  let label = "eval-vote-0b" in
  let arts =
    artifacts_of ~label
      (compile_auto ~path:(label ^ ".karda") (voting_source ~body:"  0b\n" ()))
  in
  assert_reject ~label:(label ^ "-rejects") arts
    (voting_ctx ~voter:(committee_voter voter_key) ~script_info_tag:None
       ~signatories:[] ())

let test_eval_wrong_purpose _ =
  (* the wrong-purpose law, BOTH directions: the voting boundary rejects
     every other purpose's ScriptInfo, and the spending boundary rejects
     a voting ScriptInfo *)
  let label = "eval-vote-wrong-purpose" in
  let vote_arts =
    artifacts_of ~label:(label ^ "-vote")
      (compile_auto ~path:(label ^ "-vote.karda") atoms_source)
  in
  assert_reject ~label:(label ^ "-vote-on-minting") vote_arts
    (ctx_of_script_info minting_script_info);
  assert_reject ~label:(label ^ "-vote-on-spending") vote_arts
    (ctx_of_script_info spending_script_info);
  assert_reject ~label:(label ^ "-vote-on-rewarding") vote_arts
    (ctx_of_script_info rewarding_script_info);
  assert_reject ~label:(label ^ "-vote-on-certifying") vote_arts
    (ctx_of_script_info certifying_script_info);
  assert_reject ~label:(label ^ "-vote-on-proposing") vote_arts
    (ctx_of_script_info proposing_script_info);
  (* the spending locked policy on a VOTING ScriptInfo: reject *)
  let spending_source =
    String.concat "\n"
      [ "/ the locked spending policy";
        "imports:`PlutusV3`VestingDatumV1;";
        "claimLogic:{[tx;datum]";
        "  require[\"unauthorized\";(datum`beneficiary) in tx`signatories];";
        "  1b";
        " };";
        "compiledValidator:PlutusV3.spendingValidator[";
        "  VestingDatumV1.VestingDatum;";
        "  claimLogic";
        " ];";
        "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]
  in
  let spend_arts =
    artifacts_of ~label:(label ^ "-spend")
      (compile_auto ~path:(label ^ "-spend.karda") spending_source)
  in
  assert_reject ~label:(label ^ "-spend-on-voting") spend_arts
    (voting_ctx ~voter:(committee_voter voter_key) ~script_info_tag:None
       ~signatories:[ fb pkh_a ] ())

let test_eval_declared_shape_failclosed _ =
  (* a two-field declared record under the one-field Voter rejects on
     every context (arity 2 ≠ 1), and a non-Constr Voter fails the
     decode *)
  let label = "eval-vote-shape" in
  let arts = artifacts_of ~label (compile_auto ~path:(label ^ ".karda") arity2_source) in
  assert_reject ~label:(label ^ "-arity-2") arts
    (voting_ctx ~voter:(committee_voter voter_key) ~script_info_tag:None
       ~signatories:[] ());
  (* a malformed Voter: raw bytes, not a Constr *)
  assert_reject ~label:(label ^ "-voter-not-constr") arts
    (voting_ctx ~voter:(b "not-a-constr") ~script_info_tag:None
       ~signatories:[] ());
  (* a malformed ScriptInfo: raw bytes, not a Constr *)
  let malformed_ctx =
    constr P.ScriptContext.constr_tag
      [ txinfo ~signatories:[] (); i 0; b "not-a-context" ]
  in
  assert_reject ~label:(label ^ "-si-not-constr") arts malformed_ctx

(* ------------------------------------------------------------------ *)

let () =
  run_test_tt_main
    (TestList
       [ TestList
           [ "voting-atoms-form" >:: test_form_voting_atoms;
             "voting-signer-leg-form" >:: test_form_voting_signer_leg ];
         TestList
           [ "unknown-voter-key" >:: test_diag_unknown_voter_key;
             "unknown-name" >:: test_diag_unknown_name;
             "undeclared-record" >:: test_diag_undeclared_record;
             "policy-arity" >:: test_diag_policy_arity;
             "wrong-export-value" >:: test_diag_wrong_export_value;
             "missing-combinator" >:: test_diag_missing_combinator;
             "missing-export" >:: test_diag_missing_export;
             "double-purpose-combinator" >::
             test_diag_double_purpose_combinator;
             "cross-unit-ordering" >:: test_diag_cross_unit_ordering ];
         TestList
           [ "role-matrix" >:: test_eval_role_matrix;
             "signer-leg" >:: test_eval_signer_leg;
             "boolean-boundary" >:: test_eval_boolean_boundary;
             "wrong-purpose-both-directions" >:: test_eval_wrong_purpose;
             "declared-shape-fail-closed" >::
             test_eval_declared_shape_failclosed ] ])
