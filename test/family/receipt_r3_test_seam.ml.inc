module R3 = Retained_vector_r3_internal

let vector_id value = Option.get (R3.Vector_id.of_string value)
let tool_name value = Option.get (R3.Tool_name.of_string value)
let tool_version value = Option.get (R3.Tool_version.of_string value)
let parse_purpose value = Option.get (Purpose.of_string value)
let parse_route_id value = Option.get (Route_profile_id.of_string value)

let accepted_r2 ?(cell_id = "fc01") ?(purpose = "spending")
    ?(route_id = "pascard.fc01.claim.compile") ?language_id
    ?language_version ?suffix ?operation ?specialization_id generation =
  let authority =
    authority
      (r2_profile ~cell_id ~purpose ~route_id ?language_id ?language_version
         ?suffix ?operation ?specialization_id ())
  in
  match R2.accept_authority authority (ok_candidate generation) with
  | Ok value -> value
  | Error error ->
      assert_failure
        ("R2 prerequisite rejected: "
        ^ R2.string_of_error_code (R2.error_code error))

let exact ?length ?digest generation id role text =
  let bytes = Bytes.of_string text in
  let length = Option.value length ~default:(Bytes.length bytes) in
  let digest =
    Option.value digest
      ~default:
        (Option.get
           (Sha256_hex.of_string (Cabol_common.Sha256.hex_bytes bytes)))
  in
  R3.Exact_bytes.capture ~generation ~vector_id:(vector_id id) ~role ~bytes
    ~declared_length:length ~declared_sha256:digest

let ok_exact generation id role text =
  match exact generation id role text with
  | Ok value -> value
  | Error error ->
      assert_failure
        ("exact vector bytes rejected: "
        ^ R3.string_of_error_code (R3.error_code error))

let tool ?generation ?(support = R3.Supported) ?(version = Some "1.2.3")
    default_generation id =
  let generation = Option.value generation ~default:default_generation in
  let version = Option.map tool_version version in
  R3.Tool.capture ~generation ~vector_id:(vector_id id)
    ~name:(tool_name "pluc") ~version ~support

let ok_tool ?generation ?support ?version default_generation id =
  match tool ?generation ?support ?version default_generation id with
  | Ok value -> value
  | Error error ->
      assert_failure
        ("tool identity rejected: "
        ^ R3.string_of_error_code (R3.error_code error))

let vector ?input_generation ?context_generation ?tool_generation
    ?purpose ?route
    ?(support = R3.Supported) ?(tool_version = Some "1.2.3")
    ?(expected = R3.Accept) ?(actual = R3.Actual_accept) receipt id =
  let generation = R2.Accepted.generation receipt in
  let identity =
    Route_authority.identity (R2.Accepted.authority receipt)
  in
  let purpose =
    Option.value purpose
      ~default:(Purpose.to_string (Identity.purpose identity))
  in
  let route =
    Option.value route
      ~default:
        (Route_profile_id.to_string (Identity.route_profile_id identity))
  in
  let choose = Option.value ~default:generation in
  let input =
    ok_exact (choose input_generation) id R3.Retained_input
      ("input:" ^ id)
  in
  let context =
    ok_exact (choose context_generation) id R3.Script_context
      ("context:" ^ id)
  in
  let tool =
    ok_tool ?generation:tool_generation ~support ~version:tool_version
      generation id
  in
  R3.Vector.seal receipt ~id:(vector_id id) ~purpose:(parse_purpose purpose)
    ~route_profile_id:(parse_route_id route) ~input ~context ~expected ~actual
    ~tool

let ok_vector ?input_generation ?context_generation ?tool_generation ?purpose
    ?route ?support ?tool_version ?expected ?actual receipt id =
  match
    vector ?input_generation ?context_generation ?tool_generation ?purpose
      ?route ?support ?tool_version ?expected ?actual receipt id
  with
  | Ok value -> value
  | Error error ->
      assert_failure
        (id ^ ": " ^ R3.string_of_error_code (R3.error_code error))

let expect_r3_error expected = function
  | Error error -> assert_equal expected (R3.error_code error)
  | Ok _ ->
      assert_failure
        ("expected " ^ R3.string_of_error_code expected ^ ", got success")

