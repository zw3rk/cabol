module J = Yojson.Safe
module Backend = Cabol_backend
module Fixture = Cabol_kernel.Sc_fixture
module U = Cabol_uplc.Uplc_ast

(** L47 (defect campaign 2026-09-13): [bounded_manifest] used to [failwith]
    when the semantic checked program could not be round-tripped, and the
    CLI had no top-level handler — an unhandled [Failure] crash. The
    failure is now typed and converted to a CLOG-E-INTERNAL diagnostic at
    the [cardalog_main] boundary. *)
exception Manifest_internal_error of string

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

(* M-L (gap-closure 2026-10-03): the checked mul/div/mod evaluation goal,
   rendered like the comparison marker with its result position. *)
let arithmetic_json (arithmetic : Checked.arithmetic) =
  obj [ field "kind" (str "arithmetic");
        field "left" (term_json arithmetic.left);
        field "operator" (str (Syntax.string_of_arithmetic_operator arithmetic.operator));
        field "right" (term_json arithmetic.right);
        field "result" (term_json arithmetic.result);
        field "span" (span_json arithmetic.span) ]

let checked_goal_json (goal : Checked.goal) =
  obj [ field "predicate" (str goal.atom.predicate); field "negated" (bool goal.negated);
        field "atom" (atom_json goal.atom);
        field "aggregate" (match goal.aggregate with None -> null | Some a -> aggregate_json a);
        field "comparison" (match goal.comparison with None -> null | Some c -> comparison_json c);
        field "arithmetic" (match goal.arithmetic with None -> null | Some a -> arithmetic_json a);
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
                                    field "right" (semantic_term_json comparison.right) ]);
        field "arithmetic" (match goal.arithmetic with
          | None -> null
          | Some arithmetic -> obj [ field "left" (semantic_term_json arithmetic.left);
                                    field "operator" (str (Syntax.string_of_arithmetic_operator arithmetic.operator));
                                    field "right" (semantic_term_json arithmetic.right);
                                    field "result" (semantic_term_json arithmetic.result) ]) ]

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

(* M-L (gap-closure 2026-10-03): the planner-certified arithmetic evaluation
   evidence, rendered like the comparison evidence with its result position. *)
let arithmetic_evidence_json (evidence : Planner.arithmetic_evidence) =
  obj [ field "kind" (str "arithmetic");
        field "operator" (str (Syntax.string_of_arithmetic_operator evidence.operator));
        field "left" (term_json evidence.left); field "right" (term_json evidence.right);
        field "result" (term_json evidence.result);
        field "left_type" (type_json evidence.left_type);
        field "right_type" (type_json evidence.right_type);
        field "result_type" (type_json evidence.result_type);
        field "result_name" (str evidence.result_name);
        field "arithmetic_span" (span_json evidence.arithmetic_span);
        field "left_span" (span_json evidence.left_span);
        field "operator_span" (span_json evidence.operator_span);
        field "right_span" (span_json evidence.right_span);
        field "result_span" (span_json evidence.result_span) ]

let scheduled_goal_json (goal : Planner.scheduled_goal) =
  obj [ field "source_index" (int goal.source_index); field "predicate" (str goal.goal.atom.predicate);
        field "polarity" (if goal.goal.negated then str "negative" else str "positive");
        field "binding_before" (list (List.map str goal.binding_before));
        field "binding_after" (list (List.map str goal.binding_after));
        field "goal" (checked_goal_json goal.goal);
        field "aggregate" (match goal.aggregate_evidence with None -> null | Some e -> aggregate_evidence_json e);
        field "comparison" (match goal.comparison_evidence with None -> null | Some e -> comparison_evidence_json e);
        field "arithmetic" (match goal.arithmetic_evidence with None -> null | Some e -> arithmetic_evidence_json e);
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
  | Negative_absence { predicate; grounded_tuple; source_index; scheduled_index;
                       goal_span; finite_bound; caller_stratum; callee_stratum;
                       inspected_row_ids } ->
      obj [ field "kind" (str "negative_absence"); field "predicate" (str predicate);
            field "grounded_tuple" (str (Fact_catalog.string_of_tuple grounded_tuple));
            field "source_index" (int source_index);
            field "scheduled_index" (int scheduled_index);
            field "goal_span" (span_json goal_span);
            field "finite_bound" (z finite_bound);
            field "caller_stratum" (int caller_stratum);
            field "callee_stratum" (int callee_stratum);
            field "inspected_row_ids" (list (List.map str inspected_row_ids)) ]
  | Rule_application { predicate; rule_span; goals } ->
      obj [ field "kind" (str "rule_application"); field "predicate" (str predicate);
            field "rule_span" (span_json rule_span);
            field "goals" (list (List.map goal_witness_json goals)) ]
  | Computed_sum { relation; enumeration; key; total } ->
      obj [ field "kind" (str "computed_sum"); field "relation" (str relation);
            field "enumeration" (str enumeration);
            field "key" (str (Fact_catalog.string_of_tuple key));
            field "total" (z total) ]
  | Validity_strict_before { relation; bound; upper } ->
      obj [ field "kind" (str "validity_strict_before"); field "relation" (str relation);
            field "bound" (z bound); field "upper" (z upper) ]

and goal_witness_json (witness : Reference_types.goal_witness) =
  obj [ field "scheduled_index" (int witness.scheduled_index);
        field "source_index" (int witness.source_index); field "predicate" (str witness.predicate);
        field "row_id" (str witness.row_id); field "goal_span" (span_json witness.goal_span);
        field "proof" (proof_json witness.proof);
        field "aggregate" (match witness.count_observation with None -> null | Some check -> aggregate_check_json check);
        field "comparison" (match witness.comparison_observation with None -> null | Some check -> comparison_check_json check);
        field "arithmetic" (match witness.arithmetic_observation with None -> null | Some check -> arithmetic_check_json check) ]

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

(* M-L: observed evidence of one executed mul/div/mod evaluation goal. *)
and arithmetic_check_json (check : Reference_types.arithmetic_check) =
  obj [ field "operator" (str (Syntax.string_of_arithmetic_operator check.operator));
        field "left" (z check.left); field "right" (z check.right);
        field "result" (z check.result); field "result_name" (str check.result_name);
        field "goal_span" (span_json check.goal_span);
        field "arithmetic_span" (span_json check.arithmetic_span);
        field "source_index" (int check.source_index) ]

let row_json (row : Reference_types.row) =
  obj [ field "id" (str row.id); field "predicate" (str row.predicate);
        field "values" (str (Fact_catalog.string_of_tuple row.values));
        field "proof" (proof_json row.proof);
        field "discarded_derivations" (list (List.map proof_json row.discarded_derivations)) ]

let reference_json (reference : Reference_executor.t) =
  let status = function
    | Reference_types.Supported -> str "supported"
    | Reference_types.Deferred -> str "deferred"
  in
  let limitations = reference.limitations in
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
        field "comparison_checks" (list (List.map comparison_check_json reference.comparison_checks));
        field "arithmetic_checks" (list (List.map arithmetic_check_json reference.arithmetic_checks));
        field "limitations" (obj [
          field "negation" (status limitations.negation);
          field "recursion" (status limitations.recursion);
          field "aggregates" (status limitations.aggregates);
          field "script_context_decoding" (status limitations.script_context_decoding);
          field "residual_uplc_lowering" (status limitations.residual_uplc_lowering);
          field "tx_output_residual_sum_multiplicity"
            (status limitations.tx_output_residual_sum_multiplicity);
          field "tx_output_residual_sum_multiplicity_reason" (str
            "the reference model admits one tx_output row per output index \
             (byte-identical outputs are distinct rows) and sums every \
             output, and the shared on-chain residual paid-value walk sums \
             every output the same way, so duplicate identical outputs \
             count on both sides") ]) ]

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

(* Source Map v3 original lines are zero-based, while [Ast.loc.line_start]
   is one-based.  Both original columns and [Ast.loc.col_start] are
   zero-based.  Normalize repeated leading [./] components symmetrically;
   otherwise preserve paths exactly. *)
let normalize_source_filename filename =
  let rec drop_leading_dot_slash offset =
    if offset + 1 < String.length filename
       && filename.[offset] = '.' && filename.[offset + 1] = '/' then
      drop_leading_dot_slash (offset + 2)
    else String.sub filename offset (String.length filename - offset)
  in
  drop_leading_dot_slash 0

let source_mapping_matches (mapping : Cabol_backend.Source_map_v3_reader.named_mapping)
    name (loc : Cabol_common.Ast.loc) =
  let mapping_source = normalize_source_filename mapping.source in
  let location_source = normalize_source_filename loc.filename in
  mapping.name = name
  && String.trim mapping_source <> ""
  && String.trim location_source <> ""
  && mapping_source = location_source
  && loc.line_start >= 1
  && loc.col_start >= 0
  && mapping.original_line = loc.line_start - 1
  && mapping.original_column = loc.col_start

let source_map_site_status (decoded : Cabol_backend.Source_map_v3_reader.decoded) name loc =
  if List.exists (fun mapping ->
      source_mapping_matches mapping name loc) decoded.named_mappings
  then "mapped" else "retained-but-unemitted"

