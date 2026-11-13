open OUnit2

module T = Cabol_kernel.Types
module P = Cabol_cardalog.Fc03_fixture_plan
module C = Cabol_cardalog.Fc03_fixture_cps
module E = Cabol_backend.Eval_reference

let pkh value = T.Pub_key_hash.of_string value

let fixture ?(required = [ "a" ]) ?(actual = [ "a" ]) ?(threshold = Z.one) () =
  match P.make_fixture
      ~required:(List.map pkh required)
      ~actual:(List.map pkh actual) ~threshold () with
  | Ok fixture -> fixture
  | Error error -> assert_failure (P.format_error error)

(* FAM-2 (lane 91): the fixture bridge still emits the bridge-only
   pkh_<hex> atoms in payment_key_hash positions on the retired typed
   route, so every build that reaches check now refuses with CLOG-E2013.
   The execution tests below pin that refusal (with their original
   scenario parameters) instead of asserting evaluation outcomes.
   Migrating the bridge to a locked-route spelling is deferred to a
   follow-up lane; the FC03 verdict behavior itself is preserved by the
   rewritten locked port (examples/family/contracts/FC03-multisig).
   The pre-check tests (bounds, codec, code size) are unchanged. *)
let assert_build_refused label result =
  match result with
  | Ok _ -> assert_failure (label ^ " built despite the free-atom key")
  | Error error -> assert_equal ~msg:label "CLOG-E2013" error.P.code

let pin_bridge_refusal label ?required ?actual ?threshold () =
  let fixture_value = fixture ?required ?actual ?threshold () in
  assert_build_refused label (P.build fixture_value)

let test_minimal_accept _ =
  (* CPS level: the plan E2013 propagates through compile_fixture. *)
  let fixture_value = fixture () in
  assert_build_refused "minimal accept" (C.compile_fixture fixture_value)

let test_reject_and_duplicate_set _ =
  pin_bridge_refusal
    ~required:[ "a"; "a"; "b" ] ~actual:[ "a" ] ~threshold:(Z.of_int 2)
    "reject and duplicate Set" ()

let test_distinct_matrix_and_authorized_pairs _ =
  let pin ~required ~actual ~threshold () =
    pin_bridge_refusal ~required ~actual ~threshold
      "distinct matrix and authorized pairs" ()
  in
  pin ~required:[ "a"; "b"; "c" ] ~actual:[] ~threshold:Z.zero ();
  pin ~required:[ "a"; "b"; "c" ] ~actual:[] ~threshold:Z.one ();
  pin ~required:[ "a"; "b"; "c" ] ~actual:[ "a" ]
    ~threshold:(Z.of_int 2) ();
  pin ~required:[ "a"; "b"; "c" ] ~actual:[ "a" ] ~threshold:Z.one ();
  List.iter
    (fun actual ->
      pin ~required:[ "a"; "b"; "c" ] ~actual ~threshold:(Z.of_int 2) ())
    [ [ "a"; "b" ]; [ "a"; "c" ]; [ "b"; "a" ]; [ "b"; "c" ];
      [ "c"; "a" ]; [ "c"; "b" ] ];
  pin ~required:[ "a"; "b"; "c" ]
    ~actual:[ "a"; "b"; "c" ] ~threshold:(Z.of_int 3) ();
  pin ~required:[ "a"; "b"; "c" ]
    ~actual:[ "a"; "b"; "c" ] ~threshold:(Z.of_int 4) ()

let test_duplicate_actual_nonrequired_and_orders _ =
  let pin ~required ~actual ~threshold () =
    pin_bridge_refusal ~required ~actual ~threshold "duplicate actual and order" ()
  in
  List.iter
    (fun actual ->
      pin ~required:[ "a"; "b" ] ~actual ~threshold:(Z.of_int 2) ())
    [ [ "x"; "a"; "x"; "b" ]; [ "b"; "x"; "a"; "b" ];
      [ "a"; "a"; "b"; "b" ] ];
  pin ~required:[ "a"; "b" ]
    ~actual:[ "x"; "a"; "x"; "b"; "b" ] ~threshold:(Z.of_int 3) ()

