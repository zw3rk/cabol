open OUnit2

module Plan = Cabol_cardalog.Fc03_live_plan
module Cps = Cabol_cardalog.Fc03_live_cps
module Checked = Cabol_cardalog.Checked
module S = Cabol_cardalog.Syntax
module P = Cabol_cardalog.Planner
module R = Cabol_cardalog.Reference_executor
module CR = Cabol_cardalog.Cardano_relations
module FC = Cabol_cardalog.Fact_catalog
module U = Cabol_uplc.Uplc_ast
module E = Cabol_backend.Eval_reference
module F = Cabol_kernel.Sc_fixture
module Ast = Cabol_cps.Cps_ast

let plan =
  match Plan.build () with
  | Ok plan -> plan
  | Error error -> assert_failure (Plan.format_error error)

let compiled =
  match Cps.compile plan with
  | Ok compiled -> compiled
  | Error error -> assert_failure (Cps.format_error error)

let assert_rejected label = function
  | Ok () -> assert_failure (label ^ " was accepted")
  | Error _ -> ()

let find_predicate name =
  match List.find_opt (fun (p : P.predicate_plan) -> p.name = name)
      plan.analysis.planner.predicates with
  | Some p -> p
  | None -> assert_failure ("missing predicate plan " ^ name)

let find_relation (result : R.t) name =
  match List.find_opt (fun (r : R.relation) -> r.declaration.name = name)
      result.relations with
  | Some relation -> relation
  | None -> assert_failure ("missing reference relation " ^ name)

let source_span_for_row id =
  match List.find_opt (fun (row : FC.admitted_row) -> row.id = id)
      plan.authorized_catalog_rows with
  | Some row -> row.span
  | None -> assert_failure ("missing source span for row " ^ id)

let contains text needle =
  try ignore (Str.search_forward (Str.regexp_string needle) text 0); true
  with Not_found -> false

let expected_loc (span : S.span) : Cabol_common.Ast.loc =
  { filename = span.start_pos.filename;
    line_start = span.start_pos.line; line_end = span.end_pos.line;
    col_start = max 0 (span.start_pos.column - 1);
    col_end = max 0 (span.end_pos.column - 1) }

let encoded_name text =
  let buffer = Buffer.create (String.length text * 3) in
  String.iter (fun c -> Buffer.add_string buffer (Printf.sprintf "x%02x" (Char.code c))) text;
  Buffer.contents buffer

let rec find_cont name = function
  | Ast.TLetCont (candidate, params, body, rest) when candidate = name ->
      Some (params, body, rest)
  | Ast.TValue _ | Ast.TVar _ | Ast.TError _ -> None
  | Ast.TLet (_, value, body) | Ast.TLetCont (_, _, value, body) ->
      (match find_cont name value with Some found -> Some found | None -> find_cont name body)
  | Ast.TApp (fn, args) ->
      (match find_cont name fn with Some found -> Some found | None -> List.find_map (find_cont name) args)
  | Ast.TContApp (_, args) | Ast.TPrimApp (_, args, _) ->
      List.find_map (find_cont name) args
  | Ast.TIf (condition, when_true, when_false) ->
      (match find_cont name condition with
       | Some found -> Some found
       | None ->
           (match find_cont name when_true with
            | Some found -> Some found | None -> find_cont name when_false))
  | Ast.TSelect (term, _) | Ast.THalt term -> find_cont name term

let rec count_prim operation = function
  | Ast.TPrimApp (candidate, args, _) ->
      (if candidate = operation then 1 else 0)
      + List.fold_left (fun total term -> total + count_prim operation term) 0 args
  | Ast.TValue _ | Ast.TVar _ | Ast.TError _ -> 0
  | Ast.TLet (_, value, body) | Ast.TLetCont (_, _, value, body) ->
      count_prim operation value + count_prim operation body
  | Ast.TApp (fn, args) ->
      count_prim operation fn
      + List.fold_left (fun total term -> total + count_prim operation term) 0 args
  | Ast.TContApp (_, args) ->
      List.fold_left (fun total term -> total + count_prim operation term) 0 args
  | Ast.TIf (condition, when_true, when_false) ->
      count_prim operation condition + count_prim operation when_true
      + count_prim operation when_false
  | Ast.TSelect (term, _) | Ast.THalt term -> count_prim operation term

(* S-02 canonical field 2: derive the Conway Spending ScriptInfo
   [Constr 1 [TxOutRef; Maybe Datum]] from the shipped Sc_fixture Spending
   encoder instead of hand-building a placeholder. *)
