(** C4e planner-certified terminal Count/Sum, typed comparison, and finite
    ground lower-stratum negation over C4b reference tables. *)

include Reference_types

type t = {
  analysis : Planner.t;
  cardano_analysis : Cardano_relations.t;
  relations : relation list;
  call_checks : call_check list;
  aggregate_checks : aggregate_check list;
  comparison_checks : comparison_check list;
  (* M-L (gap-closure 2026-10-03): observed evidence of every executed
     integer mul/div/mod evaluation goal. *)
  arithmetic_checks : arithmetic_check list;
  limitations : limitations;
}

module Runtime = Reference_runtime
module Aggregate = Reference_aggregate

let ( let* ) result f = match result with Ok value -> f value | Error _ as e -> e

let format_error error =
  Printf.sprintf "%s: %s: %s" error.code
    (Syntax.string_of_span error.span) error.message

let string_of_error = format_error

let error code span message = Error { code; span; message }

let default_span =
  {
    Syntax.start_pos = { filename = "<reference-executor>"; line = 1; column = 1 };
    end_pos = { filename = "<reference-executor>"; line = 1; column = 1 };
  }

let contains_count (rule : Planner.rule_plan) =
  List.exists (fun (goal : Planner.scheduled_goal) -> Option.is_some goal.goal.aggregate)
    rule.goals

let contains_comparison (rule : Planner.rule_plan) =
  List.exists
    (fun (goal : Planner.scheduled_goal) -> Option.is_some goal.comparison_evidence)
    rule.goals

let contains_negation (rule : Planner.rule_plan) =
  List.exists (fun (goal : Planner.scheduled_goal) -> goal.goal.negated) rule.goals

let first_negated_span (analysis : Planner.t) =
  List.find_map
    (fun (rule : Planner.rule_plan) ->
      List.find_map
        (fun (goal : Planner.scheduled_goal) ->
          if goal.goal.negated then Some goal.goal.span else None)
        rule.goals)
    analysis.rules

let first_aggregate_span (analysis : Planner.t) =
  List.find_map
    (fun (rule : Planner.rule_plan) ->
      List.find_map
        (fun (goal : Planner.scheduled_goal) ->
          if Option.is_some goal.goal.aggregate then Some goal.goal.span else None)
        rule.goals)
    analysis.rules

let checked_first_span (program : Checked.program) =
  match program with
  | statement :: _ -> statement.span
  | [] -> default_span

let validate_authoritative_plan cardano =
  let supplied = cardano.Cardano_relations.planner in
  let has_count_schedule (analysis : Planner.t) =
    List.exists
      (fun (rule : Planner.rule_plan) ->
        List.exists
          (fun (goal : Planner.scheduled_goal) ->
            Option.is_some goal.goal.aggregate)
          rule.goals)
      analysis.rules
  in
  let has_comparison_schedule (analysis : Planner.t) =
    List.exists (fun (rule : Planner.rule_plan) -> contains_comparison rule)
      analysis.rules
  in
  let* canonical =
    match Planner.plan ~bounds:cardano.configured_bounds cardano.checked_program with
    | Ok plan -> Ok plan
    | Error planner_error ->
        error "CLOG-E2617" planner_error.span
          ("planner-certified schedule is invalid: " ^ planner_error.message)
  in
  let first_comparison_span (analysis : Planner.t) =
    List.find_map
      (fun (rule : Planner.rule_plan) ->
        List.find_map
          (fun (goal : Planner.scheduled_goal) ->
            Option.map
              (fun (evidence : Planner.comparison_evidence) -> evidence.comparison_span)
              goal.comparison_evidence)
          rule.goals)
      analysis.rules
  in
  let same_explanation = String.equal (Planner.explain supplied) (Planner.explain canonical) in
  let has_negation =
    List.exists contains_negation supplied.rules
    || List.exists contains_negation canonical.rules
  in
  if supplied = canonical then Ok supplied
  else if has_negation then
    error "CLOG-E2617"
      (Option.value (first_negated_span supplied)
         ~default:(Option.value (first_negated_span canonical) ~default:(checked_first_span cardano.checked_program)))
      "planner-certified negation authority does not match the freshly rebuilt checked analysis"
  else if same_explanation then Ok supplied
  else if has_count_schedule supplied || has_count_schedule canonical
          || has_comparison_schedule supplied || has_comparison_schedule canonical then
    error "CLOG-E2617"
      (match first_comparison_span supplied with
       | Some span -> span
       | None ->
           (match first_comparison_span canonical with
            | Some span -> span
            | None -> checked_first_span cardano.checked_program))
      "planner-certified schedule does not match the checked program and predicate evidence"
  else
    (* Ordinary scheduled-state hardening remains in the execution traversal so
       its located E2611 diagnostics are preserved.  The canonical plan was
       still rebuilt and compared above for every execution. *)
    Ok supplied