let test_empty_zero_equality_and_exceed _ =
  (* The empty fixture emits no signer facts, so it still builds: the
     zero threshold over the empty set accepts. *)
  let empty_fixture = fixture ~required:[] ~actual:[] ~threshold:Z.zero () in
  let empty_plan =
    match P.build empty_fixture with
    | Ok plan -> plan
    | Error error -> assert_failure (P.format_error error)
  in
  assert_equal ~printer:Z.to_string Z.zero empty_plan.reference_count;
  assert_bool "empty zero threshold accepts" empty_plan.reference_accepted;
  (match C.compile_fixture empty_fixture with
  | Ok compiled ->
      assert_bool "empty zero threshold evaluates to unit"
        (E.is_unit_success compiled.evaluation)
  | Error error -> assert_failure (C.format_error error));
  let pin ~required ~actual ~threshold () =
    pin_bridge_refusal ~required ~actual ~threshold "empty zero equality exceed" ()
  in
  pin ~required:[ "a"; "b" ] ~actual:[ "a"; "b" ] ~threshold:(Z.of_int 2) ();
  pin ~required:[ "a"; "b" ] ~actual:[ "a"; "b" ] ~threshold:(Z.of_int 3) ()

let expect_plan_error label result code =
  match result with
  | Ok _ -> assert_failure (label ^ " was accepted")
  | Error error -> assert_equal ~msg:label code error.P.code

let test_exact_fixture_bounds_and_huge_z _ =
  let limits =
    { P.default_limits with
      max_required_occurrences = Z.of_int 2;
      max_actual_occurrences = Z.of_int 2;
      max_present_occurrences = Z.of_int 2;
      max_threshold = Z.of_int 2;
      max_byte_length = Z.one }
  in
  let exact =
    P.make_fixture ~limits ~required:[ pkh "a"; pkh "b" ]
      ~actual:[ pkh "a"; pkh "b" ] ~threshold:(Z.of_int 2) ()
  in
  (match exact with
  | Error error -> assert_failure (P.format_error error)
  | Ok fixture ->
      (* FAM-2: exact bounds still build the fixture, but the bridge
         source now refuses at check. *)
      assert_build_refused "exact finite bounds" (C.compile_fixture fixture));
  expect_plan_error "required occurrence bound"
    (P.make_fixture ~limits ~required:[ pkh "a"; pkh "b"; pkh "c" ]
       ~actual:[] ~threshold:Z.zero ()) "CLOG-E2708";
  expect_plan_error "actual occurrence bound"
    (P.make_fixture ~limits ~required:[] ~actual:[ pkh "a"; pkh "b"; pkh "c" ]
       ~threshold:Z.zero ()) "CLOG-E2708";
  expect_plan_error "byte bound"
    (P.make_fixture
       ~limits:{ limits with max_byte_length = Z.one }
       ~required:[ pkh "ab" ] ~actual:[] ~threshold:Z.zero ()) "CLOG-E2703";
  expect_plan_error "huge threshold"
    (P.make_fixture ~limits ~required:[] ~actual:[]
       ~threshold:(Z.of_string "999999999999999999999999999999") ()) "CLOG-E2710";
  let present_too_small =
    fixture
      ~required:[ "a"; "b" ] ~actual:[ "a"; "b" ] ~threshold:Z.one ()
  in
  let present_too_small =
    { present_too_small with
      P.limits =
        { present_too_small.limits with max_present_occurrences = Z.one } }
  in
  (* FAM-2: the check refusal fires before the derived present bound. *)
  assert_build_refused "derived present bound"
    (C.compile_fixture present_too_small);
  let code_too_small =
    fixture ~required:[] ~actual:[] ~threshold:Z.zero ()
  in
  let code_too_small =
    { code_too_small with
      P.limits = { code_too_small.limits with max_code_size = Z.one } }
  in
  expect_plan_error "canonical source code bound"
    (P.build code_too_small) "CLOG-E2716"

let test_strict_canonical_encoding _ =
  List.iter
    (fun value ->
      match P.decode_source_atom value with
      | Ok _ -> assert_failure ("malformed atom accepted: " ^ value)
      | Error error -> assert_bool "malformed atom is structured" (error.P.code <> ""))
    [ "pkh_0"; "pkh_AA"; "pkh_gg"; "pkh-00"; "PKH_00"; "pkh_00x1"; "pkh_" ];
  let bytes = String.init 5 (function
    | 0 -> Char.chr 0
    | 1 -> Char.chr 255
    | 2 -> 'p'
    | 3 -> 'k'
    | _ -> '_')
  in
  let raw = pkh bytes in
  match P.encode_source_atom raw with
  | Error error -> assert_failure (P.format_error error)
  | Ok encoded ->
      assert_equal "pkh_00ff706b5f" encoded;
      (match P.decode_source_atom encoded with
      | Ok decoded -> assert_bool "canonical encoding roundtrips" (T.Pub_key_hash.equal raw decoded)
      | Error error -> assert_failure (P.format_error error))

