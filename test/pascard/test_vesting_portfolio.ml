open OUnit2

module V = Pascard_legacy_regression.Vesting_portfolio
module A = Cabol_pascard.Pascard.Ast
module L = Cabol_pascard.Pascard.Lower
module P = Pascard_legacy_regression.Parse
module Pretty = Cabol_pascard.Pascard.Pretty

let get_report = function
  | Ok report -> report
  | Error message -> assert_failure ("vesting portfolio build: " ^ message)

let expected_program name body : A.program =
  {
    A.name;
    params = [ "ctx" ];
    body;
    purpose = None;
    spending_view = None;
    script_argument = None;
    target = None;
    redeemer = None;
    schema = None;
    types = [];
    script_params = [];
    functions = [];
  }

let claim_ast () =
  expected_program "VestingClaim"
    (A.Seq
       ( A.Require_cardano (A.Cardano_signed_by "beneficiary"),
         A.Seq
           ( A.Require_cardano
               (A.Cardano_validity_starts_at_or_after 1000),
             A.Accept ) ))

let refund_ast () =
  expected_program "VestingRefund"
    (A.Seq
       (A.Require_cardano (A.Cardano_signed_by "custodian"), A.Accept))

let assert_parse_exact source expected =
  match P.of_string source with
  | Error message -> assert_failure message
  | Ok actual -> assert_equal expected actual

let test_exact_parse_lower_and_format _ =
  let claim = claim_ast () in
  let refund = refund_ast () in
  assert_parse_exact V.claim_source claim;
  assert_parse_exact V.refund_source refund;
  (match L.lower_program claim with
  | Ok (L.Cardano (L.Scalar { signers = [ "beneficiary" ]; deadline = Some 1000; paid = None })) -> ()
  | _ -> assert_failure "claim plan was not exact Scalar beneficiary/deadline");
  (match L.lower_program refund with
  | Ok (L.Cardano (L.Scalar { signers = [ "custodian" ]; deadline = None; paid = None })) -> ()
  | _ -> assert_failure "refund plan was not exact Scalar custodian");
  List.iter
    (fun program ->
      match Pretty.wirth_program program with
      | Error message -> assert_failure message
      | Ok formatted -> (
          match P.of_string formatted with
          | Error message -> assert_failure message
          | Ok reparsed -> assert_equal program reparsed))
    [ claim; refund ]

let scenario_named label (scenarios : V.scenario list) =
  let rec loop (items : V.scenario list) =
    match items with
    | [] -> None
    | item :: rest -> if String.equal item.V.label label then Some item else loop rest
  in
  loop scenarios

let rendered_fixture_data ~signatories ~validity_lower =
  let data =
    Cabol_kernel.Sc_fixture.to_script_context_data
      (Cabol_kernel.Sc_fixture.c01_accept_fixture ()) ~signatories
      ~validity_lower
  in
  Format.asprintf "%a" Cabol_uplc.Uplc_pp.pp_data data

let assert_scenario leg (label, expected, signatories, validity_lower) =
  match scenario_named label leg.V.scenarios with
  | None -> assert_failure ("missing scenario " ^ label)
  | Some scenario ->
      assert_equal expected scenario.V.expected;
      assert_equal signatories scenario.V.signatories;
      assert_equal validity_lower scenario.V.validity_lower;
      assert_bool (label ^ " agreement") scenario.V.agreement;
      assert_equal
        (rendered_fixture_data ~signatories ~validity_lower)
        scenario.V.script_context_data;
      (match (expected, scenario.V.observed) with
      | V.Accept, V.Observed_accept -> ()
      | V.Reject, V.Observed_reject _ -> ()
      | _, V.Observed_evaluation_error message ->
          assert_failure (label ^ " evaluation error: " ^ message)
      | _ -> assert_failure (label ^ " observed the wrong verdict"))

