(* PasCard check-class directives on the locked vesting route. *)

open OUnit2

module CP = Cabol_common.Check_policy
module Diag = Cabol_backend.Diagnostic

let fixture =
  let root =
    match Sys.getenv_opt "PASCARD_WORKSPACE_ROOT" with
    | Some root -> root
    | None -> Sys.getcwd ()
  in
  Filename.concat root "test/family/locked_fc01/family_vesting_claim.pascard"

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

let test_source_switch _ =
  let src = "{$LEDGERCHECKS OFF}\n" ^ read fixture in
  match
    Cabol_pascard.Pascard.resolve_check_policy ~filename:"switch.pascard" src
      CP.empty_cli
  with
  | Error diag -> assert_failure (Diag.to_string diag)
  | Ok (policy, refusal) ->
      assert_bool "locked route accepts the switch" (refusal = None);
      assert_bool "ledger off" (not policy.CP.ledger_context);
      assert_bool "fault stays" policy.CP.fault_guards;
      assert_bool "purpose stays" policy.CP.purpose;
      let lines = CP.warning_lines policy in
      assert_equal ~printer:string_of_int 1 (List.length lines);
      assert_bool "location" (contains (List.hd lines) "switch.pascard:1:1");
      assert_bool "class" (contains (List.hd lines) "ledger-context")

let test_unknown_switch _ =
  let src = "{$NOPE OFF}\n" ^ read fixture in
  match
    Cabol_pascard.Pascard.resolve_check_policy ~filename:"bad.pascard" src
      CP.empty_cli
  with
  | Ok _ -> assert_failure "unknown switch was accepted"
  | Error diag ->
      let text = Diag.to_string diag in
      assert_bool "known list" (contains text "LEDGERCHECKS");
      assert_bool "fault" (contains text "FAULTGUARDS");
      assert_bool "purpose" (contains text "PURPOSECHECKS")

let test_unknown_switch_on _ =
  let src = "{$NOPE ON}\n" ^ read fixture in
  match
    Cabol_pascard.Pascard.resolve_check_policy ~filename:"bad.pascard" src
      CP.empty_cli
  with
  | Ok _ -> assert_failure "unknown switch was accepted"
  | Error diag ->
      let text = Diag.to_string diag in
      assert_bool "location" (contains text "bad.pascard:1:1");
      assert_bool "known list" (contains text "LEDGERCHECKS");
      assert_bool "fault" (contains text "FAULTGUARDS");
      assert_bool "purpose" (contains text "PURPOSECHECKS")

let test_checked_beats_source _ =
  let src = "{$LEDGERCHECKS OFF}\n{$FAULTGUARDS OFF}\n" ^ read fixture in
  match CP.add_checked CP.empty_cli "all" with
  | Error msg -> assert_failure msg
  | Ok cli -> (
      match
        Cabol_pascard.Pascard.resolve_check_policy ~filename:"audit.pascard" src
          cli
      with
      | Error diag -> assert_failure (Diag.to_string diag)
      | Ok (policy, refusal) ->
          assert_bool "no refusal" (refusal = None);
          assert_bool "all on" (not (CP.any_off policy));
          assert_equal [] (CP.warning_lines policy))

let test_on_is_not_a_directive _ =
  let src = "{$PURPOSECHECKS ON}\n" ^ read fixture in
  match
    Cabol_pascard.Pascard.resolve_check_policy ~filename:"on.pascard" src
      CP.empty_cli
  with
  | Error diag -> assert_failure (Diag.to_string diag)
  | Ok (policy, _) -> assert_bool "purpose stays on" policy.CP.purpose

let test_legacy_refuses _ =
  let src = "{$LEDGERCHECKS OFF}\nprogram hello;\nbegin\naccept;\nend.\n" in
  match
    Cabol_pascard.Pascard.resolve_check_policy ~filename:"legacy.pascard" src
      CP.empty_cli
  with
  | Error diag -> assert_failure (Diag.to_string diag)
  | Ok (_, None) -> assert_failure "legacy route accepted an off class"
  | Ok (_, Some msg) ->
      assert_bool "refusal" (contains msg "refuses unchecked check classes");
      assert_bool "class" (contains msg "ledger-context");
      assert_bool "route" (contains msg "legacy")

