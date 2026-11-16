open OUnit2

module E = Cabol_pascard.Flagship_envelope
module Ast = Cabol_pascard.Pascard.Ast
module Lower = Cabol_pascard.Pascard.Lower
module Fixture = Cabol_kernel.Sc_fixture
module Arts = Cabol_backend.Backend_artifacts
module U = Cabol_uplc.Uplc_ast

let assert_ok label = function
  | Ok value -> value
  | Error message -> assert_failure (label ^ ": " ^ message)

let fixture_data fixture ~signatories ~validity_lower ~outputs =
  Fixture.to_script_context_data ~signatories ~validity_lower
    ~output_addrs:outputs fixture

(* FAM-2 (user decision 2026-11-03): the flagship sources declare frozen
   keys, so vectors that must match carry the decoded bytes. *)
let decode_flag_hex hex =
  match Cabol_backend.Residual_line_dsl.decode_hex hex with
  | Some bytes -> Bytes.to_string bytes
  | None -> assert_failure ("bad frozen hex " ^ hex)

let key_ben =
  decode_flag_hex
    "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b"
let key_a1 =
  decode_flag_hex
    "070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3"
let key_a2 =
  decode_flag_hex
    "36609c44a8228264507cbfd4d08edb1df8ce2c9609ddc83967fbbf15"

let fc01_accept_data () =
  fixture_data (Fixture.c01_accept_fixture ()) ~signatories:[ key_ben ]
    ~validity_lower:1000 ~outputs:[ (key_ben, 40) ]

let fc01_reject_data () =
  fixture_data (Fixture.c01_accept_fixture ()) ~signatories:[ key_ben ]
    ~validity_lower:999 ~outputs:[ (key_ben, 40) ]

let fc03_accept_data () =
  fixture_data (Fixture.c01_accept_fixture ()) ~signatories:[ key_a1; key_a2 ]
    ~validity_lower:0 ~outputs:[]

let fc03_reject_data () =
  fixture_data (Fixture.c01_accept_fixture ()) ~signatories:[ key_a1 ]
    ~validity_lower:0 ~outputs:[]

let contains text needle =
  let rec loop index =
    if index + String.length needle > String.length text then false
    else if String.sub text index (String.length needle) = needle then true
    else loop (index + 1)
  in
  if String.length needle = 0 then true else loop 0

(* FAM-1 retirement (lane 88 r9): [source] is a canonical flagship source,
   so [E.measure] must fail before any artifact exists — the Error pins
   the located 1:1 [PASC-SURFACE-RETIRED] naming the canonical v2 surface.
   Fixture data is accepted but never evaluated. *)
let assert_measure_retired ~label flagship source data =
  match
    E.measure ~flagship ~scenario:label ~expected:E.Accept ~source
      ~fixture_data:data
  with
  | Ok _ -> assert_failure (label ^ ": retired source unexpectedly measured")
  | Error message ->
      assert_bool (label ^ ": retirement code, got: " ^ message)
        (contains message "[PASC-SURFACE-RETIRED]");
      assert_bool (label ^ ": retired at 1:1, got: " ^ message)
        (contains message ":1:1:");
      assert_bool (label ^ ": names the canonical v2 surface, got: " ^ message)
        (contains message "canonical v2 surface is retired")

(* FAM-1 retirement (lane 88 r9): the public route retires a
   canonical-shaped source with located 1:1 [PASC-SURFACE-RETIRED]
   naming the canonical v2 surface, and no artifact. *)
