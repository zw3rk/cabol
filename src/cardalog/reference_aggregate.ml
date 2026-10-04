open Reference_types

module Runtime = Reference_runtime

type error = Reference_types.error
type substitution = (string * Fact_catalog.value) list
type state = substitution * goal_witness list

let ( let* ) result f = match result with Ok value -> f value | Error _ as e -> e

let error code span message = Error { Reference_types.code; span; message }

let aggregate_result (goal : Checked.goal) =
  match goal.aggregate with
  | Some (Checked.Count { result; _ }) -> Ok result
  | Some (Checked.Sum { result; _ }) -> Ok result
  | None ->
      error "CLOG-E2617" goal.span
        "planner-certified aggregate evidence is missing from the scheduled goal"

let key_for_substitution (evidence : Planner.aggregate_evidence)
    (goal : Checked.goal) (substitution : substitution) =
  let rec loop arguments terms acc =
    match (arguments, terms) with
    | [], [] -> Ok (List.rev acc)
    | (argument : Checked.declaration_argument) :: arguments,
      (term : Checked.term) :: terms ->
        if argument.typ <> term.typ then
          error "CLOG-E2617" term.span
            "Count evidence and scheduled target have different checked types"
        else (
          match argument.mode, term.source with
          | Checked.Out, Syntax.Variable "_" -> loop arguments terms acc
          | Checked.In, Syntax.Compound _ ->
              error "CLOG-E2617" term.span
                "Compound terms are not valid in a planner-certified Count key"
          | Checked.In, Syntax.Variable name -> (
              match Runtime.find_binding name substitution with
              | Some (_, value) when Runtime.type_matches argument.typ value ->
                  loop arguments terms (value :: acc)
              | Some _ ->
                  error "CLOG-E2617" term.span
                    "Count key binding has the wrong tagged type"
              | None ->
                  error "CLOG-E2617" term.span
                    (Printf.sprintf "Count key variable `%s` is not bound at runtime" name))
          | Checked.In, (Syntax.Integer_literal _ | Syntax.String_literal _ | Syntax.Atom _) ->
              let* value = Runtime.literal_value term in
              if Runtime.type_matches argument.typ value then
                loop arguments terms (value :: acc)
              else
                error "CLOG-E2617" term.span
                  "Count key literal has the wrong tagged type"
          | Checked.Out, _ ->
              error "CLOG-E2617" term.span
                "Count target Out column is not exactly anonymous `_`")
    | [], _ :: _ | _ :: _, [] ->
        error "CLOG-E2617" goal.span
          "Count evidence and scheduled target have inconsistent arity"
  in
  loop evidence.counted_declaration.arguments goal.atom.arguments []

let row_key (declaration : Checked.declaration) span values =
  let rec loop arguments values acc =
    match (arguments, values) with
    | [], [] -> Ok (List.rev acc)
    | (argument : Checked.declaration_argument) :: arguments, value :: values ->
        if Runtime.type_matches argument.typ value then
          let acc =
            match argument.mode with Checked.In -> value :: acc | Checked.Out -> acc
          in
          loop arguments values acc
        else
          error "CLOG-E2617" span
            "runtime Count row has a value outside the checked declaration schema"
    | _ ->
        error "CLOG-E2617" span
          "runtime Count row has inconsistent arity"
  in
  loop declaration.arguments values []

let count_rows (relation : Runtime.relation) key span =
  let rec loop count matched = function
    | [] -> Ok (count, List.rev matched)
    | (row : Runtime.row) :: rows ->
        let* row_key = row_key relation.declaration span row.values in
        if Runtime.tuple_equal row_key key then
          loop (Z.add count Z.one)
            ({ matched_row_id = row.id; matched_proof = row.proof } :: matched)
            rows
        else loop count matched rows
  in
  loop Z.zero [] relation.rows

let input_key (declaration : Checked.declaration) span values =
  let* () = Runtime.validate_tuple declaration span "relation row tuple" values in
  let rec loop arguments values acc =
    match (arguments, values) with
    | [], [] -> Ok (List.rev acc)
    | (argument : Checked.declaration_argument) :: arguments, value :: values ->
        let acc =
          match argument.mode with Checked.In -> value :: acc | Checked.Out -> acc
        in
        loop arguments values acc
    | _ -> error "CLOG-E2610" span "relation row has inconsistent arity"
  in
  loop declaration.arguments values []