let validate_external_bound cardano =
  match Cardano_relations.validate_external_tables cardano with
  | Ok () -> Ok ()
  | Error external_error ->
      error external_error.code external_error.span external_error.message

let input_key (declaration : Checked.declaration) span values =
  let* () = Runtime.validate_tuple declaration span "relation row tuple" values in
  let rec loop arguments values acc =
    match (arguments, values) with
    | [], [] -> Ok (List.rev acc)
    | (argument : Checked.declaration_argument) :: arguments, value :: values ->
        let acc = match argument.mode with Checked.In -> value :: acc | Checked.Out -> acc in
        loop arguments values acc
    | _ -> error "CLOG-E2610" span "relation row has inconsistent arity"
  in
  loop declaration.arguments values []

let goal_in_key substitution (goal : Checked.goal)
    (declaration : Checked.declaration) =
  let rec loop arguments terms acc =
    match (arguments, terms) with
    | [], [] -> Ok (List.rev acc)
    | (argument : Checked.declaration_argument) :: arguments,
      (term : Checked.term) :: terms ->
        if argument.typ <> term.typ then
          error "CLOG-E2612" term.span
            "checked goal term type does not match its declared relation column"
        else (
          match argument.mode with
          | Checked.Out -> loop arguments terms acc
          | Checked.In ->
              let* value =
                match term.source with
                | Syntax.Variable name -> (
                    match Runtime.find_binding name substitution with
                    | Some (_, value) -> Ok value
                    | None ->
                        error "CLOG-E2611" term.span
                          (Printf.sprintf "scheduled input variable `%s` is not bound" name))
                | Syntax.Integer_literal _ | Syntax.String_literal _ | Syntax.Atom _ ->
                    Runtime.literal_value term
                | Syntax.Compound _ ->
                    error "CLOG-E2604" term.span "Compound terms are unsupported"
              in
              if Runtime.type_matches argument.typ value then
                loop arguments terms (value :: acc)
              else
                error "CLOG-E2612" term.span
                  "scheduled input value has the wrong tagged type")
    | [], _ :: _ | _ :: _, [] ->
        error "CLOG-E2612" goal.span "checked goal has inconsistent arity"
  in
  loop declaration.arguments goal.atom.arguments []

let determinism_passes determinism count =
  match determinism with
  | Checked.Det -> Z.equal count Z.one
  | Checked.Semidet -> Z.compare count Z.one <= 0
  | Checked.Multi -> Z.compare count Z.one >= 0
  | Checked.Nondet -> true

let determinism_expectation = function
  | Checked.Det -> "exactly 1"
  | Checked.Semidet -> "at most 1"
  | Checked.Multi -> "at least 1"
  | Checked.Nondet -> "any count"

let count_key_matches (relation : Runtime.relation) key span =
  let rec loop count = function
    | [] -> Ok count
    | (row : Runtime.row) :: rows ->
        let* row_key = input_key relation.declaration span row.values in
        let count =
          if Runtime.tuple_equal row_key key then Z.add count Z.one else count
        in
        loop count rows
  in
  loop Z.zero relation.rows

