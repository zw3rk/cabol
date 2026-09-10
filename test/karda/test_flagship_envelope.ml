open OUnit2
open Cabol_karda

module E = Flagship_envelope
module Arts = Cabol_backend.Backend_artifacts
module Eval = Cabol_backend.Eval_reference
module F01 = Fc01_residual
module F03 = Fc03_residual
module F05 = Fc05_residual
module V = Cabol_kernel.Value
module Types = Cabol_kernel.Types

type built = { artifacts : Arts.t; evaluation : Eval.t }

type scenario = {
  id : E.flagship;
  label : string;
  expected : E.decision;
  build : unit -> built;
}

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

let fc01_target = Types.Pub_key_hash.of_string "fc01-envelope-target"
let fc01_address hash =
  Cabol_kernel.Credential.make
    ~payment:(Cabol_kernel.Credential.payment_pubkey hash) ()

let fc01_output amount =
  { F01.address = fc01_address fc01_target;
    value = V.of_lovelace (Types.Lovelace.of_z (Z.of_int amount)) }

let fc01_checked () =
  match F01.lower_source ~guard_id:"fc01-envelope"
          ~source_guard:"fixture outputs" ~maximum:(Z.of_int 8) source_fc01 with
  | Ok checked -> checked
  | Error error -> assert_failure (F01.string_of_error error)

let fc01_build ?(output_amount = 5) ?(datum_amount = 5)
    ?(validity_from = 10) () =
  let fixture =
    { F01.outputs = [ fc01_output output_amount ]; datum_amount = Z.of_int datum_amount;
      datum_deadline = Z.of_int 10; validity_from = Z.of_int validity_from }
  in
  match F01.compile ~path:"examples/karda/fc01-envelope.karda"
          ~checked:(fc01_checked ()) ~target:fc01_target fixture with
  | Error error -> assert_failure (F01.string_of_error error)
  | Ok artifact ->
      (match F01.eval_residual artifact with
       | Error error -> assert_failure (F01.string_of_error error)
       | Ok evaluation ->
           (match (F01.outcome artifact).artifacts with
            | Some artifacts -> { artifacts; evaluation }
            | None -> assert_failure "FC01 envelope artifact missing"))

let fc03_build signers =
  match F03.compile_source ~path:"examples/karda/fc03-envelope.karda"
          ~guard_id:"fc03-envelope" ~maximum:(Z.of_int 3) ~signers source_fc03 with
  | Error error -> assert_failure (Karda.Typed.string_of_error error)
  | Ok outcome ->
      (match outcome.artifacts with
       | None -> assert_failure "FC03 envelope artifact missing"
       | Some artifacts ->
           { artifacts; evaluation = Eval.evaluate_validator artifacts })

let fc05_beneficiary = Types.Pub_key_hash.of_string "fc05-envelope-beneficiary"
let fc05_custodian = Types.Pub_key_hash.of_string "fc05-envelope-custodian"
let fc05_address hash =
  Cabol_kernel.Credential.make
    ~payment:(Cabol_kernel.Credential.payment_pubkey hash) ()

let fc05_build ?(action = "CLAIM") ?(signers = [ fc05_beneficiary ]) () =
  let fixture =
    { F05.outputs = [ { F05.address = fc05_address fc05_beneficiary;
                        value = V.of_lovelace
                          (Types.Lovelace.of_z (Z.of_int 5)) } ];
      signers; beneficiary = fc05_beneficiary; custodian = fc05_custodian;
      amount = Z.of_int 5; deadline = Z.of_int 10; validity_from = Z.of_int 10;
      action }
  in
  let checked =
    match F05.lower_source ~output_guard_id:"fc05-envelope-outputs"
            ~signer_guard_id:"fc05-envelope-signers"
            ~output_source:"tx.outputs length" ~signer_source:"tx.signatories length"
            ~output_maximum:(Z.of_int 8) ~signer_maximum:(Z.of_int 8) source_fc05 with
    | Ok checked -> checked
    | Error error -> assert_failure (F05.string_of_error error)
  in
  match F05.compile ~path:"examples/karda/fc05-envelope.karda" ~checked fixture with
  | Error error -> assert_failure (F05.string_of_error error)
  | Ok artifact ->
      (match F05.eval_residual artifact with
       | Error error -> assert_failure (F05.string_of_error error)
       | Ok evaluation ->
           (match (F05.outcome artifact).artifacts with
            | Some artifacts -> { artifacts; evaluation }
            | None -> assert_failure "FC05 envelope artifact missing"))

