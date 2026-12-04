(** C6b — the checked source, not the CPS module, owns the FC05 tags. *)

type error = { code : string; span : Syntax.span; message : string }

type bounds = {
  tx_signatory : Z.t;
  tx_redeemer_int : Z.t;
  claim_tag : Z.t;
  cancel_tag : Z.t;
  selected_claim : Z.t;
  selected_cancel : Z.t;
}

type spans = {
  claim_fact : Syntax.span;
  cancel_fact : Syntax.span;
  claim_rule : Syntax.span;
  cancel_rule : Syntax.span;
  projection : Syntax.span;
  claim_branch : Syntax.span;
  cancel_branch : Syntax.span;
  dispatch : Syntax.span;
}

type association = {
  analysis : Cardano_relations.t;
  reference : Reference_executor.t;
  rule_plan : Planner.rule_plan;
  source_goals : Checked.goal list;
  redeemer_row : Cardano_relations.typed_external_row;
  final_row : Reference_executor.row;
  final_proof : Reference_types.proof;
}

type t = {
  filename : string;
  source : string;
  bounds : bounds;
  checked_program : Checked.program;
  tx_signatory : Checked.declaration;
  tx_redeemer_int : Checked.declaration;
  claim_tag_decl : Checked.declaration;
  cancel_tag_decl : Checked.declaration;
  selected_claim : Checked.declaration;
  selected_cancel : Checked.declaration;
  claim_tag_fact : Checked.atom;
  cancel_tag_fact : Checked.atom;
  claim_tag : Z.t;
  cancel_tag : Z.t;
  claim_plan : Fc05_claim_plan.candidate;
  cancel_plan : Fc05_cancel_plan.candidate;
  claim : association;
  cancel : association;
  spans : spans;
}

type candidate = t

let canonical_filename = "fc05_dispatch_live.clog"

let canonical_source =
  String.concat "\n"
    [ "pred tx_signatory(payment_key_hash::out) is nondet.";
      "pred tx_redeemer_int(integer::out) is semidet.";
      "pred claim_tag(integer::in) is semidet.";
      "pred cancel_tag(integer::in) is semidet.";
      "pred selected_claim(integer::out) is semidet.";
      "pred selected_cancel(integer::out) is semidet.";
      "claim_tag(0).";
      "cancel_tag(1).";
      "selected_claim(Action) :- tx_redeemer_int(Action), claim_tag(Action).";
      "selected_cancel(Action) :- tx_redeemer_int(Action), cancel_tag(Action)." ]

let default_bounds =
  { tx_signatory = Z.of_int 8; tx_redeemer_int = Z.one; claim_tag = Z.one;
    cancel_tag = Z.one; selected_claim = Z.one; selected_cancel = Z.one }

let ( let* ) result f = match result with Ok value -> f value | Error _ as e -> e

let fallback_span () =
  { Syntax.start_pos = { filename = canonical_filename; line = 1; column = 1 };
    end_pos = { filename = canonical_filename; line = 1; column = 1 } }

let error code span message = Error { code; span; message }

let format_error error =
  Printf.sprintf "%s: %s: %s" error.code
    (Syntax.string_of_span error.span) error.message

let string_of_error = format_error

let find_declaration (program : Checked.program) name =
  List.find_map
    (fun (statement : Checked.statement) ->
      match statement.form with
      | Checked.Predicate declaration when declaration.name = name -> Some declaration
      | Checked.Predicate _ | Checked.Fact _ | Checked.Rule _ | Checked.Query _ -> None)
    program

let declaration program ~name ~typ ~mode ~determinism span =
  let expected_type = match typ with `Integer -> Checked.Integer | `Pkh -> Checked.Named "payment_key_hash" in
  let expected_mode = match mode with `In -> Checked.In | `Out -> Checked.Out in
  match find_declaration program name with
  | Some declaration ->
      (match declaration.arguments with
       | [ argument ]
         when argument.typ = expected_type && argument.mode = expected_mode
              && declaration.name = name && declaration.source.name.node = name
              && declaration.determinism = determinism
              && declaration.multiplicity = Checked.Set -> Ok declaration
       | _ -> error "CLOG-E2760" declaration.span
           (Printf.sprintf "canonical dispatch declaration `%s` changed" name))
  | None -> error "CLOG-E2760" span
      (Printf.sprintf "canonical dispatch declaration `%s` is missing" name)

