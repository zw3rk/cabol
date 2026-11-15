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

let measure flagship scenario expected source data =
  assert_ok scenario
    (E.measure ~flagship ~scenario ~expected ~source ~fixture_data:data)

let artifact_of_outcome label outcome =
  assert_bool (label ^ ": no error diagnostics")
    (not
       (Cabol_backend.Diagnostic.has_error
          outcome.Cabol_backend.Compile.diagnostics));
  match outcome.Cabol_backend.Compile.artifacts with
  | Some artifact -> artifact
  | None -> assert_failure (label ^ ": no artifact")

let assert_source_map_honesty label flagship source data =
  let public =
    artifact_of_outcome (label ^ " public")
      (Cabol_pascard.Pascard.compile_source source)
  in
  (match public.source_map_v3 with
  | Some map -> (
      match E.validate_source_map_v3 map with
      | Ok metrics ->
          assert_bool (label ^ ": decoded VLQ segments")
            (metrics.decoded_vlq_segments > 0)
      | Error reason -> assert_failure (label ^ ": source map invalid: " ^ reason))
  | None -> assert_failure (label ^ ": v2 public route missing source map"));
  match E.measure ~flagship ~scenario:(label ^ " measure") ~expected:E.Accept
          ~source ~fixture_data:data with
  | Error message -> assert_failure (label ^ ": measure: " ^ message)
  | Ok (E.Unavailable_report report) -> assert_failure (label ^ ": " ^ report.reason)
  | Ok (E.Native_report report) ->
      (match report.artifact.source_map with
      | E.Source_map_present metrics ->
          assert_bool (label ^ ": measure map segments")
            (metrics.decoded_vlq_segments > 0)
      | E.Source_map_unavailable _ ->
          assert_failure (label ^ ": measure route missing source map")
      | E.Source_map_invalid reason -> assert_failure reason)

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

let contains text needle =
  let rec loop index =
    if index + String.length needle > String.length text then false
    else if String.sub text index (String.length needle) = needle then true
    else loop (index + 1)
  in
  if String.length needle = 0 then true else loop 0

let metric_value = function
  | E.Measured_bytes n -> string_of_int n
  | E.Unavailable_bytes reason -> "unavailable(" ^ reason ^ ")"

let cost_value = function
  | E.Measured_cost { cpu; memory } ->
      Printf.sprintf "measured(cpu=%d,mem=%d)" cpu memory
  | E.Uncosted reason -> "uncosted(" ^ reason ^ ")"

let report_baseline label = function
  | E.Unavailable_report report ->
      Printf.printf "%s availability=unavailable reason=%s\n%!" label
        report.reason
  | E.Native_report report ->
      let artifact = report.artifact in
      Printf.printf
        "%s pretty=%s compact=%s flat=%s double_cbor=%s source_map=%s cost=%s \
         ceilings=(%d,%d,%d,%d)\n%!"
        label (metric_value artifact.pretty_text_bytes)
        (metric_value artifact.compact_text_bytes)
        (metric_value artifact.flat_bytes)
        (metric_value artifact.double_cbor_bytes)
        (match artifact.source_map with
        | E.Source_map_present metrics ->
            Printf.sprintf "present(%d,%d,%d,%d)" metrics.byte_count
              metrics.source_count metrics.name_count metrics.decoded_vlq_segments
        | E.Source_map_unavailable reason -> "unavailable(" ^ reason ^ ")"
        | E.Source_map_invalid reason -> "invalid(" ^ reason ^ ")")
        (cost_value report.cost) report.ceilings.pretty_text
        report.ceilings.compact_text report.ceilings.flat
        report.ceilings.double_cbor

let assert_agreement expected report =
  match report with
  | E.Native_report report ->
      assert_equal ~msg:"expected/observed agreement" true report.agreement;
      assert_equal ~msg:"expected value" expected report.expected
  | E.Unavailable_report report -> assert_failure report.reason

