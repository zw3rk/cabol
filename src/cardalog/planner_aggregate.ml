module StringSet = Set.Make (String)

type error = Planner_types.error
type aggregate_decision = Planner_schedule.aggregate_decision

let make_error code span message = { Planner_types.code; span; message }

let ( let* ) result f = match result with Ok value -> f value | Error _ as e -> e

let checked_type_matches_source typ source =
  match (typ, source.Syntax.node) with
  | Checked.Integer, Syntax.Integer_literal _
  | Checked.String, Syntax.String_literal _
  | Checked.Named _, Syntax.Atom _ -> true
  | Checked.Named type_name, Syntax.String_literal _
    when Checked.nominal_accepts_hex_literal type_name -> true
  | Checked.Integer, Syntax.Variable _
  | Checked.String, Syntax.Variable _
  | Checked.Named _, Syntax.Variable _ -> true
  | Checked.Integer, (Syntax.String_literal _ | Syntax.Atom _ | Syntax.Compound _)
  | Checked.String, (Syntax.Integer_literal _ | Syntax.Atom _ | Syntax.Compound _)
  | Checked.Named _,
    (Syntax.Integer_literal _ | Syntax.String_literal _ | Syntax.Compound _) ->
      false

let source_consistent_term (term : Checked.term) (source : Syntax.term Syntax.located) =
  term.span = source.span && term.source = source.node

let variable_name (term : Checked.term) =
  match term.Checked.source with
  | Syntax.Variable name -> Some name
  | Syntax.Atom _ | Syntax.Integer_literal _ | Syntax.String_literal _
  | Syntax.Compound _ -> None

let validate_marker (goal : Checked.goal) =
  match (goal.source.aggregate, goal.aggregate) with
  | Some (({ Syntax.node = Syntax.Count { result = source_result; _ }; span = source_span } as authoritative)),
    Some (Checked.Count { source = checked_source; span; result }) ->
      if source_span <> span || authoritative.node <> checked_source
         || source_result.span <> result.span
         || source_result.node <> result.source
      then
        Error
          (make_error "CLOG-E2404" goal.span
             "checked Count marker does not agree with its located source aggregate")
      else Ok ()
  | Some (({ Syntax.node = Syntax.Sum { value = source_value; result = source_result; _ }; span = source_span } as authoritative)),
    Some (Checked.Sum { source = checked_source; span; value; result }) ->
      if source_span <> span || authoritative.node <> checked_source
         || source_value.span <> value.span
         || source_value.node <> value.source || source_result.span <> result.span
         || source_result.node <> result.source
      then
        Error
          (make_error "CLOG-E2404" goal.span
             "checked Sum marker does not agree with its located source aggregate")
      else Ok ()
  | None, None -> Ok ()
  | _ ->
      Error
        (make_error "CLOG-E2404" goal.span
           "checked aggregate marker is missing or inconsistent with the source goal")

let validate_target_source (goal : Checked.goal) =
  if goal.atom.span <> goal.source.atom.span
     || goal.atom.source <> goal.source.atom.node
  then
    Error
      (make_error "CLOG-E2404" goal.atom.span
         "checked aggregate target atom is inconsistent with its located source atom")
  else Ok ()