let assert_public_retired ~label source =
  let outcome = Cabol_pascard.Pascard.compile_source source in
  assert_bool (label ^ ": no artifact")
    (match outcome.Cabol_backend.Compile.artifacts with
    | None -> true
    | Some _ -> false);
  assert_bool (label ^ ": public route reports an error")
    (Cabol_backend.Diagnostic.has_error
       outcome.Cabol_backend.Compile.diagnostics);
  match
    List.find_opt
      (fun (d : Cabol_backend.Diagnostic.t) ->
        d.Cabol_backend.Diagnostic.code = "PASC-SURFACE-RETIRED")
      outcome.Cabol_backend.Compile.diagnostics
  with
  | None -> assert_failure (label ^ ": missing PASC-SURFACE-RETIRED")
  | Some d ->
      (match d.Cabol_backend.Diagnostic.primary with
      | None -> assert_failure (label ^ ": retire diagnostic unlocated")
      | Some loc ->
          assert_equal ~msg:(label ^ ": retire line") 1
            loc.Cabol_backend.Diagnostic.line_start;
          assert_equal ~msg:(label ^ ": retire column") 1
            loc.Cabol_backend.Diagnostic.col_start);
      let msg = d.Cabol_backend.Diagnostic.message in
      assert_bool (label ^ ": names the canonical v2 surface")
        (contains msg "canonical v2 surface is retired")

let existing_path paths =
  let rec find = function
    | [] -> assert_failure "fake PluC fixture is unavailable"
    | path :: rest -> if Sys.file_exists path then path else find rest
  in
  find paths

let fake_pluc =
  let executable_dir =
    match Array.to_list Sys.argv with
    | executable :: _ -> Filename.dirname executable
    | [] -> "."
  in
  existing_path
    [ Filename.concat executable_dir "fake_pluc.sh";
      "fake_pluc.sh";
      "test/pascard/fake_pluc.sh" ]

let fake_input ?pid_file mode =
  match pid_file with
  | Some path -> mode ^ "\n" ^ path ^ "\n"
  | None -> mode ^ "\n"

let test_fc01_accept_reject _ =
  (* FAM-1 retirement (lane 88 r9): the canonical FC01 source retires at
     the product route inside [E.measure] — retirement is independent of
     the fixture data, so both the accept and reject vectors retire. *)
  assert_measure_retired ~label:"FC01-accept" E.Fc01 E.fc01_source
    (fc01_accept_data ());
  assert_measure_retired ~label:"FC01-reject" E.Fc01 E.fc01_source
    (fc01_reject_data ())

let test_fc03_accept_reject _ =
  (* FAM-1 retirement (lane 88 r9): the canonical FC03 source retires at
     the product route inside [E.measure] — retirement is independent of
     the fixture data, so both the accept and reject vectors retire. *)
  assert_measure_retired ~label:"FC03-accept" E.Fc03 E.fc03_source
    (fc03_accept_data ());
  assert_measure_retired ~label:"FC03-reject" E.Fc03 E.fc03_source
    (fc03_reject_data ())

let test_fc01_public_direct_source_map_honesty _ =
  (* FAM-1 retirement (lane 88 r9): the public route retires the canonical
     FC01 source, so there is no public artifact whose source map could
     be honest. *)
  assert_public_retired ~label:"FC01" E.fc01_source

let test_fc03_public_direct_source_map_honesty _ =
  (* FAM-1 retirement (lane 88 r9): the public route retires the canonical
     FC03 source, so there is no public artifact whose source map could
     be honest. *)
  assert_public_retired ~label:"FC03" E.fc03_source

