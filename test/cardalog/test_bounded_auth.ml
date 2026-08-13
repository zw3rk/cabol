open OUnit2

module B = Cabol_cardalog.Bounded_auth_plan
module C = Cabol_cardalog.Bounded_auth_cps
module S = Cabol_cardalog.Syntax
module Checked = Cabol_cardalog.Checked
module P = Cabol_cardalog.Planner
module RT = Cabol_cardalog.Reference_types
module R = Cabol_cardalog.Reference_executor
module E = Cabol_backend.Eval_reference
module U = Cabol_uplc.Uplc_ast
module F = Cabol_kernel.Sc_fixture

let root =
  let rec find dir =
    if Sys.file_exists (Filename.concat dir "dune-project") then dir
    else
      let parent = Filename.dirname dir in
      if parent = dir then failwith "cannot find project root" else find parent
  in
  find (Filename.dirname Sys.executable_name)

let fixture = Filename.concat root "test/cardalog/fixtures/lc2_bounded_auth.clog"

let read path =
  let ic = open_in_bin path in
  Fun.protect ~finally:(fun () -> close_in_noerr ic) (fun () ->
    really_input_string ic (in_channel_length ic))

let plan =
  match B.build ~filename:fixture (read fixture) with
  | Ok value -> value
  | Error error -> assert_failure (B.format_error error)

let compiled =
  match C.compile plan with
  | Ok value -> value
  | Error error -> assert_failure (C.format_error error)

(* S-02 canonical field 2: derive the Conway Spending ScriptInfo
   [Constr 1 [TxOutRef; Maybe Datum]] from the shipped Sc_fixture Spending
   encoder instead of hand-building a placeholder. *)
let canonical_spending_script_info () =
  match
    F.to_script_context_data
      (F.Spending
         { tx_id = "tx"; out_index = 0; redeemer_int = 0;
           deadline_posix_ms = 0; lovelace_have = 0; lovelace_need = 0;
           datum_beneficiary = "ben" })
  with
  | U.Constr (_, [ _txinfo; _redeemer; script_info ]) -> script_info
  | _ -> assert_failure "shipped Spending fixture lost its ScriptContext shape"

let replace_script_info context script_info =
  match context with
  | U.Constr (tag, [ txinfo; redeemer; _ ]) ->
      U.Constr (tag, [ txinfo; redeemer; script_info ])
  | _ -> assert_failure "fixture is not a three-field ScriptContext"

(* The five strict S-02 malformed shapes: a non-Constr value, the pre-S-02
   placeholder tag with the canonical payload, and Spending tag 1 with
   arity 0/1/3. Arity 2 comes only from the canonical builder above. *)
let malformed_script_info_variants () =
  let first, second =
    match canonical_spending_script_info () with
    | U.Constr ((tag : Z.t), [ first; second ]) when Z.equal tag Z.one ->
        first, second
    | _ -> assert_failure "canonical Spending ScriptInfo is not Constr 1 with arity 2"
  in
  [ ("non-Constr ScriptInfo", U.I Z.zero);
    ("tag 0 with canonical payload", U.Constr (Z.zero, [ first; second ]));
    ("Spending tag 1 arity 0", U.Constr (Z.one, []));
    ("Spending tag 1 arity 1", U.Constr (Z.one, [ first ]));
    ("Spending tag 1 arity 3", U.Constr (Z.one, [ first; second; U.I Z.zero ])) ]

(* Strict S-02 classification: acceptance is only Success Unit and rejection
   is only an actual Failure; Unsupported or a non-Unit success is a test
   error, never a valid rejection. *)
let assert_accepts label = function
  | E.Success (E.VConst U.Unit) -> ()
  | outcome ->
      assert_failure
        (label ^ ": expected Success Unit, got " ^ E.string_of_outcome outcome)

let assert_rejects label = function
  | E.Failure _ -> ()
  | outcome ->
      assert_failure
        (label ^ ": expected Failure, got " ^ E.string_of_outcome outcome)

let expected_context signers =
  let valid = F.data_teaching_valid_range ~lower:100 () in
  let empty = U.DataList [] in
  let txinfo =
    U.Constr
      ( Z.zero,
        [ empty; empty; empty; U.I Z.zero; empty; empty; empty; valid;
          F.data_teaching_signatories signers; empty; empty; empty; empty;
          empty; empty; empty ] )
  in
  U.Constr (Z.zero, [ txinfo; U.I Z.zero; canonical_spending_script_info () ])

