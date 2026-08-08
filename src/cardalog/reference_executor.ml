(** C4b positive Set execution and concrete observed-call validation. *)
let ( let* ) result f = match result with Ok value -> f value | Error _ as e -> e
type error = {
  code : string;
  span : Syntax.span;
  message : string;
}
type proof =
  | Source_fact of { predicate : string; row_id : string; span : Syntax.span }
  | External_signatory of { row_id : string; fixture_index : Z.t }
  | Rule_application of {
      predicate : string;
      rule_span : Syntax.span;
      goals : goal_witness list;
    }
and goal_witness = {
  scheduled_index : int;
  source_index : int;
  goal_span : Syntax.span;
  predicate : string;
  row_id : string;
  proof : proof;
}
type row = {
  id : string;
  predicate : string;
  values : Fact_catalog.tuple;
  proof : proof;
  discarded_derivations : proof list;
}
type relation = {
  declaration : Checked.declaration;
  rows : row list;
}
type semantic_status = Supported | Deferred
type limitations = {
  extensional_tables : semantic_status;
  positive_rule_execution : semantic_status;
  source_query_execution : semantic_status;
  negation : semantic_status;
  recursion : semantic_status;
  compound_terms : semantic_status;
  call_determinism : semantic_status;
  aggregates : semantic_status;
  script_context_decoding : semantic_status;
  residual_uplc_lowering : semantic_status;
}
type call_check = {
  predicate : string;
  determinism : Checked.determinism;
  goal_span : Syntax.span;
  inputs : Fact_catalog.tuple;
  match_count : Z.t;
  passed : bool;
}
type t = {
  analysis : Planner.t;
  cardano_analysis : Cardano_relations.t;
  relations : relation list;
  call_checks : call_check list;
  limitations : limitations;
}
type derivation = {
  values : Fact_catalog.tuple;
  proof : proof;
}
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
let value_equal left right =
  match (left, right) with
  | Fact_catalog.Integer a, Fact_catalog.Integer b -> Z.equal a b
  | Fact_catalog.String a, Fact_catalog.String b -> String.equal a b
  | Fact_catalog.Named a, Fact_catalog.Named b ->
      String.equal a.type_name b.type_name && String.equal a.atom b.atom
  | Fact_catalog.Integer _, (Fact_catalog.String _ | Fact_catalog.Named _)
  | Fact_catalog.String _, (Fact_catalog.Integer _ | Fact_catalog.Named _)
  | Fact_catalog.Named _, (Fact_catalog.Integer _ | Fact_catalog.String _) ->
      false
let tuple_equal left right =
  let rec equal left right =
    match (left, right) with
    | [], [] -> true
    | left :: left_rest, right :: right_rest ->
        value_equal left right && equal left_rest right_rest
    | [], _ :: _ | _ :: _, [] -> false
  in
  equal left right
let type_matches typ value =
  match (typ, value) with
  | Checked.Integer, Fact_catalog.Integer _
  | Checked.String, Fact_catalog.String _ -> true
  | Checked.Named expected, Fact_catalog.Named actual ->
      String.equal expected actual.type_name
  | _ -> false
let declarations program =
  List.filter_map
    (fun (statement : Checked.statement) ->
      match statement.form with
      | Checked.Predicate declaration -> Some declaration
      | Checked.Fact _ | Checked.Rule _ | Checked.Query _ -> None)
    program
let declaration_for_name declarations name =
  List.find_opt
    (fun (declaration : Checked.declaration) ->
      String.equal declaration.name name)
    declarations
let declaration_for_relation relations name =
  List.find_opt
    (fun (relation : relation) -> String.equal relation.declaration.name name)
    relations
let plan_for analysis name =
  List.find_opt
    (fun (predicate : Planner.predicate_plan) -> String.equal predicate.name name)
    analysis.Planner.predicates

let validate_tuple ?(code = "CLOG-E2610")
    (declaration : Checked.declaration) span context values =
  let actual_arity = List.length values in
  let rec loop index (arguments : Checked.declaration_argument list)
      (values : Fact_catalog.value list) =
    match (arguments, values) with
    | [], [] -> Ok ()
    | [], _ :: _ | _ :: _, [] ->
        error code span
          (Printf.sprintf
             "%s for `%s` has arity %d, expected %d"
             context declaration.name
             actual_arity (List.length declaration.arguments))
    | argument :: arguments, value :: values ->
        if type_matches argument.Checked.typ value then
          loop (index + 1) arguments values
        else
          error code span
            (Printf.sprintf
               "%s for `%s` column %d has tagged value %s, expected %s"
               context declaration.name index
               (Fact_catalog.string_of_value value)
               (Checked.string_of_typ argument.typ))
  in
  loop 0 declaration.arguments values
