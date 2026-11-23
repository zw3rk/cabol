(* Residual-closure R3 lane XK — the karda proposing purpose boundary
   (WO-R3-XK): the locked four-part module form extends additively with
   the proposingValidator combinator —

     name:{[tx;proposal] ...};
     c:PlutusV3.proposingValidator[Module.Type; policy];

   The declared record is synthetic. TimeLockDatumV1.TimeLockDatum is
   Constr 0 with lockUntil (POSIXTime), owner (PubKeyHash), and
   beneficiary (PubKeyHash). It is not the ledger ProposalProcedure,
   whose fields are a deposit, a return address, and a governance
   action. The proposing ScriptInfo is Constr 5 [Integer; procedure]
   (src/common/plutus_v3.ml ScriptInfo.proposing_tag). The combinator
   fixes that ScriptInfo shape (tag 5, exact arity 2) and checks the
   declared record's tag and exact field count against field 1. The
   deposit test compares the integer in lockUntil. The signer test
   looks up owner in the signatories. A constructor in beneficiary is
   a malformed PubKeyHash and the cast rejects with the error term.

   Per test kind (the MK minting exemplar test_karda_minting_route.ml):

   (a) check-positive — minimal proposingValidator module files (Boolean
       atoms, the deposit fence, the return-address membership leg);
   (b) located diagnostics — the exact KARD-E28xx code (AND line where
       span-located): unknown proposal key (the proposal noun), unknown
       name, undeclared declared record, policy arity ≠ 2 ("exactly
       [tx;proposal]"), wrong export binding, missing combinator (the
       message names the proposing spelling), missing export, double
       purpose combinator, cross-unit ordering;
   (c) value semantics — compiled residuals evaluated (BE-009 CEK) on
       concrete teaching V3 ScriptContexts carrying a proposing
       ScriptInfo: the deposit comparison (accept and reject on the
       integer in lockUntil), the owner signatory leg (accept and
       reject on concrete keys), a constructor in the declared
       beneficiary PubKeyHash (the error term), the 0b boundary, the
       WRONG-PURPOSE cases in BOTH directions (the proposing residual
       rejects spending/rewarding/minting/certifying/voting
       ScriptInfos; the spending residual rejects a proposing
       ScriptInfo), a one-field declared record against the three-field
       TimeLock record rejecting on every context, and a malformed
       (non-Constr) ScriptInfo failing the decode. *)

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
    return-address identity leg reads them). *)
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
      b "proposing-route-teaching-tx"; (* 11 tx id *)
      U.Map []; (* 12 votes *)
      empty_list; (* 13 proposals *)
      nothing; (* 14 treasury *)
      nothing (* 15 donation *) ]

(** A synthetic TimeLock record: Constr 0 [integer; 28-byte owner;
    28-byte beneficiary]. It is not a ledger ProposalProcedure. *)
let synthetic_record ~(deposit : int) ~(return_addr : string) : U.data =
  constr 0 [ i deposit; b return_addr; b (String.make 28 'b') ]

let prop_key = String.make 28 'p'
let other_key = String.make 28 'o'

(** A proposing ScriptContext: ScriptInfo = Constr 5 [index; procedure].
    [script_info_tag] swaps the whole purpose tag for the wrong-purpose
    fail-closed cases. *)
let proposing_ctx ~(procedure : U.data) ~(script_info_tag : int option)
    ~(signatories : U.data list) () =
  let txinfo_data = txinfo ~signatories () in
  let script_info =
    match script_info_tag with
    | None -> constr P.ScriptInfo.proposing_tag [ i 0; procedure ]
    | Some wrong_tag -> constr wrong_tag [ i 0; procedure ]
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
let voting_script_info = constr P.ScriptInfo.voting_tag [ constr 0 [ fb pkh_a ] ]

(* ------------------------------------------------------------------ *)
(* Compile / eval helpers (the MK exemplar)                            *)
(* ------------------------------------------------------------------ *)

let compile_auto ~path src =
  try Ok (Surface.compile_auto ~path src) with
  | Invalid_argument message -> Error message

