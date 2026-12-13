(** Release-profile gate for compiler debug/test environment knobs.

    Profile-aware by construction: the same assertions run under [dune test]
    (dev: every knob below must read the live environment) and under
    [dune exec --profile release] (release: every gated knob must read as
    unset while ungated runtime/tool-path names still pass through).
    [Debug_env.is_release] selects the expected side, so the test cannot
    pass by assuming a profile. *)

open OUnit2
module D = Cabol_common.Debug_env

(** Every [CABOL_DEBUG_*] literal read anywhere under [src/], plus the
    non-prefixed behaviour/diagnostic knobs the gate covers. Kept in sync
    with [src/common/debug_env.ml] and audited by
    [scripts/verify_release_debug_env.sh], which fails if a [CABOL_DEBUG_*]
    literal appears in [src/] without being listed here. *)
let gated_names =
  [
    "CABOL_DEBUG_CBL84_GAPS";
    "CABOL_DEBUG_CIR_LABELS";
    "CABOL_DEBUG_CONT_MOVE_DISABLE";
    "CABOL_DEBUG_CONT_STATS";
    "CABOL_DEBUG_CPS_DISABLE";
    "CABOL_DEBUG_D2_DISABLE";
    "CABOL_DEBUG_DATUMNONE_DISABLE";
    "CABOL_DEBUG_NO_GATE";
    "CABOL_DEBUG_NO_SHARED_TAIL_THREAD";
    "CABOL_DEBUG_NO_SWEEP";
    "CABOL_DEBUG_OPERAND_KIND";
    "CABOL_DEBUG_P4_ROUNDTRIP_KEEP";
    "CABOL_DEBUG_PERFORM_CALL_BUDGET";
    "CABOL_DEBUG_PERFORM_CALLS";
    "CABOL_DEBUG_PERFORM_PUNTS";
    "CABOL_DEBUG_PERFORM_SIZES";
    "CABOL_DEBUG_REFUSAL_SITE";
    "CABOL_DEBUG_SHARED_TAIL";
    "CABOL_DEBUG_SHARED_TAIL_CHUNK";
    "CABOL_DEBUG_SOURCEMAP";
    "CABOL_DEBUG_STRUCT_NET";
    "CABOL_DEBUG_SWEEP_FAIL";
    "CABOL_DEBUG_UPLC_DISABLE";
    "CABOL_DEBUG_UPLC_SHARE_STATS";
    "CABOL_DEBUG_VETO";
    (* Non-prefixed compiler knobs covered by the gate. *)
    "CABOL_TOTALITY_TRACE";
    "CABOL_TOTALITY_TRACE_TERMS";
    "CABOL_BETA2_KEEPER_LOG";
    "CABOL_CARDALOG_PUBLIC_PROFILE_TESTING";
    "CABOL_CARDALOG_TEST_FAIL_MANIFEST";
    "CABOL_CARDALOG_TEST_FAIL_RENAME_AT";
    "CABOL_CARDALOG_TEST_FAIL_VALIDATION";
    "CABOL_PHASE_TIMINGS";
    "LANE90_DUMP_ELIDABLE";
  ]

(** Runtime/tool-path names that must pass through untouched in every
    profile (representative sample across the Midnight, serializer, and OS
    surfaces). *)
let ungated_names =
  [
    "CABOL_MIDNIGHT_PROFILE";
    "CABOL_MIDNIGHT_STATE_DIR";
    "CABOL_MIDNIGHT_RUNTIME_RUNNER";
    "CABOL_MIDNIGHT_INSTALLED_TOOLS";
    "CABOL_MIDNIGHT_TOOL_TIMEOUT_SECONDS";
    "CABOL_MIDNIGHT_PHASE_TIMINGS";
    "KARDA_TOOLING_SERIALIZER";
    "CABOL_LSP_LOG";
    "CABOL_VERIFY_UNGATED_SENTINEL";
  ]

(** Query [Debug_env] under a controlled environment without mutating the
    test process environment (OUnit2 fails tests whose environment
    changes): fork a child, [putenv] there, and marshal the three answers
    back through a temp file. Same [Unix.fork] discipline as the
    [CABOL_DEBUG_PERFORM_CALL_BUDGET] regression tests. *)
let query_in_child name value =
  let path = Filename.temp_file "debug_env_" ".txt" in
  (match Unix.fork () with
  | 0 ->
      Unix.putenv name value;
      let oc = open_out path in
      (try
         let show = function None -> "None" | Some v -> "Some:" ^ v in
         Printf.fprintf oc "%s\n%b\n%b\n" (show (D.get_opt name))
           (D.is_set name) (D.is_enabled name);
         close_out oc
       with _ ->
           close_out_noerr oc;
           exit 2);
      exit 0
  | pid ->
      let _, status = Unix.waitpid [] pid in
      (match status with
      | Unix.WEXITED 0 -> ()
      | Unix.WEXITED n ->
          assert_failure
            (Printf.sprintf "child for %s exited %d" name n)
      | _ -> assert_failure ("child for " ^ name ^ " killed")));
  let ic = open_in path in
  let lines =
    try
      let a = input_line ic in
      let b = input_line ic in
      let c = input_line ic in
      close_in ic;
      [ a; b; c ]
    with exn ->
      close_in_noerr ic;
      raise exn
  in
  Sys.remove path;
  lines

let test_is_gated_classification _ =
  List.iter
    (fun name ->
      assert_bool
        ("expected gated: " ^ name)
        (D.is_gated name))
    gated_names;
  List.iter
    (fun name ->
      assert_bool ("expected ungated: " ^ name) (not (D.is_gated name)))
    ungated_names

let test_get_opt_honours_profile _ =
  List.iter
    (fun name ->
      match query_in_child name "1" with
      | [ got; _; _ ] ->
          assert_equal ~msg:("get_opt " ^ name)
            ~printer:(fun s -> s)
            (if D.is_release then "None" else "Some:1")
            got
      | _ -> assert_failure ("bad child reply for " ^ name))
    gated_names

let test_get_opt_passthrough _ =
  List.iter
    (fun name ->
      match query_in_child name "probe-value" with
      | [ got; _; _ ] ->
          assert_equal ~msg:("passthrough " ^ name)
            ~printer:(fun s -> s)
            "Some:probe-value" got
      | _ -> assert_failure ("bad child reply for " ^ name))
    ungated_names

let test_predicates_agree _ =
  List.iter
    (fun name ->
      match query_in_child name "1" with
      | [ got; is_set; is_enabled ] ->
          assert_equal
            ~msg:("is_set agrees " ^ name)
            (got <> "None") (is_set = "true");
          assert_equal
            ~msg:("is_enabled agrees " ^ name)
            (got = "Some:1") (is_enabled = "true")
      | _ -> assert_failure ("bad child reply for " ^ name))
    (gated_names @ ungated_names)

let test_release_flag_is_bool _ =
  (* Trivially true; documents that the suite branches on the compiled-in
     profile flag rather than assuming one. *)
  assert_bool "is_release is a bool" (D.is_release = true || D.is_release = false)

let suite =
  "debug_env"
  >::: [
         "is_gated classification" >:: test_is_gated_classification;
         "get_opt honours profile" >:: test_get_opt_honours_profile;
         "get_opt passthrough" >:: test_get_opt_passthrough;
         "predicates agree" >:: test_predicates_agree;
         "release flag is bool" >:: test_release_flag_is_bool;
       ]

let () = run_test_tt_main suite