let scenarios =
  [ { id = E.FC01; label = "canonical output-mask equality accept";
      expected = E.Accept; build = (fun () -> fc01_build ()) };
    { id = E.FC01; label = "canonical output-mask low-payment reject";
      expected = E.Reject; build = (fun () -> fc01_build ~output_amount:4 ()) };
    { id = E.FC03; label = "canonical 2-of-3 two-authorized accept";
      expected = E.Accept; build = (fun () -> fc03_build [ "alice"; "bob" ]) };
    { id = E.FC03; label = "canonical 2-of-3 one-authorized reject";
      expected = E.Reject; build = (fun () -> fc03_build [ "alice" ]) };
    { id = E.FC05; label = "canonical CLAIM action accept";
      expected = E.Accept; build = (fun () -> fc05_build ()) };
    { id = E.FC05; label = "canonical CLAIM missing-beneficiary reject";
      expected = E.Reject;
      build = (fun () -> fc05_build ~signers:[ fc05_custodian ] ()) } ]

(** − Unknown / lowercase fixture actions are a located compile diagnostic,
    not Constr tag 0 baked into a residual. *)
let test_unknown_action_is_located_diagnostic _ =
  let checked =
    match F05.lower_source ~output_guard_id:"fc05-envelope-outputs"
            ~signer_guard_id:"fc05-envelope-signers"
            ~output_source:"tx.outputs length"
            ~signer_source:"tx.signatories length"
            ~output_maximum:(Z.of_int 8) ~signer_maximum:(Z.of_int 8) source_fc05 with
    | Ok checked -> checked
    | Error error -> assert_failure (F05.string_of_error error)
  in
  let fixture action =
    { F05.outputs =
        [ { F05.address = fc05_address fc05_beneficiary;
            value = V.of_lovelace (Types.Lovelace.of_z (Z.of_int 5)) } ];
      signers = [ fc05_beneficiary ];
      beneficiary = fc05_beneficiary;
      custodian = fc05_custodian;
      amount = Z.of_int 5;
      deadline = Z.of_int 10;
      validity_from = Z.of_int 10;
      action }
  in
  List.iter
    (fun action ->
      match F05.compile ~path:"examples/karda/fc05-envelope.karda" ~checked
              (fixture action) with
      | Ok artifact ->
          assert_failure
            (Printf.sprintf
               "unknown action %S must not compile (got tag %d)"
               action (F05.action_tag artifact))
      | Error error ->
          assert_equal ~msg:("unknown action " ^ action) "KARD-E2418"
            error.Karda.Typed.code)
    [ "UNKNOWN"; "STEAL"; "claim" ]

let first_scenario () =
  match scenarios with
  | scenario :: _ -> scenario
  | [] -> assert_failure "flagship scenarios must not be empty"

let ceiling_check_for metric checks =
  let rec find = function
    | [] ->
        assert_failure
          (Printf.sprintf "missing ceiling check for %s"
             (E.string_of_ceiling_metric metric))
    | check :: rest ->
        if check.E.metric = metric then check else find rest
  in
  find checks

let is_pluc_available () = Sys.command "command -v pluc >/dev/null 2>&1" = 0

let assert_positive label value =
  assert_bool (label ^ " must be positive") (value > 0)

let contains ~needle haystack =
  let rec search index =
    index + String.length needle <= String.length haystack
    && (String.sub haystack index (String.length needle) = needle
        || search (index + 1))
  in
  search 0

let assert_size_available_or_honest label size =
  if is_pluc_available () then
    match size with
    | E.Available value -> assert_positive label value
    | E.Unavailable reason -> assert_failure (label ^ " unavailable: " ^ reason)
  else
    match size with
    | E.Available value -> assert_positive label value
    | E.Unavailable reason -> assert_bool (label ^ " has reason") (reason <> "")

let assert_exunits expected report =
  match report.E.exunits with
  | E.Measured { cpu; memory } ->
      assert_positive "CPU exunits" cpu;
      assert_positive "memory exunits" memory
  | E.Uncosted reason ->
      assert_bool "uncosted reason" (reason <> "");
      assert_bool "accept exunits must be measured when pluc is usable"
        (expected = E.Reject || not (is_pluc_available ()))

let assert_ceiling_checks report =
  List.iter
    (fun check ->
      match check.E.status with
      | E.Exceeded { actual; ceiling } ->
          assert_failure
            (Printf.sprintf "ceiling exceeded for %s: %d > %d"
               (E.string_of_ceiling_metric check.metric) actual ceiling)
      | E.Within _ | E.Optional_unavailable _ -> ())
    (E.ceiling_checks report)

