module D3_input = Publication_input_d3_internal

let expect_d3_input_error expected = function
  | Error error -> assert_equal expected (D3_input.error_code error)
  | Ok _ ->
      assert_failure
        ("expected " ^ D3_input.string_of_error_code expected
       ^ ", got success")

let complete_r3 cell_id =
  let receipt, vectors = complete_set cell_id in
  match R3.Complete_set.seal receipt vectors with
  | Ok complete -> receipt, vectors, complete
  | Error error ->
      assert_failure
        ("complete R3 set rejected: "
       ^ R3.string_of_error_code (R3.error_code error))

let r4_facts vectors = Array.map ok_r4_bundle vectors

let ok_d3_input receipt complete facts =
  match D3_input.seal receipt complete facts with
  | Ok value -> value
  | Error error ->
      assert_failure
        ("D3 publication input rejected: "
       ^ D3_input.string_of_error_code (D3_input.error_code error))

let test_d3_input_seals_one_r4_fact_per_vector _ =
  let receipt, vectors, complete = complete_r3 "fc01" in
  let facts = r4_facts vectors in
  let accepted = ok_d3_input receipt complete facts in
  assert_bool "R2 artifact receipt is retained"
    (Sha256_hex.equal
       (R2.Accepted.group_sha256 receipt)
       (R2.Accepted.group_sha256
          (D3_input.Accepted.artifact_receipt accepted)));
  assert_bool "R3 complete-set receipt is retained"
    (Sha256_hex.equal
       (R3.Complete_set.sha256 complete)
       (R3.Complete_set.sha256
          (D3_input.Accepted.retained_vectors accepted)));
  let sealed_facts = D3_input.Accepted.r4_facts accepted in
  assert_equal 11 (Array.length sealed_facts);
  let sealed_ids () =
    D3_input.Accepted.r4_facts accepted
    |> Array.map (fun fact ->
           R3.Vector_id.to_string
             (R3.Vector.id (R4.Accepted.vector fact)))
    |> Array.to_list
  in
  let expected_ids = sealed_ids () in
  let expected_root = D3_input.Accepted.fact_root accepted in
  facts.(0) <- facts.(1);
  assert_equal expected_ids (sealed_ids ());
  sealed_facts.(0) <- sealed_facts.(1);
  assert_equal expected_ids (sealed_ids ());
  assert_bool "array mutation cannot change the sealed fact root"
    (Sha256_hex.equal
       expected_root
       (D3_input.Accepted.fact_root accepted))

let test_d3_input_order_is_canonical _ =
  let receipt, vectors, complete = complete_r3 "fc03" in
  let facts = r4_facts vectors in
  let reversed = Array.init (Array.length facts) (fun i ->
      facts.(Array.length facts - i - 1))
  in
  let first = ok_d3_input receipt complete facts in
  let second = ok_d3_input receipt complete reversed in
  assert_bool "caller order cannot change the fact root"
    (Sha256_hex.equal
       (D3_input.Accepted.fact_root first)
       (D3_input.Accepted.fact_root second));
  let ids accepted =
    D3_input.Accepted.r4_facts accepted
    |> Array.map (fun fact ->
           R3.Vector_id.to_string
             (R3.Vector.id (R4.Accepted.vector fact)))
    |> Array.to_list
  in
  assert_equal (ids first) (ids second)

let test_d3_input_rejects_missing_duplicate_and_extra_facts _ =
  let receipt, vectors, complete = complete_r3 "fc01" in
  let facts = r4_facts vectors in
  expect_d3_input_error D3_input.Missing_r4_fact
    (D3_input.seal receipt complete
       (Array.sub facts 0 (Array.length facts - 1)));
  let duplicate = Array.copy facts in
  duplicate.(Array.length duplicate - 1) <- duplicate.(0);
  expect_d3_input_error D3_input.Duplicate_r4_fact
    (D3_input.seal receipt complete duplicate);
  let unexpected =
    ok_vector ~expected:R3.Reject ~actual:R3.Actual_reject receipt
      "borrowed-negative"
    |> ok_r4_bundle
  in
  let extra = Array.copy facts in
  extra.(0) <- unexpected;
  expect_d3_input_error D3_input.Unexpected_r4_fact
    (D3_input.seal receipt complete extra)

let test_d3_input_rejects_cross_generation_fact _ =
  let receipt, vectors, complete = complete_r3 "fc01" in
  let facts = r4_facts vectors in
  let other_receipt = accepted_r2 (generation "other-d3-generation") in
  let id = R3.Vector_id.to_string (R3.Vector.id vectors.(0)) in
  let borrowed =
    ok_vector ~expected:(R3.Vector.expected vectors.(0))
      ~actual:(R3.Vector.actual vectors.(0)) other_receipt id
    |> ok_r4_bundle
  in
  let changed = Array.copy facts in
  changed.(0) <- borrowed;
  expect_d3_input_error D3_input.Generation_mismatch
    (D3_input.seal receipt complete changed)

