module R4 = Cost_serialization_r4_internal

let r4_natural value = Option.get (R4.Natural.of_string value)
let r4_era value = Option.get (R4.Ledger_era.of_string value)
let r4_reason value = Option.get (R4.Reason.of_string value)

let r4_vector ?(generation_text = "r4-generation")
    ?(id = "mature-claim-accept") ?expected ?actual () =
  let generation = generation generation_text in
  let receipt = accepted_r2 generation in
  ok_vector ?expected ?actual receipt id

let r4_tool ?(state = R4.Available) ?(version = Some "2.0.0") vector =
  R4.Tool.capture vector ~name:(tool_name "pluc")
    ~version:(Option.map tool_version version) ~state

let ok_r4_tool ?state ?version vector =
  match r4_tool ?state ?version vector with
  | Ok value -> value
  | Error error ->
      assert_failure
        ("R4 tool rejected: "
        ^ R4.string_of_error_code (R4.error_code error))

let r4_cost ?(state = R4.Measured) ?(cpu = Some "123456")
    ?(memory = Some "789") ?(ledger_era = Some "conway")
    ?(cost_model = Some "r4-cost-model") ?(reason = None) ?tool vector () =
  let tool = Option.value tool ~default:(ok_r4_tool vector) in
  R4.Cost.capture vector ~state
    ~cpu:(Option.map r4_natural cpu)
    ~memory:(Option.map r4_natural memory)
    ~ledger_era:(Option.map r4_era ledger_era)
    ~cost_model_sha256:
      (Option.map
         (fun value ->
           Option.get
             (Sha256_hex.of_string (Cabol_common.Sha256.hex_string value)))
         cost_model)
    ~reason:(Option.map r4_reason reason)
    ~tool

let ok_r4_cost ?state ?cpu ?memory ?ledger_era ?cost_model ?reason ?tool
    vector () =
  match
    r4_cost ?state ?cpu ?memory ?ledger_era ?cost_model ?reason ?tool vector ()
  with
  | Ok value -> value
  | Error error ->
      assert_failure
        ("R4 cost rejected: "
        ^ R4.string_of_error_code (R4.error_code error))

let r4_serialization ?(state = R4.Observed) ?text ?length ?digest
    ?(reason = None) ?tool vector role =
  let tool = Option.value tool ~default:(ok_r4_tool vector) in
  let default_text =
    match role with
    | R4.Raw_flat -> "raw-flat"
    | R4.Validated_flat -> "validated-flat"
    | R4.Double_cbor -> "double-cbor"
  in
  let text = Option.value text ~default:default_text in
  let bytes = Bytes.of_string text in
  let length =
    Option.value length ~default:(Bytes.length bytes)
  in
  let digest =
    Option.value digest
      ~default:
        (Option.get
           (Sha256_hex.of_string (Cabol_common.Sha256.hex_bytes bytes)))
  in
  R4.Serialization.capture vector ~role ~state
    ~bytes:(if state = R4.Observed then Some bytes else None)
    ~declared_length:(if state = R4.Observed then Some length else None)
    ~declared_sha256:(if state = R4.Observed then Some digest else None)
    ~reason:(Option.map r4_reason reason)
    ~tool

let ok_r4_serialization ?state ?text ?length ?digest ?reason ?tool vector role =
  match
    r4_serialization ?state ?text ?length ?digest ?reason ?tool vector role
  with
  | Ok value -> value
  | Error error ->
      assert_failure
        ("R4 serialization rejected: "
        ^ R4.string_of_error_code (R4.error_code error))

let r4_bundle ?cost ?raw_flat ?validated_flat ?double_cbor vector =
  let cost = Option.value cost ~default:(ok_r4_cost vector ()) in
  let raw_flat =
    Option.value raw_flat
      ~default:(ok_r4_serialization vector R4.Raw_flat)
  in
  let validated_flat =
    Option.value validated_flat
      ~default:(ok_r4_serialization vector R4.Validated_flat)
  in
  let double_cbor =
    Option.value double_cbor
      ~default:(ok_r4_serialization vector R4.Double_cbor)
  in
  R4.Accepted.seal vector ~cost ~raw_flat ~validated_flat ~double_cbor

let ok_r4_bundle ?cost ?raw_flat ?validated_flat ?double_cbor vector =
  match r4_bundle ?cost ?raw_flat ?validated_flat ?double_cbor vector with
  | Ok value -> value
  | Error error ->
      assert_failure
        ("R4 bundle rejected: "
        ^ R4.string_of_error_code (R4.error_code error))

let expect_r4_error expected = function
  | Error error -> assert_equal expected (R4.error_code error)
  | Ok _ ->
      assert_failure
        ("expected " ^ R4.string_of_error_code expected ^ ", got success")