let eval signers = C.evaluate compiled (expected_context signers)

let contains haystack needle =
  try ignore (Str.search_forward (Str.regexp_string needle) haystack 0); true
  with Not_found -> false

let expect_build_code label expected source =
  match B.build ~filename:fixture source with
  | Ok _ -> assert_failure (label ^ " was accepted")
  | Error error -> assert_equal expected error.code

let expect_build_error label source =
  match B.build ~filename:fixture source with
  | Ok _ -> assert_failure (label ^ " was accepted")
  | Error error -> error

let checked_rule source =
  let syntax =
    match S.parse ~filename:fixture source with
    | Ok value -> value
    | Error error -> assert_failure (S.format_error error)
  in
  let checked =
    match Checked.check_declarative_program syntax with
    | Ok value -> value
    | Error error -> assert_failure (Checked.format_error error)
  in
  match List.find_map (fun (statement : Checked.statement) ->
          match statement.form with
          | Checked.Rule rule -> Some rule
          | Checked.Predicate _ | Checked.Fact _ | Checked.Query _ -> None)
          checked with
  | Some rule -> (checked, rule)
  | None -> assert_failure "checked source has no rule"

let variable_span name (rule : Checked.rule) =
  match List.find_map (fun (goal : Checked.goal) ->
          List.find_map (fun (term : Checked.term) ->
              match term.source with
              | S.Variable actual when actual = name -> Some term.span
              | S.Variable _ | S.Atom _ | S.Integer_literal _ | S.String_literal _
              | S.Compound _ -> None)
            goal.atom.arguments)
          rule.body with
  | Some span -> span
  | None -> assert_failure ("checked rule has no variable " ^ name)

let expect_candidate_code label expected candidate =
  match B.validate_candidate candidate with
  | Ok () -> assert_failure (label ^ " passed candidate revalidation")
  | Error error -> assert_equal expected error.code

let test_located_checked_planned_reference_backend _ =
  assert_equal fixture plan.filename;
  assert_equal fixture plan.spans.finish.start_pos.filename;
  assert_bool "checked IR retained" (plan.checked_program <> []);
  let analysis : Cabol_cardalog.Cardano_relations.t = plan.analysis in
  assert_bool "planner retained" (analysis.planner.rules <> []);
  assert_bool "reference retained" (plan.reference.R.relations <> []);
  assert_equal (Some Cabol_backend.Backend_artifacts.Residual) (C.residual_mode compiled);
  assert_bool "nonempty UPLC" (String.length (C.artifacts compiled).uplc_text > 0);
  let uplc = String.lowercase_ascii (C.artifacts compiled).uplc_text in
  List.iter (fun primitive -> assert_bool primitive (contains uplc primitive))
    [ "unconstrdata"; "unlistdata"; "equalsbytestring"; "lessthanequalsinteger" ]

let test_accepts_eligible_and_rejects_unlisted_or_blocked _ =
  assert_accepts "eligible alice accepts" (eval [ "alice" ]);
  assert_rejects "unlisted mallory rejects" (eval [ "mallory" ]);
  assert_rejects "blocked bob rejects" (eval [ "bob" ]);
  assert_equal (expected_context [ "alice" ]) (expected_context [ "alice" ]);
  assert_equal
    (E.string_of_outcome (eval [ "alice" ]))
    (E.string_of_outcome (eval [ "alice" ]))

let test_malformed_script_info_matrix _ =
  let positive = expected_context [ "alice" ] in
  assert_accepts "canonical positive before malformed controls" (eval [ "alice" ]);
  List.iter
    (fun (label, script_info) ->
      let malformed = replace_script_info positive script_info in
      assert_rejects (label ^ " rejects") (C.evaluate compiled malformed))
    (malformed_script_info_variants ())