let replay_ordinary_goal relations (goal : Planner.scheduled_goal) substitution =
  let* () =
    Runtime.ensure_binding_state goal.goal.span "before goal (replay)"
      goal.binding_before substitution
  in
  let* relation =
    match Runtime.declaration_for_relation relations goal.goal.atom.predicate with
    | Some relation -> Ok relation
    | None ->
        error "CLOG-E2614" goal.goal.span
          (Printf.sprintf "goal refers to unknown relation `%s`" goal.goal.atom.predicate)
  in
  let* key = goal_in_key substitution goal.goal relation.declaration in
  (* V-L: a computed relation is re-derived at replay time, exactly as the
     execution path derived it, so its observed solution count is the
     computed one (exactly one det solution per ground key). T-L: the
     observed count is the computed row count itself — one det sum
     solution, zero-or-one fence solutions — never a hardcoded success
     count, so a FALSE fence replays honestly as match_count=0. *)
  let* candidate_rows =
    match relation.computed with
    | Some _ -> Runtime.computed_rows relations relation goal.goal substitution
    | None -> Ok relation.rows
  in
  let* match_count =
    match relation.computed with
    | Some _ -> Ok (Z.of_int (List.length candidate_rows))
    | None -> count_key_matches relation key goal.goal.span
  in
  let passed = determinism_passes relation.declaration.determinism match_count in
  let check =
    {
      predicate = goal.goal.atom.predicate;
      determinism = relation.declaration.determinism;
      goal_span = goal.goal.span;
      inputs = key;
      match_count;
      passed;
    }
  in
  if not passed then
    error "CLOG-E2616" goal.goal.span
      (Printf.sprintf
         "observed call to `%s` (%s) matched %s rows for key %s; declared determinism requires %s"
         goal.goal.atom.predicate
         (Checked.string_of_determinism relation.declaration.determinism)
         (Z.to_string match_count) (Fact_catalog.string_of_tuple key)
         (determinism_expectation relation.declaration.determinism))
  else
    let rec matched acc = function
      | [] -> Ok (List.rev acc)
      | (row : Runtime.row) :: rows ->
          let* unified = Runtime.unify_goal relation.declaration goal.goal row substitution in
          (match unified with
          | None -> matched acc rows
          | Some next_substitution ->
              let* () =
                Runtime.ensure_binding_state goal.goal.span "after goal (replay)"
                  goal.binding_after next_substitution
              in
              matched (next_substitution :: acc) rows)
    in
    let* substitutions = matched [] candidate_rows in
    Ok (check, substitutions)

let replay_negative_goal relations (goal : Planner.scheduled_goal) substitution =
  let* () =
    Runtime.ensure_binding_state goal.goal.span "before goal (replay)"
      goal.binding_before substitution
  in
  let* relation =
    match Runtime.declaration_for_relation relations goal.goal.atom.predicate with
    | Some relation -> Ok relation
    | None ->
        error "CLOG-E2614" goal.goal.span
          (Printf.sprintf "goal refers to unknown relation `%s`" goal.goal.atom.predicate)
  in
  let* grounded_tuple =
    Runtime.ground_goal_tuple substitution goal.goal relation.declaration
  in
  let* matched, _inspected_row_ids =
    Runtime.negative_inspection relation.declaration goal.goal.span grounded_tuple relation
  in
  let* () =
    Runtime.ensure_binding_state goal.goal.span "after goal (replay)"
      goal.binding_after substitution
  in
  if matched then Ok [] else Ok [ substitution ]

let dedup_call_checks checks =
  let rec dedup seen = function
    | [] -> List.rev seen
    | (check : call_check) :: rest ->
        let duplicate =
          List.exists
            (fun (other : call_check) ->
              String.equal check.predicate other.predicate
              && check.goal_span = other.goal_span
              && Runtime.tuple_equal check.inputs other.inputs)
            seen
        in
        if duplicate then dedup seen rest else dedup (check :: seen) rest
  in
  dedup [] checks

let collect_call_checks relations (rules : Planner.rule_plan list) =
  let rec replay_goals checks substitutions = function
    | [] -> Ok checks
    | (goal : Planner.scheduled_goal) :: rest ->
        if Option.is_some goal.goal.aggregate
           || Option.is_some goal.comparison_evidence
           || Option.is_some goal.arithmetic_evidence
        then replay_goals checks substitutions rest
        else if goal.goal.negated then
          let rec each checks = function
            | [] -> Ok checks
            | substitution :: substitutions ->
                let* successors = replay_negative_goal relations goal substitution in
                let* checks = replay_goals checks successors rest in
                each checks substitutions
          in
          each checks substitutions
        else
          let rec each checks = function
            | [] -> Ok checks
            | substitution :: substitutions ->
                let* check, matched = replay_ordinary_goal relations goal substitution in
                let* checks = replay_goals (check :: checks) matched rest in
                each checks substitutions
          in
          each checks substitutions
  in
  let rec rules_loop acc = function
    | [] -> Ok (List.rev acc)
    | rule :: rules ->
        if contains_count rule then rules_loop acc rules
        else
          let* checks = replay_goals [] [ [] ] rule.goals in
          rules_loop (List.rev_append checks acc) rules
  in
  let* checks = rules_loop [] rules in
  Ok (dedup_call_checks checks)

