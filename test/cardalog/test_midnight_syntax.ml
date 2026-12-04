open OUnit2

module Input = Cabol_midnight.Checked_input
module Midnight = Cabol_cardalog.Midnight_check

let approved_source =
  {|:- module(boolean_ledger_transition, [transition/2]).
:- use_module(midnight_zkir_v1).
:- target(midnight_zkir_v1).
:- predicate(transition/2).
:- argument(transition/2, 1, boolean, in).
:- argument(transition/2, 2, boolean, in).
:- determinism(transition/2, semidet).
:- new_ledger(accepting, boolean, false).
:- ledger_argument(transition/2, 1, accepting).
:- public_input(transition/2, 2, proposed, boolean).
:- write_after_success(transition/2, accepting, argument(2), once).
:- entry(transition/2, unit).

transition(false, true).
transition(true, false).
|}

let checked source =
  match Midnight.check_source ~filename:"switch.clog" ~source with
  | Ok checked -> checked
  | Error diagnostics ->
      assert_failure
        (String.concat "; "
           (List.map
              (fun (diagnostic : Input.diagnostic) ->
                diagnostic.code ^ ": " ^ diagnostic.message)
              diagnostics))

let refused_code source =
  match Midnight.check_source ~filename:"bad.clog" ~source with
  | Ok _ -> assert_failure "expected a located Midnight admission refusal"
  | Error (diagnostic :: _) -> diagnostic
  | Error [] -> assert_failure "expected a diagnostic"

let rec evaluate_boolean state proposed = function
  | Input.Boolean_literal (value, _) -> value
  | Input.Reference ({ Input.ordinal = 0; _ }, _) -> state
  | Input.Reference ({ Input.ordinal = 1; _ }, _) -> proposed
  | Input.Reference _ -> assert_failure "unexpected declaration ID"
  | Input.Equal (left, right, _) ->
      evaluate_boolean state proposed left = evaluate_boolean state proposed right
  | Input.Not (value, _) -> not (evaluate_boolean state proposed value)
  | Input.And (left, right, _) ->
      evaluate_boolean state proposed left && evaluate_boolean state proposed right
  | Input.Or (left, right, _) ->
      evaluate_boolean state proposed left || evaluate_boolean state proposed right

let test_approved_relation_resolves_typed_effects _ =
  let checked = checked approved_source in
  let contract = Input.contract checked in
  assert_equal "cardalog" contract.frontend;
  assert_equal "boolean_ledger_transition" contract.name;
  assert_equal Input.Midnight_zkir_v1 contract.target;
  let ledger, argument =
    match contract.declarations with
    | [ ledger; argument ] -> ledger, argument
    | _ -> assert_failure "expected one ledger and one public argument"
  in
  assert_equal "accepting" ledger.name;
  assert_equal Input.Public_ledger ledger.storage;
  assert_equal (Some false) ledger.initial_value;
  assert_equal 8 ledger.span.line_start;
  assert_equal 0 ledger.span.col_start;
  assert_equal "proposed" argument.name;
  assert_equal Input.Public_argument argument.storage;
  assert_equal None argument.initial_value;
  let entry = List.hd contract.entries in
  assert_equal "transition" entry.name;
  assert_equal [ argument.id ] entry.arguments;
  assert_equal Input.Unit entry.result_type;
  let reject_condition =
    match entry.effects with
    | [ Input.Reject_if { condition; code; _ };
      Input.Write_public { target; value = Input.Reference (value_id, _); _ };
      Input.Return_unit _ ] ->
      assert_equal "CARDALOG-RELATION-FAILURE" code;
      assert_equal ledger.id target;
      assert_equal argument.id value_id;
      condition
    | _ -> assert_failure "expected reject-if, one ledger write, then unit return"
  in
  List.iter
    (fun (state, proposed, rejects) ->
      assert_equal rejects (evaluate_boolean state proposed reject_condition))
    [ false, false, true; false, true, false; true, true, true; true, false, false ]

let test_names_and_clause_order_are_resolved_from_source _ =
  let source =
    approved_source
    |> Str.global_replace (Str.regexp_string "boolean_ledger_transition")
         "change_policy"
    |> Str.global_replace (Str.regexp_string "transition") "flip"
    |> Str.global_replace (Str.regexp_string "accepting") "current"
    |> Str.global_replace (Str.regexp_string "proposed") "candidate"
    |> Str.global_replace (Str.regexp_string "flip(false, true).\nflip(true, false).")
         "flip(true, false).\nflip(false, true)."
  in
  let contract = Input.contract (checked source) in
  assert_equal "change_policy" contract.name;
  assert_equal "current" (List.nth contract.declarations 0).name;
  assert_equal "candidate" (List.nth contract.declarations 1).name;
  assert_equal "flip" (List.hd contract.entries).name

let test_wrong_target_is_refused _ =
  let source =
    Str.global_replace (Str.regexp_string "target(midnight_zkir_v1)")
      "target(cardano_up_v3)" approved_source
  in
  let diagnostic = refused_code source in
  assert_equal "CARDALOG-MIDNIGHT-DIRECTIVE" diagnostic.Input.code;
  assert_equal 3 diagnostic.span.line_start;
  assert_bool "diagnostic points at the rejected target atom"
    (diagnostic.span.col_start > 0)

let test_non_semidet_mode_is_refused _ =
  let nondet =
    Str.global_replace (Str.regexp_string "semidet") "nondet" approved_source
  in
  assert_equal "CARDALOG-MIDNIGHT-DIRECTIVE"
    (refused_code nondet).Input.code;
  let output_mode =
    Str.global_replace (Str.regexp_string "argument(transition/2, 2, boolean, in)")
      "argument(transition/2, 2, boolean, out)" approved_source
  in
  assert_equal "CARDALOG-MIDNIGHT-DIRECTIVE"
    (refused_code output_mode).Input.code