let test_naf_is_completed_lower_stratum _ =
  let relations : R.relation list = plan.reference.R.relations in
  assert_bool "negative witness retained"
    (List.exists
       (fun (relation : R.relation) ->
          List.exists
            (fun (row : R.row) ->
               match row.proof with
               | R.Rule_application { goals; _ } ->
                   List.exists
                     (fun (goal : R.goal_witness) ->
                        match goal.proof with
                        | R.Negative_absence { caller_stratum; callee_stratum; inspected_row_ids; _ } ->
                            caller_stratum > callee_stratum && inspected_row_ids <> []
                        | _ -> false) goals
               | _ -> false)
            relation.rows)
       relations)

let test_alpha_and_safe_body_ordering_share_uplc _ =
  let source = read fixture in
  let alpha =
    Str.global_replace (Str.regexp "Key") "Candidate" source
  in
  let reordered =
    Str.global_replace
      (Str.regexp "authorized_now(Candidate) :- tx_signatory(Candidate), allow_member(Candidate), not blocked_member(Candidate).")
      "authorized_now(Candidate) :- allow_member(Candidate), tx_signatory(Candidate), not blocked_member(Candidate)."
      alpha
  in
  let compile text =
    match B.build ~filename:fixture text with
    | Error error -> assert_failure (B.format_error error)
    | Ok candidate ->
        (match C.compile candidate with
         | Ok value -> value
         | Error error -> assert_failure (C.format_error error))
  in
  let alpha_uplc = C.artifacts (compile alpha) in
  let reordered_uplc = C.artifacts (compile reordered) in
  assert_equal alpha_uplc.uplc_text reordered_uplc.uplc_text;
  assert_equal "authorized_now" plan.derived_declaration.name;
  let reordered_plan =
    match B.build ~filename:fixture reordered with
    | Ok value -> value
    | Error error -> assert_failure (B.format_error error)
  in
  assert_equal plan.eligible_keys reordered_plan.eligible_keys;
  assert_bool "safe reordered NAF has bound input"
    (List.mem "Candidate" reordered_plan.naf_goal.binding_before);
  assert_bool "safe reordered source was scheduled"
    (reordered_plan.scheduled_goals <> [])

let test_serial_determinism _ =
  let plan_again =
    match B.build ~filename:fixture (read fixture) with
    | Ok value -> value
    | Error error -> assert_failure (B.format_error error)
  in
  assert_equal plan plan_again;
  let one = C.compile plan |> Result.get_ok in
  let two = C.compile plan_again |> Result.get_ok in
  assert_equal (C.plan one) (C.plan two);
  let a = C.artifacts one and b = C.artifacts two in
  assert_equal a.uplc_text b.uplc_text;
  assert_equal a.compact_uplc b.compact_uplc;
  assert_equal a.source_map b.source_map;
  assert_equal a.build_fingerprint b.build_fingerprint;
  let metrics_a = C.metrics one and metrics_b = C.metrics two in
  assert_equal metrics_a.pretty_bytes metrics_b.pretty_bytes;
  assert_equal metrics_a.compact_bytes metrics_b.compact_bytes;
  assert_equal metrics_a.source_map_bytes metrics_b.source_map_bytes;
  assert_equal metrics_a.build_fingerprint metrics_b.build_fingerprint;
  assert_equal (C.program_text one) (C.program_text two);
  assert_equal (C.source_map_locs one) (C.source_map_locs two);
  assert_equal (C.residual_mode one) (C.residual_mode two);
  assert_equal (B.explain plan) (B.explain plan_again);
  let locs =
    match C.source_map_locs one with
    | Some value -> value
    | None -> assert_failure "missing source-map locations"
  in
  List.iter
    (fun name ->
      assert_bool ("source-map site " ^ name)
        (List.mem_assoc name locs.loc_map))
    [ "lc2_signatory_walk"; "lc2_allow_minus_deny"; "lc2_deny_naf";
      "lc2_terminal_threshold"; "lc2_terminal_success" ]

let test_negative_wrong_shape _ =
  let bad = "pred tx_signatory(integer::out) is nondet.\n" ^ read fixture in
  match B.build ~filename:fixture bad with
  | Ok _ -> assert_failure "wrong external signatory was accepted"
  | Error error -> assert_equal "CLOG-LC2-E-SIGNATORY" error.code