let compound_term (term : Checked.term) =
  match term.source with
  | Syntax.Compound _ -> true
  | Syntax.Atom _ | Syntax.Variable _ | Syntax.Integer_literal _
  | Syntax.String_literal _ -> false
let first_compound_in_atom (atom : Checked.atom) =
  List.find_opt compound_term atom.arguments
let check_compounds program =
  let atoms = function
    | Checked.Predicate _ -> []
    | Checked.Fact atom -> [ atom ]
    | Checked.Rule rule -> rule.head :: List.map (fun (g : Checked.goal) -> g.atom) rule.body
    | Checked.Query q -> List.map (fun (g : Checked.goal) -> g.atom) q.goals
  in
  List.find_map
    (fun (s : Checked.statement) ->
      List.find_map
        (fun atom ->
          Option.map (fun (t : Checked.term) -> t.span) (first_compound_in_atom atom))
        (atoms s.form))
    program
let check_query program =
  List.find_map
    (fun (statement : Checked.statement) ->
      match statement.form with
      | Checked.Query query -> Some query.span
      | Checked.Predicate _ | Checked.Fact _ | Checked.Rule _ -> None)
    program
let check_negation analysis =
  List.find_map
    (fun (rule : Planner.rule_plan) ->
      List.find_map
        (fun (goal : Planner.scheduled_goal) ->
          if goal.goal.negated then Some goal.goal.span else None)
        rule.goals)
    analysis.Planner.rules
let check_recursion analysis =
  List.find_map
    (fun (predicate : Planner.predicate_plan) ->
      match predicate.recursion with
      | Planner.Positive_recursion_deferred -> Some predicate.declaration_span
      | Planner.Acyclic -> None)
    analysis.Planner.predicates
let bag_rule_head_span program (rule : Planner.rule_plan) =
  match declaration_for_name (declarations program) rule.head.predicate with
  | Some declaration when declaration.multiplicity = Checked.Bag ->
      Some
        (match declaration.source.multiplicity with
        | Some annotation -> annotation.span
        | None -> declaration.span)
  | Some _ -> None
  | None -> Some rule.head.span
let check_bag_rule_head program analysis =
  List.find_map (bag_rule_head_span program) analysis.Planner.rules
let source_rows declaration (catalog : Fact_catalog.predicate_catalog) =
  let rec loop acc = function
    | [] -> Ok (List.rev acc)
    | (entry : Fact_catalog.admitted_row) :: rest ->
        if not (String.equal entry.predicate declaration.Checked.name) then
          error "CLOG-E2610" entry.span
            (Printf.sprintf
               "source row predicate `%s` does not match relation `%s`"
               entry.predicate declaration.name)
        else
          let* () =
            validate_tuple declaration entry.span "source row tuple" entry.values
          in
          loop
            ({
               id = entry.id;
               predicate = entry.predicate;
               values = entry.values;
               proof =
                 Source_fact
                   {
                     predicate = entry.predicate;
                     row_id = entry.id;
                     span = entry.span;
                   };
               discarded_derivations = [];
             }
             :: acc)
            rest
  in
  loop [] catalog.admitted_rows
let external_rows declaration
    (external_relation : Cardano_relations.external_relation) =
  let rec loop acc = function
    | [] -> Ok (List.rev acc)
    | (entry : Cardano_relations.external_row) :: rest ->
        let* () =
          validate_tuple declaration declaration.span "external row tuple"
            [ entry.value ]
        in
        loop
          ({
             id = entry.id;
             predicate = declaration.name;
             values = [ entry.value ];
             proof =
               External_signatory
                 { row_id = entry.id; fixture_index = entry.origin.fixture_index };
             discarded_derivations = [];
           }
           :: acc)
          rest
  in
  loop [] external_relation.rows
let relation_for declaration catalog external_relation =
  let* rows = source_rows declaration catalog in
  if String.equal declaration.Checked.name "tx_signatory" then
    let* external_values = external_rows declaration external_relation in
    Ok { declaration; rows = rows @ external_values }
  else Ok { declaration; rows }