let goal_in_key substitution (goal : Checked.goal)
    (declaration : Checked.declaration) =
  let rec loop arguments terms acc =
    match (arguments, terms) with
    | [], [] -> Ok (List.rev acc)
    | [], _ :: _ | _ :: _, [] ->
        error "CLOG-E2612" goal.span "checked goal has inconsistent arity"
    | (argument : Checked.declaration_argument) :: arguments,
      (term : Checked.term) :: terms ->
        if argument.typ <> term.typ then
          error "CLOG-E2612" term.span
            "checked goal term type does not match its declared relation column"
        else
          match argument.mode, term.source with
          | Checked.Out, _ -> loop arguments terms acc
          | Checked.In, Syntax.Variable name -> (
              match Runtime.find_binding name substitution with
              | Some (_, value) when Runtime.type_matches argument.typ value ->
                  loop arguments terms (value :: acc)
              | Some _ ->
                  error "CLOG-E2612" term.span
                    "scheduled input value has the wrong tagged type"
              | None ->
                  error "CLOG-E2611" term.span
                    (Printf.sprintf "scheduled input variable `%s` is not bound" name))
          | Checked.In, Syntax.Compound _ ->
              error "CLOG-E2604" term.span "Compound terms are unsupported"
          | Checked.In,
            (Syntax.Integer_literal _ | Syntax.String_literal _ | Syntax.Atom _) ->
              let* value = Runtime.literal_value term in
              if Runtime.type_matches argument.typ value then
                loop arguments terms (value :: acc)
              else
                error "CLOG-E2612" term.span
                  "scheduled input value has the wrong tagged type"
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

let observed_ordinary_call relations (scheduled : Planner.scheduled_goal)
    substitution =
  let* relation =
    match Runtime.declaration_for_relation relations scheduled.goal.atom.predicate with
    | Some relation -> Ok relation
    | None ->
        error "CLOG-E2617" scheduled.goal.span
          "ordinary goal in Count rule refers to a missing relation"
  in
  let* key = goal_in_key substitution scheduled.goal relation.declaration in
  let* candidate_rows =
    match relation.computed with
    | Some _ -> Runtime.computed_rows relations relation scheduled.goal substitution
    | None -> Ok relation.rows
  in
  let rec count_matches count = function
    | [] -> Ok count
    | (row : Runtime.row) :: rows ->
        let* row_key = input_key relation.declaration scheduled.goal.span row.values in
        let count =
          if Runtime.tuple_equal row_key key then Z.add count Z.one else count
        in
        count_matches count rows
  in
  (* T-L: the observed computed count is the derived row count itself — one
     det sum solution, zero-or-one fence solutions — never a hardcoded
     success count. *)
  let* match_count =
    match relation.computed with
    | Some _ -> Ok (Z.of_int (List.length candidate_rows))
    | None -> count_matches Z.zero candidate_rows
  in
  let passed = determinism_passes relation.declaration.determinism match_count in
  let check =
    {
      predicate = scheduled.goal.atom.predicate;
      determinism = relation.declaration.determinism;
      goal_span = scheduled.goal.span;
      inputs = key;
      match_count;
      passed;
    }
  in
  if not passed then
    error "CLOG-E2616" scheduled.goal.span
      (Printf.sprintf
         "observed call to `%s` (%s) matched %s rows for key %s; declared determinism requires %s"
         scheduled.goal.atom.predicate
         (Checked.string_of_determinism relation.declaration.determinism)
         (Z.to_string match_count) (Fact_catalog.string_of_tuple key)
         (determinism_expectation relation.declaration.determinism))
  else Ok (relation, key, check)