let canonical_spending_script_info () =
  match
    F.to_script_context_data
      (F.Spending
         { tx_id = "tx"; out_index = 0; redeemer_int = 0;
           deadline_posix_ms = 0; lovelace_have = 0; lovelace_need = 0;
           datum_beneficiary = "ben" })
  with
  | U.Constr (_, [ _txinfo; _redeemer; script_info ]) -> script_info
  | _ -> assert_failure "shipped Spending fixture lost its ScriptContext shape"

let replace_script_info context script_info =
  match context with
  | U.Constr (tag, [ txinfo; redeemer; _ ]) ->
      U.Constr (tag, [ txinfo; redeemer; script_info ])
  | _ -> assert_failure "fixture is not a three-field ScriptContext"

(* The five strict S-02 malformed shapes: a non-Constr value, the pre-S-02
   placeholder tag with the canonical payload, and Spending tag 1 with
   arity 0/1/3. Arity 2 comes only from the canonical builder above. *)
let malformed_script_info_variants () =
  let first, second =
    match canonical_spending_script_info () with
    | U.Constr ((tag : Z.t), [ first; second ]) when Z.equal tag Z.one ->
        first, second
    | _ -> assert_failure "canonical Spending ScriptInfo is not Constr 1 with arity 2"
  in
  [ ("non-Constr ScriptInfo", U.I Z.zero);
    ("tag 0 with canonical payload", U.Constr (Z.zero, [ first; second ]));
    ("Spending tag 1 arity 0", U.Constr (Z.one, []));
    ("Spending tag 1 arity 1", U.Constr (Z.one, [ first ]));
    ("Spending tag 1 arity 3", U.Constr (Z.one, [ first; second; U.I Z.zero ])) ]

(* Strict S-02 classification: acceptance is only Success Unit and rejection
   is only an actual Failure; Unsupported or a non-Unit success is a test
   error, never a valid rejection. *)
let assert_accepts label = function
  | E.Success (E.VConst U.Unit) -> ()
  | outcome ->
      assert_failure
        (label ^ ": expected Success Unit, got " ^ E.string_of_outcome outcome)

let assert_rejects label = function
  | E.Failure _ -> ()
  | outcome ->
      assert_failure
        (label ^ ": expected Failure, got " ^ E.string_of_outcome outcome)

let data_context signatories =
  let valid = F.data_teaching_valid_range ~lower:100 () in
  let empty = U.DataList [] in
  let txinfo =
    U.Constr
      ( Z.zero,
        [ empty; empty; empty; U.I Z.zero; empty; empty; empty; valid;
          F.data_teaching_signatories signatories; empty; empty; empty; empty;
          empty; empty; empty ] )
  in
  U.Constr (Z.zero, [ txinfo; U.I Z.zero; canonical_spending_script_info () ])

let data_context_with_signatory_data values =
  let valid = F.data_teaching_valid_range ~lower:100 () in
  let empty = U.DataList [] in
  let txinfo =
    U.Constr
      ( Z.zero,
        [ empty; empty; empty; U.I Z.zero; empty; empty; empty; valid; U.DataList values;
          empty; empty; empty; empty; empty; empty; empty ] )
  in
  U.Constr (Z.zero, [ txinfo; U.I Z.zero; canonical_spending_script_info () ])

let evaluate signatories =
  Cps.evaluate compiled (data_context signatories)

let test_source_and_checked _ =
  (match S.parse ~filename:Plan.canonical_filename Plan.canonical_source with
   | Error error -> assert_failure (S.format_error error)
   | Ok syntax ->
       assert_equal Plan.canonical_source (S.pretty syntax);
       (match S.parse ~filename:Plan.canonical_filename (S.pretty syntax) with
        | Error error -> assert_failure (S.format_error error)
        | Ok reparsed -> assert_equal Plan.canonical_source (S.pretty reparsed)));
  assert_equal Plan.canonical_filename plan.filename;
  assert_equal 9 (List.length plan.checked_program);
  assert_equal 3 (List.length plan.authorized_facts);
  assert_equal 3 (List.length plan.authorized_catalog_rows);
  assert_equal plan.authorized_fact_spans
    (List.map (fun (row : FC.admitted_row) -> row.span) plan.authorized_catalog_rows);
  assert_equal 3 (List.length plan.authorized_source_proofs);
  List.iter2
    (fun proof span ->
      match proof with
      | R.Source_fact { span = proof_span; _ } -> assert_equal span proof_span
      | R.External_signatory _ | R.External_typed _ | R.Negative_absence _
      | R.Rule_application _ ->
          assert_failure "authorized source proof is not Source_fact")
    plan.authorized_source_proofs plan.authorized_fact_spans;
  assert_equal 8 (Z.to_int (find_predicate "tx_signatory").finite_bound);
  assert_equal 8 (Z.to_int (find_predicate "authorized_signer").finite_bound);
  assert_equal 8 (Z.to_int (find_predicate "present").finite_bound);
  assert_equal 1 (Z.to_int (find_predicate "threshold_met").finite_bound);
  assert_equal 3 (Z.to_int (find_predicate "authorized_signer").source_occurrence_count);
  assert_equal 3 (Z.to_int (find_predicate "authorized_signer").admitted_count);
  assert_equal 2 (Z.to_int plan.threshold);
  assert_equal 8 (Z.to_int plan.max_signatories);
  assert_equal [ "alice"; "bob"; "carol" ]
    (List.map
       (fun (atom : Cabol_cardalog.Checked.atom) ->
         match atom.arguments with
         | [ term ] ->
             (match term.source with S.Atom name -> name | _ -> "bad")
         | _ -> "bad")
       plan.authorized_facts)

