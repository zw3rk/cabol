open OUnit2

module B = Cabol_cardalog.Bounded_auth_plan
module C = Cabol_cardalog.Bounded_auth_cps
module S = Cabol_cardalog.Syntax
module Checked = Cabol_cardalog.Checked
module P = Cabol_cardalog.Planner
module RT = Cabol_cardalog.Reference_types
module R = Cabol_cardalog.Reference_executor
module CR = Cabol_cardalog.Cardano_relations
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

(* FAM-2 (lane 91): key positions take only validated 56-hex literals.
   Fixture keys are printable 28-byte names (short name padded with '_',
   spelled as 56-hex in the source) so the same bytes cross the CLI
   --tx-signer boundary, where NUL bytes cannot travel. [resolve_signer]
   expands a short name to its key bytes; [key_lit] quotes it for
   generated sources. *)
let resolve_signer name =
  if String.length name = 0 || String.length name > 28 then
    failwith "signer name must be 1-28 bytes";
  name ^ String.make (28 - String.length name) '_'

let hex_of_bytes bytes =
  let buffer = Buffer.create (String.length bytes * 2) in
  String.iter
    (fun c -> Buffer.add_string buffer (Printf.sprintf "%02x" (Char.code c)))
    bytes;
  Buffer.contents buffer

let key_lit name = "\"" ^ hex_of_bytes (resolve_signer name) ^ "\""

let alice_key = resolve_signer "alice"
let bob_key = resolve_signer "bob"
let carol_key = resolve_signer "carol"
let mallory_key = resolve_signer "mallory"
let dave_key = resolve_signer "dave"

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
  U.Constr (Z.zero, [ txinfo; U.I Z.zero; Cabol_kernel.Sc_fixture.data_script_info_spending_no_datum ~tx_id:"s02-fixture" ~index:0 ])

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
  assert_bool "eligible alice accepts" (E.is_unit_success (eval [ alice_key ]));
  assert_bool "unlisted mallory rejects" (E.is_failure (eval [ mallory_key ]));
  assert_bool "blocked bob rejects" (E.is_failure (eval [ bob_key ]))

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
    (Str.global_replace (Str.regexp_string ("allow_member(" ^ key_lit "alice" ^ ")."))
       "allow_member(Unknown)." source);
  (match
     B.build ~filename:fixture
       (source
      ^ "\nallow_member(" ^ key_lit "dave" ^ ").\nallow_member(" ^ key_lit "erin" ^ ").\nallow_member(" ^ key_lit "frank" ^ ").\n"
      ^ "allow_member(" ^ key_lit "gina" ^ ").\nallow_member(" ^ key_lit "henry" ^ ").\nallow_member(" ^ key_lit "ivy" ^ ").\n")
   with
   | Error error ->
       assert_failure
         ("nine allow facts must not be a teaching overflow: " ^ B.format_error error)
   | Ok nine ->
       assert_bool "nine allow facts: planner bound is at least 9"
         (Z.compare nine.bounds.allow (Z.of_int 9) >= 0));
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
  assert_bool "unsafe-negation message names blocked_member"
    (contains unsafe_error.message "blocked_member");
  assert_bool "unsafe-negation message names Unknown"
    (contains unsafe_error.message "Unknown");
  expect_build_code "zero eligible" "CLOG-LC2-E-NO-ELIGIBLE"
    (Str.global_replace (Str.regexp_string ("blocked_member(" ^ key_lit "bob" ^ ")."))
       ("blocked_member(" ^ key_lit "alice" ^ ").\nblocked_member(" ^ key_lit "bob" ^ ").\nblocked_member(" ^ key_lit "carol" ^ ").") source);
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
  (* FAM-2 (lane 91): the FC01/FC03 canonical generator sources still
     carry free atoms in key slots, so check refuses them with CLOG-E2013
     before the shape analysis runs. After the generators emit validated
     keys, those two land on CLOG-LC2-E-SHAPE again (neither is
     bounded-auth-shaped); the atom-free FC05 source already does. The
     shape rule itself is covered by the cases above. *)
  List.iter
    (fun (label, expected, canonical) ->
      expect_build_code label expected canonical)
    [ ("exact FC01 source", "CLOG-E2013", Cabol_cardalog.Fc01_live_plan.canonical_source);
      ("exact FC03 source", "CLOG-E2013", Cabol_cardalog.Fc03_live_plan.canonical_source);
      ("exact FC05 source", "CLOG-LC2-E-SHAPE", Cabol_cardalog.Fc05_dispatch_plan.canonical_source) ]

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