let test_cardalog_lowercase_identifier_rules_are_preserved _ =
  let uppercase_predicate =
    Str.global_replace (Str.regexp_string "transition") "Transition" approved_source
  in
  assert_equal "CARDALOG-MIDNIGHT-SYNTAX"
    (refused_code uppercase_predicate).Input.code;
  let camel_case_module =
    Str.global_replace (Str.regexp_string "boolean_ledger_transition")
      "booleanLedgerTransition" approved_source
  in
  assert_equal "CARDALOG-MIDNIGHT-TERM"
    (refused_code camel_case_module).Input.code;
  let double_underscore_cell =
    Str.global_replace (Str.regexp_string "accepting") "accepting__cell"
      approved_source
  in
  assert_equal "CARDALOG-MIDNIGHT-TERM"
    (refused_code double_underscore_cell).Input.code

let test_write_policy_and_relation_are_exactly_bounded _ =
  let wrong_write =
    Str.global_replace (Str.regexp_string "argument(2), once")
      "argument(1), once" approved_source
  in
  assert_equal "CARDALOG-MIDNIGHT-WRITE-SOURCE"
    (refused_code wrong_write).Input.code;
  let rule_body =
    Str.global_replace (Str.regexp_string "transition(false, true).")
      "transition(false, true) :- true." approved_source
  in
  assert_equal "CARDALOG-MIDNIGHT-RULE-BODY"
    (refused_code rule_body).Input.code;
  let same_value =
    Str.global_replace (Str.regexp_string "transition(true, false).")
      "transition(true, true)." approved_source
  in
  ignore (checked same_value)

let test_boolean_initializer_and_same_value_fact_are_preserved _ =
  let source =
    Str.global_replace (Str.regexp_string "new_ledger(accepting, boolean, false)")
      "new_ledger(accepting, boolean, true)" approved_source
    |> Str.global_replace (Str.regexp_string "transition(false, true).")
         "transition(true, true)."
    |> Str.global_replace (Str.regexp_string "transition(true, false).\n") ""
  in
  let contract = Input.contract (checked source) in
  assert_equal (Some true) (List.hd contract.declarations).initial_value

let test_finite_partial_relation_is_not_a_fixed_two_fact_template _ =
  let single_case =
    Str.global_replace (Str.regexp_string "transition(true, false).\n") ""
      approved_source
  in
  let contract = Input.contract (checked single_case) in
  let condition =
    match (List.hd contract.entries).effects with
    | Input.Reject_if { condition; _ } :: _ -> condition
    | _ -> assert_failure "missing relation rejection condition"
  in
  assert_bool "listed changed tuple should pass"
    (not (evaluate_boolean false true condition));
  assert_bool "unlisted changed tuple remains partial and rejects"
    (evaluate_boolean true false condition)

let test_duplicate_facts_are_deduplicated_and_unsupported_directive_is_refused _ =
  let duplicate = approved_source ^ "\ntransition(false, true).\n" in
  let entry = List.hd (Input.contract (checked duplicate)).entries in
  assert_equal 1
    (List.length
       (List.filter
          (function Input.Write_public _ -> true | _ -> false)
          entry.effects));
  let extra = approved_source ^ "\n:- witness(secret, boolean).\n" in
  assert_equal "CARDALOG-MIDNIGHT-DIRECTIVE"
    (refused_code extra).Input.code

let test_malformed_syntax_keeps_filename_and_location _ =
  let diagnostic = refused_code ":- target(\n" in
  assert_equal "CARDALOG-MIDNIGHT-SYNTAX" diagnostic.Input.code;
  assert_equal "bad.clog" diagnostic.span.filename;
  assert_equal 2 diagnostic.span.line_start;
  assert_equal 0 diagnostic.span.col_start

let test_source_claim_is_token_and_directive_based _ =
  assert_bool "explicit target declaration should select the Midnight frontend"
    (Cabol_cardalog.Midnight_syntax.claims_source ~filename:"target.clog"
       ~source:":- target(midnight_zkir_v1).\n");
  assert_bool "ledger declaration should select the Midnight frontend"
    (Cabol_cardalog.Midnight_syntax.claims_source ~filename:"ledger.clog"
       ~source:":- new_ledger(accepting, boolean, false).\n");
  assert_bool "a target-like goal in a CardaLog rule is not a source directive"
    (not
       (Cabol_cardalog.Midnight_syntax.claims_source ~filename:"ordinary.clog"
          ~source:"allowed(X) :- target(X).\n"))

let suite =
  "cardalog-midnight-syntax"
  >::: [ "approved relation" >:: test_approved_relation_resolves_typed_effects;
         "source names and order" >:: test_names_and_clause_order_are_resolved_from_source;
         "target mismatch" >:: test_wrong_target_is_refused;
         "determinism and argument modes" >:: test_non_semidet_mode_is_refused;
         "lowercase identifiers" >:: test_cardalog_lowercase_identifier_rules_are_preserved;
         "write and finite relation bounds" >:: test_write_policy_and_relation_are_exactly_bounded;
         "Boolean initializer and same-value fact" >:: test_boolean_initializer_and_same_value_fact_are_preserved;
         "finite partial relation" >:: test_finite_partial_relation_is_not_a_fixed_two_fact_template;
         "duplicate facts and unsupported directive" >:: test_duplicate_facts_are_deduplicated_and_unsupported_directive_is_refused;
         "located syntax refusal" >:: test_malformed_syntax_keeps_filename_and_location;
         "token-based source selection" >:: test_source_claim_is_token_and_directive_based ]

let () = run_test_tt_main suite