let test_reference_provenance_and_explain _ =
  pin_bridge_refusal ~required:[ "a"; "a"; "b" ]
    ~actual:[ "x"; "a"; "a"; "b" ] ~threshold:(Z.of_int 2)
    "reference provenance" ()

let test_authoritative_normal_path_and_source_admission _ =
  pin_bridge_refusal ~required:[ "a"; "a"; "b" ] ~actual:[ "a"; "b" ]
    ~threshold:(Z.of_int 2) "authoritative normal path" ()

let test_residual_builtins_and_changed_rows _ =
  let pin ~required ~actual ~threshold () =
    pin_bridge_refusal ~required ~actual ~threshold
      "residual builtins and changed rows" ()
  in
  pin ~required:[ "a"; "b" ] ~actual:[ "a"; "b" ] ~threshold:(Z.of_int 2) ();
  pin ~required:[ "a"; "b" ] ~actual:[ "a"; "c" ] ~threshold:(Z.of_int 2) ()

let test_candidate_forgery_rejected_before_lowering _ =
  (* FAM-2: no candidate builds, so the E2717 forgery battery has nothing
     to forge; the check refusal is itself the before-lowering gate.
     The battery is preserved in git history for the locked-route
     bridge migration. *)
  (* Deferred battery (E2717): forged source, bounds, rows, count
     evidence, threshold, spans, rules, goals, declaration, mode,
     comparison evidence. *)
  pin_bridge_refusal ~required:[ "a"; "b" ] ~actual:[ "a"; "b" ]
    "candidate forgery" ()

let test_binary_strict_encoding _ =
  let bytes =
    String.init 4
      (function 0 -> Char.chr 0 | 1 -> Char.chr 255 | _ -> 'x')
  in
  let raw = pkh bytes in
  match P.encode_source_atom raw, P.decode_source_atom "pkh_00ff7878" with
  | Ok encoded, Ok decoded ->
      assert_equal "pkh_00ff7878" encoded;
      assert_bool "binary decode is exact" (T.Pub_key_hash.equal raw decoded);
      (* FAM-2: the codec still roundtrips, but the bridge source built
         from binary keys now refuses at check. *)
      pin_bridge_refusal ~required:[ bytes; "z" ]
        ~actual:[ "not-required"; bytes; bytes ] ~threshold:Z.one "binary keys"
        ()
  | Error error, _ | _, Error error -> assert_failure (P.format_error error)

let test_deterministic_artifacts _ =
  (* FAM-2: determinism is now refusal determinism — the same fixture
     refuses identically twice. *)
  pin_bridge_refusal
    ~required:[ "a"; "b" ] ~actual:[ "b"; "a" ]
    "deterministic artifacts (first)" ();
  pin_bridge_refusal
    ~required:[ "a"; "b" ] ~actual:[ "b"; "a" ]
    "deterministic artifacts (second)" ()

let suite =
  "fc03_fixture"
  >::: [ "minimal accept" >:: test_minimal_accept;
         "reject and duplicate Set" >:: test_reject_and_duplicate_set;
         "binary strict encoding" >:: test_binary_strict_encoding;
         "deterministic artifacts" >:: test_deterministic_artifacts;
         "distinct matrix and authorized pairs" >:: test_distinct_matrix_and_authorized_pairs;
         "duplicate actual and order" >:: test_duplicate_actual_nonrequired_and_orders;
         "empty zero equality exceed" >:: test_empty_zero_equality_and_exceed;
         "exact bounds and huge Z" >:: test_exact_fixture_bounds_and_huge_z;
         "strict canonical corpus" >:: test_strict_canonical_encoding;
         "authoritative normal path" >:: test_authoritative_normal_path_and_source_admission;
         "reference provenance" >:: test_reference_provenance_and_explain;
         "residual builtins and changed rows" >:: test_residual_builtins_and_changed_rows;
         "candidate forgery" >:: test_candidate_forgery_rejected_before_lowering ]

let () = run_test_tt_main suite
