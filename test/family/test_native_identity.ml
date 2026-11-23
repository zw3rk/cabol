open OUnit2
open Cabol_backend

module Eval = Cabol_backend.Eval_reference
module U = Cabol_uplc.Uplc_ast
module Fixture = Cabol_kernel.Sc_fixture

let decode_hex_exact label hex =
  match Residual_line_dsl.decode_hex hex with
  | Some bytes -> Bytes.to_string bytes
  | None -> assert_failure (label ^ ": invalid frozen hex")

let c32_credential name =
  let digest =
    Cabol_common.Sha256.sha256_bytes
      (Bytes.of_string ("c32.credential:" ^ name))
  in
  if Bytes.length digest < 28 then
    assert_failure ("c32.credential:" ^ name ^ " digest is shorter than 28 bytes");
  Bytes.sub_string digest 0 28

let pin_credential name hex =
  let computed = c32_credential name in
  let pinned = decode_hex_exact ("c32.credential:" ^ name) hex in
  if not (String.equal computed pinned) then
    assert_failure
      ("c32.credential:" ^ name ^ " drifted from the frozen 28-byte PKH");
  pinned

let frozen_ben =
  pin_credential "ben"
    "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b"

let frozen_cust =
  pin_credential "cust"
    "08b1ca5b493e2d4ef6ae737a9e518d17db494d82f1718016436459f4"

(* FC03 authorizers per flagship_envelope.ml (FAM-2, user decision
   2026-11-03): the teaching atoms "a1"/"a2" no longer sign. *)
let frozen_a1 =
  pin_credential "a1"
    "070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3"

let frozen_a2 =
  pin_credential "a2"
    "36609c44a8228264507cbfd4d08edb1df8ce2c9609ddc83967fbbf15"

let frozen_other =
  pin_credential "other"
    "865a8e2ab14d2dc3b6f68e244b03af75c9bdaa6e0d62b8ae57ca0458"

let spending_just_datum_beneficiary = function
  | U.Constr
      ( _,
        [ _; _;
          U.Constr
            ( info_tag,
              [ _;
                U.Constr
                  ( just_tag, [ U.Constr (_, U.B beneficiary :: _) ] ) ] ) ] )
    when Z.equal info_tag
           (Z.of_int Cabol_common.Plutus_v3.ScriptInfo.spending_tag)
         && Z.equal just_tag
              (Z.of_int Cabol_common.Plutus_v3.Maybe.just_tag) ->
      Bytes.to_string beneficiary
  | _ -> assert_failure "expected Spending Just datum beneficiary bytes"

let get_result label show = function
  | Ok value -> value
  | Error error -> assert_failure (label ^ ": " ^ show error)

let assert_outcome label expected = function
  | Eval.Success (Eval.VConst U.Unit) when expected -> ()
  | Eval.Failure _ when not expected -> ()
  | Eval.Unsupported message ->
      assert_failure (label ^ " returned Eval_reference.Unsupported: " ^ message)
  | Eval.Success _ when expected ->
      assert_failure (label ^ " returned a non-unit success")
  | Eval.Success _ -> assert_failure (label ^ " unexpectedly accepted")
  | Eval.Failure message -> assert_failure (label ^ " rejected: " ^ message)

let assert_checked_evaluation label show expected = function
  | Ok outcome -> assert_outcome label expected outcome
  | Error error -> assert_failure (label ^ " evaluation error: " ^ show error)

let pascard_context ~redeemer ~signatories ~validity_lower ~outputs =
  Fixture.to_script_context_data ~signatories ~validity_lower
    ~output_addrs:outputs
    (Fixture.Spending
       { tx_id = "family-native-identity"; out_index = 0; redeemer_int = redeemer;
         deadline_posix_ms = 1000; lovelace_have = 0; lovelace_need = 0;
         datum_beneficiary = "beneficiary" })

let project_root =
  let rec loop directory =
    if Sys.file_exists (Filename.concat directory "dune-project") then
      directory
    else
      let parent = Filename.dirname directory in
      if parent = directory then failwith "could not find project root"
      else loop parent
  in
  loop (Filename.dirname Sys.executable_name)

let read_file path =
  let ic = open_in_bin path in
  let data = really_input_string ic (in_channel_length ic) in
  close_in ic;
  data