let statement_fact program predicate span =
  match
    List.find_opt
      (fun (statement : Checked.statement) ->
        match statement.form with
        | Checked.Fact atom -> atom.predicate = predicate
        | Checked.Predicate _ | Checked.Rule _ | Checked.Query _ -> false)
      program
  with
  | Some ({ form = Checked.Fact atom; span = fact_span; _ } : Checked.statement) ->
      Ok (atom, fact_span)
  | _ -> error "CLOG-E2760" span
      (Printf.sprintf "canonical source fact `%s` is missing" predicate)

let integer_fact predicate (atom : Checked.atom) span =
  match atom.arguments with
  | [ term ] ->
      (match term.source, term.typ with
       | Syntax.Integer_literal value, Checked.Integer when atom.predicate = predicate ->
           if Z.sign value < 0 then
             error "CLOG-E2761" term.span "dispatch tags must be nonnegative"
           else if Z.compare value (Z.of_int max_int) > 0 then
             error "CLOG-E2761" term.span "dispatch tag is outside the host int range"
           else Ok value
       | _ -> error "CLOG-E2760" span
           (Printf.sprintf "canonical `%s` fact is not an integer atom" predicate))
  | _ -> error "CLOG-E2760" span
      (Printf.sprintf "canonical `%s` fact arity changed" predicate)

let term_var name (term : Checked.term) =
  term.typ = Checked.Integer && term.source = Syntax.Variable name

let atom_one predicate term (atom : Checked.atom) =
  atom.predicate = predicate && atom.arguments = [ term ]

let atom_one_var predicate name (atom : Checked.atom) =
  match atom.arguments with
  | [ term ] -> atom_one predicate term atom && term_var name term
  | _ -> false

let rule_for (program : Checked.program) predicate span =
  match
    List.find_opt
      (fun (statement : Checked.statement) ->
        match statement.form with
        | Checked.Rule rule -> rule.head.predicate = predicate
        | Checked.Predicate _ | Checked.Fact _ | Checked.Query _ -> false)
      program
  with
  | Some ({ form = Checked.Rule rule; _ } : Checked.statement) -> Ok rule
  | _ -> error "CLOG-E2760" span
      (Printf.sprintf "canonical `%s` rule is missing" predicate)

let validate_rule (rule : Checked.rule) ~head ~tag_predicate _span =
  match rule.head.arguments, rule.body with
  | [ head_term ], [ redeemer; tag ]
    when rule.head.predicate = head && term_var "Action" head_term
         && not redeemer.negated && redeemer.aggregate = None
         && redeemer.comparison = None
         && atom_one_var "tx_redeemer_int" "Action" redeemer.atom
         && not tag.negated && tag.aggregate = None && tag.comparison = None
         && atom_one_var tag_predicate "Action" tag.atom ->
      Ok ()
  | _ -> error "CLOG-E2760" rule.span
      (Printf.sprintf "canonical `%s` dispatch rule changed" head)

let rule_plan (analysis : Cardano_relations.t) predicate span =
  match List.find_opt (fun (r : Planner.rule_plan) -> r.head.predicate = predicate)
      analysis.planner.rules with
  | None -> error "CLOG-E2762" span ("missing rule plan for " ^ predicate)
  | Some rule ->
      let expected =
        match predicate with
        | "selected_claim" -> "claim_tag"
        | "selected_cancel" -> "cancel_tag"
        | _ -> ""
      in
      (match rule.goals with
       | [ first; second ]
         when rule.span = span && first.source_index = 0 && second.source_index = 1
              && first.goal.atom.predicate = "tx_redeemer_int"
              && second.goal.atom.predicate = expected
              && first.binding_before = [] && first.binding_after = [ "Action" ]
              && second.binding_before = [ "Action" ]
              && second.binding_after = [ "Action" ]
              && Option.is_none first.aggregate_evidence
              && Option.is_none first.comparison_evidence
              && Option.is_none second.aggregate_evidence
              && Option.is_none second.comparison_evidence -> Ok rule
       | _ -> error "CLOG-E2762" span
           (Printf.sprintf "scheduled `%s` rule plan changed" predicate))

