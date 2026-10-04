module StringSet = Set.Make (String)

type error = Planner_types.error

type block = {
  span : Syntax.span;
  variables : string list;
  description : string;
}

type aggregate_decision =
  | Runnable of Planner_types.aggregate_evidence
  | Blocked of block

type comparison_decision =
  | Comparison_runnable of Planner_types.comparison_evidence
  | Comparison_blocked of block

(* M-L (gap-closure 2026-10-03): scheduling decision for an arithmetic
   evaluation goal. Runnable when both operands are bound and the result is
   a fresh unbound variable (the goal then binds it); blocked otherwise so
   the scheduler can retry after other goals bind the operands. *)
type arithmetic_decision =
  | Arithmetic_runnable of Planner_types.arithmetic_evidence
  | Arithmetic_blocked of block

let make_error code span message = { Planner_types.code; span; message }

let ( let* ) result f = match result with Ok value -> f value | Error _ as e -> e

let syntax_term_variables source =
  let rec loop term =
    match term.Syntax.node with
    | Syntax.Variable name -> [ name ]
    | Syntax.Compound { arguments; _ } -> List.concat_map loop arguments
    | Syntax.Atom _ | Syntax.Integer_literal _ | Syntax.String_literal _ -> []
  in
  loop source

let rec first_unbound_source bound source =
  match source.Syntax.node with
  | Syntax.Variable name ->
      if StringSet.mem name bound then None else Some (name, source.span)
  | Syntax.Compound { arguments; _ } ->
      List.find_map (first_unbound_source bound) arguments
  | Syntax.Atom _ | Syntax.Integer_literal _ | Syntax.String_literal _ -> None

let first_unbound_term bound (term : Checked.term) =
  match term.source with
  | Syntax.Variable name ->
      if StringSet.mem name bound then None else Some (name, term.span)
  | Syntax.Compound { arguments; _ } ->
      List.find_map (first_unbound_source bound) arguments
  | Syntax.Atom _ | Syntax.Integer_literal _ | Syntax.String_literal _ -> None

let term_variables (term : Checked.term) =
  match term.source with
  | Syntax.Variable name -> [ name ]
  | Syntax.Compound { arguments; _ } ->
      List.concat_map syntax_term_variables arguments
  | Syntax.Atom _ | Syntax.Integer_literal _ | Syntax.String_literal _ -> []

let first_head_unbound bound arguments =
  List.find_map
    (fun (term : Checked.term) -> first_unbound_term bound term)
    arguments

let out_variable (term : Checked.term) =
  match term.Checked.source with
  | Syntax.Variable name -> Some name
  | Syntax.Atom _ | Syntax.Integer_literal _ | Syntax.String_literal _
  | Syntax.Compound _ -> None

let block_for_positive_goal (declaration : Checked.declaration) bound
    (goal : Checked.goal) =
  let rec loop bound seen arguments terms =
    match (arguments, terms) with
    | [], [] -> None
    | (argument : Checked.declaration_argument) :: arguments,
      (term : Checked.term) :: terms -> (
        match argument.Checked.mode with
        | Checked.In -> (
            match first_unbound_term bound term with
            | None -> loop bound seen arguments terms
            | Some (name, span) ->
                Some { span; variables = [ name ]; description = "unbound input" })
        | Checked.Out -> (
            match out_variable term with
            | Some name
              when not (StringSet.mem name bound)
                   && not (StringSet.mem name seen) ->
                loop bound (StringSet.add name seen) arguments terms
            | Some name ->
                Some
                  {
                    span = term.span;
                    variables = [ name ];
                    description = "non-fresh output";
                  }
            | None ->
                Some
                  {
                    span = term.span;
                    variables = term_variables term;
                    description = "output is not a fresh variable";
                  }))
    | _ -> Some { span = goal.span; variables = []; description = "arity mismatch" }
  in
  loop bound StringSet.empty declaration.Checked.arguments goal.atom.arguments