let test_parser_and_lower_route _ =
  let legacy_fc01 =
    "program CanonicalClaim;\n"
    ^ "begin\n"
    ^ "  require Context.Tx.SignedBy(ben);\n"
    ^ "  require Context.Validity.StartsAtOrAfter(1000);\n"
    ^ "  require Context.Tx.ValuePaidToAtLeast(ben, 40);\n"
    ^ "  accept\n"
    ^ "end.\n"
  in
  let legacy_fc03 =
    "program CanonicalThreshold;\n"
    ^ "begin\n"
    ^ "  require Context.Tx.SignerCountAtLeast(2, a1, a2, a3);\n"
    ^ "  accept\n"
    ^ "end.\n"
  in
  let parsed_fc01 = assert_ok "FC01 parse" (Pascard_legacy_regression.Parse.of_string legacy_fc01) in
  let parsed_fc03 = assert_ok "FC03 parse" (Pascard_legacy_regression.Parse.of_string legacy_fc03) in
  let assert_fc01_ast program =
    match program.Ast.body with
    | Ast.Seq
        (Ast.Require_cardano (Ast.Cardano_signed_by "ben"),
         Ast.Seq
           (Ast.Require_cardano
              (Ast.Cardano_validity_starts_at_or_after 1000),
            Ast.Seq
              (Ast.Require_cardano
                 (Ast.Cardano_value_paid_to_at_least ("ben", 40)), Ast.Accept))) ->
        ()
    | _ -> assert_failure "FC01 parser did not produce the exact canonical AST"
  in
  let assert_fc03_ast program =
    match program.Ast.body with
    | Ast.Seq
        (Ast.Require_cardano
           (Ast.Cardano_signer_count_at_least (2, [ "a1"; "a2"; "a3" ])),
         Ast.Accept) ->
        ()
    | _ -> assert_failure "FC03 parser did not produce the exact canonical AST"
  in
  assert_fc01_ast parsed_fc01;
  assert_fc03_ast parsed_fc03;
  (match Lower.lower_program parsed_fc01 with
  | Ok (Lower.Cardano (Lower.Scalar { signers = [ "ben" ]; deadline = Some 1000; paid = Some ("ben", 40) })) -> ()
  | _ -> assert_failure "FC01 lower plan is not exact Scalar");
  match Lower.lower_program parsed_fc03 with
  | Ok (Lower.Cardano (Lower.Threshold { threshold = 2; authorized = [ "a1"; "a2"; "a3" ] })) -> ()
  | _ -> assert_failure "FC03 lower plan is not exact Threshold"

let test_native_artifact_and_sizes _ =
  (* FAM-1 retirement (lane 88 r9): the canonical flagship sources retire
     inside [E.measure] before any artifact exists — there are no native
     sizes, ceilings, costs, or source maps to pin. The retired Error pins
     the located 1:1 [PASC-SURFACE-RETIRED] naming the canonical v2
     surface. *)
  assert_measure_retired ~label:"FC01-artifact" E.Fc01 E.fc01_source
    (fc01_accept_data ());
  assert_measure_retired ~label:"FC03-artifact" E.Fc03 E.fc03_source
    (fc03_accept_data ())

let test_fc05_unavailable _ =
  let report = E.unavailable_fc05 ~scenario:"FC05-native-unavailable" in
  match report with
  | E.Native_report _ -> assert_failure "FC05 unexpectedly has a native artifact"
  | E.Unavailable_report report ->
      assert_equal E.Fc05 report.flagship;
      assert_bool "FC05 stable gap" (String.length report.reason > 0);
      let json = E.to_json (E.Unavailable_report report) in
      let contains needle =
        let rec loop index =
          if index + String.length needle > String.length json then false
          else if String.sub json index (String.length needle) = needle then true
          else loop (index + 1)
        in
        loop 0
      in
      assert_bool "FC05 artifact absent" (contains "\"artifact\":null");
      assert_bool "FC05 cost absent" (contains "\"cost\":null");
      assert_bool "FC05 ceilings absent" (contains "\"ceilings\":null")

let test_source_map_validation _ =
  let valid =
    "{\"version\":3,\"sources\":[\"canonical.pascal\"],\"names\":[\"accept\"],\"mappings\":\"AAAA;AACA\"}"
  in
  (match E.validate_source_map_v3 valid with
  | Error message -> assert_failure message
  | Ok metrics ->
      assert_equal 2 metrics.decoded_vlq_segments;
      assert_equal 1 metrics.source_count;
      assert_equal 1 metrics.name_count;
      assert_bool "map bytes positive" (metrics.byte_count > 0));
  (match E.validate_source_map_v3 "{\"version\":3,\"sources\":[],\"names\":[],\"mappings\":\"AAA\"}" with
  | Ok _ -> assert_failure "malformed VLQ arity accepted"
  | Error _ -> ());
  (match E.validate_source_map_v3 "{\"version\":3,\"sources\":[],\"names\":[],\"mappings\":\"!\"}" with
  | Ok _ -> assert_failure "malformed VLQ character accepted"
  | Error _ -> ());
  (match
     E.validate_source_map_v3
       "{\"version\":3,\"sources\":[],\"names\":[],\"mappings\":\"AAAA\"}"
   with
  | Ok _ -> assert_failure "source index outside sources accepted"
  | Error _ -> ());
  (match
     E.validate_source_map_v3
       "{\"version\":3,\"sources\":[],\"names\":[],\"mappings\":\"\"}"
   with
  | Ok _ -> assert_failure "empty source map accepted"
  | Error _ -> ());
  (match
     E.validate_source_map_v3
       "{\"version\":3,\"sources\":[\"s\"],\"names\":[],\"mappings\":\"ADAA\"}"
   with
  | Ok _ -> assert_failure "negative source index accepted"
  | Error _ -> ());
  (match
     E.validate_source_map_v3
       "{\"version\":3,\"sources\":[\"s\"],\"names\":[\"n\"],\"mappings\":\"AAAAC\"}"
   with
  | Ok _ -> assert_failure "name index outside names accepted"
  | Error _ -> ());
  (match
     E.validate_source_map_v3
       "{\"version\":3,\"sources\":[],\"names\":[],\"mappings\":\"zzzzzzzA\"}"
   with
  | Ok _ -> assert_failure "overflow VLQ accepted"
  | Error _ -> ())

