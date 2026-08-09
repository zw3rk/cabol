open OUnit2

module V2 = Cabol_pascard.Canonical_v2
module P = Cabol_pascard.Pascore
module Eval = Cabol_backend.Eval_reference
module Arts = Cabol_backend.Backend_artifacts
module Fixture = Cabol_kernel.Sc_fixture
module Envelope = Cabol_pascard.Flagship_envelope

let fc03_source =
  {|program CanonicalThresholdV2;
params Context
type AuthorizerSet = set of PaymentKeyHash max 3;
const Authorizers: AuthorizerSet = set(a1, a2, a3);
begin
  require CountUnique(Context.Tx.Signatories bounded 8 in Authorizers) >= 2;
  accept
end.|}

let fc01_source =
  {|program CanonicalClaimV2;
params Context
begin
  require Context.Tx.SignedBy(ben);
  require Context.Validity.StartsAtOrAfter(1000);
  require Context.Tx.ValuePaidToAtLeast(ben, 40);
  accept
end.|}

let parsed source =
  match V2.parse ~filename:"canonical-v2.pascard" source with
  | Ok value -> value
  | Error error -> assert_failure (Cabol_pascard.Surface_bridge.error_to_string error)

let artifact label outcome =
  assert_bool (label ^ " has no error")
    (not (Cabol_backend.Diagnostic.has_error outcome.Cabol_backend.Compile.diagnostics));
  match outcome.Cabol_backend.Compile.artifacts with
  | Some value -> value
  | None -> assert_failure (label ^ " produced no artifact")

let data ?(outputs = []) signatories =
  Fixture.to_script_context_data ~signatories ~validity_lower:1000
    ~output_addrs:outputs (Fixture.c01_accept_fixture ())

let replace_once ~needle ~replacement source =
  match String.index_opt source needle.[0] with
  | None -> source
  | Some index ->
      let needle_length = String.length needle in
      let rec find index =
        if index + needle_length > String.length source then source
        else if String.sub source index needle_length = needle then
          String.sub source 0 index ^ replacement
          ^ String.sub source (index + needle_length)
              (String.length source - index - needle_length)
        else find (index + 1)
      in
      find index

let test_roundtrip_and_typed_shape _ =
  let value = parsed fc03_source in
  let formatted = V2.pretty value.surface in
  let reparsed = parsed formatted in
  assert_bool "typed v2 semantic identity"
    (P.equal_v2_semantic value.typed reparsed.typed);
  match value.typed.P.body with
  | [ P.V2_require (P.V2_unique_count_at_least p, _); P.V2_accept _ ] ->
      assert_equal 3 (List.length p.P.set_value.P.elements);
      assert_equal 8 p.P.runtime_bound;
      assert_equal 2 p.P.threshold
  | _ -> assert_failure "unexpected FC03 typed shape"

let test_configured_and_runtime_duplicates _ =
  let duplicate =
    replace_once ~needle:"a2, a3" ~replacement:"a1, a2" fc03_source
  in
  let value = parsed duplicate in
  (match value.typed.P.constants with
   | [ set ] -> assert_equal [ "a1"; "a2" ] set.P.elements
   | _ -> assert_failure "missing normalized configured set");
  let arts = artifact "duplicate-config FC03"
      (V2.compile_source ~filename:"duplicate-v2.pascard" duplicate) in
  assert_bool "runtime duplicate does not inflate count"
    (Eval.is_unit_success
       (Eval.evaluate_validator_with_data arts (data [ "a1"; "a1"; "a2" ])));
  assert_bool "one configured member rejects"
    (Eval.is_failure
       (Eval.evaluate_validator_with_data arts (data [ "a1"; "a1" ])))