let compile_auto_o1 ~path src =
  try
    Ok
      (Surface.compile_auto_with
         ~requested_optimization:Cabol_common.Optimization_level.O1 ~path src)
  with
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

let assert_error_term ~label arts ctx =
  let outcome = eval arts ctx in
  assert_bool
    (Printf.sprintf "%s: expected Failure(\"error term\"), got %s" label
       (Eval.string_of_outcome outcome))
    (Eval.string_of_outcome outcome = "Failure(\"error term\")")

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
(* Sources (this lane's own minimal proposing programs)                *)
(* ------------------------------------------------------------------ *)

(** The proposing four-part module form, parameterized per test.  The
    declared record TimeLockDatumV1.TimeLockDatum is a synthetic Constr 0
    of lockUntil (POSIXTime), owner (PubKeyHash), and beneficiary
    (PubKeyHash). It is not the ledger ProposalProcedure. *)
let proposing_source ?(comment = "/ proposing policy: the proposal is of this declared shape.")
    ?(imports = "imports:`PlutusV3`TimeLockDatumV1;")
    ?(body = "  1b\n")
    ?(combinator = "")
    ?(export = "PlutusV3.exportValidator[`compiledValidator;compiledValidator];")
    ?(policy_name = "propPolicy") () =
  let combinator =
    if combinator = "" then
      "compiledValidator:PlutusV3.proposingValidator[\n  TimeLockDatumV1.TimeLockDatum;\n  "
      ^ policy_name ^ "\n ];"
    else combinator
  in
  String.concat "\n"
    [ comment; imports; policy_name ^ ":{[tx;proposal]"; body; " };"; "";
      "/ The combinator fixes the proposing purpose and the declared proposal record.";
      combinator; "";
      "/ Entry selection is explicit; the binding name has no special meaning.";
      export ]

let atoms_source = proposing_source ()

let deposit_source =
  (* lockUntil is the integer in the synthetic record. POSIXTime is an
     integer, so the comparison is the deposit assertion. *)
  proposing_source ~policy_name:"depositFence"
    ~body:"  require[\"deposit too small\";proposal`lockUntil>=500];\n  1b\n"
    ()

let proposer_source =
  (* owner is the 28-byte key in the synthetic record. Membership tests
     that key against the signatories. *)
  proposing_source ~policy_name:"proposerSigns"
    ~body:"  require[\"the proposer did not sign\";proposal`owner in tx`signatories];\n  1b\n"
    ()

let malformed_field_source =
  (* beneficiary is a declared PubKeyHash. The 0x source comparison
     typechecks (FAM-2: the 56-hex string no longer denotes a key). A
     constructor in that field is malformed and the cast rejects with
     the error term, before the comparison. *)
  proposing_source ~policy_name:"fieldCheck"
    ~body:(Printf.sprintf
             "  require[\"unreachable\";proposal`beneficiary=0x%s];\n  1b\n"
             pkh_a)
    ()

let arity1_source =
  (* a one-field declared record against the three-field TimeLock record:
     the declared shape can never match — fail-closed on every context *)
  proposing_source
    ~imports:"imports:`PlutusV3`BeneficiaryDatumV1;"
    ~combinator:
      "compiledValidator:PlutusV3.proposingValidator[\n  BeneficiaryDatumV1.BeneficiaryDatum;\n  propPolicy\n ];"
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

let test_form_proposing_atoms _ =
  assert_check_positive "form-prop-1b" atoms_source;
  assert_check_positive "form-prop-0b" (proposing_source ~body:"  0b\n" ())

let test_form_proposing_legs _ =
  assert_check_positive "form-prop-deposit" deposit_source;
  assert_check_positive "form-prop-signer" proposer_source;
  (* the beneficiary comparison typechecks. The malformed constructor
     is a runtime field, asserted in the value section. *)
  assert_check_positive "form-prop-malformed-field" malformed_field_source

(* ------------------------------------------------------------------ *)
(* (b) Located diagnostics                                             *)
(* ------------------------------------------------------------------ *)

let test_diag_unknown_proposal_key _ =
  assert_refusal_at ~label:"diag-prop-key" ~code:"KARD-E2826" ~line:4
    ~contains:"unknown proposal key `nosuchfield"
    (proposing_source ~body:"  require[\"x\";proposal`nosuchfield];\n  1b\n" ());
  match compile_auto ~path:"diag-prop-key-wording.karda"
          (proposing_source ~body:"  require[\"x\";proposal`nosuchfield];\n  1b\n" ())
  with
  | Error message ->
      assert_bool
        ("expected the declared proposal record wording in: " ^ message)
        (contains_sub ~sub:"the declared proposal record TimeLockDatum" message)
  | Ok _ -> assert_failure "diag-prop-key-wording: expected refusal"

let test_diag_unknown_name _ =
  assert_refusal_at ~label:"diag-prop-name" ~code:"KARD-E2821" ~line:4
    ~contains:"unknown name `ghost"
    (proposing_source ~body:"  require[\"x\";ghost];\n  1b\n" ())

let test_diag_undeclared_record _ =
  assert_refusal ~label:"diag-prop-record" ~code:"KARD-E2830"
    ~contains:"type NoSuchType is not declared by the imported module"
    (proposing_source
       ~combinator:
         "compiledValidator:PlutusV3.proposingValidator[\n  TimeLockDatumV1.NoSuchType;\n  propPolicy\n ];"
       ())

let test_diag_policy_arity _ =
  assert_refusal ~label:"diag-prop-arity" ~code:"KARD-E2830"
    ~contains:"exactly [tx;proposal]"
    (String.concat "\n"
       [ "/ one-parameter policy under the proposing combinator";
         "imports:`PlutusV3`TimeLockDatumV1;";
         "propPolicy:{[tx]";
         "  1b";
         " };";
         "compiledValidator:PlutusV3.proposingValidator[";
         "  TimeLockDatumV1.TimeLockDatum;";
         "  propPolicy";
         " ];";
         "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ])

let test_diag_wrong_export_value _ =
  assert_refusal ~label:"diag-prop-export" ~code:"KARD-E2831"
    ~contains:"the registered value must be the proposingValidator binding"
    (proposing_source
       ~export:"PlutusV3.exportValidator[`compiledValidator;propPolicy];" ())

let test_diag_missing_combinator _ =
  assert_refusal ~label:"diag-prop-missing-combinator" ~code:"KARD-E2832"
    ~contains:"proposingValidator"
    (String.concat "\n"
       [ "/ the four parts minus the combinator";
         "imports:`PlutusV3`TimeLockDatumV1;";
         "propPolicy:{[tx;proposal]";
         "  1b";
         " };";
         "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ])

let test_diag_missing_export _ =
  assert_refusal ~label:"diag-prop-missing-export" ~code:"KARD-E2832"
    ~contains:"registers no entry"
    (String.concat "\n"
       [ "/ the four parts minus the registration";
         "imports:`PlutusV3`TimeLockDatumV1;";
         "propPolicy:{[tx;proposal]";
         "  1b";
         " };";
         "compiledValidator:PlutusV3.proposingValidator[";
         "  TimeLockDatumV1.TimeLockDatum;";
         "  propPolicy";
         " ];" ])

let test_diag_double_purpose_combinator _ =
  assert_refusal ~label:"diag-prop-double" ~code:"KARD-E2831"
    ~contains:"more than once"
    (String.concat "\n"
       [ "/ two purpose combinators: exactly one entry (KRD-05)";
         "imports:`PlutusV3`TimeLockDatumV1;";
         "propPolicy:{[tx;proposal]";
         "  1b";
         " };";
         "other:PlutusV3.mintingValidator[";
         "  TimeLockDatumV1.TimeLockDatum;";
         "  propPolicy";
         " ];";
         "compiledValidator:PlutusV3.proposingValidator[";
         "  TimeLockDatumV1.TimeLockDatum;";
         "  propPolicy";
         " ];";
         "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ])

let test_diag_cross_unit_ordering _ =
  (* the return-address declared PubKeyHash field never orders against
     an integer (the like-units law names the key type under FAM-2) *)
  assert_refusal_at ~label:"diag-prop-cross-order" ~code:"KARD-E2823" ~line:4
    ~contains:"this comparison joins a payment key hash (PubKeyHash) with Integer"
    (proposing_source ~body:"  require[\"x\";proposal`owner>=5];\n  1b\n" ())

(* ------------------------------------------------------------------ *)
(* (c) Value semantics — the accept/reject matrix on real V3 contexts  *)
(* ------------------------------------------------------------------ *)

let test_eval_deposit_matrix _ =
  (* lockUntil is the integer of the synthetic record. 1000 accepts the
     fence and 100 rejects it. *)
  let label = "eval-prop-deposit" in
  let arts = artifacts_of ~label (compile_auto ~path:(label ^ ".karda") deposit_source) in
  assert_accept ~label:(label ^ "-at-1000") arts
    (proposing_ctx ~procedure:(synthetic_record ~deposit:1_000 ~return_addr:prop_key)
       ~script_info_tag:None ~signatories:[] ());
  assert_reject ~label:(label ^ "-at-100") arts
    (proposing_ctx ~procedure:(synthetic_record ~deposit:100 ~return_addr:prop_key)
       ~script_info_tag:None ~signatories:[] ())

let test_eval_proposer_leg _ =
  (* owner is the 28-byte key of the synthetic record. Membership
     accepts when that key signs and rejects when it does not. *)
  let label = "eval-prop-signer" in
  let arts = artifacts_of ~label (compile_auto ~path:(label ^ ".karda") proposer_source) in
  assert_accept ~label:(label ^ "-signs") arts
    (proposing_ctx
       ~procedure:(synthetic_record ~deposit:1_000 ~return_addr:prop_key)
       ~script_info_tag:None ~signatories:[ b other_key; b prop_key ] ());
  assert_reject ~label:(label ^ "-did-not-sign") arts
    (proposing_ctx
       ~procedure:(synthetic_record ~deposit:1_000 ~return_addr:prop_key)
       ~script_info_tag:None ~signatories:[ b other_key ] ())

let test_eval_malformed_beneficiary _ =
  (* beneficiary is a declared PubKeyHash. A constructor in that field
     is malformed. D2 (2026-11-05) drops the kind probe at the default
     level, so the guarded unBData faults; at -O1 the cast rejects
     with the error term. *)
  let label = "eval-prop-malformed-field" in
  let arts =
    artifacts_of ~label
      (compile_auto ~path:(label ^ ".karda") malformed_field_source)
  in
  let arts_o1 =
    artifacts_of ~label:(label ^ "-o1")
      (compile_auto_o1 ~path:(label ^ ".karda") malformed_field_source)
  in
  let procedure = constr 0 [ i 1_000; b prop_key; constr 0 [] ] in
  let ctx = proposing_ctx ~procedure ~script_info_tag:None ~signatories:[] () in
  let fault = "Failure(\"unBData: expected B Data\")" in
  assert_equal ~msg:(label ^ "-constructor-in-pubkeyhash")
    ~printer:(fun s -> s) fault (Eval.string_of_outcome (eval arts ctx));
  assert_error_term ~label:(label ^ "-constructor-in-pubkeyhash-o1") arts_o1
    ctx

let test_eval_boolean_boundary _ =
  let label = "eval-prop-0b" in
  let arts =
    artifacts_of ~label
      (compile_auto ~path:(label ^ ".karda") (proposing_source ~body:"  0b\n" ()))
  in
  assert_reject ~label:(label ^ "-rejects") arts
    (proposing_ctx
       ~procedure:(synthetic_record ~deposit:1_000 ~return_addr:prop_key)
       ~script_info_tag:None ~signatories:[] ())

let test_eval_wrong_purpose _ =
  (* the wrong-purpose law, BOTH directions: the proposing boundary
     rejects every other purpose's ScriptInfo, and the spending boundary
     rejects a proposing ScriptInfo *)
  let label = "eval-prop-wrong-purpose" in
  let prop_arts =
    artifacts_of ~label:(label ^ "-prop")
      (compile_auto ~path:(label ^ "-prop.karda") atoms_source)
  in
  assert_reject ~label:(label ^ "-prop-on-minting") prop_arts
    (ctx_of_script_info minting_script_info);
  assert_reject ~label:(label ^ "-prop-on-spending") prop_arts
    (ctx_of_script_info spending_script_info);
  assert_reject ~label:(label ^ "-prop-on-rewarding") prop_arts
    (ctx_of_script_info rewarding_script_info);
  assert_reject ~label:(label ^ "-prop-on-certifying") prop_arts
    (ctx_of_script_info certifying_script_info);
  assert_reject ~label:(label ^ "-prop-on-voting") prop_arts
    (ctx_of_script_info voting_script_info);
  (* the spending locked policy on a PROPOSING ScriptInfo: reject *)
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
  assert_reject ~label:(label ^ "-spend-on-proposing") spend_arts
    (proposing_ctx
       ~procedure:(synthetic_record ~deposit:1_000 ~return_addr:prop_key)
       ~script_info_tag:None ~signatories:[ fb pkh_a ] ())

let test_eval_declared_shape_failclosed _ =
  (* a one-field declared record against the three-field TimeLock record
     rejects on every context (arity 1 ≠ 3), and a non-Constr procedure
     fails the decode *)
  let label = "eval-prop-shape" in
  let arts = artifacts_of ~label (compile_auto ~path:(label ^ ".karda") arity1_source) in
  assert_reject ~label:(label ^ "-arity-1") arts
    (proposing_ctx
       ~procedure:(synthetic_record ~deposit:1_000 ~return_addr:prop_key)
       ~script_info_tag:None ~signatories:[] ());
  (* a malformed procedure: raw bytes, not a Constr *)
  assert_reject ~label:(label ^ "-proc-not-constr") arts
    (proposing_ctx ~procedure:(b "not-a-constr") ~script_info_tag:None
       ~signatories:[] ());
  (* a malformed ScriptInfo: raw bytes, not a Constr *)
  let malformed_ctx =
    constr P.ScriptContext.constr_tag
      [ txinfo ~signatories:[] (); i 0; b "not-a-context" ]
  in
  assert_reject ~label:(label ^ "-si-not-constr") arts malformed_ctx

let test_eval_index_kind_law _ =
  (* the index field is an Integer: bytes in the index position fail
     closed with the error term (lane 48r2 S5) *)
  let label = "eval-prop-index-kind" in
  let arts =
    artifacts_of ~label (compile_auto ~path:(label ^ ".karda") atoms_source)
  in
  assert_error_term ~label:(label ^ "-bytes-index") arts
    (ctx_of_script_info
       (constr P.ScriptInfo.proposing_tag
          [ b "not-an-index";
            synthetic_record ~deposit:1_000 ~return_addr:prop_key ]))

(* ------------------------------------------------------------------ *)

let () =
  run_test_tt_main
    (TestList
       [ TestList
           [ "proposing-atoms-form" >:: test_form_proposing_atoms;
             "proposing-legs-form" >:: test_form_proposing_legs ];
         TestList
           [ "unknown-proposal-key" >:: test_diag_unknown_proposal_key;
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
           [ "deposit-matrix" >:: test_eval_deposit_matrix;
             "proposer-leg" >:: test_eval_proposer_leg;
             "malformed-beneficiary-field" >:: test_eval_malformed_beneficiary;
             "boolean-boundary" >:: test_eval_boolean_boundary;
             "wrong-purpose-both-directions" >:: test_eval_wrong_purpose;
             "declared-shape-fail-closed" >::
             test_eval_declared_shape_failclosed;
             "index-kind-law" >:: test_eval_index_kind_law ] ])