let assert_report scenario report =
  assert_equal (E.string_of_flagship scenario.id)
    (E.string_of_flagship report.E.flagship);
  assert_equal scenario.label report.scenario;
  assert_equal "fixture-residual" report.honesty_mode;
  assert_equal scenario.expected report.expected_decision;
  assert_equal scenario.expected report.observed_decision;
  assert_bool "expected decision agrees" report.expected_decision_agrees;
  assert_positive "UPLC text bytes" report.uplc_text_bytes;
  (match report.uplc_compact_text_bytes with
   | E.Available bytes -> assert_positive "compact UPLC bytes" bytes
   | E.Unavailable reason -> assert_failure ("compact UPLC unavailable: " ^ reason));
  (match report.source_map with
   | E.Unavailable reason -> assert_failure ("source map unavailable: " ^ reason)
   | E.Present metrics ->
       assert_positive "source map bytes" metrics.byte_size;
       assert_bool "source map has sources" (metrics.source_count > 0);
       assert_bool "source map has names" (metrics.name_count > 0);
       assert_bool "source map has VLQ segments"
         (metrics.mapping_segment_count > 0));
  assert_size_available_or_honest "flat serialization" report.flat_serialized;
  assert_size_available_or_honest "double-CBOR serialization" report.double_cbor;
  (match report.flat_serialized, report.double_cbor with
   | E.Available flat, E.Available double_cbor ->
       assert_bool "double-CBOR is larger than flat" (double_cbor > flat)
   | _ -> ());
  assert_exunits scenario.expected report;
  assert_equal "pluc" report.tool;
  assert_bool "detected tool version" (report.detected_version <> "");
  assert_equal "Plutus Core 1.1.0" report.supported_target;
  assert_equal "Plutus V3 spending fixture" report.protocol_target;
  assert_equal "provisional pluc units" report.cost_model;
  assert_equal "dummy unit context" report.execution_input;
  let json = E.to_compact_json report in
  (try ignore (Yojson.Safe.from_string json) with Yojson.Json_error error ->
     assert_failure ("invalid report JSON: " ^ error));
  let text = E.to_text report in
  let lower_json = String.lowercase_ascii json in
  let lower_text = String.lowercase_ascii text in
  List.iter
    (fun forbidden ->
      assert_bool ("JSON contains forbidden claim " ^ forbidden)
        (not (contains ~needle:forbidden lower_json));
      assert_bool ("text contains forbidden claim " ^ forbidden)
        (not (contains ~needle:forbidden lower_text)))
    [ "wall-clock"; "budget"; "live scriptcontext" ];
  Printf.printf
    "FLAGSHIP-BASELINE %s | %s | text=%d compact=%s flat=%s double-cbor=%s map=%s exunits=%s\n%!"
    (E.string_of_flagship report.flagship) report.scenario report.uplc_text_bytes
    (E.string_of_artifact_size report.uplc_compact_text_bytes)
    (E.string_of_artifact_size report.flat_serialized)
    (E.string_of_artifact_size report.double_cbor)
    (E.string_of_source_map report.source_map)
    (E.string_of_exunits report.exunits);
  assert_ceiling_checks report

let test_six_representative_reports _ =
  List.iter
    (fun scenario ->
      let built = scenario.build () in
      match E.make ~flagship:scenario.id ~scenario:scenario.label
              ~expected:scenario.expected built.artifacts built.evaluation with
      | Error error -> assert_failure (scenario.label ^ ": " ^ error)
      | Ok report -> assert_report scenario report)
    scenarios

let test_repeat_measurement_is_byte_deterministic _ =
  let scenario =
    match scenarios with
    | scenario :: _ -> scenario
    | [] -> assert_failure "no flagship scenarios"
  in
  let first = scenario.build () in
  let second = scenario.build () in
  let make built =
    match E.make ~flagship:scenario.id ~scenario:scenario.label
            ~expected:scenario.expected built.artifacts built.evaluation with
    | Ok report -> report
    | Error error -> assert_failure error
  in
  let first_report = make first in
  let second_report = make second in
  assert_equal (E.to_compact_json first_report) (E.to_compact_json second_report);
  assert_equal (E.to_text first_report) (E.to_text second_report)

let same_length_change text =
  if text = "" then "x"
  else
    String.init (String.length text) (fun index ->
      if index <> 0 then text.[index]
      else if text.[index] = 'x' then 'y' else 'x')

let assert_evidence_reject label evidence artifacts =
  match E.validate_evidence evidence artifacts with
  | Ok _ -> assert_failure (label ^ " was accepted")
  | Error reason -> assert_bool (label ^ " has a reason") (reason <> "")