let validate_evidence analysis
    (scheduled : Planner.scheduled_goal)
    (relation : Runtime.relation) =
  let evidence =
    match scheduled.aggregate_evidence with
    | Some evidence -> Ok evidence
    | None ->
        error "CLOG-E2617" scheduled.goal.span
          "Count scheduled goal has no aggregate evidence"
  in
  let* evidence = evidence in
  let* () =
    match evidence.operation with
    | Planner.Count -> Ok ()
    | Planner.Sum _ ->
        error "CLOG-E2617" scheduled.goal.span
          "Count evidence carries Sum selector evidence"
  in
  let* result = aggregate_result scheduled.goal in
  let* () =
    match scheduled.goal.aggregate, scheduled.goal.source.aggregate,
      evidence.operation with
    | Some (Checked.Count { source = checked_source; span; result = checked_result }),
      Some ({ Syntax.node = _; span = authoritative_span } as authoritative), Planner.Count ->
        if checked_source = authoritative.node
           && span = authoritative_span
           && span = evidence.aggregate_span
           && checked_result.span = evidence.result_span
           && scheduled.goal.atom.span = evidence.target_span
           && scheduled.goal.atom.predicate = evidence.counted_relation
           && checked_result = result
        then Ok ()
        else
          error "CLOG-E2617" scheduled.goal.span
            "Count aggregate/result/target spans do not match planner evidence"
    | Some _, _, Planner.Sum _
    | Some _, None, Planner.Count ->
        error "CLOG-E2617" scheduled.goal.span
          "Count evidence does not describe a Count marker"
    | Some (Checked.Sum _), Some _, Planner.Count ->
        error "CLOG-E2617" scheduled.goal.span
          "Count evidence does not describe a Count marker"
    | None, _, _ ->
        error "CLOG-E2617" scheduled.goal.span
          "Count aggregate marker is absent from planner-certified evidence"
  in
  let* () =
    if relation.declaration = evidence.counted_declaration
       && relation.declaration.multiplicity = evidence.multiplicity
    then Ok ()
    else
      error "CLOG-E2617" scheduled.goal.atom.span
        "Count evidence declaration or multiplicity does not match runtime relation"
  in
  let* () =
    match relation.computed with
    | Some _ ->
        error "CLOG-E2617" scheduled.goal.atom.span
          (Printf.sprintf
             "computed relation `%s` is not a Count aggregate target; it \
              already yields its own exactly-one det solution"
             relation.declaration.name)
    | None -> Ok ()
  in
  let* predicate_plan =
    match Runtime.plan_for analysis evidence.counted_relation with
    | Some predicate -> Ok predicate
    | None ->
        error "CLOG-E2617" scheduled.goal.atom.span
          "Count evidence refers to a missing runtime predicate plan"
  in
  let expected_identity =
    Printf.sprintf "predicate:%s:declaration=%s:scc=%d:stratum=%d:bound=%s"
      predicate_plan.name (Syntax.string_of_span predicate_plan.declaration_span)
      predicate_plan.scc_id predicate_plan.stratum
      (Z.to_string predicate_plan.finite_bound)
  in
  let* () =
    if evidence.predicate_plan_name = predicate_plan.name
       && evidence.predicate_plan_declaration_span = predicate_plan.declaration_span
       && evidence.predicate_plan_scc_id = predicate_plan.scc_id
       && evidence.predicate_plan_stratum = predicate_plan.stratum
       && evidence.predicate_plan_identity = expected_identity
       && Z.equal evidence.finite_bound predicate_plan.finite_bound
    then Ok ()
    else
      error "CLOG-E2617" scheduled.goal.atom.span
        "Count evidence does not match the authoritative predicate plan bound or identity"
  in
  let* () =
    if evidence.result_type = Checked.Integer
       && result.typ = Checked.Integer
       && evidence.result_name <> "_"
    then Ok ()
    else
      error "CLOG-E2617" evidence.result_span
        "Count evidence result is not a checked Integer variable"
  in
  let* result_name =
    match result.source with
    | Syntax.Variable name when String.equal name evidence.result_name -> Ok name
    | _ ->
        error "CLOG-E2617" evidence.result_span
          "Count evidence result variable does not match the checked result term"
  in
  let before = scheduled.binding_before in
  let after = scheduled.binding_after in
  let expected_after = List.sort_uniq String.compare (result_name :: before) in
  if before <> List.sort String.compare before || after <> expected_after then
    error "CLOG-E2617" scheduled.goal.span
      "Count binding transition is not the exact fresh-result transition"
  else if evidence.multiplicity = Checked.Bag
          && List.exists
               (fun (row : Runtime.row) ->
                 match row.proof with
                 | Rule_application _ -> true
                 | Source_fact _ | External_signatory _ | External_typed _
                 | Negative_absence _ | Computed_sum _
                 | Validity_strict_before _ -> false)
               relation.rows
  then
    error "CLOG-E2619" scheduled.goal.atom.span
      "derived Bag relations are outside the planner-certified Count subset"
  else Ok (evidence, result_name)

let sum_target_filter_key (operation : Planner.aggregate_operation)
    (declaration : Checked.declaration) (goal : Checked.goal) substitution =
  match operation with
  | Planner.Count ->
      error "CLOG-E2617" goal.span "Count evidence has no Sum selector"
  | Planner.Sum { value_column; _ } ->
  let rec loop index arguments terms acc =
    match arguments, terms with
    | [], [] -> Ok (List.rev acc)
    | (argument : Checked.declaration_argument) :: arguments,
      (term : Checked.term) :: terms ->
        if index = value_column || term.source = Syntax.Variable "_" then
          loop (index + 1) arguments terms acc
        else
          let* value =
            match term.source with
            | Syntax.Variable name -> (
                match Runtime.find_binding name substitution with
                | Some (_, value) -> Ok value
                | None ->
                    error "CLOG-E2617" term.span
                      (Printf.sprintf "Sum filter variable %s is not bound at runtime" name))
            | Syntax.Integer_literal _ | Syntax.String_literal _ | Syntax.Atom _ ->
                Runtime.literal_value term
            | Syntax.Compound _ ->
                error "CLOG-E2617" term.span "Compound terms are not valid Sum filters"
          in
          if Runtime.type_matches argument.typ value then
            loop (index + 1) arguments terms (value :: acc)
          else
            error "CLOG-E2617" term.span "Sum filter has the wrong tagged type"
    | _ -> error "CLOG-E2617" goal.span "Sum target has inconsistent arity"
  in
  loop 0 declaration.arguments goal.atom.arguments []