let test_d3_input_rejects_same_generation_cross_receipt_fact _ =
  let receipt, vectors, complete = complete_r3 "fc01" in
  let facts = r4_facts vectors in
  let same_generation = R2.Accepted.generation receipt in
  let port_spec =
    Family_production_registry_internal.specs
    |> List.find (fun (spec : Family_production_registry_internal.spec) ->
           spec.language_id = "pascard" && spec.cell = "fc01"
           && spec.variant = "port")
  in
  let other_receipt =
    accepted_for_spec port_spec same_generation
  in
  let id = R3.Vector_id.to_string (R3.Vector.id vectors.(0)) in
  let borrowed =
    ok_vector ~expected:(R3.Vector.expected vectors.(0))
      ~actual:(R3.Vector.actual vectors.(0)) other_receipt id
    |> ok_r4_bundle
  in
  let changed = Array.copy facts in
  changed.(0) <- borrowed;
  expect_d3_input_error D3_input.Receipt_mismatch
    (D3_input.seal receipt complete changed)

let test_d3_input_rejects_same_id_vector_substitution _ =
  let receipt, vectors, complete = complete_r3 "fc01" in
  let facts = r4_facts vectors in
  let generation = R2.Accepted.generation receipt in
  let original = vectors.(0) in
  let id = R3.Vector_id.to_string (R3.Vector.id original) in
  let input = ok_exact generation id R3.Retained_input "changed input" in
  let context = ok_exact generation id R3.Script_context ("context:" ^ id) in
  let tool = ok_tool generation id in
  let identity = Route_authority.identity (R2.Accepted.authority receipt) in
  let substituted =
    match
      R3.Vector.seal receipt ~id:(vector_id id)
        ~purpose:(Identity.purpose identity)
        ~route_profile_id:(Identity.route_profile_id identity)
        ~input ~context ~expected:(R3.Vector.expected original)
        ~actual:(R3.Vector.actual original) ~tool
    with
    | Ok vector -> ok_r4_bundle vector
    | Error error ->
        assert_failure
          ("substituted vector rejected before D3: "
         ^ R3.string_of_error_code (R3.error_code error))
  in
  let changed = Array.copy facts in
  changed.(0) <- substituted;
  expect_d3_input_error D3_input.Vector_receipt_mismatch
    (D3_input.seal receipt complete changed)

let test_d3_input_rejects_cross_receipt_complete_set _ =
  let _, _, complete = complete_r3 "fc01" in
  let other = accepted_r2 (generation "different-receipt") in
  expect_d3_input_error D3_input.Receipt_mismatch
    (D3_input.seal other complete [||])

let test_d3_input_root_binds_r4_facts _ =
  let receipt, vectors, complete = complete_r3 "fc01" in
  let facts = r4_facts vectors in
  let baseline = ok_d3_input receipt complete facts in
  let changed = Array.copy facts in
  changed.(0) <-
    ok_r4_bundle
      ~cost:(ok_r4_cost ~cpu:(Some "123457") vectors.(0) ())
      vectors.(0);
  let changed = ok_d3_input receipt complete changed in
  assert_bool "an R4 observation changes the publication fact root"
    (not
       (Sha256_hex.equal
          (D3_input.Accepted.fact_root baseline)
          (D3_input.Accepted.fact_root changed)))

let test_d3_input_v1_fact_root_golden _ =
  let receipt, vectors, complete = complete_r3 "fc01" in
  let accepted = ok_d3_input receipt complete (r4_facts vectors) in
  assert_equal ~printer:Fun.id
    "7c7c71fe8d37193f639aecf4fbf4efd29a72a18483048fb72f6d4c4c0e3599e0"
    (Sha256_hex.to_string (D3_input.Accepted.fact_root accepted))

let test_stable_d3_input_error_codes _ =
  [ D3_input.Receipt_mismatch, "receipt-mismatch";
    D3_input.Generation_mismatch, "generation-mismatch";
    D3_input.Missing_r4_fact, "missing-r4-fact";
    D3_input.Duplicate_r4_fact, "duplicate-r4-fact";
    D3_input.Unexpected_r4_fact, "unexpected-r4-fact";
    D3_input.Vector_receipt_mismatch, "vector-receipt-mismatch" ]
  |> List.iter (fun (code, expected) ->
         assert_equal expected (D3_input.string_of_error_code code))

let test_d3_input =
  "receipt_d3_input" >::: [
    "complete cardinality" >:: test_d3_input_seals_one_r4_fact_per_vector;
    "canonical order" >:: test_d3_input_order_is_canonical;
    "missing duplicate extra"
    >:: test_d3_input_rejects_missing_duplicate_and_extra_facts;
    "cross generation" >:: test_d3_input_rejects_cross_generation_fact;
    "same generation cross receipt"
    >:: test_d3_input_rejects_same_generation_cross_receipt_fact;
    "same ID substitution"
    >:: test_d3_input_rejects_same_id_vector_substitution;
    "cross receipt" >:: test_d3_input_rejects_cross_receipt_complete_set;
    "fact root" >:: test_d3_input_root_binds_r4_facts;
    "v1 fact-root golden" >:: test_d3_input_v1_fact_root_golden;
    "stable codes" >:: test_stable_d3_input_error_codes;
  ]