type source_layout = Declarations_first | Interleaved | Use_before_declaration

type eval_class =
  | Unit_success
  | Eval_failure
  | Unsupported_outcome
  | Integer_success
  | Bool_success
  | Other_success

type reference_policy = Reference_authorized | Reference_denied

type reference_observation =
  | Reference_policy of reference_policy
  | Reference_boundary_error of { code : string; span : S.span; message : string }

type observation = {
  reference : reference_observation;
  retained : bool;
  retained_class : eval_class;
}

let classify_eval (result : E.t) : eval_class =
  match result with
  | E.Failure _ -> Eval_failure
  | E.Unsupported _ -> Unsupported_outcome
  | E.Success (E.VConst (U.Integer _)) -> Integer_success
  | E.Success (E.VConst (U.Bool _)) -> Bool_success
  | E.Success (E.VConst U.Unit) -> Unit_success
  | E.Success _ -> Other_success

let authorized_from_eval (result : E.t) : bool =
  match classify_eval result with
  | Unit_success -> true
  | Eval_failure | Unsupported_outcome | Integer_success | Bool_success
  | Other_success ->
      false

let planner_bounds (candidate : B.candidate) =
  [ { P.predicate = candidate.allow_declaration.name; maximum = candidate.bounds.allow };
    { P.predicate = candidate.deny_declaration.name; maximum = candidate.bounds.deny };
    { P.predicate = candidate.derived_declaration.name; maximum = candidate.bounds.derived };
    { P.predicate = "tx_signatory"; maximum = candidate.bounds.signatories } ]

let declaration_lines () =
  [ "pred tx_signatory(payment_key_hash::out) is nondet.";
    "pred allow_member(payment_key_hash::in) is semidet.";
    "pred blocked_member(payment_key_hash::in) is semidet.";
    "pred authorized_now(payment_key_hash::out) is semidet." ]

let fact_line predicate key = Printf.sprintf "%s(%s)." predicate (key_lit key)

let render_auth_source ?(layout = Declarations_first) ?(variable = "Key")
    ?(allow = [ "alice"; "bob"; "carol" ]) ?(deny = [ "bob" ])
    ?(goals = [ "tx_signatory"; "allow_member"; "not blocked_member" ])
    ?negative_input () =
  let negative_input = Option.value negative_input ~default:variable in
  let goal_text = function
    | "tx_signatory" -> Printf.sprintf "tx_signatory(%s)" variable
    | "allow_member" -> Printf.sprintf "allow_member(%s)" variable
    | "not blocked_member" ->
        Printf.sprintf "not blocked_member(%s)" negative_input
    | other -> failwith ("unknown bounded-auth goal " ^ other)
  in
  let rule =
    Printf.sprintf "authorized_now(%s) :- %s."
      variable (String.concat ", " (List.map goal_text goals))
  in
  let payload =
    (List.map (fact_line "allow_member") allow)
    @ [ rule ] @ List.map (fact_line "blocked_member") deny
  in
  let declarations = declaration_lines () in
  let statements =
    match layout with
    | Declarations_first -> declarations @ payload
    | Use_before_declaration -> payload @ declarations
    | Interleaved ->
        let rec alternate acc declarations payload =
          match declarations, payload with
          | [], rest | rest, [] -> List.rev_append acc rest
          | declaration :: declarations, statement :: payload ->
              alternate (statement :: declaration :: acc) declarations payload
        in
        alternate [] declarations payload
  in
  String.concat "\n" statements ^ "\n"

let reference_observation (candidate : B.candidate) signers : reference_observation =
  let signatories =
    List.map Cabol_kernel.Types.Pub_key_hash.of_string signers
  in
  match
    CR.analyze_source ~filename:candidate.filename
      ~bounds:(planner_bounds candidate) ~signatories candidate.source
  with
  | Error error ->
      Reference_boundary_error
        { code = error.code; span = error.span; message = error.message }
  | Ok analysis -> (
      match R.execute analysis with
      | Error error ->
          Reference_boundary_error
            { code = error.code; span = error.span; message = error.message }
      | Ok reference -> (
          match
            List.find_opt
              (fun (relation : R.relation) ->
                relation.declaration.name = candidate.derived_declaration.name)
              reference.relations
          with
          | None ->
              assert_failure
                "reference executor omitted derived authorization relation"
          | Some relation ->
              if relation.rows <> [] then Reference_policy Reference_authorized
              else Reference_policy Reference_denied))