let sum_row_matches (operation : Planner.aggregate_operation)
    (declaration : Checked.declaration) (goal : Checked.goal) substitution
    (row : Runtime.row) =
  let selector_column =
    match operation with
    | Planner.Sum { value_column; _ } -> Ok value_column
    | Planner.Count -> error "CLOG-E2617" goal.span "Count evidence has no Sum selector"
  in
  let* selector_column = selector_column in
  let rec loop index arguments terms values selected =
    match arguments, terms, values with
    | [], [], [] -> Ok selected
    | (argument : Checked.declaration_argument) :: arguments,
      (term : Checked.term) :: terms, value :: values ->
        if not (Runtime.type_matches argument.typ value) then
          error "CLOG-E2617" term.span
            "runtime Sum row value is outside the checked declaration schema"
        else if index = selector_column then
          (match value with
           | Fact_catalog.Integer amount ->
               loop (index + 1) arguments terms values (Some amount)
           | _ ->
               error "CLOG-E2617" term.span
                 "runtime Sum selector does not contain a tagged Integer")
        else
          let* matches =
            match term.source with
            | Syntax.Variable "_" -> Ok true
            | Syntax.Variable name -> (
                match Runtime.find_binding name substitution with
                | Some (_, expected) when Runtime.value_equal expected value -> Ok true
                | Some _ -> Ok false
                | None ->
                    error "CLOG-E2617" term.span
                      (Printf.sprintf "Sum filter variable %s is not bound at runtime" name))
            | Syntax.Integer_literal _ | Syntax.String_literal _ | Syntax.Atom _ ->
                let* expected = Runtime.literal_value term in
                Ok (Runtime.value_equal expected value)
            | Syntax.Compound _ ->
                error "CLOG-E2617" term.span "Compound terms are not valid Sum filters"
          in
          if not matches then Ok None
          else loop (index + 1) arguments terms values selected
    | _ -> error "CLOG-E2617" goal.span "runtime Sum row has inconsistent arity"
  in
  let* () = Runtime.validate_tuple declaration goal.span
      "Sum row tuple" row.values in
  loop 0 declaration.arguments goal.atom.arguments row.values None

let validate_sum_row_origin span relation_name (row : Runtime.row) =
  let valid_proof =
    match row.proof with
    | Source_fact { predicate; row_id; _ } ->
        String.equal predicate relation_name && String.equal row_id row.id
    | External_signatory { row_id; _ } ->
        String.equal relation_name "tx_signatory" && String.equal row_id row.id
    | External_typed { relation; row_id; _ } ->
        String.equal relation relation_name && String.equal row_id row.id
    | Rule_application { predicate; _ } -> String.equal predicate relation_name
    (* V-L: computed rows never extend a relation's rows, so a computed
       proof here would be forged evidence. *)
    | Negative_absence _ | Computed_sum _ | Validity_strict_before _ -> false
  in
  if String.equal row.predicate relation_name && valid_proof then Ok ()
  else
    error "CLOG-E2619" span
      (Printf.sprintf "Sum row `%s` has forged relation or provenance evidence"
         row.id)

let sum_rows (evidence : Planner.aggregate_evidence)
    (goal : Checked.goal) substitution (relation : Runtime.relation) =
  let* operation =
    match evidence.operation with
    | Planner.Sum _ -> Ok evidence.operation
    | Planner.Count -> error "CLOG-E2617" goal.span "Count evidence has no Sum selector"
  in
  let* key = sum_target_filter_key operation relation.declaration goal substitution in
  let rec loop total match_count matched = function
    | [] -> Ok (total, match_count, List.rev matched, key)
    | (row : Runtime.row) :: rows ->
        let* selected =
          sum_row_matches operation relation.declaration goal substitution row
        in
        (match selected with
         | None -> loop total match_count matched rows
         | Some amount ->
             let next_count = Z.add match_count Z.one in
             if Z.compare next_count evidence.finite_bound > 0 then
               error "CLOG-E2618" goal.span
                 (Printf.sprintf
                    "runtime Sum for %s exceeded finite bound %s with %s matched rows"
                    evidence.counted_relation (Z.to_string evidence.finite_bound)
                    (Z.to_string next_count))
             else
               loop (Z.add total amount) next_count
                 ({ matched_row_id = row.id; matched_proof = row.proof } :: matched) rows)
  in
  loop Z.zero Z.zero [] relation.rows

