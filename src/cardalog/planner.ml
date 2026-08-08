(** Pure C3c dependency, stratification, finite-bound, and mode analysis. *)
module StringMap = Map.Make (String)
module StringSet = Set.Make (String)
module IntMap = Map.Make (Int)
module IntSet = Set.Make (Int)
type polarity =
  | Positive
  | Negative
type dependency = {
  caller : string;
  callee : string;
  polarity : polarity;
  goal_span : Syntax.span;
}
type recursion =
  | Acyclic
  | Positive_recursion_deferred
type finite_bound = {
  predicate : string;
  maximum : Z.t;
}
type scheduled_goal = {
  source_index : int;
  goal : Checked.goal;
  binding_before : Checked.binding_state;
  binding_after : Checked.binding_state;
}
type rule_plan = {
  span : Syntax.span;
  head : Checked.atom;
  goals : scheduled_goal list;
}
type scc = {
  id : int;
  members : string list;
  stratum : int;
}
type predicate_plan = {
  name : string;
  determinism : Checked.determinism;
  multiplicity : Checked.multiplicity;
  source_occurrence_count : Z.t;
  admitted_count : Z.t;
  scc_id : int;
  stratum : int;
  finite_bound : Z.t;
  recursion : recursion;
  declaration_span : Syntax.span;
}
type semantic_status =
  | Supported
  | Deferred
type semantic_limitations = {
  relation_multiplicity : semantic_status;
  rule_solution_multiplicity : semantic_status;
  stable_row_identity : semantic_status;
  source_fact_row_identity : semantic_status;
  transaction_ledger_row_identity : semantic_status;
  duplicate_derivation_analysis : semantic_status;
}
type t = {
  catalog : Fact_catalog.t;
  predicates : predicate_plan list;
  dependencies : dependency list;
  sccs : scc list;
  rules : rule_plan list;
  limitations : semantic_limitations;
}
type error = {
  code : string;
  span : Syntax.span;
  message : string;
}
let make_error code span message = { code; span; message }
let format_error error =
  Printf.sprintf "%s: %s: %s" error.code
    (Syntax.string_of_span error.span)
    error.message
let string_of_error = format_error
let ( let* ) result f = match result with Ok value -> f value | Error _ as e -> e

let compare_position left right =
  let filename = String.compare left.Syntax.filename right.Syntax.filename in
  if filename <> 0 then filename
  else
    let line = Int.compare left.Syntax.line right.Syntax.line in
    if line <> 0 then line else Int.compare left.Syntax.column right.Syntax.column
let compare_span left right =
  let start = compare_position left.Syntax.start_pos right.Syntax.start_pos in
  if start <> 0 then start else compare_position left.Syntax.end_pos right.Syntax.end_pos
let compare_string_list left right =
  let rec loop left right =
    match (left, right) with
    | [], [] -> 0
    | [], _ :: _ -> -1
    | _ :: _, [] -> 1
    | left :: left_rest, right :: right_rest ->
        let comparison = String.compare left right in
        if comparison = 0 then loop left_rest right_rest else comparison
  in
  loop left right
let sort_uniq compare values =
  let sorted = List.sort compare values in
  let rec loop previous = function
    | [] -> []
    | value :: rest -> (
        match previous with
        | Some previous when compare previous value = 0 -> loop (Some previous) rest
        | _ -> value :: loop (Some value) rest)
  in
  loop None sorted
let first_or_default_span (program : Checked.program) =
  let default =
    {
      Syntax.start_pos = { filename = "<planner>"; line = 1; column = 1 };
      end_pos = { filename = "<planner>"; line = 1; column = 1 };
    }
  in
  let earliest =
    List.fold_left
      (fun current (statement : Checked.statement) ->
        match current with
        | None -> Some statement.Checked.span
        | Some current ->
            if compare_span statement.Checked.span current < 0 then
              Some statement.Checked.span
            else Some current)
      None program
  in
  Option.value earliest ~default