let build_relations cardano =
  let catalogs = cardano.Cardano_relations.planner.Planner.catalog.predicates in
  let catalog_for name =
    List.find_opt
      (fun (catalog : Fact_catalog.predicate_catalog) ->
        String.equal catalog.predicate name)
      catalogs
  in
  let rec loop acc = function
    | [] -> Ok (List.rev acc)
    | declaration :: rest -> (
        match catalog_for declaration.Checked.name with
        | None ->
            error "CLOG-E2609" declaration.span
              (Printf.sprintf "missing extensional catalog for `%s`" declaration.name)
        | Some catalog ->
            let* relation =
              relation_for declaration catalog cardano.signatories
            in
            loop (relation :: acc) rest)
  in
  loop [] (declarations cardano.checked_program)
let limitations =
  {
    extensional_tables = Supported;
    positive_rule_execution = Supported;
    source_query_execution = Deferred;
    negation = Deferred;
    recursion = Deferred;
    compound_terms = Deferred;
    call_determinism = Supported;
    aggregates = Deferred;
    script_context_decoding = Deferred;
    residual_uplc_lowering = Deferred;
  }
let sorted_keys substitution =
  List.map fst (List.sort (fun (left, _) (right, _) -> String.compare left right) substitution)
let ensure_binding_state span phase expected substitution =
  if sorted_keys substitution = expected then Ok ()
  else
    error "CLOG-E2611" span
      (Printf.sprintf
         "%s substitution keys [%s] do not equal planner binding state [%s]"
         phase (String.concat "," (sorted_keys substitution))
         (String.concat "," expected))
let find_binding name substitution =
  List.find_opt (fun (bound_name, _) -> String.equal bound_name name) substitution
let bind name value substitution =
  let rec insert acc = function
    | [] -> List.rev ((name, value) :: acc)
    | ((bound_name, _) as item) :: rest ->
        let comparison = String.compare name bound_name in
        if comparison = 0 then List.rev_append acc ((name, value) :: rest)
        else if comparison < 0 then List.rev_append acc ((name, value) :: item :: rest)
        else insert (item :: acc) rest
  in
  insert [] substitution
let literal_value (term : Checked.term) =
  match (term.typ, term.source) with
  | Checked.Integer, Syntax.Integer_literal value -> Ok (Fact_catalog.Integer value)
  | Checked.String, Syntax.String_literal value -> Ok (Fact_catalog.String value)
  | Checked.Named type_name, Syntax.Atom atom ->
      Ok (Fact_catalog.Named { type_name; atom })
  | _ ->
      error "CLOG-E2613" term.span
        "checked literal does not have the exact declared tagged type"
let unify_term (term : Checked.term) row_value substitution =
  if not (type_matches term.typ row_value) then
    error "CLOG-E2612" term.span
      (Printf.sprintf "row value %s does not have goal type %s"
         (Fact_catalog.string_of_value row_value)
         (Checked.string_of_typ term.typ))
  else
    match term.source with
    | Syntax.Compound _ ->
        error "CLOG-E2604" term.span "Compound terms are unsupported"
    | Syntax.Variable name -> (
        match find_binding name substitution with
        | None -> Ok (Some (bind name row_value substitution))
        | Some (_, previous) ->
            if value_equal previous row_value then Ok (Some substitution)
            else Ok None)
    | Syntax.Integer_literal _ | Syntax.String_literal _ | Syntax.Atom _ ->
        let* expected = literal_value term in
        if value_equal expected row_value then Ok (Some substitution)
        else Ok None
let unify_goal declaration (goal : Checked.goal) (row : row) substitution =
  let* () =
    validate_tuple declaration goal.span "goal row tuple" row.values
  in
  let rec loop (arguments : Checked.declaration_argument list)
      (terms : Checked.term list) (values : Fact_catalog.value list)
      substitution =
    match (arguments, terms, values) with
    | [], [], [] -> Ok (Some substitution)
    | argument :: arguments, term :: terms, value :: values ->
        if argument.Checked.typ <> term.typ then
          error "CLOG-E2612" term.span
            "checked goal term type does not match its declared relation column"
        else
          let* result = unify_term term value substitution in
          (match result with
          | None -> Ok None
          | Some substitution ->
              loop arguments terms values substitution)
    | [], [], _ :: _
    | [], _ :: _, _
    | _ :: _, [], _
    | _ :: _, _ :: _, [] ->
        error "CLOG-E2612" goal.span
          "checked goal and relation row have inconsistent arity"
  in
  loop declaration.arguments goal.atom.arguments row.values substitution