let validate_count_shape ~declaration_for ~predicate_for ~bound (goal : Checked.goal) =
  let* () = validate_marker goal in
  let* () = validate_target_source goal in
  match goal.aggregate with
  | Some (Checked.Count { span = aggregate_span; result; _ }) ->
      if goal.negated then
        Error
          (make_error "CLOG-E2405" goal.span
             "planner Count schedules accept only positive aggregate goals")
      else
        let* declaration =
          match declaration_for goal.atom.predicate with
          | Some (declaration : Checked.declaration) -> Ok declaration
          | None ->
              Error
                (make_error "CLOG-E2406" goal.atom.span
                   (Printf.sprintf "Count target `%s` has no checked declaration"
                      goal.atom.predicate))
        in
        let* predicate =
          match predicate_for goal.atom.predicate with
          | Some (predicate : Planner_types.predicate_plan) -> Ok predicate
          | None ->
              Error
                (make_error "CLOG-E2407" goal.atom.span
                   (Printf.sprintf "Count target `%s` has no predicate plan"
                      goal.atom.predicate))
        in
        let source_arguments = goal.source.atom.node.arguments in
        let rec arguments checked source expected index =
          match (checked, source, expected) with
          | [], [], [] -> Ok ()
          | term :: checked, source :: sources,
            (argument : Checked.declaration_argument) :: expected ->
              if not (source_consistent_term term source)
                 || term.typ <> argument.typ
                 || not (checked_type_matches_source argument.typ source)
              then
                Error
                  (make_error "CLOG-E2408" term.span
                     (Printf.sprintf
                        "Count target `%s` column %d does not match its checked declaration schema"
                        declaration.name index))
              else
                (match argument.mode, term.source with
                | Checked.Out, Syntax.Variable "_" ->
                    arguments checked sources expected (index + 1)
                | Checked.Out, _ ->
                    Error
                      (make_error "CLOG-E2409" term.span
                         "Count target Out columns must be exactly anonymous `_`")
                | Checked.In, Syntax.Compound _ ->
                    Error
                      (make_error "CLOG-E2410" term.span
                         "Count target In keys cannot contain Compound terms")
                | Checked.In, Syntax.Variable "_" ->
                    Error
                      (make_error "CLOG-E2411" term.span
                         "Count target In keys must be typed literals or bound variables")
                | Checked.In, Syntax.Variable name when not (StringSet.mem name bound) ->
                    Error
                      (make_error "CLOG-E2412" term.span
                         (Printf.sprintf
                            "Count target In key variable `%s` is not bound at its scheduled position"
                            name))
                | Checked.In, (Syntax.Variable _ | Syntax.Atom _
                              | Syntax.Integer_literal _ | Syntax.String_literal _) ->
                    arguments checked sources expected (index + 1))
          | _ ->
              Error
                (make_error "CLOG-E2408" goal.atom.span
                   "Count target arity does not match its checked declaration schema")
        in
        let* () = arguments goal.atom.arguments source_arguments declaration.arguments 0 in
        let* result_name =
          match variable_name result with
          | Some "_" | None ->
              Error
                (make_error "CLOG-E2413" result.span
                   "Count result must be a fresh non-anonymous Integer variable")
          | Some _name when result.typ <> Checked.Integer ->
              Error
                (make_error "CLOG-E2413" result.span
                   "Count result must have checked Integer type")
          | Some name when StringSet.mem name bound ->
              Error
                (make_error "CLOG-E2413" result.span
                   "Count result must be fresh at its scheduled position")
          | Some name -> Ok name
        in
        let predicate_plan_identity =
          Printf.sprintf "predicate:%s:declaration=%s:scc=%d:stratum=%d:bound=%s"
            predicate.name (Syntax.string_of_span predicate.declaration_span)
            predicate.scc_id predicate.stratum (Z.to_string predicate.finite_bound)
        in
        Ok
          (Planner_schedule.Runnable
             {
               Planner_types.aggregate_span;
               operation = Planner_types.Count;
               target_span = goal.atom.span;
               result_span = result.span;
               counted_relation = declaration.name;
               counted_declaration = declaration;
               multiplicity = declaration.multiplicity;
               finite_bound = predicate.finite_bound;
               predicate_plan_identity;
               predicate_plan_name = predicate.name;
               predicate_plan_declaration_span = predicate.declaration_span;
               predicate_plan_scc_id = predicate.scc_id;
               predicate_plan_stratum = predicate.stratum;
               result_name;
               result_type = result.typ;
             })
  | Some (Checked.Sum _) ->
      Error
        (make_error "CLOG-E2404" goal.span
           "planner Count validation was given a Sum marker")
  | None ->
      Error
        (make_error "CLOG-E2404" goal.span
           "planner found a Count goal without a complete checked aggregate marker")

