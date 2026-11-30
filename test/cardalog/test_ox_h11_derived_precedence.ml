(** OX-H11 remediation — CLOG-LC2-E-DERIVED must not fire on over-broad
    recursive shapes. New regressions only; does not edit H11 suite. *)

open OUnit2

module B = Cabol_cardalog.Bounded_auth_plan
module Tooling = Cabol_cardalog.Cardalog_tooling
module Diag = Cabol_backend.Diagnostic

let project_root =
  let rec loop directory =
    if Sys.file_exists (Filename.concat directory "dune-project") then directory
    else
      let parent = Filename.dirname directory in
      if parent = directory then failwith "could not find project root"
      else loop parent
  in
  loop (Filename.dirname Sys.executable_name)

let fixture =
  Filename.concat project_root "test/cardalog/fixtures/lc2_bounded_auth.clog"

let read path =
  let ic = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in_noerr ic)
    (fun () -> really_input_string ic (in_channel_length ic))

let write_file path contents =
  let channel = open_out_bin path in
  Fun.protect
    ~finally:(fun () -> close_out_noerr channel)
    (fun () -> output_string channel contents)

let with_temp_source ~prefix source f =
  let path = Filename.temp_file prefix ".clog" in
  Fun.protect
    ~finally:(fun () -> try Sys.remove path with _ -> ())
    (fun () ->
      write_file path source;
      f path)

let wrong_derived_head_source source =
  Str.global_replace (Str.regexp "authorized_now(Key) :-") "allow_member(Key) :-"
    source

let replace_all old_text new_text source =
  Str.global_replace (Str.regexp_string old_text) new_text source

let renamed_family_source source =
  source
  |> replace_all "allow_member" "candidate_pool"
  |> replace_all "blocked_member" "vetoed_key"
  |> replace_all "authorized_now" "accepted_key"

let renamed_wrong_derived_head_source source =
  renamed_family_source source
  |> replace_all "accepted_key(Key) :-" "candidate_pool(Key) :-"

let remove_all lines source =
  List.fold_left (fun text line -> replace_all line "" text) source lines

(** Reviewer mutant: wrong derived head PLUS a second tx_signatory positive. *)
let extra_signatory_mutant_source source =
  let wrong = wrong_derived_head_source source in
  Str.global_replace (Str.regexp "not blocked_member(Key).")
    "not blocked_member(Key), tx_signatory(Key)." wrong

(** Printable 28-byte padded names, as validated 56-hex (see fixture header). *)
let alice_hex =
  "616c6963655f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f"

let bob_hex =
  "626f625f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f"

let carol_hex =
  "6361726f6c5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f"

let renamed_near_misses source =
  let wrong = renamed_wrong_derived_head_source source in
  [
    ( "extra declaration",
      wrong ^ "\npred audit_key(payment_key_hash::out) is semidet.\n" );
    ("extra query", wrong ^ "\n?- candidate_pool(\"" ^ alice_hex ^ "\").\n");
    ( "unused intended-derived fact",
      wrong ^ "\naccepted_key(\"" ^ alice_hex ^ "\").\n" );
    ( "missing self-head facts",
      remove_all
        [
          "candidate_pool(\"" ^ alice_hex ^ "\").";
          "candidate_pool(\"" ^ bob_hex ^ "\").";
          "candidate_pool(\"" ^ carol_hex ^ "\").";
        ]
        wrong );
    ( "wrong intended-derived signature",
      replace_all
        "pred accepted_key(payment_key_hash::out) is semidet."
        "pred accepted_key(payment_key_hash::out) is nondet." wrong );
    ( "extra positive",
      replace_all "not vetoed_key(Key)."
        "not vetoed_key(Key), tx_signatory(Key)." wrong );
  ]

let assert_span ~label ~line ~column ~end_line ~end_column
    (span : Cabol_cardalog.Syntax.span) =
  assert_equal ~msg:(label ^ " line_start") line span.start_pos.line;
  assert_equal ~msg:(label ^ " column_start") column span.start_pos.column;
  assert_equal ~msg:(label ^ " line_end") end_line span.end_pos.line;
  assert_equal ~msg:(label ^ " column_end") end_column span.end_pos.column

let tooling_phase_of = function
  | B.Parse -> Tooling.Phase_parse
  | B.Checked -> Tooling.Phase_checked
  | B.Planner -> Tooling.Phase_planner
  | B.Recursion -> Tooling.Phase_recursion
  | B.Specialization -> Tooling.Phase_specialization
  | B.Bounded_auth -> Tooling.Phase_bounded_auth

let origin_of_structured (err : B.structured_error) =
  let failure : Tooling.compile_failure =
    {
      phase = tooling_phase_of err.phase;
      code = err.code;
      span = err.span;
      message = err.message;
    }
  in
  match Tooling.compile_failure_diagnostics failure with
  | [ d ] -> d.origin
  | _ -> assert_failure "expected one compile_failure diagnostic"

let test_intended_wrong_derived_head_still_derived _ =
  let source = wrong_derived_head_source (read fixture) in
  match B.build_structured ~filename:fixture source with
  | Ok _ -> assert_failure "wrong derived head must refuse"
  | Error err ->
      assert_equal ~printer:Fun.id "CLOG-LC2-E-DERIVED" err.code;
      assert_equal ~msg:"phase Bounded_auth" B.Bounded_auth err.phase;
      assert_equal ~msg:"origin Lowering" Diag.Lowering
        (origin_of_structured err);
      assert_span ~label:"derived" ~line:13 ~column:1 ~end_line:13 ~end_column:52
        err.span;
      let stripped = B.error_of_structured err in
      assert_equal ~printer:Fun.id err.code stripped.code;
      assert_equal err.span stripped.span;
      assert_equal err.message stripped.message

