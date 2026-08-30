open OUnit2

module R2 = Artifact_receipt_r2_internal

let r2_profile ?(blueprint = true) ?(operation = "compile")
    ?(route_id = "pascard.r2.compile") ?language_id ?language_version
    ?(suffix = ".pascard") ?cell_id ?purpose ?specialization_id () =
  let output kind id leaf =
    (id, R.Output (R.Artifact_output kind), R.Private_route_output, 1,
     Some leaf)
  in
  let outputs =
    [ output R.Uplc "pretty" "out.uplc";
      output R.Compact_uplc "compact" "out.compact.uplc";
      output R.Source_map "map" "out.uplc.map";
      output R.Fingerprint "fingerprint" "out.fingerprint" ]
    @ if blueprint then [ output R.Blueprint "blueprint" "out.blueprint" ] else []
  in
  let tokens =
    Fixed_desc "tool" :: Slot_desc "source"
    :: List.concat_map
         (fun (id, _, _, _, _) -> [ Fixed_desc ("--" ^ id); Slot_desc id ])
         outputs
  in
  seal ~route_id ~operation ?language_id ?language_version ?cell_id ?purpose
    ?specialization_id ~suffix
    ~cases:[ R.Positive; R.Negative; R.Invalid ]
    ~slots:
      (("source", R.Input R.Case_source, R.Case_source_path, 1, None)
       :: outputs)
    ~tokens ~publication:R.Atomic_outputs
    ~exits:[ 0, R.Success; 1, R.Controlled_reject; 2, R.Evidence_error ] ()

let accepted_r1 authority =
  Receipt_r1.{ accepted_identity = authority.authority_identity;
    accepted_authority = authority;
    accepted_raw_sha256 = zero_digest;
    accepted_identity_sha256 = zero_digest }

let generation text =
  match R2.Generation.capture (Bytes.of_string text) with
  | Ok value -> value
  | Error error ->
      assert_failure
        ("generation rejected: " ^ R2.string_of_error_code (R2.error_code error))

let file ?length ?digest generation path text =
  let bytes = Bytes.of_string text in
  let length = Option.value length ~default:(Bytes.length bytes) in
  let digest =
    Option.value digest
      ~default:
        (Option.get
           (Sha256_hex.of_string (Cabol_common.Sha256.hex_bytes bytes)))
  in
  R2.File_fact.capture ~generation ~path ~bytes ~declared_length:length
    ~declared_sha256:digest

let ok_file ?length ?digest generation path text =
  match file ?length ?digest generation path text with
  | Ok value -> value
  | Error error ->
      assert_failure
        (path ^ ": " ^ R2.string_of_error_code (R2.error_code error))

let code text = Option.get (R2.Diagnostic_code.of_string text)

let span ?(line_start = 2) ?(column_start = 3) ?(line_end = 2)
    ?(column_end = 9) () =
  Option.get
    (R2.Span.make ~line_start ~column_start ~line_end ~column_end)

let invalid ?(expected_code = code "PASC-E1001")
    ?(observed_code = code "PASC-E1001") ?(expected_span = span ())
    ?(observed_span = span ()) fact =
  R2.Invalid_source.capture ~file:fact ~expected_code ~expected_span
    ~observed_code ~observed_span

let ok_invalid fact =
  match invalid fact with
  | Ok value -> value
  | Error error ->
      assert_failure
        ("invalid source rejected: "
        ^ R2.string_of_error_code (R2.error_code error))

let candidate ?source_generation ?invalid_generation ?pretty_generation
    ?compact_generation ?map_generation ?fingerprint_generation
    ?blueprint_generation ?(source_path = "examples/family/valid.pascard")
    ?(invalid_path = "examples/family/invalid.pascard")
    ?(pretty_path = "artifacts/out.uplc")
    ?(compact_path = "artifacts/out.compact.uplc")
    ?(map_path = "artifacts/out.uplc.map")
    ?(fingerprint_path = "artifacts/out.fingerprint")
    ?(blueprint = true) generation =
  let choose = Option.value ~default:generation in
  let source = ok_file (choose source_generation) source_path "valid source" in
  let invalid_source =
    ok_file (choose invalid_generation) invalid_path "invalid source"
    |> ok_invalid
  in
  let pretty_uplc =
    ok_file (choose pretty_generation) pretty_path "(program 1.1.0 (con unit ()))"
  in
  let compact_uplc =
    ok_file (choose compact_generation) compact_path "(program 1.1.0(con unit()))"
  in
  let source_map =
    ok_file (choose map_generation) map_path
      {|{"version":3,"sources":["valid.pascard"]}|}
  in
  let fingerprint =
    ok_file (choose fingerprint_generation) fingerprint_path "fingerprint-v1"
  in
  let blueprint =
    if blueprint then
      R2.Optional_file.present
        (ok_file (choose blueprint_generation) "artifacts/out.blueprint"
           "blueprint-v1")
    else R2.Optional_file.absent
  in
  R2.Candidate.create ~generation ~source ~invalid_source ~pretty_uplc
    ~compact_uplc ~source_map ~fingerprint ~blueprint