let test_exact_retained_vector _ =
  let generation = generation "r3-generation" in
  let receipt = accepted_r2 generation in
  let vector = ok_vector receipt "mature-claim-accept" in
  assert_equal "mature-claim-accept"
    (R3.Vector_id.to_string (R3.Vector.id vector));
  assert_equal R3.Accept (R3.Vector.expected vector);
  assert_equal R3.Actual_accept (R3.Vector.actual vector);
  assert_bool "R3 retains its exact accepted R2 receipt"
    (Sha256_hex.equal
       (R2.Accepted.group_sha256 receipt)
       (R2.Accepted.group_sha256 (R3.Vector.artifact_receipt vector)));
  let input = R3.Vector.input vector in
  assert_equal "input:mature-claim-accept"
    (Bytes.to_string (R3.Exact_bytes.bytes input));
  assert_equal 25 (R3.Exact_bytes.length input);
  assert_equal
    (Cabol_common.Sha256.hex_string "input:mature-claim-accept")
    (Sha256_hex.to_string (R3.Exact_bytes.sha256 input));
  assert_equal "pluc"
    (R3.Tool_name.to_string (R3.Tool.name (R3.Vector.tool vector)));
  assert_equal (Some "1.2.3")
    (Option.map R3.Tool_version.to_string
       (R3.Tool.version (R3.Vector.tool vector)));
  let copied = R3.Exact_bytes.bytes input in
  Bytes.set copied 0 'X';
  assert_equal "input:mature-claim-accept"
    (Bytes.to_string (R3.Exact_bytes.bytes input))

let test_exact_bytes_reject_forged_length_and_digest _ =
  let generation = generation "r3-generation" in
  expect_r3_error R3.Length_mismatch
    (exact ~length:999 generation "vector" R3.Retained_input "input");
  expect_r3_error R3.Digest_mismatch
    (exact ~digest:zero_digest generation "vector" R3.Retained_input "input");
  expect_r3_error R3.Digest_mismatch
    (exact ~digest:zero_digest generation "vector" R3.Script_context "context")

let test_cross_vector_substitution _ =
  let generation = generation "r3-generation" in
  let receipt = accepted_r2 generation in
  let input = ok_exact generation "vector-a" R3.Retained_input "input-a" in
  let context =
    ok_exact generation "vector-b" R3.Script_context "context-b"
  in
  let tool = ok_tool generation "vector-a" in
  expect_r3_error R3.Cross_vector_substitution
    (R3.Vector.seal receipt ~id:(vector_id "vector-a")
       ~purpose:(parse_purpose "spending")
       ~route_profile_id:(parse_route_id "pascard.r3.compile") ~input ~context
       ~expected:R3.Accept ~actual:R3.Actual_accept ~tool);
  let context =
    ok_exact generation "vector-a" R3.Script_context "context-a"
  in
  let borrowed_tool = ok_tool generation "vector-b" in
  expect_r3_error R3.Cross_vector_substitution
    (R3.Vector.seal receipt ~id:(vector_id "vector-a")
       ~purpose:(parse_purpose "spending")
       ~route_profile_id:(parse_route_id "pascard.r3.compile") ~input ~context
       ~expected:R3.Accept ~actual:R3.Actual_accept ~tool:borrowed_tool)

let test_payload_roles_cannot_be_exchanged _ =
  let generation = generation "r3-generation" in
  let receipt = accepted_r2 generation in
  let input = ok_exact generation "vector" R3.Script_context "input" in
  let context = ok_exact generation "vector" R3.Retained_input "context" in
  let tool = ok_tool generation "vector" in
  expect_r3_error R3.Payload_role_mismatch
    (R3.Vector.seal receipt ~id:(vector_id "vector")
       ~purpose:(parse_purpose "spending")
       ~route_profile_id:(parse_route_id "pascard.r3.compile") ~input ~context
       ~expected:R3.Accept ~actual:R3.Actual_accept ~tool)

let test_cross_generation_substitution _ =
  let first = generation "r3-generation-one" in
  let second = generation "r3-generation-two" in
  let receipt = accepted_r2 first in
  expect_r3_error R3.Generation_mismatch
    (vector ~input_generation:second receipt "mature-claim-accept");
  expect_r3_error R3.Generation_mismatch
    (vector ~context_generation:second receipt "mature-claim-accept");
  expect_r3_error R3.Generation_mismatch
    (vector ~tool_generation:second receipt "mature-claim-accept")

