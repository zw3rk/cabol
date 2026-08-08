(** Pure C3c dependency, stratification, finite-bound, and mode analysis. *)
module StringMap = Map.Make (String)
module StringSet = Set.Make (String)
module IntMap = Map.Make (Int)
module IntSet = Set.Make (Int)
include Planner_types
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
      else
        let type_matches typ source =
          match (typ, source.Syntax.node) with
          | Checked.Integer, Syntax.Integer_literal _
          | Checked.String, Syntax.String_literal _
          | Checked.Named _, Syntax.Atom _
          | Checked.Integer, Syntax.Variable _
          | Checked.String, Syntax.Variable _
          | Checked.Named _, Syntax.Variable _ -> true
          | Checked.Integer, (Syntax.String_literal _ | Syntax.Atom _ | Syntax.Compound _)
          | Checked.String, (Syntax.Integer_literal _ | Syntax.Atom _ | Syntax.Compound _)
          | Checked.Named _,
            (Syntax.Integer_literal _ | Syntax.String_literal _ | Syntax.Compound _) -> false
        in
        let rec schema index
            (arguments : Checked.declaration_argument list)
            (terms : Checked.term list)
            (sources : Syntax.term Syntax.located list) =
          match (arguments, terms, sources) with
          | [], [], [] -> Ok declaration
          | argument :: arguments, term :: terms,
            (source : Syntax.term Syntax.located) :: sources ->
              if term.span <> source.span || term.source <> source.node
                 || term.typ <> argument.Checked.typ
                 || not (type_matches argument.typ source)
              then
                Error
                  (make_error "CLOG-E2408" term.span
                     (Printf.sprintf
                        "checked IR predicate `%s` column %d does not match its declaration schema"
                        atom.predicate index))
              else schema (index + 1) arguments terms sources
          | _ ->
              Error
                (make_error "CLOG-E2408" atom.span
                   "checked IR atom and declaration have inconsistent arity")
        in
        schema 0 declaration.arguments atom.arguments atom.source.arguments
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
              let* () = Planner_aggregate.validate_marker goal in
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

let validate_query_markers (program : Checked.program) =
  let rec goals = function
    | [] -> Ok ()
    | (goal : Checked.goal) :: rest ->
        let* () = Planner_aggregate.validate_marker goal in
        goals rest
  in
  let rec statements = function
    | [] -> Ok ()
    | (statement : Checked.statement) :: rest ->
        let* () =
          match statement.form with
          | Checked.Query query -> goals query.goals
          | Checked.Predicate _ | Checked.Fact _ | Checked.Rule _ -> Ok ()
        in
        statements rest
  in
  statements program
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
let schedule_rule declarations predicate_plans rule =
  let declaration_for goal = declaration_for_goal declarations goal in
  let aggregate_for (_bound : Planner_schedule.StringSet.t)
      (_rule : Checked.rule) (goal : Checked.goal)
      (_declaration : Checked.declaration) :
      (Planner_schedule.aggregate_decision, error) result =
    Planner_aggregate.inspect
      ~declaration_for:(fun name ->
        match StringMap.find_opt name declarations with
        | Some (declaration, _) -> Some declaration
        | None -> None)
      ~predicate_for:(fun name ->
        List.find_opt
          (fun (predicate : predicate_plan) -> String.equal predicate.name name)
          predicate_plans)
      ~bound:_bound _rule goal _declaration
  in
  Planner_schedule.schedule_rule ~declaration_for ~aggregate_for rule

let compare_rule_plan = Planner_schedule.compare_rule_plan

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
  let aggregate_supported =
    List.exists
      (fun (rule : rule_plan) ->
        List.exists
          (fun (goal : scheduled_goal) -> Option.is_some goal.aggregate_evidence)
          rule.goals)
      plan.rules
  in
  let explain_schema (declaration : Checked.declaration) =
    String.concat ","
      (List.map
         (fun (argument : Checked.declaration_argument) ->
           Checked.string_of_typ argument.typ ^ "::" ^ Checked.string_of_mode argument.mode)
         declaration.arguments)
  in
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
      "planner-certified terminal Count scheduling: "
      ^ if aggregate_supported then "Supported (positive finite terminal subset)" else "Deferred";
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
            (fun (goal : scheduled_goal) ->
              let base =
                Printf.sprintf "%d:%s/%s:%s->%s" goal.source_index
                  goal.goal.atom.predicate
                  (if goal.goal.negated then "Negative" else "Positive")
                  (explain_binding goal.binding_before)
                  (explain_binding goal.binding_after)
              in
              match goal.aggregate_evidence with
              | None -> base
              | Some evidence ->
                  base
                  ^ Printf.sprintf
                      ":Count(relation=%s;target_span=%s;aggregate_span=%s;result_span=%s;result=%s;schema=%s;multiplicity=%s;bound=%s;predicate_plan=%s)"
                      evidence.counted_relation
                      (Syntax.string_of_span evidence.target_span)
                      (Syntax.string_of_span evidence.aggregate_span)
                      (Syntax.string_of_span evidence.result_span)
                      evidence.result_name (explain_schema evidence.counted_declaration)
                      (Fact_catalog.multiplicity_name evidence.multiplicity)
                      (Z.to_string evidence.finite_bound)
                      evidence.predicate_plan_identity)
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
  let* () = validate_query_markers program in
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
        let scc = List.find_opt (fun item -> item.id = id) sccs in
        let members = List.find_opt (fun (index, _) -> index = id)
            (List.mapi (fun index members -> (index, members)) components)
        in
        let stratum, members =
          match (scc, members) with
          | Some scc, Some (_, members) -> (scc.stratum, members)
          | _ -> (0, [])
        in
        let predicate_plan =
          {
            name;
            determinism = declaration.determinism;
            multiplicity = declaration.multiplicity;
            source_occurrence_count = fact_catalog.source_occurrence_count;
            admitted_count = fact_catalog.admitted_count;
            scc_id = id;
            stratum;
            finite_bound = StringMap.find name bound_map;
            recursion = recursion_for id members dependencies component_of;
            declaration_span = span;
          }
        in
        let* rest = make_predicate_plans rest in
        Ok (predicate_plan :: rest)
  in
  let* predicate_plans = make_predicate_plans (StringMap.bindings declarations) in
  let count_rule_heads =
    List.fold_left
      (fun heads (rule : Checked.rule) ->
        if List.exists (fun (goal : Checked.goal) -> Option.is_some goal.aggregate) rule.body
        then StringSet.add rule.head.predicate heads
        else heads)
      StringSet.empty checked_rules
  in
  let component_for name = StringMap.find_opt name component_of in
  let recursive_for name =
    match List.find_opt (fun (predicate : predicate_plan) -> predicate.name = name)
            predicate_plans with
    | Some { recursion = Positive_recursion_deferred; _ } -> true
    | Some { recursion = Acyclic; _ } | None -> false
  in
  let declaration_for_name name =
    match StringMap.find_opt name declarations with
    | Some (declaration, _) -> Some declaration
    | None -> None
  in
  let* () =
    Planner_aggregate.validate_dependency_shape
      ~component_for ~recursive_for ~declaration_for:declaration_for_name
      ~count_heads:count_rule_heads ~defined_by_count:count_rule_heads
      ~rules:checked_rules
  in
  let rec schedule_rules scheduled = function
    | [] -> Ok (List.sort compare_rule_plan scheduled)
    | rule :: rest ->
        let* scheduled_rule = schedule_rule declarations predicate_plans rule in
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