let test_negative_matrix _ =
  let source = read fixture in
  expect_build_code "wrong mode" "CLOG-LC2-E-ALLOW"
    (Str.global_replace (Str.regexp "pred allow_member(payment_key_hash::in)")
       "pred allow_member(payment_key_hash::out)" source);
  expect_build_code "wrong arity" "CLOG-E2002"
    (Str.global_replace (Str.regexp "pred allow_member(payment_key_hash::in)")
       "pred allow_member(payment_key_hash::in, payment_key_hash::in)" source);
  expect_build_code "non-ground fact" "CLOG-E2005"
    (Str.global_replace (Str.regexp "allow_member(alice).")
       "allow_member(Unknown)." source);
  expect_build_code "more than eight facts" "CLOG-LC2-E-BOUND"
    (source ^ "\nallow_member(dave).\nallow_member(erin).\nallow_member(frank).\n"
           ^ "allow_member(gina).\nallow_member(henry).\nallow_member(ivy).\n");
  expect_build_code "additional rule" "CLOG-LC2-E-SHAPE"
    (source ^ "\nauthorized_now(Other) :- allow_member(Other).\n");
  expect_build_code "unrelated valid Horn source" "CLOG-LC2-E-SHAPE"
    (Str.global_replace (Str.regexp "pred authorized_now(payment_key_hash::out) is semidet.")
       "pred authorized_now(payment_key_hash::out) is semidet.\npred helper(integer::out) is semidet." source);
  expect_build_code "query resistance" "CLOG-LC2-E-SHAPE"
    (source ^ "\n?- authorized_now(QueryKey).\n");
  expect_build_code "wrong derived head" "CLOG-LC2-E-DERIVED"
    (Str.global_replace (Str.regexp "authorized_now(Key) :-")
       "allow_member(Key) :-" source);
  let unsafe =
    Str.global_replace (Str.regexp "not blocked_member(Key)")
      "not blocked_member(Unknown)" source
  in
  let unsafe_error = expect_build_error "unsafe negation" unsafe in
  let _checked, unsafe_rule = checked_rule unsafe in
  let unknown_span = variable_span "Unknown" unsafe_rule in
  assert_equal "CLOG-E2301" unsafe_error.code;
  assert_equal unknown_span unsafe_error.span;
  assert_equal 13 unsafe_error.span.start_pos.line;
  assert_equal
    "rule `authorized_now` has no mode-safe schedule: goal `blocked_member` is blocked (unbound negative input; variables: Unknown)"
    unsafe_error.message;
  assert_bool "unsafe-negation message names blocked_member"
    (contains unsafe_error.message "blocked_member");
  assert_bool "unsafe-negation message names Unknown"
    (contains unsafe_error.message "Unknown");
  expect_build_code "zero eligible" "CLOG-LC2-E-NO-ELIGIBLE"
    (Str.global_replace (Str.regexp "blocked_member(bob).")
       "blocked_member(alice).\nblocked_member(bob).\nblocked_member(carol)." source);
  let aggregate =
    Str.global_replace (Str.regexp "not blocked_member(Key)")
      "not blocked_member(Key), count(allow_member(Key), Count)" source
  in
  let aggregate_error = expect_build_error "aggregate route" aggregate in
  assert_equal ~printer:Fun.id "CLOG-LC2-E-SHAPE" aggregate_error.code;
  assert_equal (snd (checked_rule aggregate)).span aggregate_error.span;
  let comparison =
    Str.global_replace (Str.regexp "not blocked_member(Key)")
      "not blocked_member(Key), 1 <= 1" source
  in
  let comparison_error = expect_build_error "comparison marker" comparison in
  assert_equal "CLOG-LC2-E-SHAPE" comparison_error.code;
  assert_equal (snd (checked_rule comparison)).span comparison_error.span;
  List.iter
    (fun (label, canonical) ->
      expect_build_code label "CLOG-LC2-E-SHAPE" canonical)
    [ ("exact FC01 source", Cabol_cardalog.Fc01_live_plan.canonical_source);
      ("exact FC03 source", Cabol_cardalog.Fc03_live_plan.canonical_source);
      ("exact FC05 source", Cabol_cardalog.Fc05_dispatch_plan.canonical_source) ]