let fc03_port_path =
  Filename.concat project_root
    "examples/family/contracts/FC03-multisig-threshold/pascard/port.pascard"

let fc05_vault_path =
  Filename.concat project_root
    "examples/family/contracts/FC05-vault-claim-cancel/pascard/vault.pascard"

(** Locked vault datum: Constr 0 [beneficiary; custodian; deadline;
    minimum]. The shared fixture datum carries beneficiary/deadline
    only, so the vault cells swap the full datum in (mirrors the vp
    twin setter in test_pascard). *)
let with_vault_datum ~beneficiary ~custodian ~deadline ~minimum
    ~redeemer_tag ctx =
  let datum =
    U.Constr
      ( Z.of_int 0,
        [
          U.B beneficiary;
          U.B custodian;
          U.I (Z.of_int deadline);
          U.I (Z.of_int minimum);
        ] )
  in
  match ctx with
  | U.Constr (sc_tag, [ txinfo; _; script_info ]) -> (
      match script_info with
      | U.Constr (si_tag, [ ref_; _ ]) ->
          let just =
            U.Constr
              (Z.of_int Cabol_common.Plutus_v3.Maybe.just_tag, [ datum ])
          in
          let redeemer = U.Constr (Z.of_int redeemer_tag, []) in
          U.Constr
            ( sc_tag,
              [ txinfo; redeemer; U.Constr (si_tag, [ ref_; just ]) ] )
      | _ -> assert_failure "native identity: ScriptInfo not Spending")
  | _ -> assert_failure "native identity: ScriptContext not 3-field Constr"

let vault_context ~redeemer ~signatories ~validity_lower ~outputs =
  with_vault_datum
    ~beneficiary:(Bytes.of_string frozen_ben)
    ~custodian:(Bytes.of_string frozen_cust) ~deadline:1000 ~minimum:40
    ~redeemer_tag:redeemer
    (pascard_context ~redeemer ~signatories ~validity_lower ~outputs)

(** Lane 88 r22: PasCard native identity runs on the locked surface.
    The retired canonical FC03 source (Flagship_envelope.fc03_source)
    and the Recovery_vault adapter below went with the older route; the
    cells below assert the same verdicts on the enrolled locked contracts:
    FC03 2-of-3 quorum on the family frozen keys, FC05 claim/cancel on
    the locked vault. Flagship measure has no locked spelling (it is a
    canonical-artifact comparison), so the Native_report cells go with
    the route; the retained-fingerprint check becomes a non-empty
    build fingerprint on the locked artifact. *)
let test_pascard _ =
  let module P = Cabol_pascard.Pascard in
  let module Arts = Cabol_backend.Backend_artifacts in
  (* FC03 multisig threshold on the locked enrolled port. The port
     hardcodes the family frozen a1/a2/a3 keys, so the frozen
     signatory vectors below exercise the 2-of-3 quorum natively. *)
  let fc03_source = read_file fc03_port_path in
  let fc03_output = P.compile_source fc03_source in
  let fc03_artifact =
    match fc03_output.Compile.artifacts with
    | Some artifact -> artifact
    | None ->
        let diagnostics =
          String.concat "; "
            (List.map Cabol_backend.Diagnostic.to_string
               fc03_output.Compile.diagnostics)
        in
        assert_failure
          ("PasCard FC03 locked compile produced no artifact: " ^ diagnostics)
  in
  assert_equal (Some Arts.Residual) fc03_artifact.Arts.residual_mode;
  assert_bool "PasCard FC03 fingerprint"
    (fc03_artifact.Arts.build_fingerprint <> "");
  assert_outcome "PasCard FC03 2-of-3 accept" true
    (Eval.evaluate_validator_with_data fc03_artifact
       (pascard_context ~redeemer:0 ~signatories:[ frozen_a1; frozen_a2 ]
          ~validity_lower:0 ~outputs:[]));
  assert_outcome "PasCard FC03 1-of-3 reject" false
    (Eval.evaluate_validator_with_data fc03_artifact
       (pascard_context ~redeemer:0 ~signatories:[ frozen_a1 ]
          ~validity_lower:0 ~outputs:[]));
  (* FC05 vault on the locked enrolled contract. The locked datum is a
     4-field record, so the vault cells swap the full datum in (the
     shared fixture datum carries beneficiary/deadline only). *)
  let fc05_source = read_file fc05_vault_path in
  let fc05_output = P.compile_source fc05_source in
  let fc05_artifact =
    match fc05_output.Compile.artifacts with
    | Some artifact -> artifact
    | None ->
        let diagnostics =
          String.concat "; "
            (List.map Cabol_backend.Diagnostic.to_string
               fc05_output.Compile.diagnostics)
        in
        assert_failure
          ("PasCard FC05 locked compile produced no artifact: " ^ diagnostics)
  in
  assert_equal (Some Arts.Residual) fc05_artifact.Arts.residual_mode;
  assert_bool "PasCard FC05 fingerprint"
    (fc05_artifact.Arts.build_fingerprint <> "");
  let evaluate scenario expected data =
    assert_outcome ("PasCard FC05 " ^ scenario) expected
      (Eval.evaluate_validator_with_data fc05_artifact data)
  in
  evaluate "Claim accept" true
    (vault_context ~redeemer:0 ~signatories:[ frozen_ben ]
       ~validity_lower:1000 ~outputs:[ (frozen_ben, 40) ]);
  evaluate "Claim reject" false
    (vault_context ~redeemer:0 ~signatories:[ frozen_ben ]
       ~validity_lower:1000 ~outputs:[ (frozen_ben, 39) ]);
  evaluate "Cancel accept" true
    (vault_context ~redeemer:1 ~signatories:[ frozen_cust ]
       ~validity_lower:0 ~outputs:[ (frozen_other, 0) ]);
  evaluate "Cancel reject" false
    (vault_context ~redeemer:1 ~signatories:[] ~validity_lower:0
       ~outputs:[ (frozen_other, 0) ])

