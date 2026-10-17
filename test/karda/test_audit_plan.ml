open OUnit2
open Cabol_karda

module A = Audit_plan
module E = Flagship_envelope
module Opt = Cabol_common.Optimization_level
module Arts = Cabol_backend.Backend_artifacts
module Eval = Cabol_backend.Eval_reference
module F01 = Fc01_residual
module F03 = Fc03_residual
module F05 = Fc05_residual
module I = Array_ir
module T = Karda.Typed
module V = Cabol_kernel.Value
module Types = Cabol_kernel.Types

let source_fc01 =
  "credentials: credential' tx`outputs`address\n\
   matches: credentials = datum`beneficiary\n\
   selected: tx`outputs`value where matches\n\
   paid: +/ selected\n\
   paid_lovelace: lovelace' paid\n\
   paid_enough: paid_lovelace >= datum`amount\n\
   unlocked: tx`validity`from >= datum`deadline\n\
   claim_ok: paid_enough & unlocked\n\
   require[\"vesting claim failed\"] claim_ok"

let source_fc03 =
  "authorized: [\"alice\"; \"bob\"; \"carol\"]\n\
   signed: authorized in tx`signatories\n\
   votes: int' signed\n\
   count: +/ votes\n\
   enough: count >= 2\n\
   require[\"at least two authorized signers\"] enough"

let source_fc03_distinct =
  "authorized: [\"alice\"; \"bob\"; \"dave\"]\n\
   signed: authorized in tx`signatories\n\
   votes: int' signed\n\
   count: +/ votes\n\
   enough: count >= 1\n\
   require[\"at least one distinct authorized signer\"] enough"

let source_fc05 =
  "credentials: credential' tx`outputs`address\n\
matches: credentials = datum`beneficiary\n\
selected: tx`outputs`value where matches\n\
paid: +/ selected\n\
paid_lovelace: lovelace' paid\n\
beneficiary_signed: datum`beneficiary in tx`signatories\n\
custodian_signed: datum`custodian in tx`signatories\n\
paid_enough: paid_lovelace >= datum`amount\n\
unlocked: tx`validity`from >= datum`deadline\n\
claim_ok: beneficiary_signed & unlocked & paid_enough\n\
claim_action: redeemer`action = \"CLAIM\"\n\
cancel_action: redeemer`action = \"CANCEL\"\n\
claim_selected: claim_action & claim_ok\n\
cancel_selected: cancel_action & custodian_signed\n\
authorized: claim_selected | cancel_selected\n\
require[\"vault action unauthorized\"] authorized"

let target01 = Types.Pub_key_hash.of_string "k5-fc01-target"
let address hash =
  Cabol_kernel.Credential.make
    ~payment:(Cabol_kernel.Credential.payment_pubkey hash) ()

let output hash amount =
  { F01.address = address hash;
    value = V.of_lovelace (Types.Lovelace.of_z (Z.of_int amount)) }

let require_ok label = function
  | Ok value -> value
  | Error _ -> assert_failure label

let require_audit label = function
  | Ok value -> value
  | Error error -> assert_failure (label ^ ": " ^ A.string_of_error error)

let checked01 () =
  require_ok "FC01 lower_source"
    (F01.lower_source ~guard_id:"k5-fc01-outputs"
       ~source_guard:"tx.outputs length" ~maximum:(Z.of_int 8) source_fc01)

let build01 () =
  let checked = checked01 () in
  let fixture =
    { F01.outputs = [ output target01 5 ]; datum_amount = Z.of_int 5;
      datum_deadline = Z.of_int 10; validity_from = Z.of_int 10 }
  in
  (* Ruling 25: audit-plan fidelity pins the O1 lowering. *)
  let artifact =
    require_ok "FC01 compile"
      (F01.compile_with ~requested_optimization:Opt.O1
         ~path:"examples/karda/k5-fc01.karda" ~checked
         ~target:target01 fixture)
  in
  let backend =
    match (F01.outcome artifact).artifacts with
    | Some value -> value
    | None -> assert_failure "FC01 backend artifact missing"
  in
  let evidence =
    require_ok "FC01 envelope"
      (E.make_evidence ~flagship:E.FC01 ~scenario:"K5 FC01 accept"
         ~expected:E.Accept backend
         (require_ok "FC01 eval" (F01.eval_residual artifact)))
  in
  (checked, F01.array_plan checked, artifact, evidence)