let test_command_line_origin _ =
  let src = read fixture in
  match CP.add_unchecked CP.empty_cli "purpose" with
  | Error msg -> assert_failure msg
  | Ok raw -> (
      match
        Cabol_pascard.Pascard.resolve_check_policy ~filename:fixture src raw
      with
      | Error diag -> assert_failure (Diag.to_string diag)
      | Ok (policy, None) ->
          assert_bool "purpose off" (not policy.CP.purpose);
          assert_bool "command line"
            (contains (List.hd (CP.warning_lines policy)) "command line")
      | Ok (_, Some msg) -> assert_failure msg)

let test_default_identical _ =
  let plain = Cabol_pascard.Pascard.compile_file fixture in
  let forced =
    Cabol_pascard.Pascard.compile_file ~check_policy:CP.all_on fixture
  in
  assert_equal ~printer:(fun s -> s) (uplc_of plain) (uplc_of forced)

let test_classes_change_uplc _ =
  let base = uplc_of (Cabol_pascard.Pascard.compile_file fixture) in
  List.iter
    (fun name ->
      let outcome =
        Cabol_pascard.Pascard.compile_file ~check_policy:(policy_off name)
          fixture
      in
      let got = uplc_of outcome in
      assert_bool (name ^ " UPLC unchanged") (got <> base))
    [ "ledger-context"; "purpose" ]

(** D2 reject-kind rule (2026-11-05): at the default O3 level the rule
    already drops every probe [fault-guards off] would drop, so turning
    that class off is a no-op there; at -O1 (D2 off) it still changes the
    output. *)
let test_fault_guards_off_noop_at_default _ =
  let o1 = Cabol_common.Optimization_level.O1 in
  let base = uplc_of (Cabol_pascard.Pascard.compile_file fixture) in
  let off =
    uplc_of
      (Cabol_pascard.Pascard.compile_file
         ~check_policy:(policy_off "fault-guards")
         fixture)
  in
  assert_equal ~printer:(fun s -> s) base off;
  let base_o1 =
    uplc_of
      (Cabol_pascard.Pascard.compile_file_with ~requested_optimization:o1
         fixture)
  in
  let off_o1 =
    uplc_of
      (Cabol_pascard.Pascard.compile_file_with ~requested_optimization:o1
         ~check_policy:(policy_off "fault-guards") fixture)
  in
  assert_bool "fault-guards off at O1 changed nothing" (off_o1 <> base_o1)

(** D2 reject-kind rule (2026-11-05): at the default O3 level the ON side's
    probes are dropped by the rule, so ON and OFF coincide; at -O1 the
    directive still restores the named checks. *)
let test_directive_changes_uplc _ =
  let o1 = Cabol_common.Optimization_level.O1 in
  let src = read fixture in
  let on_src = "{$FAULTGUARDS ON}\n" ^ src in
  let off_src = "{$FAULTGUARDS OFF}\n" ^ src in
  let on_uplc = uplc_of (Cabol_pascard.Pascard.compile_source on_src) in
  let off_uplc = uplc_of (Cabol_pascard.Pascard.compile_source off_src) in
  assert_equal ~printer:(fun s -> s) on_uplc off_uplc;
  let on_o1 =
    uplc_of
      (Cabol_pascard.Pascard.compile_source_with ~requested_optimization:o1
         on_src)
  in
  let off_o1 =
    uplc_of
      (Cabol_pascard.Pascard.compile_source_with ~requested_optimization:o1
         off_src)
  in
  assert_bool "directive dropped a guard at O1" (on_o1 <> off_o1)

let suite =
  "pascard check policy"
  >::: [
         "source switch" >:: test_source_switch;
         "unknown switch" >:: test_unknown_switch;
         "unknown switch on" >:: test_unknown_switch_on;
         "checked beats source" >:: test_checked_beats_source;
         "ON is not a directive" >:: test_on_is_not_a_directive;
         "legacy refuses" >:: test_legacy_refuses;
         "command line origin" >:: test_command_line_origin;
         "default identical" >:: test_default_identical;
         "classes change uplc" >:: test_classes_change_uplc;
         "fault-guards off noop at default" >:: test_fault_guards_off_noop_at_default;
         "directive changes uplc" >:: test_directive_changes_uplc;
       ]

let () = run_test_tt_main suite