let dedup_aggregate_checks checks =
  let same left right =
    String.equal left.relation right.relation
    && Runtime.tuple_equal left.key right.key
    && left.aggregate_source_index = right.aggregate_source_index
    && left.aggregate_span = right.aggregate_span
  in
  let rec loop seen = function
    | [] -> List.rev seen
    | (check : aggregate_check) :: rest ->
        if List.exists (same check) seen then loop seen rest
        else loop (check :: seen) rest
  in
  loop [] checks

let dedup_comparison_checks checks =
  (* annotated: [arithmetic_check] now also carries left/right/goal_span/
     source_index labels, so the label inference here must be pinned to the
     comparison type *)
  let same (left : comparison_check) (right : comparison_check) =
    left.left = right.left && left.right = right.right
    && left.operator = right.operator
    && left.goal_span = right.goal_span
    && left.comparison_span = right.comparison_span
    && left.source_index = right.source_index
    && Bool.equal left.passed right.passed
  in
  let rec loop seen = function
    | [] -> List.rev seen
    | (check : comparison_check) :: rest ->
        if List.exists (same check) seen then loop seen rest
        else loop (check :: seen) rest
  in
  loop [] checks

(* M-L: identity of an executed arithmetic evaluation — same operator, same
   operand values, same result binding, same located goal. *)
let dedup_arithmetic_checks checks =
  let same (left : arithmetic_check) (right : arithmetic_check) =
    left.operator = right.operator
    && Z.equal left.left right.left
    && Z.equal left.right right.right
    && Z.equal left.result right.result
    && String.equal left.result_name right.result_name
    && left.goal_span = right.goal_span
    && left.arithmetic_span = right.arithmetic_span
    && left.source_index = right.source_index
  in
  let rec loop seen = function
    | [] -> List.rev seen
    | (check : arithmetic_check) :: rest ->
        if List.exists (same check) seen then loop seen rest
        else loop (check :: seen) rest
  in
  loop [] checks