let test_report_labels_and_matrix _ =
  let report = get_report (V.build ()) in
  assert_equal "vesting-claim-refund" report.V.portfolio_label;
  assert_equal "two-separately-compiled-residual-programs"
    report.V.representation_label;
  assert_bool "action dispatch is absent" (not report.V.action_dispatch);
  assert_equal
    "The claim and refund legs are separate artifacts; no redeemer action dispatch is represented."
    report.V.explanation;
  assert_equal "claim" report.V.claim.V.label;
  assert_equal "VestingClaim" report.V.claim.V.name;
  assert_equal V.claim_source report.V.claim.V.source;
  assert_equal "refund" report.V.refund.V.label;
  assert_equal "VestingRefund" report.V.refund.V.name;
  assert_equal V.refund_source report.V.refund.V.source;
  List.iter
    (fun (leg, expected_ast) ->
      match P.of_string leg.V.formatted_source with
      | Error message -> assert_failure message
      | Ok reparsed -> assert_equal expected_ast reparsed;
      match Pretty.wirth_program expected_ast with
      | Error message -> assert_failure message
      | Ok expected_formatted ->
          assert_equal expected_formatted leg.V.formatted_source)
    [ (report.V.claim, claim_ast ()); (report.V.refund, refund_ast ()) ];
  assert_equal "normal-parser-ast-lower" report.V.claim.V.route;
  assert_equal "normal-parser-ast-lower" report.V.refund.V.route;
  assert_equal "Scalar(signers=[beneficiary],deadline=1000,paid=None)"
    report.V.claim.V.plan_label;
  assert_equal "Scalar(signers=[custodian],deadline=None,paid=None)"
    report.V.refund.V.plan_label;
  let claim_scenarios =
    [
      ("claim-accept", V.Accept, [ "beneficiary" ], 1000);
      ("claim-early-reject", V.Reject, [ "beneficiary" ], 999);
      ("claim-missing-signer", V.Reject, [], 1000);
    ]
  in
  let refund_scenarios =
    [
      ("refund-accept", V.Accept, [ "custodian" ], 0);
      ("refund-missing-signer", V.Reject, [], 0);
    ]
  in
  assert_equal 3 (List.length report.V.claim.V.scenarios);
  assert_equal 2 (List.length report.V.refund.V.scenarios);
  List.iter (assert_scenario report.V.claim) claim_scenarios;
  List.iter (assert_scenario report.V.refund) refund_scenarios

let test_shared_identity_and_artifact_honesty _ =
  let report = get_report (V.build ()) in
  let claim = report.V.claim in
  let refund = report.V.refund in
  let assert_leg leg expected_mode =
    assert_equal "normal-parser-ast-lower" leg.V.route;
    assert_equal
      (if String.equal leg.V.label "claim" then
         "Scalar(signers=[beneficiary],deadline=1000,paid=None)"
       else "Scalar(signers=[custodian],deadline=None,paid=None)" )
      leg.V.plan_label;
    assert_equal expected_mode leg.V.artifact.V.residual_mode;
    assert_equal "[RESIDUAL-SC]" leg.V.artifact.V.residual_stamp;
    assert_bool "deterministic repeated compile proof"
      leg.V.deterministic_compilation.V.repeated_compile_matches;
    assert_equal
      [
        "uplc_text";
        "uplc_compact_text";
        "source_map_v3";
        "build_fingerprint";
        "residual_mode";
        "structural_report";
      ]
      leg.V.deterministic_compilation.V.compared_fields;
    List.iter
      (fun scenario ->
        assert_equal leg.V.artifact.V.build_fingerprint
          scenario.V.artifact_fingerprint)
      leg.V.scenarios
  in
  assert_leg claim "residual";
  assert_leg refund "residual";
  let assert_source_map artifact =
    match artifact.V.source_map with
    | V.Source_map_unavailable reason ->
        assert_equal V.source_map_unavailable_reason reason
    | V.Source_map_present { text; byte_count } ->
        assert_equal (String.length text) byte_count
  in
  assert_source_map claim.V.artifact;
  assert_source_map refund.V.artifact;
  (match claim.V.artifact.V.source_map with
  | V.Source_map_unavailable reason ->
      assert_equal V.source_map_unavailable_reason reason
  | V.Source_map_present _ ->
      assert_failure "claim source map should be unavailable on residual route");
  (match refund.V.artifact.V.source_map with
  | V.Source_map_unavailable reason ->
      assert_equal V.source_map_unavailable_reason reason
  | V.Source_map_present _ ->
      assert_failure "refund source map should be unavailable on residual route");
  assert_bool "claim/refund fingerprints differ"
    (claim.V.artifact.V.build_fingerprint <> refund.V.artifact.V.build_fingerprint);
  assert_bool "claim/refund UPLC differs"
    (claim.V.artifact.V.uplc_text <> refund.V.artifact.V.uplc_text);
  let assert_sizes artifact =
    let sizes = artifact.V.byte_sizes in
    assert_equal (String.length artifact.V.uplc_text) sizes.V.uplc_text_bytes;
    assert_bool "UPLC bytes positive" (sizes.V.uplc_text_bytes > 0);
    (match (artifact.V.uplc_compact_text, sizes.V.uplc_compact_text_bytes) with
    | Some text, Some size ->
        assert_equal (String.length text) size;
        assert_bool "compact UPLC bytes positive" (size > 0)
    | None, None -> ()
    | _ -> assert_failure "compact UPLC size does not match option");
  in
  assert_sizes claim.V.artifact;
  assert_sizes refund.V.artifact

let contains text needle =
  let rec loop index =
    if index + String.length needle > String.length text then false
    else if String.sub text index (String.length needle) = needle then true
    else loop (index + 1)
  in
  if String.length needle = 0 then true else loop 0