let validate_sum_shape ~declaration_for ~predicate_for ~bound (goal : Checked.goal) =
  let* () = validate_marker goal in
  let* () = validate_target_source goal in
  match goal.aggregate with
  | Some (Checked.Sum { span = aggregate_span; value; result; _ }) ->
      if goal.negated then
        Error
          (make_error "CLOG-E2405" goal.span
             "planner Sum schedules accept only positive aggregate goals")
      else
        let* declaration =
          match declaration_for goal.atom.predicate with
          | Some (declaration : Checked.declaration) -> Ok declaration
          | None ->
              Error
                (make_error "CLOG-E2406" goal.atom.span
                   (Printf.sprintf "Sum target %s has no checked declaration"
                      goal.atom.predicate))
        in
        let* predicate =
          match predicate_for goal.atom.predicate with
          | Some (predicate : Planner_types.predicate_plan) -> Ok predicate
          | None ->
              Error
                (make_error "CLOG-E2407" goal.atom.span
                   (Printf.sprintf "Sum target %s has no predicate plan"
                      goal.atom.predicate))
        in
        let* value_name =
          match value.source with
          | Syntax.Variable name when not (String.equal name "_") -> Ok name
          | _ ->
              Error
                (make_error "CLOG-E2413" value.span
                   "Sum value must be a fresh non-anonymous variable")
        in
        let* () =
          if value.typ = Checked.Integer && not (StringSet.mem value_name bound)
          then Ok ()
          else
            Error
              (make_error "CLOG-E2413" value.span
                 "Sum value must be a fresh checked Integer variable")
        in
        let source_value =
          match goal.source.aggregate with
          | Some { Syntax.node = Syntax.Sum { value; _ }; _ } -> value
          | _ -> { Syntax.node = Syntax.Variable "<missing>"; span = value.span }
        in
        let* () =
          if source_consistent_term value source_value then Ok ()
          else
            Error
              (make_error "CLOG-E2413" value.span
                 "Sum value selector does not match its located source term")
        in
        let source_arguments = goal.source.atom.node.arguments in
        let rec arguments checked source expected index selector =
          match checked, source, expected with
          | [], [], [] ->
              (match selector with
               | Some selected -> Ok selected
               | None ->
                   Error
                     (make_error "CLOG-E2413" value.span
                        "Sum value must occur exactly once at an Integer Out column"))
          | term :: checked, source :: sources,
            (argument : Checked.declaration_argument) :: expected ->
              if not (source_consistent_term term source)
                 || term.typ <> argument.typ
                 || not (checked_type_matches_source argument.typ source)
              then
                Error
                  (make_error "CLOG-E2408" term.span
                     (Printf.sprintf
                        "Sum target %s column %d does not match its checked declaration schema"
                        declaration.name index))
              else
                (match term.source with
                 | Syntax.Variable name when String.equal name value_name ->
                     if argument.mode <> Checked.Out || argument.typ <> Checked.Integer then
                       Error
                         (make_error "CLOG-E2413" term.span
                            "Sum value must occur at an Integer Out column")
                     else if Option.is_some selector then
                       Error
                         (make_error "CLOG-E2413" term.span
                            "Sum value occurs more than once in the target atom")
                     else arguments checked sources expected (index + 1)
                            (Some (index, term))
                 | Syntax.Variable "_" -> arguments checked sources expected (index + 1) selector
                 | Syntax.Variable name when StringSet.mem name bound ->
                     arguments checked sources expected (index + 1) selector
                 | Syntax.Variable name ->
                     Error
                       (make_error "CLOG-E2412" term.span
                          (Printf.sprintf
                             "Sum filter variable %s is not bound at its scheduled position"
                             name))
                 | Syntax.Compound _ ->
                     Error
                       (make_error "CLOG-E2410" term.span
                          "Sum target filters cannot contain Compound terms")
                 | Syntax.Atom _ | Syntax.Integer_literal _ | Syntax.String_literal _ ->
                     arguments checked sources expected (index + 1) selector)
          | _ ->
              Error
                (make_error "CLOG-E2408" goal.atom.span
                   "Sum target arity does not match its checked declaration schema")
        in
        let* selector_column, selector_term =
          arguments goal.atom.arguments source_arguments declaration.arguments 0 None
        in
        let* result_name =
          match variable_name result with
          | Some name when result.typ = Checked.Integer
                         && not (String.equal name "_")
                         && not (StringSet.mem name bound)
                         && not (String.equal name value_name) -> Ok name
          | _ ->
              Error
                (make_error "CLOG-E2413" result.span
                   "Sum result must be a fresh non-anonymous Integer variable distinct from its value")
        in
        let predicate_plan_identity =
          Printf.sprintf "predicate:%s:declaration=%s:scc=%d:stratum=%d:bound=%s"
            predicate.name (Syntax.string_of_span predicate.declaration_span)
            predicate.scc_id predicate.stratum (Z.to_string predicate.finite_bound)
        in
        Ok
          (Planner_schedule.Runnable
             { operation =
                 Planner_types.Sum
                   { value_name; value_selector = value; value_span = value.span;
                     value_target_span = selector_term.span; value_column = selector_column;
                     value_type = value.typ };
               aggregate_span; target_span = goal.atom.span;
               result_span = result.span; counted_relation = declaration.name;
               counted_declaration = declaration; multiplicity = declaration.multiplicity;
               finite_bound = predicate.finite_bound; predicate_plan_identity;
               predicate_plan_name = predicate.name;
               predicate_plan_declaration_span = predicate.declaration_span;
               predicate_plan_scc_id = predicate.scc_id;
               predicate_plan_stratum = predicate.stratum; result_name;
               result_type = result.typ })
  | _ ->
      Error
        (make_error "CLOG-E2404" goal.span
           "planner found a Sum goal without a complete checked aggregate marker")