let source_map_site_counts decoded locs =
  List.fold_left
    (fun (mapped, retained) (name, loc) ->
      if source_map_site_status decoded name loc = "mapped" then mapped + 1, retained
      else mapped, retained + 1)
    (0, 0) locs

let source_sites_json decoded locs =
  list (List.map (fun (name, loc) ->
    obj [ field "name" (str name); field "location" (loc_json loc);
          field "status" (str (source_map_site_status decoded name loc)) ]) locs)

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

let report_error message =
  prerr_endline ("cardalog plan: " ^ message);
  1

type flagship = Fc01 | Fc03 | Fc05
type native = Bounded_auth

let flagship_of_string = function
  | "fc01" -> Some Fc01
  | "fc03" -> Some Fc03
  | "fc05" -> Some Fc05
  | _ -> None

type parser_config = {
  allow_compile_options : bool;
  require_flagship : bool;
  indexed_errors : bool;
  unknown_option_label : string;
  multiple_file_message : string;
}

type parsed_arguments = {
  input_file : string option;
  output_file : string option;
  source_map : bool;
  flagship : flagship option;
  native : native option;
  params_sidecar : string option;
  blueprint : string option;
}

let parse_args config args =
  let rec has_explicit_flagship = function
    | "-o" :: _output :: rest when config.allow_compile_options ->
        has_explicit_flagship rest
    | "--flagship" :: _ -> true
    | _ :: rest -> has_explicit_flagship rest
    | [] -> false
  in
  let indexed_errors = config.indexed_errors || has_explicit_flagship args in
  let error index message =
    if indexed_errors then Error (Printf.sprintf "%s (argument %d)" message index)
    else Error message
  in
  let rec loop index file output_file source_map selected native params_sidecar blueprint = function
    | [] ->
        (match file, selected, config.require_flagship with
         | None, _, _ -> error index "missing FILE"
         | Some _, None, true -> error index "missing --flagship"
         | Some input_file, flagship, false ->
             Ok { input_file = Some input_file; output_file; source_map; flagship; native; params_sidecar; blueprint }
         | Some input_file, Some flagship, true ->
             Ok { input_file = Some input_file; output_file; source_map; flagship = Some flagship; native; params_sidecar; blueprint })
    | "-o" :: [] when config.allow_compile_options ->
        error index "-o requires an argument"
    | "-o" :: output :: rest when config.allow_compile_options ->
        if output_file <> None then error index "duplicate -o"
        else loop (index + 2) file (Some output) source_map selected native params_sidecar blueprint rest
    | "--source-map" :: rest when config.allow_compile_options ->
        if source_map then error index "duplicate --source-map"
        else loop (index + 1) file output_file true selected native params_sidecar blueprint rest
    | "--blueprint" :: [] when config.allow_compile_options ->
        error index "--blueprint requires an argument"
    | "--blueprint" :: value :: rest when config.allow_compile_options ->
        if blueprint <> None then error index "duplicate --blueprint"
        else loop (index + 2) file output_file source_map selected native params_sidecar (Some value) rest
    | "--params" :: [] when config.allow_compile_options ->
        error index "--params requires an argument"
    | "--params" :: value :: rest when config.allow_compile_options ->
        (* R4-P1 (CLG-28): the deployment sidecar — the ONLY source of
           parameter values (SUB-PARAM-1: never source text). *)
        if params_sidecar <> None then error index "duplicate --params"
        else loop (index + 2) file output_file source_map selected native (Some value) blueprint rest
    | "--flagship" :: [] ->
        error index "--flagship requires a value"
    | "--flagship" :: value :: rest ->
        if selected <> None then error index "duplicate --flagship"
        else
          (match flagship_of_string value with
           | None -> error (index + 1) (Printf.sprintf "unknown --flagship value %S" value)
           | Some parsed -> loop (index + 2) file output_file source_map (Some parsed) native params_sidecar blueprint rest)
    | "--native" :: _ when config.allow_compile_options ->
        error index "retired option --native (bounded-auth is the default route)"
    | token :: _ when String.length token > 0 && token.[0] = '-' ->
        error index (Printf.sprintf "%s %S" config.unknown_option_label token)
    | path :: rest ->
        if file <> None then error index config.multiple_file_message
        else loop (index + 1) (Some path) output_file source_map selected native params_sidecar blueprint rest
  in
  loop 1 None None false None None None None args

let parse_flagship_args args =
  let config =
    { allow_compile_options = false; require_flagship = true; indexed_errors = true;
      unknown_option_label = "unknown option"; multiple_file_message = "multiple FILE arguments" }
  in
  match parse_args config args with
  | Error message -> Error message
  | Ok { input_file = Some input_file; flagship = Some flagship; _ } -> Ok (input_file, flagship)
  | Ok _ -> Error "invalid plan arguments"

type compile_options = {
  input_file : string;
  output_file : string option;
  source_map : bool;
  flagship : flagship option;
  native : native option;
  (* R4-P1 (CLG-28): the deployment sidecar path ([--params FILE]); values
     come ONLY from this file (SUB-PARAM-1). *)
  params_sidecar : string option;
  (* CIP-57 blueprint path ([--blueprint FILE]), annotated with the
     effective check policy. *)
  blueprint : string option;
}

let parse_compile_args args =
  let config =
    { allow_compile_options = true; require_flagship = false; indexed_errors = false;
      unknown_option_label = "unknown flag"; multiple_file_message = "unexpected extra argument" }
  in
  match parse_args config args with
  | Error message -> Error message
  | Ok { input_file = Some input_file; output_file; source_map; flagship; native; params_sidecar; blueprint } ->
      (match flagship, native with
       | Some _, Some _ -> Error "cannot combine --flagship with --native"
       | _ -> Ok { input_file; output_file; source_map; flagship; native; params_sidecar; blueprint })
  | Ok _ -> Error "missing FILE"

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

let decode_source_map source_map =
  match Cabol_backend.Source_map_v3_reader.decode
          ~empty_policy:Cabol_backend.Source_map_v3_reader.Require_nonempty source_map with
  | Ok decoded -> Ok decoded
  | Error error -> Error (Cabol_backend.Source_map_v3_reader.error_to_string error)

(* The live flagship compilers deliberately retain canonical template
   filenames while compiling.  The public API is a different provenance
   boundary: its canonical source entries are replaced with the actual input
   path after the canonical artifact has been compiled.  Decode before and
   after the rewrite so this remains a structural v3 operation, never a text
   substitution. *)
let rewrite_source_map_provenance ~canonical_sources ~actual_source source_map =
  if canonical_sources = [] then
    Error "source-map provenance rewrite requires a nonempty canonical source set"
  else if String.equal actual_source "" then
    Error "source-map provenance rewrite: actual source filename is empty"
  else
    match decode_source_map source_map with
    | Error message -> Error ("source-map provenance rewrite: " ^ message)
    | Ok _ ->
        (try
           match J.from_string source_map with
           | `Assoc fields ->
               (match List.assoc_opt "sources" fields with
                | Some (`List sources) ->
                    let source_names =
                      List.filter_map (function `String source -> Some source | _ -> None) sources
                    in
                    if List.length source_names <> List.length sources then
                      Error "source-map provenance rewrite requires sources to be an array of strings"
                    else if List.sort_uniq String.compare source_names <>
                            List.sort_uniq String.compare canonical_sources
                         || List.length source_names <> List.length canonical_sources then
                      Error
                        (Printf.sprintf
                           "source-map provenance rewrite found an unexpected canonical source set (expected %s)"
                           (String.concat "," canonical_sources))
                    else
                      let fields =
                        List.map
                          (fun (name, value) ->
                            if String.equal name "sources" then
                              name, `List (List.map (fun _ -> `String actual_source) sources)
                            else name, value)
                          fields
                      in
                      let rewritten = J.to_string (`Assoc fields) in
                      (match decode_source_map rewritten with
                       | Ok _ -> Ok rewritten
                       | Error message ->
                           Error ("source-map provenance rewrite produced an invalid map: " ^ message))
                | Some _ ->
                    Error "source-map provenance rewrite requires sources to be an array of strings"
                | None ->
                    Error "source-map provenance rewrite requires a sources field")
           | _ -> Error "source-map provenance rewrite requires an object root"
         with Yojson.Json_error message ->
           Error ("source-map provenance rewrite received invalid JSON: " ^ message))

let rewrite_source_map_locs ~actual_source (locs : Backend.Backend_input.source_map_locs) =
  let rewrite_loc (loc : Cabol_common.Ast.loc) = { loc with filename = actual_source } in
  { locs with
    loc_map = List.map (fun (name, loc) -> name, rewrite_loc loc) locs.loc_map;
    use_locs = List.map (fun (name, loc) -> name, rewrite_loc loc) locs.use_locs }

let finish_report ~flagship ~input_file ~compiled_source_file ~canonical_template_file ~checked_program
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
        let stats = source_map.Cabol_backend.Source_map_v3_reader.stats in
        if stats.source_count = 0 || stats.segment_count = 0 then report_error "source-map has no nonempty mappings"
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
            field "canonical_template_file" (str canonical_template_file);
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
                field "source_count" (int stats.source_count);
                field "name_count" (int stats.name_count);
                field "mapping_segment_count" (int stats.segment_count);
                field "segment_count" (int stats.segment_count);
                field "located_segment_count" (int stats.located_segment_count);
                field "named_segment_count" (int stats.named_segment_count);
                field "distinct_mapped_name_count" (int stats.distinct_mapped_name_count);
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