let execute cardano =
  let* analysis = validate_authoritative_plan cardano in
  let* () = validate_external_bound cardano in
  match
    List.find_map
      (fun (statement : Checked.statement) ->
        match statement.form with
        | Checked.Query query -> Some query.span
        | Checked.Predicate _ | Checked.Fact _ | Checked.Rule _ -> None)
      cardano.checked_program
  with
  | Some span -> error "CLOG-E2601" span "source Query execution is unsupported"
  | None ->
      let* relations = Runtime.build_relations cardano in
      let* rules = Runtime.sorted_rules analysis analysis.rules in
      let count_rules, ordinary_rules =
        List.partition contains_count rules
      in
      let* () =
        match first_negated_span analysis, first_aggregate_span analysis with
        | Some span, Some _ ->
            error "CLOG-E2602" span
              "mixed executable negation with Count/Sum remains deferred in the host reference executor"
        | Some _, None | None, Some _ | None, None -> Ok ()
      in
      let* () =
        match Runtime.check_recursion analysis with
        | Some span -> error "CLOG-E2603" span "positive recursion is deferred"
        | None -> Ok ()
      in
      let* () =
        match Runtime.check_compounds cardano.checked_program with
        | Some span -> error "CLOG-E2604" span "Compound terms are unsupported"
        | None -> Ok ()
      in
      let* () =
        let program = cardano.checked_program in
        match
          List.find_map
            (fun (rule : Planner.rule_plan) ->
              match
                List.find_opt
                  (fun (statement : Checked.statement) ->
                    match statement.form with
                    | Checked.Predicate declaration ->
                        declaration.name = rule.head.predicate
                        && declaration.multiplicity = Checked.Bag
                    | Checked.Fact _ | Checked.Rule _ | Checked.Query _ -> false)
                  program
              with
              | Some statement -> Some statement.span
              | None -> None)
            rules
        with
        | Some span ->
            error "CLOG-E2605" span "rule execution for Bag predicates is unsupported"
        | None -> Ok ()
      in
      let* relations, ordinary_comparison_checks, ordinary_arithmetic_checks =
        Runtime.run_rules analysis relations ordinary_rules
      in
      let* relations, aggregate_checks, aggregate_call_checks,
          aggregate_comparison_checks, aggregate_arithmetic_checks =
        Aggregate.run_rules analysis relations count_rules
      in
      let* ordinary_call_checks = collect_call_checks relations ordinary_rules in
      let call_checks =
        dedup_call_checks (ordinary_call_checks @ aggregate_call_checks)
      in
      let comparison_checks =
        dedup_comparison_checks
          (ordinary_comparison_checks @ aggregate_comparison_checks)
      in
      let arithmetic_checks =
        dedup_arithmetic_checks
          (ordinary_arithmetic_checks @ aggregate_arithmetic_checks)
      in
      let has_aggregates = count_rules <> [] in
      Ok
        {
          analysis;
          cardano_analysis = cardano;
          relations;
          call_checks;
          aggregate_checks = dedup_aggregate_checks aggregate_checks;
          comparison_checks;
          arithmetic_checks;
          limitations =
            {
              extensional_tables = Supported;
              positive_rule_execution = Supported;
              source_query_execution = Deferred;
              negation = Supported;
              recursion = Deferred;
              compound_terms = Deferred;
              call_determinism = Supported;
              aggregates = if has_aggregates then Supported else Deferred;
              script_context_decoding = Deferred;
              residual_uplc_lowering = Deferred;
              (* Mirrored from the Cardano relations analysis so the
                 divergence travels with every reference view (CLI plan
                 JSON included), not only Cardano_relations.explain. *)
              tx_output_residual_sum_multiplicity =
                (match cardano.limitations.tx_output_residual_sum_multiplicity with
                 | Cardano_relations.Supported -> Supported
                 | Cardano_relations.Deferred -> Deferred);
            };
        }

let lookup_by_inputs result ~predicate ~inputs =
  match Runtime.declaration_for_relation result.relations predicate with
  | None ->
      error "CLOG-E2606" default_span (Printf.sprintf "unknown relation `%s`" predicate)
  | Some relation ->
      let rec expected_count count = function
        | [] -> Ok count
        | (argument : Checked.declaration_argument) :: arguments ->
            expected_count
              (if argument.mode = Checked.In then count + 1 else count)
              arguments
      in
      let rec input_types expected inputs =
        match (expected, inputs) with
        | [], [] -> Ok ()
        | typ :: expected, value :: inputs ->
            if Runtime.type_matches typ value then input_types expected inputs
            else
              error "CLOG-E2608" relation.declaration.span
                (Printf.sprintf "input for `%s` has type %s, expected %s" predicate
                   (Fact_catalog.string_of_value value) (Checked.string_of_typ typ))
        | _ -> error "CLOG-E2607" relation.declaration.span "lookup input tuple has inconsistent arity"
      in
      let rec types acc = function
        | [] -> Ok (List.rev acc)
        | (argument : Checked.declaration_argument) :: arguments ->
            let acc = if argument.mode = Checked.In then argument.typ :: acc else acc in
            types acc arguments
      in
      let* expected = types [] relation.declaration.arguments in
      let* actual = expected_count 0 relation.declaration.arguments in
      let provided = List.length inputs in
      if actual <> provided then
        error "CLOG-E2607" relation.declaration.span
          (Printf.sprintf "relation `%s` expects %d input values, found %d"
             predicate actual provided)
      else
        let* () = input_types expected inputs in
        let rec rows_for acc = function
          | [] -> Ok (List.rev acc)
          | (row : Runtime.row) :: rows ->
              let* row_inputs = input_key relation.declaration relation.declaration.span row.values in
              let acc = if Runtime.tuple_equal row_inputs inputs then row :: acc else acc in
              rows_for acc rows
        in
        rows_for [] relation.rows

let span_str = Syntax.string_of_span