let test_exact_declarations_plans_and_external_rows _ =
  let declaration name =
    match List.find_opt
      (fun (statement : Checked.statement) ->
        match statement.form with
        | Checked.Predicate declaration -> declaration.name = name
        | Checked.Fact _ | Checked.Rule _ | Checked.Query _ -> false)
      plan.checked_program with
    | Some { form = Checked.Predicate declaration; _ } -> declaration
    | _ -> assert_failure ("missing declaration " ^ name)
  in
  let assert_declaration name typ mode determinism =
    let declaration = declaration name in
    assert_equal name declaration.name;
    assert_equal [ typ ] (List.map (fun (argument : Checked.declaration_argument) -> argument.typ)
                            declaration.arguments);
    assert_equal [ mode ] (List.map (fun (argument : Checked.declaration_argument) -> argument.mode)
                             declaration.arguments);
    assert_equal determinism declaration.determinism;
    assert_equal Checked.Set declaration.multiplicity
  in
  assert_declaration "tx_signatory" (Checked.Named "payment_key_hash") Checked.Out
    Checked.Nondet;
  assert_declaration "authorized_signer" (Checked.Named "payment_key_hash") Checked.In
    Checked.Semidet;
  assert_declaration "present" (Checked.Named "payment_key_hash") Checked.Out
    Checked.Nondet;
  assert_declaration "threshold_met" Checked.Integer Checked.Out Checked.Semidet;
  let predicates =
    List.map find_predicate [ "authorized_signer"; "present"; "threshold_met"; "tx_signatory" ]
  in
  assert_equal [ ("authorized_signer", 0, 0); ("present", 1, 0);
                 ("threshold_met", 2, 0); ("tx_signatory", 3, 0) ]
    (List.map (fun (predicate : P.predicate_plan) ->
       predicate.name, predicate.scc_id, predicate.stratum) predicates);
  let present_plan = find_predicate "present" in
  let identity =
    Printf.sprintf "predicate:%s:declaration=%s:scc=%d:stratum=%d:bound=%s"
      present_plan.name (S.string_of_span present_plan.declaration_span)
      present_plan.scc_id present_plan.stratum (Z.to_string present_plan.finite_bound)
  in
  assert_equal identity plan.threshold_count.predicate_plan_identity;
  assert_equal present_plan.scc_id plan.threshold_count.predicate_plan_scc_id;
  assert_equal present_plan.stratum plan.threshold_count.predicate_plan_stratum;
  assert_equal present_plan.declaration_span plan.threshold_count.predicate_plan_declaration_span;
  assert_equal present_plan.finite_bound plan.threshold_count.finite_bound;
  let expected_values = [ "unrelated"; "bob"; "alice" ] in
  assert_equal expected_values
    (List.map (fun (row : CR.external_row) ->
       match row.value with
       | FC.Named { atom; _ } -> atom
       | FC.Integer _ | FC.String _ -> "bad") plan.external_signatories.rows);
  List.iteri
    (fun index (row : CR.external_row) ->
      assert_equal (Z.of_int index) row.origin.fixture_index;
      assert_equal CR.Tx_signatory row.origin.relation;
      assert_bool "external row id is stable and nonempty" (row.id <> "");
      assert_equal
        (Printf.sprintf "external:tx_signatory:index=%d:value=%s" index
           (FC.string_of_value row.value)) row.id)
    plan.external_signatories.rows;
  (match plan.external_signatories.rows, plan.external_signatories.duplicates with
   | _unrelated :: bob :: _alice :: [], [ duplicate ] ->
       assert_equal (Z.of_int 3) duplicate.origin.fixture_index;
       assert_equal CR.Tx_signatory duplicate.origin.relation;
       assert_equal bob.origin.opaque_value duplicate.origin.opaque_value;
       assert_equal bob.id duplicate.retained_row_id
   | _ -> assert_failure "C7 external duplicate association changed")