let test_fc01_accept_reject _ =
  let accept =
    measure E.Fc01 "FC01-accept" E.Accept E.fc01_source (fc01_accept_data ())
  in
  let reject =
    measure E.Fc01 "FC01-reject" E.Reject E.fc01_source (fc01_reject_data ())
  in
  report_baseline "FC01-accept" accept;
  report_baseline "FC01-reject" reject;
  assert_agreement E.Accept accept;
  assert_agreement E.Reject reject

let test_fc03_accept_reject _ =
  let accept =
    measure E.Fc03 "FC03-accept" E.Accept E.fc03_source (fc03_accept_data ())
  in
  let reject =
    measure E.Fc03 "FC03-reject" E.Reject E.fc03_source (fc03_reject_data ())
  in
  report_baseline "FC03-accept" accept;
  report_baseline "FC03-reject" reject;
  assert_agreement E.Accept accept;
  assert_agreement E.Reject reject

let test_fc01_public_direct_source_map_honesty _ =
  assert_source_map_honesty "FC01" E.Fc01 E.fc01_source (fc01_accept_data ())

let test_fc03_public_direct_source_map_honesty _ =
  assert_source_map_honesty "FC03" E.Fc03 E.fc03_source (fc03_accept_data ())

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
  let report =
    measure E.Fc01 "FC01-artifact" E.Accept E.fc01_source (fc01_accept_data ())
  in
  match report with
  | E.Unavailable_report report -> assert_failure report.reason
  | E.Native_report report ->
      assert_equal "canonical-v2-menhir" report.route;
      assert_equal "residual" report.residual_mode;
      assert_equal "[RESIDUAL-SC]" report.residual_stamp;
      let positive = function
        | E.Measured_bytes n -> assert_bool "size positive" (n > 0)
        | E.Unavailable_bytes _ -> ()
      in
      positive report.artifact.pretty_text_bytes;
      positive report.artifact.compact_text_bytes;
      positive report.artifact.flat_bytes;
      positive report.artifact.double_cbor_bytes;
      let[@warning "-26"] within_or_unavailable = function
        | E.Within_ceiling | E.Ceiling_unavailable _ -> ()
        | E.Ceiling_exceeded { observed; ceiling } ->
            assert_failure
              (Printf.sprintf "native metric exceeded ceiling (%d > %d)" observed
                 ceiling)
      in
      (* Surface retirement (2026-08-27): v2 Menhir canonical route is the
         public default; artifact sizes rebased on the gated FC01 v2 program.
         Ceilings remain the historical ledger-budget probes — exceedance is
         pinned to the measured observation, not relaxed. The canonical
         bounds/provenance composition updates only the exact observations;
         these same historical ceilings were already exceeded before it. *)
      (* PV11b pair-case, 2026-10-19: one-branch cases render larger
         than the builtin calls they replace: compact 47,056 -> 48,541,
         flat 1,038 -> 1,071, cbor 1,044 -> 1,077.
         PV11b-r2 destructuring, 2026-10-20: binder cases replace whole
         call sites, so artifacts shrink again: pretty 62,703 -> 62,259,
         compact 48,541 -> 45,999, flat 1,071 -> 1,026, cbor 1,077 -> 1,032.
         O3 bool-case delay elision, 2026-10-25: force over Bool case
         with all-delay branches elided: pretty 62,259 -> 35,023,
         compact 45,999 -> 27,843, flat 1,026 -> 676,
         cbor 1,032 -> 682.
         Cost-exp run 4 (one-compare), 2026-10-25: pretty 35,023 ->
         36,833 (O3 factoring reshuffle around the single compare),
         compact 27,843 -> 27,239, flat 676 -> 653, cbor 682 -> 659.
         O3 choosedata kind-test, 2026-10-25: kind tests become
         real 6-argument chooseData: pretty 35,023 -> 34,219,
         compact 27,843 -> 27,615, flat 676 -> 661,
         cbor 682 -> 667.
         Merge, 2026-10-25: pretty 35,023 -> 36,077, compact 27,843 ->
         27,011, flat 676 -> 638, cbor 682 -> 644 (one-compare +
         choosedata combined; the single-compare reshuffle dominates the
         pretty size).
         O3 beta2 post-single-shot round, 2026-10-26: beta-redexes
         with variable arguments inline, so artifacts shrink again:
         pretty 36,077 -> 27,571 (back within the 30,000 ceiling),
         compact 27,011 -> 22,297, flat 638 -> 597 (within the 600
         ceiling), cbor 644 -> 603 (within the 620 ceiling).
         O3 beta2 span keeper, 2026-10-26: surviving binders carry
         declared (a4g_ elaborator) names instead of pv11_pair_*,
         so the compact text grows 22,297 -> 24,385 while flat
         stays 597 (names cost 0 bytes in flat UPLC). *)
      (* Lane 48r2 (null-proven shared gate + S3 nested payload
         checks): the gate prefix grows, so FC01 pretty 30,000-within ->
         31,275 over the historical 30,000 probe. Pinned, not relaxed.
         Lane 48r3 (N1 kind guards + B2 TxInfo envelope + B3 always-payload):
         pretty 31,275 -> 31,987. Pinned, not relaxed.
         Merge 5230762c5 (lane 48r6): pretty 31,987 -> 32,087 — the FAM-2
         declared ben const on top of the lane-48 gate prefix; compact below
         moves by the same const cost, flat/double-CBOR re-measured below.
         Pinned, not relaxed.
         Lane 97 (paid-sum dedup fix, 2026-11-14): the seen-list/dup-walk
         removal shrinks the ValuePaidToAtLeast fold, so FC01 pretty
         32,087 -> 28,119, back within the historical 30,000 probe.
         Pinned (within), not relaxed: the ceiling itself is unchanged. *)
      (match report.ceiling_checks.pretty_text with
       | E.Within_ceiling -> ()
       | other ->
           assert_failure
             (Printf.sprintf
                "FC01 pretty ceiling status changed (re-pin deliberately): %s"
                (match other with
                 | E.Within_ceiling -> "within"
                 | E.Ceiling_unavailable _ -> "unavailable"
                 | E.Ceiling_exceeded { observed; ceiling } ->
                     Printf.sprintf "exceeded %d > %d" observed ceiling)));
      (* Lane 48r2: FC01 compact 24,385 -> 24,633 over the 5,000 probe.
         Lane 48r3: compact 24,633 -> 24,983. Pinned, not relaxed. *)
      (* FAM-2 (user decision 2026-11-03): the declared ben const grows
         the compact text 24385 -> 24485; the historical 5000 ceiling
         is still exceeded, pinned to the new observation. *)
      (* Merge 5230762c5 (lane 48r6): compact 24,983 -> 25,083 — the FAM-2
         declared ben const adds the same 100 chars main measured ungated
         (24,385 -> 24,485) on top of the lane-48 gate prefix. Pinned, not
         relaxed. *)
      (* Lane 97 (paid-sum dedup fix, 2026-11-14): compact 25,083 -> 21,627,
         still over the historical 5,000 probe. Pinned, not relaxed. *)
      (match report.ceiling_checks.compact_text with
       | E.Ceiling_exceeded { observed = 21627; ceiling = 5000 } -> ()
       | other ->
           assert_failure
             (Printf.sprintf
                "FC01 compact ceiling status changed (re-pin deliberately): %s"
                (match other with
                 | E.Within_ceiling -> "within"
                 | E.Ceiling_unavailable _ -> "unavailable"
                 | E.Ceiling_exceeded { observed; ceiling } ->
                     Printf.sprintf "exceeded %d > %d" observed ceiling)));
      (* Lane 48r2: FC01 flat 600-within -> 605 over the 600 probe.
         Pinned, not relaxed.
         Lane 48r3: flat 605 -> 636 over the 600 probe. Pinned, not
         relaxed. *)
      (* FAM-2 (user decision 2026-11-03): the declared ben const grows
         the flat bytes past the historical 600 ceiling; exceedance is
         pinned to the measured observation, not relaxed. *)
      (* Merge 5230762c5 (lane 48r6): flat 636 -> 686 — the FAM-2 declared
         ben const on top of the lane-48 gate prefix (main measured 647
         ungated). Pinned, not relaxed. *)
      (* Lane 97 (paid-sum dedup fix, 2026-11-14): flat 686 -> 632, still
         over the historical 600 probe. Pinned, not relaxed. *)
      (match report.ceiling_checks.flat with
       | E.Ceiling_exceeded { observed = 632; ceiling = 600 } -> ()
       | other ->
           assert_failure
             (Printf.sprintf
                "FC01 flat ceiling status changed (re-pin deliberately): %s"
                (match other with
                 | E.Within_ceiling -> "within"
                 | E.Ceiling_unavailable _ -> "unavailable"
                 | E.Ceiling_exceeded { observed; ceiling } ->
                     Printf.sprintf "exceeded %d > %d" observed ceiling)));
      (* Lane 48r3: FC01 double-CBOR 620-within -> 642 over the 620 probe.
         Pinned, not relaxed. *)
      (* FAM-2 (user decision 2026-11-03): the declared ben const grows
         the double-CBOR bytes past the historical 620 ceiling; pinned,
         not relaxed. *)
      (* Merge 5230762c5 (lane 48r6): double-CBOR 642 -> 692 — the FAM-2
         declared ben const on top of the lane-48 gate prefix (main measured
         653 ungated). Pinned, not relaxed. *)
      (* Lane 97 (paid-sum dedup fix, 2026-11-14): double-CBOR 692 -> 638,
         still over the historical 620 probe. Pinned, not relaxed. *)
      (match report.ceiling_checks.double_cbor with
       | E.Ceiling_exceeded { observed = 638; ceiling = 620 } -> ()
       | other ->
           assert_failure
             (Printf.sprintf
                "FC01 double-CBOR ceiling status changed (re-pin deliberately): %s"
                (match other with
                 | E.Within_ceiling -> "within"
                 | E.Ceiling_unavailable _ -> "unavailable"
                 | E.Ceiling_exceeded { observed; ceiling } ->
                     Printf.sprintf "exceeded %d > %d" observed ceiling)));
      (match report.artifact.source_map with
      | E.Source_map_present metrics ->
          assert_bool "v2 source map segments" (metrics.decoded_vlq_segments > 0)
      | E.Source_map_unavailable reason ->
          assert_failure ("v2 route missing source map: " ^ reason)
      | E.Source_map_invalid reason -> assert_failure reason);
      (match report.cost with
      | E.Measured_cost { cpu; memory } ->
          assert_bool "pluc CPU positive" (cpu > 0);
          assert_bool "pluc memory positive" (memory > 0);
          assert_equal (Some "0.2.0") report.pluc_version;
          assert_equal "1.1.0" report.supported_plc_target;
          assert_equal "spending" report.purpose;
          assert_bool "fixture Data argument" (String.length report.fixture_script_context_data > 20)
      | E.Uncosted reason -> assert_bool "uncosted reason" (String.length reason > 0))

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
  let outcome = Cabol_pascard.Pascard.compile_source E.fc01_source in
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
  let outcome = Cabol_pascard.Pascard.compile_source E.fc01_source in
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
  let report =
    measure E.Fc03 "FC03\\nquote\"" E.Accept E.fc03_source (fc03_accept_data ())
  in
  let repeated =
    measure E.Fc03 "FC03\\nquote\"" E.Accept E.fc03_source (fc03_accept_data ())
  in
  let json_a = E.to_json report in
  let json_b = E.to_json report in
  let json_c = E.to_json repeated in
  let text_a = E.to_text report in
  let text_b = E.to_text report in
  let text_c = E.to_text repeated in
  assert_equal json_a json_b;
  assert_equal json_a json_c;
  assert_equal text_a text_b;
  assert_equal text_a text_c;
  assert_bool "escaped JSON quote" (contains json_a "\\\"");
  assert_bool "escaped JSON newline" (contains json_a "\\n");
  assert_bool "escaped text quote" (contains text_a "\\\\\"");
  assert_bool "escaped text renderer" (String.length text_a > 0)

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
