(* Gap-closure XR — the karda rewarding purpose boundary (WO-XR-karda).

   The lane's definition of done, per test kind (mirrors the QR locked-route
   exemplar test_karda_locked_route.ml):

   (a) check-positive — minimal rewardingValidator module files of this
       lane's own writing: the four-part module form with the rewarding
       combinator (imports:, the pure policy lambda {[tx;cred]}, the
       combinator, the export), the declared-record credential views in
       membership / equality / validity-fence policies, and Boolean atoms;
   (b) located diagnostics — the exact KARD-E28xx code AND source line for
       a malformed use of each new shape: unknown credential key (the
       credential noun), unknown name, wrong export binding, missing
       combinator, double purpose combinator, unresolved import,
       undeclared declared-record type, cross-unit comparisons against the
       credential, the bare credential in a byte slot, policy arity ≠ 2
       ("exactly [tx;cred]"), and the parser's combinator-name refusal;
   (c) value-level semantics — compiled residuals evaluated (BE-009 CEK) on
       concrete teaching V3 ScriptContexts carrying a REAL rewarding
       ScriptInfo (Constr 2 [Credential], PubKeyCredential = Constr 0 [B],
       ScriptCredential = Constr 1 [B]): the accept/reject matrix (stake
       key signed / not signed / empty, bytewise payload equality, the
       validity fence under the rewarding purpose, the 0b/1b boundary),
       the WRONG-PURPOSE cases both directions (the rewarding residual
       rejects a spending ScriptInfo; the spending residual rejects a
       rewarding ScriptInfo), and the declared-record shape law
       fail-closed (wrong Constr tag, wrong arity, malformed credential,
       malformed payload).

   V3 Data shapes (src/common/plutus_v3.ml): ScriptContext = Constr 0
   [TxInfo; Redeemer; ScriptInfo]; rewarding ScriptInfo = Constr 2
   [Credential] with the credential at field 0; the teaching declared
   record BeneficiaryDatumV1.BeneficiaryDatum = Constr 0
   [beneficiary: PubKeyHash] (the mined module set's datum-declared
   credential record — exactly the PubKeyCredential shape). *)

open OUnit2
open Cabol_backend
open Cabol_karda

module Eval = Eval_reference
module U = Cabol_uplc.Uplc_ast
module P = Cabol_common.Plutus_v3

let pkh_a = String.concat "" (List.init 28 (fun _ -> "aa"))
let pkh_b = String.concat "" (List.init 28 (fun _ -> "bb"))