let first_aggregate_goal (program : Checked.program) =
  let first_in_goals goals =
    List.find_map
      (fun goal ->
        match goal.Checked.aggregate with Some _ -> Some goal | None -> None)
      goals
  in
  List.find_map
    (fun (statement : Checked.statement) ->
      match statement.Checked.form with
      | Checked.Rule rule -> first_in_goals rule.body
      | Checked.Query query -> first_in_goals query.goals
      | Checked.Predicate _ | Checked.Fact _ -> None)
    program
let declarations_of_program (program : Checked.program) :
    ((Checked.declaration * Syntax.span) StringMap.t, error) result =
  let rec loop declarations = function
    | [] -> Ok declarations
    | ({ Checked.form = Checked.Predicate declaration; _ } as statement) :: rest ->
        if StringMap.mem declaration.name declarations then
          Error
            (make_error "CLOG-E2202" declaration.span
               (Printf.sprintf "duplicate checked declaration `%s`" declaration.name))
        else
          loop
            (StringMap.add declaration.name (declaration, statement.span) declarations)
            rest
    | _ :: rest -> loop declarations rest
  in
  loop StringMap.empty program
let declaration_for declarations name =
  match StringMap.find_opt name declarations with
  | Some (declaration, _) -> Ok declaration
  | None ->
      Error
        (Printf.sprintf "checked IR refers to undeclared predicate `%s`" name)
let declaration_for_goal declarations goal =
  match StringMap.find_opt goal.Checked.atom.predicate declarations with
  | Some (declaration, _) -> Ok declaration
  | None ->
      Error
        (make_error "CLOG-E2202" goal.Checked.atom.span
           (Printf.sprintf "checked IR refers to undeclared predicate `%s`"
              goal.Checked.atom.predicate))
let bound_error_span declarations fallback predicate =
  match StringMap.find_opt predicate declarations with
  | Some (_, span) -> span
  | None -> fallback
let validate_bounds declarations program_span supplied =
  let sorted =
    List.sort
      (fun left right ->
        let comparison = String.compare left.predicate right.predicate in
        if comparison = 0 then Z.compare left.maximum right.maximum
        else comparison)
      supplied
  in
  let rec add map = function
    | [] -> Ok map
    | bound :: rest ->
        let span =
          bound_error_span declarations program_span bound.predicate
        in
        if Z.sign bound.maximum < 0 then
          Error
            (make_error "CLOG-E2303" span
               (Printf.sprintf
                  "finite bound for predicate `%s` must be nonnegative, found %s"
                  bound.predicate (Z.to_string bound.maximum)))
        else if not (StringMap.mem bound.predicate declarations) then
          Error
            (make_error "CLOG-E2303" program_span
               (Printf.sprintf "finite bound names unknown predicate `%s`"
                  bound.predicate))
        else if StringMap.mem bound.predicate map then
          Error
            (make_error "CLOG-E2303" span
               (Printf.sprintf "duplicate finite bound for predicate `%s`"
                  bound.predicate))
        else add (StringMap.add bound.predicate bound.maximum map) rest
  in
  let* supplied_map = add StringMap.empty sorted in
  let names =
    StringMap.bindings declarations
    |> List.map (fun (name, _) -> name)
  in
  let rec require_all = function
    | [] -> Ok supplied_map
    | name :: rest ->
        if StringMap.mem name supplied_map then require_all rest
        else
          let span = bound_error_span declarations program_span name in
          Error
            (make_error "CLOG-E2302" span
               (Printf.sprintf "missing finite bound for predicate `%s`" name))
  in
  require_all names
let catalog_for_predicate (catalog : Fact_catalog.t) name =
  List.find_opt
    (fun (predicate : Fact_catalog.predicate_catalog) ->
      String.equal predicate.predicate name)
    catalog.predicates
let validate_admitted_bounds declarations program_span bound_map
    (catalog : Fact_catalog.t) =
  let rec first_exceeding predicate maximum number = function
    | [] -> Ok ()
    | (row : Fact_catalog.admitted_row) :: rest ->
        if Z.compare number maximum > 0 then
          Error
            (make_error "CLOG-E2304" row.Fact_catalog.span
               (Printf.sprintf
                  "finite bound for predicate `%s` exceeded at admitted extensional row %s (bound %s)"
                  predicate (Z.to_string number) (Z.to_string maximum)))
        else first_exceeding predicate maximum (Z.add number Z.one) rest
  in
  let rec loop = function
    | [] -> Ok ()
    | (name, (_declaration, _span)) :: rest -> (
        match catalog_for_predicate catalog name with
        | Some predicate ->
            let maximum = StringMap.find name bound_map in
            let* () =
              first_exceeding name maximum Z.one predicate.admitted_rows
            in
            loop rest
        | None ->
            Error
              (make_error "CLOG-E2402" (bound_error_span declarations program_span name)
                 (Printf.sprintf "missing fact catalog predicate `%s`" name)))
  in
  loop (StringMap.bindings declarations)