let test_planner_and_reference_authority _ =
  assert_equal [ (0, 1); (1, 0) ]
    (List.mapi (fun i (goal : P.scheduled_goal) -> i, goal.source_index)
       plan.present_rule.goals);
  assert_equal [ []; [ "Signer" ] ]
    (List.map (fun (goal : P.scheduled_goal) -> goal.binding_before)
       plan.present_rule.goals);
  assert_equal [ [ "Signer" ]; [ "Signer" ] ]
    (List.map (fun (goal : P.scheduled_goal) -> goal.binding_after)
       plan.present_rule.goals);
  assert_equal [ (0, 0); (1, 1) ]
    (List.mapi (fun i (goal : P.scheduled_goal) -> i, goal.source_index)
       plan.threshold_rule.goals);
  assert_bool "Count operation" (match plan.threshold_count.operation with P.Count -> true | P.Sum _ -> false);
  assert_equal "present" plan.threshold_count.counted_relation;
  assert_equal Checked.Set plan.threshold_count.multiplicity;
  assert_equal 8 (Z.to_int plan.threshold_count.finite_bound);
  assert_equal S.Less_equal plan.threshold_comparison.operator;
  assert_equal 4 (Z.to_int plan.external_signatories.source_occurrence_count);
  assert_equal 3 (Z.to_int plan.external_signatories.admitted_count);
  assert_equal 3 (List.length plan.external_signatories.rows);
  assert_equal 1 (List.length plan.external_signatories.duplicates);
  assert_equal 2 (List.length plan.present_rows);
  assert_equal (Z.of_int 2) plan.count_observation.result;
  assert_equal (Z.of_int 2) plan.count_observation.match_count;
  assert_equal Z.one plan.count_observation.yielded_solutions;
  assert_bool "Count passed" plan.count_observation.passed;
  assert_equal (Z.of_int 2) plan.comparison_observation.left;
  assert_equal (Z.of_int 2) plan.comparison_observation.right;
  assert_bool "comparison passed" plan.comparison_observation.passed;
  assert_equal [ FC.Integer (Z.of_int 2) ] plan.threshold_row.values;
  assert_equal plan.present_rows
    (List.map (fun (match_row : R.count_match) ->
       match List.find_opt (fun (row : R.row) -> row.id = match_row.matched_row_id)
               plan.present_rows with
       | Some row -> row
       | None -> assert_failure "Count matched an unknown present row")
      plan.count_observation.matched);
  (match plan.threshold_proof with
   | R.Rule_application { predicate; goals; _ } ->
       assert_equal "threshold_met" predicate;
       assert_equal 2 (List.length goals)
   | R.Source_fact _ | R.External_signatory _ | R.External_typed _
   | R.Negative_absence _ ->
       assert_failure "threshold proof is not a Rule_application");
  List.iter
    (fun (match_row : R.count_match) ->
      assert_bool "Count matched an exact present row"
        (List.exists
           (fun (row : R.row) -> row.id = match_row.matched_row_id
                                 && row.proof = match_row.matched_proof)
           plan.present_rows))
    plan.count_observation.matched