let unavailable_serialization vector role tool =
  ok_r4_serialization ~state:R4.Serialization_unavailable
    ~reason:(Some "serializer did not produce this representation") ~tool
    vector role

let test_r4_exact_measured_bundle _ =
  let vector = r4_vector () in
  let receipt = ok_r4_bundle vector in
  assert_bool "R4 retains exact accepted R3 vector"
    (Sha256_hex.equal (R3.Vector.sha256 vector)
       (R3.Vector.sha256 (R4.Accepted.vector receipt)));
  let cost = R4.Accepted.cost receipt in
  assert_equal R4.Measured (R4.Cost.state cost);
  assert_equal (Some "123456")
    (Option.map R4.Natural.to_string (R4.Cost.cpu cost));
  assert_equal (Some "789")
    (Option.map R4.Natural.to_string (R4.Cost.memory cost));
  assert_equal (Some "conway")
    (Option.map R4.Ledger_era.to_string (R4.Cost.ledger_era cost));
  assert_equal None (R4.Cost.reason cost);
  assert_equal R4.Raw_flat
    (R4.Serialization.role (R4.Accepted.raw_flat receipt));
  assert_equal R4.Validated_flat
    (R4.Serialization.role (R4.Accepted.validated_flat receipt));
  assert_equal R4.Double_cbor
    (R4.Serialization.role (R4.Accepted.double_cbor receipt));
  let raw = R4.Accepted.raw_flat receipt in
  assert_equal (Some "raw-flat")
    (Option.map Bytes.to_string (R4.Serialization.bytes raw));
  let copied = Option.get (R4.Serialization.bytes raw) in
  Bytes.set copied 0 'X';
  assert_equal (Some "raw-flat")
    (Option.map Bytes.to_string (R4.Serialization.bytes raw));
  assert_equal R4.Available
    (R4.Tool.state (R4.Cost.tool cost))

let test_r4_honest_unavailable_states _ =
  let vector = r4_vector () in
  let available = ok_r4_tool vector in
  let unsupported = ok_r4_tool ~state:R4.Unsupported vector in
  let unavailable =
    ok_r4_tool ~state:R4.Tool_unavailable ~version:None vector
  in
  let uncosted =
    ok_r4_cost ~state:R4.Uncosted ~cpu:None ~memory:None ~ledger_era:None
      ~cost_model:None ~reason:(Some "rejecting vector has no cost report")
      ~tool:available vector ()
  in
  let receipt =
    ok_r4_bundle ~cost:uncosted
      ~raw_flat:(unavailable_serialization vector R4.Raw_flat available)
      ~validated_flat:
        (unavailable_serialization vector R4.Validated_flat unsupported)
      ~double_cbor:
        (unavailable_serialization vector R4.Double_cbor unavailable)
      vector
  in
  assert_equal R4.Uncosted (R4.Cost.state (R4.Accepted.cost receipt));
  assert_equal R4.Serialization_unavailable
    (R4.Serialization.state (R4.Accepted.raw_flat receipt));
  assert_equal
    (Some "serializer did not produce this representation")
    (Option.map R4.Reason.to_string
       (R4.Serialization.reason (R4.Accepted.raw_flat receipt)));
  let no_cost =
    ok_r4_cost ~state:R4.Cost_unavailable ~cpu:None ~memory:None
      ~ledger_era:None ~cost_model:None
      ~reason:(Some "cost tool is unavailable") ~tool:unavailable vector ()
  in
  assert_equal R4.Cost_unavailable (R4.Cost.state no_cost)

let test_r4_cost_state_is_fail_closed _ =
  let vector = r4_vector () in
  expect_r4_error R4.Cost_state_mismatch
    (r4_cost ~cpu:None vector ());
  expect_r4_error R4.Cost_state_mismatch
    (r4_cost ~ledger_era:None vector ());
  expect_r4_error R4.Cost_state_mismatch
    (r4_cost ~state:R4.Uncosted ~ledger_era:None ~cost_model:None vector ());
  let unsupported = ok_r4_tool ~state:R4.Unsupported vector in
  expect_r4_error R4.Cost_state_mismatch
    (r4_cost ~tool:unsupported vector ());
  let available = ok_r4_tool vector in
  expect_r4_error R4.Cost_state_mismatch
    (r4_cost ~state:R4.Cost_unavailable ~cpu:None ~memory:None
       ~ledger_era:None ~cost_model:None
       ~reason:(Some "cost tool unavailable") ~tool:available vector ())