let proof_name = function
  | Source_fact { row_id; _ } -> "source:" ^ row_id
  | External_signatory { row_id; fixture_index } ->
      Printf.sprintf "external:%s:index=%s" row_id (Z.to_string fixture_index)
  | External_typed { relation; row_id; fixture_index } ->
      Printf.sprintf "external:%s:%s:index=%s" relation row_id
        (Z.to_string fixture_index)
  | Negative_absence { predicate; grounded_tuple; source_index; scheduled_index;
                       goal_span; finite_bound; caller_stratum; callee_stratum;
                       inspected_row_ids } ->
      Printf.sprintf
        "negative-absence:%s:tuple=%s:source=%d:scheduled=%d:span=%s:bound=%s:caller-stratum=%d:callee-stratum=%d:inspected=%s"
        predicate (Fact_catalog.string_of_tuple grounded_tuple) source_index
        scheduled_index (span_str goal_span) (Z.to_string finite_bound)
        caller_stratum callee_stratum (String.concat "," inspected_row_ids)
  | Rule_application { predicate; rule_span; _ } ->
      Printf.sprintf "rule:%s:%s" predicate (span_str rule_span)
  | Computed_sum { relation; enumeration; key; total } ->
      Printf.sprintf "computed-sum:%s:enumeration=%s:key=%s:total=%s" relation
        enumeration (Fact_catalog.string_of_tuple key) (Z.to_string total)
  | Validity_strict_before { relation; bound; upper } ->
      Printf.sprintf "validity-strict-before:%s:bound=%s:upper=%s" relation
        (Z.to_string bound) (Z.to_string upper)

let rec explain_proof indent proof =
  let p = String.make indent ' ' in
  match proof with
  | Source_fact { predicate; row_id; span } ->
      [ Printf.sprintf "%ssource-proof predicate=%s row_id=%s span=%s" p predicate row_id
          (span_str span) ]
  | External_signatory { row_id; fixture_index } ->
      [ Printf.sprintf "%sexternal-proof row_id=%s fixture_index=%s" p row_id
          (Z.to_string fixture_index) ]
  | External_typed { relation; row_id; fixture_index } ->
      [ Printf.sprintf
          "%sexternal-proof relation=%s row_id=%s fixture_index=%s" p relation
          row_id (Z.to_string fixture_index) ]
  | Computed_sum { relation; enumeration; key; total } ->
      [ Printf.sprintf
          "%scomputed-sum-proof relation=%s enumeration=%s key=%s total=%s" p
          relation enumeration
          (Fact_catalog.string_of_tuple key)
          (Z.to_string total) ]
  | Validity_strict_before { relation; bound; upper } ->
      [ Printf.sprintf
          "%svalidity-strict-before-proof relation=%s bound=%s upper=%s \
           strictness=u<t" p relation (Z.to_string bound) (Z.to_string upper) ]
  | Negative_absence { predicate; grounded_tuple; source_index; scheduled_index;
                       goal_span; finite_bound; caller_stratum; callee_stratum;
                       inspected_row_ids } ->
      [ Printf.sprintf
          "%snegative-absence predicate=%s tuple=%s source_index=%d scheduled_index=%d goal_span=%s finite_bound=%s caller_stratum=%d callee_stratum=%d inspected_row_ids=[%s]"
          p predicate (Fact_catalog.string_of_tuple grounded_tuple) source_index
          scheduled_index (span_str goal_span) (Z.to_string finite_bound)
          caller_stratum callee_stratum (String.concat "," inspected_row_ids) ]
  | Rule_application { predicate; rule_span; goals } ->
      Printf.sprintf "%srule-proof predicate=%s rule_span=%s" p predicate
        (span_str rule_span)
      :: List.concat_map
           (fun (g : goal_witness) ->
             Printf.sprintf
               "%s  goal scheduled_index=%d source_index=%d predicate=%s row_id=%s span=%s"
               p g.scheduled_index g.source_index g.predicate g.row_id
               (span_str g.goal_span)
             :: (match g.count_observation, g.comparison_observation,
                       g.arithmetic_observation
                 with
                 | Some observation, _, _ ->
                     explain_aggregate_observation (indent + 4) observation
                 | None, Some observation, _ ->
                     explain_comparison_observation (indent + 4) observation
                 | None, None, Some observation ->
                     explain_arithmetic_observation (indent + 4) observation
                 | None, None, None -> explain_proof (indent + 4) g.proof))
           goals