let test_extra_signatory_mutant_is_e2815 _ =
  let source = extra_signatory_mutant_source (read fixture) in
  match B.build_structured ~filename:fixture source with
  | Ok _ -> assert_failure "extra-signatory mutant must refuse"
  | Error err ->
      assert_equal ~printer:Fun.id "CLOG-E2815" err.code;
      assert_equal ~msg:"phase Recursion" B.Recursion err.phase;
      assert_equal ~msg:"origin Domain" Diag.Domain (origin_of_structured err);
      assert_span ~label:"e2815" ~line:13 ~column:1 ~end_line:13 ~end_column:52
        err.span

let test_renamed_wrong_derived_head_still_derived _ =
  let source = renamed_wrong_derived_head_source (read fixture) in
  match B.build_structured ~filename:fixture source with
  | Ok _ -> assert_failure "renamed wrong derived head must refuse"
  | Error err ->
      assert_equal ~printer:Fun.id "CLOG-LC2-E-DERIVED" err.code;
      assert_equal ~msg:"phase Bounded_auth" B.Bounded_auth err.phase;
      assert_equal ~msg:"origin Lowering" Diag.Lowering
        (origin_of_structured err)

let test_renamed_structural_near_misses_are_e2815 _ =
  List.iter
    (fun (label, source) ->
      match B.build_structured ~filename:fixture source with
      | Ok _ -> assert_failure (label ^ " unexpectedly compiled")
      | Error err ->
          assert_equal ~msg:label ~printer:Fun.id "CLOG-E2815" err.code;
          assert_equal ~msg:(label ^ " phase") B.Recursion err.phase;
          assert_equal ~msg:(label ^ " origin") Diag.Domain
            (origin_of_structured err))
    (renamed_near_misses (read fixture))

let test_owned_checker_and_planner_failures_dominate _ =
  let checked_source =
    "pred tx_signatory(payment_key_hash::out) is nondet.\n\
     pred path(payment_key_hash::out) is semidet.\n\
     path(Key) :- tx_signatory(Key), assert(Key).\n"
  in
  let planner_source =
    "pred tx_signatory(payment_key_hash::out) is nondet.\n\
     pred path(payment_key_hash::out) is semidet.\n\
     path(Key) :- tx_signatory(Key), not path(Key).\n"
  in
  List.iter
    (fun (label, source, code, phase) ->
      match B.build_structured ~filename:fixture source with
      | Ok _ -> assert_failure (label ^ " unexpectedly compiled")
      | Error err ->
          assert_equal ~msg:(label ^ " code") ~printer:Fun.id code err.code;
          assert_equal ~msg:(label ^ " phase") phase err.phase)
    [
      ("checked", checked_source, "CLOG-E2812", B.Checked);
      ("planner", planner_source, "CLOG-E2201", B.Planner);
    ]

let test_extra_signatory_mutant_public_tooling_no_artifacts _ =
  (* Lane 94 r25 (ADDENDUM 12(3)(7)): the bounded-auth route is retired,
     so the public tooling entry refuses the mutant with the located
     CLOG-SURFACE-RETIRED diagnostic. The E2815 recursion refusal itself
     is still pinned at the plan level by
     test_extra_signatory_mutant_is_e2815; this cell keeps the entry's
     no-artifact contract at the same strength. *)
  let source = extra_signatory_mutant_source (read fixture) in
  with_temp_source ~prefix:"ox_h11_der_mut_" source (fun path ->
      let uplc = Filename.chop_extension path ^ ".uplc" in
      let map = uplc ^ ".map" in
      List.iter (fun p -> try Sys.remove p with _ -> ()) [ uplc; map ];
      (match Tooling.compile_bounded_auth_structured ~params_sidecar:None ~input_file:path with
       | Ok _ -> assert_failure "mutant must not compile"
       | Error failure ->
           assert_equal ~printer:Fun.id "CLOG-SURFACE-RETIRED" failure.code;
           assert_equal Tooling.Phase_parse failure.phase);
      assert_bool "no uplc artifact" (not (Sys.file_exists uplc));
      assert_bool "no map artifact" (not (Sys.file_exists map)))

let suite =
  "ox-h11-derived-precedence"
  >::: [
         "intended wrong derived head remains CLOG-LC2-E-DERIVED"
         >:: test_intended_wrong_derived_head_still_derived;
         "extra tx_signatory mutant is CLOG-E2815 Recursion/Domain"
         >:: test_extra_signatory_mutant_is_e2815;
         "renamed structural wrong head remains CLOG-LC2-E-DERIVED"
         >:: test_renamed_wrong_derived_head_still_derived;
         "renamed structural near misses are CLOG-E2815"
         >:: test_renamed_structural_near_misses_are_e2815;
         "owned checker and planner failures dominate"
         >:: test_owned_checker_and_planner_failures_dominate;
         "extra tx_signatory mutant tooling refuses without artifacts"
         >:: test_extra_signatory_mutant_public_tooling_no_artifacts;
       ]

let () = run_test_tt_main suite