let predicate_plan (analysis : Cardano_relations.t) name bound source_count admitted
    determinism span =
  match List.find_opt (fun (p : Planner.predicate_plan) -> p.name = name)
      analysis.planner.predicates with
  | Some p when p.declaration_span =
                  (match find_declaration analysis.checked_program name with
                   | Some d -> d.span | None -> span)
               && p.finite_bound = bound && p.source_occurrence_count = source_count
               && p.admitted_count = admitted && p.determinism = determinism
               && p.multiplicity = Checked.Set && p.recursion = Planner.Acyclic -> Ok ()
  | _ -> error "CLOG-E2762" span ("predicate plan changed for " ^ name)

let find_relation (reference : Reference_executor.t) name span =
  match List.find_opt (fun (r : Reference_executor.relation) ->
      r.declaration.name = name) reference.relations with
  | Some relation -> Ok relation
  | None -> error "CLOG-E2763" span ("reference relation missing for " ^ name)

let source_fact_row (reference : Reference_executor.t) predicate expected_tag fact_span span =
  let* relation = find_relation reference predicate span in
  match relation.rows with
  | [ row ] when row.values = [ Fact_catalog.Integer expected_tag ] ->
      (match row.proof with
       | Reference_types.Source_fact { predicate = p; row_id; span = actual }
         when p = predicate && row_id = row.id && actual = fact_span -> Ok row
       | _ -> error "CLOG-E2763" span ("source fact proof changed for " ^ predicate))
  | _ -> error "CLOG-E2763" span ("source fact relation cardinality changed for " ^ predicate)

let redeemer_row (analysis : Cardano_relations.t) tag span =
  match analysis.redeemer_int.rows with
  | [ row ] when row.values = [ Fact_catalog.Integer tag ] -> Ok row
  | _ -> error "CLOG-E2763" span "typed redeemer fixture row changed"

let expected_goal index source_index goal_span predicate row_id proof =
  { Reference_types.scheduled_index = index; source_index; goal_span; predicate; row_id;
    proof; count_observation = None; comparison_observation = None;
    arithmetic_observation = None }

let final_association ~analysis ~reference ~(rule : Planner.rule_plan) ~tag
    ~tag_predicate ~fact_span span =
  let* redeemer = redeemer_row analysis tag span in
  let* fact = source_fact_row reference tag_predicate tag fact_span span in
  let* selected = find_relation reference
      (if tag_predicate = "claim_tag" then "selected_claim" else "selected_cancel") span in
  let opposite = if tag_predicate = "claim_tag" then "selected_cancel" else "selected_claim" in
  let* other = find_relation reference opposite span in
  let* final_row =
    match selected.rows with
    | [ row ] when row.values = [ Fact_catalog.Integer tag ] -> Ok row
    | _ -> error "CLOG-E2763" span "selected dispatch relation is not exactly one tag row"
  in
  let* () = if other.rows = [] then Ok () else error "CLOG-E2763" span
      "the unselected dispatch relation unexpectedly has a row" in
  let external_proof =
    Reference_types.External_typed
      { relation = "tx_redeemer_int"; row_id = redeemer.id;
        fixture_index = redeemer.origin.fixture_index }
  in
  let source_proof =
    Reference_types.Source_fact { predicate = tag_predicate; row_id = fact.id; span = fact_span }
  in
  let expected_goals =
    match rule.goals with
    | [ first; second ] ->
        [ expected_goal 0 0 first.goal.span "tx_redeemer_int" redeemer.id external_proof;
          expected_goal 1 1 second.goal.span tag_predicate fact.id source_proof ]
    | _ -> []
  in
  let* final_proof =
    match final_row.proof with
    | Reference_types.Rule_application { predicate; rule_span; goals }
      when predicate = rule.head.predicate && rule_span = rule.span
           && goals = expected_goals -> Ok final_row.proof
    | _ -> error "CLOG-E2763" span "selected dispatch proof provenance changed"
  in
  Ok (redeemer, final_row, final_proof)

