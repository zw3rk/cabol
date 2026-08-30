module R5 = Reproducibility_r5_internal

let reproducible_pair cell_id =
  let generation_a = generation ("r5-run-a-" ^ cell_id) in
  let generation_b = generation ("r5-run-b-" ^ cell_id) in
  let receipt_a = accepted_r2 ~cell_id generation_a in
  let receipt_b = accepted_r2 ~cell_id generation_b in
  let vectors_a =
    expected_vectors cell_id
    |> List.map (fun (id, expected) ->
           let actual =
             match expected with
             | R3.Accept -> R3.Actual_accept
             | R3.Reject -> R3.Actual_reject
           in
           ok_vector ~expected ~actual receipt_a id)
    |> Array.of_list
  in
  let vectors_b =
    expected_vectors cell_id
    |> List.map (fun (id, expected) ->
           let actual =
             match expected with
             | R3.Accept -> R3.Actual_accept
             | R3.Reject -> R3.Actual_reject
           in
           ok_vector ~expected ~actual receipt_b id)
    |> Array.of_list
  in
  let complete_a =
    match R3.Complete_set.seal receipt_a vectors_a with
    | Ok value -> value
    | Error error ->
        assert_failure
          ("R5 complete set A rejected: "
          ^ R3.string_of_error_code (R3.error_code error))
  in
  let complete_b =
    match R3.Complete_set.seal receipt_b vectors_b with
    | Ok value -> value
    | Error error ->
        assert_failure
          ("R5 complete set B rejected: "
          ^ R3.string_of_error_code (R3.error_code error))
  in
  let d3_a = ok_d3_input receipt_a complete_a (r4_facts vectors_a) in
  let d3_b = ok_d3_input receipt_b complete_b (r4_facts vectors_b) in
  receipt_a, receipt_b, d3_a, d3_b

let ok_r5 first second =
  match R5.seal first second with
  | Ok value -> value
  | Error error ->
      assert_failure
        ("R5 rejected: "
        ^ R5.string_of_error_code (R5.error_code error))

let expect_r5_error expected first second =
  match R5.seal first second with
  | Error error -> assert_equal expected (R5.error_code error)
  | Ok _ ->
      assert_failure
        ("expected " ^ R5.string_of_error_code expected ^ ", got success")

let test_r5_accepts_independent_same_route_runs _ =
  let _, _, d3_a, d3_b = reproducible_pair "fc01" in
  let accepted = ok_r5 d3_a d3_b in
  assert_bool "first publication input is retained"
    (Sha256_hex.equal
       (D3_input.Accepted.fact_root d3_a)
       (D3_input.Accepted.fact_root (R5.Reproducible.first accepted)));
  assert_bool "second publication input is retained"
    (Sha256_hex.equal
       (D3_input.Accepted.fact_root d3_b)
       (D3_input.Accepted.fact_root (R5.Reproducible.second accepted)));
  assert_bool "reproducibility digest is non-zero"
    (Sha256_hex.to_string (R5.Reproducible.sha256 accepted)
     <> String.make 64 '0')

let test_r5_rejects_same_generation _ =
  let receipt, vectors, complete = complete_r3 "fc01" in
  let facts = r4_facts vectors in
  let d3 = ok_d3_input receipt complete facts in
  expect_r5_error R5.Generation_not_distinct d3 d3

let test_r5_rejects_artifact_mismatch _ =
  let generation_a = generation "r5-artifact-a" in
  let generation_b = generation "r5-artifact-b" in
  let receipt_a = accepted_r2 generation_a in
  let receipt_b =
    match R2.accept_authority (R2.Accepted.authority receipt_a)
            (ok_candidate ~source_path:"examples/family/other.pascard"
               generation_b)
    with
    | Ok value -> value
    | Error _ -> assert_failure "changed R2"
  in
  let vectors_a =
    expected_vectors "fc01"
    |> List.map (fun (id, expected) ->
           let actual =
             match expected with
             | R3.Accept -> R3.Actual_accept
             | R3.Reject -> R3.Actual_reject
           in
           ok_vector ~expected ~actual receipt_a id)
    |> Array.of_list
  in
  let vectors_b =
    expected_vectors "fc01"
    |> List.map (fun (id, expected) ->
           let actual =
             match expected with
             | R3.Accept -> R3.Actual_accept
             | R3.Reject -> R3.Actual_reject
           in
           ok_vector ~expected ~actual receipt_b id)
    |> Array.of_list
  in
  let complete_a =
    match R3.Complete_set.seal receipt_a vectors_a with
    | Ok value -> value
    | Error error ->
        assert_failure
          ("complete A: "
          ^ R3.string_of_error_code (R3.error_code error))
  in
  let complete_b =
    match R3.Complete_set.seal receipt_b vectors_b with
    | Ok value -> value
    | Error _ -> assert_failure "complete B"
  in
  let d3_a = ok_d3_input receipt_a complete_a (r4_facts vectors_a) in
  let d3_b = ok_d3_input receipt_b complete_b (r4_facts vectors_b) in
  expect_r5_error R5.Artifact_mismatch d3_a d3_b

let test_r5_rejects_r4_fact_mismatch _ =
  let _, _, d3_a, d3_b = reproducible_pair "fc01" in
  let facts_b = D3_input.Accepted.r4_facts d3_b in
  let changed = Array.copy facts_b in
  changed.(0) <-
    ok_r4_bundle
      ~cost:(ok_r4_cost ~cpu:(Some "999999") (R4.Accepted.vector facts_b.(0)) ())
      (R4.Accepted.vector facts_b.(0));
  let receipt_b = D3_input.Accepted.artifact_receipt d3_b in
  let complete_b = D3_input.Accepted.retained_vectors d3_b in
  let d3_b' = ok_d3_input receipt_b complete_b changed in
  expect_r5_error R5.R4_fact_mismatch d3_a d3_b'

let test_r5_v1_reproducibility_root_golden _ =
  let _, _, d3_a, d3_b = reproducible_pair "fc01" in
  let accepted = ok_r5 d3_a d3_b in
  assert_equal ~printer:Fun.id
    "cb6e20fe8fa18a573fecef010aef7843ae7a8902f3c41337e7089d77c50dac0b"
    (Sha256_hex.to_string (R5.Reproducible.sha256 accepted))

let test_stable_r5_error_codes _ =
  [ R5.Route_mismatch, "route-mismatch";
    R5.Generation_not_distinct, "generation-not-distinct";
    R5.Vector_cardinality_mismatch, "vector-cardinality-mismatch";
    R5.Vector_id_mismatch, "vector-id-mismatch";
    R5.Artifact_mismatch, "artifact-mismatch";
    R5.Vector_semantics_mismatch, "vector-semantics-mismatch";
    R5.R4_fact_mismatch, "r4-fact-mismatch" ]
  |> List.iter (fun (code, expected) ->
         assert_equal expected (R5.string_of_error_code code))

let test_r5 =
  "receipt_r5" >::: [
    "independent same-route runs" >:: test_r5_accepts_independent_same_route_runs;
    "same generation" >:: test_r5_rejects_same_generation;
    "artifact mismatch" >:: test_r5_rejects_artifact_mismatch;
    "r4 mismatch" >:: test_r5_rejects_r4_fact_mismatch;
    "v1 reproducibility golden" >:: test_r5_v1_reproducibility_root_golden;
    "stable codes" >:: test_stable_r5_error_codes;
  ]