let validate_atom
    (declarations : (Checked.declaration * Syntax.span) StringMap.t)
    (atom : Checked.atom) =
  match declaration_for declarations atom.Checked.predicate with
  | Error message ->
      Error
        (make_error "CLOG-E2202" atom.span message)
  | Ok declaration ->
      let expected = List.length declaration.Checked.arguments in
      let actual = List.length atom.arguments in
      if expected <> actual then
        Error
          (make_error "CLOG-E2202" atom.span
             (Printf.sprintf
                "checked IR predicate `%s` expects arity %d, found %d"
                atom.predicate expected actual))
      else Ok declaration
let checked_rules
    (declarations : (Checked.declaration * Syntax.span) StringMap.t)
    (program : Checked.program) =
  let rec loop rules edges = function
    | [] -> Ok (List.rev rules, List.rev edges)
    | { Checked.form = Checked.Rule rule; _ } :: rest ->
        let* _ = validate_atom declarations rule.head in
        let rec body_loop edges = function
          | [] -> Ok edges
          | goal :: goals ->
              let* _ = validate_atom declarations goal.Checked.atom in
              let edge =
                {
                  caller = rule.head.predicate;
                  callee = goal.Checked.atom.predicate;
                  polarity = if goal.negated then Negative else Positive;
                  goal_span = goal.span;
                }
              in
              body_loop (edge :: edges) goals
        in
        let* edges = body_loop edges rule.body in
        loop (rule :: rules) edges rest
    | _ :: rest -> loop rules edges rest
  in
  loop [] [] program
type tarjan_state = {
  next_index : int;
  indices : int StringMap.t;
  lowlinks : int StringMap.t;
  stack : string list;
  on_stack : StringSet.t;
  components : string list list;
}
let pop_component node stack on_stack =
  let rec loop members stack on_stack =
    match stack with
    | [] -> (members, stack, on_stack)
    | head :: tail ->
        let on_stack = StringSet.remove head on_stack in
        if String.equal head node then (head :: members, tail, on_stack)
        else loop (head :: members) tail on_stack
  in
  loop [] stack on_stack
let graph_add graph caller callee =
  let current = Option.value (StringMap.find_opt caller graph) ~default:[] in
  let successors =
    if List.mem callee current then current
    else List.sort String.compare (callee :: current)
  in
  StringMap.add caller successors graph
let graph_for_nodes nodes edges =
  let graph =
    List.fold_left
      (fun graph node -> StringMap.add node [] graph)
      StringMap.empty nodes
  in
  List.fold_left
    (fun graph edge -> graph_add graph edge.caller edge.callee)
    graph edges
let tarjan graph nodes =
  let initial =
    {
      next_index = 0;
      indices = StringMap.empty;
      lowlinks = StringMap.empty;
      stack = [];
      on_stack = StringSet.empty;
      components = [];
    }
  in
  let set_low node value state =
    { state with lowlinks = StringMap.add node value state.lowlinks }
  in
  let rec connect node state =
    let index = state.next_index in
    let state =
      {
        state with
        next_index = index + 1;
        indices = StringMap.add node index state.indices;
        lowlinks = StringMap.add node index state.lowlinks;
        stack = node :: state.stack;
        on_stack = StringSet.add node state.on_stack;
      }
    in
    let successors = Option.value (StringMap.find_opt node graph) ~default:[] in
    let state =
      List.fold_left
        (fun state successor ->
          match StringMap.find_opt successor state.indices with
          | None ->
              let state = connect successor state in
              let low_node = StringMap.find node state.lowlinks in
              let low_successor = StringMap.find successor state.lowlinks in
              set_low node (min low_node low_successor) state
          | Some successor_index ->
              if StringSet.mem successor state.on_stack then
                let low_node = StringMap.find node state.lowlinks in
                set_low node (min low_node successor_index) state
              else state)
        state successors
    in
    let low_node = StringMap.find node state.lowlinks in
    let node_index = StringMap.find node state.indices in
    if low_node = node_index then
      let members, stack, on_stack =
        pop_component node state.stack state.on_stack
      in
      { state with stack; on_stack; components = members :: state.components }
    else state
  in
  let state =
    List.fold_left
      (fun state node ->
        if StringMap.mem node state.indices then state else connect node state)
      initial nodes
  in
  state.components
  |> List.map (List.sort String.compare)
  |> List.sort compare_string_list