let test_opaque_evidence_binds_exact_artifact _ =
  let built = (first_scenario ()).build () in
  let scenario = first_scenario () in
  let evidence =
    match E.make_evidence ~flagship:scenario.id ~scenario:scenario.label
            ~expected:scenario.expected built.artifacts built.evaluation with
    | Ok value -> value
    | Error reason -> assert_failure reason
  in
  assert_evidence_reject "wrong residual mode" evidence
    { built.artifacts with residual_mode = Some Arts.Host_fold };
  assert_evidence_reject "wrong fingerprint" evidence
    { built.artifacts with build_fingerprint = "tampered" };
  assert_evidence_reject "same-length UPLC change" evidence
    { built.artifacts with uplc_text = same_length_change built.artifacts.uplc_text };
  (match built.artifacts.uplc_compact_text with
   | Some compact ->
       assert_evidence_reject "same-length compact change" evidence
         { built.artifacts with uplc_compact_text = Some (same_length_change compact) }
   | None -> ());
  (match built.artifacts.source_map_v3 with
   | Some source_map ->
       assert_evidence_reject "same-length source-map change" evidence
         { built.artifacts with source_map_v3 = Some (same_length_change source_map) }
   | None -> ());
  let report = E.report evidence in
  assert_equal built.artifacts.build_fingerprint report.build_fingerprint

let report_with_path ?(expected = E.Accept) ?(scenario = "API test") built path =
  match E.make ~pluc_path:path ~flagship:E.FC01 ~scenario ~expected
          built.artifacts built.evaluation with
  | Ok report -> report
  | Error error -> assert_failure ("API report: " ^ error)

let source_map_json mappings =
  Printf.sprintf
    "{\"version\":3,\"file\":\"fixture.uplc\",\"sources\":[\"fixture.karda\"],\"names\":[],\"mappings\":%s}"
    (Yojson.Safe.to_string (`String mappings))

let assert_malformed_mapping mapping reason =
  match E.source_map_of_text (source_map_json mapping) with
  | E.Present _ -> assert_failure ("malformed mapping accepted: " ^ mapping)
  | E.Unavailable message ->
      assert_bool ("missing source-map reason " ^ reason)
        (contains ~needle:reason message)

let test_source_map_decoder_rejects_malformed _ =
  (match E.source_map_of_text (source_map_json "AAAA,;A") with
   | E.Present metrics -> assert_equal 2 metrics.mapping_segment_count
   | E.Unavailable reason -> assert_failure ("valid map rejected: " ^ reason));
  assert_malformed_mapping "/" "unterminated VLQ";
  assert_malformed_mapping "AA" "invalid field arity";
  assert_malformed_mapping (String.make 13 '/') "overflow";
  assert_malformed_mapping "!" "invalid Base64"

let test_unavailable_artifacts_are_explicit _ =
  let built = (first_scenario ()).build () in
  let artifacts = { built.artifacts with uplc_compact_text = None; source_map_v3 = None } in
  let built = { built with artifacts } in
  let report = report_with_path built "/path/that/cannot/be/pluc" in
  (match report.uplc_compact_text_bytes with
   | E.Unavailable reason -> assert_bool "compact reason" (reason <> "")
   | E.Available _ -> assert_failure "missing compact text reported as available");
  (match report.flat_serialized, report.double_cbor with
   | E.Unavailable flat, E.Unavailable double_cbor ->
       assert_bool "flat reason" (flat <> "");
       assert_bool "double-CBOR reason" (double_cbor <> "")
   | _ -> assert_failure "unavailable pluc serialization reported as available");
  (match report.exunits with
   | E.Uncosted reason -> assert_bool "cost reason" (reason <> "")
   | E.Measured _ -> assert_failure "unavailable pluc cost reported as measured");
  (match report.source_map with
   | E.Unavailable reason -> assert_bool "source-map reason" (reason <> "")
   | E.Present _ -> assert_failure "missing source map reported as present");
  (match ceiling_check_for E.Compact (E.ceiling_checks report) with
   | { E.status = E.Optional_unavailable _; _ } -> ()
   | _ -> assert_failure "missing compact text entered a numeric ceiling check");
  let json = E.to_compact_json report in
  assert_bool "compact JSON does not use zero sentinel"
    (not (contains ~needle:"\"uplc_compact_text_bytes\":0" json))

let test_non_fixture_mode_is_rejected _ =
  let built = (first_scenario ()).build () in
  let artifacts = { built.artifacts with residual_mode = Some Arts.Residual } in
  match E.make ~pluc_path:"/path/that/cannot/be/pluc" ~flagship:E.FC01
          ~scenario:"non-fixture" ~expected:E.Accept artifacts built.evaluation with
  | Ok _ -> assert_failure "non-fixture residual mode was accepted"
  | Error message ->
      assert_bool "non-fixture error names expected mode"
        (contains ~needle:"fixture-residual" message)

let test_ceiling_exceeded_is_reported _ =
  let report = report_with_path ((first_scenario ()).build ())
      "/path/that/cannot/be/pluc" in
  let oversized = { report with uplc_text_bytes = max_int } in
  match ceiling_check_for E.Text (E.ceiling_checks oversized) with
  | { E.status = E.Exceeded { actual; ceiling }; _ } ->
      assert_equal max_int actual;
      assert_bool "ceiling is positive" (ceiling > 0)
  | _ -> assert_failure "oversized text was not reported as exceeded"

let test_disagreement_and_text_escaping _ =
  let built = (first_scenario ()).build () in
  let scenario = "line1\nline2\\control\001" in
  let report = report_with_path ~expected:E.Reject ~scenario built
      "/path/that/cannot/be/pluc" in
  assert_bool "decision disagreement remains explicit"
    (not report.expected_decision_agrees);
  let text = E.to_text report in
  let expected_scalar = Yojson.Safe.to_string (`String scenario) in
  assert_bool "text scalar is JSON-escaped"
    (contains ~needle:("scenario=" ^ expected_scalar) text);
  assert_bool "text has no raw scenario newline"
    (not (contains ~needle:"scenario=line1\nline2" text));
  let json = E.to_compact_json report in
  (match Yojson.Safe.from_string json with
   | `Assoc fields ->
       assert_equal (Some (`Bool false))
         (List.assoc_opt "expected_decision_agrees" fields)
   | _ -> assert_failure "report JSON is not an object")