and explain_aggregate_observation indent (check : aggregate_check) =
  let p = String.make indent ' ' in
  let header =
    match check.operation with
    | Planner.Count ->
        Printf.sprintf
          "%scount-observation relation=%s key=%s result=%s count=%s multiplicity=%s bound=%s source_index=%d span=%s yielded_solutions=%s passed=%b"
          p check.relation (Fact_catalog.string_of_tuple check.key) check.result_name
          (Z.to_string check.count) (Fact_catalog.multiplicity_name check.multiplicity)
          (Z.to_string check.finite_bound) check.aggregate_source_index
          (span_str check.aggregate_span) (Z.to_string check.yielded_solutions) check.passed
    | Planner.Sum { value_name; value_selector; value_span;
                    value_target_span; value_column; value_type } ->
        let selector =
          Printf.sprintf " selector=%s selector_name=%s selector_span=%s selector_target_span=%s selector_column=%d selector_type=%s"
            (Syntax.string_of_term
               { Syntax.node = value_selector.source; span = value_selector.span })
            value_name (span_str value_span) (span_str value_target_span) value_column
            (Checked.string_of_typ value_type)
        in
        Printf.sprintf
          "%ssum-observation relation=%s key=%s result=%s sum=%s match_count=%s multiplicity=%s bound=%s source_index=%d span=%s yielded_solutions=%s passed=%b%s"
          p check.relation (Fact_catalog.string_of_tuple check.key) check.result_name
          (Z.to_string check.result) (Z.to_string check.match_count)
          (Fact_catalog.multiplicity_name check.multiplicity)
          (Z.to_string check.finite_bound) check.aggregate_source_index
          (span_str check.aggregate_span) (Z.to_string check.yielded_solutions)
          check.passed selector
  in
  header
  :: List.concat_map
       (fun (matched : count_match) ->
         Printf.sprintf "%s  matched-row row_id=%s" p matched.matched_row_id
         :: explain_proof (indent + 4) matched.matched_proof)
       check.matched

and explain_comparison_observation indent (check : comparison_check) =
  let p = String.make indent ' ' in
  [ Printf.sprintf
      "%scomparison-observation left=%s operator=%s right=%s source_index=%d passed=%b goal_span=%s comparison_span=%s"
      p (Z.to_string check.left)
      (Syntax.string_of_comparison_operator check.operator)
      (Z.to_string check.right) check.source_index
      check.passed (span_str check.goal_span) (span_str check.comparison_span) ]

and explain_arithmetic_observation indent (check : arithmetic_check) =
  let p = String.make indent ' ' in
  [ Printf.sprintf
      "%sarithmetic-observation operator=%s left=%s right=%s result=%s result_name=%s source_index=%d goal_span=%s arithmetic_span=%s"
      p (Syntax.string_of_arithmetic_operator check.operator)
      (Z.to_string check.left) (Z.to_string check.right)
      (Z.to_string check.result) check.result_name check.source_index
      (span_str check.goal_span) (span_str check.arithmetic_span) ]