let validate_sum_evidence analysis
    (scheduled : Planner.scheduled_goal) (relation : Runtime.relation) =
  let* evidence =
    match scheduled.aggregate_evidence with
    | Some evidence -> Ok evidence
    | None -> error "CLOG-E2617" scheduled.goal.span
        "Sum scheduled goal has no planner-certified aggregate evidence"
  in
  let with_sum_operation f =
    match evidence.operation with
    | Planner.Sum { value_name; value_selector; value_span;
                    value_target_span; value_column; value_type } ->
        f value_name value_selector value_span value_target_span value_column
          value_type
    | Planner.Count ->
        error "CLOG-E2617" scheduled.goal.span
          "Sum scheduled goal carries Count evidence"
  in
  with_sum_operation (fun value_name value_selector value_span value_target_span
      value_column value_type ->
  let* result = aggregate_result scheduled.goal in
  let* () =
    match scheduled.goal.aggregate, scheduled.goal.source.aggregate with
    | Some (Checked.Sum { source = checked_source; span; value; result = checked_result }),
      Some ({ Syntax.node = Syntax.Sum { value = source_value; result = source_result; _ };
              span = authoritative_span } as authoritative) ->
        let* () =
          if checked_source = authoritative.node
             && span = authoritative_span
             && evidence.aggregate_span = authoritative_span
             && source_value = { Syntax.node = value.source; span = value.span }
             && source_result.span = checked_result.span
             && source_result.node = checked_result.source
             && evidence.target_span = scheduled.goal.atom.span
             && evidence.result_span = checked_result.span
             && value_selector = value
             && value_span = value.span
             && value_type = value.typ
             && value.typ = Checked.Integer
          then Ok ()
          else error "CLOG-E2617" scheduled.goal.span
              "Sum evidence does not match its authoritative checked marker"
        in
        (match value.source with
         | Syntax.Variable name
           when String.equal name value_name
                && not (String.equal name "_") -> Ok ()
         | _ -> error "CLOG-E2617" value.span
             "Sum evidence value selector name is inconsistent")
    | _ ->
        error "CLOG-E2617" scheduled.goal.span
          "Sum aggregate marker is absent from planner-certified evidence"
  in
  let* selector_term =
    let rec find index arguments terms =
      match arguments, terms with
      | (argument : Checked.declaration_argument) :: _arguments,
        (term : Checked.term) :: _terms when index = value_column ->
          if argument.mode = Checked.Out
             && argument.typ = Checked.Integer
             && term.typ = Checked.Integer
             && term.source = value_selector.source
             && term.source = Syntax.Variable value_name
             && value_target_span = term.span
             && (match List.nth_opt scheduled.goal.source.atom.node.arguments index with
                 | Some source -> source.span = term.span && source.node = term.source
                 | None -> false)
          then Ok term
          else
            error "CLOG-E2617" term.span
              "Sum selector column does not match the authoritative target term"
      | _ :: arguments, _ :: terms -> find (index + 1) arguments terms
      | _ -> error "CLOG-E2617" scheduled.goal.span
          "Sum evidence selector column is outside the target schema"
    in
    find 0 evidence.counted_declaration.arguments scheduled.goal.atom.arguments
  in
  let value_columns =
    List.filter_map
      (fun (index, (term : Checked.term)) ->
        match term.source with
        | Syntax.Variable name when String.equal name value_name -> Some index
        | _ -> None)
      (List.mapi (fun index term -> index, term) scheduled.goal.atom.arguments)
  in
  let* () =
    if value_columns = [ value_column ]
       && value_target_span = selector_term.span
    then Ok ()
    else
      error "CLOG-E2617" scheduled.goal.span
        "Sum selector occurrence or target span is inconsistent"
  in
  let* predicate_plan =
    match Runtime.plan_for analysis evidence.counted_relation with
    | Some predicate -> Ok predicate
    | None -> error "CLOG-E2617" scheduled.goal.atom.span
        "Sum evidence refers to a missing runtime predicate plan"
  in
  let expected_identity =
    Printf.sprintf "predicate:%s:declaration=%s:scc=%d:stratum=%d:bound=%s"
      predicate_plan.name (Syntax.string_of_span predicate_plan.declaration_span)
      predicate_plan.scc_id predicate_plan.stratum
      (Z.to_string predicate_plan.finite_bound)
  in
  let* () =
    if relation.declaration = evidence.counted_declaration
       && relation.declaration.multiplicity = evidence.multiplicity
       && evidence.predicate_plan_name = predicate_plan.name
       && evidence.predicate_plan_declaration_span = predicate_plan.declaration_span
       && evidence.predicate_plan_scc_id = predicate_plan.scc_id
       && evidence.predicate_plan_stratum = predicate_plan.stratum
       && evidence.predicate_plan_identity = expected_identity
       && Z.equal evidence.finite_bound predicate_plan.finite_bound
       && result.typ = Checked.Integer
       && evidence.result_type = result.typ
       && evidence.result_name <> "_"
    then Ok ()
    else error "CLOG-E2617" scheduled.goal.span
      "Sum evidence does not match the authoritative declaration or predicate plan"
  in
  let* () =
    match relation.computed with
    | Some _ ->
        error "CLOG-E2617" scheduled.goal.atom.span
          (Printf.sprintf
             "computed relation `%s` is not a Sum aggregate target; it \
              already yields its own summed det solution"
             relation.declaration.name)
    | None -> Ok ()
  in
  let* () =
    match result.source with
    | Syntax.Variable name when String.equal name evidence.result_name
      && not (String.equal name value_name) -> Ok ()
    | _ -> error "CLOG-E2617" result.span
        "Sum result variable does not match planner evidence"
  in
  let before = scheduled.binding_before in
  let expected_after = List.sort_uniq String.compare (evidence.result_name :: before) in
  let* () =
    if before = List.sort String.compare before
       && scheduled.binding_after = expected_after
       && not (List.mem value_name before)
       && not (List.mem value_name scheduled.binding_after)
    then Ok ()
    else error "CLOG-E2617" scheduled.goal.span
      "Sum binding transition is not the exact fresh-result transition"
  in
  let* result_name =
    match result.source with
    | Syntax.Variable name when String.equal name evidence.result_name -> Ok name
    | _ -> error "CLOG-E2617" result.span
        "Sum result variable does not match planner evidence"
  in
  let* () =
    let rec validate_rows = function
      | [] -> Ok ()
      | row :: rows ->
          let* () = validate_sum_row_origin scheduled.goal.span
              evidence.counted_relation row in
          validate_rows rows
    in
    validate_rows relation.rows
  in
  if evidence.multiplicity = Checked.Bag
     && List.exists
          (fun (row : Runtime.row) ->
            match row.proof with Rule_application _ -> true
            | Source_fact _ | External_signatory _ | External_typed _
            | Negative_absence _ | Computed_sum _
            | Validity_strict_before _ -> false)
          relation.rows
  then error "CLOG-E2619" scheduled.goal.atom.span
      "derived Bag Sum targets are outside the planner-certified subset"
  else Ok (evidence, result_name, value_column))