let block_for_negative_goal ~computed_for
    (declaration : Checked.declaration) bound (goal : Checked.goal) =
  let rec loop arguments terms =
    match (arguments, terms) with
    | [], [] ->
        (* T-L (gap-closure 2026-10-03, round-2 review F2): a computed
           relation derives its rows at call time and materializes none, so
           a negated ground call over it would inspect an always-empty
           table and succeed vacuously — fail-open. Refuse the schedule
           (fail-closed), extending the existing negative-goal refusals:
           negation over an all-In computed relation has no inspectable
           absence, exactly like negation over an out argument. *)
        if computed_for declaration.Checked.name then
          Some
            {
              span = goal.span;
              variables = [];
              description = "negative goal over a computed relation";
            }
        else None
    | (argument : Checked.declaration_argument) :: arguments,
      (term : Checked.term) :: terms -> (
        match argument.Checked.mode with
        | Checked.Out ->
            Some
              {
                span = term.span;
                variables = term_variables term;
                description = "negative goal has an out argument";
              }
        | Checked.In -> (
            match first_unbound_term bound term with
            | None -> loop arguments terms
            | Some (name, span) ->
                Some
                  {
                    span;
                    variables = [ name ];
                    description = "unbound negative input";
                  }))
    | _ -> Some { span = goal.span; variables = []; description = "arity mismatch" }
  in
  loop declaration.Checked.arguments goal.atom.arguments

let block_for_goal ~computed_for (declaration : Checked.declaration) bound
    (goal : Checked.goal) =
  if goal.Checked.negated then
    block_for_negative_goal ~computed_for declaration bound goal
  else block_for_positive_goal declaration bound goal

let output_bindings (declaration : Checked.declaration) (goal : Checked.goal) bound =
  if goal.Checked.negated then bound
  else
    let rec loop bound arguments terms =
      match (arguments, terms) with
      | argument :: arguments, term :: terms ->
          let bound =
            match (argument.Checked.mode, out_variable term) with
            | Checked.Out, Some name -> StringSet.add name bound
            | Checked.In, _ | Checked.Out, None -> bound
          in
          loop bound arguments terms
      | _ -> bound
    in
    loop bound declaration.Checked.arguments goal.atom.arguments

let blocked_error (rule : Checked.rule) (goal : Checked.goal) block =
  let variables =
    match List.sort_uniq String.compare block.variables with
    | [] -> "none"
    | variables -> String.concat ", " variables
  in
  make_error "CLOG-E2301" block.span
    (Printf.sprintf
       "rule `%s` has no mode-safe schedule: goal `%s` is blocked (%s; variables: %s)"
       rule.Checked.head.predicate goal.atom.predicate block.description variables)