let run_fc01 ~input_file (plan : Fc01_live_plan.candidate) compiled =
  let source_artifacts = Fc01_live_cps.artifacts compiled in
  (match rewrite_source_map_provenance ~canonical_sources:[ plan.filename ]
           ~actual_source:input_file source_artifacts.source_map with
   | Error message -> report_error message
   | Ok source_map ->
       let source_metrics = Fc01_live_cps.metrics compiled in
       let metrics = { pretty_bytes = source_metrics.pretty_bytes; compact_bytes = source_metrics.compact_bytes;
                       source_map_bytes = String.length source_map;
                       build_fingerprint = source_metrics.build_fingerprint } in
       let artifacts = { pretty_text = source_artifacts.uplc_text; compact_text = source_artifacts.compact_uplc;
                         source_map;
                         build_fingerprint = source_artifacts.build_fingerprint } in
       (match require_source_map_locs ~flagship:"fc01" (Fc01_live_cps.source_map_locs compiled) with
   | Error message -> report_error message
   | Ok locs ->
       finish_report ~flagship:"fc01" ~input_file ~compiled_source_file:input_file
         ~canonical_template_file:plan.filename
         ~checked_program:plan.checked_program ~planner:(planner_json plan.analysis)
         ~bounds:[ "tx_signatory", plan.bounds.tx_signatory; "tx_validity_lower", plan.bounds.tx_validity_lower;
                   "tx_output", plan.bounds.tx_output; "fc01_vested", plan.bounds.fc01_vested ]
         ~associations:(fc01_associations plan) ~metrics ~artifacts
         ~metadata:(Fc01_live_cps.residual_mode compiled) ~serialization:(unavailable_serialization
           "selected opaque FC01 live compiler does not provide serialization sizes")
         ~source_map_locs:(rewrite_source_map_locs ~actual_source:input_file locs))
       )

let run_fc03 ~input_file (plan : Fc03_live_plan.candidate) compiled =
  let source_artifacts = Fc03_live_cps.artifacts compiled in
  (match rewrite_source_map_provenance ~canonical_sources:[ plan.filename ]
           ~actual_source:input_file source_artifacts.source_map with
   | Error message -> report_error message
   | Ok source_map ->
       let source_metrics = Fc03_live_cps.metrics compiled in
       let metrics = { pretty_bytes = source_metrics.pretty_bytes; compact_bytes = source_metrics.compact_bytes;
                       source_map_bytes = String.length source_map;
                       build_fingerprint = source_metrics.build_fingerprint } in
       let artifacts = { pretty_text = source_artifacts.uplc_text; compact_text = source_artifacts.compact_uplc;
                         source_map;
                         build_fingerprint = source_artifacts.build_fingerprint } in
       let serial = Fc03_live_cps.serialization compiled in
       (match require_source_map_locs ~flagship:"fc03" (Fc03_live_cps.source_map_locs compiled) with
   | Error message -> report_error message
   | Ok locs ->
       finish_report ~flagship:"fc03" ~input_file ~compiled_source_file:input_file
         ~canonical_template_file:plan.filename
         ~checked_program:plan.checked_program ~planner:(planner_json plan.analysis)
         ~bounds:[ "tx_signatory", plan.bounds.tx_signatory; "authorized_signer", plan.bounds.authorized_signer;
                   "present", plan.bounds.present; "threshold_met", plan.bounds.threshold_met ]
         ~associations:(fc03_associations plan) ~metrics ~artifacts
         ~metadata:(Fc03_live_cps.metadata compiled).residual_mode
         ~serialization:(serialization_json ~reason:"selected opaque FC03 live compiler did not provide serialization bytes"
           ~flat_bytes:serial.flat_bytes ~double_cbor_bytes:serial.double_cbor_bytes)
         ~source_map_locs:(rewrite_source_map_locs ~actual_source:input_file locs))
       )

let run_fc05 ~input_file (plan : Fc05_dispatch_plan.candidate) compiled =
  let source_artifacts = Fc05_dispatch_cps.artifacts compiled in
  (match rewrite_source_map_provenance
           ~canonical_sources:[ Fc05_dispatch_plan.canonical_filename;
                                Fc05_claim_plan.canonical_filename;
                                Fc05_cancel_plan.canonical_filename ]
           ~actual_source:input_file source_artifacts.source_map with
   | Error message -> report_error message
   | Ok source_map ->
       let source_metrics = Fc05_dispatch_cps.metrics compiled in
       let metrics = { pretty_bytes = source_metrics.pretty_bytes; compact_bytes = source_metrics.compact_bytes;
                       source_map_bytes = String.length source_map;
                       build_fingerprint = source_metrics.build_fingerprint } in
       let artifacts = { pretty_text = source_artifacts.uplc_text; compact_text = source_artifacts.compact_uplc;
                         source_map;
                         build_fingerprint = source_artifacts.build_fingerprint } in
       let serial = Fc05_dispatch_cps.serialization compiled in
       let associations = list [ association_json "claim" plan.claim; association_json "cancel" plan.cancel ] in
       (match require_source_map_locs ~flagship:"fc05" (Fc05_dispatch_cps.source_map_locs compiled) with
   | Error message -> report_error message
   | Ok locs ->
       finish_report ~flagship:"fc05" ~input_file ~compiled_source_file:input_file
         ~canonical_template_file:plan.filename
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
         ~source_map_locs:(rewrite_source_map_locs ~actual_source:input_file locs))
       )

type compile_artifact = {
  uplc_text : string;
  compact_uplc : string;
  source_map : string;
  build_fingerprint : string;
  residual_mode : Backend.Backend_artifacts.residual_mode option;
  fail_closed_stub : string option;
}

(** Lane 48 (G3): record the fail-closed stub fact in the map/blueprint,
    following the ruling-20 [Check_policy.annotate_json] pattern (an extra
    top-level field, present only when the stub fired). *)
let annotate_fail_closed_stub json message =
  let escape s =
    let buf = Buffer.create (String.length s) in
    String.iter
      (function
        | '"' -> Buffer.add_string buf "\\\""
        | '\\' -> Buffer.add_string buf "\\\\"
        | '\n' -> Buffer.add_string buf "\\n"
        | c -> Buffer.add_char buf c)
      s;
    Buffer.contents buf
  in
  let field = Printf.sprintf "\"fail_closed\":\"%s\"" (escape message) in
  match String.rindex_opt json '}' with
  | None -> json
  | Some brace ->
      let rec rend j =
        if
          j > 0
          && (json.[j - 1] = ' ' || json.[j - 1] = '\t'
             || json.[j - 1] = '\n' || json.[j - 1] = '\r')
        then rend (j - 1)
        else j
      in
      let body_end = rend brace in
      let needs_comma =
        body_end > 0 && json.[body_end - 1] <> '{' && json.[body_end - 1] <> '['
      in
      let insert = (if needs_comma then "," else "") ^ field in
      String.sub json 0 body_end
      ^ insert
      ^ String.sub json body_end (String.length json - body_end)

type failure_phase =
  | Phase_io
  | Phase_parse
  | Phase_checked
  | Phase_planner
  | Phase_recursion
  | Phase_specialization
  | Phase_surface
  | Phase_bounded_auth

type compile_failure = {
  phase : failure_phase;
  code : string;
  span : Syntax.span;
  message : string;
}

let phase_name = function
  | Phase_io -> "io"
  | Phase_parse -> "parse"
  | Phase_checked -> "checked"
  | Phase_planner -> "planner"
  | Phase_recursion -> "recursion"
  | Phase_specialization -> "specialization"
  | Phase_surface -> "surface"
  | Phase_bounded_auth -> "bounded-auth"

let default_failure_span filename =
  {
    Syntax.start_pos = { filename; line = 1; column = 1 };
    end_pos = { filename; line = 1; column = 1 };
  }

let format_compile_failure (failure : compile_failure) =
  match failure.phase with
  | Phase_io -> failure.message
  | Phase_surface ->
      (* Preserve machine FE codes (E277x/E278x/…) in human CLI output so
         Surface/family refusals do not collapse to message-only text. *)
      if
        String.length failure.code >= 6
        && String.sub failure.code 0 5 = "CLOG-"
        && failure.code <> "CLOG-SURFACE"
      then
        Printf.sprintf "%s: %s: %s" failure.code
          (Syntax.string_of_span failure.span) failure.message
      else failure.message
  | Phase_parse | Phase_checked | Phase_planner | Phase_recursion
  | Phase_specialization | Phase_bounded_auth ->
      Printf.sprintf "%s: %s: %s" failure.code
        (Syntax.string_of_span failure.span) failure.message