let adabasic_fc03_source = {|CONTRACT MultisigThreshold
TARGET Cardano.PlutusV3
VALIDATOR Authorize SPENDING
PARAMETER SignerA AS PaymentKeyHash
PARAMETER SignerB AS PaymentKeyHash
PARAMETER SignerC AS PaymentKeyHash
REQUIRE (TRANSACTION_SIGNED_BY(SignerA) AND TRANSACTION_SIGNED_BY(SignerB)) OR (TRANSACTION_SIGNED_BY(SignerA) AND TRANSACTION_SIGNED_BY(SignerC)) OR (TRANSACTION_SIGNED_BY(SignerB) AND TRANSACTION_SIGNED_BY(SignerC))
ACCEPT
END VALIDATOR
END CONTRACT
|}

let adabasic_fc05_source = {|CONTRACT RecoveryVault
TARGET Cardano.PlutusV3
VALIDATOR Claim SPENDING
PARAMETER Beneficiary AS PaymentKeyHash
PARAMETER Deadline AS PosixTime
PARAMETER MinimumPaid AS Lovelace
DIM Paid AS Lovelace
FOR EACH Output IN TRANSACTION OUTPUTS UP TO 8
  IF OUTPUT_PAID_TO(Output, Beneficiary) THEN
    SUM Output.Lovelace INTO Paid
  ELSE
    REQUIRE TRUE
  END IF
NEXT Output
REQUIRE TRANSACTION_SIGNED_BY(Beneficiary)
REQUIRE TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER(Deadline)
REQUIRE Paid >= MinimumPaid
ACCEPT
END VALIDATOR
VALIDATOR Cancel SPENDING
PARAMETER Custodian AS PaymentKeyHash
REQUIRE TRANSACTION_SIGNED_BY(Custodian)
ACCEPT
END VALIDATOR
END CONTRACT
|}

let adabasic_context ~redeemer ~signatories ~validity_lower ~outputs =
  Fixture.to_script_context_data ~signatories ~validity_lower
    ~output_addrs:outputs
    (Fixture.Spending
       { tx_id = "family-native-identity"; out_index = 0; redeemer_int = redeemer;
         deadline_posix_ms = 100; lovelace_have = 0; lovelace_need = 0;
         datum_beneficiary = "beneficiary" })