let validate_calls (reference : Reference_executor.t) span =
  if List.for_all (fun (check : Reference_executor.call_check) -> check.passed)
       reference.call_checks then Ok ()
  else error "CLOG-E2763" span "dispatch reference call check failed"

let association ~filename ~(bounds : bounds) ~tag ~tag_predicate ~head ~fact_span
    ~checked_program span =
  let planner_bounds =
    [ { Planner.predicate = "tx_signatory"; maximum = bounds.tx_signatory };
      { predicate = "tx_redeemer_int"; maximum = bounds.tx_redeemer_int };
      { predicate = "claim_tag"; maximum = bounds.claim_tag };
      { predicate = "cancel_tag"; maximum = bounds.cancel_tag };
      { predicate = "selected_claim"; maximum = bounds.selected_claim };
      { predicate = "selected_cancel"; maximum = bounds.selected_cancel } ]
  in
  let other = Cabol_kernel.Types.Pub_key_hash.of_string "other" in
  let cust = Cabol_kernel.Types.Pub_key_hash.of_string "cust" in
  let* analysis =
    match Cardano_relations.analyze_source ~filename ~bounds:planner_bounds
            ~signatories:[ other; cust ] ~redeemer_int:tag canonical_source with
    | Ok value -> Ok value
    | Error e -> error e.code e.span e.message
  in
  let* () = if analysis.checked_program = checked_program then Ok () else
      error "CLOG-E2762" span "dispatch analysis did not retain checked source" in
  let* () = predicate_plan analysis "tx_signatory" bounds.tx_signatory Z.zero Z.zero
      Checked.Nondet span in
  let* () = predicate_plan analysis "tx_redeemer_int" bounds.tx_redeemer_int Z.zero Z.zero
      Checked.Semidet span in
  let* () = predicate_plan analysis "claim_tag" bounds.claim_tag Z.one Z.one
      Checked.Semidet span in
  let* () = predicate_plan analysis "cancel_tag" bounds.cancel_tag Z.one Z.one
      Checked.Semidet span in
  let* () = predicate_plan analysis "selected_claim" bounds.selected_claim Z.zero Z.zero
      Checked.Semidet span in
  let* () = predicate_plan analysis "selected_cancel" bounds.selected_cancel Z.zero Z.zero
      Checked.Semidet span in
  let* rule = rule_plan analysis head span in
  let* reference =
    match Reference_executor.execute analysis with
    | Ok value -> Ok value
    | Error e -> error e.code e.span e.message
  in
  let* () = validate_calls reference span in
  let* () =
    match Cardano_relations.validate_external_tables analysis with
    | Ok () -> Ok ()
    | Error e -> error e.code e.span e.message
  in
  let* redeemer, final_row, final_proof =
    final_association ~analysis ~reference ~rule ~tag ~tag_predicate ~fact_span span
  in
  let source_goals =
    match rule.goals with
    | [ first; second ] -> [ first.goal; second.goal ]
    | _ -> []
  in
  Ok { analysis; reference; rule_plan = rule; source_goals; redeemer_row = redeemer;
       final_row; final_proof }