let failure_origin = function
  | Phase_io | Phase_parse -> Cabol_backend.Diagnostic.Parser
  | Phase_checked -> Cabol_backend.Diagnostic.Typing
  | Phase_planner | Phase_recursion -> Cabol_backend.Diagnostic.Domain
  | Phase_specialization | Phase_surface | Phase_bounded_auth ->
      Cabol_backend.Diagnostic.Lowering

let compile_failure_diagnostics (failure : compile_failure) =
  let column value = max 0 (value - 1) in
  let primary =
    {
      Cabol_backend.Diagnostic.filename = failure.span.start_pos.filename;
      line_start = failure.span.start_pos.line;
      line_end = failure.span.end_pos.line;
      col_start = column failure.span.start_pos.column;
      col_end = column failure.span.end_pos.column;
    }
  in
  [
    Cabol_backend.Diagnostic.error ~code:failure.code ~message:failure.message
      ~primary ~origin:(failure_origin failure.phase) ~language_id:"cardalog"
      ~notes:
        [ Printf.sprintf "cardalog phase %s" (phase_name failure.phase) ]
      ();
  ]

(** Closed [cabol.family.diagnostic/v1] line: schema + code + span only.
    D-DIAG spans are protocol 1-based source columns from [failure.span]
    ([Span.make] requires values > 0). Backend [Diagnostic.loc] stays
    0-based via [compile_failure_diagnostics]. *)
let family_diagnostic_json (failure : compile_failure) =
  let line_start = failure.span.start_pos.line in
  let column_start = max 1 failure.span.start_pos.column in
  let line_end = failure.span.end_pos.line in
  let column_end = max 1 failure.span.end_pos.column in
  let code = failure.code in
  match
    Cabol_family_evidence.Family_diagnostic_cli.stderr_line ~code ~line_start
      ~column_start ~line_end ~column_end
  with
  | Some line -> line
  | None ->
      Yojson.Safe.to_string
        (`Assoc
           [
             ("schema", `String "cabol.family.diagnostic/v1");
             ("code", `String code);
             ( "span",
               `Assoc
                 [
                   ("line_start", `Int line_start);
                   ("column_start", `Int column_start);
                   ("line_end", `Int line_end);
                   ("column_end", `Int column_end);
                 ] );
           ])
      ^ "\n"


type prepared_bounded_auth = {
  input_file : string;
  source : string;
  formatted_source : string;
  candidate : Bounded_auth_plan.candidate;
  compiled : Bounded_auth_cps.compiled;
  artifact : Bounded_auth_cps.artifact_view;
  metrics : Bounded_auth_cps.artifact_metrics;
  manifest : string;
  plan_evidence : string;
  explanation : string;
}


type general_plan = {
  input_file : string;
  stamp : string;
  residual_mode : string;
  uplc_bytes : int;
  compact_bytes : int;
  source_map_bytes : int;
  build_fingerprint : string;
}

let general_plan_of_artifact ~input_file (artifact : compile_artifact) :
    general_plan =
  { input_file;
    stamp = Backend.Backend_artifacts.cli_stamp_of_option artifact.residual_mode;
    residual_mode =
      (match artifact.residual_mode with
       | Some mode -> Backend.Backend_artifacts.string_of_residual_mode mode
       | None -> "none");
    uplc_bytes = String.length artifact.uplc_text;
    compact_bytes = String.length artifact.compact_uplc;
    source_map_bytes = String.length artifact.source_map;
    build_fingerprint = artifact.build_fingerprint }

let general_plan_stamp (plan : general_plan) : string = plan.stamp

let general_plan_render (plan : general_plan) : string =
  Printf.sprintf
    "file=%s\nroute=general\nstamp=%s\nresidual_mode=%s\nuplc_bytes=%d\ncompact_bytes=%d\nsource_map_bytes=%d\nbuild_fingerprint=%s\n"
    plan.input_file plan.stamp plan.residual_mode plan.uplc_bytes
    plan.compact_bytes plan.source_map_bytes plan.build_fingerprint



let locked_skeleton_line source =
  let rec go n = function
    | [] -> 1
    | line :: rest ->
        let trimmed = String.trim line in
        if trimmed <> "" && trimmed.[0] <> '%' && String.length trimmed >= 2
           && trimmed.[0] = ':' && trimmed.[1] = '-'
        then n
        else go (n + 1) rest
  in
  go 1 (String.split_on_char '\n' source)

let locked_route_failure ~input_file source =
  let line = locked_skeleton_line source in
  { phase = Phase_parse;
    code = "CLOG-LOCKED-ROUTE";
    span =
      { Syntax.start_pos = { filename = input_file; line; column = 1 };
        end_pos = { filename = input_file; line; column = 1 } };
    message =
      Printf.sprintf
        "locked-surface module program (its `:- module(...)` skeleton starts at \
         line %d); the locked route is `cardalog check`, `cardalog compile`, \
         `cardalog cost`, and `cardalog map` (general lowering, EP-F1 M2), and \
         this command is not on it"
        line }

(* ADDENDUM 12(3)(7) (lane 94 r25): older-route retirement. The locked
   `:- module(...)` surface is the only CardaLog surface that ships: every
   source the locked reader does not own is refused at the CLI with this
   one located error naming the locked forward form, and never produces
   an artifact. No env var, flag or hook re-enables an older route. *)
let retired_code = "CLOG-SURFACE-RETIRED"

let retired_forward_guidance =
  "CardaLog's one forward surface is the locked module form: a \
   `:- module(name, [entry/1]).` header as the first statement, checked \
   by the locked reader and lowered by the locked route (`cardalog \
   check`, `cardalog compile`, `cardalog cost`, `cardalog map`). The \
   model program is examples/cardalog/shared_signer.clog. \
   Rewrite the policy on the locked surface, keeping the accept/reject \
   verdicts; a payment key spells pkh('<56 hex characters>'). The \
   bounded-auth/typed, family-port, Surface, narrowing and residual-line \
   routes no longer compile."

let retired_surface_failure ~input_file : compile_failure =
  { phase = Phase_parse;
    code = retired_code;
    span = default_failure_span input_file;
    message =
      "this source is not the locked module form. " ^ retired_forward_guidance
  }

let first_neck_directive source : (int * string) option =
  (* First 1-based line number and trimmed form of the line opening a `:-`
     directive; [None] when the file has none. *)
  let rec go n = function
    | [] -> None
    | line :: rest ->
        let trimmed = String.trim line in
        if trimmed <> "" && trimmed.[0] <> '%' && String.length trimmed >= 2
           && trimmed.[0] = ':' && trimmed.[1] = '-'
        then Some (n, trimmed)
        else go (n + 1) rest
  in
  go 1 (String.split_on_char '\n' source)

let take_lines count lines =
  let rec go remaining acc = function
    | [] -> List.rev acc
    | line :: rest ->
        if remaining <= 0 then List.rev acc else go (remaining - 1) (line :: acc) rest
  in
  go count [] lines

let is_module_neck trimmed =
  let neck = String.trim (String.sub trimmed 2 (String.length trimmed - 2)) in
  String.starts_with ~prefix:"module(" neck
  || String.starts_with ~prefix:"module " neck
  || String.starts_with ~prefix:"module\t" neck

let locked_owned source =
  (* The skeleton gate owns locked modules. The lenient second disjunct
     keeps a locked module with a lex fault before its header (e.g. an
     unterminated string) locked-owned, so the locked reader reports its
     located fault instead of the retirement diagnostic. A `:- module(`
     neck line preceded by lexable content is a mixed source and retires;
     any other `:-`-directive (residual_sc, scalar, constructor,
     context, ...) or no directive at all is not the locked form. *)
  Locked_surface.has_module_skeleton source
  ||
  match first_neck_directive source with
  | None -> false
  | Some (line_no, trimmed) ->
      if not (is_module_neck trimmed) then false
      else
        let prefix =
          String.concat "\n" (take_lines (line_no - 1) (String.split_on_char '\n' source))
        in
        (match Syntax.lex_tokens prefix with Error _ -> true | Ok _ -> false)

let failure_of_locked_error (error : Locked_surface.locked_error) =
  { phase =
      (match error.Locked_core.kind with
       | `Parse -> Phase_parse
       | `Checked -> Phase_checked);
    code = error.Locked_core.code;
    span = error.Locked_core.span;
    message = error.Locked_core.message }

let locked_check_ok ~input_file ~source = function
  | Error error -> Error (failure_of_locked_error error)
  | Ok summary ->
      Ok (Locked_surface.manifest_json ~input_file ~source summary)

let prepare_bounded_auth_structured_with ~requested_optimization:_ ~input_file =
  match read_file input_file with
  | Error message ->
      Error
        {
          phase = Phase_io;
          code = "CLOG-E-IO";
          span = default_failure_span input_file;
          message = Printf.sprintf "cannot read %S: %s" input_file message;
        }
  | Ok source when locked_owned source ->
      Error (locked_route_failure ~input_file source)
  | Ok _source -> Error (retired_surface_failure ~input_file)

let prepare_bounded_auth_structured ~input_file =
  prepare_bounded_auth_structured_with ~requested_optimization:None ~input_file

let prepare_bounded_auth_with ~requested_optimization ~input_file =
  match prepare_bounded_auth_structured_with ~requested_optimization ~input_file with
  | Ok prepared -> Ok prepared
  | Error failure -> Error (format_compile_failure failure)