let inspect ~declaration_for ~predicate_for ~bound (_rule : Checked.rule)
    (goal : Checked.goal) (declaration : Checked.declaration) =
  match goal.aggregate with
  | None ->
      Error
        (make_error "CLOG-E2404" goal.span
           "aggregate scheduler was asked to inspect a non-aggregate goal")
  | Some _ -> (
      let validate =
        match goal.aggregate with
        | Some (Checked.Count _) ->
            validate_count_shape ~declaration_for ~predicate_for ~bound goal
        | Some (Checked.Sum _) ->
            validate_sum_shape ~declaration_for ~predicate_for ~bound goal
        | None ->
            Error
              (make_error "CLOG-E2404" goal.span
                 "aggregate scheduler found a missing checked aggregate marker")
      in
      match validate with
      | Error error when String.equal error.code "CLOG-E2412" ->
          let rec first_unbound_count arguments terms =
            match (arguments, terms) with
            | [], [] -> None
            | (argument : Checked.declaration_argument) :: arguments,
              (term : Checked.term) :: terms ->
                (match argument.mode, term.source with
                | Checked.In, Syntax.Variable name
                  when not (StringSet.mem name bound) -> Some (name, term.span)
                | _ -> first_unbound_count arguments terms)
            | _ -> None
          in
          let first_unbound_sum =
            match goal.aggregate with
            | Some (Checked.Sum { value; _ }) ->
                let value_name = variable_name value in
                List.find_map
                  (fun (term : Checked.term) ->
                    match term.source, value_name with
                    | Syntax.Variable name, Some value_name
                      when not (String.equal name "_")
                           && not (String.equal name value_name)
                           && not (StringSet.mem name bound) ->
                        Some (name, term.span)
                    | _ -> None)
                  goal.atom.arguments
            | Some (Checked.Count _) | None -> None
          in
          let first =
            match goal.aggregate with
            | Some (Checked.Sum _) -> first_unbound_sum
            | Some (Checked.Count _) -> first_unbound_count declaration.arguments goal.atom.arguments
            | None -> None
          in
          (match first with
          | Some (name, span) ->
              Ok
                (Planner_schedule.Blocked
                   {
                     span;
                     variables = [ name ];
                     description =
                       (match goal.aggregate with
                        | Some (Checked.Sum _) -> "unbound Sum filter"
                        | Some (Checked.Count _) -> "unbound Count input"
                        | None -> "unbound aggregate input");
                   })
          | None -> Error error)
      | Error error -> Error error
      | Ok (Planner_schedule.Runnable evidence) -> Ok (Planner_schedule.Runnable evidence)
      | Ok (Planner_schedule.Blocked blocked) -> Ok (Planner_schedule.Blocked blocked))