let head_value substitution (term : Checked.term) =
  match term.source with
  | Syntax.Variable name -> (
      match find_binding name substitution with
      | Some (_, value) -> Ok value
      | None ->
          error "CLOG-E2613" term.span
            (Printf.sprintf "head variable `%s` was not executed" name))
  | Syntax.Integer_literal _ | Syntax.String_literal _ | Syntax.Atom _
  | Syntax.Compound _ -> literal_value term
let execute_rule relations (rule : Planner.rule_plan) =
  let* head_relation =
    match declaration_for_relation relations rule.head.predicate with
    | Some relation -> Ok relation
    | None ->
        error "CLOG-E2614" rule.head.span
          (Printf.sprintf "rule head refers to unknown relation `%s`"
             rule.head.predicate)
  in
  let scheduled =
    List.mapi (fun scheduled_index goal -> (scheduled_index, goal)) rule.goals
  in
  let rec goal_steps states = function
    | [] -> Ok states
    | (scheduled_index, (goal : Planner.scheduled_goal)) :: rest ->
        let rec states_for acc = function
          | [] -> Ok (List.rev acc)
          | (substitution, witnesses, input_row_ids) :: remaining ->
              let* () =
                ensure_binding_state goal.goal.span "before goal"
                  goal.binding_before substitution
              in
              let* relation =
                match declaration_for_relation relations goal.goal.atom.predicate with
                | Some relation -> Ok relation
                | None ->
                    error "CLOG-E2614" goal.goal.span
                      (Printf.sprintf "goal refers to unknown relation `%s`"
                         goal.goal.atom.predicate)
              in
              let rec rows_for matches = function
                | [] -> Ok (List.rev matches)
                | (row : row) :: rows ->
                    let* unified =
                      unify_goal relation.declaration goal.goal row substitution
                    in
                    let* matches =
                      match unified with
                      | None -> Ok matches
                      | Some substitution ->
                          let* () =
                            ensure_binding_state goal.goal.span "after goal"
                              goal.binding_after substitution
                          in
                          let witness =
                            {
                              scheduled_index;
                              source_index = goal.source_index;
                              goal_span = goal.goal.span;
                              predicate = goal.goal.atom.predicate;
                              row_id = row.id;
                              proof = row.proof;
                            }
                          in
                          Ok
                            ((substitution, witness :: witnesses,
                              row.id :: input_row_ids)
                             :: matches)
                    in
                    rows_for matches rows
              in
              let* matched = rows_for [] relation.rows in
              states_for (List.rev_append matched acc) remaining
        in
        let* next = states_for [] states in
        goal_steps next rest
  in
  let* states = goal_steps [ ([], [], []) ] scheduled in
  let rec derivations acc = function
    | [] -> Ok (List.rev acc)
    | (substitution, witnesses, _input_row_ids) :: rest ->
        let* () =
          ensure_binding_state rule.head.span "after goals"
            (match List.rev rule.goals with
            | [] -> []
            | goal :: _ -> goal.binding_after)
            substitution
        in
        let rec head_values values = function
          | [] -> Ok (List.rev values)
          | term :: terms ->
              let* value = head_value substitution term in
              head_values (value :: values) terms
        in
        let* values = head_values [] rule.head.arguments in
        let* () =
          validate_tuple ~code:"CLOG-E2613" head_relation.declaration
            rule.head.span "rule head tuple" values
        in
        let proof =
          Rule_application
            {
              predicate = rule.head.predicate;
              rule_span = rule.span;
              goals = List.rev witnesses;
            }
        in
        derivations ({ values; proof } :: acc) rest
  in
  derivations [] states
let compare_position left right =
  let filename = String.compare left.Syntax.filename right.Syntax.filename in
  if filename <> 0 then filename
  else
    let line = Int.compare left.Syntax.line right.Syntax.line in
    if line <> 0 then line else Int.compare left.Syntax.column right.Syntax.column
let compare_span left right =
  let start = compare_position left.Syntax.start_pos right.Syntax.start_pos in
  if start <> 0 then start else compare_position left.Syntax.end_pos right.Syntax.end_pos