let test_generic_single_rule_scheduler _ =
  let source = read fixture in
  let reordered =
    Str.global_replace
      (Str.regexp "authorized_now(Key) :- tx_signatory(Key), allow_member(Key), not blocked_member(Key).")
      "authorized_now(Key) :- allow_member(Key), tx_signatory(Key), not blocked_member(Key)."
      source
  in
  let checked, rule = checked_rule reordered in
  (match P.schedule_single_rule checked rule with
   | Ok scheduled -> assert_equal 3 (List.length scheduled.goals)
   | Error error -> assert_failure (P.format_error error));
  let unsafe =
    Str.global_replace (Str.regexp "not blocked_member(Key)")
      "not blocked_member(Unknown)" source
  in
  let unsafe_checked, unsafe_rule = checked_rule unsafe in
  match P.schedule_single_rule unsafe_checked unsafe_rule with
  | Ok _ -> assert_failure "generic scheduler accepted unsafe negation"
  | Error error ->
      assert_equal "CLOG-E2301" error.code;
      assert_equal (variable_span "Unknown" unsafe_rule) error.span;
      assert_bool "generic scheduler retained its diagnostic message"
        (contains error.message "blocked_member"
         && contains error.message "Unknown")

let test_same_stratum_negation_is_rejected _ =
  let source =
    "pred p(integer::out) is semidet.\n\
     pred q(integer::in) is semidet.\n\
     p(X) :- not q(X).\n\
     q(X) :- p(X).\n"
  in
  let syntax =
    match S.parse ~filename:"negative-cycle.clog" source with
    | Ok value -> value
    | Error error -> assert_failure (S.format_error error)
  in
  let checked =
    match Checked.check_declarative_program syntax with
    | Ok value -> value
    | Error error -> assert_failure (Checked.format_error error)
  in
  match P.plan
          ~bounds:[ { P.predicate = "p"; maximum = Z.of_int 8 };
                    { predicate = "q"; maximum = Z.of_int 8 } ] checked with
  | Ok _ -> assert_failure "same-stratum negative cycle was accepted"
  | Error error -> assert_equal "CLOG-E2201" error.code

let test_candidate_revalidation _ =
  expect_candidate_code "eligible keys" "CLOG-LC2-E-CANDIDATE"
    { plan with eligible_keys = List.rev plan.eligible_keys };
  expect_candidate_code "source" "CLOG-LC2-E-CANDIDATE"
    { plan with source = plan.source ^ "\n" };
  expect_candidate_code "filename" "CLOG-LC2-E-CANDIDATE"
    { plan with filename = "mutated-lc2.clog" };
  let finish = plan.spans.finish in
  let end_pos = { finish.end_pos with column = finish.end_pos.column + 1 } in
  expect_candidate_code "spans" "CLOG-LC2-E-CANDIDATE"
    { plan with spans = { plan.spans with finish = { finish with end_pos } } };
  expect_candidate_code "finite bound" "CLOG-LC2-E-CANDIDATE"
    { plan with bounds = { plan.bounds with allow = Z.add plan.bounds.allow Z.one } };
  let predicates = plan.analysis.planner.predicates in
  let first_predicate =
    match predicates with
    | first :: _ -> (first : P.predicate_plan)
    | [] -> assert_failure "candidate has no predicate plans"
  in
  let altered_analysis =
    { plan.analysis with
      planner =
        { plan.analysis.planner with
          predicates = { first_predicate with stratum = first_predicate.stratum + 1 }
                        :: List.tl predicates } }
  in
  expect_candidate_code "stratum" "CLOG-LC2-E-CANDIDATE"
    { plan with analysis = altered_analysis };
  let find_predicate name =
    match List.find_opt (fun (item : P.predicate_plan) -> item.name = name) predicates with
    | Some item -> item
    | None -> assert_failure ("candidate has no " ^ name ^ " predicate plan")
  in
  let deny_predicate = find_predicate plan.deny_declaration.name in
  let derived_predicate = find_predicate plan.derived_declaration.name in
  assert_bool "built NAF is lower-stratum"
    (deny_predicate.stratum < derived_predicate.stratum);
  let higher_naf_analysis =
    { plan.analysis with
      planner =
        { plan.analysis.planner with
          predicates =
            List.map
              (fun (item : P.predicate_plan) ->
                if item.name = deny_predicate.name then
                  { item with stratum = derived_predicate.stratum + 1 }
                else item)
              predicates } }
  in
  expect_candidate_code "higher-stratum NAF" "CLOG-LC2-E-CANDIDATE"
    { plan with analysis = higher_naf_analysis };
  let first_goal = List.hd plan.scheduled_goals in
  expect_candidate_code "scheduled evidence" "CLOG-LC2-E-CANDIDATE"
    { plan with scheduled_goals = { first_goal with source_index = first_goal.source_index + 1 }
                         :: List.tl plan.scheduled_goals };
  expect_candidate_code "NAF goal" "CLOG-LC2-E-CANDIDATE"
    { plan with naf_goal = { plan.naf_goal with source_index = plan.naf_goal.source_index + 1 } };
  let naf_proof =
    match plan.naf_proof with
    | RT.Negative_absence witness -> RT.Negative_absence { witness with inspected_row_ids = [] }
    | _ -> assert_failure "candidate has no retained NAF proof"
  in
  expect_candidate_code "NAF proof" "CLOG-LC2-E-CANDIDATE"
    { plan with naf_proof }