let validate_dependency_shape ~component_for ~recursive_for ~declaration_for
    ~count_heads ~defined_by_count ~rules =
  let rec validate_rule = function
    | [] -> Ok ()
    | (rule : Checked.rule) :: rest ->
        let has_count =
          List.exists (fun (goal : Checked.goal) -> Option.is_some goal.aggregate) rule.body
        in
        let* () =
          if has_count then
            match recursive_for rule.head.predicate with
            | true ->
                Error
                  (make_error "CLOG-E2414" rule.span
                     "Count-containing rules cannot participate in recursive dependency components")
            | _ -> Ok ()
          else Ok ()
        in
        let* () =
          if has_count then
            match List.find_opt (fun (goal : Checked.goal) -> goal.negated) rule.body
            with
            | Some goal ->
                Error
                  (make_error "CLOG-E2415" goal.span
                     "Count-containing rules must have only positive terminal dependencies")
            | None -> Ok ()
          else Ok ()
        in
        let* () =
          if has_count then
            match
              List.find_opt
                (fun (goal : Checked.goal) ->
                  StringSet.mem goal.atom.predicate count_heads)
                rule.body
            with
            | Some goal ->
                Error
                  (make_error "CLOG-E2416" goal.span
                     "rules containing Count cannot consume a predicate defined by a Count rule")
            | None -> Ok ()
          else
            match
              List.find_opt
                (fun (goal : Checked.goal) ->
                  StringSet.mem goal.atom.predicate count_heads)
                rule.body
            with
            | Some goal ->
                Error
                  (make_error "CLOG-E2416" goal.span
                     "ordinary rules cannot consume a predicate defined by a Count rule")
            | None -> Ok ()
        in
        let* () =
          match
            List.find_opt
              (fun (goal : Checked.goal) ->
                Option.is_some goal.aggregate
                && StringSet.mem goal.atom.predicate defined_by_count)
              rule.body
          with
          | Some goal ->
              Error
                (make_error "CLOG-E2417" goal.span
                   "Count cannot target a predicate defined by another Count-containing rule")
          | None -> Ok ()
        in
        let* () =
          if has_count then
            match
              List.find_map
                (fun (goal : Checked.goal) ->
                  match goal.aggregate with
                  | None -> None
                  | Some _ -> (
                      match
                        (component_for rule.head.predicate,
                         component_for goal.atom.predicate)
                      with
                      | Some caller, Some callee when caller = callee ->
                          Some
                            (make_error "CLOG-E2418" goal.span
                               "Count caller and counted relation share a dependency SCC")
                      | _ when recursive_for goal.atom.predicate ->
                          Some
                            (make_error "CLOG-E2414" goal.span
                               "Count cannot target a recursively defined relation")
                      | _ -> None))
                rule.body
            with
            | Some error -> Error error
            | None -> Ok ()
          else Ok ()
        in
        let* () =
          if has_count then
            match declaration_for rule.head.predicate with
            | Some (declaration : Checked.declaration)
              when declaration.multiplicity = Checked.Bag ->
                Error
                  (make_error "CLOG-E2419" rule.span
                     "Count-containing rules must have Set heads")
            | _ -> Ok ()
          else Ok ()
        in
        let* () =
          match
            List.find_map
              (fun (goal : Checked.goal) ->
                match goal.aggregate with
                | None -> None
                | Some _ -> (
                    match declaration_for goal.atom.predicate with
                    | Some (declaration : Checked.declaration)
                      when declaration.multiplicity = Checked.Bag
                           && List.exists
                                (fun (candidate : Checked.rule) ->
                                  String.equal candidate.head.predicate goal.atom.predicate)
                                rules ->
                        Some
                          (make_error "CLOG-E2420" goal.atom.span
                             "derived Bag Count targets are rejected as ambiguous")
                    | _ -> None))
              rule.body
          with
          | Some error -> Error error
          | None -> Ok ()
        in
        validate_rule rest
  in
  let* () = validate_rule rules in
  Ok ()