let test_purpose_and_route_identity _ =
  let generation = generation "r3-generation" in
  let receipt = accepted_r2 generation in
  expect_r3_error R3.Purpose_mismatch
    (vector ~purpose:"minting" receipt "mature-claim-accept");
  expect_r3_error R3.Route_identity_mismatch
    (vector ~route:"pascard.other.compile" receipt "mature-claim-accept")

let test_strict_outcome_classes _ =
  let generation = generation "r3-generation" in
  let receipt = accepted_r2 generation in
  ignore
    (ok_vector ~expected:R3.Reject ~actual:R3.Actual_reject receipt
       "early-claim-reject");
  expect_r3_error R3.Outcome_mismatch
    (vector ~expected:R3.Accept ~actual:R3.Actual_reject receipt
       "mature-claim-accept");
  expect_r3_error R3.Unsupported_evidence
    (vector ~support:R3.Unsupported ~actual:R3.Actual_unsupported receipt
       "mature-claim-accept");
  expect_r3_error R3.Tool_unavailable_evidence
    (vector ~support:R3.Unavailable ~tool_version:None
       ~actual:R3.Actual_tool_unavailable receipt "mature-claim-accept");
  expect_r3_error R3.Execution_error_evidence
    (vector ~actual:R3.Actual_execution_error receipt "mature-claim-accept");
  expect_r3_error R3.Infrastructure_error_evidence
    (vector ~actual:R3.Actual_infrastructure_error receipt
       "mature-claim-accept")

let test_tool_support_state_is_typed _ =
  let generation = generation "r3-generation" in
  expect_r3_error R3.Tool_state_mismatch
    (tool ~support:R3.Supported ~version:None generation "vector");
  expect_r3_error R3.Tool_state_mismatch
    (tool ~support:R3.Unavailable ~version:(Some "1.2.3") generation "vector");
  let receipt = accepted_r2 generation in
  expect_r3_error R3.Tool_state_mismatch
    (vector ~support:R3.Unsupported ~actual:R3.Actual_accept receipt
       "mature-claim-accept")

type frozen_expectation = {
  frozen_id : string;
  frozen_policy : string;
  frozen_variant : string;
  frozen_expected : R3.expected_outcome;
}

let rec project_root directory =
  if Sys.file_exists (Filename.concat directory "dune-project") then directory
  else
    let parent = Filename.dirname directory in
    if parent = directory then assert_failure "cannot find project root"
    else project_root parent

let frozen_cases_path () =
  Filename.concat (project_root (Sys.getcwd ()))
    "test/family/frozen_semantic_cases.json"

let json_string fields key =
  match List.assoc_opt key fields with
  | Some (`String value) -> value
  | _ -> assert_failure ("frozen case has no string field " ^ key)

let frozen_expectation = function
  | `Assoc fields ->
      let expected =
        match json_string fields "expected" with
        | "success-unit" -> R3.Accept
        | "validator-failure" -> R3.Reject
        | value -> assert_failure ("unknown frozen outcome " ^ value)
      in
      { frozen_id = json_string fields "id";
        frozen_policy = json_string fields "policy";
        frozen_variant = json_string fields "variant";
        frozen_expected = expected }
  | _ -> assert_failure "frozen case must be an object"

let frozen_case_lists () =
  match Yojson.Safe.from_file (frozen_cases_path ()) with
  | `Assoc fields ->
      let list key =
        match List.assoc_opt key fields with
        | Some (`List rows) -> List.map frozen_expectation rows
        | _ -> assert_failure ("frozen case file has no list " ^ key)
      in
      list "semantic_cases", list "abi_cases"
  | _ -> assert_failure "frozen case file must be an object"

let semantic_variant_of_spec
    (spec : Family_production_registry_internal.spec) =
  match spec.cell, spec.variant with
  | "fc01", ("claim" | "port") -> "vesting-claim"
  | "fc01", "refund" -> "vesting-refund"
  | _, variant -> variant

let frozen_vectors_for_spec
    (spec : Family_production_registry_internal.spec) =
  let semantic, abi = frozen_case_lists () in
  let policy = String.uppercase_ascii spec.cell in
  let variant = semantic_variant_of_spec spec in
  let belongs row =
    row.frozen_policy = policy && row.frozen_variant = variant
  in
  List.filter belongs semantic @ List.filter belongs abi