let test_reference_proof_association _ =
  let authorized = find_relation plan.reference "authorized_signer" in
  assert_equal 3 (List.length authorized.rows);
  List.iter2
    (fun (row : R.row) (fact : Checked.atom) ->
      assert_equal row.predicate "authorized_signer";
      assert_equal row.values
        (match fact.arguments with
         | [ term ] -> [ FC.Named { type_name = "payment_key_hash";
                                    atom = (match term.source with S.Atom atom -> atom | _ -> "bad") } ]
         | _ -> []);
      match row.proof with
      | R.Source_fact { predicate; row_id; span } ->
          assert_equal "authorized_signer" predicate;
          assert_equal row.id row_id;
          assert_equal row.id (match List.find_opt (fun (catalog : FC.admitted_row) ->
            catalog.id = row.id) plan.authorized_catalog_rows with
            | Some catalog -> catalog.id | None -> "missing");
          assert_equal (source_span_for_row row.id) span
      | R.External_signatory _ | R.External_typed _ | R.Negative_absence _
      | R.Rule_application _ ->
          assert_failure "authorized source proof is not Source_fact")
    authorized.rows plan.authorized_facts;
  let present = find_relation plan.reference "present" in
  let authorized = find_relation plan.reference "authorized_signer" in
  let signatories = find_relation plan.reference "tx_signatory" in
  List.iter2
    (fun (row : R.row) ((expected_authorized : R.row), (expected_signatory : R.row)) ->
      match row.proof with
      | R.Rule_application { predicate; rule_span; goals = [ signatory; authorized ] } ->
          assert_equal "present" predicate;
          assert_equal plan.present_rule.span rule_span;
          assert_equal [ (0, 1, "tx_signatory", expected_signatory.id);
                         (1, 0, "authorized_signer", expected_authorized.id) ]
            (List.map (fun (goal : R.goal_witness) ->
               goal.scheduled_index, goal.source_index, goal.predicate, goal.row_id)
              [ signatory; authorized ]);
          assert_equal None signatory.count_observation;
          assert_equal None signatory.comparison_observation;
          assert_equal None authorized.count_observation;
          assert_equal None authorized.comparison_observation;
          assert_equal (R.External_signatory
            { row_id = expected_signatory.id;
              fixture_index = (match expected_signatory.proof with
                | R.External_signatory { fixture_index; _ } -> fixture_index
                | _ -> Z.minus_one) }) signatory.proof;
          assert_equal expected_authorized.proof authorized.proof
      | R.Source_fact _ | R.External_signatory _ | R.External_typed _
      | R.Negative_absence _
      | R.Rule_application _ -> assert_failure "present proof is not exact two-witness rule")
    present.rows
    (match authorized.rows, signatories.rows with
     | ([ authorized_first; authorized_second; _ ],
        [ _; signatory_second; signatory_third ]) ->
         [ (authorized_second, signatory_second);
           (authorized_first, signatory_third) ]
     | _ -> assert_failure "canonical authorized/signatory relation cardinalities changed");
  (match plan.threshold_proof with
   | R.Rule_application { predicate; rule_span; goals } ->
       (match goals with
        | [ count; comparison ] ->
            assert_equal "threshold_met" predicate;
            assert_equal plan.threshold_rule.span rule_span;
            assert_equal (0, plan.threshold_count_goal.source_index, "present")
              (count.scheduled_index, count.source_index, count.predicate);
            assert_equal (1, plan.threshold_comparison_goal.source_index, "<comparison>")
              (comparison.scheduled_index, comparison.source_index, comparison.predicate);
            assert_equal (Some plan.count_observation) count.count_observation;
            assert_equal (Some plan.comparison_observation) comparison.comparison_observation;
            assert_equal None count.comparison_observation;
            assert_equal None comparison.count_observation;
            assert_equal
              (Printf.sprintf "count:present:key=%s:count=2"
                 (FC.string_of_tuple plan.count_observation.key)) count.row_id;
            assert_equal
              (Printf.sprintf "comparison:<=:left=2:right=2:source=%d"
                 plan.comparison_observation.source_index) comparison.row_id
        | _ -> assert_failure "threshold proof is not exact two-witness rule")
   | R.Source_fact _ | R.External_signatory _ | R.External_typed _
   | R.Negative_absence _ ->
       assert_failure "threshold proof is not exact two-witness rule")

