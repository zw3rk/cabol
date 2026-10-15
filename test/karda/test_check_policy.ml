(* Karda check-class directives on the locked vesting route. *)

open OUnit2

module CP = Cabol_common.Check_policy
module Surface = Cabol_karda.Surface

let fixture =
  let root =
    match Sys.getenv_opt "KARDA_WORKSPACE_ROOT" with
    | Some root -> root
    | None -> Sys.getcwd ()
  in
  Filename.concat root "test/family/locked_fc01/family_vesting_claim.karda"

let read path = In_channel.with_open_text path In_channel.input_all

let contains hay needle =
  let n = String.length needle in
  let rec go i =
    if i + n > String.length hay then false
    else if String.sub hay i n = needle then true
    else go (i + 1)
  in
  if n = 0 then true else go 0

let diag_text diags =
  String.concat "\n"
    (List.map Cabol_backend.Diagnostic.to_string diags)

let uplc_of outcome =
  match outcome.Cabol_backend.Compile.artifacts with
  | Some arts
    when not
           (Cabol_backend.Diagnostic.has_error
              outcome.Cabol_backend.Compile.diagnostics) ->
      arts.Cabol_backend.Backend_artifacts.uplc_text
  | _ ->
      assert_failure
        ("compile failed: "
        ^ diag_text outcome.Cabol_backend.Compile.diagnostics)

let compile ~path src =
  try Ok (Surface.compile_auto ~path src)
  with Invalid_argument message -> Error message

let policy_off name =
  match CP.add_unchecked CP.empty_cli name with
  | Error msg -> assert_failure msg
  | Ok cli -> CP.merge ~cli ~source:[]

let prepend line src = line ^ "\n" ^ src

let test_source_directive _ =
  let src = prepend "unchecked:`ledgerContext;" (read fixture) in
  match
    Surface.resolve_check_policy ~filename:"file.karda" src CP.empty_cli
  with
  | Error text -> assert_failure text
  | Ok (policy, refusal) ->
      assert_equal None refusal;
      assert_bool "ledger off" (not policy.CP.ledger_context);
      assert_bool "fault stays" policy.CP.fault_guards;
      assert_bool "purpose stays" policy.CP.purpose;
      let lines = CP.warning_lines policy in
      assert_equal ~printer:string_of_int 1 (List.length lines);
      assert_bool "location" (contains (List.hd lines) "file.karda:1:1");
      assert_bool "class" (contains (List.hd lines) "ledger-context")

let test_unknown_class _ =
  match
    Surface.resolve_check_policy ~filename:"bad.karda" "unchecked:`nope;"
      CP.empty_cli
  with
  | Ok _ -> assert_failure "unknown class was accepted"
  | Error text ->
      assert_bool "ledger" (contains text "ledgerContext");
      assert_bool "fault" (contains text "faultGuards");
      assert_bool "purpose" (contains text "purpose")

let test_checked_beats_source _ =
  let src = prepend "unchecked:`ledgerContext;" (read fixture) in
  match CP.add_checked CP.empty_cli "all" with
  | Error msg -> assert_failure msg
  | Ok cli -> (
      match Surface.resolve_check_policy ~filename:"audit.karda" src cli with
      | Error text -> assert_failure text
      | Ok (policy, refusal) ->
          assert_equal None refusal;
          assert_bool "all on" (not (CP.any_off policy));
          assert_equal [] (CP.warning_lines policy))

let test_canonical_refuses _ =
  match compile ~path:"other.karda" "unchecked:`purpose;\n" with
  | Ok _ -> assert_failure "canonical route accepted an unchecked class"
  | Error text ->
      assert_bool "refusal" (contains text "refuses unchecked check classes");
      assert_bool "route" (contains text "canonical");
      assert_bool "class" (contains text "purpose")

let test_command_line_origin _ =
  let lines = CP.warning_lines (policy_off "purpose") in
  assert_bool "command line" (contains (List.hd lines) "command line");
  match
    Surface.with_check_policy (policy_off "purpose") (fun () ->
        compile ~path:fixture (read fixture))
  with
  | Error text -> assert_failure text
  | Ok outcome -> ignore (uplc_of outcome)