let component_map components =
  List.mapi
    (fun id members -> (id, members))
    components
  |> List.fold_left
       (fun map (id, members) ->
         List.fold_left
           (fun map name -> StringMap.add name id map)
       map members)
       StringMap.empty
let compare_dependency left right =
  let caller = String.compare left.caller right.caller in
  if caller <> 0 then caller
  else
    let callee = String.compare left.callee right.callee in
    if callee <> 0 then callee
    else
      let polarity =
        match (left.polarity, right.polarity) with
        | Positive, Positive | Negative, Negative -> 0
        | Positive, Negative -> -1
        | Negative, Positive -> 1
      in
      if polarity <> 0 then polarity
      else compare_span left.goal_span right.goal_span

let internal_negative_edge component_of edge =
  match
    ( StringMap.find_opt edge.caller component_of,
      StringMap.find_opt edge.callee component_of )
  with
  | Some caller, Some callee -> caller = callee && edge.polarity = Negative
  | _ -> false
let stratum_map components component_of edges =
  let outgoing =
    List.fold_left
      (fun map edge ->
        let caller = StringMap.find edge.caller component_of in
        let callee = StringMap.find edge.callee component_of in
        if caller = callee then map
        else
          let weight = if edge.polarity = Negative then 1 else 0 in
          let current =
            Option.value (IntMap.find_opt caller map) ~default:[]
          in
          IntMap.add caller ((callee, weight) :: current) map)
      IntMap.empty edges
  in
  let outgoing =
    IntMap.map
      (List.sort (fun (left, left_weight) (right, right_weight) ->
           let comparison = Int.compare left right in
           if comparison = 0 then Int.compare left_weight right_weight
           else comparison))
      outgoing
  in
  let ids = List.init (List.length components) Fun.id in
  let rec relax rounds values =
    if rounds = 0 then values
    else
      let next =
        List.fold_left
          (fun values caller ->
            let constraints =
              Option.value (IntMap.find_opt caller outgoing) ~default:[]
            in
            let required =
              List.fold_left
                (fun maximum (callee, weight) ->
                  let callee_stratum =
                    Option.value (IntMap.find_opt callee values) ~default:0
                  in
                  max maximum (callee_stratum + weight))
                0 constraints
            in
            IntMap.add caller required values)
          values ids
      in
      if next = values then values else relax (rounds - 1) next
  in
  relax (List.length components + 1)
    (List.fold_left (fun map id -> IntMap.add id 0 map) IntMap.empty ids)

let recursion_for component_id members dependencies component_of =
  if List.length members > 1
     || List.exists
          (fun edge ->
            edge.polarity = Positive
            && StringMap.find edge.caller component_of = component_id
            && StringMap.find edge.callee component_of = component_id
            && String.equal edge.caller edge.callee)
          dependencies
  then Positive_recursion_deferred
  else Acyclic
let syntax_term_variables source =
  let rec loop term =
    match term.Syntax.node with
    | Syntax.Variable name -> [ name ]
    | Syntax.Compound { arguments; _ } ->
        List.concat_map loop arguments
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

type block = {
  span : Syntax.span;
  variables : string list;
  description : string;
}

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
                Some
                  {
                    span;
                    variables = [ name ];
                    description = "unbound input";
                  })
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

let block_for_negative_goal (declaration : Checked.declaration) bound
    (goal : Checked.goal) =
  let rec loop arguments terms =
    match (arguments, terms) with
    | [], [] -> None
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