let reference_policy_bool observation =
  match observation with
  | Reference_policy Reference_authorized -> true
  | Reference_policy Reference_denied -> false
  | Reference_boundary_error error ->
      assert_failure
        (Printf.sprintf "unexpected reference boundary %s: %s"
           error.code error.message)

let assert_reference_boundary label observation expected_code message_needle =
  match observation with
  | Reference_boundary_error { code; message; _ } ->
      assert_equal ~msg:(label ^ " code") expected_code code;
      assert_bool (label ^ " message") (contains message message_needle)
  | Reference_policy _ ->
      assert_failure (label ^ " expected reference boundary error")

let observe (candidate : B.candidate) (compiled : C.compiled) signers :
    observation =
  let eval_result = C.evaluate compiled (expected_context signers) in
  { reference = reference_observation candidate signers;
    retained = authorized_from_eval eval_result;
    retained_class = classify_eval eval_result }

let witness_matrix =
  [ ("no signers", [], false);
    ("allowed signer", [ alice_key ], true);
    ("blocked signer", [ bob_key ], false);
    ("unlisted signer", [ mallory_key ], false);
    ("mixed unlisted plus allowed", [ mallory_key; alice_key ], true);
    ("duplicate allowed signer", [ alice_key; alice_key ], true);
    ("duplicate blocked signer", [ bob_key; bob_key ], false) ]

let assert_observation_matrix label (candidate : B.candidate)
    (compiled : C.compiled) witnesses =
  List.iter
    (fun (witness, signers, expected) ->
      let actual = observe candidate compiled signers in
      let reference_ok = reference_policy_bool actual.reference in
      assert_equal ~msg:(label ^ " reference " ^ witness) expected reference_ok;
      assert_equal ~msg:(label ^ " retained UPLC " ^ witness) expected
        actual.retained;
      assert_equal ~msg:(label ^ " independent paths " ^ witness) reference_ok
        actual.retained;
      if expected then
        assert_equal ~msg:(label ^ " retained class " ^ witness) Unit_success
          actual.retained_class
      else
        assert_equal ~msg:(label ^ " retained reject class " ^ witness)
          Eval_failure actual.retained_class)
    witnesses;
  assert_bool (label ^ " includes an accepting witness")
    (List.exists
       (fun (_, signers, _) ->
         reference_policy_bool (observe candidate compiled signers).reference)
       witnesses);
  assert_bool (label ^ " includes a rejecting witness")
    (List.exists
       (fun (_, signers, _) ->
         not (reference_policy_bool (observe candidate compiled signers).reference))
       witnesses)

let assert_same_source_determinism label _source first second =
  assert_compilation_equal label first second;
  assert_equal ~msg:(label ^ " retained candidate") (fst first) (C.plan (snd second));
  assert_equal ~msg:(label ^ " retained artifact fingerprint")
    (C.artifacts (snd first)).build_fingerprint
    (C.artifacts (snd second)).build_fingerprint

let checked_rule_variable source =
  let _checked, rule = checked_rule source in
  match rule.head.arguments with
  | [ argument ] -> (
      match argument.source with
      | S.Variable name -> name
      | S.Atom _ | S.Integer_literal _ | S.String_literal _ | S.Compound _ ->
          assert_failure "authorization head is not a variable")
  | _ -> assert_failure "authorization head has unexpected arity"

let checked_fact_spans source predicate =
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
  List.filter_map
    (fun (statement : Checked.statement) ->
      match statement.form with
      | Checked.Fact atom when atom.predicate = predicate -> Some atom.span
      | Checked.Predicate _ | Checked.Rule _ | Checked.Query _ -> None
      | Checked.Fact _ -> None)
    checked