let test_fc03_bound_and_unauthorized _ =
  let value = parsed fc03_source in
  let public = artifact "FC03" (V2.compile_source
      ~filename:"fc03-v2.pascard" ~output_file:"fc03-v2.uplc" fc03_source) in
  let direct = artifact "FC03 direct"
      (V2.compile_typed ~filename:"fc03-v2.pascard" ~output_file:"fc03-v2.uplc"
         ~source:fc03_source value.typed) in
  assert_equal public.Arts.uplc_program direct.Arts.uplc_program;
  assert_equal public.uplc_text direct.uplc_text;
  assert_equal public.uplc_compact_text direct.uplc_compact_text;
  assert_equal public.source_map_v3 direct.source_map_v3;
  assert_equal public.structural_report direct.structural_report;
  assert_equal public.build_fingerprint direct.build_fingerprint;
  assert_equal public.residual_mode direct.residual_mode;
  let arts = public in
  assert_bool "two unique authorized accept"
    (Eval.is_unit_success
       (Eval.evaluate_validator_with_data arts (data [ "a1"; "a1"; "a3" ])));
  assert_bool "unauthorized members do not count"
    (Eval.is_failure
       (Eval.evaluate_validator_with_data arts (data [ "a1"; "other" ])));
  assert_bool "ninth signer rejects"
    (Eval.is_failure
       (Eval.evaluate_validator_with_data arts
          (data [ "a1"; "a2"; "a3"; "x4"; "x5"; "x6"; "x7"; "x8"; "x9" ])))

let test_fc03_source_map _ =
  let arts = artifact "FC03 map" (V2.compile_source
      ~filename:"maps/canonical_threshold_v2.pascard"
      ~output_file:"maps/canonical_threshold_v2.uplc" fc03_source) in
  match arts.Arts.source_map_v3 with
  | None -> assert_failure "v2 source map missing"
  | Some map ->
      (match Envelope.validate_source_map_v3 map with
       | Error message -> assert_failure ("invalid v2 source map: " ^ message)
       | Ok metrics -> assert_bool "nonempty mapped segments" (metrics.decoded_vlq_segments > 0));
      (match Envelope.mapped_source_map_names map with
       | Error message -> assert_failure ("cannot decode v2 source map: " ^ message)
       | Ok names ->
           assert_bool "stable FC03 map site retained"
             (List.mem "pascard.v2.fc03.membership" names &&
              List.mem "pascard.v2.fc03.threshold" names))

let test_fc01_and_public_direct_parity _ =
  let value = parsed fc01_source in
  let public = artifact "FC01 public"
      (V2.compile_source ~filename:"fc01-v2.pascard" ~output_file:"fc01-v2.uplc" fc01_source) in
  let direct = artifact "FC01 direct"
      (V2.compile_typed ~filename:"fc01-v2.pascard" ~output_file:"fc01-v2.uplc"
         ~source:fc01_source value.typed) in
  assert_equal public.Arts.uplc_program direct.Arts.uplc_program;
  assert_equal public.uplc_text direct.uplc_text;
  assert_equal public.uplc_compact_text direct.uplc_compact_text;
  assert_equal public.source_map_v3 direct.source_map_v3;
  assert_equal public.structural_report direct.structural_report;
  assert_equal public.build_fingerprint direct.build_fingerprint;
  assert_equal public.residual_mode direct.residual_mode;
  assert_bool "FC01 positive differential"
    (Eval.is_unit_success
       (Eval.evaluate_validator_with_data public (data ~outputs:[("ben", 40)] ["ben"])));
  assert_bool "FC01 low paid differential"
    (Eval.is_failure
       (Eval.evaluate_validator_with_data public (data ~outputs:[("ben", 39)] ["ben"])));
  assert_bool "FC01 wrong signer differential"
    (Eval.is_failure
       (Eval.evaluate_validator_with_data public (data ~outputs:[("ben", 40)] ["other"])))

let test_negative_diagnostics _ =
  let bad = replace_once ~needle:"max 3" ~replacement:"max 4" fc03_source in
  match V2.parse ~filename:"negative-v2.pascard" bad with
  | Ok _ -> assert_failure "capacity four admitted"
  | Error error ->
      let text = Cabol_pascard.Surface_bridge.error_to_string error in
      assert_bool "stable P5 code" (String.length text >= 12 && String.sub text 0 12 = "PASC-P5-E007");
      assert_bool "filename retained" (String.contains text 'n')

let () =
  run_test_tt_main
    ("threshold-v2" >:::
     [ "roundtrip and typed shape" >:: test_roundtrip_and_typed_shape;
       "configured and runtime duplicates" >:: test_configured_and_runtime_duplicates;
       "FC03 bound and unauthorized" >:: test_fc03_bound_and_unauthorized;
       "FC03 source map" >:: test_fc03_source_map;
       "FC01 public/direct parity" >:: test_fc01_and_public_direct_parity;
       "negative diagnostics" >:: test_negative_diagnostics ])
