(* Residual-closure R3 lane XK — the karda proposing purpose boundary
   (WO-R3-XK): the locked four-part module form extends additively with
   the proposingValidator combinator —

     name:{[tx;proposal] ...};
     c:PlutusV3.proposingValidator[Module.Type; policy];

   The declared record Module.Type is the DATUM-DECLARED PROPOSAL
   PROCEDURE: the proposing ScriptInfo is Constr 5 [Integer;
   ProposalProcedure] (src/common/plutus_v3.ml ScriptInfo.proposing_tag),
   the combinator fixes the ScriptInfo shape (tag 5, exact arity 2) and
   the declared record's Constr tag + exact arity against the
   ProposalProcedure (field 1) — the V3 ProposalProcedure is itself
   Constr 0 [deposit; returnAddr; governanceAction]
   (src/cps/transform.ml:5548), so a tag-0 three-field record declares
   exactly the procedure shape, and the policy's second parameter reads
   the procedure's declared fields.  The lane declares TimeLockDatumV1.
   TimeLockDatum = Constr 0 [lockUntil; owner; beneficiary] — field ORDER
   maps the procedure: lockUntil (a PosixTime/Integer width) reads the
   deposit, owner (PubKeyHash) reads the return-address key hash — the
   context-only signatory membership leg — and beneficiary carries the
   governance action, an opaque nested Constr: no shape views exist on
   this surface, and a concrete use of that declared field fails the
   CEK, fail-closed.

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
       concrete teaching V3 ScriptContexts carrying a REAL proposing
       ScriptInfo: the deposit matrix (>= fence accept/reject on
       concrete lovelace deposits), the return-address signatory leg
       (accept/reject on concrete keys), the governance-action boundary
       (a concrete int use of the opaque slot fails the CEK), the 0b
       boundary, the WRONG-PURPOSE cases in BOTH directions (the
       proposing residual rejects spending/rewarding/minting/
       certifying/voting ScriptInfos; the spending residual rejects a
       proposing ScriptInfo), a declared arity the proposing shape
       cannot have (a one-field record under the three-field
       ProposalProcedure) rejecting on every context, and a malformed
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

(** V3 ProposalProcedure teaching shape (PlutusLedgerApi.V3 field order,
    transform.ml:5548): ProposalProcedure = Constr 0 [deposit;
    returnAddr; governanceAction].  The governance action is an opaque
    nested Constr (teaching shape: an empty-tag Constr). *)
let proposal_procedure ~(deposit : int) ~(return_addr : string) : U.data =
  (* owner and beneficiary are declared PubKeyHashes: 28 bytes each.
     The governance-action constructor is not that declaration. *)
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
(* Sources (this lane's own minimal proposing programs)                *)
(* ------------------------------------------------------------------ *)

(** The proposing four-part module form, parameterized per test.  The
    declared record TimeLockDatumV1.TimeLockDatum = Constr 0, three
    fields (lockUntil:PosixTime; owner:PubKeyHash; beneficiary:PubKeyHash)
    — exactly the ProposalProcedure's own Constr shape (Constr 0
    [deposit; returnAddr; governanceAction]): lockUntil reads the
    deposit, owner reads the return-address key, beneficiary carries the
    opaque governance action (a concrete use fails the CEK). *)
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
  (* the deposit leg: the declared lockUntil field IS the procedure's
     lovelace deposit — a bare Integer, comparable (PosixTime is an
     integer width, KRD-09) *)
  proposing_source ~policy_name:"depositFence"
    ~body:"  require[\"deposit too small\";proposal`lockUntil>=500];\n  1b\n"
    ()

let proposer_source =
  (* the context-only identity leg: the return-address key must be among
     the transaction's signatories *)
  proposing_source ~policy_name:"proposerSigns"
    ~body:"  require[\"the proposer did not sign\";proposal`owner in tx`signatories];\n  1b\n"
    ()

let gov_action_source =
  (* the governance-action boundary: the declared beneficiary field
     carries the opaque governance-action Constr — the check passes (a
     bytes-typed declared field; an integer ordering would refuse the
     like-units law, KARD-E2823), and the concrete byte-equality use
     runs on the raw Data cell: a Constr is never byte-equal, so the
     policy rejects fail-closed on every context *)
  proposing_source ~policy_name:"govAction"
    ~body:(Printf.sprintf
             "  require[\"unreachable\";proposal`beneficiary=\"%s\"];\n  1b\n"
             pkh_a)
    ()

let arity1_source =
  (* a ONE-field declared record under the three-field ProposalProcedure:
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
  (* the governance action is an opaque declared field: the equality
     CHECK passes (bytes), the boundary is runtime (pinned in the value
     section) *)
  assert_check_positive "form-prop-gov-action" gov_action_source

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
  (* the return-address declared field is bytes: ordering against an
     integer refuses (the like-units law) *)
  assert_refusal_at ~label:"diag-prop-cross-order" ~code:"KARD-E2823" ~line:4
    ~contains:"this comparison joins bytes with Integer"
    (proposing_source ~body:"  require[\"x\";proposal`owner>=5];\n  1b\n" ())

(* ------------------------------------------------------------------ *)
(* (c) Value semantics — the accept/reject matrix on real V3 contexts  *)
(* ------------------------------------------------------------------ *)

let test_eval_deposit_matrix _ =
  (* the deposit leg: the declared lockUntil field reads the
     procedure's lovelace deposit (a bare Integer) — the fence compares
     the REAL deposit *)
  let label = "eval-prop-deposit" in
  let arts = artifacts_of ~label (compile_auto ~path:(label ^ ".karda") deposit_source) in
  assert_accept ~label:(label ^ "-at-1000") arts
    (proposing_ctx ~procedure:(proposal_procedure ~deposit:1_000 ~return_addr:prop_key)
       ~script_info_tag:None ~signatories:[] ());
  assert_reject ~label:(label ^ "-at-100") arts
    (proposing_ctx ~procedure:(proposal_procedure ~deposit:100 ~return_addr:prop_key)
       ~script_info_tag:None ~signatories:[] ())

let test_eval_proposer_leg _ =
  (* the context-only identity leg: the return-address key read (the
     declared TimeLockDatum.owner field) is a B cell — membership against the
     tx signatories runs on the REAL bytes *)
  let label = "eval-prop-signer" in
  let arts = artifacts_of ~label (compile_auto ~path:(label ^ ".karda") proposer_source) in
  assert_accept ~label:(label ^ "-signs") arts
    (proposing_ctx
       ~procedure:(proposal_procedure ~deposit:1_000 ~return_addr:prop_key)
       ~script_info_tag:None ~signatories:[ b other_key; b prop_key ] ());
  assert_reject ~label:(label ^ "-did-not-sign") arts
    (proposing_ctx
       ~procedure:(proposal_procedure ~deposit:1_000 ~return_addr:prop_key)
       ~script_info_tag:None ~signatories:[ b other_key ] ())

let test_eval_gov_action_boundary _ =
  (* The declared beneficiary is a PubKeyHash. A constructor in that
     field is rejected by the cast, before the byte comparison. *)
  let label = "eval-prop-gov-action" in
  let arts = artifacts_of ~label (compile_auto ~path:(label ^ ".karda") gov_action_source) in
  let procedure =
    constr 0 [ i 1_000; b prop_key; constr 0 [] ]
  in
  assert_reject ~label:(label ^ "-constr-never-byte-equal") arts
    (proposing_ctx ~procedure ~script_info_tag:None ~signatories:[] ())

let test_eval_boolean_boundary _ =
  let label = "eval-prop-0b" in
  let arts =
    artifacts_of ~label
      (compile_auto ~path:(label ^ ".karda") (proposing_source ~body:"  0b\n" ()))
  in
  assert_reject ~label:(label ^ "-rejects") arts
    (proposing_ctx
       ~procedure:(proposal_procedure ~deposit:1_000 ~return_addr:prop_key)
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
       ~procedure:(proposal_procedure ~deposit:1_000 ~return_addr:prop_key)
       ~script_info_tag:None ~signatories:[ fb pkh_a ] ())

let test_eval_declared_shape_failclosed _ =
  (* a one-field declared record under the three-field ProposalProcedure
     rejects on every context (arity 1 ≠ 3), and a non-Constr procedure
     fails the decode *)
  let label = "eval-prop-shape" in
  let arts = artifacts_of ~label (compile_auto ~path:(label ^ ".karda") arity1_source) in
  assert_reject ~label:(label ^ "-arity-1") arts
    (proposing_ctx
       ~procedure:(proposal_procedure ~deposit:1_000 ~return_addr:prop_key)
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
             "governance-action-boundary" >:: test_eval_gov_action_boundary;
             "boolean-boundary" >:: test_eval_boolean_boundary;
             "wrong-purpose-both-directions" >:: test_eval_wrong_purpose;
             "declared-shape-fail-closed" >::
             test_eval_declared_shape_failclosed ] ])