let assert_scheduled_shape label source (candidate : B.candidate) ~naf_first =
  let goals = candidate.scheduled_goals in
  let count predicate negated =
    List.length
      (List.filter
         (fun (scheduled : P.scheduled_goal) ->
           scheduled.goal.atom.predicate = predicate
           && scheduled.goal.negated = negated)
         goals)
  in
  assert_equal ~msg:(label ^ " scheduled goal count") 3 (List.length goals);
  assert_equal ~msg:(label ^ " allow goal") 1 (count "allow_member" false);
  assert_equal ~msg:(label ^ " signatory goal") 1 (count "tx_signatory" false);
  assert_equal ~msg:(label ^ " negated deny goal") 1 (count "blocked_member" true);
  if naf_first then (
    let _checked, rule = checked_rule source in
    (match rule.body with
     | first :: _ ->
         assert_bool (label ^ " checked rule has NAF first")
           (first.negated && first.atom.predicate = "blocked_member")
     | [] -> assert_failure (label ^ " checked rule has no goals"));
    assert_equal ~msg:(label ^ " checked source puts NAF first") 0
      candidate.naf_goal.source_index);
  assert_bool (label ^ " NAF input is bound before execution")
    (match candidate.naf_goal.goal.atom.arguments with
     | [ argument ] -> (
         match argument.source with
         | S.Variable name -> List.mem name candidate.naf_goal.binding_before
         | S.Atom _ | S.Integer_literal _ | S.String_literal _ | S.Compound _ ->
             false)
     | _ -> false)

let assert_mutant_sensitivity candidate compiled mutant_candidate mutant_compiled
    witnesses =
  let reference_changed =
    List.exists
      (fun (_witness, signers, _expected) ->
        reference_policy_bool (observe candidate compiled signers).reference
        <> reference_policy_bool
             (observe mutant_candidate mutant_compiled signers).reference)
      witnesses
  in
  let retained_changed =
    List.exists
      (fun (_witness, signers, _expected) ->
        (observe candidate compiled signers).retained
        <> (observe mutant_candidate mutant_compiled signers).retained)
      witnesses
  in
  assert_bool "mutant changes a reference witness" reference_changed;
  assert_bool "mutant changes a retained witness" retained_changed;
  List.iter
    (fun (witness, signers, expected) ->
      let actual = observe mutant_candidate mutant_compiled signers in
      assert_equal ~msg:("mutant reference " ^ witness) expected
        (reference_policy_bool actual.reference);
      assert_equal ~msg:("mutant retained " ^ witness) expected actual.retained)
    witnesses

let test_eval_classifier_mutation_control _ =
  assert_bool "Failure is not unit success"
    (not (E.is_unit_success (E.Failure "reject")));
  assert_bool "Unsupported is not unit success"
    (not (E.is_unit_success (E.Unsupported "builtin")));
  assert_bool "Bool success is not authorization"
    (not (authorized_from_eval (E.Success (E.VConst (U.Bool true)))));
  assert_bool "Integer success is not authorization"
    (not (authorized_from_eval (E.Success (E.VConst (U.Integer Z.one)))));
  assert_equal Eval_failure (classify_eval (E.Failure "x"));
  assert_equal Unit_success (classify_eval (E.Success (E.VConst U.Unit)));
  let unsupported = E.Unsupported "builtin" in
  assert_bool "unsupported is not authorization"
    (not (authorized_from_eval unsupported));
  assert_bool "policy reject requires Eval_failure not unsupported class"
    (match classify_eval unsupported with
     | Eval_failure -> false
     | Unsupported_outcome | Unit_success | Integer_success | Bool_success
     | Other_success ->
         true);
  assert_bool "is_unit_success mutation hides unsupported reject class"
    (not (E.is_unit_success unsupported));
  let failure = E.Failure "policy reject" in
  assert_bool "authorized_from_eval rejects failure"
    (not (authorized_from_eval failure));
  assert_bool "is_unit_success is not classify_eval for failure"
    ((E.is_unit_success failure)
    <> (match classify_eval failure with Eval_failure -> true | _ -> false))