let json_field name = function
  | `Assoc fields ->
      let rec find = function
        | [] -> None
        | (key, value) :: rest ->
            if String.equal key name then Some value else find rest
      in
      find fields
  | _ -> None

let json_required name value =
  match json_field name value with
  | Some found -> found
  | None -> assert_failure ("missing JSON field " ^ name)

let assert_json_unavailable root leg_name =
  let leg = json_required leg_name root in
  let artifact = json_required "artifact" leg in
  let source_map = json_required "source_map" artifact in
  assert_equal (`String "unavailable") (json_required "status" source_map);
  assert_equal
    (`String V.source_map_unavailable_reason)
    (json_required "reason" source_map)

let json_scenario_named label scenarios =
  match scenarios with
  | `List items ->
      let rec find = function
        | [] -> None
        | item :: rest -> (
            match json_field "label" item with
            | Some (`String found) when String.equal found label -> Some item
            | _ -> find rest)
      in
      find items
  | _ -> None

let assert_json_scenario root leg_name (label, expected, signatories, lower) =
  let leg = json_required leg_name root in
  let scenarios = json_required "scenarios" leg in
  match json_scenario_named label scenarios with
  | None -> assert_failure ("missing JSON scenario " ^ label)
  | Some scenario ->
      assert_equal
        (`String (match expected with V.Accept -> "accept" | V.Reject -> "reject"))
        (json_required "expected" scenario);
      assert_equal
        (`List (List.map (fun signer -> `String signer) signatories))
        (json_required "signatories" scenario);
      assert_equal (`Int lower) (json_required "validity_lower" scenario);
      assert_equal (`Bool true) (json_required "agreement" scenario)

let test_deterministic_json_text_and_honesty _ =
  let first = get_report (V.build ()) in
  let second = get_report (V.build ()) in
  let json_first = V.to_json first in
  let json_second = V.to_json second in
  let text_first = V.to_text first in
  let text_second = V.to_text second in
  assert_equal json_first json_second;
  assert_equal text_first text_second;
  let json = Yojson.Safe.from_string json_first in
  assert_json_unavailable json "claim";
  assert_json_unavailable json "refund";
  List.iter
    (assert_json_scenario json "claim")
    [
      ("claim-accept", V.Accept, [ "beneficiary" ], 1000);
      ("claim-early-reject", V.Reject, [ "beneficiary" ], 999);
      ("claim-missing-signer", V.Reject, [], 1000);
    ];
  List.iter
    (assert_json_scenario json "refund")
    [
      ("refund-accept", V.Accept, [ "custodian" ], 0);
      ("refund-missing-signer", V.Reject, [], 0);
    ];
  assert_bool "JSON contains escaped source newlines" (contains json_first "\\n");
  assert_bool "JSON has no FC05 label" (not (contains json_first "FC05"));
  assert_bool "JSON has no host verdict bits"
    (not (contains json_first "host-verdict"));
  assert_bool "JSON has no legacy/directive route"
    (not (contains json_first "require-tx-"));
  assert_bool "JSON has no fixture residual substitution"
    (not (contains json_first "fixture-residual"));
  let excerpt_length = min 420 (String.length text_first) in
  Printf.printf "vesting portfolio excerpt: %s\n%!"
    (String.sub text_first 0 excerpt_length);
  let size_text = function None -> "absent" | Some n -> string_of_int n in
  let source_map_text = function
    | V.Source_map_present { byte_count; _ } ->
        "present(" ^ string_of_int byte_count ^ ")"
    | V.Source_map_unavailable reason -> "unavailable(" ^ reason ^ ")"
  in
  Printf.printf
    "claim fingerprint=%s sizes=(uplc=%d,compact=%s,map=%s) refund fingerprint=%s sizes=(uplc=%d,compact=%s,map=%s)\n%!"
    first.V.claim.V.artifact.V.build_fingerprint
    first.V.claim.V.artifact.V.byte_sizes.V.uplc_text_bytes
    (size_text first.V.claim.V.artifact.V.byte_sizes.V.uplc_compact_text_bytes)
    (source_map_text first.V.claim.V.artifact.V.source_map)
    first.V.refund.V.artifact.V.build_fingerprint
    first.V.refund.V.artifact.V.byte_sizes.V.uplc_text_bytes
    (size_text first.V.refund.V.artifact.V.byte_sizes.V.uplc_compact_text_bytes)
    (source_map_text first.V.refund.V.artifact.V.source_map)

let suite =
  "vesting-portfolio"
  >::: [
         "exact parse/lower/format" >:: test_exact_parse_lower_and_format;
         "labels and five-scenario matrix" >:: test_report_labels_and_matrix;
         "shared identities and artifact honesty" >:: test_shared_identity_and_artifact_honesty;
         "deterministic JSON/text and honesty" >:: test_deterministic_json_text_and_honesty;
       ]

let () = run_test_tt_main suite