let build () =
  let fallback = fallback_span () in
  let* syntax =
    match Syntax.parse ~filename:canonical_filename canonical_source with
    | Ok value -> Ok value
    | Error e -> error "CLOG-E2760" e.span e.message
  in
  let* () = if Syntax.pretty syntax = canonical_source then Ok () else
      error "CLOG-E2760" fallback "canonical dispatch source does not pretty-print exactly" in
  let* checked_program =
    match Checked.check_declarative_program syntax with
    | Ok value -> Ok value
    | Error e -> error e.code e.span e.message
  in
  let* tx_signatory = declaration checked_program ~name:"tx_signatory" ~typ:`Pkh
      ~mode:`Out ~determinism:Checked.Nondet fallback in
  let* tx_redeemer_int = declaration checked_program ~name:"tx_redeemer_int" ~typ:`Integer
      ~mode:`Out ~determinism:Checked.Semidet fallback in
  let* claim_tag_decl = declaration checked_program ~name:"claim_tag" ~typ:`Integer
      ~mode:`In ~determinism:Checked.Semidet fallback in
  let* cancel_tag_decl = declaration checked_program ~name:"cancel_tag" ~typ:`Integer
      ~mode:`In ~determinism:Checked.Semidet fallback in
  let* selected_claim = declaration checked_program ~name:"selected_claim" ~typ:`Integer
      ~mode:`Out ~determinism:Checked.Semidet fallback in
  let* selected_cancel = declaration checked_program ~name:"selected_cancel" ~typ:`Integer
      ~mode:`Out ~determinism:Checked.Semidet fallback in
  let* claim_tag_fact, claim_fact_span = statement_fact checked_program "claim_tag" fallback in
  let* cancel_tag_fact, cancel_fact_span = statement_fact checked_program "cancel_tag" fallback in
  let* claim_tag = integer_fact "claim_tag" claim_tag_fact claim_fact_span in
  let* cancel_tag = integer_fact "cancel_tag" cancel_tag_fact cancel_fact_span in
  let* () = if not (Z.equal claim_tag cancel_tag) then Ok () else
      error "CLOG-E2761" cancel_fact_span "dispatch tags must be distinct" in
  let* claim_rule_checked = rule_for checked_program "selected_claim" fallback in
  let* cancel_rule_checked = rule_for checked_program "selected_cancel" fallback in
  let* () = validate_rule claim_rule_checked ~head:"selected_claim" ~tag_predicate:"claim_tag"
      claim_rule_checked.span in
  let* () = validate_rule cancel_rule_checked ~head:"selected_cancel" ~tag_predicate:"cancel_tag"
      cancel_rule_checked.span in
  let bounds = default_bounds in
  let* claim_plan =
    match Fc05_claim_plan.build () with
    | Ok value -> Ok value
    | Error e -> error e.code e.span e.message
  in
  let* cancel_plan =
    match Fc05_cancel_plan.build () with
    | Ok value -> Ok value
    | Error e -> error e.code e.span e.message
  in
  let* claim = association ~filename:canonical_filename ~bounds
      ~tag:claim_tag ~tag_predicate:"claim_tag" ~head:"selected_claim"
      ~fact_span:claim_fact_span ~checked_program claim_rule_checked.span in
  let* cancel = association ~filename:canonical_filename ~bounds
      ~tag:cancel_tag ~tag_predicate:"cancel_tag" ~head:"selected_cancel"
      ~fact_span:cancel_fact_span ~checked_program cancel_rule_checked.span in
  Ok
    { filename = canonical_filename; source = canonical_source; bounds; checked_program;
      tx_signatory; tx_redeemer_int; claim_tag_decl; cancel_tag_decl; selected_claim;
      selected_cancel; claim_tag_fact; cancel_tag_fact; claim_tag; cancel_tag;
      claim_plan; cancel_plan; claim; cancel;
      spans = { claim_fact = claim_fact_span; cancel_fact = cancel_fact_span;
                claim_rule = claim_rule_checked.span; cancel_rule = cancel_rule_checked.span;
                projection = tx_redeemer_int.span; claim_branch = claim_rule_checked.span;
                cancel_branch = cancel_rule_checked.span; dispatch = cancel_rule_checked.span } }

let validate_and_rebuild candidate =
  let* rebuilt = build () in
  if candidate = rebuilt then Ok rebuilt
  else error "CLOG-E2764" rebuilt.spans.dispatch
      "candidate is not the freshly rebuilt canonical FC05 dispatch plan"

let validate_candidate candidate =
  match validate_and_rebuild candidate with Ok _ -> Ok () | Error _ as e -> e

let validate = validate_candidate

let explain (candidate : candidate) =
  String.concat "\n"
    [ "CardaLog C6b FC05 native dispatch";
      "authority=finite typed CardaLog declarations/facts/rules";
      Printf.sprintf "claim_tag=%s cancel_tag=%s" (Z.to_string candidate.claim_tag)
        (Z.to_string candidate.cancel_tag);
      "live=ScriptContext field 1 teaching integer redeemer";
      "branches=exact C5 claim and exact C4j cancel residuals";
      "limitation=no Prolog engine";
      "limitation=no general ledger redeemer ADT/schema decoding";
      "limitation=no general ScriptContext decoder";
      "limitation=no unbounded-resolution or Prolog engine";
      "limitation=no general-ADT claim; fixtures are reference evidence only" ]