let test_semantic_alpha_and_order_matrix _ =
  let original = render_auth_source ~variable:"Key" () in
  let renamed = render_auth_source ~variable:"Candidate" () in
  assert_bool "alpha proof uses checked rule structure"
    (checked_rule_variable original <> checked_rule_variable renamed);
  assert_equal "Key" (checked_rule_variable original);
  assert_equal "Candidate" (checked_rule_variable renamed);
  let original_compiled = get_compilation "original alpha source" original in
  let renamed_compiled = get_compilation "renamed alpha source" renamed in
  assert_same_source_determinism "original alpha source determinism" original
    original_compiled (get_compilation "original alpha source repeat" original);
  assert_same_source_determinism "renamed alpha source determinism" renamed
    renamed_compiled (get_compilation "renamed alpha source repeat" renamed);
  assert_observation_matrix "original alpha source" (fst original_compiled)
    (snd original_compiled) witness_matrix;
  assert_observation_matrix "renamed alpha source" (fst renamed_compiled)
    (snd renamed_compiled) witness_matrix;
  List.iter
    (fun (witness, signers, _) ->
      let left =
        observe (fst original_compiled) (snd original_compiled) signers
      in
      let right =
        observe (fst renamed_compiled) (snd renamed_compiled) signers
      in
      assert_equal ~msg:(witness ^ " alpha reference")
        (reference_policy_bool left.reference)
        (reference_policy_bool right.reference);
      assert_equal ~msg:(witness ^ " alpha retained UPLC") left.retained
        right.retained)
    witness_matrix;
  let mutant = render_auth_source ~allow:[ "bob"; "carol" ] ~deny:[ bob_key ] () in
  let mutant_compiled = get_compilation "semantic mutant" mutant in
  assert_same_source_determinism "semantic mutant determinism" mutant
    mutant_compiled (get_compilation "semantic mutant repeat" mutant);
  let mutant_witnesses =
    [ ("allowed signer", [ carol_key ], true);
      ("blocked signer", [ bob_key ], false);
      ("unlisted signer", [ alice_key ], false) ]
  in
  assert_mutant_sensitivity (fst original_compiled) (snd original_compiled)
    (fst mutant_compiled) (snd mutant_compiled) mutant_witnesses;
  let goal_orders =
    [ ("allow-signatory-naf", [ "allow_member"; "tx_signatory"; "not blocked_member" ], false);
      ("allow-naf-signatory", [ "allow_member"; "not blocked_member"; "tx_signatory" ], false);
      ("signatory-allow-naf", [ "tx_signatory"; "allow_member"; "not blocked_member" ], false);
      ("signatory-naf-allow", [ "tx_signatory"; "not blocked_member"; "allow_member" ], false);
      ("naf-allow-signatory", [ "not blocked_member"; "allow_member"; "tx_signatory" ], true);
      ("naf-signatory-allow", [ "not blocked_member"; "tx_signatory"; "allow_member" ], true) ]
  in
  let layouts =
    [ ("declarations first", Declarations_first);
      ("facts and rule interleaved", Interleaved);
      ("facts and rule before declarations", Use_before_declaration) ]
  in
  List.iter
    (fun (layout_label, layout) ->
      List.iter
        (fun (order_label, goals, naf_first) ->
          let source = render_auth_source ~layout ~goals () in
          let first = get_compilation (layout_label ^ " " ^ order_label) source in
          let second =
            get_compilation (layout_label ^ " " ^ order_label ^ " repeat") source
          in
          assert_same_source_determinism
            (layout_label ^ " " ^ order_label) source first second;
          assert_scheduled_shape (layout_label ^ " " ^ order_label) source
            (fst first) ~naf_first;
          assert_observation_matrix (layout_label ^ " " ^ order_label)
            (fst first) (snd first) witness_matrix)
        goal_orders)
    layouts