let sorted_rules analysis rules =
  let plan_for name =
    List.find_opt
      (fun (predicate : Planner.predicate_plan) -> String.equal predicate.name name)
      analysis.Planner.predicates
  in
  let rec decorate acc = function
    | [] ->
        Ok
          (List.sort
             (fun ((left_rule : Planner.rule_plan),
                   (left_plan : Planner.predicate_plan))
                  ((right_rule : Planner.rule_plan),
                   (right_plan : Planner.predicate_plan)) ->
               let stratum = Int.compare left_plan.Planner.stratum right_plan.stratum in
               if stratum <> 0 then stratum
               else
                 let name = String.compare left_rule.head.predicate right_rule.head.predicate in
                 if name <> 0 then name else compare_span left_rule.span right_rule.span)
             acc
           |> List.map fst)
    | (rule : Planner.rule_plan) :: rest -> (
        match plan_for rule.head.predicate with
        | Some predicate -> decorate ((rule, predicate) :: acc) rest
        | None ->
            error "CLOG-E2614" rule.head.span
              (Printf.sprintf "planner has no predicate plan for `%s`"
                 rule.head.predicate))
  in
  decorate [] rules
let encoded_component value =
  let hex_digit value =
    Char.escaped
      (if value < 10 then Char.chr (Char.code '0' + value)
       else Char.chr (Char.code 'a' + value - 10))
  in
  let buffer = Buffer.create (String.length value * 2) in
  String.iter
    (fun character ->
      let code = Char.code character in
      Buffer.add_string buffer (hex_digit (code lsr 4));
      Buffer.add_string buffer (hex_digit (code land 0xf)))
    value;
  Printf.sprintf "%d:%s" (String.length value) (Buffer.contents buffer)
let derived_row_id predicate values =
  Printf.sprintf "derived:%s:tuple=%s" (encoded_component predicate)
    (Fact_catalog.string_of_tuple values)
let proof_derivation_identity = function
  | Rule_application { rule_span; goals; _ } ->
      Some
        ("rule-span=" ^ Syntax.string_of_span rule_span ^ ":inputs="
       ^ String.concat "," (List.map (fun goal -> goal.row_id) goals))
  | Source_fact _ | External_signatory _ -> None
let update_relation name update relations =
  let rec loop before = function
    | [] ->
        error "CLOG-E2614" default_span
          (Printf.sprintf "relation `%s` is missing from executor state" name)
    | relation :: rest when String.equal relation.declaration.name name ->
        let* relation = update relation in
        Ok (List.rev_append before (relation :: rest))
    | relation :: rest -> loop (relation :: before) rest
  in
  loop [] relations
let add_derivation analysis relations (rule : Planner.rule_plan)
    (derivation : derivation) =
  let* relation =
    match declaration_for_relation relations rule.head.predicate with
    | Some relation -> Ok relation
    | None ->
        error "CLOG-E2614" rule.head.span
          (Printf.sprintf "cannot add row to unknown relation `%s`"
             rule.head.predicate)
  in
  let* () =
    validate_tuple ~code:"CLOG-E2613" relation.declaration rule.head.span
      "rule head tuple" derivation.values
  in
  match
    List.find_opt
      (fun (row : row) -> tuple_equal row.values derivation.values)
      relation.rows
  with
  | None ->
      let* predicate_plan =
        match plan_for analysis rule.head.predicate with
        | Some predicate -> Ok predicate
        | None ->
            error "CLOG-E2614" rule.head.span
              (Printf.sprintf "planner has no bound for `%s`" rule.head.predicate)
      in
      let count = Z.of_int (List.length relation.rows) in
      let next_count = Z.add count Z.one in
      if Z.compare next_count predicate_plan.finite_bound > 0 then
        error "CLOG-E2615" rule.head.span
          (Printf.sprintf
             "finite bound for derived predicate `%s` exceeded at row %s (bound %s)"
             rule.head.predicate (Z.to_string next_count)
             (Z.to_string predicate_plan.finite_bound))
      else
        let row =
          {
            id = derived_row_id rule.head.predicate derivation.values;
            predicate = rule.head.predicate;
            values = derivation.values;
            proof = derivation.proof;
            discarded_derivations = [];
          }
        in
        let* relations =
          update_relation rule.head.predicate
            (fun relation -> Ok { relation with rows = relation.rows @ [ row ] })
            relations
        in
        Ok (relations, true)
  | Some existing ->
      let identity = proof_derivation_identity derivation.proof in
      let already_recorded =
        match identity with
        | None -> true
        | Some identity ->
            let primary = proof_derivation_identity existing.proof in
            primary = Some identity
            ||
            List.exists
              (fun proof -> proof_derivation_identity proof = Some identity)
              existing.discarded_derivations
      in
      if already_recorded then Ok (relations, false)
      else
        let* relations =
          update_relation rule.head.predicate
            (fun relation ->
              let rows =
                List.map
                  (fun row ->
                    if String.equal row.id existing.id then
                      {
                        row with
                        discarded_derivations =
                          row.discarded_derivations @ [ derivation.proof ];
                      }
                    else row)
                  relation.rows
              in
              Ok { relation with rows })
            relations
        in
        Ok (relations, false)