let ok_candidate ?source_generation ?invalid_generation ?pretty_generation
    ?compact_generation ?map_generation ?fingerprint_generation
    ?blueprint_generation ?source_path ?invalid_path ?pretty_path ?compact_path
    ?map_path ?fingerprint_path ?blueprint generation =
  match
    candidate ?source_generation ?invalid_generation ?pretty_generation
      ?compact_generation ?map_generation ?fingerprint_generation
      ?blueprint_generation ?source_path ?invalid_path ?pretty_path ?compact_path
      ?map_path ?fingerprint_path ?blueprint generation
  with
  | Ok value -> value
  | Error error ->
      assert_failure
        ("candidate rejected: " ^ R2.string_of_error_code (R2.error_code error))

let expect_error expected = function
  | Error error -> assert_equal expected (R2.error_code error)
  | Ok _ ->
      assert_failure
        ("expected " ^ R2.string_of_error_code expected ^ ", got success")

let test_exact_artifact_bundle _ =
  let generation = generation "generation-manifest-v1" in
  let candidate = ok_candidate generation in
  let authority = authority (r2_profile ()) in
  let accepted =
    match R2.accept_authority authority candidate with
    | Ok value -> value
    | Error error ->
        assert_failure
          ("valid R2 rejected: "
          ^ R2.string_of_error_code (R2.error_code error))
  in
  assert_equal
    (Sha256_hex.to_string (R2.Generation.sha256 generation))
    (Sha256_hex.to_string
       (R2.Generation.sha256 (R2.Accepted.generation accepted)));
  assert_equal "generation-manifest-v1"
    (Bytes.to_string
       (R2.Generation.exact_bytes (R2.Accepted.generation accepted)));
  let source = R2.Accepted.source accepted in
  assert_equal "examples/family/valid.pascard" (R2.File_fact.path source);
  assert_equal 12 (R2.File_fact.length source);
  assert_equal
    (Cabol_common.Sha256.hex_string "valid source")
    (Sha256_hex.to_string (R2.File_fact.sha256 source));
  assert_bool "group digest is non-zero"
    (Sha256_hex.to_string (R2.Accepted.group_sha256 accepted)
     <> String.make 64 '0');
  let copied = R2.File_fact.bytes source in
  Bytes.set copied 0 'X';
  assert_equal "valid source" (Bytes.to_string (R2.File_fact.bytes source))

let test_exact_file_rejects_path_length_and_digest_mismatch _ =
  let generation = generation "generation" in
  expect_error R2.Invalid_path
    (file generation "../escape.pascard" "source");
  expect_error R2.Length_mismatch
    (file ~length:999 generation "source.pascard" "source");
  expect_error R2.Digest_mismatch
    (file ~digest:zero_digest generation "valid-source.pascard" "source");
  expect_error R2.Digest_mismatch
    (file ~digest:zero_digest generation "invalid-source.pascard" "invalid")

let test_source_and_invalid_source_path_mismatch _ =
  let generation = generation "generation" in
  expect_error R2.Invalid_source_path_mismatch
    (candidate ~invalid_path:"examples/family/valid.pascard" generation);
  let authority = authority (r2_profile ()) in
  expect_error R2.Source_path_mismatch
    (R2.accept_authority authority
       (ok_candidate ~source_path:"examples/family/valid.abas" generation));
  expect_error R2.Invalid_source_path_mismatch
    (R2.accept_authority authority
       (ok_candidate ~invalid_path:"examples/family/invalid.abas" generation))

let test_invalid_source_diagnostic_mismatch _ =
  let generation = generation "generation" in
  let fact = ok_file generation "invalid.pascard" "invalid" in
  expect_error R2.Diagnostic_code_mismatch
    (invalid ~observed_code:(code "PASC-E9999") fact);
  expect_error R2.Diagnostic_span_mismatch
    (invalid ~observed_span:(span ~column_end:10 ()) fact)