let build03 () =
  let compiled =
    require_ok "FC03 compile_artifact"
      (F03.compile_artifact_with ~requested_optimization:Opt.O1
         ~path:"examples/karda/k5-fc03.karda"
         ~guard_id:"k5-fc03-signers" ~maximum:(Z.of_int 3)
         ~signers:[ "alice"; "bob" ] source_fc03)
  in
  let backend = F03.backend_artifact compiled in
  let evidence =
    require_ok "FC03 envelope"
      (E.make_evidence ~flagship:E.FC03 ~scenario:"K5 FC03 accept"
         ~expected:E.Accept backend (Eval.evaluate_validator backend))
  in
  (F03.compiled_plan compiled, compiled, evidence)

let build03_distinct () =
  let compiled =
    require_ok "distinct FC03 compile_artifact"
      (F03.compile_artifact_with ~requested_optimization:Opt.O1
         ~path:"examples/karda/k5-fc03-distinct.karda"
         ~guard_id:"k5-fc03-distinct-signers" ~maximum:(Z.of_int 3)
         ~signers:[ "alice" ] source_fc03_distinct)
  in
  let backend = F03.backend_artifact compiled in
  let evidence =
    require_ok "distinct FC03 envelope"
      (E.make_evidence ~flagship:E.FC03 ~scenario:"K5 FC03 accept"
         ~expected:E.Accept backend (Eval.evaluate_validator backend))
  in
  (compiled, evidence)

let beneficiary05 = Types.Pub_key_hash.of_string "k5-fc05-beneficiary"
let custodian05 = Types.Pub_key_hash.of_string "k5-fc05-custodian"

let checked05 () =
  require_ok "FC05 lower_source"
    (F05.lower_source ~output_guard_id:"k5-fc05-outputs"
       ~signer_guard_id:"k5-fc05-signers"
       ~output_source:"tx.outputs length" ~signer_source:"tx.signatories length"
       ~output_maximum:(Z.of_int 8) ~signer_maximum:(Z.of_int 8) source_fc05)

let build05 () =
  let checked = checked05 () in
  let fixture =
    { F05.outputs = [ { F05.address = address beneficiary05;
                        value = V.of_lovelace (Types.Lovelace.of_z (Z.of_int 5)) } ];
      signers = [ beneficiary05 ]; beneficiary = beneficiary05;
      custodian = custodian05; amount = Z.of_int 5; deadline = Z.of_int 10;
      validity_from = Z.of_int 10; action = "CLAIM" }
  in
  let artifact =
    require_ok "FC05 compile"
      (F05.compile_with ~requested_optimization:Opt.O1
         ~path:"examples/karda/k5-fc05.karda" ~checked fixture)
  in
  let backend =
    match (F05.outcome artifact).artifacts with
    | Some value -> value
    | None -> assert_failure "FC05 backend artifact missing"
  in
  let evidence =
    require_ok "FC05 envelope"
      (E.make_evidence ~flagship:E.FC05 ~scenario:"K5 FC05 accept"
         ~expected:E.Accept backend
         (require_ok "FC05 eval" (F05.eval_residual artifact)))
  in
  (checked, F05.array_plan artifact, artifact, evidence)

let assert_error code = function
  | Ok _ -> assert_failure ("expected " ^ code ^ " error")
  | Error error -> assert_equal code error.A.code

let assert_counts expected report =
  assert_equal expected report.A.symbolic_cost.operation_counts

let normalized_renderer_report (report : A.t) =
  { report with
    artifact =
      { report.A.artifact with
        uplc_compact_text_bytes = E.Unavailable "normalized-optional";
        flat_serialized = E.Unavailable "normalized-optional";
        double_cbor = E.Unavailable "normalized-optional" };
    cost =
      { report.A.cost with
        exunits = E.Uncosted "normalized-cost";
        detected_version = "normalized-version" } }