let test_missing_artifact_fields _ =
  (* FAM-1 retirement: the artifacts under test come from the internal
     canonical route, which still compiles the identical artifact the
     public route produced pre-retirement. *)
  let outcome = Cabol_pascard.Canonical_v2.compile_source E.fc01_source in
  match outcome.Cabol_backend.Compile.artifacts with
  | None -> assert_failure "canonical source did not compile"
  | Some artifact ->
      let missing : Arts.t =
        {
          artifact with
          uplc_compact_text = None;
          source_map_v3 = None;
        }
      in
      match E.inspect_artifact missing with
      | metrics ->
          (match metrics.compact_text_bytes with
          | E.Unavailable_bytes reason -> assert_bool "compact reason" (String.length reason > 0)
          | E.Measured_bytes _ -> assert_failure "absent compact text measured");
          (match metrics.source_map with
          | E.Source_map_unavailable reason -> assert_bool "map reason" (String.length reason > 0)
          | _ -> assert_failure "absent source map not unavailable")

let test_malformed_present_map_admission _ =
  (* FAM-1 retirement: the artifacts under test come from the internal
     canonical route, which still compiles the identical artifact the
     public route produced pre-retirement. *)
  let outcome = Cabol_pascard.Canonical_v2.compile_source E.fc01_source in
  match outcome.Cabol_backend.Compile.artifacts with
  | None -> assert_failure "canonical source did not compile"
  | Some artifact ->
      let malformed : Arts.t =
        { artifact with
          source_map_v3 =
            Some "{\"version\":3,\"sources\":[],\"names\":[],\"mappings\":\"AAAA\"}" }
      in
      let inspected = E.inspect_artifact malformed in
      (match inspected.source_map with
      | E.Source_map_invalid _ -> ()
      | _ -> assert_failure "malformed present map was not marked invalid");
      (match E.admit_artifact inspected with
      | Error reason -> assert_bool "admission reason" (contains reason "malformed")
      | Ok () -> assert_failure "malformed present map admitted")

let test_non_native_and_ceiling_api _ =
  (match
     E.measure ~flagship:E.Fc01 ~scenario:"mismatch" ~expected:E.Accept
       ~source:E.fc03_source ~fixture_data:(fc01_accept_data ())
   with
  | Ok _ -> assert_failure "mismatched source admitted as FC01"
  | Error message -> assert_bool "mismatch reason" (String.length message > 0));
  (match E.check_ceiling_status ~ceiling:1 (E.Measured_bytes 2) with
  | E.Ceiling_exceeded { observed = 2; ceiling = 1 } -> ()
  | _ -> assert_failure "ceiling exceedance not distinguished");
  (match E.check_ceiling_status ~ceiling:1 (E.Unavailable_bytes "tool missing") with
  | E.Ceiling_unavailable "tool missing" -> ()
  | _ -> assert_failure "ceiling unavailability not distinguished")