let with_fake_pluc f =
  let path = Filename.temp_file "karda_fake_pluc_" ".sh" in
  let script =
    "#!/bin/sh\ncase \"$1\" in\n" ^
    "--version) printf 'fake-pluc 1\\n' ;;\n" ^
    "--echo) printf 'flat-bytes' ;;\n" ^
    "--costs-stdout) printf 'diagnostic\\n({cpu: 17 | mem: 23})\\n' >&2; exit 1 ;;\n" ^
    "*) exit 2 ;;\nesac\n"
  in
  let channel = open_out path in
  output_string channel script;
  close_out channel;
  Unix.chmod path 0o700;
  try
    let result = f path in
    Sys.remove path;
    result
  with exception_value ->
    (try Sys.remove path with Sys_error _ -> ());
    assert_failure
      ("fake pluc callback failed: " ^ Printexc.to_string exception_value)

let test_nonzero_cost_line_is_measured _ =
  with_fake_pluc (fun pluc_path ->
      let built = (first_scenario ()).build () in
      let report = report_with_path ~expected:E.Reject built pluc_path in
      (match report.exunits with
       | E.Measured { cpu = 17; memory = 23 } -> ()
       | E.Measured _ -> assert_failure "fake cost line parsed incorrectly"
       | E.Uncosted reason ->
           assert_failure ("complete reject cost was marked uncosted: " ^ reason));
      assert_bool "reject decision disagreement is visible"
        (not report.expected_decision_agrees);
      (match report.flat_serialized with
       | E.Available bytes -> assert_positive "fake flat serialization" bytes
       | E.Unavailable reason -> assert_failure reason);
      assert_equal "fake-pluc 1" report.detected_version)

let suite =
  "karda flagship envelope" >::: [
    "six representative reports" >:: test_six_representative_reports;
    "unknown action is a located compile diagnostic"
    >:: test_unknown_action_is_located_diagnostic;
    "repeat measurement deterministic" >:: test_repeat_measurement_is_byte_deterministic;
    "opaque evidence binds exact artifact" >:: test_opaque_evidence_binds_exact_artifact;
    "source map decoder rejects malformed maps" >:: test_source_map_decoder_rejects_malformed;
    "optional artifacts are explicit" >:: test_unavailable_artifacts_are_explicit;
    "non-fixture mode is rejected" >:: test_non_fixture_mode_is_rejected;
    "ceiling exceeded is reported" >:: test_ceiling_exceeded_is_reported;
    "disagreement and text escaping" >:: test_disagreement_and_text_escaping;
    "nonzero complete cost is measured" >:: test_nonzero_cost_line_is_measured;
  ]

let () = run_test_tt_main suite