let run_goal relations analysis
    (scheduled_index, (scheduled : Planner.scheduled_goal)) states =
  match
    (scheduled.goal.aggregate, scheduled.Planner.aggregate_evidence,
     scheduled.Planner.comparison_evidence, scheduled.Planner.arithmetic_evidence)
  with
  | None, None, Some _, None ->
      let rec states_for acc comparisons = function
        | [] -> Ok (List.rev acc, List.rev comparisons)
        | (substitution, witnesses) :: remaining ->
            let* () =
              Runtime.ensure_binding_state scheduled.goal.span "before comparison"
                scheduled.binding_before substitution
            in
            let* check = Runtime.evaluate_comparison substitution scheduled in
            let comparisons = check :: comparisons in
            if not check.passed then states_for acc comparisons remaining
            else
              let* () =
                Runtime.ensure_binding_state scheduled.goal.span "after comparison"
                  scheduled.binding_after substitution
              in
              let witness =
                {
                  scheduled_index;
                  source_index = scheduled.source_index;
                  goal_span = scheduled.goal.span;
                  predicate = "<comparison>";
                  row_id =
                    Printf.sprintf "comparison:%s:left=%s:right=%s:source=%d"
                      (Syntax.string_of_comparison_operator check.operator)
                      (Z.to_string check.left) (Z.to_string check.right)
                      check.source_index;
                  proof =
                    Rule_application
                      {
                        predicate = "<comparison>";
                        rule_span = check.comparison_span;
                        goals = [];
                      };
                  count_observation = None;
                  comparison_observation = Some check;
                  arithmetic_observation = None;
                }
              in
              states_for ((substitution, witness :: witnesses) :: acc)
                comparisons remaining
      in
      let* states, comparisons = states_for [] [] states in
      Ok (states, [], [], comparisons, [])
  | None, None, None, Some _ ->
      (* M-L: a mul/div/mod evaluation goal inside an aggregate (Count/Sum)
         rule. Same law as the ordinary-rule arm in Reference_runtime: bind
         the fresh result, or fail the whole execution on a zero divisor. *)
      let rec states_for acc arithmetics = function
        | [] -> Ok (List.rev acc, List.rev arithmetics)
        | (substitution, witnesses) :: remaining ->
            let* () =
              Runtime.ensure_binding_state scheduled.goal.span "before arithmetic"
                scheduled.binding_before substitution
            in
            let* check = Runtime.evaluate_arithmetic substitution scheduled in
            let next_substitution =
              Runtime.bind check.result_name (Fact_catalog.Integer check.result)
                substitution
            in
            let* () =
              Runtime.ensure_binding_state scheduled.goal.span "after arithmetic"
                scheduled.binding_after next_substitution
            in
            let witness =
              {
                scheduled_index;
                source_index = scheduled.source_index;
                goal_span = scheduled.goal.span;
                predicate = "<arithmetic>";
                row_id = Runtime.arithmetic_row_id check;
                proof =
                  Rule_application
                    {
                      predicate = "<arithmetic>";
                      rule_span = check.arithmetic_span;
                      goals = [];
                    };
                count_observation = None;
                comparison_observation = None;
                arithmetic_observation = Some check;
              }
            in
            states_for
              ((next_substitution, witness :: witnesses) :: acc)
              (check :: arithmetics)
              remaining
      in
      let* states, arithmetics = states_for [] [] states in
      Ok (states, [], [], [], arithmetics)
  | Some _, _, _, Some _ | None, Some _, _, Some _
  | None, None, Some _, Some _ ->
      error "CLOG-E2917" scheduled.goal.span
        "scheduled goal carries arithmetic evidence together with aggregate or comparison evidence"
  | Some _, _, Some _, _ ->
      error "CLOG-E2617" scheduled.goal.span
        "scheduled goal carries both Count and comparison evidence"
  | Some _, None, None, _ ->
      error "CLOG-E2617" scheduled.goal.span
        "Count scheduled goal has no planner-certified aggregate evidence"
  | None, Some _, None, None ->
      error "CLOG-E2617" scheduled.goal.span
        "ordinary scheduled goal carries unexpected aggregate evidence"
  | None, Some _, Some _, _ ->
      error "CLOG-E2617" scheduled.goal.span
        "comparison goal carries unexpected aggregate evidence"
  | None, None, None, None ->
      let rec states_for acc checks = function
        | [] -> Ok (List.rev acc, [], List.rev checks, [])
        | (substitution, witnesses) :: remaining ->
            let* () =
              Runtime.ensure_binding_state scheduled.goal.span "before goal"
                scheduled.binding_before substitution
            in
            let* relation, _, check =
              observed_ordinary_call relations scheduled substitution
            in
            let* candidate_rows =
              match relation.computed with
              | Some _ ->
                  Runtime.computed_rows relations relation scheduled.goal
                    substitution
              | None -> Ok relation.rows
            in
            let rec rows_for acc = function
              | [] -> Ok (List.rev acc)
              | (row : Runtime.row) :: rows ->
                  let* unified =
                    Runtime.unify_goal relation.declaration scheduled.goal row substitution
                  in
                  (match unified with
                  | None -> rows_for acc rows
                  | Some next_substitution ->
                      let* () =
                        Runtime.ensure_binding_state scheduled.goal.span "after goal"
                          scheduled.binding_after next_substitution
                      in
                      let witness =
                        {
                          scheduled_index;
                          source_index = scheduled.source_index;
                          goal_span = scheduled.goal.span;
                          predicate = scheduled.goal.atom.predicate;
                          row_id = row.id;
                          proof = row.proof;
                          count_observation = None;
                          comparison_observation = None;
                          arithmetic_observation = None;
                        }
                      in
                      rows_for
                        ((next_substitution, witness :: witnesses) :: acc)
                        rows)
            in
            let* matched = rows_for [] candidate_rows in
            states_for (List.rev_append matched acc) (check :: checks) remaining
      in
      let* states, checks, call_checks, comparisons = states_for [] [] states in
      Ok (states, checks, call_checks, comparisons, [])
  | Some (Checked.Sum _), Some _, None, None ->
      let rec states_for acc observations = function
        | [] -> Ok (List.rev acc, List.rev observations)
        | (substitution, witnesses) :: remaining ->
            let* () =
              Runtime.ensure_binding_state scheduled.goal.span "before Sum"
                scheduled.binding_before substitution
            in
            let* relation =
              match Runtime.declaration_for_relation relations scheduled.goal.atom.predicate with
              | Some relation -> Ok relation
              | None ->
                  error "CLOG-E2617" scheduled.goal.span
                    "Sum target relation is missing from executor state"
            in
            let* evidence, result_name, _selector_column =
              validate_sum_evidence analysis scheduled relation
            in
            let* total, match_count, matched, key =
              sum_rows evidence scheduled.goal substitution relation
            in
            let next_substitution =
              Runtime.bind result_name (Fact_catalog.Integer total) substitution
            in
            let* () =
              Runtime.ensure_binding_state scheduled.goal.span "after Sum"
                scheduled.binding_after next_substitution
            in
            let observation =
              { operation = evidence.operation; relation = evidence.counted_relation; key;
                result_name; count = match_count; result = total; match_count;
                multiplicity = evidence.multiplicity;
                finite_bound = evidence.finite_bound;
                aggregate_source_index = scheduled.source_index;
                aggregate_span = evidence.aggregate_span; matched;
                yielded_solutions = Z.one; passed = true }
            in
            let witness =
              { scheduled_index; source_index = scheduled.source_index;
                goal_span = scheduled.goal.span;
                predicate = evidence.counted_relation;
                row_id =
                  Printf.sprintf "sum:%s:key=%s:result=%s"
                    evidence.counted_relation (Fact_catalog.string_of_tuple key)
                    (Z.to_string total);
                proof =
                  Rule_application
                    { predicate = evidence.counted_relation;
                      rule_span = evidence.aggregate_span; goals = [] };
                count_observation = Some observation;
                comparison_observation = None;
                arithmetic_observation = None }
            in
            states_for
              ((next_substitution, witness :: witnesses) :: acc)
              (observation :: observations) remaining
      in
      let* states, observations = states_for [] [] states in
      Ok (states, observations, [], [], [])
  | Some _, Some _, None, None ->
      let rec states_for acc observations = function
        | [] -> Ok (List.rev acc, List.rev observations)
        | (substitution, witnesses) :: remaining ->
            let* () =
              Runtime.ensure_binding_state scheduled.goal.span "before Count"
                scheduled.binding_before substitution
            in
            let* relation =
              match Runtime.declaration_for_relation relations scheduled.goal.atom.predicate with
              | Some relation -> Ok relation
              | None ->
                  error "CLOG-E2617" scheduled.goal.span
                    "Count target relation is missing from executor state"
            in
            let* evidence, result_name = validate_evidence analysis scheduled relation in
            let* key = key_for_substitution evidence scheduled.goal substitution in
            let* count, matched = count_rows relation key scheduled.goal.span in
            if Z.compare count evidence.finite_bound > 0 then
              error "CLOG-E2618" scheduled.goal.span
                (Printf.sprintf "runtime Count for `%s` exceeded finite bound %s with %s matches"
                   evidence.counted_relation (Z.to_string evidence.finite_bound)
                   (Z.to_string count))
            else
              let next_substitution = Runtime.bind result_name (Fact_catalog.Integer count) substitution in
              let* () =
                Runtime.ensure_binding_state scheduled.goal.span "after Count"
                  scheduled.binding_after next_substitution
              in
              let observation =
                {
                  operation = Planner.Count;
                  relation = evidence.counted_relation;
                  key;
                  result_name;
                  count;
                  result = count;
                  match_count = count;
                  multiplicity = evidence.multiplicity;
                  finite_bound = evidence.finite_bound;
                  aggregate_source_index = scheduled.source_index;
                  aggregate_span = evidence.aggregate_span;
                  matched;
                  yielded_solutions = Z.one;
                  passed = true;
                }
              in
              let proof =
                Rule_application
                  {
                    predicate = evidence.counted_relation;
                    rule_span = evidence.aggregate_span;
                    goals = [];
                  }
              in
              let witness =
                {
                  scheduled_index;
                  source_index = scheduled.source_index;
                  goal_span = scheduled.goal.span;
                  predicate = evidence.counted_relation;
                  row_id =
                    Printf.sprintf "count:%s:key=%s:count=%s"
                      evidence.counted_relation (Fact_catalog.string_of_tuple key)
                      (Z.to_string count);
                  proof;
                  count_observation = Some observation;
                  comparison_observation = None;
                  arithmetic_observation = None;
                }
              in
              states_for
                ((next_substitution, witness :: witnesses) :: acc)
                (observation :: observations)
                remaining
      in
      let* states, observations = states_for [] [] states in
      Ok (states, observations, [], [], [])