let test_pluc_runner_and_parsers _ =
  (match E.parse_cost_line "noise\n({cpu: 123 | mem: 45})\n" with
  | Some (123, 45) -> ()
  | _ -> assert_failure "complete nonzero-exit cost line parser failed");
  let invalid_lines =
    [ "({cpu: 123junk | mem: 45})";
      "prefix ({cpu: 123 | mem: 45})";
      "({cpu: 123 | mem: 45}) trailing";
      "({cpu:  | mem: 45})";
      "({cpu: " ^ string_of_int max_int ^ "0 | mem: 45})" ]
  in
  List.iter
    (fun line ->
      match E.parse_cost_line line with
      | None -> ()
      | Some _ -> assert_failure ("invalid cost line accepted: " ^ line))
    invalid_lines;
  (match E.parse_cost_line "({cpu:123|mem:45})" with
  | Some (123, 45) -> ()
  | _ -> assert_failure "allowed cost whitespace grammar rejected");
  (match
     E.cost_with_data ~command:fake_pluc ~data:"(con data (con 0 []))"
       (fake_input "cost-nonzero")
   with
  | E.Measured_cost { cpu = 7; memory = 8 } -> ()
  | E.Measured_cost { cpu; memory } ->
      assert_failure (Printf.sprintf "wrong stdout cost %d/%d" cpu memory)
  | E.Uncosted reason -> assert_failure reason);
  (match E.flat_encode ~command:"/definitely/missing/pluc" "program 1.1.0\n" with
  | Ok _ -> assert_failure "missing pluc unexpectedly encoded"
  | Error reason -> assert_bool "missing pluc reason" (String.length reason > 0));
  (match
     E.cost_with_data ~command:"/definitely/missing/pluc"
       ~data:"(con data (con 0 []))" "program 1.1.0\n"
  with
  | E.Measured_cost _ -> assert_failure "missing pluc unexpectedly costed"
  | E.Uncosted reason -> assert_bool "missing pluc cost reason" (String.length reason > 0));
  (match E.flat_encode ~command:fake_pluc (fake_input "empty") with
  | Ok _ -> assert_failure "empty flat output unexpectedly available"
  | Error reason -> assert_bool "empty flat output unavailable" (contains reason "unavailable"));
  (match
     E.flat_encode ~command:fake_pluc ~timeout_seconds:0.03
       (fake_input "timeout-term")
   with
  | Ok _ -> assert_failure "TERM timeout unexpectedly encoded"
  | Error reason -> assert_bool "TERM timeout" (contains reason "timed out"));
  let pid_file = Filename.temp_file "pascard_fake_pid_" ".txt" in
  (* 0.5s (not 0.03s): the fake busy-loops forever, so any finite budget
     still exercises the TERM-trapped -> KILL path, but the fake needs
     time to read its input and record its PID before the kill lands
     (0.03s raced the PID write under load). *)
  let kill_result =
    E.flat_encode ~command:fake_pluc ~timeout_seconds:0.5
      (fake_input ~pid_file "timeout-kill")
  in
  (match kill_result with
  | Ok _ -> assert_failure "KILL timeout unexpectedly encoded"
  | Error reason -> assert_bool ("KILL timeout: " ^ reason) (contains reason "signal"));
  let pid_text = In_channel.with_open_text pid_file In_channel.input_all in
  let pid =
    match int_of_string_opt (String.trim pid_text) with
    | Some pid -> pid
    | None -> assert_failure "fake command did not record a PID"
  in
  (try
     Unix.kill pid 0;
     assert_failure "timed-out child was not reaped"
   with Unix.Unix_error (Unix.ESRCH, _, _) -> ());
  (try Sys.remove pid_file with Sys_error _ -> ());
  (match E.flat_encode ~command:fake_pluc (fake_input "flood") with
  | Ok _ -> assert_failure "stdout output cap was not enforced"
  | Error reason -> assert_bool "stdout output cap" (contains reason "output limit"));
  (match E.flat_encode ~command:fake_pluc (fake_input "flood-stderr") with
  | Ok _ -> assert_failure "stderr output cap was not enforced"
  | Error reason -> assert_bool "stderr output cap" (contains reason "output limit"));
  (match
     E.cost_with_data ~command:fake_pluc ~data:"(con data (con 0 []))"
       (fake_input "cost-flood")
   with
  | E.Measured_cost _ -> assert_failure "cost output cap was not enforced"
  | E.Uncosted reason -> assert_bool "cost output cap" (contains reason "output limit"));
  (match
     E.cost_with_data ~command:fake_pluc ~data:"(con data (con 0 []))"
       (fake_input "cost-bad")
   with
  | E.Measured_cost _ -> assert_failure "malformed cost output was measured"
  | E.Uncosted reason -> assert_bool "malformed cost reason" (String.length reason > 0))