let test_default_identical _ =
  let src = read fixture in
  match compile ~path:fixture src with
  | Error text -> assert_failure text
  | Ok plain -> (
      match
        Surface.with_check_policy CP.all_on (fun () ->
            compile ~path:fixture src)
      with
      | Error text -> assert_failure text
      | Ok forced ->
          assert_equal ~printer:(fun s -> s) (uplc_of plain) (uplc_of forced))

let test_classes_change_uplc _ =
  let src = read fixture in
  match compile ~path:fixture src with
  | Error text -> assert_failure text
  | Ok base_outcome ->
      let base = uplc_of base_outcome in
      List.iter
        (fun name ->
          match
            Surface.with_check_policy (policy_off name) (fun () ->
                compile ~path:fixture src)
          with
          | Error text -> assert_failure (name ^ ": " ^ text)
          | Ok outcome ->
              assert_bool (name ^ " UPLC unchanged") (uplc_of outcome <> base))
        [ "ledger-context"; "fault-guards"; "purpose" ]

let test_directive_changes_uplc _ =
  let src = read fixture in
  let off_src = prepend "unchecked:`faultGuards;" src in
  match compile ~path:fixture src with
  | Error text -> assert_failure text
  | Ok on_outcome -> (
      match compile ~path:fixture off_src with
      | Error text -> assert_failure text
      | Ok off_outcome ->
          assert_bool "directive dropped a guard"
            (uplc_of on_outcome <> uplc_of off_outcome))

let resolve filename src =
  match Surface.resolve_check_policy ~filename src CP.empty_cli with
  | Error text -> assert_failure text
  | Ok pair -> pair

let test_spaced_directive _ =
  let src = prepend "unchecked : `faultGuards;" (read fixture) in
  let policy, refusal = resolve "file.karda" src in
  assert_equal None refusal;
  assert_bool "fault off" (not policy.CP.fault_guards);
  assert_bool "ledger stays" policy.CP.ledger_context;
  assert_bool "purpose stays" policy.CP.purpose;
  let lines = CP.warning_lines policy in
  assert_equal ~printer:string_of_int 1 (List.length lines);
  assert_bool "location" (contains (List.hd lines) "file.karda:1:1")

let test_multiline_directive _ =
  let src = prepend "unchecked\n  :\n  `faultGuards\n  ;" (read fixture) in
  let policy, refusal = resolve "file.karda" src in
  assert_equal None refusal;
  assert_bool "fault off" (not policy.CP.fault_guards);
  assert_equal ~printer:string_of_int 1
    (List.length (CP.warning_lines policy))

let test_spaced_matches_unspaced _ =
  let base = read fixture in
  let unspaced = prepend "unchecked:`faultGuards;" base in
  let spaced = prepend "unchecked : `faultGuards;" base in
  let uplc label src =
    match compile ~path:fixture src with
    | Error text -> assert_failure (label ^ ": " ^ text)
    | Ok outcome -> uplc_of outcome
  in
  assert_equal ~printer:(fun s -> s) (uplc "unspaced" unspaced)
    (uplc "spaced" spaced);
  assert_bool "spaced acts" (uplc "plain" base <> uplc "spaced" spaced)

let test_spaced_unknown_class _ =
  match
    Surface.resolve_check_policy ~filename:"bad.karda" "unchecked : `nope;"
      CP.empty_cli
  with
  | Ok _ -> assert_failure "unknown class was accepted"
  | Error text ->
      assert_bool "ledger" (contains text "ledgerContext");
      assert_bool "fault" (contains text "faultGuards");
      assert_bool "purpose" (contains text "purpose")

let suite =
  "karda check policy"
  >::: [
         "source directive" >:: test_source_directive;
         "unknown class" >:: test_unknown_class;
         "checked beats source" >:: test_checked_beats_source;
         "canonical route refuses" >:: test_canonical_refuses;
         "command line origin" >:: test_command_line_origin;
         "default identical" >:: test_default_identical;
         "classes change uplc" >:: test_classes_change_uplc;
         "directive changes uplc" >:: test_directive_changes_uplc;
         "spaced directive" >:: test_spaced_directive;
         "multiline directive" >:: test_multiline_directive;
         "spaced matches unspaced" >:: test_spaced_matches_unspaced;
         "spaced unknown class" >:: test_spaced_unknown_class;
       ]

let () = run_test_tt_main suite
