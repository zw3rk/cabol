(* AdaBasic check-class directives on the general vesting route. *)

open OUnit2

module CP = Cabol_common.Check_policy
module Cli = Cabol_adabasic.Adabasic_canonical_cli
module Diag = Cabol_backend.Diagnostic

let fixture =
  let root =
    match Sys.getenv_opt "ADABASIC_WORKSPACE_ROOT" with
    | Some root -> root
    | None -> Sys.getcwd ()
  in
  Filename.concat root "test/family/locked_fc01/family_vesting_claim.abas"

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
  String.concat "\n" (List.map Diag.to_string diags)

let uplc_of outcome =
  match outcome.Cabol_backend.Compile.artifacts with
  | Some arts
    when not (Diag.has_error outcome.Cabol_backend.Compile.diagnostics) ->
      arts.Cabol_backend.Backend_artifacts.uplc_text
  | _ ->
      assert_failure
        ("compile failed: " ^ diag_text outcome.Cabol_backend.Compile.diagnostics)

let policy_off name =
  match CP.add_unchecked CP.empty_cli name with
  | Error msg -> assert_failure msg
  | Ok cli -> CP.merge ~cli ~source:[]

let insert_after_target line src =
  match String.split_on_char '\n' src with
  | contract :: target :: rest ->
      String.concat "\n" (contract :: target :: line :: rest)
  | _ -> assert_failure "fixture has no TARGET line"

let pure_source =
  "CONTRACT PureAccept\n\
   TARGET PlutusV3\n\
   VALIDATOR Main\n\
   ACCEPT\n\
   END VALIDATOR\n\
   END CONTRACT\n"

let test_source_pragma _ =
  let src = insert_after_target "PRAGMA SUPPRESS LEDGER_CONTEXT_CHECK" (read fixture) in
  match Cabol_adabasic.Syntax_parser.parse ~filename:"pragma.abas" src with
  | Error error ->
      assert_failure (Cabol_adabasic.Syntax.error_to_string error)
  | Ok program ->
      let policy = CP.merge ~cli:CP.empty_cli ~source:program.checks in
      assert_bool "ledger off" (not policy.CP.ledger_context);
      assert_bool "fault stays" policy.CP.fault_guards;
      assert_bool "purpose stays" policy.CP.purpose;
      let lines = CP.warning_lines policy in
      assert_equal ~printer:string_of_int 1 (List.length lines);
      assert_bool "location" (contains (List.hd lines) "pragma.abas:3:1");
      assert_bool "class" (contains (List.hd lines) "ledger-context")

let test_unknown_pragma _ =
  let src = insert_after_target "PRAGMA SUPPRESS NOPE" (read fixture) in
  match Cabol_adabasic.Syntax_parser.parse ~filename:"bad.abas" src with
  | Ok _ -> assert_failure "unknown pragma was accepted"
  | Error error ->
      let text = Cabol_adabasic.Syntax.error_to_string error in
      assert_bool "ledger" (contains text "LEDGER_CONTEXT_CHECK");
      assert_bool "fault" (contains text "FAULT_GUARD_CHECK");
      assert_bool "purpose" (contains text "PURPOSE_CHECK")

let test_checked_beats_source _ =
  let src =
    insert_after_target "PRAGMA SUPPRESS LEDGER_CONTEXT_CHECK" (read fixture)
  in
  match Cabol_adabasic.Syntax_parser.parse ~filename:"audit.abas" src with
  | Error error ->
      assert_failure (Cabol_adabasic.Syntax.error_to_string error)
  | Ok program -> (
      match CP.add_checked CP.empty_cli "all" with
      | Error msg -> assert_failure msg
      | Ok cli ->
          let policy = CP.merge ~cli ~source:program.checks in
          assert_bool "all on" (not (CP.any_off policy));
          assert_equal [] (CP.warning_lines policy))

let test_on_is_not_a_form _ =
  let src = insert_after_target "PRAGMA SUPPRESS PURPOSE_CHECK ON" (read fixture) in
  match Cabol_adabasic.Syntax_parser.parse ~filename:"on.abas" src with
  | Ok _ -> assert_failure "ON was accepted as a pragma"
  | Error error ->
      let text = Cabol_adabasic.Syntax.error_to_string error in
      assert_bool "form" (contains text "PRAGMA SUPPRESS")