let test_duplicate_bound_and_runtime_policy _ =
  let duplicate_allow = render_auth_source ~allow:[ "alice"; "alice"; "bob" ] () in
  let allow_spans = checked_fact_spans duplicate_allow "allow_member" in
  let duplicate_allow_error = expect_build_error "duplicate allow fact" duplicate_allow in
  assert_equal "CLOG-LC2-E-DUPLICATE-FACT" duplicate_allow_error.code;
  assert_equal (List.nth allow_spans 1) duplicate_allow_error.span;
  let duplicate_deny = render_auth_source ~deny:[ bob_key; bob_key ] () in
  let deny_spans = checked_fact_spans duplicate_deny "blocked_member" in
  let duplicate_deny_error = expect_build_error "duplicate deny fact" duplicate_deny in
  assert_equal "CLOG-LC2-E-DUPLICATE-FACT" duplicate_deny_error.code;
  assert_equal (List.nth deny_spans 1) duplicate_deny_error.span;
  let overlap = render_auth_source ~allow:[ "alice"; "bob" ] ~deny:[ bob_key ] () in
  let overlap_compiled = get_compilation "cross-table overlap" overlap in
  assert_same_source_determinism "cross-table overlap determinism" overlap
    overlap_compiled (get_compilation "cross-table overlap repeat" overlap);
  assert_observation_matrix "cross-table overlap" (fst overlap_compiled)
    (snd overlap_compiled) witness_matrix;
  expect_build_code "zero allow rows" "CLOG-LC2-E-BOUND"
    (render_auth_source ~allow:[] ~deny:[ bob_key ] ());
  let one_allow = render_auth_source ~allow:[ alice_key ] ~deny:[] () in
  let one_allow_compiled = get_compilation "one allow row" one_allow in
  assert_observation_matrix "one allow row" (fst one_allow_compiled)
    (snd one_allow_compiled) witness_matrix;
  let zero_deny = render_auth_source ~allow:[ alice_key ] ~deny:[] () in
  let zero_deny_compiled = get_compilation "zero deny rows" zero_deny in
  assert_observation_matrix "zero deny rows" (fst zero_deny_compiled)
    (snd zero_deny_compiled) witness_matrix;
  let eight_allow = List.init 8 (fun index -> "allow" ^ string_of_int index) in
  let eight_deny = List.init 8 (fun index -> "deny" ^ string_of_int index) in
  let eight_source = render_auth_source ~allow:eight_allow ~deny:eight_deny () in
  let eight_compiled = get_compilation "eight allow and deny rows" eight_source in
  assert_observation_matrix "eight allow and deny rows" (fst eight_compiled)
    (snd eight_compiled)
    [ ("allowed signer", [ resolve_signer (List.hd eight_allow) ], true);
      ("unlisted signer", [ resolve_signer "outsider" ], false) ];
  let nine_allow_one_overlap =
    render_auth_source
      ~allow:("alice" :: List.init 8 (fun index -> "allow" ^ string_of_int index))
      ~deny:[ alice_key ] ()
  in
  let nine_overlap_compiled =
    get_compilation "nine allow one overlap" nine_allow_one_overlap
  in
  assert_equal 8 (List.length (fst nine_overlap_compiled).eligible_keys);
  assert_observation_matrix "nine allow one overlap" (fst nine_overlap_compiled)
    (snd nine_overlap_compiled)
    [ ("eligible derived signer", [ resolve_signer "allow0" ], true);
      ("blocked overlap signer", [ alice_key ], false) ];
  let nine_deny_one_allow =
    render_auth_source
      ~allow:[ alice_key ]
      ~deny:(List.init 9 (fun index -> "deny" ^ string_of_int index)) ()
  in
  let nine_deny_compiled = get_compilation "nine deny rows" nine_deny_one_allow in
  assert_bool "nine deny rows keeps deny bound >= 9"
    (Z.compare (fst nine_deny_compiled).bounds.deny (Z.of_int 9) >= 0);
  assert_observation_matrix "nine deny rows" (fst nine_deny_compiled)
    (snd nine_deny_compiled)
    [ ("remaining eligible authority", [ alice_key ], true);
      ("unlisted signer", [ resolve_signer "outsider" ], false) ]

let test_more_than_eight_eligible_derived_rows_reject _ =
  let nine_eligible =
    render_auth_source
      ~allow:(List.init 9 (fun index -> "allow" ^ string_of_int index)) ~deny:[] ()
  in
  let _checked, rule = checked_rule nine_eligible in
  let derived_name = rule.head.predicate in
  let expected_span = rule.head.span in
  (match B.build ~filename:fixture nine_eligible with
   | Ok _ -> assert_failure "nine eligible derived rows must not build"
   | Error error ->
       assert_equal "CLOG-E2615" error.code;
       assert_equal expected_span error.span;
       assert_equal
         (Printf.sprintf
            "finite bound for derived predicate `%s` exceeded at row 9 (bound 8)"
            derived_name)
         error.message)

