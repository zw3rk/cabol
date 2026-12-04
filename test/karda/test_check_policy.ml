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

let compile_o1 ~path src =
  try
    Ok
      (Surface.compile_auto_with
         ~requested_optimization:Cabol_common.Optimization_level.O1 ~path src)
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

let uplc_or_fail label = function
  | Error text -> assert_failure (label ^ ": " ^ text)
  | Ok outcome -> uplc_of outcome

(** Fresh binder names embed a process-global counter, so two identical
    programs compiled at different points in the suite print different
    names ([lk_shape_head_12] vs [lk_shape_head_9]). Strip [_0-9]+ runs
    before comparing: a structural change still shows, because adding
    or dropping a probe changes the token stream, never just the
    counter values. Bare numerals (constr tags, integer literals) are
    semantic and are left alone. *)
let norm_fresh text =
  let n = String.length text in
  let buf = Buffer.create n in
  let i = ref 0 in
  while !i < n do
    if text.[!i] = '_' then (
      let j = ref (!i + 1) in
      while !j < n && text.[!j] >= '0' && text.[!j] <= '9' do
        incr j
      done;
      if !j > !i + 1 then (Buffer.add_string buf "_N"; i := !j)
      else (Buffer.add_char buf '_'; incr i))
    else (Buffer.add_char buf text.[!i]; incr i)
  done;
  Buffer.contents buf

let assert_same_uplc ~label a b =
  assert_equal ~msg:label ~printer:(fun s -> s) (norm_fresh a) (norm_fresh b)

let assert_diff_uplc ~label a b =
  assert_bool label (norm_fresh a <> norm_fresh b)

let test_classes_change_uplc _ =
  let src = read fixture in
  let base = uplc_or_fail "base" (compile ~path:fixture src) in
  List.iter
    (fun name ->
      let got =
        uplc_or_fail name
          (Surface.with_check_policy (policy_off name) (fun () ->
               compile ~path:fixture src))
      in
      assert_bool (name ^ " UPLC unchanged") (got <> base))
    [ "ledger-context"; "purpose" ]

(** D2 reject-kind rule (2026-11-05): at the default O3 level the rule
    already drops every probe [fault-guards off] would drop, so turning
    that class off is a no-op there; at -O1 (D2 off) it still changes the
    output. *)
let test_fault_guards_off_noop_at_default _ =
  let src = read fixture in
  let base = uplc_or_fail "base" (compile ~path:fixture src) in
  let off =
    uplc_or_fail "off"
      (Surface.with_check_policy (policy_off "fault-guards") (fun () ->
           compile ~path:fixture src))
  in
  assert_same_uplc ~label:"base==off" base off;
  let base_o1 = uplc_or_fail "base-o1" (compile_o1 ~path:fixture src) in
  let off_o1 =
    uplc_or_fail "off-o1"
      (Surface.with_check_policy (policy_off "fault-guards") (fun () ->
           compile_o1 ~path:fixture src))
  in
  assert_diff_uplc ~label:"fault-guards off at O1 changed nothing" off_o1
    base_o1

(** D2 reject-kind rule (2026-11-05): at the default O3 level the plain
    source's probes are dropped by the rule, so it coincides with the
    fault-guards-off source; at -O1 the directive still restores the
    named checks. *)
let test_directive_changes_uplc _ =
  let src = read fixture in
  let off_src = prepend "unchecked:`faultGuards;" src in
  let on_uplc = uplc_or_fail "on" (compile ~path:fixture src) in
  let off_uplc = uplc_or_fail "off" (compile ~path:fixture off_src) in
  assert_same_uplc ~label:"on==off" on_uplc off_uplc;
  let on_o1 = uplc_or_fail "on-o1" (compile_o1 ~path:fixture src) in
  let off_o1 = uplc_or_fail "off-o1" (compile_o1 ~path:fixture off_src) in
  assert_diff_uplc ~label:"directive dropped a guard at O1" on_o1 off_o1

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

(** D2 reject-kind rule (2026-11-05): the spaced directive still parses
    to the same off-policy as the unspaced one, but at the default O3
    level both coincide with the plain source (D2 subsumption); at -O1
    the directive still changes the output. *)
let test_spaced_matches_unspaced _ =
  let base = read fixture in
  let unspaced = prepend "unchecked:`faultGuards;" base in
  let spaced = prepend "unchecked : `faultGuards;" base in
  let uplc label src =
    match compile ~path:fixture src with
    | Error text -> assert_failure (label ^ ": " ^ text)
    | Ok outcome -> uplc_of outcome
  in
  let uplc_o1 label src =
    match compile_o1 ~path:fixture src with
    | Error text -> assert_failure (label ^ ": " ^ text)
    | Ok outcome -> uplc_of outcome
  in
  assert_same_uplc ~label:"unspaced==spaced" (uplc "unspaced" unspaced)
    (uplc "spaced" spaced);
  assert_same_uplc ~label:"plain==spaced" (uplc "plain" base)
    (uplc "spaced" spaced);
  assert_diff_uplc ~label:"spaced acts at O1" (uplc_o1 "plain-o1" base)
    (uplc_o1 "spaced-o1" spaced)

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
         "fault-guards off noop at default" >:: test_fault_guards_off_noop_at_default;
         "directive changes uplc" >:: test_directive_changes_uplc;
         "spaced directive" >:: test_spaced_directive;
         "multiline directive" >:: test_multiline_directive;
         "spaced matches unspaced" >:: test_spaced_matches_unspaced;
         "spaced unknown class" >:: test_spaced_unknown_class;
       ]

let () = run_test_tt_main suite