let test_r4_exact_serialization_rejects_forgery _ =
  let vector = r4_vector () in
  expect_r4_error R4.Empty_bytes
    (r4_serialization ~text:"" vector R4.Raw_flat);
  expect_r4_error R4.Length_mismatch
    (r4_serialization ~length:99 vector R4.Raw_flat);
  expect_r4_error R4.Digest_mismatch
    (r4_serialization ~digest:zero_digest vector R4.Validated_flat);
  let tool = ok_r4_tool vector in
  expect_r4_error R4.Serialization_state_mismatch
    (R4.Serialization.capture vector ~role:R4.Double_cbor
       ~state:R4.Serialization_unavailable
       ~bytes:(Some (Bytes.of_string "invented")) ~declared_length:None
       ~declared_sha256:None
       ~reason:(Some (r4_reason "serializer unavailable")) ~tool)

let test_r4_missing_or_misplaced_reasons_fail_closed _ =
  let vector = r4_vector () in
  let available = ok_r4_tool vector in
  let unavailable =
    ok_r4_tool ~state:R4.Tool_unavailable ~version:None vector
  in
  expect_r4_error R4.Cost_state_mismatch
    (r4_cost ~state:R4.Uncosted ~cpu:None ~memory:None ~ledger_era:None
       ~cost_model:None ~reason:None ~tool:available vector ());
  expect_r4_error R4.Cost_state_mismatch
    (r4_cost ~state:R4.Cost_unavailable ~cpu:None ~memory:None
       ~ledger_era:None ~cost_model:None ~reason:None ~tool:unavailable vector ());
  [ R4.Raw_flat; R4.Validated_flat; R4.Double_cbor ]
  |> List.iter (fun role ->
         expect_r4_error R4.Serialization_state_mismatch
           (r4_serialization ~state:R4.Serialization_unavailable ~reason:None
              ~tool:available vector role));
  expect_r4_error R4.Serialization_state_mismatch
    (r4_serialization ~reason:(Some "observed facts need no excuse") vector
       R4.Raw_flat);
  assert_equal None (R4.Reason.of_string "")

let test_r4_reasons_are_bound_in_receipt_identity _ =
  let vector = r4_vector () in
  let cost reason =
    ok_r4_cost ~state:R4.Uncosted ~cpu:None ~memory:None ~ledger_era:None
      ~cost_model:None ~reason:(Some reason) vector ()
  in
  let first = ok_r4_bundle ~cost:(cost "semantic rejection") vector in
  let second = ok_r4_bundle ~cost:(cost "cost output omitted") vector in
  assert_bool "Uncosted reason must change receipt identity"
    (not
       (Sha256_hex.equal
          (R4.Accepted.sha256 first)
          (R4.Accepted.sha256 second)));
  let unavailable_cost_tool =
    ok_r4_tool ~state:R4.Tool_unavailable ~version:None vector
  in
  let unavailable_cost reason =
    ok_r4_cost ~state:R4.Cost_unavailable ~cpu:None ~memory:None
      ~ledger_era:None ~cost_model:None ~reason:(Some reason)
      ~tool:unavailable_cost_tool vector ()
  in
  let first =
    ok_r4_bundle ~cost:(unavailable_cost "cost tool unavailable") vector
  in
  let second =
    ok_r4_bundle ~cost:(unavailable_cost "cost route unsupported") vector
  in
  assert_bool "cost-unavailable reason must change receipt identity"
    (not
       (Sha256_hex.equal
          (R4.Accepted.sha256 first)
          (R4.Accepted.sha256 second)));
  [ R4.Raw_flat; R4.Validated_flat; R4.Double_cbor ]
  |> List.iter (fun role ->
         let unavailable reason =
           ok_r4_serialization ~state:R4.Serialization_unavailable
             ~reason:(Some reason) vector role
         in
         let bundle value =
           match role with
           | R4.Raw_flat -> ok_r4_bundle ~raw_flat:value vector
           | R4.Validated_flat ->
               ok_r4_bundle ~validated_flat:value vector
           | R4.Double_cbor -> ok_r4_bundle ~double_cbor:value vector
         in
         let first = bundle (unavailable "representation unavailable") in
         let second = bundle (unavailable "representation not emitted") in
         assert_bool
           "each serialization-unavailable reason must change receipt identity"
           (not
              (Sha256_hex.equal
                 (R4.Accepted.sha256 first)
                 (R4.Accepted.sha256 second))))

let test_r4_observed_requires_available_tool _ =
  let vector = r4_vector () in
  let unsupported = ok_r4_tool ~state:R4.Unsupported vector in
  expect_r4_error R4.Tool_state_mismatch
    (r4_serialization ~tool:unsupported vector R4.Raw_flat);
  expect_r4_error R4.Tool_state_mismatch
    (r4_tool ~state:R4.Tool_unavailable vector);
  expect_r4_error R4.Tool_state_mismatch
    (r4_tool ~state:R4.Available ~version:None vector)