let accepted_for_spec (spec : Family_production_registry_internal.spec)
    generation =
  let route_id =
    Family_production_registry_internal.route_id spec |> parse_route_id
  in
  let authority =
    match Route_authority.lookup route_id with
    | Some value -> value
    | None ->
        assert_failure
          ("production route is not enrolled: "
         ^ Family_production_registry_internal.route_id spec)
  in
  let source_path = "examples/family/valid" ^ spec.suffix in
  let invalid_path = "examples/family/invalid" ^ spec.suffix in
  match
    R2.accept_authority authority
      (ok_candidate ~source_path ~invalid_path generation)
  with
  | Ok value -> value
  | Error error ->
      assert_failure
        (Family_production_registry_internal.route_id spec
       ^ ": exact production R2 authority rejected: "
       ^ R2.string_of_error_code (R2.error_code error))

let production_shape_profile
    ?(operation = "compile") ?specialization_id ?(mutate_template = false)
    (spec : Family_production_registry_internal.spec) =
  let output kind id leaf =
    (id, R.Output (R.Artifact_output kind), R.Private_route_output, 1,
     Some leaf)
  in
  let outputs =
    [ output R.Uplc "pretty" "out.uplc";
      output R.Compact_uplc "compact" "out.compact.uplc";
      output R.Source_map "map" "out.uplc.map";
      output R.Fingerprint "fingerprint" "out.fingerprint";
      output R.Blueprint "blueprint" "out.blueprint" ]
  in
  let executable =
    if mutate_template then spec.executable ^ "-mutated" else spec.executable
  in
  let tokens =
    [ Fixed_desc executable; Fixed_desc "compile";
      Fixed_desc "--family-diagnostic"; Fixed_desc "--source";
      Slot_desc "source"; Fixed_desc "--out"; Slot_desc "pretty";
      Fixed_desc "--compact-out"; Slot_desc "compact"; Fixed_desc "--map";
      Slot_desc "map"; Fixed_desc "--fingerprint"; Slot_desc "fingerprint";
      Fixed_desc "--blueprint"; Slot_desc "blueprint" ]
  in
  let purpose =
    Family_production_registry_internal.purpose ~cell_id:spec.cell
    |> Option.get |> Purpose.to_string
  in
  seal ~language_id:spec.language_id ~language_version:spec.language_version
    ~cell_id:spec.cell ~purpose ?specialization_id
    ~route_id:(Family_production_registry_internal.route_id spec) ~operation
    ~suffix:spec.suffix
    ~cases:[ R.Positive; R.Negative; R.Invalid ]
    ~slots:
      (("source", R.Input R.Case_source, R.Case_source_path, 1, None)
      :: outputs)
    ~tokens ~publication:R.Atomic_outputs
    ~exits:[ 0, R.Success; 1, R.Controlled_reject; 2, R.Evidence_error ] ()

let accepted_for_authority (spec : Family_production_registry_internal.spec)
    authority generation =
  let source_path = "examples/family/valid" ^ spec.suffix in
  let invalid_path = "examples/family/invalid" ^ spec.suffix in
  match
    R2.accept_authority authority
      (ok_candidate ~source_path ~invalid_path generation)
  with
  | Ok value -> value
  | Error error ->
      assert_failure
        (Family_production_registry_internal.route_id spec
       ^ ": synthetic R2 authority rejected: "
       ^ R2.string_of_error_code (R2.error_code error))

let replace_receipt_authority authority (receipt : R2.r2_accepted) =
  { R2.r2_authority = authority;
    r2_candidate = receipt.r2_candidate;
    r2_group_sha256 =
      R2.accepted_group_digest authority receipt.r2_candidate }

let vectors_for_receipt spec receipt =
  frozen_vectors_for_spec spec
  |> List.map (fun row ->
         let actual =
           match row.frozen_expected with
           | R3.Accept -> R3.Actual_accept
           | R3.Reject -> R3.Actual_reject
         in
         ok_vector ~expected:row.frozen_expected ~actual receipt row.frozen_id)
  |> Array.of_list

let complete_route_set (spec : Family_production_registry_internal.spec) =
  let generation =
    generation
      ("r3-generation-" ^ Family_production_registry_internal.route_id spec)
  in
  let receipt = accepted_for_spec spec generation in
  let vectors = vectors_for_receipt spec receipt in
  receipt, vectors