let test_forgery_matrix _ =
  assert_rejected "source" (Plan.validate { plan with source = plan.source ^ "\n" });
  assert_rejected "source fact order"
    (Plan.validate { plan with authorized_facts = List.rev plan.authorized_facts });
  assert_rejected "source fact span"
    (Plan.validate { plan with authorized_fact_spans = List.rev plan.authorized_fact_spans });
  assert_rejected "bound"
    (Plan.validate { plan with bounds = { plan.bounds with present = Z.of_int 7 } });
  assert_rejected "checked program"
    (Plan.validate { plan with checked_program = List.rev plan.checked_program });
  assert_rejected "catalog row"
    (Plan.validate { plan with authorized_catalog_rows = List.rev plan.authorized_catalog_rows });
  assert_rejected "checked fact value"
    (Plan.validate
       { plan with
         authorized_facts =
           (match plan.authorized_facts with
            | first :: rest ->
                (match first.arguments with
                 | [ term ] -> { first with arguments = [ { term with source = S.Atom "mallory" } ] } :: rest
                 | _ -> plan.authorized_facts)
            | [] -> plan.authorized_facts) });
  assert_rejected "planner rule order"
    (Plan.validate { plan with analysis =
      { plan.analysis with planner =
          { plan.analysis.planner with rules = List.rev plan.analysis.planner.rules } } });
  assert_rejected "aggregate evidence"
    (Plan.validate { plan with threshold_count =
      { plan.threshold_count with finite_bound = Z.of_int 7 } });
  assert_rejected "aggregate predicate identity"
    (Plan.validate { plan with threshold_count =
      { plan.threshold_count with predicate_plan_scc_id = 99 } });
  assert_rejected "predicate SCC/stratum"
    (Plan.validate { plan with analysis =
      { plan.analysis with planner =
          { plan.analysis.planner with predicates =
              List.map (fun (predicate : P.predicate_plan) ->
                if predicate.name = "present" then { predicate with stratum = 99 }
                else predicate) plan.analysis.planner.predicates } } });
  assert_rejected "comparison evidence"
    (Plan.validate { plan with threshold_comparison =
      { plan.threshold_comparison with operator = S.Greater_equal } });
  assert_rejected "reference rows"
    (Plan.validate { plan with present_rows = List.rev plan.present_rows });
  assert_rejected "external relation"
    (Plan.validate { plan with external_signatories =
      { plan.external_signatories with rows = List.rev plan.external_signatories.rows } });
  assert_rejected "present proof"
    (Plan.validate { plan with present_rows =
      match plan.present_rows with
      | first :: rest ->
          { first with proof = R.Source_fact
              { predicate = "present"; row_id = first.id; span = plan.spans.present_rule } } :: rest
      | [] -> [] });
  assert_rejected "reference observation"
    (Plan.validate { plan with count_observation =
      { plan.count_observation with result = Z.one } });
  assert_rejected "reference proof"
    (Plan.validate { plan with threshold_proof = R.Source_fact
        { predicate = "threshold_met"; row_id = "forged"; span = plan.spans.finish } });
  assert_rejected "Count matched proof"
    (Plan.validate { plan with count_observation =
      { plan.count_observation with matched = List.rev plan.count_observation.matched } });
  assert_rejected "final witness order"
    (Plan.validate { plan with threshold_proof =
      match plan.threshold_proof with
      | R.Rule_application ({ goals; _ } as proof) ->
          R.Rule_application { proof with goals = List.rev goals }
      | proof -> proof });
  assert_rejected "authorized bytes"
    (Plan.validate { plan with authorized_bytes = List.rev plan.authorized_bytes });
  assert_rejected "threshold"
    (Plan.validate { plan with threshold = Z.one });
  assert_rejected "source map span"
    (Plan.validate { plan with spans =
      { plan.spans with signatory_goal = plan.spans.finish; overflow = plan.spans.present_rule } })

let test_cps_shape_and_attribution _ =
  let text = String.lowercase_ascii (Cps.artifacts compiled).uplc_text in
  List.iter
    (fun operation -> assert_bool ("missing live operation " ^ operation)
       (contains text operation))
    [ "unconstrdata"; "unlistdata"; "unbdata"; "headlist"; "taillist";
      "nulllist"; "equalsbytestring"; "addinteger"; "lessthanequalsinteger";
      "ifthenelse" ];
  assert_bool "no hierarchical TSelect" (not (contains (Cps.program_text compiled) "TSelect"));
  let locs = match Cps.source_map_locs compiled with
    | Some locs -> locs
    | None -> assert_failure "missing source-map locations" in
  assert_equal "fc03_live.uplc" locs.output_file;
  List.iter
    (fun name ->
      assert_bool ("missing map site " ^ name) (List.mem_assoc name locs.loc_map))
    [ "c7_finish"; "c7_loop"; "c7_membership"; "c7_sum"; "c7_threshold"; "c7_overflow" ];
  assert_bool "maps are nonempty" (locs.loc_map <> [] && locs.use_site_names <> []);
  assert_equal (List.sort_uniq String.compare locs.use_site_names)
    (List.sort String.compare locs.use_site_names);
  List.iter
    (fun (name, span) ->
      match List.assoc_opt name locs.loc_map with
      | Some location -> assert_equal (expected_loc span) location
      | None -> assert_failure ("missing exact source-map site " ^ name))
    [ ("c7_finish", plan.spans.finish);
      ("c7_loop", plan.spans.present_rule);
      ("c7_membership", plan.spans.authorized_goal);
      ("c7_sum", plan.spans.threshold_count);
      ("c7_threshold", plan.spans.threshold_comparison);
      ("c7_overflow", plan.spans.signatory_goal) ];
  assert_equal "CardaLog-C7-FC03-live" (Cps.metadata compiled).program_name;
  assert_equal [ "ctx" ] (Cps.metadata compiled).program_params;
  assert_equal [ (Plan.canonical_filename, Some Plan.canonical_source) ]
    (Cps.metadata compiled).source_files;
  assert_bool "No_fields" (Cps.metadata compiled).no_fields;
  assert_equal (Some Cabol_backend.Backend_artifacts.Residual)
    (Cps.metadata compiled).residual_mode;
  assert_equal (Some Cabol_kernel.Script_context.Spending) (Cps.metadata compiled).purpose;
  assert_equal Plan.limitations (Plan.explain plan |> fun text ->
    if contains text Plan.limitations then Plan.limitations else "")