let block_for_goal (declaration : Checked.declaration) bound (goal : Checked.goal) =
  if goal.Checked.negated then block_for_negative_goal declaration bound goal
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
    match sort_uniq String.compare block.variables with
    | [] -> "none"
    | variables -> String.concat ", " variables
  in
  make_error "CLOG-E2301" block.span
    (Printf.sprintf
       "rule `%s` has no mode-safe schedule: goal `%s` is blocked (%s; \
        variables: %s)"
       rule.Checked.head.predicate goal.atom.predicate block.description variables)

let schedule_rule declarations rule =
  let indexed =
    List.mapi (fun source_index goal -> (source_index, goal)) rule.Checked.body
  in
  let rec find_runnable bound = function
    | [] -> Ok None
    | ((_source_index, goal) as item) :: remaining ->
        let* declaration = declaration_for_goal declarations goal in
        (match block_for_goal declaration bound goal with
        | None -> Ok (Some (item, declaration))
        | Some _ -> find_runnable bound remaining)
  in
  let rec loop bound remaining scheduled =
    match remaining with
    | [] -> (
        match first_head_unbound bound rule.head.arguments with
        | None ->
            Ok
              {
                span = rule.span;
                head = rule.head;
                goals = List.rev scheduled;
              }
        | Some (name, span) ->
            Error
              (make_error "CLOG-E2301" span
                 (Printf.sprintf
                    "rule `%s` has no mode-safe schedule: head variable `%s` \
                     is not bound"
                    rule.head.predicate name)))
    | _ -> (
        match find_runnable bound remaining with
        | Ok (Some ((source_index, goal), declaration)) ->
            let binding_before = StringSet.elements bound in
            let bound_after = output_bindings declaration goal bound in
            let scheduled_goal =
              {
                source_index;
                goal;
                binding_before;
                binding_after = StringSet.elements bound_after;
              }
            in
            let remaining =
              List.filter
                (fun (index, _) -> index <> source_index)
                remaining
            in
            loop bound_after remaining (scheduled_goal :: scheduled)
        | Ok None ->
            (match remaining with
            | [] ->
                Error
                  (make_error "CLOG-E2301" rule.span
                     "rule has no remaining goals but could not be scheduled")
            | (_source_index, goal) :: _ ->
                let* declaration = declaration_for_goal declarations goal in
                let block =
                  match block_for_goal declaration bound goal with
                  | Some block -> block
                  | None ->
                      {
                        span = goal.span;
                        variables = [];
                        description = "not runnable";
                      }
                in
                Error (blocked_error rule goal block))
        | Error _ as error -> error)
  in
  loop StringSet.empty indexed []

let compare_rule_plan left right =
  let head = String.compare left.head.predicate right.head.predicate in
  if head <> 0 then head else compare_span left.span right.span

let explain_determinism = function
  | Checked.Det -> "Det"
  | Checked.Semidet -> "Semidet"
  | Checked.Multi -> "Multi"
  | Checked.Nondet -> "Nondet"

let explain_polarity = function Positive -> "Positive" | Negative -> "Negative"

let explain_recursion = function
  | Acyclic -> "Acyclic"
  | Positive_recursion_deferred -> "Positive_recursion_deferred"

let explain_status = function
  | Supported -> "Supported"
  | Deferred -> "Deferred"

let explain_binding binding =
  "[" ^ String.concat "," binding ^ "]"