let test_adabasic _ =
  let module A = Cabol_adabasic in
  let module F03 = A.Basic_fc03_residual in
  let module F05 = A.Basic_fc05_residual in
  (* Lane 96 (check == compile): plain [check_source] refuses the
     parameterized single-validator FC03 body with the E2401 factory hint,
     exactly as plain [compile] does. The factory route applies its enrolled
     check with the single-validator rule skipped
     ([Basic_fc03_residual.compile_source] calls [Basic_check.check_source
     ~skip_single_validator_rule:true]), so the precheck mirrors the factory. *)
  let checked_fc03 =
    get_result "AdaBasic FC03 check_source" A.Syntax.error_to_string
      (A.Basic_check.check_source ~skip_single_validator_rule:true
         ~filename:"family_fc03.abas" adabasic_fc03_source)
  in
  ignore checked_fc03;
  let fc03 = get_result "AdaBasic FC03 compile_source" F03.error_to_string
      (F03.compile_source ~filename:"family_fc03.abas" ~source:adabasic_fc03_source
         ~signer_a:(Bytes.of_string "A") ~signer_b:(Bytes.of_string "B")
         ~signer_c:(Bytes.of_string "C"))
  in
  let fc03_evidence = F03.artifact_evidence fc03 in
  assert_equal adabasic_fc03_source fc03_evidence.source_content;
  assert_equal "family_fc03.abas" fc03_evidence.source_filename;
  assert_equal "Residual" fc03_evidence.residual_mode;
  assert_bool "AdaBasic FC03 validator identity"
    (fc03_evidence.validator_name <> "" && fc03_evidence.policy_identity <> "");
  assert_bool "AdaBasic FC03 fingerprint" (fc03_evidence.fingerprint <> "");
  assert_checked_evaluation "AdaBasic FC03 accept" F03.error_to_string true
    (F03.evaluate_data fc03
       (adabasic_context ~redeemer:0 ~signatories:[ "A"; "B" ]
          ~validity_lower:0 ~outputs:[]));
  assert_checked_evaluation "AdaBasic FC03 reject" F03.error_to_string false
    (F03.evaluate_data fc03
       (adabasic_context ~redeemer:0 ~signatories:[ "A" ] ~validity_lower:0
          ~outputs:[]));

  (* Same factory mirroring as the FC03 precheck above: plain [check_source]
     refuses the multi-validator file with the E2401 multi hint (plain
     [compile] compiles one validator), while the Claim/Cancel factory route
     applies its enrolled check with the single-validator rule skipped
     ([Basic_fc05_residual.compile] calls [Basic_check.check_source
     ~skip_single_validator_rule:true]). *)
  let checked_fc05 =
    get_result "AdaBasic FC05 check_source" A.Syntax.error_to_string
      (A.Basic_check.check_source ~skip_single_validator_rule:true
         ~filename:"family_fc05.abas" adabasic_fc05_source)
  in
  ignore checked_fc05;
  let claim = get_result "AdaBasic FC05 Claim compile_source" F05.error_to_string
      (F05.compile_claim_source ~filename:"family_fc05.abas" ~source:adabasic_fc05_source
         ~beneficiary:(Bytes.of_string "beneficiary") ~deadline:(Z.of_int 100)
         ~minimum:(Z.of_int 10))
  in
  let cancel = get_result "AdaBasic FC05 Cancel compile_source" F05.error_to_string
      (F05.compile_cancel_source ~filename:"family_fc05.abas" ~source:adabasic_fc05_source
         ~custodian:(Bytes.of_string "custodian"))
  in
  let claim_evidence = F05.artifact_evidence claim in
  let cancel_evidence = F05.artifact_evidence cancel in
  List.iter
    (fun (label, evidence) ->
      assert_equal adabasic_fc05_source evidence.F05.source_content;
      assert_equal "family_fc05.abas" evidence.F05.source_filename;
      assert_equal "Residual" evidence.F05.residual_mode;
      assert_bool (label ^ " validator identity")
        (evidence.F05.validator_name <> "" && evidence.F05.policy_identity <> "");
      assert_bool (label ^ " fingerprint") (evidence.F05.fingerprint <> ""))
    [ ("AdaBasic FC05 Claim", claim_evidence);
      ("AdaBasic FC05 Cancel", cancel_evidence) ];
  assert_checked_evaluation "AdaBasic FC05 Claim accept" F05.error_to_string true
    (F05.evaluate_data claim
       (adabasic_context ~redeemer:0 ~signatories:[ "beneficiary" ]
          ~validity_lower:100 ~outputs:[ ("beneficiary", 10) ]));
  assert_checked_evaluation "AdaBasic FC05 Claim reject" F05.error_to_string false
    (F05.evaluate_data claim
       (adabasic_context ~redeemer:0 ~signatories:[ "beneficiary" ]
          ~validity_lower:100 ~outputs:[ ("beneficiary", 9) ]));
  assert_checked_evaluation "AdaBasic FC05 Cancel accept" F05.error_to_string true
    (F05.evaluate_data cancel
       (adabasic_context ~redeemer:1 ~signatories:[ "custodian" ]
          ~validity_lower:0 ~outputs:[]));
  assert_checked_evaluation "AdaBasic FC05 Cancel reject" F05.error_to_string false
    (F05.evaluate_data cancel
       (adabasic_context ~redeemer:1 ~signatories:[] ~validity_lower:0
          ~outputs:[]))