let test_ninth_runtime_signatory_rejects _ =
  let eight_allow = List.init 8 (fun index -> "allow" ^ string_of_int index) in
  let eight_runtime = render_auth_source ~allow:eight_allow ~deny:[] () in
  let eight_runtime_compiled = get_compilation "eight runtime signers" eight_runtime in
  let candidate = fst eight_runtime_compiled in
  let compiled = snd eight_runtime_compiled in
  let eight_signers = List.map resolve_signer eight_allow in
  let accepted = observe candidate compiled eight_signers in
  assert_equal ~msg:"eight runtime signers reference"
    (Reference_policy Reference_authorized)
    accepted.reference;
  assert_bool "eight runtime signers retained UPLC" accepted.retained;
  assert_equal Unit_success accepted.retained_class;
  (* Limit removal, 2026-10-14: the UPLC walk has no signatory cap.
     The reference executor still applies the planner finite bound. *)
  let ninth_signers = eight_signers @ [ resolve_signer "ninth" ] in
  let ninth_eval = C.evaluate compiled (expected_context ninth_signers) in
  assert_equal Unit_success (classify_eval ninth_eval);
  assert_bool "ninth runtime retained is authorized"
    (authorized_from_eval ninth_eval);
  let ninth_reference = reference_observation candidate ninth_signers in
  assert_reference_boundary "ninth runtime reference signatory bound"
    ninth_reference "CLOG-E2511" "exceeds finite bound"

let ben_pkh_hex =
  "070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3"

let render_single_allow_hex hex =
  String.concat "\n"
    [ "pred tx_signatory(payment_key_hash::out) is nondet.";
      "pred allow_member(payment_key_hash::in) is semidet.";
      "pred blocked_member(payment_key_hash::in) is semidet.";
      "pred authorized_now(payment_key_hash::out) is semidet.";
      Printf.sprintf "allow_member(\"%s\")." hex;
      "authorized_now(Key) :- tx_signatory(Key), allow_member(Key), not blocked_member(Key).";
      "" ]

let test_allow_member_hex_literal_builds _ =
  let source = render_single_allow_hex ben_pkh_hex in
  match B.build ~filename:fixture source with
  | Ok candidate ->
      assert_bool "hex allow fact produces one eligible key"
        (List.length candidate.eligible_keys = 1);
      (match Cabol_backend.Residual_line_dsl.decode_hex ben_pkh_hex with
       | Some bytes ->
           assert_bool "eligible key matches decoded ben PaymentKeyHash"
             (Bytes.equal (List.hd candidate.eligible_keys) bytes)
       | None -> assert_failure "ben PaymentKeyHash hex is invalid")
  | Error error -> assert_failure (B.format_error error)

let test_parallel_reentrant_variants _ =
  let source_a = render_auth_source ~allow:[ "alice"; "bob"; "carol" ] () in
  let source_b = render_auth_source ~allow:[ "dave"; "bob"; "carol" ] () in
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
  assert_observation_matrix "parallel A" (fst actual_a) (snd actual_a) witness_matrix;
  let source_b_witnesses =
    [ ("no signers", [], false);
      ("allowed signer", [ dave_key ], true);
      ("blocked signer", [ bob_key ], false);
      ("unlisted signer", [ alice_key ], false);
      ("mixed unlisted plus allowed", [ mallory_key; dave_key ], true);
      ("duplicate allowed signer", [ dave_key; dave_key ], true);
      ("duplicate blocked signer", [ bob_key; bob_key ], false) ]
  in
  assert_observation_matrix "parallel B" (fst actual_b) (snd actual_b)
    source_b_witnesses

let suite =
  "bounded-auth" >::: [
    "located-checked-planner-reference-backend" >:: test_located_checked_planned_reference_backend;
    "eligible-signers-live-context" >:: test_accepts_eligible_and_rejects_unlisted_or_blocked;
    "completed-lower-stratum-naf" >:: test_naf_is_completed_lower_stratum;
    "eval-classifier-mutation-control" >:: test_eval_classifier_mutation_control;
    "semantic-alpha-and-order-matrix" >:: test_semantic_alpha_and_order_matrix;
    "duplicate-bound-and-runtime-policy" >:: test_duplicate_bound_and_runtime_policy;
    "more-than-eight-eligible-derived-rows-reject" >:: test_more_than_eight_eligible_derived_rows_reject;
    "ninth-runtime-signatory-rejects" >:: test_ninth_runtime_signatory_rejects;
    "serial-determinism" >:: test_serial_determinism;
    "wrong-shape-fails-closed" >:: test_negative_wrong_shape;
    "negative-matrix" >:: test_negative_matrix;
    "generic-single-rule-scheduler" >:: test_generic_single_rule_scheduler;
    "same-stratum-negation" >:: test_same_stratum_negation_is_rejected;
    "candidate-revalidation" >:: test_candidate_revalidation;
    "allow-member-hex-literal" >:: test_allow_member_hex_literal_builds;
    "parallel-reentrant-variants" >:: test_parallel_reentrant_variants;
  ]

let () = run_test_tt_main suite