let prepare_bounded_auth ~input_file =
  prepare_bounded_auth_with ~requested_optimization:None ~input_file

let check_bounded_auth prepared = prepared.manifest
let format_bounded_auth prepared = prepared.formatted_source
let plan_bounded_auth prepared = prepared.plan_evidence
let explain_bounded_auth prepared = prepared.explanation
let map_bounded_auth prepared = prepared.artifact.source_map


(* Q-R route landing: the base check route. Locked modules run the locked
   checker (well-formedness against the locked register); every other
   source runs the bounded-auth preparation exactly as before, so no
   existing check outcome can change. *)
let check_route_structured ~input_file =
  match read_file input_file with
  | Error message ->
      Error
        {
          phase = Phase_io;
          code = "CLOG-E-IO";
          span = default_failure_span input_file;
          message = Printf.sprintf "cannot read %S: %s" input_file message;
        }
  | Ok source when locked_owned source -> (
      match
        locked_check_ok ~input_file ~source
          (Locked_surface.check_program ~filename:input_file source)
      with
      | Error _ as error -> error
      | Ok manifest ->
          (* ADDENDUM 13(6) (lane 94 r23): [check] prints the R1
             always-accept warning too. The lowering runs quietly (no
             artifact is published and no stub warning is emitted);
             a lowering miss after a passing check stays silent, and
             the manifest is unchanged. *)
          (match Locked_lower.r1_check_warning ~filename:input_file source with
          | Some span -> prerr_endline (R1_warning.format ~command:"check" span)
          | None -> ());
          Ok manifest)
  | Ok _source -> Error (retired_surface_failure ~input_file)

type bounded_runtime = Accept | Reject of string | Unsupported of string

let nonempty_detail fallback detail = if String.trim detail = "" then fallback else detail

let bounded_context signers =
  Fixture.to_script_context_data ~signatories:signers ~validity_lower:0
    (Fixture.Spending
       { tx_id = "cardalog-lc1a"; out_index = 0; redeemer_int = 0;
         deadline_posix_ms = 0; lovelace_have = 0; lovelace_need = 0;
         datum_beneficiary = "cardalog-lc1a" })

let evaluate_bounded prepared signers =
  match Bounded_auth_cps.evaluate prepared.compiled (bounded_context signers) with
  | Backend.Eval_reference.Success (Backend.Eval_reference.VConst U.Unit) -> Accept
  | Backend.Eval_reference.Success _ -> Unsupported "reference evaluator returned non-unit success"
  | Backend.Eval_reference.Failure message ->
      Reject (nonempty_detail "reference evaluator returned a real failure" message)
  | Backend.Eval_reference.Unsupported message ->
      Unsupported (nonempty_detail "reference evaluator does not support this result" message)

let bounded_runtime_json = function
  | Accept -> obj [ field "status" (str "Accept"); field "detail" null ]
  | Reject message -> obj [ field "status" (str "Reject"); field "detail" (str message) ]
  | Unsupported message -> obj [ field "status" (str "Unsupported"); field "detail" (str message) ]

let signers_json signers = list (List.map str signers)

type bounded_auth_status =
  | Bounded_auth_accept
  | Bounded_auth_reject
  | Bounded_auth_unsupported

let bounded_auth_status = function
  | Accept -> Bounded_auth_accept
  | Reject _ -> Bounded_auth_reject
  | Unsupported _ -> Bounded_auth_unsupported

let eval_bounded_auth_with_status prepared signers =
  let runtime = evaluate_bounded prepared signers in
  (J.to_string (obj [ field "schema" (str "cardalog.lc1a.eval.v1");
                      field "route" (str "bounded-auth"); field "signers" (signers_json signers);
                      field "runtime" (bounded_runtime_json runtime) ]),
   bounded_auth_status runtime)

let eval_bounded_auth prepared signers =
  fst (eval_bounded_auth_with_status prepared signers)

let cost_bounded_auth_with_status prepared signers =
  let runtime = evaluate_bounded prepared signers in
  let metrics = prepared.metrics in
  (J.to_string (obj [ field "schema" (str "cardalog.lc1a.cost.v1");
                      field "route" (str "bounded-auth"); field "signers" (signers_json signers);
                      field "runtime" (bounded_runtime_json runtime);
                      field "cost_status" (str "Uncosted"); field "cpu" null; field "memory" null;
                      field "reason" (str "the in-tree evaluator is unmetered; no Cardano execution-unit meter was run");
                      field "artifacts" (obj [ field "pretty_uplc_bytes" (int metrics.pretty_bytes);
                        field "compact_uplc_bytes" (int metrics.compact_bytes);
                        field "source_map_bytes" (int metrics.source_map_bytes) ]) ]),
   bounded_auth_status runtime)

let loc_to_syntax_span (loc : Cabol_backend.Diagnostic.loc) : Syntax.span =
  {
    Syntax.start_pos =
      {
        filename = loc.filename;
        line = loc.line_start;
        column = loc.col_start + 1;
      };
    end_pos =
      {
        filename = loc.filename;
        line = loc.line_end;
        column = loc.col_end + 1;
      };
  }