let cardalog_context ~redeemer_int ~signatories ~outputs ~validity_lower =
  Fixture.to_script_context_data ~signatories ~validity_lower ~output_addrs:outputs
    (Fixture.Spending
       { tx_id = "family-native-identity"; out_index = 0; redeemer_int;
         deadline_posix_ms = validity_lower; lovelace_have = 0; lovelace_need = 0;
         datum_beneficiary = frozen_ben })

let test_cardalog_context_binds_enrolled_frozen_pkh _ =
  assert_equal ~printer:string_of_int 28 (String.length frozen_ben);
  assert_equal ~printer:string_of_int 28 (String.length frozen_cust);
  assert_bool "teaching atom ben is not the enrolled PKH"
    (not (String.equal frozen_ben "ben"));
  assert_bool "teaching atom cust is not the enrolled PKH"
    (not (String.equal frozen_cust "cust"));
  let ctx =
    cardalog_context ~redeemer_int:0 ~signatories:[ frozen_ben ]
      ~outputs:[ (frozen_ben, 5) ] ~validity_lower:100
  in
  assert_equal ~printer:(Printf.sprintf "%S")
    ~msg:"CardaLog native identity must carry enrolled c32.credential:ben datum, not teaching ben"
    frozen_ben (spending_just_datum_beneficiary ctx)

let assert_cardalog_identity label source filename
    (metadata : Cabol_cardalog.Fc03_live_cps.metadata)
    (artifacts : Cabol_cardalog.Fc03_live_cps.artifact_view)
    (metrics : Cabol_cardalog.Fc03_live_cps.artifact_metrics) =
  (match List.assoc_opt filename metadata.source_files with
   | Some (Some content) -> assert_equal source content
   | Some None -> assert_failure (label ^ " source content was omitted")
   | None -> assert_failure (label ^ " source filename was omitted"));
  assert_equal (Some Cabol_kernel.Script_context.Spending) metadata.purpose;
  assert_equal (Some Cabol_backend.Backend_artifacts.Residual) metadata.residual_mode;
  assert_bool (label ^ " artifact fingerprint") (artifacts.build_fingerprint <> "");
  assert_bool (label ^ " source map") (artifacts.source_map <> "");
  assert_bool (label ^ " positive metrics")
    (metrics.pretty_bytes > 0 && metrics.compact_bytes > 0 && metrics.source_map_bytes > 0)