let read_golden basename =
  let path =
    if Sys.file_exists basename then basename
    else Filename.concat "test/karda" basename
  in
  let channel = open_in_bin path in
  let result =
    try
      let length = in_channel_length channel in
      let bytes = Bytes.create length in
      really_input channel bytes 0 length;
      close_in channel;
      Bytes.to_string bytes
    with exception_value ->
      close_in_noerr channel;
      raise exception_value
  in
  result

let assert_renderer_golden name report =
  let report = normalized_renderer_report report in
  let json_path = "audit_" ^ name ^ ".json.golden" in
  let text_path = "audit_" ^ name ^ ".text.golden" in
  let json = A.to_compact_json report in
  let text = A.to_text report in
  if Sys.getenv_opt "KARDA_REGEN_GOLDENS" = Some "1" then begin
    let oc = open_out_bin ("test/karda/" ^ json_path) in
    output_string oc json;
    close_out oc;
    let oc = open_out_bin ("test/karda/" ^ text_path) in
    output_string oc text;
    close_out oc
  end;
  assert_equal ~msg:("JSON golden " ^ name) (read_golden json_path) json;
  assert_equal ~msg:("text golden " ^ name) (read_golden text_path) text

let assert_complete_renderer report =
  let expected_scenario =
    match report.A.flagship with
    | E.FC01 -> "K5 FC01 accept"
    | E.FC03 -> "K5 FC03 accept"
    | E.FC05 -> "K5 FC05 accept"
  in
  assert_equal expected_scenario report.A.scenario;
  assert_equal E.Accept report.A.observed_decision;
  assert_equal E.Accept report.A.expected_decision;
  assert_bool "decision agreement" report.A.expected_decision_agrees;
  assert_equal 5 (List.length report.A.ceiling_checks);
  List.iter
    (fun check ->
      match check.E.status with
      | E.Within { actual; ceiling } | E.Exceeded { actual; ceiling } ->
          assert_bool "ceiling actual is non-negative" (actual >= 0);
          assert_bool "ceiling is positive" (ceiling > 0)
      | E.Optional_unavailable reason -> assert_bool "unavailable reason" (reason <> ""))
    report.A.ceiling_checks;
  match Yojson.Safe.from_string (A.to_compact_json report) with
  | `Assoc fields ->
      List.iter
        (fun field -> assert_bool ("JSON field " ^ field) (List.mem_assoc field fields))
        [ "scenario"; "observed_decision"; "expected_decision";
          "expected_decision_agrees"; "ceiling_checks"; "symbolic_cost" ]
  | _ -> assert_failure "audit JSON is not an object"

let assert_common_report report =
  assert_equal report.A.pre_fusion report.A.post_fusion;
  assert_equal A.Not_applied report.A.fusion;
  assert_equal "fixture-residual" report.A.honesty_mode;
  assert_equal "non-exunit/non-budget" report.A.symbolic_cost.label;
  assert_bool "fingerprint is present" (report.A.artifact.fingerprint <> "");
  let json = A.to_compact_json report in
  (try ignore (Yojson.Safe.from_string json) with Yojson.Json_error message ->
     assert_failure ("invalid audit JSON: " ^ message));
  let text = A.to_text report in
  assert_bool "text exposes fusion status" (String.length text > 0);
  assert_bool "JSON exposes fingerprint" (String.length json > 0);
  assert_complete_renderer report

let assert_positive_size label (size : E.artifact_size) =
  match size with
  | E.Available bytes -> assert_bool (label ^ " must be positive") (bytes > 0)
  | E.Unavailable reason ->
      assert_failure (label ^ " unexpectedly unavailable: " ^ reason)

let assert_size_available_or_honest label (size : E.artifact_size) =
  match size with
  | E.Available bytes -> assert_bool (label ^ " must be positive") (bytes > 0)
  | E.Unavailable reason ->
      assert_bool (label ^ " has an unavailable reason")
        (String.trim reason <> "")

let assert_actual_renderer_evidence label (report : A.t) =
  let assert_measured () =
    assert_positive_size (label ^ " compact UPLC")
      report.A.artifact.uplc_compact_text_bytes;
    assert_positive_size (label ^ " flat serialization")
      report.A.artifact.flat_serialized;
    assert_positive_size (label ^ " double-CBOR serialization")
      report.A.artifact.double_cbor;
    (match report.A.artifact.flat_serialized, report.A.artifact.double_cbor with
     | E.Available flat, E.Available double_cbor ->
         assert_bool (label ^ " double-CBOR larger than flat")
           (double_cbor > flat)
     | _ -> assert_failure (label ^ " serialized sizes were not available"));
    match report.A.cost.exunits with
    | E.Measured { cpu; memory } ->
        assert_bool (label ^ " CPU exunits must be positive") (cpu > 0);
        assert_bool (label ^ " memory exunits must be positive") (memory > 0)
    | E.Uncosted reason ->
        assert_failure (label ^ " unexpectedly uncosted: " ^ reason)
  in
  let assert_unavailable () =
    assert_size_available_or_honest (label ^ " compact UPLC")
      report.A.artifact.uplc_compact_text_bytes;
    assert_size_available_or_honest (label ^ " flat serialization")
      report.A.artifact.flat_serialized;
    assert_size_available_or_honest (label ^ " double-CBOR serialization")
      report.A.artifact.double_cbor;
    match report.A.cost.exunits with
    | E.Uncosted reason ->
        assert_bool (label ^ " uncosted exunits have a reason")
          (String.trim reason <> "")
    | E.Measured { cpu; memory } ->
        assert_failure
          (Printf.sprintf
             "%s unexpectedly measured exunits (%d CPU, %d memory)"
             label cpu memory)
  in
  if Sys.command "command -v pluc >/dev/null 2>&1" = 0 then
    assert_measured ()
  else
    assert_unavailable ()

let test_fc01 _ctx =
  let checked, plan, artifact, evidence = build01 () in
  let report = require_audit "FC01 audit"
      (A.fc01 ~checked ~plan ~artifact ~evidence)
  in
  assert_equal E.FC01 report.A.flagship;
  assert_equal A.Named_language report.A.source_map.granularity;
  assert_equal A.Not_applicable report.A.duplicate_policy;
  assert_counts
    [ ("let", 8); ("credential-each", 1); ("projection", 6);
      ("equality-each", 1); ("reference", 8); ("mask-where", 1);
      ("sum", 1); ("lovelace-of", 1); ("greater-equal", 2);
      ("boolean-and", 1); ("require", 1) ] report;
  assert_equal [ "fixture-prepared"; "residual" ]
    (List.map (fun item -> item.A.phase) report.A.materializations);
  assert_bool "FC01 has output axis"
    (List.exists (fun item -> item.A.axis = T.Output) report.A.axis_shapes);
  assert_actual_renderer_evidence "FC01" report;
  assert_renderer_golden "fc01" report;
  assert_common_report report

let test_fc03 _ctx =
  let extracted, artifact, evidence = build03 () in
  let report = require_audit "FC03 audit" (A.fc03 ~extracted ~artifact ~evidence) in
  assert_equal E.FC03 report.A.flagship;
  assert_equal A.Coarse_program report.A.source_map.granularity;
  assert_equal A.Duplicate_rejected report.A.duplicate_policy;
  assert_counts
    [ ("let", 5); ("constant", 2); ("membership-each", 1);
      ("reference", 5); ("projection", 1); ("bool-to-int-each", 1);
      ("sum", 1); ("greater-equal", 1); ("require", 1) ] report;
  assert_bool "FC03 has signer axis"
    (List.exists (fun item -> item.A.axis = T.Signer) report.A.axis_shapes);
  assert_bool "FC03 has named static row axis"
    (List.exists
       (fun item -> item.A.axis = T.Declared_row "authorized") report.A.axis_shapes);
  assert_actual_renderer_evidence "FC03" report;
  assert_renderer_golden "fc03" report;
  assert_common_report report

let test_fc05 _ctx =
  let checked, plan, artifact, evidence = build05 () in
  let report = require_audit "FC05 audit" (A.fc05 ~checked ~plan ~artifact ~evidence) in
  assert_equal E.FC05 report.A.flagship;
  assert_equal A.Named_language report.A.source_map.granularity;
  assert_equal A.Multiplicity_preserved report.A.duplicate_policy;
  assert_counts
    [ ("let", 15); ("credential-each", 1); ("projection", 12);
      ("equality-each", 1); ("reference", 15); ("mask-where", 1);
      ("sum", 1); ("lovelace-of", 1); ("membership-each", 2);
      ("greater-equal", 2); ("boolean-and", 4); ("equality", 2);
      ("constant", 2); ("boolean-or", 1); ("require", 1) ] report;
  assert_bool "FC05 has output axis"
    (List.exists (fun item -> item.A.axis = T.Output) report.A.axis_shapes);
  assert_bool "FC05 has signer axis"
    (List.exists (fun item -> item.A.axis = T.Signer) report.A.axis_shapes);
  assert_actual_renderer_evidence "FC05" report;
  assert_renderer_golden "fc05" report;
  assert_common_report report

let test_fc05_duplicate_signer_multiplicity _ctx =
  let checked = checked05 () in
  let fixture =
    { F05.outputs = [ { F05.address = address beneficiary05;
                        value = V.of_lovelace
                          (Types.Lovelace.of_z (Z.of_int 5)) } ];
      signers = [ beneficiary05; beneficiary05 ]; beneficiary = beneficiary05;
      custodian = custodian05; amount = Z.of_int 5; deadline = Z.of_int 10;
      validity_from = Z.of_int 10; action = "CLAIM" }
  in
  let artifact =
    require_ok "FC05 duplicate compile"
      (F05.compile_with ~requested_optimization:Opt.O1
         ~path:"examples/karda/k5-fc05-duplicate.karda" ~checked fixture)
  in
  let backend =
    match (F05.outcome artifact).artifacts with
    | Some value -> value
    | None -> assert_failure "FC05 duplicate backend artifact missing"
  in
  let evidence =
    require_ok "FC05 duplicate evidence"
      (E.make_evidence ~flagship:E.FC05 ~scenario:"K5 FC05 accept"
         ~expected:E.Accept backend
         (require_ok "FC05 duplicate eval" (F05.eval_residual artifact)))
  in
  let extracted = F05.array_plan artifact in
  let report = require_audit "FC05 duplicate audit"
      (A.fc05 ~checked ~plan:extracted ~artifact ~evidence)
  in
  assert_equal A.Multiplicity_preserved report.A.duplicate_policy;
  match F05.signer_pairs artifact with
  | [ first; second ] -> assert_equal first second
  | _ -> assert_failure "FC05 duplicate signer multiplicity was collapsed"

let test_adversarial _ctx =
  let checked, plan, artifact, evidence = build01 () in
  let backend =
    match (F01.outcome artifact).artifacts with
    | Some value -> value
    | None -> assert_failure "FC01 backend artifact missing"
  in
  let wrong_flagship =
    require_ok "wrong flagship evidence"
      (E.make_evidence ~flagship:E.FC03 ~scenario:"wrong flagship"
         ~expected:E.Accept backend
         (require_ok "FC01 eval" (F01.eval_residual artifact)))
  in
  assert_error "K5-E-FLAGSHIP-MISMATCH"
    (A.fc01 ~checked ~plan ~artifact ~evidence:wrong_flagship);
  let forged_plan =
    I.For_testing.make_plan ~root:(I.root plan) ~operations:[]
      ~checked:(I.checked_program plan)
  in
  assert_error "K5-E-PLAN"
    (A.fc01 ~checked ~plan:forged_plan ~artifact ~evidence)

let test_fc03_cross_artifact_plan_rejected _ctx =
  let extracted, _, _ = build03 () in
  let compiled, evidence = build03_distinct () in
  assert_error "K5-E-PLAN"
    (A.fc03 ~extracted ~artifact:compiled ~evidence)

let suite =
  "audit-plan" >::: [ "FC01" >:: test_fc01; "FC03" >:: test_fc03;
                       "FC05" >:: test_fc05;
                       "FC05 duplicate multiplicity" >:: test_fc05_duplicate_signer_multiplicity;
                       "adversarial" >:: test_adversarial;
                       "FC03 cross-artifact plan" >:: test_fc03_cross_artifact_plan_rejected ]

let () = run_test_tt_main suite