let default_spec cell_id =
  Family_production_registry_internal.specs
  |> List.find (fun (spec : Family_production_registry_internal.spec) ->
         spec.language_id = "pascard" && spec.cell = cell_id
         && (cell_id <> "fc01" || spec.variant = "claim"))

let expected_vectors cell_id =
  if cell_id = "native-showcase" then
    [ "native-positive", R3.Accept; "native-negative", R3.Reject ]
  else
    frozen_vectors_for_spec (default_spec cell_id)
    |> List.map (fun row -> row.frozen_id, row.frozen_expected)

let complete_set cell_id =
  if cell_id <> "native-showcase" then complete_route_set (default_spec cell_id)
  else
    let receipt =
      accepted_r2 ~cell_id:"native-showcase"
        ~route_id:"pascard.native-showcase.compile"
        (generation "native-showcase-generation")
    in
    let vectors =
      expected_vectors cell_id
      |> List.map (fun (id, expected) ->
             let actual =
               match expected with
               | R3.Accept -> R3.Actual_accept
               | R3.Reject -> R3.Actual_reject
             in
             ok_vector ~expected ~actual receipt id)
      |> Array.of_list
    in
    receipt, vectors

let expected_route_vector_count
    (spec : Family_production_registry_internal.spec) =
  match spec.cell with
  | "fc00" -> 9
  | "fc01" -> 11
  | "fc02" | "fc03" -> 14
  | "fc04" -> 18
  | "fc05" -> 19
  | "fc06" -> 23
  | "fc07" -> 12
  | _ -> assert_failure "unexpected production cell"

let test_current_route_specific_complete_sets _ =
  let total = ref 0 in
  Family_production_registry_internal.specs
  |> List.iter (fun spec ->
         let receipt, vectors = complete_route_set spec in
         let expected = expected_route_vector_count spec in
         assert_equal ~msg:(Family_production_registry_internal.route_id spec)
           expected (Array.length vectors);
         total := !total + Array.length vectors;
         match R3.Complete_set.seal receipt vectors with
         | Error error ->
             assert_failure
               (Family_production_registry_internal.route_id spec ^ ": "
              ^ R3.string_of_error_code (R3.error_code error))
         | Ok complete ->
             assert_equal expected
               (Array.length (R3.Complete_set.vectors complete)));
  assert_equal ~msg:"all forty enrolled route observations" 568 !total

let test_fc01_route_variants_cannot_lend_vectors _ =
  let find variant =
    Family_production_registry_internal.specs
    |> List.find (fun (spec : Family_production_registry_internal.spec) ->
           spec.language_id = "pascard" && spec.cell = "fc01"
           && spec.variant = variant)
  in
  let claim = find "claim" in
  let port = find "port" in
  let refund = find "refund" in
  let ids spec =
    frozen_vectors_for_spec spec
    |> List.map (fun row -> row.frozen_id)
    |> List.sort String.compare
  in
  assert_equal (ids claim) (ids port);
  assert_bool "claim and refund have distinct frozen cases"
    (ids claim <> ids refund);
  let receipt, claim_vectors = complete_route_set claim in
  let refund_vector =
    let _, vectors = complete_route_set refund in
    vectors.(0)
  in
  (* Re-seal the borrowed ID under the claim receipt so the failure is the
     route-specific case law, not the receipt identity. *)
  let borrowed_id = R3.Vector_id.to_string (R3.Vector.id refund_vector) in
  let borrowed =
    ok_vector ~expected:(R3.Vector.expected refund_vector)
      ~actual:
        (match R3.Vector.actual refund_vector with
        | R3.Actual_accept -> R3.Actual_accept
        | _ -> R3.Actual_reject)
      receipt borrowed_id
  in
  let substituted = Array.copy claim_vectors in
  substituted.(0) <- borrowed;
  expect_r3_error R3.Unexpected_vector
    (R3.Complete_set.seal receipt substituted)

let test_retired_vector_id_is_not_current_authority _ =
  let spec =
    Family_production_registry_internal.specs
    |> List.find (fun (spec : Family_production_registry_internal.spec) ->
           spec.language_id = "pascard" && spec.cell = "fc01"
           && spec.variant = "claim")
  in
  let receipt, vectors = complete_route_set spec in
  let retired =
    ok_vector ~expected:R3.Accept ~actual:R3.Actual_accept receipt
      "signed-late-paid-accept"
  in
  let substituted = Array.copy vectors in
  substituted.(0) <- retired;
  expect_r3_error R3.Unexpected_vector
    (R3.Complete_set.seal receipt substituted)