let test_cardalog _ =
  let module P03 = Cabol_cardalog.Fc03_live_plan in
  let module C03 = Cabol_cardalog.Fc03_live_cps in
  let plan03 = get_result "CardaLog FC03 plan" P03.format_error (P03.build ()) in
  let compiled03 = get_result "CardaLog FC03 compile" C03.format_error (C03.compile plan03) in
  assert_equal P03.canonical_source plan03.P03.source;
  assert_equal P03.canonical_filename plan03.filename;
  let metadata03 = C03.metadata compiled03 in
  let artifacts03 = C03.artifacts compiled03 in
  assert_cardalog_identity "CardaLog FC03" P03.canonical_source
    P03.canonical_filename metadata03 artifacts03 (C03.metrics compiled03);
  (* FAM-2 (lane 91): the live plans enroll validated 28-byte keys
     (printable short names padded with '_', spelled as 56-hex in the
     source). Contexts carry those enrolled keys, not the retired
     teaching atoms. *)
  let alice = P03.padded_key "alice" in
  let bob = P03.padded_key "bob" in
  assert_outcome "CardaLog FC03 accept" true
    (C03.evaluate compiled03
       (cardalog_context ~redeemer_int:0 ~signatories:[ alice; bob ]
          ~outputs:[] ~validity_lower:100));
  assert_outcome "CardaLog FC03 reject" false
    (C03.evaluate compiled03
       (cardalog_context ~redeemer_int:0 ~signatories:[ alice ]
          ~outputs:[] ~validity_lower:100));

  let module P05 = Cabol_cardalog.Fc05_dispatch_plan in
  let module C05 = Cabol_cardalog.Fc05_dispatch_cps in
  let plan05 = get_result "CardaLog FC05 plan" P05.format_error (P05.build ()) in
  let compiled05 = get_result "CardaLog FC05 compile" C05.format_error (C05.compile plan05) in
  assert_equal P05.canonical_source plan05.P05.source;
  assert_equal P05.canonical_filename plan05.filename;
  assert_equal Z.zero plan05.claim_tag;
  assert_equal Z.one plan05.cancel_tag;
  let metadata05 = C05.metadata compiled05 in
  let artifacts05 = C05.artifacts compiled05 in
  assert_equal (Some Cabol_kernel.Script_context.Spending) metadata05.purpose;
  assert_equal (Some Cabol_backend.Backend_artifacts.Residual) metadata05.residual_mode;
  assert_equal [ (P05.canonical_filename, Some P05.canonical_source);
                 (plan05.claim_plan.filename, Some plan05.claim_plan.source);
                 (plan05.cancel_plan.filename, Some plan05.cancel_plan.source) ]
    metadata05.source_files;
  assert_bool "CardaLog FC05 artifact fingerprint" (artifacts05.build_fingerprint <> "");
  assert_bool "CardaLog FC05 source map" (artifacts05.source_map <> "");
  (* FAM-2 (lane 91): the claim beneficiary and cancel custodian are
     validated 28-byte keys; contexts carry those enrolled keys. The
     enrolled Spending datum still carries frozen c32.credential:ben. *)
  let ben = Cabol_cardalog.Fc05_claim_plan.beneficiary_key in
  let cust = Cabol_cardalog.Fc05_cancel_plan.custodian_key in
  assert_outcome "CardaLog FC05 Claim accept" true
    (C05.evaluate compiled05
       (cardalog_context ~redeemer_int:0 ~signatories:[ ben ]
          ~outputs:[ (ben, 2); (ben, 3) ] ~validity_lower:100));
  assert_outcome "CardaLog FC05 Claim reject" false
    (C05.evaluate compiled05
       (cardalog_context ~redeemer_int:0 ~signatories:[ ben ]
          ~outputs:[ (ben, 2) ] ~validity_lower:100));
  assert_outcome "CardaLog FC05 Cancel accept" true
    (C05.evaluate compiled05
       (cardalog_context ~redeemer_int:1 ~signatories:[ cust ]
          ~outputs:[] ~validity_lower:0));
  assert_outcome "CardaLog FC05 Cancel reject" false
    (C05.evaluate compiled05
       (cardalog_context ~redeemer_int:1 ~signatories:[] ~outputs:[]
          ~validity_lower:0))

let karda_context ~(datum : U.data option) ~action_tag ~outputs ~signers
    ~validity_from =
  let empty = U.DataList [] in
  let txinfo =
    U.Constr
      (Z.zero,
       [ empty; empty; U.DataList outputs; empty; empty; empty; empty;
          Fixture.data_teaching_valid_range ~lower:validity_from ();
          U.DataList signers; empty; empty; empty; empty; empty; empty; empty ])
  in
  (* S-02: a canonical Spending ScriptInfo. This was the malformed
     [Constr 0 []], which the finalized Karda routes now reject on purpose.
     [datum = Some d] carries the locked output's inline datum as Just d;
     the default Nothing is a legitimate ledger shape (an output without an
     inline datum) that datum-reading validators must fail closed on. *)
  let script_info =
    let maybe =
      match datum with
      | None ->
          U.Constr
            (Z.of_int Cabol_common.Plutus_v3.Maybe.nothing_tag, [])
      | Some d ->
          U.Constr
            (Z.of_int Cabol_common.Plutus_v3.Maybe.just_tag, [ d ])
    in
    U.Constr
      (Z.of_int Cabol_common.Plutus_v3.ScriptInfo.spending_tag,
       [ U.Constr (Z.zero, [ U.B (Bytes.of_string "family-native-identity");
                             U.I Z.zero ]);
         maybe ])
  in
  U.Constr (Z.zero, [ txinfo; action_tag; script_info ])