let run_rules analysis relations rules =
  let rec pass relations =
    let rec one_rule relations new_row = function
      | [] ->
          if new_row then pass relations else Ok relations
      | rule :: rest ->
          let* derivations = execute_rule relations rule in
          let rec one_derivation relations new_row = function
            | [] -> one_rule relations new_row rest
            | derivation :: derivations ->
                let* relations, derived =
                  add_derivation analysis relations rule derivation
                in
                one_derivation relations (new_row || derived) derivations
          in
          one_derivation relations new_row derivations
    in
    one_rule relations false rules
  in
  pass relations
(* Observed-call determinism validation (post-fixpoint replay). For every
   scheduled goal reached from an incoming substitution, the typed In-key is
   built, matching rows counted, and the declared determinism enforced:
   Det=exactly 1, Semidet≤1, Multi≥1, Nondet=any. A violation is a located
   CLOG-E2616. Only concrete observed call keys are checked; never observed
   predicates and general Mercury totality remain Deferred. *)
let input_key (declaration : Checked.declaration) span values =
  let* () = validate_tuple declaration span "relation row tuple" values in
  let rec loop arguments values acc =
    match (arguments, values) with
    | [], [] -> Ok (List.rev acc)
    | argument :: arguments, value :: values ->
        let acc =
          match argument.Checked.mode with
          | Checked.In -> value :: acc
          | Checked.Out -> acc
        in
        loop arguments values acc
    | [], _ :: _ | _ :: _, [] ->
        error "CLOG-E2610" span "relation row has inconsistent arity"
  in
  loop declaration.arguments values []
let goal_in_key subst (goal : Checked.goal)
    (declaration : Checked.declaration) =
  let rec loop (arguments : Checked.declaration_argument list)
      (terms : Checked.term list) acc =
    match (arguments, terms) with
    | [], [] -> Ok (List.rev acc)
    | argument :: arguments, term :: terms ->
        if argument.Checked.typ <> term.typ then
          error "CLOG-E2612" term.span
            "checked goal term type does not match its declared relation column"
        else
          (match argument.Checked.mode with
          | Checked.Out -> loop arguments terms acc
          | Checked.In ->
              let* value =
                match term.source with
                | Syntax.Variable name -> (
                    match find_binding name subst with
                    | Some (_, value) -> Ok value
                    | None ->
                        error "CLOG-E2611" term.span
                          (Printf.sprintf
                             "scheduled input variable `%s` is not bound" name))
                | Syntax.Integer_literal _ | Syntax.String_literal _
                | Syntax.Atom _ | Syntax.Compound _ -> literal_value term
              in
              if type_matches argument.typ value then
                loop arguments terms (value :: acc)
              else
                error "CLOG-E2612" term.span
                  "scheduled input value has the wrong tagged type")
    | [], _ :: _ | _ :: _, [] ->
        error "CLOG-E2612" goal.span
          "checked goal and relation declaration have inconsistent arity"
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
(* Count matching admitted rows for a typed In-key. *)
let count_key_matches (relation : relation) key span =
  let key_len = List.length key in
  let rec loop (count : Z.t) (rows : row list) =
    match rows with
    | [] -> Ok count
    | (row : row) :: rest ->
        let* row_in = input_key relation.declaration span row.values in
        let count =
          if List.length row_in = key_len && tuple_equal row_in key then
            Z.add count Z.one
          else count
        in
        loop count rest
  in
  loop Z.zero relation.rows
(* Replay scheduled goals over the stable tables. For each goal reached from
   an incoming substitution, record a call check for the concrete observed
   key and recurse into the matched substitutions. *)
