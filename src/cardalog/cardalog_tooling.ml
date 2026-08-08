module J = Yojson.Safe
module Backend = Cabol_backend

let field name value = (name, value)
let obj fields = `Assoc fields
let list values = `List values
let str value = `String value
let bool value = `Bool value
let int value = `Int value
let z value = `Intlit (Z.to_string value)
let null = `Null

let position_json (position : Syntax.position) =
  obj [ field "filename" (str position.filename); field "line" (int position.line);
        field "column" (int position.column) ]

let span_json (span : Syntax.span) =
  obj [ field "start" (position_json span.start_pos);
        field "end" (position_json span.end_pos) ]

let loc_json (loc : Cabol_common.Ast.loc) =
  obj [ field "filename" (str loc.filename); field "start_line" (int loc.line_start);
        field "end_line" (int loc.line_end); field "start_column" (int loc.col_start);
        field "end_column" (int loc.col_end) ]

let type_json = function
  | Checked.Integer -> str "integer"
  | Checked.String -> str "string"
  | Checked.Named name -> obj [ field "kind" (str "named"); field "name" (str name) ]

let mode_json mode = str (Checked.string_of_mode mode)
let determinism_json value = str (Checked.string_of_determinism value)
let multiplicity_json value = str (Fact_catalog.multiplicity_name value)

let rec term_json (term : Checked.term) =
  let kind, value =
    match term.source with
    | Syntax.Atom name -> "atom", str name
    | Syntax.Variable name -> "variable", str name
    | Syntax.Integer_literal value -> "integer", z value
    | Syntax.String_literal value -> "string", str value
    | Syntax.Compound { name; arguments } ->
        "compound", obj [ field "name" (str name.node);
                           field "arguments" (list (List.map term_loc_json arguments)) ]
  in
  obj [ field "kind" (str kind); field "value" value; field "type" (type_json term.typ);
        field "span" (span_json term.span) ]

and term_loc_json (term : Syntax.term Syntax.located) =
  obj [ field "term" (syntax_term_json term.node); field "span" (span_json term.span) ]

and syntax_term_json = function
  | Syntax.Atom name -> obj [ field "kind" (str "atom"); field "name" (str name) ]
  | Syntax.Variable name -> obj [ field "kind" (str "variable"); field "name" (str name) ]
  | Syntax.Integer_literal value -> obj [ field "kind" (str "integer"); field "value" (z value) ]
  | Syntax.String_literal value -> obj [ field "kind" (str "string"); field "value" (str value) ]
  | Syntax.Compound { name; arguments } ->
      obj [ field "kind" (str "compound"); field "name" (str name.node);
            field "arguments" (list (List.map term_loc_json arguments)) ]

let atom_json (atom : Checked.atom) =
  obj [ field "predicate" (str atom.predicate);
        field "arguments" (list (List.map term_json atom.arguments));
        field "span" (span_json atom.span) ]

let declaration_json (declaration : Checked.declaration) =
  (* The source argument has a type/mode node rather than a term. Keep its
     exact typed fields separately; the enclosing declaration retains the
     declaration span and all argument spans. *)
  let argument_json (argument : Checked.declaration_argument) =
    obj [ field "type" (type_json argument.typ); field "mode" (mode_json argument.mode);
          field "span" (span_json argument.span);
          field "source_type_span" (span_json argument.source.typ.span);
          field "source_mode_span" (span_json argument.source.mode.span) ]
  in
  obj [ field "name" (str declaration.name);
        field "arguments" (list (List.map argument_json declaration.arguments));
        field "determinism" (determinism_json declaration.determinism);
        field "multiplicity" (multiplicity_json declaration.multiplicity);
        field "span" (span_json declaration.span) ]

let aggregate_json (aggregate : Checked.aggregate) =
  match aggregate with
  | Checked.Count { source = _source; span; result } ->
      obj [ field "kind" (str "count"); field "result" (term_json result);
            field "source" (str "count"); field "span" (span_json span) ]
  | Checked.Sum { source = _source; span; value; result } ->
      obj [ field "kind" (str "sum"); field "value" (term_json value);
            field "result" (term_json result); field "source" (str "sum");
            field "span" (span_json span) ]

let comparison_json (comparison : Checked.comparison) =
  obj [ field "kind" (str "comparison"); field "left" (term_json comparison.left);
        field "operator" (str (Syntax.string_of_comparison_operator comparison.operator));
        field "right" (term_json comparison.right); field "span" (span_json comparison.span) ]

let checked_goal_json (goal : Checked.goal) =
  obj [ field "predicate" (str goal.atom.predicate); field "negated" (bool goal.negated);
        field "atom" (atom_json goal.atom);
        field "aggregate" (match goal.aggregate with None -> null | Some a -> aggregate_json a);
        field "comparison" (match goal.comparison with None -> null | Some c -> comparison_json c);
        field "binding_before" (list (List.map str goal.binding_before));
        field "binding_after" (list (List.map str goal.binding_after));
        field "span" (span_json goal.span) ]

let checked_rule_json (rule : Checked.rule) =
  obj [ field "head" (atom_json rule.head);
        field "body" (list (List.map checked_goal_json rule.body));
        field "span" (span_json rule.span) ]

let checked_facts_rules (program : Checked.program) =
  let facts, rules, queries =
    List.fold_left
      (fun (facts, rules, queries) (statement : Checked.statement) ->
        match statement.form with
        | Checked.Fact fact -> fact :: facts, rules, queries
        | Checked.Rule rule -> facts, rule :: rules, queries
        | Checked.Query query -> facts, rules, query :: queries
        | Checked.Predicate _ -> facts, rules, queries)
      ([], [], []) program
  in
  list (List.rev_map atom_json facts),
  list (List.rev_map checked_rule_json rules),
  list (List.rev_map (fun (query : Checked.query) ->
    obj [ field "goal_count" (int (List.length query.goals));
          field "span" (span_json query.span) ]) queries)

(* This is deliberately semantic: source locations are omitted so the input
   file may be a temporary copy while the canonical plan keeps its retained
   module filename. Exact source bytes are checked independently. Do not use
   [syntax_term_json] here: its compound branch intentionally retains the
   located children needed by the evidence report. *)
let rec semantic_syntax_term_json = function
  | Syntax.Atom name -> obj [ field "kind" (str "atom"); field "name" (str name) ]
  | Syntax.Variable name -> obj [ field "kind" (str "variable"); field "name" (str name) ]
  | Syntax.Integer_literal value -> obj [ field "kind" (str "integer"); field "value" (z value) ]
  | Syntax.String_literal value -> obj [ field "kind" (str "string"); field "value" (str value) ]
  | Syntax.Compound { name; arguments } ->
      obj [ field "kind" (str "compound"); field "name" (str name.node);
            field "arguments" (list (List.map (fun (argument : Syntax.term Syntax.located) ->
              semantic_syntax_term_json argument.node) arguments)) ]

let semantic_term_json (term : Checked.term) =
  obj [ field "term" (semantic_syntax_term_json term.source); field "type" (type_json term.typ) ]

let semantic_atom_json (atom : Checked.atom) =
  obj [ field "predicate" (str atom.predicate);
        field "arguments" (list (List.map semantic_term_json atom.arguments)) ]

let semantic_goal_json (goal : Checked.goal) =
  obj [ field "negated" (bool goal.negated); field "atom" (semantic_atom_json goal.atom);
        field "binding_before" (list (List.map str goal.binding_before));
        field "binding_after" (list (List.map str goal.binding_after));
        field "aggregate" (match goal.aggregate with
          | None -> null
          | Some (Checked.Count { result; _ }) -> obj [ field "kind" (str "count"); field "result" (semantic_term_json result) ]
          | Some (Checked.Sum { value; result; _ }) -> obj [ field "kind" (str "sum"); field "value" (semantic_term_json value); field "result" (semantic_term_json result) ]);
        field "comparison" (match goal.comparison with
          | None -> null
          | Some comparison -> obj [ field "left" (semantic_term_json comparison.left);
                                    field "operator" (str (Syntax.string_of_comparison_operator comparison.operator));
                                    field "right" (semantic_term_json comparison.right) ]) ]

let semantic_rule_json (rule : Checked.rule) =
  obj [ field "head" (semantic_atom_json rule.head);
        field "body" (list (List.map semantic_goal_json rule.body)) ]

let semantic_query_json (query : Checked.query) =
  obj [ field "goals" (list (List.map semantic_goal_json query.goals)) ]

let semantic_checked_program program =
  let declarations, facts, rules, queries =
    List.fold_left
      (fun (declarations, facts, rules, queries) (statement : Checked.statement) ->
        match statement.form with
        | Checked.Predicate declaration ->
            let args = List.map (fun (argument : Checked.declaration_argument) ->
              obj [ field "type" (type_json argument.typ); field "mode" (mode_json argument.mode) ])
              declaration.arguments
            in
            (obj [ field "name" (str declaration.name); field "arguments" (list args);
                   field "determinism" (determinism_json declaration.determinism);
                   field "multiplicity" (multiplicity_json declaration.multiplicity) ] :: declarations,
             facts, rules, queries)
        | Checked.Fact atom -> declarations, semantic_atom_json atom :: facts, rules, queries
        | Checked.Rule rule -> declarations, facts, semantic_rule_json rule :: rules, queries
        | Checked.Query query -> declarations, facts, rules, semantic_query_json query :: queries)
      ([], [], [], []) program
  in
  J.to_string (obj [ field "declarations" (list (List.rev declarations));
                     field "facts" (list (List.rev facts));
                     field "rules" (list (List.rev rules));
                     field "queries" (list (List.rev queries)) ])

let checked_program_json program =
  let declarations, facts, rules, queries =
    List.fold_left
      (fun (declarations, facts, rules, queries) (statement : Checked.statement) ->
        match statement.form with
        | Checked.Predicate declaration -> declaration_json declaration :: declarations, facts, rules, queries
        | Checked.Fact fact -> declarations, atom_json fact :: facts, rules, queries
        | Checked.Rule rule -> declarations, facts, checked_rule_json rule :: rules, queries
        | Checked.Query query -> declarations, facts, rules,
            obj [ field "goal_count" (int (List.length query.goals)); field "span" (span_json query.span) ] :: queries)
      ([], [], [], []) program
  in
  obj [ field "declarations" (list (List.rev declarations));
        field "facts" (list (List.rev facts)); field "rules" (list (List.rev rules));
        field "queries" (list (List.rev queries)) ]

let polarity_json = function
  | Planner.Positive -> str "positive"
  | Planner.Negative -> str "negative"

let recursion_json = function
  | Planner.Acyclic -> str "acyclic"
  | Planner.Positive_recursion_deferred -> str "positive_recursion_deferred"

let operation_json (operation : Planner.aggregate_operation) =
  match operation with
  | Planner.Count -> obj [ field "kind" (str "count") ]
  | Planner.Sum { value_name; value_selector; value_span; value_target_span;
                 value_column; value_type } ->
      obj [ field "kind" (str "sum"); field "value_name" (str value_name);
            field "value_selector" (term_json value_selector);
            field "value_span" (span_json value_span);
            field "value_target_span" (span_json value_target_span);
            field "value_column" (int value_column); field "value_type" (type_json value_type) ]

let aggregate_evidence_json (evidence : Planner.aggregate_evidence) =
  obj [ field "operation" (operation_json evidence.operation);
        field "counted_relation" (str evidence.counted_relation);
        field "counted_declaration" (declaration_json evidence.counted_declaration);
        field "multiplicity" (multiplicity_json evidence.multiplicity);
        field "finite_bound" (z evidence.finite_bound);
        field "predicate_plan_identity" (str evidence.predicate_plan_identity);
        field "predicate_plan_name" (str evidence.predicate_plan_name);
        field "predicate_plan_declaration_span" (span_json evidence.predicate_plan_declaration_span);
        field "predicate_plan_scc" (int evidence.predicate_plan_scc_id);
        field "predicate_plan_stratum" (int evidence.predicate_plan_stratum);
        field "result_name" (str evidence.result_name); field "result_type" (type_json evidence.result_type);
        field "aggregate_span" (span_json evidence.aggregate_span);
        field "target_span" (span_json evidence.target_span);
        field "result_span" (span_json evidence.result_span) ]

let comparison_evidence_json (evidence : Planner.comparison_evidence) =
  obj [ field "kind" (str "comparison");
        field "operator" (str (Syntax.string_of_comparison_operator evidence.operator));
        field "left" (term_json evidence.left); field "right" (term_json evidence.right);
        field "left_type" (type_json evidence.left_type); field "right_type" (type_json evidence.right_type);
        field "comparison_span" (span_json evidence.comparison_span);
        field "left_span" (span_json evidence.left_span);
        field "operator_span" (span_json evidence.operator_span);
        field "right_span" (span_json evidence.right_span) ]

let scheduled_goal_json (goal : Planner.scheduled_goal) =
  obj [ field "source_index" (int goal.source_index); field "predicate" (str goal.goal.atom.predicate);
        field "polarity" (if goal.goal.negated then str "negative" else str "positive");
        field "binding_before" (list (List.map str goal.binding_before));
        field "binding_after" (list (List.map str goal.binding_after));
        field "goal" (checked_goal_json goal.goal);
        field "aggregate" (match goal.aggregate_evidence with None -> null | Some e -> aggregate_evidence_json e);
        field "comparison" (match goal.comparison_evidence with None -> null | Some e -> comparison_evidence_json e);
        field "span" (span_json goal.goal.span) ]

let rule_plan_json (rule : Planner.rule_plan) =
  obj [ field "predicate" (str rule.head.predicate); field "head" (atom_json rule.head);
        field "goals" (list (List.map scheduled_goal_json rule.goals));
        field "span" (span_json rule.span) ]

let planner_json (analysis : Cardano_relations.t) =
  let planner = analysis.Cardano_relations.planner in
  let predicates = List.map (fun (predicate : Planner.predicate_plan) ->
    obj [ field "name" (str predicate.name); field "determinism" (determinism_json predicate.determinism);
          field "multiplicity" (multiplicity_json predicate.multiplicity);
          field "source_occurrence_count" (z predicate.source_occurrence_count);
          field "admitted_count" (z predicate.admitted_count); field "scc" (int predicate.scc_id);
          field "stratum" (int predicate.stratum); field "finite_bound" (z predicate.finite_bound);
          field "recursion" (recursion_json predicate.recursion);
          field "source_span" (span_json predicate.declaration_span) ]) planner.predicates
  in
  let instances = List.map (fun (rule : Planner.rule_plan) ->
    obj [ field "predicate" (str rule.head.predicate); field "span" (span_json rule.span);
          field "goals" (list (List.map scheduled_goal_json rule.goals)) ]) planner.rules
  in
  let dependencies = List.map (fun (edge : Planner.dependency) ->
    obj [ field "caller" (str edge.caller); field "callee" (str edge.callee);
          field "polarity" (polarity_json edge.polarity); field "span" (span_json edge.goal_span) ])
    planner.dependencies
  in
  let branch_labels = List.map (fun (rule : Planner.rule_plan) ->
    obj [ field "label" (str rule.head.predicate); field "span" (span_json rule.span) ]) planner.rules
  in
  obj [ field "instances" (list instances); field "predicates" (list predicates);
        field "branch_labels" (list branch_labels);
        field "rules" (list (List.map rule_plan_json planner.rules));
        field "dependencies" (list dependencies);
        field "sccs" (list (List.map (fun scc ->
          obj [ field "id" (int scc.Planner.id); field "members" (list (List.map str scc.members));
                field "stratum" (int scc.stratum) ]) planner.sccs)) ]

let rec proof_json (proof : Reference_types.proof) =
  match proof with
  | Reference_types.Source_fact { predicate; row_id; span } ->
      obj [ field "kind" (str "source_fact"); field "predicate" (str predicate);
            field "row_id" (str row_id); field "span" (span_json span) ]
  | External_signatory { row_id; fixture_index } ->
      obj [ field "kind" (str "external_signatory"); field "row_id" (str row_id);
            field "fixture_index" (z fixture_index) ]
  | External_typed { relation; row_id; fixture_index } ->
      obj [ field "kind" (str "external_typed"); field "relation" (str relation);
            field "row_id" (str row_id); field "fixture_index" (z fixture_index) ]
  | Rule_application { predicate; rule_span; goals } ->
      obj [ field "kind" (str "rule_application"); field "predicate" (str predicate);
            field "rule_span" (span_json rule_span);
            field "goals" (list (List.map goal_witness_json goals)) ]

and goal_witness_json (witness : Reference_types.goal_witness) =
  obj [ field "scheduled_index" (int witness.scheduled_index);
        field "source_index" (int witness.source_index); field "predicate" (str witness.predicate);
        field "row_id" (str witness.row_id); field "goal_span" (span_json witness.goal_span);
        field "proof" (proof_json witness.proof);
        field "aggregate" (match witness.count_observation with None -> null | Some check -> aggregate_check_json check);
        field "comparison" (match witness.comparison_observation with None -> null | Some check -> comparison_check_json check) ]

and aggregate_check_json (check : Reference_types.aggregate_check) =
  obj [ field "relation" (str check.relation); field "key" (str (Fact_catalog.string_of_tuple check.key));
        field "result_name" (str check.result_name); field "count" (z check.count);
        field "result" (z check.result); field "match_count" (z check.match_count);
        field "multiplicity" (multiplicity_json check.multiplicity); field "finite_bound" (z check.finite_bound);
        field "aggregate_source_index" (int check.aggregate_source_index);
        field "aggregate_span" (span_json check.aggregate_span);
        field "matched" (list (List.map (fun (match_ : Reference_types.count_match) ->
          obj [ field "row_id" (str match_.matched_row_id); field "proof" (proof_json match_.matched_proof) ]) check.matched));
        field "yielded_solutions" (z check.yielded_solutions); field "passed" (bool check.passed) ]

and comparison_check_json (check : Reference_types.comparison_check) =
  obj [ field "left" (z check.left); field "right" (z check.right);
        field "operator" (str (Syntax.string_of_comparison_operator check.operator));
        field "goal_span" (span_json check.goal_span);
        field "comparison_span" (span_json check.comparison_span);
        field "source_index" (int check.source_index); field "passed" (bool check.passed) ]

let row_json (row : Reference_types.row) =
  obj [ field "id" (str row.id); field "predicate" (str row.predicate);
        field "values" (str (Fact_catalog.string_of_tuple row.values));
        field "proof" (proof_json row.proof);
        field "discarded_derivations" (list (List.map proof_json row.discarded_derivations)) ]

let reference_json (reference : Reference_executor.t) =
  obj [ field "relations" (list (List.map (fun relation ->
          obj [ field "predicate" (str relation.Reference_types.declaration.name);
                field "rows" (list (List.map row_json relation.rows)) ]) reference.relations));
        field "call_checks" (list (List.map (fun check ->
          obj [ field "predicate" (str check.Reference_types.predicate);
                field "determinism" (determinism_json check.determinism);
                field "inputs" (str (Fact_catalog.string_of_tuple check.inputs));
                field "match_count" (z check.match_count); field "passed" (bool check.passed);
                field "span" (span_json check.goal_span) ]) reference.call_checks));
        field "aggregate_checks" (list (List.map aggregate_check_json reference.aggregate_checks));
        field "comparison_checks" (list (List.map comparison_check_json reference.comparison_checks)) ]

let typed_row_json (row : Cardano_relations.typed_external_row) =
  obj [ field "id" (str row.id); field "values" (str (Fact_catalog.string_of_tuple row.values));
        field "relation" (str (Cardano_relations.relation_name row.origin.relation));
        field "fixture_index" (z row.origin.fixture_index) ]

let association_json name (association : Fc05_dispatch_plan.association) =
  obj [ field "name" (str name); field "predicate" (str association.rule_plan.head.predicate);
        field "rule_span" (span_json association.rule_plan.span);
        field "source_goals" (list (List.map checked_goal_json association.source_goals));
        field "redeemer_row" (typed_row_json association.redeemer_row);
        field "final_row" (row_json association.final_row);
        field "final_proof" (proof_json association.final_proof);
        field "planner" (planner_json association.analysis);
        field "reference" (reference_json association.reference) ]

let fc01_associations (plan : Fc01_live_plan.candidate) =
  let ref = reference_json plan.reference in
  list [ obj [ field "name" (str "paid_sum"); field "goal" (scheduled_goal_json plan.paid_sum_goal);
               field "evidence" (aggregate_evidence_json plan.paid_sum); field "reference" ref ];
        obj [ field "name" (str "payout_comparison"); field "evidence" (comparison_evidence_json plan.payout_comparison);
              field "reference" ref ];
        obj [ field "name" (str "validity_comparison"); field "goal" (scheduled_goal_json plan.validity_goal);
              field "evidence" (comparison_evidence_json plan.validity_comparison); field "reference" ref ] ]

let fc03_associations (plan : Fc03_live_plan.candidate) =
  list [ obj [ field "name" (str "authorized_signer");
               field "authorized_facts" (list (List.map atom_json plan.authorized_facts));
               field "authorized_source_proofs" (list (List.map proof_json plan.authorized_source_proofs));
               field "reference" (reference_json plan.reference) ];
        obj [ field "name" (str "threshold"); field "threshold_row" (row_json plan.threshold_row);
              field "threshold_proof" (proof_json plan.threshold_proof);
              field "reference" (reference_json plan.reference) ] ]

let bounds_json pairs =
  list (List.map (fun (name, maximum) -> obj [ field "predicate" (str name); field "maximum" (z maximum) ]) pairs)

type source_map_stats = {
  source_count : int;
  name_count : int;
  segment_count : int;
  located_segment_count : int;
  named_segment_count : int;
  distinct_mapped_name_count : int;
  mapped_names : string list;
}

exception Invalid_source_map of string

let source_map_invalid message = raise (Invalid_source_map message)

let decode_source_map source_map : (source_map_stats, string) result =
  let base64_digit = function
    | 'A' .. 'Z' as c -> Char.code c - Char.code 'A'
    | 'a' .. 'z' as c -> Char.code c - Char.code 'a' + 26
    | '0' .. '9' as c -> Char.code c - Char.code '0' + 52
    | '+' -> 62
    | '/' -> 63
    | _ -> source_map_invalid "source-map contains an invalid Base64-VLQ alphabet character"
  in
  let max_int_z = Z.of_int max_int in
  let min_int_z = Z.of_int min_int in
  let max_abs_z =
    if Z.compare max_int_z (Z.neg min_int_z) >= 0 then max_int_z else Z.neg min_int_z
  in
  let max_raw_z = Z.add (Z.mul (Z.of_int 2) max_abs_z) Z.one in
  let decode_vlq segment start =
    let rec loop index digit_count raw =
      if digit_count >= 13 then source_map_invalid "source-map VLQ integer overflow";
      if index >= String.length segment then
        source_map_invalid "source-map VLQ continuation is unterminated";
      let digit = base64_digit segment.[index] in
      let raw = Z.add raw (Z.shift_left (Z.of_int (digit land 31)) (5 * digit_count)) in
      if Z.compare raw max_raw_z > 0 then source_map_invalid "source-map VLQ integer overflow";
      if digit land 32 <> 0 then loop (index + 1) (digit_count + 1) raw
      else
        let signed = Z.shift_right raw 1 in
        (if Z.testbit raw 0 then Z.neg signed else signed), index + 1
    in
    loop start 0 Z.zero
  in
  let decode_segment segment =
    if segment = "" then source_map_invalid "source-map contains an empty segment";
    let rec fields index acc =
      if index = String.length segment then List.rev acc
      else
        let value, next = decode_vlq segment index in
        fields next (value :: acc)
    in
    match fields 0 [] with
    | ([ _ ] | [ _; _; _; _ ] | [ _; _; _; _; _ ]) as fields -> fields
    | _ -> source_map_invalid "source-map segment has an invalid field count"
  in
  let get fields name =
    match List.assoc_opt name fields with
    | Some value -> value
    | None -> source_map_invalid ("source-map is missing required field " ^ name)
  in
  let strings field_name = function
    | `List values ->
        List.map (function
          | `String value -> value
          | _ -> source_map_invalid ("source-map field " ^ field_name ^ " must contain strings")) values
    | _ -> source_map_invalid ("source-map field " ^ field_name ^ " must be an array")
  in
  let in_range name count value =
    if Z.sign value < 0 || Z.compare value (Z.of_int count) >= 0 then
      source_map_invalid ("source-map " ^ name ^ " index is out of range")
  in
  let checked_int name value =
    if Z.compare value max_int_z > 0 || Z.compare value min_int_z < 0 then
      source_map_invalid ("source-map " ^ name ^ " overflows an OCaml integer");
    value
  in
  try
    match J.from_string source_map with
    | `Assoc fields ->
        (match get fields "version" with
         | `Int 3 | `Intlit "3" -> ()
         | _ -> source_map_invalid "source-map version must be exactly 3");
        let sources = strings "sources" (get fields "sources") in
        let names = strings "names" (get fields "names") in
        let mappings =
          match get fields "mappings" with
          | `String value -> value
          | _ -> source_map_invalid "source-map field mappings must be a string"
        in
        let sources_array = Array.of_list sources in
        let names_array = Array.of_list names in
        let source_index = ref Z.zero in
        let source_line = ref Z.zero in
        let source_column = ref Z.zero in
        let name_index = ref Z.zero in
        let segment_count = ref 0 in
        let located_segment_count = ref 0 in
        let named_segment_count = ref 0 in
        let mapped_names = ref [] in
        String.split_on_char ';' mappings
        |> List.iteri (fun generated_line line ->
             let generated_column = ref Z.zero in
             if line <> "" then
               String.split_on_char ',' line
               |> List.iter (fun encoded_segment ->
                    let fields = decode_segment encoded_segment in
                    incr segment_count;
                    let generated_delta = List.hd fields in
                    generated_column := Z.add !generated_column generated_delta;
                    if Z.sign !generated_column < 0 then
                      source_map_invalid (Printf.sprintf
                        "source-map generated column is negative on generated line %d"
                        (generated_line + 1));
                    ignore (checked_int "generated column" !generated_column);
                    match fields with
                    | [ _ ] -> ()
                    | [ _; source_delta; line_delta; column_delta ]
                    | [ _; source_delta; line_delta; column_delta; _ ] ->
                        incr located_segment_count;
                        source_index := Z.add !source_index source_delta;
                        source_line := Z.add !source_line line_delta;
                        source_column := Z.add !source_column column_delta;
                        ignore (checked_int "source index" !source_index);
                        ignore (checked_int "source line" !source_line);
                        ignore (checked_int "source column" !source_column);
                        in_range "source" (Array.length sources_array) !source_index;
                        if Z.sign !source_line < 0 then
                          source_map_invalid "source-map source line is negative";
                        if Z.sign !source_column < 0 then
                          source_map_invalid "source-map source column is negative";
                        (match fields with
                         | [ _; _; _; _; name_delta ] ->
                             incr named_segment_count;
                             name_index := Z.add !name_index name_delta;
                             ignore (checked_int "name index" !name_index);
                             in_range "name" (Array.length names_array) !name_index;
                             let mapped = names_array.(Z.to_int !name_index) in
                             if not (List.mem mapped !mapped_names) then
                               mapped_names := mapped :: !mapped_names
                         | _ -> ())
                    | _ -> source_map_invalid "source-map segment has an invalid field count"));
        let mapped_names = List.sort String.compare !mapped_names in
        Ok { source_count = Array.length sources_array; name_count = Array.length names_array;
             segment_count = !segment_count; located_segment_count = !located_segment_count;
             named_segment_count = !named_segment_count;
             distinct_mapped_name_count = List.length mapped_names; mapped_names }
    | _ -> source_map_invalid "source-map JSON root is not an object"
  with
  | Invalid_source_map message -> Error message
  | Yojson.Json_error message -> Error ("source-map JSON is invalid: " ^ message)

let source_map_site_status stats name =
  if List.mem name stats.mapped_names then "mapped" else "retained-but-unemitted"

let source_map_site_counts stats locs =
  List.fold_left
    (fun (mapped, retained) (name, _) ->
      if source_map_site_status stats name = "mapped" then mapped + 1, retained
      else mapped, retained + 1)
    (0, 0) locs

let source_sites_json stats locs =
  list (List.map (fun (name, loc) ->
    obj [ field "name" (str name); field "location" (loc_json loc);
          field "status" (str (source_map_site_status stats name)) ]) locs)

let residual_mode_json = function
  | None -> obj [ field "status" (str "unavailable");
                  field "reason" (str "selected opaque live compiler did not retain residual mode") ]
  | Some mode -> obj [ field "status" (str "available");
                       field "value" (str (Backend.Backend_artifacts.string_of_residual_mode mode)) ]

let serialization_json ~reason ~flat_bytes ~double_cbor_bytes =
  let size _field_name value =
    match value with
    | Some value -> obj [ field "status" (str "available"); field "bytes" (int value) ]
    | None -> obj [ field "status" (str "unavailable"); field "reason" (str reason) ]
  in
  obj [ field "flat" (size "flat" flat_bytes);
        field "double_cbor" (size "double_cbor" double_cbor_bytes) ]

let unavailable_serialization reason =
  obj [ field "flat" (obj [ field "status" (str "unavailable"); field "reason" (str reason) ]);
        field "double_cbor" (obj [ field "status" (str "unavailable"); field "reason" (str reason) ]) ]

let error_span filename =
  { Syntax.start_pos = { filename; line = 1; column = 1 };
    end_pos = { filename; line = 1; column = 1 } }

let report_error message =
  prerr_endline ("cardalog plan: " ^ message);
  1

type flagship = Fc01 | Fc03 | Fc05

let parse_args args =
  let rec loop index file selected = function
    | [] ->
        (match file, selected with
         | None, _ -> Error (Printf.sprintf "missing FILE (argument %d)" index)
         | Some _, None -> Error (Printf.sprintf "missing --flagship (argument %d)" index)
         | Some path, Some flagship -> Ok (path, flagship))
    | "--flagship" :: [] -> Error (Printf.sprintf "--flagship requires a value (argument %d)" index)
    | "--flagship" :: value :: rest ->
        if selected <> None then Error (Printf.sprintf "duplicate --flagship (argument %d)" index)
        else
          let parsed = match value with
            | "fc01" -> Some Fc01 | "fc03" -> Some Fc03 | "fc05" -> Some Fc05 | _ -> None
          in
          (match parsed with
           | None -> Error (Printf.sprintf "unknown --flagship value %S (argument %d)" value (index + 1))
           | Some parsed -> loop (index + 2) file (Some parsed) rest)
    | token :: _ when String.length token > 0 && token.[0] = '-' ->
        Error (Printf.sprintf "unknown option %S (argument %d)" token index)
    | path :: rest ->
        if file <> None then Error (Printf.sprintf "multiple FILE arguments (argument %d)" index)
        else loop (index + 1) (Some path) selected rest
  in
  loop 1 None None args

let read_file path : (string, string) result =
  try
    let channel = open_in_bin path in
    Ok (Fun.protect ~finally:(fun () -> close_in_noerr channel) (fun () ->
      let length = in_channel_length channel in
      really_input_string channel length))
  with Sys_error message -> Error message

let parse_and_check ~filename source =
  match Syntax.parse ~filename source with
  | Error error -> Error (Syntax.string_of_parse_error error)
  | Ok syntax ->
      (match Checked.check_declarative_program syntax with
       | Ok checked -> Ok checked
       | Error error -> Error (Checked.string_of_error error))

let canonical_mismatch ~filename message =
  report_error (Printf.sprintf "canonical-source mismatch at %s: %s"
    (Syntax.string_of_span (error_span filename)) message)

let require_source_map_locs ~flagship = function
  | Some locs -> Ok locs
  | None ->
      Error (Printf.sprintf
        "selected %s flagship compiler returned no source_map_locs evidence; cannot produce a source-map-backed plan report"
        flagship)

type report_metrics = {
  pretty_bytes : int;
  compact_bytes : int;
  source_map_bytes : int;
  build_fingerprint : string;
}

type report_artifacts = {
  pretty_text : string;
  compact_text : string;
  source_map : string;
  build_fingerprint : string;
}

let finish_report ~flagship ~input_file ~compiled_source_file ~checked_program
    ~planner ~bounds ~associations ~metrics ~artifacts ~metadata ~serialization
    ~(source_map_locs : Backend.Backend_input.source_map_locs) =
  if String.length artifacts.pretty_text <> metrics.pretty_bytes then
    report_error "artifact pretty byte-size mismatch"
  else if String.length artifacts.compact_text <> metrics.compact_bytes then
    report_error "artifact compact byte-size mismatch"
  else if String.length artifacts.source_map <> metrics.source_map_bytes then
    report_error "artifact/source-map byte-size mismatch"
  else if artifacts.build_fingerprint <> metrics.build_fingerprint then
    report_error "artifact build fingerprint mismatch"
  else
    match decode_source_map artifacts.source_map with
    | Error message -> report_error message
    | Ok source_map ->
        if source_map.source_count = 0 || source_map.segment_count = 0 then report_error "source-map has no nonempty mappings"
        else
          let mapped_site_count, retained_unemitted_site_count =
            source_map_site_counts source_map source_map_locs.loc_map
          in
          if mapped_site_count = 0 then
            report_error
              "source-map decoded map names did not reference any retained source-map location site"
          else
            let report = obj [
            field "schema" (str "cardalog.c8.plan.v1"); field "command" (str "plan");
            field "flagship" (str flagship); field "input_file" (str input_file);
            field "compiled_source_file" (str compiled_source_file);
            field "checked_program" (checked_program_json checked_program);
            field "facts_and_rules" (let facts, rules, queries = checked_facts_rules checked_program in
              obj [ field "facts" facts; field "rules" rules; field "queries" queries ]);
            field "planner" planner; field "configured_bounds" (bounds_json bounds);
            field "reference_associations" associations;
            field "artifact" (obj [ field "residual_mode" (residual_mode_json metadata);
              field "pretty_bytes" (int metrics.pretty_bytes); field "compact_bytes" (int metrics.compact_bytes);
              field "source_map_bytes" (int metrics.source_map_bytes);
              field "build_fingerprint" (str metrics.build_fingerprint);
              field "source_map" (obj [ field "present" (bool true); field "valid" (bool true);
                field "byte_size" (int (String.length artifacts.source_map));
                field "source_count" (int source_map.source_count);
                field "name_count" (int source_map.name_count);
                field "mapping_segment_count" (int source_map.segment_count);
                field "segment_count" (int source_map.segment_count);
                field "located_segment_count" (int source_map.located_segment_count);
                field "named_segment_count" (int source_map.named_segment_count);
                field "distinct_mapped_name_count" (int source_map.distinct_mapped_name_count);
                field "mapped_site_count" (int mapped_site_count);
                field "retained_unemitted_site_count" (int retained_unemitted_site_count);
                field "sites" (source_sites_json source_map source_map_locs.loc_map) ]) ]);
            field "serialization" serialization;
            field "cost" (obj [ field "status" (str "unavailable");
              field "reason" (str "C8 received no ScriptContext execution input and performed no evaluation/costing") ]);
            field "decision" (obj [ field "status" (str "unavailable");
              field "reason" (str "C8 received no ScriptContext execution input and performed no evaluation/costing") ]) ]
          in
          print_endline (J.to_string report);
          0

let run_fc01 ~input_file (plan : Fc01_live_plan.candidate) =
  match Fc01_live_cps.compile plan with
  | Error error -> report_error (Fc01_live_cps.string_of_error error)
  | Ok compiled ->
      let plan = Fc01_live_cps.plan compiled in
      let source_metrics = Fc01_live_cps.metrics compiled in
      let metrics = { pretty_bytes = source_metrics.pretty_bytes; compact_bytes = source_metrics.compact_bytes;
                      source_map_bytes = source_metrics.source_map_bytes;
                      build_fingerprint = source_metrics.build_fingerprint } in
      let source_artifacts = Fc01_live_cps.artifacts compiled in
      let artifacts = { pretty_text = source_artifacts.uplc_text; compact_text = source_artifacts.compact_uplc;
                        source_map = source_artifacts.source_map;
                        build_fingerprint = source_artifacts.build_fingerprint } in
      (match require_source_map_locs ~flagship:"fc01" (Fc01_live_cps.source_map_locs compiled) with
       | Error message -> report_error message
       | Ok locs ->
           finish_report ~flagship:"fc01" ~input_file ~compiled_source_file:plan.filename
             ~checked_program:plan.checked_program ~planner:(planner_json plan.analysis)
             ~bounds:[ "tx_signatory", plan.bounds.tx_signatory; "tx_validity_lower", plan.bounds.tx_validity_lower;
                       "tx_output", plan.bounds.tx_output; "fc01_vested", plan.bounds.fc01_vested ]
             ~associations:(fc01_associations plan) ~metrics ~artifacts
             ~metadata:(Fc01_live_cps.residual_mode compiled) ~serialization:(unavailable_serialization
               "selected opaque FC01 live compiler does not provide serialization sizes")
             ~source_map_locs:locs)

let run_fc03 ~input_file (plan : Fc03_live_plan.candidate) =
  match Fc03_live_cps.compile plan with
  | Error error -> report_error (Fc03_live_cps.string_of_error error)
  | Ok compiled ->
      let plan = Fc03_live_cps.plan compiled in
      let source_metrics = Fc03_live_cps.metrics compiled in
      let metrics = { pretty_bytes = source_metrics.pretty_bytes; compact_bytes = source_metrics.compact_bytes;
                      source_map_bytes = source_metrics.source_map_bytes;
                      build_fingerprint = source_metrics.build_fingerprint } in
      let source_artifacts = Fc03_live_cps.artifacts compiled in
      let artifacts = { pretty_text = source_artifacts.uplc_text; compact_text = source_artifacts.compact_uplc;
                        source_map = source_artifacts.source_map;
                        build_fingerprint = source_artifacts.build_fingerprint } in
      let serial = Fc03_live_cps.serialization compiled in
      (match require_source_map_locs ~flagship:"fc03" (Fc03_live_cps.source_map_locs compiled) with
       | Error message -> report_error message
       | Ok locs ->
           finish_report ~flagship:"fc03" ~input_file ~compiled_source_file:plan.filename
             ~checked_program:plan.checked_program ~planner:(planner_json plan.analysis)
             ~bounds:[ "tx_signatory", plan.bounds.tx_signatory; "authorized_signer", plan.bounds.authorized_signer;
                       "present", plan.bounds.present; "threshold_met", plan.bounds.threshold_met ]
             ~associations:(fc03_associations plan) ~metrics ~artifacts
             ~metadata:(Fc03_live_cps.metadata compiled).residual_mode
             ~serialization:(serialization_json ~reason:"selected opaque FC03 live compiler did not provide serialization bytes"
               ~flat_bytes:serial.flat_bytes ~double_cbor_bytes:serial.double_cbor_bytes)
             ~source_map_locs:locs)

let run_fc05 ~input_file (plan : Fc05_dispatch_plan.candidate) =
  match Fc05_dispatch_cps.compile plan with
  | Error error -> report_error (Fc05_dispatch_cps.string_of_error error)
  | Ok compiled ->
      let plan = Fc05_dispatch_cps.plan compiled in
      let source_metrics = Fc05_dispatch_cps.metrics compiled in
      let metrics = { pretty_bytes = source_metrics.pretty_bytes; compact_bytes = source_metrics.compact_bytes;
                      source_map_bytes = source_metrics.source_map_bytes;
                      build_fingerprint = source_metrics.build_fingerprint } in
      let source_artifacts = Fc05_dispatch_cps.artifacts compiled in
      let artifacts = { pretty_text = source_artifacts.uplc_text; compact_text = source_artifacts.compact_uplc;
                        source_map = source_artifacts.source_map;
                        build_fingerprint = source_artifacts.build_fingerprint } in
      let serial = Fc05_dispatch_cps.serialization compiled in
      let associations = list [ association_json "claim" plan.claim; association_json "cancel" plan.cancel ] in
      (match require_source_map_locs ~flagship:"fc05" (Fc05_dispatch_cps.source_map_locs compiled) with
       | Error message -> report_error message
       | Ok locs ->
           finish_report ~flagship:"fc05" ~input_file ~compiled_source_file:plan.filename
             ~checked_program:plan.checked_program
             ~planner:(obj [ field "claim" (planner_json plan.claim.analysis);
                             field "cancel" (planner_json plan.cancel.analysis);
                             field "branch_labels" (list [
                               obj [ field "label" (str "claim"); field "span" (span_json plan.spans.claim_branch) ];
                               obj [ field "label" (str "cancel"); field "span" (span_json plan.spans.cancel_branch) ] ]) ])
             ~bounds:[ "tx_signatory", plan.bounds.tx_signatory; "tx_redeemer_int", plan.bounds.tx_redeemer_int;
                       "claim_tag", plan.bounds.claim_tag; "cancel_tag", plan.bounds.cancel_tag;
                       "selected_claim", plan.bounds.selected_claim; "selected_cancel", plan.bounds.selected_cancel ]
             ~associations ~metrics ~artifacts
             ~metadata:(Fc05_dispatch_cps.metadata compiled).residual_mode
             ~serialization:(serialization_json ~reason:"selected opaque FC05 live compiler did not provide serialization sizes"
               ~flat_bytes:serial.flat_bytes ~double_cbor_bytes:serial.double_cbor_bytes)
             ~source_map_locs:locs)

(* [plan] is deliberately a strict canonical-only evidence tool. The explicit
   flagship selects the live compiler; the semantic comparison is an
   additional checked-structure validation and never infers or changes that
   route. *)
let run_plan args =
  match parse_args args with
  | Error message -> report_error message
  | Ok (input_file, flagship) ->
      (match read_file input_file with
       | Error message -> report_error (Printf.sprintf "cannot read %S: %s" input_file message)
       | Ok source ->
           match parse_and_check ~filename:input_file source with
           | Error message -> report_error message
           | Ok checked_input ->
               (match flagship with
                | Fc01 ->
                    (match Fc01_live_plan.build () with
                     | Error error -> report_error (Fc01_live_plan.string_of_error error)
                     | Ok plan ->
                         if source <> Fc01_live_plan.canonical_source then
                           canonical_mismatch ~filename:input_file
                             "selected fc01_live.clog source bytes differ from the retained canonical source"
                         else if semantic_checked_program checked_input <>
                                 semantic_checked_program plan.checked_program then
                           canonical_mismatch ~filename:input_file
                             "selected fc01_live.clog checked semantic structure differs"
                         else run_fc01 ~input_file plan)
                | Fc03 ->
                    let build () = Fc03_live_plan.build () in
                    (match build () with
                     | Error error -> report_error (Fc03_live_plan.string_of_error error)
                     | Ok plan ->
                         if source <> Fc03_live_plan.canonical_source then
                           canonical_mismatch ~filename:input_file
                             "selected fc03_live.clog source bytes differ from the retained canonical source"
                         else if semantic_checked_program checked_input <>
                                 semantic_checked_program plan.checked_program then
                           canonical_mismatch ~filename:input_file
                             "selected fc03_live.clog checked semantic structure differs"
                         else run_fc03 ~input_file plan)
                | Fc05 ->
                    let build () = Fc05_dispatch_plan.build () in
                    (match build () with
                     | Error error -> report_error (Fc05_dispatch_plan.string_of_error error)
                     | Ok plan ->
                         if source <> Fc05_dispatch_plan.canonical_source then
                           canonical_mismatch ~filename:input_file
                             "selected fc05_dispatch_live.clog source bytes differ from the retained canonical source"
                         else if semantic_checked_program checked_input <>
                                 semantic_checked_program plan.checked_program then
                           canonical_mismatch ~filename:input_file
                             "selected fc05_dispatch_live.clog checked semantic structure differs"
                         else run_fc05 ~input_file plan)))

module For_test = struct
  type source_map_stats = {
    source_count : int;
    name_count : int;
    segment_count : int;
    located_segment_count : int;
    named_segment_count : int;
    distinct_mapped_name_count : int;
    mapped_names : string list;
  }

  let decode_source_map source_map =
    match decode_source_map source_map with
    | Error message -> Error message
    | Ok stats ->
        Ok { source_count = stats.source_count; name_count = stats.name_count;
             segment_count = stats.segment_count;
             located_segment_count = stats.located_segment_count;
             named_segment_count = stats.named_segment_count;
             distinct_mapped_name_count = stats.distinct_mapped_name_count;
             mapped_names = stats.mapped_names }
  let source_map_site_status stats name =
    if List.mem name stats.mapped_names then "mapped" else "retained-but-unemitted"
  let semantic_checked_program = semantic_checked_program
  let require_source_map_locs = require_source_map_locs
end