let karda_signer name = U.B (Bytes.of_string name)

let karda_output address lovelace =
  Fixture.data_teaching_txout ~address ~lovelace ()

let assert_karda_identity label source path
    (input : Cabol_backend.Backend_input.t)
    (artifact : Cabol_backend.Backend_artifacts.t) =
  assert_equal [ { Cabol_backend.Backend_input.path; content = Some source } ]
    input.source_files;
  assert_equal Cabol_backend.Backend_input.No_fields input.field_strategy;
  assert_equal (Some Cabol_kernel.Script_context.Spending) input.purpose;
  assert_equal (Some Cabol_backend.Backend_artifacts.Residual) artifact.residual_mode;
  assert_bool (label ^ " fingerprint") (artifact.build_fingerprint <> "");
  assert_bool (label ^ " source map")
    (match artifact.source_map_v3 with Some map -> map <> "" | None -> false)

let karda_fc03_source =
  "authorized: [\"alice\"; \"bob\"; \"carol\"]\n"
  ^ "signed: authorized in tx`signatories\n"
  ^ "votes: int' signed\n"
  ^ "count: +/ votes\n"
  ^ "enough: count >= 2\n"
  ^ "require[\"at least two authorized signers\"] enough"

let karda_fc05_source =
  "credentials: credential' tx`outputs`address\n"
  ^ "matches: credentials = datum`beneficiary\n"
  ^ "selected: tx`outputs`value where matches\n"
  ^ "paid: +/ selected\n"
  ^ "paid_lovelace: lovelace' paid\n"
  ^ "beneficiary_signed: datum`beneficiary in tx`signatories\n"
  ^ "custodian_signed: datum`custodian in tx`signatories\n"
  ^ "paid_enough: paid_lovelace >= datum`amount\n"
  ^ "unlocked: tx`validity`from >= datum`deadline\n"
  ^ "claim_ok: beneficiary_signed & unlocked & paid_enough\n"
  ^ "claim_action: redeemer`action = \"CLAIM\"\n"
  ^ "cancel_action: redeemer`action = \"CANCEL\"\n"
  ^ "claim_selected: claim_action & claim_ok\n"
  ^ "cancel_selected: cancel_action & custodian_signed\n"
  ^ "authorized: claim_selected | cancel_selected\n"
  ^ "require[\"vault action unauthorized\"] authorized"