let test_pure_refuses _ =
  let outcome =
    Cli.compile_source_with ~check_policy:(policy_off "purpose")
      ~filename:"pure.abas" pure_source
  in
  let text = diag_text outcome.Cabol_backend.Compile.diagnostics in
  assert_bool "refusal" (contains text "refuses unchecked check classes");
  assert_bool "route" (contains text "pure");
  assert_bool "class" (contains text "purpose")

let test_command_line_origin _ =
  let src = read fixture in
  let outcome =
    Cli.compile_source_with ~check_policy:(policy_off "purpose") ~filename:fixture
      src
  in
  let _ = uplc_of outcome in
  let lines = CP.warning_lines (policy_off "purpose") in
  assert_bool "command line" (contains (List.hd lines) "command line")

let test_default_identical _ =
  let plain = Cli.compile_source_with ~filename:fixture (read fixture) in
  let forced =
    Cli.compile_source_with ~check_policy:CP.all_on ~filename:fixture (read fixture)
  in
  assert_equal ~printer:(fun s -> s) (uplc_of plain) (uplc_of forced)

let o1 = Cabol_common.Optimization_level.O1

let uplc_o1 ?check_policy ~filename src =
  uplc_of (Cli.compile_source_with ?check_policy ~requested_optimization:o1 ~filename src)

let test_classes_change_uplc _ =
  let base = uplc_of (Cli.compile_source_with ~filename:fixture (read fixture)) in
  List.iter
    (fun name ->
      let got =
        uplc_of
          (Cli.compile_source_with ~check_policy:(policy_off name) ~filename:fixture
             (read fixture))
      in
      assert_bool (name ^ " UPLC unchanged") (got <> base))
    [ "ledger-context"; "purpose" ]

(** D2 reject-kind rule (2026-11-05): at the default O3 level the rule
    already drops every probe [fault-guards off] would drop, so turning
    that class off is a no-op there; at -O1 (D2 off) it still changes the
    output. *)
let test_fault_guards_off_noop_at_default _ =
  let base = uplc_of (Cli.compile_source_with ~filename:fixture (read fixture)) in
  let off =
    uplc_of
      (Cli.compile_source_with ~check_policy:(policy_off "fault-guards") ~filename:fixture
         (read fixture))
  in
  assert_equal ~printer:(fun s -> s) base off;
  let base_o1 = uplc_o1 ~filename:fixture (read fixture) in
  let off_o1 =
    uplc_o1 ~check_policy:(policy_off "fault-guards") ~filename:fixture
      (read fixture)
  in
  assert_bool "fault-guards off at O1 changed nothing" (off_o1 <> base_o1)

(** D2 reject-kind rule (2026-11-05): at the default O3 level the plain
    source's probes are dropped by the rule, so it coincides with the
    suppress-pragma source; at -O1 the pragma still restores the named
    checks. *)
let test_directive_changes_uplc _ =
  let src = read fixture in
  let off_src = insert_after_target "PRAGMA SUPPRESS FAULT_GUARD_CHECK" src in
  let on_uplc = uplc_of (Cli.compile_source_with ~filename:fixture src) in
  let off_uplc =
    uplc_of (Cli.compile_source_with ~filename:"fault.abas" off_src)
  in
  assert_equal ~printer:(fun s -> s) on_uplc off_uplc;
  let on_o1 = uplc_o1 ~filename:fixture src in
  let off_o1 = uplc_o1 ~filename:"fault.abas" off_src in
  assert_bool "directive dropped a guard at O1" (on_o1 <> off_o1)

let suite =
  "adabasic check policy"
  >::: [
         "source pragma" >:: test_source_pragma;
         "unknown pragma" >:: test_unknown_pragma;
         "checked beats source" >:: test_checked_beats_source;
         "ON is not a form" >:: test_on_is_not_a_form;
         "pure route refuses" >:: test_pure_refuses;
         "command line origin" >:: test_command_line_origin;
         "default identical" >:: test_default_identical;
         "classes change uplc" >:: test_classes_change_uplc;
         "fault-guards off noop at default" >:: test_fault_guards_off_noop_at_default;
         "directive changes uplc" >:: test_directive_changes_uplc;
       ]

let () = run_test_tt_main suite