(** {1 R4-P1 — deployment sidecar binding (CLG-28, SUB-PARAM-1)}

    The canonical surface's [PARAM name/1.] declarations name the leading
    binders; the VALUES come only from the deployment sidecar referenced by
    [cardalog compile FILE --params SIDECAR]. This section binds that file
    against the source's declared names through the substrate contract
    ([Apply_params.parse_and_bind]: exact names, declaration order, Plutus
    Data CBOR values, fail-closed) and maps the substrate's located
    [BE-PARAM-*] diagnostics onto the CLI failure envelope with the
    sidecar's own primary location. *)

(** The canonical [PARAM name/1.] declarations of a source, in declaration
    order. Programs the canonical grammar cannot parse (typed, locked,
    residual-sc) declare no parameters on this route. *)
let declared_param_names (source : string) : string list =
  match Surface.parse source with
  | Ok prog ->
      List.filter_map
        (function Surface.Param { name; _ } -> Some name | _ -> None)
        prog
  | Error _ -> []

(* R4-P1 (CLG-28, lane 91 r9): the locked surface's `:- param(name/1).`
   declarations, in declaration order, as bare binder names ([] when the
   source is not a locked module or does not check). The summary carries
   "name/arity" strings; relation names never contain a slash, so the
   arity suffix strips cleanly. *)
let locked_declared_param_names (source : string) : string list =
  match Locked_surface.check_program ~filename:"<params>" source with
  | Ok summary ->
      List.map
        (fun s ->
          match String.split_on_char '/' s with
          | name :: _ -> name
          | [] -> s)
        summary.Locked_surface.declared_params
  | Error _ -> []

(* R3-B2 (lane 91 r10, SECURITY) + N1 (lane 91 r12): the locked
   `:- param` route's BE-PARAM-TYPE expectations, from the checker's
   own resolved `:- argument` types (the family's posture, as in
   pascard/adabasic/karda): [payment_key_hash] takes exactly 28 bytes,
   [integer] takes an integer; [tx_info]/data/untyped positions take any
   Data. The list is declaration-driven ([typed.param_types]): EVERY
   declared parameter is checked, called or not — an uncalled
   parameter's value is dead in the artifact but its sidecar value
   must still fit the declared type. *)
let locked_param_expectations (source : string) :
    Cabol_backend.Apply_params.param_expect list =
  let param_types =
    match Locked_surface.check_program_typed ~filename:"<params>" source with
    | Error _ -> []
    | Ok typed -> typed.Locked_typed.param_types
  in
  List.map
    (fun (name, value_type) ->
      let shape, label =
        match value_type with
        | Some Locked_core.LInteger ->
            (Cabol_backend.Apply_params.Integer_data, "is declared Integer")
        | Some (Locked_core.LNamed nominated)
          when String.equal nominated "payment_key_hash" ->
            ( Cabol_backend.Apply_params.Bytes_data (Some 28),
              "is declared PaymentKeyHash (28 bytes)" )
        | _ -> (Cabol_backend.Apply_params.Any_data, "")
      in
      {
        Cabol_backend.Apply_params.pe_name = name;
        pe_shape = shape;
        pe_label = label;
      })
    param_types

let locked_cost_refusal ~input_file ~source : compile_failure option =
  (* R4-P1 (CLG-28, lane 91 r9): without a sidecar a param-bearing
     module only has the curried AUDIT form, which takes the deployment
     values before the script context — evaluating it against a bare
     script context would misapply. Refuse loudly (like karda eval/cost
     on param sources) instead of metering the audit form. *)
  (match locked_declared_param_names source with
  | [] -> None
  | names ->
      Some
        { phase = Phase_surface;
          code = "BE-PARAM-AUDIT";
          span = default_failure_span input_file;
          message =
            Printf.sprintf
              "this module declares deployment parameter(s) %s; cost needs the applied instance — compile with --params <sidecar.json> first (SUB-PARAM-1: the curried audit form is not deployable)"
              (String.concat ", " names);
        })

let failure_of_param_diagnostics ~fallback (diagnostics : Cabol_backend.Diagnostic.t list)
    : compile_failure =
  (* The sidecar is deployment input: a refusal here is FINAL (the compile
     must never silently proceed without the values it was handed). Phase
     [Phase_parse] is the ownership class for "an input failed to
     parse/validate" — parse and IO failures are final through the whole
     compile pipeline. *)
  let diagnostic =
    match List.find_opt (fun (d : Cabol_backend.Diagnostic.t) -> d.severity = Cabol_backend.Diagnostic.Error) diagnostics with
    | Some d -> d
    | None ->
        Cabol_backend.Diagnostic.error ~code:"BE-PARAM-SIDECAR"
          ~message:"sidecar refused (no diagnostic)" () 
  in
  let span =
    match diagnostic.Cabol_backend.Diagnostic.primary with
    | Some loc -> loc_to_syntax_span loc
    | None -> fallback
  in
  { phase = Phase_parse;
    code = diagnostic.Cabol_backend.Diagnostic.code;
    span;
    message = diagnostic.Cabol_backend.Diagnostic.message }

(* Read + bind a sidecar against the source's declared parameter names,
   then validate every bound value against [expect] (the family's
   BE-PARAM-TYPE posture). [Ok []] for an empty sidecar and no
   declarations. *)
let bind_sidecar ~input_file ~declared ~expect ~path :
    (Cabol_backend.Backend_config.script_param list, compile_failure) result =
  match read_file path with
  | Error message ->
      Error
        { phase = Phase_io;
          code = "CLOG-E-IO";
          span = default_failure_span input_file;
          message = Printf.sprintf "cannot read params sidecar %S: %s" path message;
        }
  | Ok text -> (
      match Cabol_backend.Apply_params.parse_and_bind ~declared ~path ~text with
      | Error diagnostics ->
          Error
            (failure_of_param_diagnostics ~fallback:(default_failure_span input_file)
               diagnostics)
      | Ok params -> (
          match
            Cabol_backend.Apply_params.check_types ~sidecar:(path, text) ~expect params
          with
          | [] -> Ok params
          | diagnostics ->
              Error
                (failure_of_param_diagnostics
                   ~fallback:(default_failure_span input_file)
                   diagnostics)))

(* EP-F1 M2: the locked compile route. A locked module that lowers
   produces the same artifact shape as the bounded route; a module with
   an unlowerable goal refuses with the located CLOG-E31xx refusal. *)
type locked_prepared = {
  locked_input_file : string;
  locked_source : string;
  locked_artifacts : Backend.Backend_artifacts.t;
  locked_artifact : compile_artifact;
}

let failure_of_locked_lower (error : Locked_lower.error) =
  { phase = Phase_surface; code = error.code; span = error.span; message = error.message }

(* [direct] marks a direct library call (no ambient policy was
   established by a CLI wrapper): the artifact map carries the effective
   policy annotation here, mirroring the pre-wrapper [offered_policy]
   test. The CLI annotates in main instead. *)
let compile_locked_structured ~direct ~requested_optimization ~output_file ~input_file ~source
    ~(params_sidecar : string option) =
  (* R4-P1 (CLG-28, lane 91 r9): the deployment sidecar binds against the
     locked `:- param` declarations (SUB-PARAM-1); with no sidecar the
     lowerer takes the declared-unvalued AUDIT form. *)
  let bound_params =
    match params_sidecar with
    | None -> Ok []
    | Some path ->
        bind_sidecar ~input_file ~declared:(locked_declared_param_names source)
          ~expect:(locked_param_expectations source) ~path
  in
  match bound_params with
  | Error failure -> Error failure
  | Ok script_params -> (
      match
        Locked_lower.compile_with ?requested_optimization ?output_file ~script_params
          ~filename:input_file source
      with
  | Error error -> Error (failure_of_locked_lower error)
  | Ok compiled -> (
      match compiled.outcome.Backend.Compile.artifacts with
      | None ->
          Error
            {
              phase = Phase_surface;
              code = "CLOG-E3104";
              span = default_failure_span input_file;
              message = "backend returned no artifacts for the lowered locked module";
            }
      | Some artifacts -> (
          match (artifacts.uplc_compact_text, artifacts.source_map_v3) with
          | Some compact, Some source_map ->
              let source_map =
                if direct then
                  Cabol_common.Check_policy.annotate_json source_map
                    compiled.policy
                else source_map
              in
              Ok
                { uplc_text = artifacts.uplc_text;
                  compact_uplc = compact;
                  source_map;
                  build_fingerprint = artifacts.build_fingerprint;
                  residual_mode = artifacts.residual_mode;
                  fail_closed_stub = compiled.fail_closed_stub;
                }
          | None, _ ->
              Error
                {
                  phase = Phase_surface;
                  code = "CLOG-E3104";
                  span = default_failure_span input_file;
                  message = "backend returned no compact UPLC for the lowered locked module";
                }
          | _, None ->
              Error
                {
                  phase = Phase_surface;
                  code = "CLOG-E3104";
                  span = default_failure_span input_file;
                  message = "backend returned no source map for the lowered locked module";
                })))

(* [None] when the file is not a locked module; [Error] when it is one
   but does not compile. *)
let prepare_locked_if_module ~input_file =
  match read_file input_file with
  | Error message ->
      Error
        {
          phase = Phase_io;
          code = "CLOG-E-IO";
          span = default_failure_span input_file;
          message = Printf.sprintf "cannot read %S: %s" input_file message;
        }
  | Ok source when locked_owned source -> (
      match Locked_lower.compile ~filename:input_file source with
      | Error error -> Error (failure_of_locked_lower error)
      | Ok compiled -> (
          match compiled.outcome.Backend.Compile.artifacts with
          | None ->
              Error
                {
                  phase = Phase_surface;
                  code = "CLOG-E3104";
                  span = default_failure_span input_file;
                  message = "backend returned no artifacts for the lowered locked module";
                }
          | Some artifacts -> (
              match (artifacts.uplc_compact_text, artifacts.source_map_v3) with
              | Some compact, Some source_map ->
                  let source_map =
                    if !Locked_lower.offered_policy = None then
                      Cabol_common.Check_policy.annotate_json source_map
                        compiled.policy
                    else source_map
                  in
                  let artifact =
                    { uplc_text = artifacts.uplc_text;
                      compact_uplc = compact;
                      source_map;
                      build_fingerprint = artifacts.build_fingerprint;
                      residual_mode = artifacts.residual_mode;
                      fail_closed_stub = None;
                    }
                  in
                  Ok
                    (Some
                       { locked_input_file = input_file;
                         locked_source = source;
                         locked_artifacts = artifacts;
                         locked_artifact = artifact;
                       })
              | _ ->
                  Error
                    {
                      phase = Phase_surface;
                      code = "CLOG-E3104";
                      span = default_failure_span input_file;
                      message =
                        "backend returned no compact UPLC or source map for the lowered locked module";
                    })))
  | Ok _source -> Error (retired_surface_failure ~input_file)

let map_locked prepared = prepared.locked_artifact.source_map

let evaluate_locked prepared signers =
  match
    Backend.Eval_reference.evaluate_validator_with_data prepared.locked_artifacts
      (bounded_context signers)
  with
  | Backend.Eval_reference.Success (Backend.Eval_reference.VConst U.Unit) -> Accept
  | Backend.Eval_reference.Success _ -> Unsupported "reference evaluator returned non-unit success"
  | Backend.Eval_reference.Failure message ->
      Reject (nonempty_detail "reference evaluator returned a real failure" message)
  | Backend.Eval_reference.Unsupported message ->
      Unsupported (nonempty_detail "reference evaluator does not support this result" message)

let cost_locked_with_status prepared signers =
  let runtime = evaluate_locked prepared signers in
  let artifact = prepared.locked_artifact in
  (J.to_string (obj [ field "schema" (str "cardalog.locked.cost.v1");
                      field "route" (str "locked-surface"); field "signers" (signers_json signers);
                      field "runtime" (bounded_runtime_json runtime);
                      field "cost_status" (str "Uncosted"); field "cpu" null; field "memory" null;
                      field "reason" (str "the in-tree evaluator is unmetered; no Cardano execution-unit meter was run");
                      field "artifacts" (obj [ field "pretty_uplc_bytes" (int (String.length artifact.uplc_text));
                        field "compact_uplc_bytes" (int (String.length artifact.compact_uplc));
                        field "source_map_bytes" (int (String.length artifact.source_map)) ]) ]),
   bounded_auth_status runtime)

let cost_bounded_auth prepared signers =
  fst (cost_bounded_auth_with_status prepared signers)

type canonical_compiled =
  | Compiled_fc01 of Fc01_live_plan.candidate * Fc01_live_cps.compiled
  | Compiled_fc03 of Fc03_live_plan.candidate * Fc03_live_cps.compiled
  | Compiled_fc05 of Fc05_dispatch_plan.candidate * Fc05_dispatch_cps.compiled

(** The first 1-based line at which [actual] differs from [canonical]
    (including one file having more lines than the other). *)
let first_differing_line ~canonical ~actual : (int * string) option =
  let rec go n canonical_lines actual_lines =
    match (canonical_lines, actual_lines) with
    | [], [] -> None
    | canonical_line :: rest_c, actual_line :: rest_a ->
        if canonical_line <> actual_line then Some (n, actual_line)
        else go (n + 1) rest_c rest_a
    | [], actual_line :: _ -> Some (n, actual_line)
    | _ :: _, [] -> Some (n, "")
  in
  go 1
    (String.split_on_char '\n' canonical)
    (String.split_on_char '\n' actual)

(** The flagship canonical-source refusal: a LOCATED, explanatory boundary.

    The refusal itself is the honest boundary (the flagship route's plan and
    lowering are pinned to the retained canonical fixture program — it is a
    canonical-fixture compiler, not a general one), so the diagnostic says
    exactly that: which route was selected, which canonical file (and bytes)
    it accepts, the first line of the GIVEN source that differs, and which
    route compiles a modified policy instead. *)
let canonical_mismatch_message ~input_file ~flagship_name ~canonical_source
    ~canonical_filename (source : string) : string =
  let boundary =
    Printf.sprintf
      "the --flagship %s route accepts ONLY the retained canonical source \
       %s: this route's plan and lowering are pinned to that exact program, \
       so any edited source cannot take it. To compile a modified policy, \
       use the general route: cardalog compile FILE (no --flagship)"
      flagship_name canonical_filename
  in
  match first_differing_line ~canonical:canonical_source ~actual:source with
  | Some (line, actual_line) ->
      Printf.sprintf "%s:%d:1: canonical-source mismatch: %s First \
                      difference from %s is at line %d: %S"
        input_file line boundary canonical_filename line actual_line
  | None ->
      (* Byte-identical sources reach the checked-structure comparison; a
         mismatch there is an internal inconsistency, still located at the
         whole input file. *)
      Printf.sprintf "%s:1:1: canonical-source mismatch: %s (the source \
                      bytes match %s, but the checked semantic structure \
                      differs from the retained plan)"
        input_file boundary canonical_filename

let compile_canonical_checked ?requested_optimization ~input_file ~source ~checked_input flagship =
  match flagship with
  | Fc01 ->
      (match Fc01_live_plan.build () with
       | Error error -> Error (Fc01_live_plan.string_of_error error)
       | Ok plan ->
           if source <> Fc01_live_plan.canonical_source then
             Error (canonical_mismatch_message ~input_file ~flagship_name:"fc01"
                      ~canonical_source:Fc01_live_plan.canonical_source
                      ~canonical_filename:Fc01_live_plan.canonical_filename
                      source)
           else if semantic_checked_program checked_input <>
                   semantic_checked_program plan.checked_program then
             Error (canonical_mismatch_message ~input_file ~flagship_name:"fc01"
                      ~canonical_source:Fc01_live_plan.canonical_source
                      ~canonical_filename:Fc01_live_plan.canonical_filename
                      source)
           else
             (match Fc01_live_cps.compile_with ?requested_optimization plan with
              | Error error -> Error (Fc01_live_cps.string_of_error error)
              | Ok compiled -> Ok (Compiled_fc01 (plan, compiled))))
  | Fc03 ->
      (match Fc03_live_plan.build () with
       | Error error -> Error (Fc03_live_plan.string_of_error error)
       | Ok plan ->
           if source <> Fc03_live_plan.canonical_source then
             Error (canonical_mismatch_message ~input_file ~flagship_name:"fc03"
                      ~canonical_source:Fc03_live_plan.canonical_source
                      ~canonical_filename:Fc03_live_plan.canonical_filename
                      source)
           else if semantic_checked_program checked_input <>
                   semantic_checked_program plan.checked_program then
             Error (canonical_mismatch_message ~input_file ~flagship_name:"fc03"
                      ~canonical_source:Fc03_live_plan.canonical_source
                      ~canonical_filename:Fc03_live_plan.canonical_filename
                      source)
           else
             (match Fc03_live_cps.compile_with ?requested_optimization plan with
              | Error error -> Error (Fc03_live_cps.string_of_error error)
              | Ok compiled -> Ok (Compiled_fc03 (plan, compiled))))
  | Fc05 ->
      (match Fc05_dispatch_plan.build () with
       | Error error -> Error (Fc05_dispatch_plan.string_of_error error)
       | Ok plan ->
           if source <> Fc05_dispatch_plan.canonical_source then
             Error (canonical_mismatch_message ~input_file ~flagship_name:"fc05"
                      ~canonical_source:Fc05_dispatch_plan.canonical_source
                      ~canonical_filename:Fc05_dispatch_plan.canonical_filename
                      source)
           else if semantic_checked_program checked_input <>
                   semantic_checked_program plan.checked_program then
             Error (canonical_mismatch_message ~input_file ~flagship_name:"fc05"
                      ~canonical_source:Fc05_dispatch_plan.canonical_source
                      ~canonical_filename:Fc05_dispatch_plan.canonical_filename
                      source)
           else
             (match Fc05_dispatch_cps.compile_with ?requested_optimization plan with
              | Error error -> Error (Fc05_dispatch_cps.string_of_error error)
              | Ok compiled -> Ok (Compiled_fc05 (plan, compiled))))

let compile_canonical_file ?requested_optimization ~input_file flagship =
  match read_file input_file with
  | Error message -> Error (Printf.sprintf "cannot read %S: %s" input_file message)
  | Ok source when not (locked_owned source) ->
      (* ADDENDUM 12(3)(7) (lane 94 r25): --flagship never lowers a
         non-locked source; one plain located retirement error, no artifact. *)
      Error
        (Printf.sprintf "CLOG-SURFACE-RETIRED: %s:1:1: this source is not the locked module form. %s"
           input_file retired_forward_guidance)
  | Ok source ->
      (match parse_and_check ~filename:input_file source with
       | Error message -> Error message
       | Ok checked_input -> compile_canonical_checked ?requested_optimization ~input_file ~source ~checked_input flagship)

let compile_artifact ~input_file = function
  | Compiled_fc01 (plan, compiled) ->
      let artifact : Fc01_live_cps.artifact_view = Fc01_live_cps.artifacts compiled in
      (match rewrite_source_map_provenance ~canonical_sources:[ plan.filename ]
               ~actual_source:input_file artifact.source_map with
       | Error message -> Error message
       | Ok source_map ->
           Ok { uplc_text = artifact.uplc_text; compact_uplc = artifact.compact_uplc;
                source_map; build_fingerprint = artifact.build_fingerprint;
                residual_mode = Fc01_live_cps.residual_mode compiled;
                fail_closed_stub = None })
  | Compiled_fc03 (plan, compiled) ->
      let artifact : Fc03_live_cps.artifact_view = Fc03_live_cps.artifacts compiled in
      (match rewrite_source_map_provenance ~canonical_sources:[ plan.filename ]
               ~actual_source:input_file artifact.source_map with
       | Error message -> Error message
       | Ok source_map ->
           Ok { uplc_text = artifact.uplc_text; compact_uplc = artifact.compact_uplc;
                source_map; build_fingerprint = artifact.build_fingerprint;
                residual_mode = (Fc03_live_cps.metadata compiled).residual_mode;
                fail_closed_stub = None })
  | Compiled_fc05 (_plan, compiled) ->
      let artifact : Fc05_dispatch_cps.artifact_view = Fc05_dispatch_cps.artifacts compiled in
      (match rewrite_source_map_provenance
               ~canonical_sources:[ Fc05_dispatch_plan.canonical_filename;
                                    Fc05_claim_plan.canonical_filename;
                                    Fc05_cancel_plan.canonical_filename ]
               ~actual_source:input_file artifact.source_map with
       | Error message -> Error message
       | Ok source_map ->
           Ok { uplc_text = artifact.uplc_text; compact_uplc = artifact.compact_uplc;
                source_map; build_fingerprint = artifact.build_fingerprint;
                residual_mode = (Fc05_dispatch_cps.metadata compiled).residual_mode;
                fail_closed_stub = None })

(* Library/plan specialized compiler. CLI [compile --flagship] does not
   call this (GEN-8): it uses [compile_bounded_auth_structured]. *)
let compile_flagship_with ?requested_optimization ~input_file flagship =
  match compile_canonical_file ?requested_optimization ~input_file flagship with
  | Error message -> Error message
  | Ok compiled -> compile_artifact ~input_file compiled

let compile_flagship ~input_file __p1 =
  compile_flagship_with ~input_file __p1

let legacy_line_surface (source : string) : bool =
  (* L51: shared line-sniffer. Deliberate edge-case unification: this
     sniffer previously missed a "pred<TAB>" declaration where the other
     two accepted it; the shared predicate accepts both spellings
     everywhere. *)
  if
    String.split_on_char '\n' source
    |> List.exists Syntax.looks_like_typed_declaration
  then false
  else
    let legacy_keyword line =
      let t = String.lowercase_ascii (String.trim line) in
      String.length t >= 4
      && (String.sub t 0 4 = "fact"
         || (String.length t >= 9 && String.sub t 0 9 = "threshold")
         || (String.length t >= 9 && String.sub t 0 9 = "predicate")
         || (String.length t >= 6 && String.sub t 0 6 = "column"))
    in
    String.split_on_char '\n' source |> List.exists legacy_keyword


let code_check_route = "CLOG-E2840"

let failure_of_checked (error : Locked_core.locked_error) =
  {
    phase = Phase_surface;
    code = error.code;
    span = error.span;
    message = error.message;
  }

let span_of_policy ~filename (policy : Cabol_common.Check_policy.t) =
  (* D4 (lane 36 R3): the stored column is 0-based; cardalog Syntax
     positions are 1-based. *)
  let point file line column =
    let pos = { Syntax.filename = file; line; column = column + 1 } in
    { Syntax.start_pos = pos; end_pos = pos }
  in
  match
    List.find_map
      (fun (_, origin) ->
        match origin with
        | Cabol_common.Check_policy.Source { file; line; column } ->
            Some (point file line column)
        | Cabol_common.Check_policy.Command_line -> None)
      policy.suppressed
  with
  | Some span -> span
  | None -> default_failure_span filename

let directives_of ~filename source =
  if Locked_surface.has_module_skeleton source then
    match Locked_surface.check_program_typed ~filename source with
    | Error error -> Error (failure_of_checked error)
    | Ok typed -> Ok (Locked_surface.unchecked_directives ~filename typed)
  else
    match Locked_surface.scan_unchecked ~filename source with
    | Error error -> Error (failure_of_checked error)
    | Ok directives -> Ok directives

let product_route source =
  (* A :- module skeleton is unambiguous: locked modules whose entry head
     starts with a legacy keyword (e.g. threshold_met/1) must not be
     sniffed as the legacy line surface. *)
  if Locked_surface.has_module_skeleton source then "locked"
  else if legacy_line_surface source then "legacy"
  else if Surface.has_narrowing_header source then "narrowing"
  else if Family_ports.typed_shape source then "typed"
  else "surface"

let public_route source =
  (* A :- module skeleton is unambiguous (as on the default route): locked
     modules never take a legacy/line spelling. *)
  if Locked_surface.has_module_skeleton source then "locked"
  else if Family_ports.typed_shape source then "typed"
  else if Surface.has_narrowing_header source then "narrowing"
  else if legacy_line_surface source then "legacy"
  else "line"

let refusal_failure ~filename ~route policy =
  match Cabol_common.Check_policy.refusal ~route policy with
  | None -> None
  | Some message ->
      Some
        {
          phase = Phase_surface;
          code = code_check_route;
          span = span_of_policy ~filename policy;
          message;
        }


(** Lane 48, narrowed lane 78r2 B1: the typed route honours
    [ledger-context] and [fault-guards] on its purpose-gated and
    dispatch paths ([Family_ports]) and refuses them with CLOG-E2840 on
    the fixed exact ports, so on the product route only a [purpose]
    suppression is refused here. Every other product route, and every
    public route, keeps the historical rule: any suppression is
    refused. *)
let product_typed_refusal ~filename ~route policy =
  if Cabol_common.Check_policy.class_on policy Cabol_common.Check_policy.Purpose then
    None
  else refusal_failure ~filename ~route policy

let prepare_check_policy ~where ~filename ~source cli =
  match directives_of ~filename source with
  | Error _ as error -> error
  | Ok source_directives ->
      let policy =
        Cabol_common.Check_policy.merge ~cli ~source:source_directives
      in
      let refusal =
        match where with
        | `Product when String.equal (product_route source) "locked" -> None
        | `Product when String.equal (product_route source) "typed" ->
            product_typed_refusal ~filename ~route:(product_route source)
              policy
        | `Product ->
            refusal_failure ~filename ~route:(product_route source) policy
        | `Public ->
            refusal_failure ~filename ~route:(public_route source) policy
      in
      Ok (policy, refusal)


(* D2 (user decision 2026-11-05) keys off the effective level: a direct
   library call with no requested optimization compiles at the O3 backend
   default, exactly like the CLI with no -O flag, so the installed/direct
   contract holds on every route. When the CLI wrapper already
   established the ambient policy this is a passthrough; otherwise the
   source directives are merged with an empty CLI (as [policy_now] does,
   but without re-reporting) and D2 is keyed off the effective level. *)
let with_effective_policy ~requested_optimization ~filename source f =
  match !Locked_lower.offered_policy with
  | Some _ -> f false
  | None -> (
      match directives_of ~filename source with
      | Error _ as error -> error
      | Ok source_directives ->
          let policy =
            Cabol_common.Check_policy.merge
              ~cli:Cabol_common.Check_policy.empty_cli ~source:source_directives
            |> Cabol_common.Check_policy.with_d2_for_level
                 (Option.value requested_optimization
                    ~default:Cabol_common.Optimization_level.default)
          in
          Family_ports.with_policy policy (fun () ->
            Locked_lower.with_policy policy (fun () -> f true)))

let compile_bounded_auth_structured_with ~requested_optimization ~(params_sidecar : string option)
    ~input_file =
  match read_file input_file with
  | Error message ->
      Error
        {
          phase = Phase_io;
          code = "CLOG-E-IO";
          span = default_failure_span input_file;
          message = Printf.sprintf "cannot read %S: %s" input_file message;
        }
  | Ok source when locked_owned source ->
      with_effective_policy ~requested_optimization ~filename:input_file source (fun direct ->
      (* EP-F1 M2: locked modules lower on the default route. The
         ownership check comes first: a locked entry head starting with
         a legacy keyword (e.g. threshold_met/1) is not legacy.
         R4-P1 (lane 91 r9): the deployment sidecar binds here too. *)
      compile_locked_structured ~direct ~requested_optimization ~output_file:None
        ~input_file ~source ~params_sidecar)
  | Ok _source -> Error (retired_surface_failure ~input_file)

let compile_bounded_auth_structured ~(params_sidecar : string option) ~input_file =
  compile_bounded_auth_structured_with ~requested_optimization:None ~params_sidecar ~input_file

let compile_bounded_auth_with ~requested_optimization ~input_file =
  match compile_bounded_auth_structured_with ~requested_optimization ~params_sidecar:None ~input_file with
  | Ok artifact -> Ok artifact
  | Error failure -> Error (format_compile_failure failure)

let compile_bounded_auth ~input_file =
  compile_bounded_auth_with ~requested_optimization:None ~input_file

let public_failure ?span ?(phase = Phase_surface) ~input_file code message =
  { phase;
    code;
    span = Option.value span ~default:(default_failure_span input_file);
    message }


let compile_public_structured_with ~requested_optimization ~input_file ~output_file =
  match read_file input_file with
  | Error message ->
      Error
        (public_failure ~phase:Phase_io ~input_file "CLOG-E-IO"
           (Printf.sprintf "cannot read %S: %s" input_file message))
  | Ok source when locked_owned source ->
      (* EP-F1: locked modules lower on the public (installed) route too;
         the ownership check comes first so a locked entry head starting
         with a legacy keyword is not misrouted. *)
      with_effective_policy ~requested_optimization ~filename:input_file source (fun direct ->
      compile_locked_structured ~direct ~requested_optimization
        ~output_file:(Some output_file) ~input_file ~source ~params_sidecar:None)
  | Ok _source ->
      (* ADDENDUM 12(3)(7) (lane 94 r25): the public `--source` profile
         never lowers a non-locked source; one plain located retirement
         error, no artifact. *)
      Error
        (public_failure ~phase:Phase_parse ~input_file retired_code
           ("this source is not the locked module form. "
            ^ retired_forward_guidance))

(* [plan] is deliberately a strict canonical-only evidence tool. The explicit
   flagship selects the live compiler; the semantic comparison is an
   additional checked-structure validation and never infers or changes that
   route. *)

let compile_public_structured ~input_file ~output_file =
  compile_public_structured_with ~requested_optimization:None ~input_file ~output_file

let run_plan args =
  (* Ruling 25: plan accepts the shared -O LEVEL / --no-optimize spelling
     so map-fidelity checks can request O1; the default is unchanged. *)
  match Cabol_backend.Backend_config.extract_optimization_flags
          ~value_options:[ "--flagship" ] args with
  | Error (code, message) ->
      prerr_endline ("cardalog plan: " ^ message);
      code
  | Ok (requested_optimization, rest) -> (
      match parse_flagship_args rest with
      | Error message -> report_error message
      | Ok (input_file, flagship) ->
          (match compile_canonical_file ?requested_optimization ~input_file flagship with
           | Error message -> report_error message
           | Ok (Compiled_fc01 (plan, compiled)) -> run_fc01 ~input_file plan compiled
           | Ok (Compiled_fc03 (plan, compiled)) -> run_fc03 ~input_file plan compiled
           | Ok (Compiled_fc05 (plan, compiled)) -> run_fc05 ~input_file plan compiled))

module For_test = struct
  type decoded = Cabol_backend.Source_map_v3_reader.decoded

  let decode_source_map = decode_source_map
  let rewrite_source_map_provenance = rewrite_source_map_provenance
  let source_map_site_status = source_map_site_status
  let semantic_checked_program = semantic_checked_program
  let require_source_map_locs = require_source_map_locs
  let reference_json = reference_json
  let candidate prepared = prepared.candidate
  let with_candidate prepared candidate = { prepared with candidate = candidate }
  let compiled prepared = prepared.compiled
end