let explain plan =
  let limitation_lines =
    [
      "semantic relation multiplicity (extensional source-fact SET/BAG admission only): "
      ^ explain_status plan.limitations.relation_multiplicity;
      "det bag semantics: declaration metadata plus extensional source-fact admission only; "
      ^ "planner does not validate determinism against bag solution counts, execute rules, "
      ^ "or analyze duplicate rule derivations";
      "semantic rule-solution multiplicity: "
      ^ explain_status plan.limitations.rule_solution_multiplicity;
      "semantic stable row identity (broad transaction/semantic identity): "
      ^ explain_status plan.limitations.stable_row_identity;
      "semantic source-fact row identity (location-bound/stable only for unchanged source): "
      ^ explain_status plan.limitations.source_fact_row_identity;
      "semantic transaction/ledger row identity: "
      ^ explain_status plan.limitations.transaction_ledger_row_identity;
      "semantic duplicate-derivation analysis: "
      ^ explain_status plan.limitations.duplicate_derivation_analysis;
    ]
  in
  let scc_lines =
    List.map
      (fun scc ->
        Printf.sprintf "scc[%d] stratum=%d members=%s" scc.id scc.stratum
          (String.concat "," scc.members))
      plan.sccs
  in
  let predicate_fact_lines =
    List.concat_map
      (fun predicate ->
        let header =
          match catalog_for_predicate plan.catalog predicate.name with
          | Some catalog ->
              Printf.sprintf
                "facts %s multiplicity=%s source_occurrences=%s admitted=%s deduplications=%d"
                predicate.name
                (Fact_catalog.multiplicity_name catalog.multiplicity)
                (Z.to_string catalog.source_occurrence_count)
                (Z.to_string catalog.admitted_count)
                (List.length catalog.deduplications)
          | None ->
              Printf.sprintf "facts %s multiplicity=Missing source_occurrences=0 admitted=0 deduplications=0"
                predicate.name
        in
        let rows =
          match catalog_for_predicate plan.catalog predicate.name with
          | None -> []
          | Some catalog ->
              List.map
                (fun (row : Fact_catalog.admitted_row) ->
                  Printf.sprintf "fact-row %s id=%s tuple=%s span=%s"
                    row.predicate row.id
                    (Fact_catalog.string_of_tuple row.values)
                    (Syntax.string_of_span row.span))
                catalog.admitted_rows
          in
        let deduplications =
          match catalog_for_predicate plan.catalog predicate.name with
          | None -> []
          | Some catalog ->
              List.map
                (fun (dedup : Fact_catalog.deduplication) ->
                  Printf.sprintf
                    "fact-dedup %s id=%s tuple=%s retained=%s span=%s"
                    dedup.predicate dedup.duplicate_row_id
                    (Fact_catalog.string_of_tuple dedup.values)
                    dedup.retained_row_id
                    (Syntax.string_of_span dedup.duplicate_span))
                catalog.deduplications
        in
        header :: rows @ deduplications)
      plan.predicates
  in
  let predicate_lines =
    List.map
      (fun predicate ->
        Printf.sprintf
          "predicate %s det=%s multiplicity=%s source_occurrences=%s admitted=%s bound=%s scc=%d stratum=%d recursion=%s"
          predicate.name (explain_determinism predicate.determinism)
          (Fact_catalog.multiplicity_name predicate.multiplicity)
          (Z.to_string predicate.source_occurrence_count)
          (Z.to_string predicate.admitted_count)
          (Z.to_string predicate.finite_bound) predicate.scc_id predicate.stratum
          (explain_recursion predicate.recursion))
      plan.predicates
  in
  let edge_lines =
    List.map
      (fun edge ->
        Printf.sprintf "edge %s -> %s polarity=%s span=%s" edge.caller
          edge.callee (explain_polarity edge.polarity)
          (Syntax.string_of_span edge.goal_span))
      plan.dependencies
  in
  let rule_lines =
    List.map
      (fun rule ->
        let goals =
          List.map
            (fun goal ->
              Printf.sprintf "%d:%s/%s:%s->%s" goal.source_index
                goal.goal.atom.predicate
                (if goal.goal.negated then "Negative" else "Positive")
                (explain_binding goal.binding_before)
                (explain_binding goal.binding_after))
            rule.goals
          |> String.concat " "
        in
        Printf.sprintf "rule %s span=%s schedule=%s" rule.head.predicate
          (Syntax.string_of_span rule.span) goals)
      plan.rules
  in
  String.concat "\n"
    ([
      "cardalog planner C3c";
      "source pipeline available: Planner.plan_source = Syntax.parse -> \
       Checked.check_declarative_program -> Planner.plan";
      "scheduler tie-break: among independently runnable goals, the earliest \
       original source index wins";
    ]
    @ limitation_lines @ scc_lines @ edge_lines @ predicate_lines
    @ predicate_fact_lines @ rule_lines)