(* The 5.0s budgets below are safety nets, not the property under test: each
   case asserts a specific outcome (encoded bytes, a named error, an output
   cap), and the timeout only stops a hung fake. At 0.5s they raced under the
   parallel load of a full `make test` and turned into spurious timeout
   errors. The tests that assert timeouts actually fire use 0.03s and are
   deliberately left alone. *)
let test_validated_flat_runner _ =
  let assert_validated mode expected =
    match
      E.flat_encode_validated ~command:fake_pluc ~timeout_seconds:5.0
        (fake_input mode)
    with
    | Ok bytes -> assert_equal expected (Bytes.to_string bytes)
    | Error reason -> assert_failure (mode ^ " validation failed: " ^ reason)
  in
  assert_validated "flat" "flat-output";
  (match E.flat_encode ~command:fake_pluc (fake_input "invalid") with
  | Error reason -> assert_failure ("invalid candidate did not emit: " ^ reason)
  | Ok bytes -> assert_bool "invalid candidate is nonempty" (Bytes.length bytes > 0));
  let invalid_result () =
    E.flat_encode_validated ~command:fake_pluc ~timeout_seconds:5.0
      (fake_input "invalid")
  in
  let invalid_a = invalid_result () in
  let invalid_b = invalid_result () in
  (match (invalid_a, invalid_b) with
  | Error reason_a, Error reason_b ->
      assert_equal reason_a reason_b;
      assert_equal
        "pluc flat validation failed (exit 1): Parse error: Extra data after program"
        reason_a
  | _ -> assert_failure "invalid nonempty candidate unexpectedly validated");
  (match
     E.flat_encode_validated ~command:fake_pluc ~timeout_seconds:0.03
       (fake_input "validator-timeout")
   with
  | Ok _ -> assert_failure "validator timeout unexpectedly validated"
  | Error reason -> assert_bool "validator timeout" (contains reason "timed out"));
  (match
     E.flat_encode_validated ~command:fake_pluc ~timeout_seconds:5.0
       (fake_input "validator-flood")
   with
  | Ok _ -> assert_failure "validator stdout output cap was not enforced"
  | Error reason -> assert_bool ("validator stdout output cap: " ^ reason) (contains reason "output limit"));
  (match
     E.flat_encode_validated ~command:fake_pluc ~timeout_seconds:5.0
       (fake_input "validator-flood-stderr")
   with
  | Ok _ -> assert_failure "validator stderr output cap was not enforced"
  | Error reason -> assert_bool ("validator stderr output cap: " ^ reason) (contains reason "output limit"));
  (match
     E.flat_encode_validated ~command:"/definitely/missing/pluc" "program 1.1.0\n"
   with
  | Ok _ -> assert_failure "missing validator command unexpectedly validated"
  | Error reason ->
      assert_bool "missing validator command is actionable" (contains reason "unavailable");
      assert_bool "missing validator command identifies Flat" (contains reason "flat"));
  assert_validated "flat" "flat-output"