let test_same_artifact_live_matrix _ =
  let cases =
    [ ("alice bob", [ "alice"; "bob" ], true);
      ("reordered", [ "bob"; "alice" ], true);
      ("duplicates", [ "alice"; "alice"; "bob"; "bob" ], true);
      ("mixed", [ "unrelated"; "bob"; "other"; "alice" ], true);
      ("empty", [], false);
      ("only alice", [ "alice" ], false);
      ("duplicate alice", [ "alice"; "alice" ], false);
      ("unrelated", [ "unrelated"; "other" ], false);
      ("eight with two", [ "alice"; "unrelated1"; "unrelated2"; "unrelated3";
                            "unrelated4"; "unrelated5"; "unrelated6"; "bob" ], true);
      ("nine valid", [ "alice"; "bob"; "x1"; "x2"; "x3"; "x4"; "x5"; "x6"; "x7" ], false) ]
  in
  List.iter
    (fun (label, signatories, expected) ->
      let outcome = evaluate signatories in
      if expected then assert_accepts label outcome
      else assert_rejects label outcome)
    cases;
  assert_equal (data_context [ "alice"; "bob" ]) (data_context [ "alice"; "bob" ]);
  assert_equal
    (E.string_of_outcome (evaluate [ "alice"; "bob" ]))
    (E.string_of_outcome (evaluate [ "alice"; "bob" ]));
  let malformed = data_context_with_signatory_data [ U.I Z.zero ] in
  assert_rejects "malformed in-bound signer rejects"
    (Cps.evaluate compiled malformed);
  let malformed_after_authorized =
    data_context_with_signatory_data
      [ U.B (Bytes.of_string "alice"); U.I Z.zero ]
  in
  assert_rejects "malformed in-bound signer after an accepted key rejects"
    (Cps.evaluate compiled malformed_after_authorized);
  let malformed_ninth =
    data_context_with_signatory_data
      (List.map (fun value -> U.B (Bytes.of_string value))
         [ "alice"; "bob"; "x1"; "x2"; "x3"; "x4"; "x5"; "x6" ]
       @ [ U.I Z.zero ])
  in
  assert_rejects "malformed ninth rejects"
    (Cps.evaluate compiled malformed_ninth);
  let malformed_context = U.I Z.zero in
  assert_rejects "malformed ScriptContext projection rejects"
    (Cps.evaluate compiled malformed_context)

let test_malformed_script_info_matrix _ =
  let positive = data_context [ "alice"; "bob" ] in
  assert_accepts "canonical positive before malformed controls"
    (Cps.evaluate compiled positive);
  List.iter
    (fun (label, script_info) ->
      let malformed = replace_script_info positive script_info in
      assert_rejects (label ^ " rejects")
        (Cps.evaluate compiled malformed))
    (malformed_script_info_variants ())

let test_repeat_compile_and_sizes _ =
  let again =
    match Cps.compile plan with
    | Ok compiled -> compiled
    | Error error -> assert_failure (Cps.format_error error)
  in
  assert_equal (Cps.program_text compiled) (Cps.program_text again);
  assert_equal (Cps.artifacts compiled).uplc_text (Cps.artifacts again).uplc_text;
  assert_equal (Cps.artifacts compiled).compact_uplc (Cps.artifacts again).compact_uplc;
  assert_equal (Cps.artifacts compiled).source_map (Cps.artifacts again).source_map;
  assert_equal (Cps.metrics compiled).build_fingerprint
    (Cps.metrics again).build_fingerprint;
  assert_equal 1 (List.length (Cps.metadata compiled).source_files);
  let metrics = Cps.metrics compiled in
  Printf.printf "C7 sizes: pretty=%d compact=%d map=%d\n%!"
    metrics.pretty_bytes metrics.compact_bytes metrics.source_map_bytes;
  assert_bool "pretty ceiling" (metrics.pretty_bytes <= 120000);
  assert_bool "compact ceiling" (metrics.compact_bytes <= 40000);
  assert_bool "map ceiling" (metrics.source_map_bytes <= 100000);
  let serialization = Cps.serialization compiled in
  match serialization.flat_bytes, serialization.double_cbor_bytes with
  | Some flat, Some double_cbor ->
      Printf.printf "C7 serialization: flat=%d double-cbor=%d\n%!" flat double_cbor;
      assert_bool "double CBOR >= flat" (double_cbor >= flat)
  | None, None -> Printf.printf "C7 serialization: None (pluc absent)\n%!"
  | Some _, None | None, Some _ -> assert_failure "partial serialization result"