let compile_source source =
  match B.build ~filename:fixture source with
  | Error error -> Error (B.format_error error)
  | Ok candidate ->
      (match C.compile candidate with
       | Error error -> Error (C.format_error error)
       | Ok compiled -> Ok (candidate, compiled))

let assert_compilation_equal label (expected_plan, expected_compiled)
    (actual_plan, actual_compiled) =
  assert_equal ~msg:(label ^ " plan") expected_plan actual_plan;
  assert_equal ~msg:(label ^ " artifacts") (C.artifacts expected_compiled)
    (C.artifacts actual_compiled);
  assert_equal ~msg:(label ^ " metrics") (C.metrics expected_compiled)
    (C.metrics actual_compiled);
  assert_equal ~msg:(label ^ " program") (C.program_text expected_compiled)
    (C.program_text actual_compiled);
  assert_equal ~msg:(label ^ " map locations") (C.source_map_locs expected_compiled)
    (C.source_map_locs actual_compiled);
  assert_equal ~msg:(label ^ " residual mode") (C.residual_mode expected_compiled)
    (C.residual_mode actual_compiled)

let get_compilation label source =
  match compile_source source with
  | Ok value -> value
  | Error error -> assert_failure (label ^ ": " ^ error)

let test_parallel_reentrant_variants _ =
  let source_a = read fixture in
  let source_b = Str.global_replace (Str.regexp "alice") "dave" source_a in
  let baseline_a = get_compilation "baseline A" source_a in
  let baseline_b = get_compilation "baseline B" source_b in
  let first = Domain.spawn (fun () -> compile_source source_a) in
  let second = Domain.spawn (fun () -> compile_source source_b) in
  let result_a = Domain.join first in
  let result_b = Domain.join second in
  let actual_a = match result_a with Ok value -> value | Error error -> assert_failure error in
  let actual_b = match result_b with Ok value -> value | Error error -> assert_failure error in
  assert_compilation_equal "parallel A" baseline_a actual_a;
  assert_compilation_equal "parallel B" baseline_b actual_b;
  assert_bool "semantic variants remain distinct plans"
    (fst baseline_a <> fst baseline_b);
  assert_bool "semantic variants remain distinct UPLC"
    ((C.artifacts (snd baseline_a)).uplc_text <> (C.artifacts (snd baseline_b)).uplc_text)

let suite =
  "bounded-auth" >::: [
    "located-checked-planner-reference-backend" >:: test_located_checked_planned_reference_backend;
    "eligible-signers-live-context" >:: test_accepts_eligible_and_rejects_unlisted_or_blocked;
    "malformed-script-info-matrix" >:: test_malformed_script_info_matrix;
    "completed-lower-stratum-naf" >:: test_naf_is_completed_lower_stratum;
    "alpha-and-safe-ordering" >:: test_alpha_and_safe_body_ordering_share_uplc;
    "serial-determinism" >:: test_serial_determinism;
    "wrong-shape-fails-closed" >:: test_negative_wrong_shape;
    "negative-matrix" >:: test_negative_matrix;
    "generic-single-rule-scheduler" >:: test_generic_single_rule_scheduler;
    "same-stratum-negation" >:: test_same_stratum_negation_is_rejected;
    "candidate-revalidation" >:: test_candidate_revalidation;
    "parallel-reentrant-variants" >:: test_parallel_reentrant_variants;
  ]

let () = run_test_tt_main suite