let test_complete_set_requires_exact_enrolled_route_authority _ =
  let spec =
    Family_production_registry_internal.specs
    |> List.find (fun (spec : Family_production_registry_internal.spec) ->
           spec.language_id = "pascard" && spec.cell = "fc01"
           && spec.variant = "claim")
  in
  let exact =
    Route_authority.lookup
      (parse_route_id (Family_production_registry_internal.route_id spec))
    |> Option.get
  in
  let cloned = authority (production_shape_profile spec) in
  assert_bool "the exact production-shaped clone has the enrolled identity"
    (Identity.equal
       (Route_authority.identity exact)
       (Route_authority.identity cloned));
  let expect_unfrozen ?(replace_after_r2 = false) label authority =
    let generation = generation ("r3-authority-mismatch-" ^ label) in
    let receipt =
      if replace_after_r2 then
        accepted_for_spec spec generation |> replace_receipt_authority authority
      else accepted_for_authority spec authority generation
    in
    let vectors = vectors_for_receipt spec receipt in
    expect_r3_error R3.Cardinality_unfrozen
      (R3.Complete_set.seal receipt vectors)
  in
  expect_unfrozen "template-profile-digest"
    (authority (production_shape_profile ~mutate_template:true spec));
  (* R2 itself correctly refuses a non-compile operation. Replace the
     authority only inside this non-installed seam to prove that R3 also
     checks the operation if handed a forged accepted receipt. *)
  expect_unfrozen ~replace_after_r2:true "operation"
    (authority (production_shape_profile ~operation:"check" spec));
  expect_unfrozen "specialization"
    (authority
       (production_shape_profile ~specialization_id:"review.variant" spec))

let test_native_showcase_complete_set _ =
  let receipt =
    accepted_r2 ~cell_id:"native-showcase"
      ~route_id:"pascard.native-showcase.compile"
      (generation "native-showcase-generation")
  in
  let vectors =
    [| ok_vector receipt "native-positive";
       ok_vector ~expected:R3.Reject ~actual:R3.Actual_reject receipt
         "native-negative" |]
  in
  match R3.Complete_set.seal receipt vectors with
  | Error error ->
      assert_failure
        ("native-showcase: "
        ^ R3.string_of_error_code (R3.error_code error))
  | Ok complete ->
      assert_equal 2 (Array.length (R3.Complete_set.vectors complete))

let test_complete_set_rejects_missing_duplicate_and_substitution _ =
  let spec =
    Family_production_registry_internal.specs
    |> List.find (fun (spec : Family_production_registry_internal.spec) ->
           spec.language_id = "pascard" && spec.cell = "fc01"
           && spec.variant = "claim")
  in
  let receipt, vectors = complete_route_set spec in
  expect_r3_error R3.Missing_vector
    (R3.Complete_set.seal receipt
       (Array.sub vectors 0 (Array.length vectors - 1)));
  let duplicate = Array.copy vectors in
  duplicate.(Array.length duplicate - 1) <- duplicate.(0);
  expect_r3_error R3.Duplicate_vector
    (R3.Complete_set.seal receipt duplicate);
  let substituted =
    ok_vector ~expected:R3.Reject ~actual:R3.Actual_reject receipt
      "borrowed-negative"
  in
  let unexpected = Array.copy vectors in
  unexpected.(0) <- substituted;
  expect_r3_error R3.Unexpected_vector
    (R3.Complete_set.seal receipt unexpected);
  let wrong_id = R3.Vector_id.to_string (R3.Vector.id vectors.(1)) in
  let wrong_outcome =
    ok_vector ~expected:R3.Accept ~actual:R3.Actual_accept receipt
      wrong_id
  in
  let wrong = Array.copy vectors in
  wrong.(1) <- wrong_outcome;
  expect_r3_error R3.Expected_outcome_mismatch
    (R3.Complete_set.seal receipt wrong)