let schedule_rule ~declaration_for ~aggregate_for ~comparison_for ~arithmetic_for
    ~computed_for
    rule =
  let indexed = List.mapi (fun source_index goal -> (source_index, goal)) rule.Checked.body in
  let rec find_runnable bound = function
    | [] -> Ok None
    | ((_source_index, goal) as item) :: remaining ->
        (match
           goal.Checked.aggregate, goal.Checked.comparison, goal.Checked.arithmetic
         with
        | Some _, Some _, _ | Some _, _, Some _ | _, Some _, Some _ ->
            Error
              (make_error "CLOG-E2917" goal.span
                 "a scheduled goal cannot carry more than one of aggregate, comparison, or arithmetic markers")
        | Some _, None, None ->
            (let* declaration = declaration_for goal in
             match aggregate_for bound rule goal declaration with
             | Ok (Runnable evidence) -> Ok (Some (item, Some declaration, Some evidence, None, None))
             | Ok (Blocked _) -> find_runnable bound remaining
             | Error _ as error -> error)
        | None, Some _, None -> (
            match comparison_for bound rule goal with
            | Ok (Comparison_runnable evidence) ->
                Ok (Some (item, None, None, Some evidence, None))
            | Ok (Comparison_blocked _) -> find_runnable bound remaining
            | Error _ as error -> error)
        | None, None, Some _ -> (
            match arithmetic_for bound rule goal with
            | Ok (Arithmetic_runnable evidence) ->
                Ok (Some (item, None, None, None, Some evidence))
            | Ok (Arithmetic_blocked _) -> find_runnable bound remaining
            | Error _ as error -> error)
        | None, None, None ->
            let* declaration = declaration_for goal in
            match block_for_goal ~computed_for declaration bound goal with
            | None -> Ok (Some (item, Some declaration, None, None, None))
            | Some _ -> find_runnable bound remaining)
  in
  let rec loop bound remaining scheduled =
    match remaining with
    | [] -> (
        match first_head_unbound bound rule.head.arguments with
        | None ->
            Ok
              {
                Planner_types.span = rule.span;
                head = rule.head;
                goals = List.rev scheduled;
              }
        | Some (name, span) ->
            Error
              (make_error "CLOG-E2301" span
                 (Printf.sprintf
                    "rule `%s` has no mode-safe schedule: head variable `%s` is not bound"
                    rule.head.predicate name)))
    | _ -> (
        match find_runnable bound remaining with
        | Ok (Some ((source_index, goal), declaration, aggregate_evidence, comparison_evidence, arithmetic_evidence)) ->
            let binding_before = StringSet.elements bound in
            let bound_after =
              match aggregate_evidence with
              | Some (evidence : Planner_types.aggregate_evidence) ->
                  StringSet.add evidence.result_name bound
              | None -> (
                  match arithmetic_evidence with
                  | Some (evidence : Planner_types.arithmetic_evidence) ->
                      StringSet.add evidence.result_name bound
                  | None -> (
                      match comparison_evidence, declaration with
                      | Some _, _ -> bound
                      | None, Some declaration -> output_bindings declaration goal bound
                      | None, None -> bound))
            in
            let scheduled_goal =
              {
                Planner_types.source_index;
                goal;
                binding_before;
                binding_after = StringSet.elements bound_after;
                aggregate_evidence;
                comparison_evidence;
                arithmetic_evidence;
              }
            in
            let remaining =
              List.filter
                (fun (index, _) -> index <> source_index)
                remaining
            in
            loop bound_after remaining (scheduled_goal :: scheduled)
        | Ok None -> (
            match remaining with
            | [] ->
                Error
                  (make_error "CLOG-E2301" rule.span
                     "rule has no remaining goals but could not be scheduled")
            | (_source_index, goal) :: _ ->
                (match
                   goal.Checked.aggregate, goal.Checked.comparison,
                   goal.Checked.arithmetic
                 with
                | Some _, Some _, _ | Some _, _, Some _ | _, Some _, Some _ ->
                    Error
                      (make_error "CLOG-E2917" goal.span
                         "a scheduled goal cannot carry more than one of aggregate, comparison, or arithmetic markers")
                | Some _, None, None ->
                    (let* declaration = declaration_for goal in
                     match aggregate_for bound rule goal declaration with
                     | Ok (Blocked block) -> Error (blocked_error rule goal block)
                     | Ok (Runnable _) ->
                         Error
                           (make_error "CLOG-E2301" goal.span
                              "aggregate was reported runnable but was not selected")
                     | Error _ as error -> error)
                | None, Some _, None ->
                    (match comparison_for bound rule goal with
                    | Ok (Comparison_blocked block) -> Error (blocked_error rule goal block)
                    | Ok (Comparison_runnable _) ->
                        Error
                          (make_error "CLOG-E2301" goal.span
                             "comparison was reported runnable but was not selected")
                    | Error _ as error -> error)
                | None, None, Some _ ->
                    (match arithmetic_for bound rule goal with
                    | Ok (Arithmetic_blocked block) -> Error (blocked_error rule goal block)
                    | Ok (Arithmetic_runnable _) ->
                        Error
                          (make_error "CLOG-E2301" goal.span
                             "arithmetic was reported runnable but was not selected")
                    | Error _ as error -> error)
                | None, None, None ->
                    let* declaration = declaration_for goal in
                    let block =
                      match block_for_goal ~computed_for declaration bound goal with
                      | Some block -> block
                      | None ->
                          {
                            span = goal.span;
                            variables = [];
                            description = "not runnable";
                          }
                    in
                    Error (blocked_error rule goal block)))
        | Error _ as error -> error)
  in
  loop StringSet.empty indexed []

let compare_rule_plan (left : Planner_types.rule_plan)
    (right : Planner_types.rule_plan) =
  let head = String.compare left.Planner_types.head.predicate right.head.predicate in
  if head <> 0 then head
  else
    let left_start = left.span.Syntax.start_pos in
    let right_start = right.span.Syntax.start_pos in
    let filename = String.compare left_start.filename right_start.filename in
    if filename <> 0 then filename
    else
      let line = Int.compare left_start.line right_start.line in
      if line <> 0 then line else Int.compare left_start.column right_start.column