let replay_goal relations (goal : Planner.scheduled_goal) subst =
  let* relation =
    match declaration_for_relation relations goal.goal.atom.predicate with
    | Some relation -> Ok relation
    | None ->
        error "CLOG-E2614" goal.goal.span
          (Printf.sprintf "goal refers to unknown relation `%s`"
             goal.goal.atom.predicate)
  in
  let* () =
    ensure_binding_state goal.goal.span "before goal (replay)"
      goal.binding_before subst
  in
  let* key = goal_in_key subst goal.goal relation.declaration in
  let* count = count_key_matches relation key goal.goal.span in
  let passed = determinism_passes relation.declaration.determinism count in
  let check =
    {
      predicate = goal.goal.atom.predicate;
      determinism = relation.declaration.determinism;
      goal_span = goal.goal.span;
      inputs = key;
      match_count = count;
      passed;
    }
  in
  if not passed then
    error "CLOG-E2616" goal.goal.span
      (Printf.sprintf
         "observed call to `%s` (%s) matched %s rows for key %s; declared \
          determinism %s requires %s"
         goal.goal.atom.predicate
         (Checked.string_of_determinism relation.declaration.determinism)
         (Z.to_string count)
         (Fact_catalog.string_of_tuple key)
         (Checked.string_of_determinism relation.declaration.determinism)
         (determinism_expectation relation.declaration.determinism))
  else
    let rec matched acc = function
      | [] -> Ok (List.rev acc)
      | (row : row) :: rows ->
          let* unified =
            unify_goal relation.declaration goal.goal row subst
          in
          (match unified with
          | None -> matched acc rows
          | Some next_subst ->
              let* () =
                ensure_binding_state goal.goal.span "after goal (replay)"
                  goal.binding_after next_subst
              in
              matched (next_subst :: acc) rows)
    in
    let* substitutions = matched [] relation.rows in
    Ok (check, substitutions)
let rec replay_goals relations checks substs remaining =
  match remaining with
  | [] -> Ok checks
  | goal :: rest ->
      let rec each checks = function
        | [] -> Ok checks
        | subst :: substs ->
            let* check, matched = replay_goal relations goal subst in
            let* checks = replay_goals relations (check :: checks) matched rest in
            each checks substs
      in
      each checks substs
let collect_call_checks relations (rules : Planner.rule_plan list) =
  let rec loop acc = function
    | [] -> Ok (List.rev acc)
    | (rule : Planner.rule_plan) :: rest ->
        let* checks = replay_goals relations [] [ [] ] rule.goals in
        loop (List.rev_append checks acc) rest
  in
  let* checks = loop [] rules in
  let rec dedup seen = function
    | [] -> List.rev seen
    | (check : call_check) :: rest ->
        let duplicate =
          List.exists
            (fun (other : call_check) ->
              String.equal check.predicate other.predicate
              && compare_span check.goal_span other.goal_span = 0
              && tuple_equal check.inputs other.inputs)
            seen
        in
        if duplicate then dedup seen rest else dedup (check :: seen) rest
  in
  Ok (dedup [] checks)
let execute cardano =
  let analysis = cardano.Cardano_relations.planner in
  match check_query cardano.checked_program with
  | Some span -> error "CLOG-E2601" span "source Query execution is unsupported"
  | None -> (
      match check_negation analysis with
      | Some span -> error "CLOG-E2602" span "negated scheduled goals are unsupported"
      | None -> (
          match check_recursion analysis with
          | Some span -> error "CLOG-E2603" span "positive recursion is deferred"
          | None -> (
              match check_compounds cardano.checked_program with
              | Some span -> error "CLOG-E2604" span "Compound terms are unsupported"
              | None -> (
                  match check_bag_rule_head cardano.checked_program analysis with
                  | Some span ->
                      error "CLOG-E2605" span
                        "rule execution for Bag predicates is unsupported"
                  | None ->
                      let* relations = build_relations cardano in
                      let* rules = sorted_rules analysis analysis.rules in
                      let* relations = run_rules analysis relations rules in
                      let* call_checks = collect_call_checks relations rules in
                      Ok
                        {
                          analysis;
                          cardano_analysis = cardano;
                          relations;
                          call_checks;
                          limitations;
                        }))))
