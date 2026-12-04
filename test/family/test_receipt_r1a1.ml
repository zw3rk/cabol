open OUnit2

module F = Cabol_family_evidence
module P = F.Route_profile_d1
module S = Cabol_family_evidence_r1a1_testable

let test_public_production_authority _ =
  assert_equal 40 (F.Route_authority.count ());
  assert_equal None
    (F.Route_authority.lookup
       (Option.get (F.Route_profile_id.of_string "pascard.provisional.syntax-only")));
  assert_bool "exact production route is enrolled"
    (F.Route_authority.lookup
       (Option.get
          (F.Route_profile_id.of_string
             "pascard.fc00.always-accept.compile"))
     <> None)

let test_public_api_is_typed _ =
  let _ : P.case_class = P.Positive in
  let _ : P.artifact_kind = P.Uplc in
  let _ : P.input_role = P.Case_source in
  let _ : P.output_role = P.Artifact_output P.Uplc in
  let _ : P.direction = P.Input P.Case_source in
  let _ : P.path_policy = P.Case_source_path in
  let _ : P.capability = P.Compile in
  let _ : P.publication = P.No_publication in
  let _ : P.exit_disposition = P.Success in
  ignore P.Slot_id.equal;
  ignore P.Slot_id.of_string;
  ignore P.Source_suffix.equal;
  ignore P.Exit_policy.classify;
  ignore P.Slot.id;
  ignore P.Template.tokens;
  ignore P.Binding.case_source;
  ignore P.Invocation.argv

let suite =
  "receipt_r1a1" >::: [
    "public production authority" >:: test_public_production_authority;
    "public typed API" >:: test_public_api_is_typed;
    "internal route-profile seam" >:: S.test_route_profile_r1a1;
  ]

let () = run_test_tt_main suite