let test_timeout_normalization _ =
  let started = Unix.gettimeofday () in
  let infinity_result =
    E.flat_encode ~command:fake_pluc ~timeout_seconds:Float.infinity
      (fake_input "flat")
  in
  let infinity_elapsed = Unix.gettimeofday () -. started in
  (match infinity_result with
  | Ok output -> assert_equal "flat-output" (Bytes.to_string output)
  | Error reason -> assert_failure ("infinity timeout was not usable: " ^ reason));
  assert_bool "infinity timeout test completed promptly" (infinity_elapsed < 1.0);
  let started = Unix.gettimeofday () in
  let nan_result =
    E.flat_encode ~command:fake_pluc ~timeout_seconds:Float.nan
      (fake_input "timeout-term")
  in
  let nan_elapsed = Unix.gettimeofday () -. started in
  (match nan_result with
  | Ok _ -> assert_failure "NaN timeout unexpectedly encoded"
  | Error reason -> assert_bool "NaN timeout" (contains reason "timed out"));
  assert_bool "NaN timeout test completed promptly" (nan_elapsed < 1.0);
  let started = Unix.gettimeofday () in
  let huge_result =
    E.flat_encode ~command:fake_pluc ~timeout_seconds:1e300
      (fake_input "flat")
  in
  let huge_elapsed = Unix.gettimeofday () -. started in
  (match huge_result with
  | Ok output -> assert_equal "flat-output" (Bytes.to_string output)
  | Error reason -> assert_failure ("huge timeout was not clamped safely: " ^ reason));
  assert_bool "huge timeout test completed promptly" (huge_elapsed < 1.0)

let test_configured_timeout_above_retired_clamp _ =
  (* adv0821 S7 / DEBT-SURF2 clamp wave: the runner used to hard-clamp every
     caller timeout to 5.0s while [measurement_tools] has defaulted to 20.0s
     since 2026-08-17 — every pluc budget was silently cut to 5s. The fake
     finishes just past the retired ceiling (5.5s); a 10s budget must now be
     respected and the encode must succeed. Under the old clamp this was
     killed at 5.0s and reported "timed out". *)
  match
    E.flat_encode ~command:fake_pluc ~timeout_seconds:10.0
      (fake_input "sleep-flat")
  with
  | Ok bytes ->
      assert_equal ~msg:"budget above the retired 5s clamp is respected"
        "flat-output" (Bytes.to_string bytes)
  | Error reason ->
      assert_failure ("configured timeout was clamped away: " ^ reason)

let test_deterministic_rendering _ =
  (* FAM-1 retirement (lane 88 r9): both measures fail identically with the
     retirement Error — determinism now pins the repeated refusal. *)
  let error_of label =
    match
      E.measure ~flagship:E.Fc03 ~scenario:label ~expected:E.Accept
        ~source:E.fc03_source ~fixture_data:(fc03_accept_data ())
    with
    | Ok _ -> assert_failure (label ^ ": retired source unexpectedly measured")
    | Error message -> message
  in
  let err_a = error_of "FC03\\nquote\"" in
  let err_b = error_of "FC03\\nquote\"" in
  assert_equal err_a err_b;
  assert_bool "retirement code" (contains err_a "[PASC-SURFACE-RETIRED]");
  assert_bool "retired at 1:1" (contains err_a ":1:1:")

let suite =
  "flagship-envelope"
  >::: [
         "FC01 accept/reject" >:: test_fc01_accept_reject;
         "FC03 accept/reject" >:: test_fc03_accept_reject;
         "FC01 public/direct source-map honesty" >:: test_fc01_public_direct_source_map_honesty;
         "FC03 public/direct source-map honesty" >:: test_fc03_public_direct_source_map_honesty;
         "parser and lower route" >:: test_parser_and_lower_route;
         "native artifact and sizes" >:: test_native_artifact_and_sizes;
         "FC05 unavailable" >:: test_fc05_unavailable;
         "source map validation" >:: test_source_map_validation;
         "missing artifact fields" >:: test_missing_artifact_fields;
         "malformed present map admission" >:: test_malformed_present_map_admission;
         "non-native and ceilings" >:: test_non_native_and_ceiling_api;
         "pluc runner and parsers" >:: test_pluc_runner_and_parsers;
         "validated Flat runner" >:: test_validated_flat_runner;
         "timeout normalization" >:: test_timeout_normalization;
         "configured timeout above retired 5s clamp"
         >:: test_configured_timeout_above_retired_clamp;
         "deterministic rendering" >:: test_deterministic_rendering;
       ]

let () = run_test_tt_main suite