let test_r4_serialization_roles_cannot_be_conflated _ =
  let vector = r4_vector () in
  let raw = ok_r4_serialization vector R4.Raw_flat in
  let validated = ok_r4_serialization vector R4.Validated_flat in
  let double_cbor = ok_r4_serialization vector R4.Double_cbor in
  expect_r4_error R4.Serialization_role_mismatch
    (r4_bundle ~raw_flat:validated ~validated_flat:raw ~double_cbor vector)

let test_r4_cross_vector_and_generation_substitution _ =
  let vector_a = r4_vector ~id:"vector-a" () in
  let vector_b = r4_vector ~id:"vector-b" () in
  expect_r4_error R4.Cross_vector_substitution
    (r4_bundle ~cost:(ok_r4_cost vector_b ()) vector_a);
  let other_generation =
    r4_vector ~generation_text:"other-generation" ~id:"vector-a" ()
  in
  expect_r4_error R4.Generation_mismatch
    (r4_bundle
       ~raw_flat:(ok_r4_serialization other_generation R4.Raw_flat)
       vector_a)

let test_r4_same_generation_receipt_substitution _ =
  let accepted = r4_vector () in
  let rejected =
    r4_vector ~expected:R3.Reject ~actual:R3.Actual_reject ()
  in
  expect_r4_error R4.Receipt_mismatch
    (r4_bundle
       ~validated_flat:(ok_r4_serialization rejected R4.Validated_flat)
       accepted)

let test_r4_natural_is_exact_and_canonical _ =
  assert_equal (Some "0")
    (Option.map R4.Natural.to_string (R4.Natural.of_string "0"));
  assert_equal (Some "184467440737095516160000")
    (Option.map R4.Natural.to_string
       (R4.Natural.of_string "184467440737095516160000"));
  [ ""; "-1"; "+1"; "01"; "1.0"; " 1"; "1 " ]
  |> List.iter (fun value ->
         assert_equal None (R4.Natural.of_string value))

let test_r4_receipt_digest_binds_every_observation _ =
  let vector = r4_vector () in
  let baseline = ok_r4_bundle vector in
  let changed_cost =
    ok_r4_bundle ~cost:(ok_r4_cost ~cpu:(Some "123457") vector ()) vector
  in
  let changed_raw =
    ok_r4_bundle
      ~raw_flat:
        (ok_r4_serialization ~text:"raw-flat-changed" vector R4.Raw_flat)
      vector
  in
  let changed_tool = ok_r4_tool ~version:(Some "2.0.1") vector in
  let changed_provenance =
    ok_r4_bundle
      ~double_cbor:
        (ok_r4_serialization ~tool:changed_tool vector R4.Double_cbor)
      vector
  in
  [ changed_cost; changed_raw; changed_provenance ]
  |> List.iter (fun changed ->
         assert_bool "R4 digest must change with a bound observation"
           (not
              (Sha256_hex.equal
                 (R4.Accepted.sha256 baseline)
                 (R4.Accepted.sha256 changed))))

let test_stable_r4_error_codes _ =
  [ R4.Empty_bytes, "empty-bytes";
    R4.Length_mismatch, "length-mismatch";
    R4.Digest_mismatch, "digest-mismatch";
    R4.Serialization_role_mismatch, "serialization-role-mismatch";
    R4.Cross_vector_substitution, "cross-vector-substitution";
    R4.Generation_mismatch, "generation-mismatch";
    R4.Tool_state_mismatch, "tool-state-mismatch";
    R4.Cost_state_mismatch, "cost-state-mismatch";
    R4.Serialization_state_mismatch, "serialization-state-mismatch";
    R4.Receipt_mismatch, "receipt-mismatch" ]
  |> List.iter (fun (code, expected) ->
         assert_equal expected (R4.string_of_error_code code))

let test_receipt_r4 =
  "receipt_r4" >::: [
    "exact measured bundle" >:: test_r4_exact_measured_bundle;
    "honest unavailable states" >:: test_r4_honest_unavailable_states;
    "cost state" >:: test_r4_cost_state_is_fail_closed;
    "serialization integrity" >:: test_r4_exact_serialization_rejects_forgery;
    "required reasons" >:: test_r4_missing_or_misplaced_reasons_fail_closed;
    "reason identity" >:: test_r4_reasons_are_bound_in_receipt_identity;
    "tool provenance" >:: test_r4_observed_requires_available_tool;
    "serialization roles" >:: test_r4_serialization_roles_cannot_be_conflated;
    "cross vector and generation"
    >:: test_r4_cross_vector_and_generation_substitution;
    "same generation receipt" >:: test_r4_same_generation_receipt_substitution;
    "exact natural" >:: test_r4_natural_is_exact_and_canonical;
    "receipt identity" >:: test_r4_receipt_digest_binds_every_observation;
    "stable error codes" >:: test_stable_r4_error_codes;
  ]