let test_pluc_cost_when_available _ =
  if not (Cabol_cardalog.Relcore.pluc_on_path ()) then
    Printf.printf "C7 pluc cost: skipped (pluc absent)\n%!"
  else
    let serialized =
      Format.asprintf "(con data %a)" Cabol_uplc.Uplc_pp.pp_data
        (data_context [ "alice"; "bob" ])
    in
    let serialized =
      List.fold_left
        (fun text (lower, upper) ->
          Str.global_replace (Str.regexp_string lower) upper text)
        serialized
        [ ("(constr", "(Constr"); ("(list", "(List"); ("(map", "(Map");
          ("(i", "(I"); ("(b", "(B") ]
    in
    let below_serialized =
      Format.asprintf "(con data %a)" Cabol_uplc.Uplc_pp.pp_data
        (data_context [ "alice" ])
      |> fun value ->
      List.fold_left
        (fun text (lower, upper) ->
          Str.global_replace (Str.regexp_string lower) upper text)
        value
        [ ("(constr", "(Constr"); ("(list", "(List"); ("(map", "(Map");
          ("(i", "(I"); ("(b", "(B") ]
    in
    let report label = function
      | Error message -> assert_failure ("pluc cost failed: " ^ message)
      | Ok { Cabol_cardalog.Relcore.cpu = Some cpu; mem = Some mem } ->
          Printf.printf "C7 %s pluc cost: cpu=%d mem=%d\n%!" label cpu mem;
          assert_bool (label ^ " cpu positive") (cpu > 0);
          assert_bool (label ^ " memory positive") (mem > 0)
      | Ok cost -> assert_failure (Cabol_cardalog.Relcore.string_of_pluc_cost cost)
    in
    report "accepting" (Cps.pluc_cost ~apply:serialized compiled);
    (match Cps.pluc_cost ~apply:below_serialized compiled with
     | Error message ->
         Printf.printf "C7 below-threshold pluc cost: unavailable (%s)\n%!" message
     | Ok cost -> report "below-threshold" (Ok cost))

let test_structural_overflow_before_decode _ =
  let program =
    match Cps.build_program plan with
    | Ok program -> program
    | Error error -> assert_failure (Cps.format_error error)
  in
  let locs = match Cps.source_map_locs compiled with
    | Some locs -> locs
    | None -> assert_failure "missing C7 source-map locations" in
  let bound_k =
    let needle = encoded_name "signer_overflow_bound_k" in
    match List.find_opt
      (fun (name, location) ->
        contains name needle
        && location.Cabol_common.Ast.line_start = plan.spans.signatory_goal.start_pos.line
        && location.Cabol_common.Ast.col_start =
           max 0 (plan.spans.signatory_goal.start_pos.column - 1)) locs.use_locs with
    | Some (name, _) -> name
    | None -> assert_failure "missing source-mapped signer overflow continuation"
  in
  match find_cont bound_k program.body with
  | Some
      ( [ bound_result ],
        Ast.TIf
          ( Ast.TVar tested,
            Ast.TError overflow_error,
            allowed_branch ),
        Ast.TPrimApp
          ( Ast.PLte,
            [ Ast.TVar _remaining; Ast.TValue (Ast.VInt 0) ],
            continuation ) ) ->
      assert_equal bound_result tested;
      assert_equal bound_k continuation;
      assert_bool "overflow branch is an error" (overflow_error <> "");
      assert_equal 0 (count_prim Ast.PHeadList (Ast.TError overflow_error));
      assert_equal 0 (count_prim Ast.PUnBData (Ast.TError overflow_error));
      assert_bool "allowed branch projects signer head"
        (count_prim Ast.PHeadList allowed_branch > 0);
      assert_bool "allowed branch decodes signer bytes"
        (count_prim Ast.PUnBData allowed_branch > 0)
  | _ -> assert_failure "overflow is not checked before M+1 list decode"

let suite =
  "fc03_live"
  >::: [ "source and checked" >:: test_source_and_checked;
         "exact declarations plans external rows" >:: test_exact_declarations_plans_and_external_rows;
         "planner and reference" >:: test_planner_and_reference_authority;
         "reference proof association" >:: test_reference_proof_association;
         "forgery matrix" >:: test_forgery_matrix;
         "cps shape and attribution" >:: test_cps_shape_and_attribution;
         "structural overflow before decode" >:: test_structural_overflow_before_decode;
         "same artifact live matrix" >:: test_same_artifact_live_matrix;
         "malformed ScriptInfo matrix" >:: test_malformed_script_info_matrix;
         "repeat compile and sizes" >:: test_repeat_compile_and_sizes;
         "pluc cost" >:: test_pluc_cost_when_available ]

let () = run_test_tt_main suite