let lookup_by_inputs result ~predicate ~inputs =
  match declaration_for_relation result.relations predicate with
  | None -> error "CLOG-E2606" default_span
      (Printf.sprintf "unknown relation `%s`" predicate)
  | Some relation ->
      let expected =
        List.filter_map
          (fun (argument : Checked.declaration_argument) ->
            match argument.mode with Checked.In -> Some argument.typ | Checked.Out -> None)
          relation.declaration.arguments
      in
      if List.length expected <> List.length inputs then
        error "CLOG-E2607" relation.declaration.span
          (Printf.sprintf "relation `%s` expects %d input values, found %d"
             predicate (List.length expected) (List.length inputs))
      else
        let rec types expected inputs =
          match (expected, inputs) with
          | [], [] -> Ok ()
          | typ :: expected, value :: inputs ->
              if type_matches typ value then types expected inputs
              else
                error "CLOG-E2608" relation.declaration.span
                  (Printf.sprintf "input for `%s` has type %s, expected %s"
                     predicate (Fact_catalog.string_of_value value)
                     (Checked.string_of_typ typ))
          | [], _ :: _ | _ :: _, [] ->
              error "CLOG-E2607" relation.declaration.span
                "lookup input tuple has inconsistent arity"
        in
        let* () = types expected inputs in
        let rec rows_for acc = function
          | [] -> Ok (List.rev acc)
          | (row : row) :: rows ->
              let* row_inputs =
                input_key relation.declaration relation.declaration.span row.values
              in
              let acc = if tuple_equal row_inputs inputs then row :: acc else acc in
              rows_for acc rows
        in
        rows_for [] relation.rows
let span_str = Syntax.string_of_span
let proof_name = function
  | Source_fact { row_id; _ } -> "source:" ^ row_id
  | External_signatory { row_id; fixture_index } ->
      Printf.sprintf "external:%s:index=%s" row_id (Z.to_string fixture_index)
  | Rule_application { predicate; rule_span; _ } ->
      Printf.sprintf "rule:%s:%s" predicate (span_str rule_span)
let rec explain_proof indent proof =
  let p = String.make indent ' ' in
  match proof with
  | Source_fact { predicate; row_id; span } ->
      [ Printf.sprintf "%ssource-proof predicate=%s row_id=%s span=%s" p predicate
          row_id (span_str span) ]
  | External_signatory { row_id; fixture_index } ->
      [ Printf.sprintf "%sexternal-proof row_id=%s fixture_index=%s" p row_id
          (Z.to_string fixture_index) ]
  | Rule_application { predicate; rule_span; goals } ->
      Printf.sprintf "%srule-proof predicate=%s rule_span=%s" p predicate
        (span_str rule_span)
      :: List.concat_map
           (fun (g : goal_witness) ->
             Printf.sprintf
               "%s  goal scheduled_index=%d source_index=%d predicate=%s row_id=%s span=%s"
               p g.scheduled_index g.source_index g.predicate g.row_id
               (span_str g.goal_span)
             :: explain_proof (indent + 4) g.proof)
           goals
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
            Printf.sprintf "relation %s row id=%s tuple=%s primary=%s discarded_derivations=%d"
              relation.declaration.name row.id
              (Fact_catalog.string_of_tuple row.values) (proof_name row.proof)
              (List.length row.discarded_derivations)
            :: explain_proof 2 row.proof
            @ List.concat
                (List.mapi
                   (fun i proof ->
                     Printf.sprintf "  discarded_derivation index=%d" i
                     :: explain_proof 4 proof)
                   row.discarded_derivations))
          relation.rows)
      result.relations
  in
  let call_checks =
    List.map
      (fun (c : call_check) ->
        Printf.sprintf "call-check predicate=%s determinism=%s inputs=%s match_count=%s passed=%b span=%s"
          c.predicate (Checked.string_of_determinism c.determinism)
          (Fact_catalog.string_of_tuple c.inputs) (Z.to_string c.match_count)
          c.passed (span_str c.goal_span))
      result.call_checks
  in
  String.concat "\n"
    ([ "cardalog reference executor C4b";
       "planner-scheduled positive Set rule execution Supported";
       "observed-call determinism validation Supported";
       "cardano_analysis retained; Planner available as cardano_analysis.planner";
       "source, external, and derived provenance rendered recursively";
       "call determinism validated only for observed calls; general Mercury totality Deferred";
       "source Query execution Deferred";
       "negation Deferred";
       "recursion Deferred";
       "Compound terms Deferred" ]
    @ bounds @ rows @ call_checks)