let execute_rule relations analysis (rule : Planner.rule_plan) =
  let* head_relation =
    match Runtime.declaration_for_relation relations rule.head.predicate with
    | Some relation -> Ok relation
    | None ->
        error "CLOG-E2617" rule.head.span
          (Printf.sprintf "Count rule head refers to unknown relation `%s`"
             rule.head.predicate)
  in
  let scheduled =
    List.mapi (fun scheduled_index goal -> (scheduled_index, goal)) rule.goals
  in
  let rec steps states aggregate_checks call_checks comparison_checks arithmetics = function
    | [] ->
        Ok
          ( states,
            List.rev aggregate_checks,
            List.rev call_checks,
            List.rev comparison_checks,
            List.rev arithmetics )
    | item :: rest ->
        let* states, goal_aggregate_checks, goal_call_checks, goal_comparison_checks, goal_arithmetics =
          run_goal relations analysis item states
        in
        steps states
          (List.rev_append goal_aggregate_checks aggregate_checks)
          (List.rev_append goal_call_checks call_checks)
          (List.rev_append goal_comparison_checks comparison_checks)
          (List.rev_append goal_arithmetics arithmetics) rest
  in
  let* states, aggregate_checks, call_checks, comparison_checks, arithmetics =
    steps [ ([], []) ] [] [] [] [] scheduled
  in
  let rec derivations acc = function
    | [] -> Ok (List.rev acc)
    | (substitution, witnesses) :: rest ->
        let expected_after =
          match List.rev rule.goals with
          | [] -> []
          | goal :: _ -> goal.binding_after
        in
        let* () =
          Runtime.ensure_binding_state rule.head.span "after Count rule goals"
            expected_after substitution
        in
        let rec head_values acc = function
          | [] -> Ok (List.rev acc)
          | term :: terms ->
              let* value = Runtime.head_value substitution term in
              head_values (value :: acc) terms
        in
        let* values = head_values [] rule.head.arguments in
        let* () =
          Runtime.validate_tuple ~code:"CLOG-E2613" head_relation.declaration
            rule.head.span "Count rule head tuple" values
        in
        let proof =
          Rule_application
            {
              predicate = rule.head.predicate;
              rule_span = rule.span;
              goals = List.rev witnesses;
            }
        in
        derivations ({ Runtime.values; proof } :: acc) rest
  in
  let* derivations = derivations [] states in
  Ok (derivations, aggregate_checks, call_checks, comparison_checks, arithmetics)

let run_rules analysis relations rules =
  let rec loop relations aggregate_checks call_checks comparison_checks arithmetics = function
    | [] ->
        Ok
          ( relations,
            List.rev aggregate_checks,
            List.rev call_checks,
            List.rev comparison_checks,
            List.rev arithmetics )
    | rule :: rest ->
        let* derivations, rule_aggregate_checks, rule_call_checks,
            rule_comparison_checks, rule_arithmetics =
          execute_rule relations analysis rule
        in
        let rec add relations = function
          | [] -> Ok relations
          | derivation :: derivations ->
              let* relations, _ = Runtime.add_derivation analysis relations rule derivation in
              add relations derivations
        in
        let* relations = add relations derivations in
        loop relations
          (List.rev_append rule_aggregate_checks aggregate_checks)
          (List.rev_append rule_call_checks call_checks)
          (List.rev_append rule_comparison_checks comparison_checks)
          (List.rev_append rule_arithmetics arithmetics) rest
  in
  loop relations [] [] [] [] rules