(* ------------------------------------------------------------------ *)
(* V3 Data fixture builders (the locked-route exemplar's shapes)       *)
(* ------------------------------------------------------------------ *)

let constr tag fields = U.Constr (Z.of_int tag, fields)
let b s = U.B (Bytes.of_string s)
let fb (s : string) = U.B (Option.get (Residual_line_dsl.decode_hex s))
let i n = U.I (Z.of_int n)
let dlist xs = U.DataList xs
let nothing = constr P.Maybe.nothing_tag []
let just d = constr P.Maybe.just_tag [ d ]

type extended = Finite of int | Neg_inf | Pos_inf

let bound_data ~closed (extended : extended) =
  let ext =
    match extended with
    | Finite t -> constr P.Interval.Extended.finite_tag [ i t ]
    | Neg_inf -> constr P.Interval.Extended.neg_inf_tag []
    | Pos_inf -> constr P.Interval.Extended.pos_inf_tag []
  in
  constr P.Interval.Bound.constr_tag [ ext; constr (if closed then 1 else 0) [] ]

let interval_data ~(lower_closed : bool) (lower : extended) =
  constr P.Interval.constr_tag
    [ bound_data ~closed:lower_closed lower;
      bound_data ~closed:true Pos_inf ]

let value_map lovelace = U.Map [ (b "", U.Map [ (b "", i lovelace) ]) ]
let no_output_datum = constr P.OutputDatum.no_datum_tag []
let ledger_address pkh = constr 0 [ constr 0 [ fb pkh ]; nothing ]
let txout address value =
  constr P.TxOut.constr_tag
    [ ledger_address address; value; no_output_datum; nothing ]

let txin address value =
  constr 0 [ constr 0 [ b "in_tx"; i 0 ]; txout address value ]

(** The 16-field teaching TxInfo (same shape as the locked-route suite). *)
let txinfo ~(valid_range : U.data) ~(signatories : U.data list) () =
  let empty_list = dlist [] in
  let empty_map = U.Map [] in
  constr P.TxInfo.constr_tag
    [ dlist [ txin pkh_b (value_map 10) ];
      (* 0 inputs *)
      empty_list; (* 1 ref inputs *)
      dlist [ txout pkh_b (value_map 5) ];
      (* 2 outputs *)
      i 0; (* 3 fee *)
      empty_map; (* 4 mint *)
      empty_list; (* 5 certs *)
      empty_map; (* 6 wdrl *)
      valid_range; (* 7 valid range *)
      dlist signatories;
      (* 8 signatories — DECODED key bytes *)
      empty_map; (* 9 redeemers *)
      empty_map; (* 10 datums *)
      b "rewarding-route-teaching-tx"; (* 11 tx id *)
      empty_map; (* 12 votes *)
      empty_list; (* 13 proposals *)
      nothing; (* 14 treasury *)
      nothing (* 15 donation *) ]

(** A rewarding ScriptContext: ScriptInfo = Constr 2 [credential] (the
    credential at field 0; [script_info_tag] swaps the whole purpose tag
    for the wrong-purpose fail-closed cases). *)
let rewarding_ctx ~(credential : U.data) ~(script_info_tag : int option)
    ~(signatories : U.data list) ~lower_closed (lower : extended) () =
  let txinfo_data =
    txinfo
      ~valid_range:(interval_data ~lower_closed lower)
      ~signatories ()
  in
  let script_info =
    match script_info_tag with
    | None -> constr P.ScriptInfo.rewarding_tag [ credential ]
    | Some wrong_tag -> constr wrong_tag [ credential ]
  in
  constr P.ScriptContext.constr_tag [ txinfo_data; i 0; script_info ]

(** A spending ScriptContext (the wrong-purpose cross case for the
    rewarding residual): ScriptInfo = Constr 1 [TxOutRef; Maybe Datum]. *)
let spending_ctx ~(signatories : U.data list) () =
  let txinfo_data =
    txinfo
      ~valid_range:(interval_data ~lower_closed:true (Finite 2000))
      ~signatories ()
  in
  let script_info =
    constr P.ScriptInfo.spending_tag
      [ constr 0 [ b "in_tx"; i 0 ]; just (constr 0 [ fb pkh_a; i 2000 ]) ]
  in
  constr P.ScriptContext.constr_tag [ txinfo_data; i 0; script_info ]

(** V3 Credential shapes: PubKeyCredential = Constr 0 [B pkh],
    ScriptCredential = Constr 1 [B hash]. *)
let pubkey_cred pkh = constr 0 [ fb pkh ]
let script_cred hash = constr 1 [ fb hash ]

(* ------------------------------------------------------------------ *)
(* Compile / eval helpers (the locked-route exemplar)                  *)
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

(** The located diagnostic carries line and column. *)
let assert_refusal_at ~label ~code ~line src =
  match compile_auto ~path:(label ^ ".karda") src with
  | Ok _ -> assert_failure (label ^ ": expected refusal, compiled cleanly")
  | Error message ->
      assert_bool
        (label ^ ": expected code " ^ code ^ " in: " ^ message)
        (contains_sub ~sub:code message);
      let expect = Printf.sprintf "line %d," line in
      assert_bool
        (label ^ ": expected located span at " ^ expect ^ " in: " ^ message)
        (contains_sub ~sub:expect message)

(* ------------------------------------------------------------------ *)
(* Sources (this lane's own minimal rewarding programs)                *)
(* ------------------------------------------------------------------ *)

(** The rewarding four-part module form, parameterized per test. *)
let rewarding_source ?(comment = "/ reward claim policy: the stake key holder signs.")
    ?(imports = "imports:`PlutusV3`BeneficiaryDatumV1;")
    ?(body = "  require[\"unauthorized\";cred`beneficiary in tx`signatories];\n  1b\n")
    ?(combinator =
       "compiledValidator:PlutusV3.rewardingValidator[\n  BeneficiaryDatumV1.BeneficiaryDatum;\n  claimReward\n ];")
    ?(export = "PlutusV3.exportValidator[`compiledValidator;compiledValidator];")
    ?(pre = "") () =
  String.concat "\n"
    [ comment; imports; "claimReward:{[tx;cred]"; body; " };"; "";
      "/ The combinator fixes the rewarding purpose and the declared credential record.";
      combinator; "";
      "/ Entry selection is explicit; the binding name has no special meaning.";
      export ]
  |> fun text -> if pre = "" then text else pre ^ "\n" ^ text

let membership_source = rewarding_source ()

(* FAM-2: the source-level key literal spells bytes as hex. *)
let hex_of s =
  let buf = Buffer.create (2 * String.length s) in
  String.iter
    (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
    s;
  Buffer.contents buf

let equality_source =
  (* the 0x literal denotes the teaching credential's 28 0x61 payload
     bytes (FAM-2: a quoted string is bytes, never a key) *)
  rewarding_source
    ~body:
      (Printf.sprintf
         "  require[\"wrong account\";cred`beneficiary=0x%s];\n  1b\n"
         (hex_of (String.make 28 'a'))) ()

let bound_field_source =
  (* the declared field read through a binding (the decode-at-use repr law) *)
  rewarding_source
    ~body:
      (Printf.sprintf
         "  b:cred`beneficiary;\n  require[\"wrong account\";b=0x%s];\n  1b\n"
         (hex_of (String.make 28 'a'))) ()

let fence_source =
  rewarding_source ~body:"  require[\"too early\";tx[`validity;`from]>=1000];\n  1b\n" ()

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

let test_form_rewarding_membership _ =
  assert_check_positive "form-reward-membership" membership_source

let test_form_rewarding_equality _ =
  assert_check_positive "form-reward-equality" equality_source

let test_form_rewarding_fence _ = assert_check_positive "form-reward-fence" fence_source

let test_form_rewarding_atoms _ =
  assert_check_positive "form-reward-0b" (rewarding_source ~body:"  0b\n" ());
  assert_check_positive "form-reward-1b" (rewarding_source ~body:"  1b\n" ())

(* ------------------------------------------------------------------ *)
(* (b) Located diagnostics                                             *)
(* ------------------------------------------------------------------ *)

let test_diag_unknown_credential_key _ =
  assert_refusal_at ~label:"diag-cred-key" ~code:"KARD-E2826" ~line:4
    (rewarding_source ~body:"  require[\"x\";cred`nosuchfield];\n  1b\n" ())

let test_diag_unknown_credential_key_wording _ =
  match compile_auto ~path:"diag-cred-key-wording.karda"
          (rewarding_source ~body:"  require[\"x\";cred`nosuchfield];\n  1b\n" ())
  with
  | Error message ->
      assert_bool
        ("expected the credential noun wording in: " ^ message)
        (contains_sub ~sub:"unknown credential key `nosuchfield" message);
      assert_bool
        ("expected the declared record wording in: " ^ message)
        (contains_sub ~sub:"the declared credential record BeneficiaryDatum" message)
  | Ok _ -> assert_failure "diag-cred-key-wording: expected refusal"

let test_diag_unknown_name _ =
  assert_refusal_at ~label:"diag-reward-name" ~code:"KARD-E2821" ~line:4
    (rewarding_source ~body:"  require[\"x\";ghost];\n  1b\n" ())

let test_diag_unknown_module _ =
  assert_refusal_at ~label:"diag-reward-module" ~code:"KARD-E2810" ~line:2
    (rewarding_source ~imports:"imports:`PlutusV3`NoSuchModuleV1;" ())

let test_diag_undeclared_record _ =
  assert_refusal ~label:"diag-reward-record" ~code:"KARD-E2830"
    ~contains:"type VestingDatum is not declared by the imported module"
    (rewarding_source
       ~combinator:
         "compiledValidator:PlutusV3.rewardingValidator[\n  BeneficiaryDatumV1.VestingDatum;\n  claimReward\n ];"
       ())

let test_diag_module_not_imported _ =
  assert_refusal ~label:"diag-reward-not-imported" ~code:"KARD-E2810"
    ~contains:"is not imported by this artifact's imports: line"
    (rewarding_source ~imports:"imports:`PlutusV3`VestingDatumV1;" ())

let test_diag_cross_unit_ordering _ =
  (* the credential payload is bytes; ordering against an integer refuses *)
  assert_refusal_at ~label:"diag-reward-cross-unit" ~code:"KARD-E2823" ~line:4
    (rewarding_source ~body:"  require[\"x\";cred`beneficiary>=5];\n  1b\n" ())

let test_diag_cross_unit_equality _ =
  assert_refusal_at ~label:"diag-reward-cross-eq" ~code:"KARD-E2823" ~line:4
    (rewarding_source ~body:"  require[\"x\";cred`beneficiary=5];\n  1b\n" ())

let test_diag_bare_credential_membership _ =
  (* the bare credential is not a byte value: it compares only through its
     declared views (the boundary never fabricates identity, FAM-2) *)
  assert_refusal_at ~label:"diag-reward-bare-cred" ~code:"KARD-E2825" ~line:4
    (rewarding_source ~body:"  require[\"x\";cred in tx`signatories];\n  1b\n" ())

let test_diag_policy_arity _ =
  assert_refusal ~label:"diag-reward-arity" ~code:"KARD-E2830"
    ~contains:"exactly [tx;cred]"
    (String.concat "\n"
       [ "/ one-parameter policy under the rewarding combinator";
         "imports:`PlutusV3`BeneficiaryDatumV1;";
         "claimReward:{[tx]";
         "  1b";
         " };";
         "compiledValidator:PlutusV3.rewardingValidator[";
         "  BeneficiaryDatumV1.BeneficiaryDatum;";
         "  claimReward";
         " ];";
         "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ])

let test_diag_wrong_export_value _ =
  assert_refusal ~label:"diag-reward-export" ~code:"KARD-E2831"
    ~contains:"the registered value must be the rewardingValidator binding"
    (rewarding_source
       ~export:"PlutusV3.exportValidator[`compiledValidator;claimReward];"
       ())

let test_diag_missing_combinator _ =
  assert_refusal ~label:"diag-reward-missing-combinator" ~code:"KARD-E2832"
    ~contains:"rewardingValidator"
    (String.concat "\n"
       [ "/ the four parts minus the combinator";
         "imports:`PlutusV3`BeneficiaryDatumV1;";
         "claimReward:{[tx;cred]";
         "  1b";
         " };";
         "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ])

let test_diag_missing_export _ =
  assert_refusal ~label:"diag-reward-missing-export" ~code:"KARD-E2832"
    ~contains:"registers no entry"
    (String.concat "\n"
       [ "/ the four parts minus the registration";
         "imports:`PlutusV3`BeneficiaryDatumV1;";
         "claimReward:{[tx;cred]";
         "  1b";
         " };";
         "compiledValidator:PlutusV3.rewardingValidator[";
         "  BeneficiaryDatumV1.BeneficiaryDatum;";
         "  claimReward";
         " ];" ])

let test_diag_double_purpose_combinator _ =
  assert_refusal ~label:"diag-reward-double" ~code:"KARD-E2831"
    ~contains:"more than once"
    (String.concat "\n"
       [ "/ two purpose combinators: exactly one entry (KRD-05)";
         "imports:`PlutusV3`BeneficiaryDatumV1;";
         "claimReward:{[tx;cred]";
         "  1b";
         " };";
         "other:PlutusV3.spendingValidator[";
         "  BeneficiaryDatumV1.BeneficiaryDatum;";
         "  claimReward";
         " ];";
         "compiledValidator:PlutusV3.rewardingValidator[";
         "  BeneficiaryDatumV1.BeneficiaryDatum;";
         "  claimReward";
         " ];";
         "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ])

let test_diag_parser_combinator_name _ =
  (* M4-step3d: the parser's combinator table is deleted — any PlutusV3
     name parses and the checker resolves it through the library's
     declarations (E2830, was the parser E2801 with the 8-name list). *)
  assert_refusal ~label:"diag-reward-parser" ~code:"KARD-E2830"
    ~contains:"`magicValidator` is not declared by the PlutusV3 adapter library"
    (String.concat "\n"
       [ "/ an unknown combinator spelling";
         "imports:`PlutusV3`BeneficiaryDatumV1;";
         "claimReward:{[tx;cred]";
         "  1b";
         " };";
         "compiledValidator:PlutusV3.magicValidator[";
         "  BeneficiaryDatumV1.BeneficiaryDatum;";
         "  claimReward";
         " ];";
         "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ])

(* ------------------------------------------------------------------ *)
(* (c) Value semantics — the accept/reject matrix on real V3 contexts   *)
(* ------------------------------------------------------------------ *)

let test_eval_membership_matrix _ =
  let label = "eval-reward-membership" in
  let arts = artifacts_of ~label (compile_auto ~path:(label ^ ".karda") membership_source) in
  let ctx ?(script_info_tag = None) ~(signers : U.data list) ?(lower_closed = true)
      ?(lower = Finite 2000) ?(credential = pubkey_cred pkh_a) () =
    rewarding_ctx ~credential ~script_info_tag ~signatories:signers
      ~lower_closed lower ()
  in
  (* the stake key holder signed: accept *)
  assert_accept ~label:(label ^ "-in") arts
    (ctx ~signers:[ fb pkh_a; fb pkh_b ] ());
  (* a different party signed (the stake key holder did not): reject on the
     require's VALUE *)
  assert_reject ~label:(label ^ "-out") arts
    (ctx ~signers:[ fb pkh_b ] ());
  (* empty signatory list: reject *)
  assert_reject ~label:(label ^ "-empty") arts (ctx ~signers:[] ());
  (* an infinite lower validity bound is inert while no policy leg reads
     the interval: the membership policy accepts (the KRD-06 access-time
     law fires on the VIEW, proven by the fence matrix's -neginf arm) *)
  assert_accept ~label:(label ^ "-bound-unread") arts
    (ctx ~signers:[ fb pkh_a ] ~lower_closed:true ~lower:Neg_inf ())

let test_eval_equality_matrix _ =
  let label = "eval-reward-equality" in
  let arts = artifacts_of ~label (compile_auto ~path:(label ^ ".karda") equality_source) in
  (* the credential payload equals the 0x literal's 28 0x61 bytes:
     accept (the bytewise equality actually runs on the decoded
     PubKeyHash payload) *)
  assert_accept ~label:(label ^ "-eq") arts
    (rewarding_ctx
       ~credential:(constr 0 [ b (String.make 28 'a') ])
       ~script_info_tag:None ~signatories:[] ~lower_closed:true (Finite 2000) ());
  (* a different payload: reject on the comparison VALUE *)
  assert_reject ~label:(label ^ "-ne") arts
    (rewarding_ctx
       ~credential:(constr 0 [ b (String.make 28 'c') ])
       ~script_info_tag:None ~signatories:[] ~lower_closed:true (Finite 2000) ());
  (* the same equality through a BOUND declared field (decode-at-use) *)
  let arts_bound =
    artifacts_of ~label:(label ^ "-bound")
      (compile_auto ~path:(label ^ "-bound.karda") bound_field_source)
  in
  assert_accept ~label:(label ^ "-bound-eq") arts_bound
    (rewarding_ctx
       ~credential:(constr 0 [ b (String.make 28 'a') ])
       ~script_info_tag:None ~signatories:[] ~lower_closed:true (Finite 2000) ());
  assert_reject ~label:(label ^ "-bound-ne") arts_bound
    (rewarding_ctx
       ~credential:(constr 0 [ b (String.make 28 'c') ])
       ~script_info_tag:None ~signatories:[] ~lower_closed:true (Finite 2000) ())

let test_eval_fence_matrix _ =
  (* the validity fence law carries over to the rewarding purpose *)
  let label = "eval-reward-fence" in
  let arts = artifacts_of ~label (compile_auto ~path:(label ^ ".karda") fence_source) in
  assert_accept ~label:(label ^ "-at") arts
    (rewarding_ctx ~credential:(pubkey_cred pkh_a) ~script_info_tag:None
       ~signatories:[] ~lower_closed:true (Finite 1000) ());
  assert_reject ~label:(label ^ "-before") arts
    (rewarding_ctx ~credential:(pubkey_cred pkh_a) ~script_info_tag:None
       ~signatories:[] ~lower_closed:true (Finite 999) ());
  (* open lower bound t reads t+1 (KRD-09) *)
  assert_accept ~label:(label ^ "-open-999") arts
    (rewarding_ctx ~credential:(pubkey_cred pkh_a) ~script_info_tag:None
       ~signatories:[] ~lower_closed:false (Finite 999) ());
  assert_reject ~label:(label ^ "-open-998") arts
    (rewarding_ctx ~credential:(pubkey_cred pkh_a) ~script_info_tag:None
       ~signatories:[] ~lower_closed:false (Finite 998) ());
  (* an infinite lower bound rejects ON ACCESS under the rewarding purpose
     (the KRD-06 law carries over to the fence view) *)
  assert_reject ~label:(label ^ "-neginf") arts
    (rewarding_ctx ~credential:(pubkey_cred pkh_a) ~script_info_tag:None
       ~signatories:[] ~lower_closed:true Neg_inf ())

let test_eval_boolean_boundary _ =
  let label = "eval-reward-0b" in
  let arts =
    artifacts_of ~label
      (compile_auto ~path:(label ^ ".karda") (rewarding_source ~body:"  0b\n" ()))
  in
  assert_reject ~label:(label ^ "-rejects") arts
    (rewarding_ctx ~credential:(pubkey_cred pkh_a) ~script_info_tag:None
       ~signatories:[ fb pkh_a ] ~lower_closed:true (Finite 2000) ())

let test_eval_wrong_purpose _ =
  (* the DoD's wrong-purpose case, BOTH directions: the rewarding boundary
     rejects a spending ScriptInfo, and the spending boundary rejects a
     rewarding ScriptInfo — the purpose is fixed at the combinator *)
  let label = "eval-reward-wrong-purpose" in
  let reward_arts =
    artifacts_of ~label:(label ^ "-reward")
      (compile_auto ~path:(label ^ "-reward.karda") membership_source)
  in
  (* a spending ScriptInfo (Constr 1) under rewardingValidator: reject *)
  assert_reject ~label:(label ^ "-reward-on-spending") reward_arts
    (spending_ctx ~signatories:[ fb pkh_a ] ());
  (* a spending locked policy on a rewarding ScriptInfo (Constr 2): reject *)
  let spending_source =
    String.concat "\n"
      [ "/ the locked spending policy";
        "imports:`PlutusV3`BeneficiaryDatumV1;";
        "claimLogic:{[tx;datum]";
        "  require[\"unauthorized\";(datum`beneficiary) in tx`signatories];";
        "  1b";
        " };";
        "compiledValidator:PlutusV3.spendingValidator[";
        "  BeneficiaryDatumV1.BeneficiaryDatum;";
        "  claimLogic";
        " ];";
        "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]
  in
  let spend_arts =
    artifacts_of ~label:(label ^ "-spend")
      (compile_auto ~path:(label ^ "-spend.karda") spending_source)
  in
  assert_reject ~label:(label ^ "-spend-on-rewarding") spend_arts
    (rewarding_ctx ~credential:(pubkey_cred pkh_a) ~script_info_tag:None
       ~signatories:[ fb pkh_a ] ~lower_closed:true (Finite 2000) ());
  (* a certifying-shaped ScriptInfo (Constr 3): also the wrong purpose *)
  assert_reject ~label:(label ^ "-reward-on-cert") reward_arts
    (rewarding_ctx ~credential:(pubkey_cred pkh_a) ~script_info_tag:(Some 3)
       ~signatories:[ fb pkh_a ] ~lower_closed:true (Finite 2000) ())

let test_eval_declared_shape_failclosed _ =
  (* the combinator fixes the declared record: wrong Constr tag, wrong
     arity, and malformed credential shapes all reject fail-closed *)
  let label = "eval-reward-shape" in
  let arts = artifacts_of ~label (compile_auto ~path:(label ^ ".karda") membership_source) in
  let ctx credential =
    rewarding_ctx ~credential ~script_info_tag:None
      ~signatories:[ fb pkh_a ] ~lower_closed:true (Finite 2000) ()
  in
  (* a ScriptCredential (Constr 1) under the tag-0 declared record *)
  assert_reject ~label:(label ^ "-script-cred") arts (ctx (script_cred pkh_a));
  (* wrong arity: zero fields *)
  assert_reject ~label:(label ^ "-arity-0") arts (ctx (constr 0 []));
  (* wrong arity: two fields *)
  assert_reject ~label:(label ^ "-arity-2") arts
    (ctx (constr 0 [ fb pkh_a; fb pkh_b ]));
  (* a malformed credential: raw bytes, not a Constr *)
  assert_reject ~label:(label ^ "-not-constr") arts (ctx (fb pkh_a));
  (* a malformed payload: an integer where the declared PubKeyHash bytes
     belong — the membership walk's UnBData fails, fail-closed *)
  assert_reject ~label:(label ^ "-int-payload") arts (ctx (constr 0 [ i 5 ]))

(* ------------------------------------------------------------------ *)

let () =
  run_test_tt_main
    (TestList
       [ TestList
           [ "rewarding-membership" >:: test_form_rewarding_membership;
             "rewarding-equality" >:: test_form_rewarding_equality;
             "rewarding-fence" >:: test_form_rewarding_fence;
             "rewarding-atoms" >:: test_form_rewarding_atoms ];
         TestList
           [ "unknown-credential-key" >:: test_diag_unknown_credential_key;
             "unknown-credential-key-wording" >::
             test_diag_unknown_credential_key_wording;
             "unknown-name" >:: test_diag_unknown_name;
             "unknown-module" >:: test_diag_unknown_module;
             "undeclared-record" >:: test_diag_undeclared_record;
             "module-not-imported" >:: test_diag_module_not_imported;
             "cross-unit-ordering" >:: test_diag_cross_unit_ordering;
             "cross-unit-equality" >:: test_diag_cross_unit_equality;
             "bare-credential-membership" >::
             test_diag_bare_credential_membership;
             "policy-arity" >:: test_diag_policy_arity;
             "wrong-export-value" >:: test_diag_wrong_export_value;
             "missing-combinator" >:: test_diag_missing_combinator;
             "missing-export" >:: test_diag_missing_export;
             "double-purpose-combinator" >::
             test_diag_double_purpose_combinator;
             "parser-combinator-name" >:: test_diag_parser_combinator_name ];
         TestList
           [ "membership-matrix" >:: test_eval_membership_matrix;
             "equality-matrix" >:: test_eval_equality_matrix;
             "fence-matrix" >:: test_eval_fence_matrix;
             "boolean-boundary" >:: test_eval_boolean_boundary;
             "wrong-purpose-both-directions" >:: test_eval_wrong_purpose;
             "declared-shape-fail-closed" >::
             test_eval_declared_shape_failclosed ] ])