let test_complete_set_rejects_cross_receipt_and_unfrozen_cardinality _ =
  let find variant =
    Family_production_registry_internal.specs
    |> List.find (fun (spec : Family_production_registry_internal.spec) ->
           spec.language_id = "pascard" && spec.cell = "fc01"
           && spec.variant = variant)
  in
  let _, vectors = complete_route_set (find "claim") in
  let other, _ = complete_route_set (find "port") in
  expect_r3_error R3.Receipt_mismatch
    (R3.Complete_set.seal other vectors);
  let unenrolled =
    accepted_r2 ~cell_id:"fc02" ~route_id:"pascard.fc02.unenrolled.compile"
      (generation "fc02-generation")
  in
  let one = ok_vector unenrolled "fc02-accept" in
  expect_r3_error R3.Cardinality_unfrozen
    (R3.Complete_set.seal unenrolled [| one |])

let test_complete_set_enforces_frozen_purpose _ =
  let fc01_generation = generation "fc01-minting-generation" in
  let receipt = accepted_r2 ~purpose:"minting" fc01_generation in
  let vector = ok_vector ~purpose:"minting" receipt "fc01-claim-accept" in
  expect_r3_error R3.Purpose_mismatch
    (R3.Complete_set.seal receipt [| vector |]);
  let fc04_generation = generation "fc04-spending-generation" in
  let receipt =
    accepted_r2 ~cell_id:"fc04" ~purpose:"spending"
      ~route_id:"pascard.fc04.nft-mint-one-shot.compile" fc04_generation
  in
  let vector =
    ok_vector receipt "fc04-accept"
  in
  expect_r3_error R3.Purpose_mismatch
    (R3.Complete_set.seal receipt [| vector |])

let test_stable_r3_error_codes _ =
  [ R3.Length_mismatch, "length-mismatch";
    R3.Digest_mismatch, "digest-mismatch";
    R3.Payload_role_mismatch, "payload-role-mismatch";
    R3.Cross_vector_substitution, "cross-vector-substitution";
    R3.Generation_mismatch, "generation-mismatch";
    R3.Purpose_mismatch, "purpose-mismatch";
    R3.Route_identity_mismatch, "route-identity-mismatch";
    R3.Tool_state_mismatch, "tool-state-mismatch";
    R3.Outcome_mismatch, "outcome-mismatch";
    R3.Unsupported_evidence, "unsupported-evidence";
    R3.Tool_unavailable_evidence, "tool-unavailable-evidence";
    R3.Execution_error_evidence, "execution-error-evidence";
    R3.Infrastructure_error_evidence, "infrastructure-error-evidence";
    R3.Receipt_mismatch, "receipt-mismatch";
    R3.Duplicate_vector, "duplicate-vector";
    R3.Missing_vector, "missing-vector";
    R3.Unexpected_vector, "unexpected-vector";
    R3.Expected_outcome_mismatch, "expected-outcome-mismatch";
    R3.Cardinality_unfrozen, "cardinality-unfrozen" ]
  |> List.iter (fun (code, expected) ->
         assert_equal expected (R3.string_of_error_code code))

let test_receipt_r3 =
  "receipt_r3" >::: [
    "exact retained vector" >:: test_exact_retained_vector;
    "exact bytes and digest controls"
    >:: test_exact_bytes_reject_forged_length_and_digest;
    "cross-vector substitution" >:: test_cross_vector_substitution;
    "payload roles" >:: test_payload_roles_cannot_be_exchanged;
    "cross-generation substitution" >:: test_cross_generation_substitution;
    "purpose and route identity" >:: test_purpose_and_route_identity;
    "strict outcome classes" >:: test_strict_outcome_classes;
    "tool support state" >:: test_tool_support_state_is_typed;
    "current route-specific complete sets"
    >:: test_current_route_specific_complete_sets;
    "FC01 route variants cannot lend vectors"
    >:: test_fc01_route_variants_cannot_lend_vectors;
    "retired vector ID is not current authority"
    >:: test_retired_vector_id_is_not_current_authority;
    "complete set requires exact enrolled route authority"
    >:: test_complete_set_requires_exact_enrolled_route_authority;
    "native showcase complete set" >:: test_native_showcase_complete_set;
    "complete set cardinality and substitution"
    >:: test_complete_set_rejects_missing_duplicate_and_substitution;
    "complete set receipt and unfrozen cardinality"
    >:: test_complete_set_rejects_cross_receipt_and_unfrozen_cardinality;
    "complete set frozen purpose"
    >:: test_complete_set_enforces_frozen_purpose;
    "stable error codes" >:: test_stable_r3_error_codes;
  ]