let plan ~bounds (program : Checked.program) =
  match first_aggregate_goal program with
  | Some goal ->
      Error
        (make_error "CLOG-E2403" goal.span
           "aggregate scheduling/finite-bound proof is the next C4c phase; Count is not planned or executed")
  | None ->
  let program_span = first_or_default_span program in
  let* declarations = declarations_of_program program in
  let* bound_map = validate_bounds declarations program_span bounds in
  let* catalog =
    match Fact_catalog.build program with
    | Ok catalog -> Ok catalog
    | Error catalog_error ->
        Error
          {
            code = catalog_error.code;
            span = catalog_error.span;
            message = catalog_error.message;
          }
  in
  let* () =
    validate_admitted_bounds declarations program_span bound_map catalog
  in
  let* checked_rules, dependencies = checked_rules declarations program in
  let nodes =
    StringMap.bindings declarations
    |> List.map (fun (name, _) -> name)
  in
  let dependencies = List.sort compare_dependency dependencies in
  let graph = graph_for_nodes nodes dependencies in
  let components = tarjan graph nodes in
  let component_of = component_map components in
  let* () =
    match
      List.sort compare_dependency dependencies
      |> List.find_opt (internal_negative_edge component_of)
    with
    | None -> Ok ()
    | Some edge ->
        Error
          (make_error "CLOG-E2201" edge.goal_span
             (Printf.sprintf
                "negative dependency cycle: `%s` depends negatively on `%s`"
                edge.caller edge.callee))
  in
  let strata = stratum_map components component_of dependencies in
  let sccs =
    List.mapi
      (fun id members ->
        {
          id;
          members;
          stratum = Option.value (IntMap.find_opt id strata) ~default:0;
        })
      components
  in
  let scc_for name = StringMap.find name component_of in
  let rec make_predicate_plans = function
    | [] -> Ok []
    | (name, ((declaration : Checked.declaration), span)) :: rest ->
        let* fact_catalog =
          match catalog_for_predicate catalog name with
          | Some fact_catalog -> Ok fact_catalog
          | None ->
              Error
                (make_error "CLOG-E2402" span
                   (Printf.sprintf "missing fact catalog predicate `%s`" name))
        in
        let id = scc_for name in
        let predicate_plan =
          {
            name;
            determinism = declaration.determinism;
            multiplicity = declaration.multiplicity;
            source_occurrence_count = fact_catalog.source_occurrence_count;
            admitted_count = fact_catalog.admitted_count;
            scc_id = id;
            stratum = (List.nth sccs id).stratum;
            finite_bound = StringMap.find name bound_map;
            recursion =
              recursion_for id (List.nth components id) dependencies component_of;
            declaration_span = span;
          }
        in
        let* rest = make_predicate_plans rest in
        Ok (predicate_plan :: rest)
  in
  let* predicate_plans = make_predicate_plans (StringMap.bindings declarations) in
  let rec schedule_rules scheduled = function
    | [] -> Ok (List.sort compare_rule_plan scheduled)
    | rule :: rest ->
        let* scheduled_rule = schedule_rule declarations rule in
        schedule_rules (scheduled_rule :: scheduled) rest
  in
  let* rule_plans = schedule_rules [] checked_rules in
  Ok
    {
      catalog;
      predicates = predicate_plans;
      dependencies;
      sccs;
      rules = rule_plans;
      limitations =
        {
          relation_multiplicity = Supported;
          rule_solution_multiplicity = Deferred;
          stable_row_identity = Deferred;
          source_fact_row_identity = Supported;
          transaction_ledger_row_identity = Deferred;
          duplicate_derivation_analysis = Deferred;
        };
    }

let analyze = plan

let plan_source ?(filename = "<string>") ~bounds source =
  match Syntax.parse ~filename source with
  | Error parse_error ->
      Error
        {
          code = "CLOG-E2100";
          span = parse_error.span;
          message = parse_error.message;
        }
  | Ok syntax_program -> (
      match Checked.check_declarative_program syntax_program with
      | Error checked_error ->
          Error
            {
              code = checked_error.code;
              span = checked_error.span;
              message = checked_error.message;
            }
      | Ok checked_program -> plan ~bounds checked_program)