let explain result =
  let bounds =
    List.map
      (fun (pp : Planner.predicate_plan) ->
        Printf.sprintf "bound predicate=%s finite_bound=%s stratum=%d" pp.name
          (Z.to_string pp.finite_bound) pp.stratum)
      result.analysis.predicates
  in
  let rows =
    List.concat_map
      (fun (relation : relation) ->
        List.concat_map
          (fun (row : row) ->
            Printf.sprintf
              "relation %s row id=%s tuple=%s primary=%s discarded_derivations=%d"
              relation.declaration.name row.id
              (Fact_catalog.string_of_tuple row.values) (proof_name row.proof)
              (List.length row.discarded_derivations)
            :: explain_proof 2 row.proof
            @ List.concat
                (List.mapi
                   (fun index proof ->
                     Printf.sprintf "  discarded_derivation index=%d" index
                     :: explain_proof 4 proof)
                   row.discarded_derivations))
          relation.rows)
      result.relations
  in
  let call_checks =
    List.map
      (fun (check : call_check) ->
        Printf.sprintf
          "call-check predicate=%s determinism=%s inputs=%s match_count=%s passed=%b span=%s"
          check.predicate (Checked.string_of_determinism check.determinism)
          (Fact_catalog.string_of_tuple check.inputs) (Z.to_string check.match_count)
          check.passed (span_str check.goal_span))
      result.call_checks
  in
  let aggregate_checks =
    List.map
      (fun (check : aggregate_check) ->
        match check.operation with
        | Planner.Count ->
            Printf.sprintf
              "aggregate-check relation=%s key=%s result=%s count=%s multiplicity=%s bound=%s source_index=%d yielded_solutions=%s passed=%b span=%s matched_row_ids=%s"
              check.relation (Fact_catalog.string_of_tuple check.key) check.result_name
              (Z.to_string check.count) (Fact_catalog.multiplicity_name check.multiplicity)
              (Z.to_string check.finite_bound) check.aggregate_source_index
              (Z.to_string check.yielded_solutions) check.passed
              (span_str check.aggregate_span)
              (String.concat "," (List.map (fun row -> row.matched_row_id) check.matched))
        | Planner.Sum { value_name = _; value_selector; value_span;
                        value_target_span; value_column; value_type } ->
            Printf.sprintf
              "aggregate-check operation=Sum relation=%s key=%s result=%s sum=%s match_count=%s multiplicity=%s bound=%s source_index=%d yielded_solutions=%s passed=%b span=%s selector=%s selector_span=%s selector_target_span=%s selector_column=%d selector_type=%s matched_row_ids=%s"
              check.relation (Fact_catalog.string_of_tuple check.key) check.result_name
              (Z.to_string check.result) (Z.to_string check.match_count)
              (Fact_catalog.multiplicity_name check.multiplicity)
              (Z.to_string check.finite_bound) check.aggregate_source_index
              (Z.to_string check.yielded_solutions) check.passed
              (span_str check.aggregate_span)
              (Syntax.string_of_term
                 { Syntax.node = value_selector.source; span = value_selector.span })
              (span_str value_span) (span_str value_target_span) value_column
              (Checked.string_of_typ value_type)
              (String.concat "," (List.map (fun row -> row.matched_row_id) check.matched)))
      result.aggregate_checks
  in
  let comparison_checks =
    List.map
      (fun (check : comparison_check) ->
        Printf.sprintf
          "comparison-check left=%s operator=%s right=%s source_index=%d passed=%b goal_span=%s comparison_span=%s"
          (Z.to_string check.left)
          (Syntax.string_of_comparison_operator check.operator)
          (Z.to_string check.right) check.source_index
          check.passed (span_str check.goal_span) (span_str check.comparison_span))
      result.comparison_checks
  in
  let arithmetic_checks =
    List.map
      (fun (check : arithmetic_check) ->
        Printf.sprintf
          "arithmetic-check operator=%s left=%s right=%s result=%s result_name=%s source_index=%d goal_span=%s arithmetic_span=%s"
          (Syntax.string_of_arithmetic_operator check.operator)
          (Z.to_string check.left) (Z.to_string check.right)
          (Z.to_string check.result) check.result_name check.source_index
          (span_str check.goal_span) (span_str check.arithmetic_span))
      result.arithmetic_checks
  in
  String.concat "\n"
    ([ "cardalog reference executor C4e";
       "planner-scheduled positive Set rule execution Supported";
       "observed-call determinism validation Supported";
       "planner-certified terminal Count/Sum execution Supported only for positive, finite, acyclic aggregate rules over stable Set/Bag tables";
       "aggregate observed evidence: every executed Count/Sum yields exactly one solution";
       "planner-certified positive Integer comparison execution Supported with exact Z arithmetic";
       "planner-certified integer mul/div/mod evaluation Supported with exact Z arithmetic (truncating div, dividend-sign rem; zero divisor fails closed)";
       "cardano_analysis retained; Planner available as cardano_analysis.planner";
       "source, external, derived, Count, and comparison provenance rendered recursively";
       "source Query execution Deferred";
       "finite planner-certified ground negation in completed lower strata Supported";
       "recursion Deferred";
       "Compound terms Deferred";
       "aggregate+negation composition, ScriptContext decoding, validator decisions, residual/UPLC lowering Deferred" ]
    @ bounds @ rows @ call_checks @ aggregate_checks @ comparison_checks
    @ arithmetic_checks)