let test_every_required_fact_is_generation_bound _ =
  let first = generation "generation-one" in
  let second = generation "generation-two" in
  let cases =
    [ candidate ~source_generation:second first;
      candidate ~invalid_generation:second first;
      candidate ~pretty_generation:second first;
      candidate ~compact_generation:second first;
      candidate ~map_generation:second first;
      candidate ~fingerprint_generation:second first;
      candidate ~blueprint_generation:second first ]
  in
  List.iter (expect_error R2.Generation_mismatch) cases

let test_profile_artifact_paths_and_optional_state _ =
  let generation = generation "generation" in
  let with_blueprint = authority (r2_profile ()) in
  let without_blueprint = authority (r2_profile ~blueprint:false ()) in
  expect_error R2.Artifact_path_mismatch
    (R2.accept_authority with_blueprint
       (ok_candidate ~pretty_path:"artifacts/wrong.uplc" generation));
  expect_error R2.Optional_artifact_mismatch
    (R2.accept_authority with_blueprint
       (ok_candidate ~blueprint:false generation));
  expect_error R2.Optional_artifact_mismatch
    (R2.accept_authority without_blueprint (ok_candidate generation));
  ignore
    (match
       R2.accept_authority without_blueprint
         (ok_candidate ~blueprint:false generation)
     with
    | Ok value -> value
    | Error error ->
        assert_failure
          ("explicit absent blueprint rejected: "
          ^ R2.string_of_error_code (R2.error_code error)))

let test_unaccepted_or_incomplete_r1a1_input _ =
  let generation = generation "generation" in
  let candidate = ok_candidate generation in
  let incomplete = authority (compile_profile ()) in
  expect_error R2.Route_profile_mismatch
    (R2.accept_authority incomplete candidate);
  let accepted = accepted_r1 (authority (r2_profile ())) in
  ignore
    (match Artifact_receipt_r2.accept accepted candidate with
    | Ok value -> value
    | Error error ->
        assert_failure
          ("accepted R1/R1A1 value rejected: "
          ^ R2.string_of_error_code (R2.error_code error)))

let test_group_digest_binds_accepted_route_identity _ =
  let generation = generation "generation" in
  let candidate = ok_candidate generation in
  let accept route_id =
    match R2.accept_authority (authority (r2_profile ~route_id ())) candidate with
    | Ok value -> value
    | Error error ->
        assert_failure
          ("route-bound candidate rejected: "
          ^ R2.string_of_error_code (R2.error_code error))
  in
  let left = accept "pascard.r2.route-left" in
  let right = accept "pascard.r2.route-right" in
  assert_bool "accepted route identity changes the artifact-group digest"
    (not
       (Sha256_hex.equal
          (R2.Accepted.group_sha256 left)
          (R2.Accepted.group_sha256 right)))

let test_stable_error_codes _ =
  [ R2.Invalid_generation, "invalid-generation";
    R2.Invalid_path, "invalid-path";
    R2.Empty_bytes, "empty-bytes";
    R2.Length_mismatch, "length-mismatch";
    R2.Digest_mismatch, "digest-mismatch";
    R2.Generation_mismatch, "generation-mismatch";
    R2.Diagnostic_code_mismatch, "diagnostic-code-mismatch";
    R2.Diagnostic_span_mismatch, "diagnostic-span-mismatch";
    R2.Invalid_source_path_mismatch, "invalid-source-path-mismatch";
    R2.Source_path_mismatch, "source-path-mismatch";
    R2.Artifact_path_mismatch, "artifact-path-mismatch";
    R2.Optional_artifact_mismatch, "optional-artifact-mismatch";
    R2.Route_profile_mismatch, "route-profile-mismatch" ]
  |> List.iter (fun (code, expected) ->
         assert_equal expected (R2.string_of_error_code code))

let test_receipt_r2 =
  "receipt_r2" >::: [
    "exact artifact bundle" >:: test_exact_artifact_bundle;
    "exact file mismatch controls"
    >:: test_exact_file_rejects_path_length_and_digest_mismatch;
    "source path controls" >:: test_source_and_invalid_source_path_mismatch;
    "invalid diagnostic controls" >:: test_invalid_source_diagnostic_mismatch;
    "generation substitution controls" >:: test_every_required_fact_is_generation_bound;
    "profile artifact and optional controls"
    >:: test_profile_artifact_paths_and_optional_state;
    "accepted R1/R1A1 boundary" >:: test_unaccepted_or_incomplete_r1a1_input;
    "accepted route identity binding"
    >:: test_group_digest_binds_accepted_route_identity;
    "stable error codes" >:: test_stable_error_codes;
  ]