let test_karda _ =
  let module L03 = Cabol_karda.Fc03_live in
  let fc03_plan = get_result "Karda FC03 lower_source" L03.string_of_error
      (L03.lower_source ~path:"family_fc03.karda" ~guard_id:"fc03-live-signers"
         ~maximum:(Z.of_int 8) karda_fc03_source)
  in
  let fc03 = get_result "Karda FC03 compile" L03.string_of_error (L03.compile fc03_plan) in
  let fc03_artifact = L03.artifact fc03 in
  assert_equal karda_fc03_source (L03.source (L03.plan fc03));
  assert_equal "family_fc03.karda" (L03.path (L03.plan fc03));
  assert_karda_identity "Karda FC03" karda_fc03_source "family_fc03.karda"
    (L03.input fc03) fc03_artifact;
  assert_outcome "Karda FC03 accept" true
    (L03.evaluate fc03
       (karda_context ~datum:None ~action_tag:(U.I Z.zero) ~outputs:[]
          ~signers:[ karda_signer "alice"; karda_signer "bob" ] ~validity_from:0));
  assert_outcome "Karda FC03 reject" false
    (L03.evaluate fc03
       (karda_context ~datum:None ~action_tag:(U.I Z.zero) ~outputs:[]
          ~signers:[ karda_signer "alice" ] ~validity_from:0));

  let module L05 = Cabol_karda.Fc05_live in
  let specialization =
    { L05.beneficiary = Cabol_kernel.Types.Pub_key_hash.of_string "fc05-live-beneficiary";
      custodian = Cabol_kernel.Types.Pub_key_hash.of_string "fc05-live-custodian";
      minimum = Z.of_int 5; deadline = Z.of_int 10 }
  in
  let fc05_plan = get_result "Karda FC05 lower_source" L05.string_of_error
      (L05.lower_source ~path:"family_fc05.karda"
         ~output_guard_id:"fc05-live-outputs" ~signer_guard_id:"fc05-live-signers"
         ~output_maximum:(Z.of_int 8) ~signer_maximum:(Z.of_int 8)
         ~specialization karda_fc05_source)
  in
  let fc05 = get_result "Karda FC05 compile" L05.string_of_error (L05.compile fc05_plan) in
  let fc05_artifact = L05.artifact fc05 in
  let beneficiary = "fc05-live-beneficiary" in
  let custodian = "fc05-live-custodian" in
  assert_equal karda_fc05_source (L05.source (L05.plan fc05));
  assert_equal "family_fc05.karda" (L05.path (L05.plan fc05));
  assert_equal [ ("CLAIM", 1); ("CANCEL", 2) ] (L05.action_tags (L05.plan fc05));
  assert_karda_identity "Karda FC05" karda_fc05_source "family_fc05.karda"
    (L05.input fc05) fc05_artifact;
  (* The live FC05 residual validates one four-field datum envelope before
     Claim/Cancel dispatch. Claim uses beneficiary, minimum, and deadline;
     Cancel uses custodian after the common shape check. *)
  let teaching_datum =
    U.Constr
      ( Z.zero,
        [ U.B (Bytes.of_string "fc05-live-beneficiary");
          U.B (Bytes.of_string "fc05-live-custodian");
          U.I specialization.minimum; U.I (Z.of_int 10) ] )
  in
  let claim_context paid_amount signers =
    (* The datum keeps the specialization minimum fixed at 5 while
       [paid_amount] varies only the paid output. Deadline 10 matches the
       specialization, so validity_from 10 unlocks. *)
    karda_context
      ~datum:(Some teaching_datum)
      ~action_tag:(U.I (Z.of_int 1))
      ~outputs:[ karda_output beneficiary paid_amount ]
      ~signers:(List.map karda_signer signers) ~validity_from:10
  in
  let cancel_context signers =
    karda_context ~datum:(Some teaching_datum)
      ~action_tag:(U.I (Z.of_int 2)) ~outputs:[]
      ~signers:(List.map karda_signer signers) ~validity_from:0
  in
  assert_outcome "Karda FC05 Claim accept" true
    (L05.evaluate fc05 (claim_context 5 [ beneficiary ]));
  assert_outcome "Karda FC05 Claim reject" false
    (L05.evaluate fc05 (claim_context 4 [ beneficiary ]));
  (* A claim on an output with NO inline datum is a legitimate ledger shape:
     the deadline cannot be read, so the residual must fail closed with a
     clean reject. This used to escape as `headList: empty list` because the
     shared datum walk never branched on the Maybe tag (found by the
     2026-08-23 independent review; every earlier no-datum test rejected in
     an earlier leg and never reached the walk). *)
  let no_datum_claim =
    karda_context ~datum:None ~action_tag:(U.I (Z.of_int 1))
      ~outputs:[ karda_output beneficiary 5 ]
      ~signers:[ karda_signer beneficiary ] ~validity_from:10
  in
  assert_outcome "Karda FC05 Claim no-datum fails closed" false
    (L05.evaluate fc05 no_datum_claim);
  assert_outcome "Karda FC05 Cancel accept" true
    (L05.evaluate fc05 (cancel_context [ custodian ]));
  assert_outcome "Karda FC05 Cancel reject" false
    (L05.evaluate fc05 (cancel_context []))

let suite =
  "native identity"
  >::: [ "PasCard FC03/FC05" >:: test_pascard;
         "AdaBasic FC03/FC05" >:: test_adabasic;
         "CardaLog enrolled frozen PKH datum"
         >:: test_cardalog_context_binds_enrolled_frozen_pkh;
         "CardaLog FC03/FC05" >:: test_cardalog;
         "Karda FC03/FC05" >:: test_karda ]

let () = run_test_tt_main suite
