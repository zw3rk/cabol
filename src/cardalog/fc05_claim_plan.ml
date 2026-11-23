(* C5 — the plan is the only authority admitted to the live residual. *)

(* L51: shared skeleton, repinned so the record stays structurally
   identical for every consumer. *)
type error = Fc_live_common.error = { code : string; span : Syntax.span; message : string }

type bounds = {
  tx_signatory : Z.t;
  beneficiary : Z.t;
  tx_validity_lower : Z.t;
  tx_output : Z.t;
  fc05_claim : Z.t;
}

type spans = {
  finish : Syntax.span;
  signer : Syntax.span;
  beneficiary_fact : Syntax.span;
  paid_loop : Syntax.span;
  projection : Syntax.span;
  filter : Syntax.span;
  sum : Syntax.span;
  payout_threshold : Syntax.span;
  overflow : Syntax.span;
  validity : Syntax.span;
}

type t = {
  filename : string;
  source : string;
  bounds : bounds;
  checked_program : Checked.program;
  analysis : Cardano_relations.t;
  reference : Reference_executor.t;
  tx_signatory : Checked.declaration;
  beneficiary : Checked.declaration;
  tx_validity_lower : Checked.declaration;
  tx_output : Checked.declaration;
  fc05_claim : Checked.declaration;
  beneficiary_fact : Checked.atom;
  source_goals : Checked.goal list;
  rule_plan : Planner.rule_plan;
  signer_goal : Planner.scheduled_goal;
  beneficiary_goal : Planner.scheduled_goal;
  paid_sum_goal : Planner.scheduled_goal;
  payout_goal : Planner.scheduled_goal;
  validity_goal : Planner.scheduled_goal;
  validity_comparison_goal : Planner.scheduled_goal;
  paid_sum : Planner.aggregate_evidence;
  payout_comparison : Planner.comparison_evidence;
  validity_comparison : Planner.comparison_evidence;
  external_signer : Cardano_relations.external_row;
  matched_outputs : Cardano_relations.typed_external_row list;
  validity_row : Cardano_relations.typed_external_row;
  final_row : Reference_executor.row;
  final_proof : Reference_types.proof;
  beneficiary_atom : string;
  minimum : Z.t;
  deadline : Z.t;
  max_outputs : Z.t;
  spans : spans;
}

type candidate = t

let canonical_filename = "fc05_claim_live.clog"

(* FAM-2 (lane 91): the canonical beneficiary is a validated 28-byte key
   (printable short name padded with '_'), spelled as 56-hex in the
   source. *)
let beneficiary_key = "ben" ^ String.make 25 '_'

let hex_of_bytes bytes =
  let buffer = Buffer.create (String.length bytes * 2) in
  String.iter
    (fun c -> Buffer.add_string buffer (Printf.sprintf "%02x" (Char.code c)))
    bytes;
  Buffer.contents buffer

let beneficiary_hex = hex_of_bytes beneficiary_key

let canonical_source =
  String.concat "\n"
    [ "pred tx_signatory(payment_key_hash::out) is nondet.";
      "pred beneficiary(payment_key_hash::in) is semidet.";
      "pred tx_validity_lower(integer::out) is semidet.";
      "pred tx_output(payment_key_hash::out, integer::out) is nondet.";
      "pred fc05_claim(integer::out, integer::out) is semidet.";
      "beneficiary(\"" ^ beneficiary_hex ^ "\").";
      "fc05_claim(Paid, Lower) :- beneficiary(Ben), tx_signatory(Ben), sum(tx_output(Ben, Amount), Amount, Paid), Paid >= 5, tx_validity_lower(Lower), Lower >= 100." ]

let default_bounds =
  { tx_signatory = Z.of_int 8;
    beneficiary = Z.one;
    tx_validity_lower = Z.one;
    tx_output = Z.of_int 8;
    fc05_claim = Z.one }

let ( let* ) result f = match result with Ok value -> f value | Error _ as e -> e

let error = Fc_live_common.error
let format_error = Fc_live_common.format_error
let string_of_error = Fc_live_common.string_of_error

let anchor () =
  { Syntax.start_pos = { filename = canonical_filename; line = 1; column = 1 };
    end_pos = { filename = canonical_filename; line = 1; column = 1 } }

let convert_cardano_error (e : Cardano_relations.error) =
  error e.code e.span e.message

let convert_reference_error (e : Reference_types.error) =
  error e.code e.span e.message

let find_declaration (program : Checked.program) name =
  List.find_map
    (fun (statement : Checked.statement) ->
      match statement.form with
      | Checked.Predicate declaration when declaration.name = name -> Some declaration
      | Checked.Predicate _ | Checked.Fact _ | Checked.Rule _ | Checked.Query _ -> None)
    program

let checked_type = function
  | `Integer -> Checked.Integer
  | `Named name -> Checked.Named name

let checked_mode = function `In -> Checked.In | `Out -> Checked.Out

let declaration program ~name ~types ~modes ~determinism span =
  match find_declaration program name with
  | None ->
      error "CLOG-E2754" span (Printf.sprintf "canonical declaration `%s` is missing" name)
  | Some declaration ->
      let shape =
        List.length declaration.arguments = List.length types
        && List.length types = List.length modes
        && List.for_all2
             (fun (a : Checked.declaration_argument) typ -> a.typ = checked_type typ)
             declaration.arguments types
        && List.for_all2
             (fun (a : Checked.declaration_argument) mode -> a.mode = checked_mode mode)
             declaration.arguments modes
      in
      if shape && declaration.name = name && declaration.source.name.node = name
         && declaration.determinism = determinism
         && declaration.multiplicity = Checked.Set
      then Ok declaration
      else error "CLOG-E2754" declaration.span
          (Printf.sprintf "canonical declaration `%s` changed" name)

let declaration_set program span =
  let* tx_signatory = declaration program ~name:"tx_signatory"
      ~types:[ `Named "payment_key_hash" ] ~modes:[ `Out ]
      ~determinism:Checked.Nondet span in
  let* beneficiary = declaration program ~name:"beneficiary"
      ~types:[ `Named "payment_key_hash" ] ~modes:[ `In ]
      ~determinism:Checked.Semidet span in
  let* tx_validity_lower = declaration program ~name:"tx_validity_lower"
      ~types:[ `Integer ] ~modes:[ `Out ] ~determinism:Checked.Semidet span in
  let* tx_output = declaration program ~name:"tx_output"
      ~types:[ `Named "payment_key_hash"; `Integer ] ~modes:[ `Out; `Out ]
      ~determinism:Checked.Nondet span in
  let* fc05_claim = declaration program ~name:"fc05_claim"
      ~types:[ `Integer; `Integer ] ~modes:[ `Out; `Out ]
      ~determinism:Checked.Semidet span in
  Ok (tx_signatory, beneficiary, tx_validity_lower, tx_output, fc05_claim)

let bounds_list (bounds : bounds) =
  [ { Planner.predicate = "tx_signatory"; maximum = bounds.tx_signatory };
    { predicate = "beneficiary"; maximum = bounds.beneficiary };
    { predicate = "tx_validity_lower"; maximum = bounds.tx_validity_lower };
    { predicate = "tx_output"; maximum = bounds.tx_output };
    { predicate = "fc05_claim"; maximum = bounds.fc05_claim } ]

let predicate_plan (analysis : Cardano_relations.t) name span =
  match List.find_opt (fun (p : Planner.predicate_plan) -> p.name = name)
      analysis.planner.predicates with
  | Some p -> Ok p
  | None -> error "CLOG-E2755" span (Printf.sprintf "predicate plan `%s` is missing" name)

let validate_predicate (analysis : Cardano_relations.t)
    (declaration : Checked.declaration) ~name ~determinism ~bound ~source_count
    ~admitted =
  let* p = predicate_plan analysis name declaration.Checked.span in
  if p.name = name && p.declaration_span = declaration.span
     && p.determinism = determinism && p.finite_bound = bound
     && p.source_occurrence_count = source_count && p.admitted_count = admitted
     && p.multiplicity = Checked.Set && p.recursion = Planner.Acyclic
  then Ok p
  else error "CLOG-E2755" declaration.span
      (Printf.sprintf "predicate plan `%s` changed" name)

let find_rule (analysis : Cardano_relations.t) span =
  match List.find_opt (fun (r : Planner.rule_plan) -> r.head.predicate = "fc05_claim")
      analysis.planner.rules with
  | Some rule -> Ok rule
  | None -> error "CLOG-E2755" span "canonical fc05_claim rule plan is missing"

let goal_source (rule : Planner.rule_plan) index span =
  match List.find_opt (fun (g : Planner.scheduled_goal) -> g.source_index = index) rule.goals with
  | Some goal -> Ok goal
  | None -> error "CLOG-E2755" span (Printf.sprintf "scheduled source index %d is missing" index)

let variable name (term : Checked.term) = term.source = Syntax.Variable name

let comparison goal span =
  match goal.Planner.comparison_evidence with
  | Some evidence -> Ok evidence
  | None -> error "CLOG-E2757" span "comparison evidence is missing"

let aggregate goal span =
  match goal.Planner.aggregate_evidence with
  | Some evidence -> Ok evidence
  | None -> error "CLOG-E2756" span "Sum evidence is missing"

let validate_schedule (rule : Planner.rule_plan)
    (declarations : Checked.declaration * Checked.declaration * Checked.declaration *
      Checked.declaration * Checked.declaration) ~output_bound span =
  let tx_signatory, beneficiary, validity, output, claim = declarations in
  let indices = List.mapi (fun i (g : Planner.scheduled_goal) -> i, g.source_index) rule.goals in
  if indices <> [ (0, 1); (1, 0); (2, 2); (3, 3); (4, 4); (5, 5) ] then
    error "CLOG-E2755" rule.span "canonical FC05 schedule changed"
  else
    let* signer_goal = goal_source rule 1 span in
    let* beneficiary_goal = goal_source rule 0 span in
    let* paid_sum_goal = goal_source rule 2 span in
    let* payout_goal = goal_source rule 3 span in
    let* validity_goal = goal_source rule 4 span in
    let* validity_comparison_goal = goal_source rule 5 span in
    let* paid_sum = aggregate paid_sum_goal span in
    let* payout_comparison = comparison payout_goal span in
    let* validity_comparison = comparison validity_comparison_goal span in
    let check condition at message =
      if condition then Ok () else error "CLOG-E2755" at message
    in
    let term_var name typ (term : Checked.term) =
      term.source = Syntax.Variable name && term.typ = typ
    in
    let ordinary goal name arguments before after =
      not goal.Planner.goal.negated
      && goal.goal.atom.predicate = name
      && goal.goal.atom.arguments = arguments
      && goal.binding_before = before && goal.binding_after = after
      && Option.is_none goal.goal.aggregate && Option.is_none goal.goal.comparison
    in
    let* () =
      match rule.head.arguments with
      | [ paid; lower ] ->
          check (rule.head.predicate = claim.name
                 && term_var "Paid" Checked.Integer paid
                 && term_var "Lower" Checked.Integer lower)
            rule.head.span "canonical fc05_claim head changed"
      | _ -> error "CLOG-E2755" rule.head.span "canonical fc05_claim head arity changed"
    in
    let* () =
      match signer_goal.goal.atom.arguments with
      | [ ben ] ->
          check (ordinary signer_goal tx_signatory.name [ ben ] [] [ "Ben" ]
                 && term_var "Ben" (Checked.Named "payment_key_hash") ben)
            signer_goal.goal.span "canonical signer goal changed"
      | _ -> error "CLOG-E2755" signer_goal.goal.span "canonical signer goal arity changed"
    in
    let* () =
      match beneficiary_goal.goal.atom.arguments with
      | [ ben ] ->
          check (ordinary beneficiary_goal beneficiary.name [ ben ] [ "Ben" ] [ "Ben" ]
                 && term_var "Ben" (Checked.Named "payment_key_hash") ben)
            beneficiary_goal.goal.span "canonical beneficiary goal changed"
      | _ -> error "CLOG-E2755" beneficiary_goal.goal.span
          "canonical beneficiary goal arity changed"
    in
    let* () =
      match paid_sum_goal.goal.atom.arguments with
      | [ ben; amount ] ->
          check (paid_sum_goal.goal.atom.predicate = output.name
                 && paid_sum_goal.binding_before = [ "Ben" ]
                 && paid_sum_goal.binding_after = [ "Ben"; "Paid" ]
                 && term_var "Ben" (Checked.Named "payment_key_hash") ben
                 && term_var "Amount" Checked.Integer amount
                 && not paid_sum_goal.goal.negated
                 && Option.is_none paid_sum_goal.goal.comparison)
            paid_sum_goal.goal.span "canonical Sum goal changed"
      | _ -> error "CLOG-E2756" paid_sum_goal.goal.span "canonical Sum target arity changed"
    in
    let* () =
      check (payout_goal.goal.atom.predicate = "<comparison>"
             && payout_goal.binding_before = [ "Ben"; "Paid" ]
             && payout_goal.binding_after = [ "Ben"; "Paid" ]
             && Option.is_some payout_goal.goal.comparison)
        payout_goal.goal.span "canonical Paid comparison goal changed"
    in
    let* () =
      match validity_goal.goal.atom.arguments with
      | [ lower ] ->
          check (ordinary validity_goal validity.name [ lower ]
                   [ "Ben"; "Paid" ] [ "Ben"; "Lower"; "Paid" ]
                 && term_var "Lower" Checked.Integer lower)
            validity_goal.goal.span "canonical validity goal changed"
      | _ -> error "CLOG-E2755" validity_goal.goal.span "canonical validity goal arity changed"
    in
    let* () =
      check (validity_comparison_goal.goal.atom.predicate = "<comparison>"
             && validity_comparison_goal.binding_before = [ "Ben"; "Lower"; "Paid" ]
             && validity_comparison_goal.binding_after = [ "Ben"; "Lower"; "Paid" ]
             && Option.is_some validity_comparison_goal.goal.comparison)
        validity_comparison_goal.goal.span "canonical validity comparison goal changed"
    in
    let* () =
      match paid_sum.operation with
      | Planner.Sum { value_name; value_selector; value_span; value_target_span;
                      value_column; value_type } ->
          let target_span =
            match paid_sum_goal.goal.atom.arguments with
            | _ :: amount :: _ -> amount.span
            | _ -> paid_sum_goal.goal.atom.span
          in
          check (value_name = "Amount"
                 && term_var "Amount" Checked.Integer value_selector
                 && value_span = value_selector.span
                 && value_target_span = target_span
                 && value_column = 1 && value_type = Checked.Integer
                 && paid_sum.aggregate_span = paid_sum_goal.goal.span
                 && paid_sum.target_span = paid_sum_goal.goal.atom.span
                 && paid_sum.result_span =
                    (match paid_sum_goal.goal.aggregate with
                     | Some (Checked.Sum { result; _ }) -> result.span
                     | Some (Checked.Count _) | None -> paid_sum_goal.goal.span)
                 && paid_sum.counted_relation = output.name
                 && paid_sum.counted_declaration = output
                 && paid_sum.multiplicity = Checked.Set
                 && paid_sum.finite_bound = output_bound
                 && paid_sum.result_name = "Paid"
                 && paid_sum.result_type = Checked.Integer)
            paid_sum_goal.goal.span "canonical Sum evidence changed"
      | Planner.Count ->
          error "CLOG-E2756" paid_sum_goal.goal.span "canonical aggregate is not Sum"
    in
    let comparison_shape (evidence : Planner.comparison_evidence)
        (goal : Planner.scheduled_goal) left_name =
      evidence.comparison_span = goal.goal.span
      && evidence.left_span = evidence.left.span
      && evidence.right_span = evidence.right.span
      && evidence.operator = Syntax.Greater_equal
      && evidence.left_type = Checked.Integer
      && evidence.right_type = Checked.Integer
      && variable left_name evidence.left
      && (match evidence.right.source with
          | Syntax.Integer_literal _ -> true
          | Syntax.Atom _ | Syntax.Variable _ | Syntax.String_literal _
          | Syntax.Compound _ -> false)
      && (match goal.goal.comparison with
          | Some checked -> checked.left = evidence.left
                          && checked.right = evidence.right
                          && checked.operator = evidence.operator
                          && checked.span = evidence.comparison_span
          | None -> false)
    in
    let* () =
      check (comparison_shape payout_comparison payout_goal "Paid")
        payout_goal.goal.span "canonical Paid comparison evidence changed"
    in
    let* () =
      check (comparison_shape validity_comparison validity_comparison_goal "Lower")
        validity_comparison_goal.goal.span "canonical Lower comparison evidence changed"
    in
    Ok (signer_goal, beneficiary_goal, paid_sum_goal, payout_goal, validity_goal,
        validity_comparison_goal, paid_sum, payout_comparison, validity_comparison)

let fact_atom (checked : Checked.program) span =
  let facts =
    List.filter_map
      (fun (statement : Checked.statement) ->
        match statement.form with
        | Checked.Fact atom when atom.predicate = "beneficiary" ->
            Some (atom, statement.span)
        | Checked.Predicate _ | Checked.Fact _ | Checked.Rule _ | Checked.Query _ -> None)
      checked
  in
  match facts with
  | [ (atom, fact_span) ] ->
      (match atom.arguments with
       | [ term ] when term.typ = Checked.Named "payment_key_hash" ->
           (match term.source with
            (* FAM-2 (lane 91): the canonical beneficiary is a validated
               56-hex key literal; it decodes to the 28 key bytes. *)
            | Syntax.String_literal hex -> (
                match Checked.decode_payment_key_hash_literal hex with
                | Ok beneficiary -> Ok (atom, fact_span, beneficiary)
                | Error msg -> error "CLOG-E2754" term.span msg)
            | Syntax.Atom _ | Syntax.Variable _ | Syntax.Integer_literal _
            | Syntax.Compound _ ->
                error "CLOG-E2754" atom.span "beneficiary fact is not a typed key literal")
       | _ -> error "CLOG-E2754" atom.span "canonical beneficiary fact changed")
  | [] -> error "CLOG-E2754" span "canonical beneficiary fact is missing"
  | _ -> error "CLOG-E2754" span "beneficiary fact is not unique"

let source_rule (checked : Checked.program) span =
  match List.find_opt
      (fun (statement : Checked.statement) ->
        match statement.form with
        | Checked.Rule rule -> rule.head.predicate = "fc05_claim"
        | Checked.Predicate _ | Checked.Fact _ | Checked.Query _ -> false)
      checked with
  | Some { form = Checked.Rule rule; _ } -> Ok rule
  | _ -> error "CLOG-E2755" span "canonical checked rule is missing"

let fact_reference (reference : Reference_executor.t)
    (beneficiary_decl : Checked.declaration)
    (beneficiary_fact : Checked.atom) beneficiary_atom fact_span span =
  match List.find_opt
      (fun (relation : Reference_executor.relation) ->
        relation.declaration.name = beneficiary_decl.name)
      reference.relations with
  | Some { declaration; rows = [ row ]; _ } when declaration = beneficiary_decl ->
      (match row.proof with
       | Reference_types.Source_fact { predicate; row_id; span = source_span }
         when predicate = "beneficiary" && row_id <> ""
              && source_span = fact_span
              && row.values =
                 [ Fact_catalog.Named
                     { type_name = "payment_key_hash"; atom = beneficiary_atom } ] ->
           Ok row
       | _ -> error "CLOG-E2753" beneficiary_fact.span
           "beneficiary reference row is not the exact Source_fact")
  | Some relation -> error "CLOG-E2753" relation.declaration.span
      "beneficiary reference relation is not unique or changed"
  | None -> error "CLOG-E2753" span "beneficiary reference relation is missing"

let external_signer (analysis : Cardano_relations.t) beneficiary_atom span =
  match analysis.signatories.rows with
  | [ other; signer ]
    when other.origin.fixture_index = Z.zero
         && other.value =
            Fact_catalog.Named { type_name = "payment_key_hash"; atom = "other" }
         && signer.origin.fixture_index = Z.one
         && signer.value =
            Fact_catalog.Named { type_name = "payment_key_hash"; atom = beneficiary_atom } ->
      Ok signer
  | _ -> error "CLOG-E2752" span "external signer fixture origins changed"

let validity_reference (reference : Reference_executor.t) deadline span =
  match reference.cardano_analysis.validity_lower.rows with
  | [ row ] when row.values = [ Fact_catalog.Integer deadline ]
                && row.origin.relation = Cardano_relations.Tx_validity_lower
                && row.origin.fixture_index = Z.zero
                && row.origin.fixture_values = row.values -> Ok row
  | _ -> error "CLOG-E2752" span "validity fixture origin/value changed"

let typed_output (analysis : Cardano_relations.t) beneficiary_atom fixture_index amount span =
  match List.find_opt
      (fun (row : Cardano_relations.typed_external_row) ->
        row.origin.fixture_index = fixture_index
        && row.origin.relation = Cardano_relations.Tx_output
        && row.values =
           [ Fact_catalog.Named
               { type_name = "payment_key_hash"; atom = beneficiary_atom };
             Fact_catalog.Integer amount ]
        && row.origin.fixture_values = row.values)
      analysis.outputs.rows with
  | Some row -> Ok row
  | None -> error "CLOG-E2752" span "matched output origin/value changed"

let validate_reference (analysis : Cardano_relations.t)
    (reference : Reference_executor.t)
    (declarations : Checked.declaration * Checked.declaration * Checked.declaration *
      Checked.declaration * Checked.declaration)
    (rule : Planner.rule_plan) (beneficiary_fact : Checked.atom)
    beneficiary_fact_span
    (goals : Planner.scheduled_goal * Planner.scheduled_goal *
      Planner.scheduled_goal * Planner.scheduled_goal * Planner.scheduled_goal *
      Planner.scheduled_goal)
    (evidences : Planner.aggregate_evidence * Planner.comparison_evidence *
      Planner.comparison_evidence)
    ~beneficiary_atom ~minimum ~deadline span =
  let _, beneficiary_decl, validity_decl, output_decl, claim_decl = declarations in
  let signer_goal, beneficiary_goal, paid_sum_goal, payout_goal, validity_goal,
      validity_comparison_goal = goals in
  let paid_sum, payout_comparison, validity_comparison = evidences in
  let* source_row = fact_reference reference beneficiary_decl beneficiary_fact
      beneficiary_atom beneficiary_fact_span span in
  let* signer = external_signer analysis beneficiary_atom span in
  let fixture_amount_one = Z.of_int 2 in
  let fixture_amount_two = Z.of_int 3 in
  let* output_one = typed_output analysis beneficiary_atom Z.one fixture_amount_one span in
  let* output_two = typed_output analysis beneficiary_atom (Z.of_int 2)
      fixture_amount_two span in
  let* validity_row = validity_reference reference deadline span in
  let* sum_check =
    match reference.aggregate_checks with
    | [ check ] -> Ok check
    | _ -> error "CLOG-E2756" paid_sum.aggregate_span
        "Reference Sum evidence is not unique"
  in
  let expected_key =
    [ Fact_catalog.Named { type_name = "payment_key_hash"; atom = beneficiary_atom } ]
  in
  let* () =
    if sum_check.operation = paid_sum.operation
       && sum_check.relation = output_decl.name && sum_check.key = expected_key
       && sum_check.result_name = "Paid" && sum_check.count = Z.of_int 2
       && sum_check.result = Z.add fixture_amount_one fixture_amount_two
       && sum_check.match_count = Z.of_int 2
       && sum_check.finite_bound = paid_sum.finite_bound
       && sum_check.multiplicity = Checked.Set
       && sum_check.aggregate_source_index = paid_sum_goal.source_index
       && sum_check.aggregate_span = paid_sum.aggregate_span
       && sum_check.yielded_solutions = Z.one && sum_check.passed
       && List.length sum_check.matched = 2
    then Ok ()
    else error "CLOG-E2756" sum_check.aggregate_span "Reference Sum result changed"
  in
  let* () =
    match sum_check.matched with
    | [ first; second ] ->
        if first.matched_proof =
             Reference_types.External_typed
               { relation = "tx_output"; row_id = output_one.id;
                 fixture_index = Z.one }
           && second.matched_proof =
              Reference_types.External_typed
                { relation = "tx_output"; row_id = output_two.id;
                  fixture_index = Z.of_int 2 }
        then Ok ()
        else error "CLOG-E2756" sum_check.aggregate_span
          "Reference output matches changed"
    | _ -> error "CLOG-E2756" sum_check.aggregate_span
        "Reference output match count changed"
  in
  let comparison_indices =
    List.map (fun (check : Reference_types.comparison_check) -> check.source_index)
      reference.comparison_checks
  in
  let* () =
    if comparison_indices = [ 3; 5 ] then Ok ()
    else error "CLOG-E2757" span "Reference comparison source indices changed"
  in
  let* payout_check =
    match List.find_opt
      (fun (check : Reference_types.comparison_check) -> check.source_index = 3)
      reference.comparison_checks with
    | Some check when check.left = Z.add fixture_amount_one fixture_amount_two
                     && check.right = minimum
                     && check.operator = Syntax.Greater_equal
                     && check.goal_span = payout_goal.goal.span
                     && check.comparison_span = payout_comparison.comparison_span
                     && check.passed -> Ok check
    | Some check -> error "CLOG-E2757" check.comparison_span
        "Reference payout comparison changed"
    | None -> error "CLOG-E2757" span "Reference payout comparison is missing"
  in
  let* validity_check =
    match List.find_opt
      (fun (check : Reference_types.comparison_check) -> check.source_index = 5)
      reference.comparison_checks with
    | Some check when check.left = deadline && check.right = deadline
                     && check.operator = Syntax.Greater_equal
                     && check.goal_span = validity_comparison_goal.goal.span
                     && check.comparison_span = validity_comparison.comparison_span
                     && check.passed -> Ok check
    | Some check -> error "CLOG-E2757" check.comparison_span
        "Reference validity comparison changed"
    | None -> error "CLOG-E2757" span "Reference validity comparison is missing"
  in
  let* relation =
    match List.find_opt
      (fun (relation : Reference_executor.relation) ->
        relation.declaration.name = claim_decl.name)
      reference.relations with
    | Some relation when relation.declaration = claim_decl -> Ok relation
    | Some relation -> error "CLOG-E2755" relation.declaration.span
        "Reference fc05_claim declaration changed"
    | None -> error "CLOG-E2755" rule.span "Reference fc05_claim relation is missing"
  in
  let* final_row =
    match relation.rows with
    | [ row ] when row.values =
          [ Fact_catalog.Integer minimum; Fact_catalog.Integer deadline ]
                   && row.discarded_derivations = [] -> Ok row
    | _ -> error "CLOG-E2755" rule.span "Reference fc05_claim final row changed"
  in
  let witness_shape index (scheduled : Planner.scheduled_goal)
      (witness : Reference_types.goal_witness) =
    witness.scheduled_index = index && witness.source_index = scheduled.source_index
    && witness.goal_span = scheduled.goal.span
  in
  let empty_rule predicate rule_span = function
    | Reference_types.Rule_application
        { predicate = actual; rule_span = actual_span; goals = [] } ->
        actual = predicate && actual_span = rule_span
    | Reference_types.Source_fact _ | Reference_types.External_signatory _
    | Reference_types.External_typed _ | Reference_types.Negative_absence _
    | Reference_types.Rule_application _ | Reference_types.Computed_sum _
    | Reference_types.Validity_strict_before _ -> false
  in
  let* () =
    if not (Z.equal minimum (Z.add fixture_amount_one fixture_amount_two)) then
      error "CLOG-E2757" payout_comparison.comparison_span
        "Reference Sum result is not the extracted payout threshold"
    else Ok ()
  in
  let* () =
    match final_row.proof with
    | Reference_types.Rule_application { predicate; rule_span; goals = witnesses } ->
        (match witnesses with
         | [ signer_w; fact_w; sum_w; payout_w; validity_w; validity_cmp_w ] ->
             let valid_signer = witness_shape 0 signer_goal signer_w
               && signer_w.predicate = "tx_signatory" && signer_w.row_id = signer.id
               && signer_w.proof = Reference_types.External_signatory
                    { row_id = signer.id; fixture_index = Z.one }
             and valid_fact = witness_shape 1 beneficiary_goal fact_w
               && fact_w.predicate = "beneficiary" && fact_w.row_id = source_row.id
               && fact_w.proof = Reference_types.Source_fact
                    { predicate = "beneficiary"; row_id = source_row.id;
                      span = beneficiary_fact_span }
             and valid_sum = witness_shape 2 paid_sum_goal sum_w
               && sum_w.predicate = "tx_output"
               && sum_w.count_observation = Some sum_check
               && empty_rule "tx_output" paid_sum.aggregate_span sum_w.proof
             and valid_payout = witness_shape 3 payout_goal payout_w
               && payout_w.predicate = "<comparison>"
               && payout_w.comparison_observation = Some payout_check
               && empty_rule "<comparison>" payout_comparison.comparison_span payout_w.proof
             and valid_validity = witness_shape 4 validity_goal validity_w
               && validity_w.predicate = validity_decl.name
               && validity_w.row_id = validity_row.id
               && validity_w.proof = Reference_types.External_typed
                    { relation = "tx_validity_lower"; row_id = validity_row.id;
                      fixture_index = Z.zero }
             and valid_validity_cmp = witness_shape 5 validity_comparison_goal validity_cmp_w
               && validity_cmp_w.predicate = "<comparison>"
               && validity_cmp_w.comparison_observation = Some validity_check
               && empty_rule "<comparison>" validity_comparison.comparison_span
                    validity_cmp_w.proof
             in
             if predicate = claim_decl.name && rule_span = rule.span
                && valid_signer && valid_fact && valid_sum && valid_payout
                && valid_validity && valid_validity_cmp
             then Ok ()
             else error "CLOG-E2755" rule.span "final six-witness proof changed"
         | _ -> error "CLOG-E2755" rule.span
             "final proof does not contain six witnesses")
    | Reference_types.Source_fact _ | Reference_types.External_signatory _
    | Reference_types.External_typed _ | Reference_types.Negative_absence _
    | Reference_types.Computed_sum _ | Reference_types.Validity_strict_before _ ->
        error "CLOG-E2755" rule.span "final row is not a Rule_application"
  in
  let* () =
    if List.for_all (fun (check : Reference_types.comparison_check) -> check.passed)
        reference.comparison_checks
       && List.for_all (fun (check : Reference_types.call_check) -> check.passed)
            reference.call_checks
    then Ok ()
    else error "CLOG-E2757" span "a concrete determinism or comparison check failed"
  in
  Ok (signer, [ output_one; output_two ], validity_row, final_row,
      final_row.proof, payout_check, validity_check, source_row)

let build_internal () =
  let span = anchor () in
  let* syntax =
    match Syntax.parse ~filename:canonical_filename canonical_source with
    | Ok syntax when Syntax.pretty syntax = canonical_source -> Ok syntax
    | Ok _ -> error "CLOG-E2750" span "canonical source pretty round-trip changed"
    | Error e -> error "CLOG-E2750" e.span e.message
  in
  let* checked =
    match Checked.check_declarative_program syntax with
    | Ok checked -> Ok checked
    | Error e -> error "CLOG-E2751" e.span e.message
  in
  let* declarations = declaration_set checked span in
  let* beneficiary_fact, beneficiary_fact_span, beneficiary_atom = fact_atom checked span in
  let bounds = default_bounds in
  (* The first analysis is deliberately fixture-free: it supplies only the
     checked/planner evidence from which the authoritative comparison values
     are extracted.  The second analysis is the one admitted to reference
     execution and is seeded from those extracted values. *)
  let* planner_analysis =
    match Cardano_relations.analyze_source ~filename:canonical_filename
      ~bounds:(bounds_list bounds)
      canonical_source with
    | Ok analysis -> Ok analysis
    | Error e -> convert_cardano_error e
  in
  let* () =
    if planner_analysis.checked_program = checked then Ok ()
    else error "CLOG-E2752" span "Cardano analysis did not retain Checked authority"
  in
  let* planner_rule = find_rule planner_analysis span in
  let* _, _, _, _, _, _,
      _, planner_payout_comparison, planner_validity_comparison_evidence =
    validate_schedule planner_rule declarations ~output_bound:bounds.tx_output span
  in
  let extracted_integer (evidence : Planner.comparison_evidence) label =
    match evidence.right.source with
    | Syntax.Integer_literal value -> Ok value
    | Syntax.Atom _ | Syntax.Variable _ | Syntax.String_literal _
    | Syntax.Compound _ ->
        error "CLOG-E2757" evidence.right.span
          (label ^ " was not extracted from a checked Integer literal")
  in
  let* planner_minimum = extracted_integer planner_payout_comparison "FC05 minimum" in
  let* planner_deadline =
    extracted_integer planner_validity_comparison_evidence "FC05 deadline"
  in
  let* analysis =
    match Cardano_relations.analyze_source ~filename:canonical_filename
      ~bounds:(bounds_list bounds)
      ~signatories:[ Cabol_kernel.Types.Pub_key_hash.of_string "other";
                     Cabol_kernel.Types.Pub_key_hash.of_string beneficiary_atom ]
      ~validity_lower:planner_deadline
      ~outputs:[ (Cabol_kernel.Types.Pub_key_hash.of_string "other", Z.of_int 9);
                 (Cabol_kernel.Types.Pub_key_hash.of_string beneficiary_atom, Z.of_int 2);
                 (Cabol_kernel.Types.Pub_key_hash.of_string beneficiary_atom, Z.of_int 3) ]
      canonical_source with
    | Ok analysis -> Ok analysis
    | Error e -> convert_cardano_error e
  in
  let* () =
    if analysis.checked_program = checked && analysis.planner = planner_analysis.planner
    then Ok ()
    else error "CLOG-E2752" span "authoritative Cardano planner changed"
  in
  let tx_signatory, beneficiary, validity, output, claim = declarations in
  let* () =
    let checks =
      [ (tx_signatory, "tx_signatory", Checked.Nondet, bounds.tx_signatory, Z.zero, Z.zero);
        (beneficiary, "beneficiary", Checked.Semidet, bounds.beneficiary, Z.one, Z.one);
        (validity, "tx_validity_lower", Checked.Semidet, bounds.tx_validity_lower,
         Z.zero, Z.zero);
        (claim, "fc05_claim", Checked.Semidet, bounds.fc05_claim, Z.zero, Z.zero) ]
    in
    let rec loop = function
      | [] -> Ok ()
      | ((declaration : Checked.declaration), name, determinism, bound, source_count,
         admitted) :: rest ->
          let* _ = validate_predicate analysis declaration ~name ~determinism ~bound
              ~source_count ~admitted in
          loop rest
    in
    loop checks
  in
  let* rule = find_rule analysis span in
  let* source_rule = source_rule checked span in
  let* source_goals = Ok source_rule.body in
  let* signer_goal, beneficiary_goal, paid_sum_goal, payout_goal, validity_goal,
      validity_comparison_goal, paid_sum, payout_comparison, validity_comparison =
      validate_schedule rule declarations ~output_bound:bounds.tx_output span
  in
  let* minimum = extracted_integer payout_comparison "FC05 minimum" in
  let* deadline = extracted_integer validity_comparison "FC05 deadline" in
  let* () =
    if minimum = planner_minimum && deadline = planner_deadline then Ok ()
    else error "CLOG-E2757" rule.span
      "authoritative planner comparison evidence changed during fixture seeding"
  in
  let* reference =
    match Reference_executor.execute analysis with
    | Ok reference -> Ok reference
    | Error e -> convert_reference_error e
  in
  let* output_plan = predicate_plan analysis "tx_output" output.span in
  let* _ = validate_predicate analysis output ~name:"tx_output"
      ~determinism:Checked.Nondet ~bound:bounds.tx_output
      ~source_count:Z.zero ~admitted:Z.zero in
  let expected_identity =
    Printf.sprintf "predicate:%s:declaration=%s:scc=%d:stratum=%d:bound=%s"
      output_plan.name (Syntax.string_of_span output_plan.declaration_span)
      output_plan.scc_id output_plan.stratum (Z.to_string output_plan.finite_bound)
  in
  let* () =
    if paid_sum.predicate_plan_identity = expected_identity
       && paid_sum.predicate_plan_name = output_plan.name
       && paid_sum.predicate_plan_declaration_span = output_plan.declaration_span
       && paid_sum.predicate_plan_scc_id = output_plan.scc_id
       && paid_sum.predicate_plan_stratum = output_plan.stratum
       && paid_sum.finite_bound = output_plan.finite_bound
    then Ok ()
    else error "CLOG-E2756" paid_sum.aggregate_span
      "canonical Sum predicate-plan identity changed"
  in
  let* signer, matched_outputs, validity_row, final_row, final_proof,
      _payout_check, _validity_check, _source_row =
    validate_reference analysis reference declarations rule beneficiary_fact
      beneficiary_fact_span
      (signer_goal, beneficiary_goal, paid_sum_goal, payout_goal, validity_goal,
       validity_comparison_goal)
      (paid_sum, payout_comparison, validity_comparison)
      ~beneficiary_atom ~minimum ~deadline span
  in
  let spans =
    let filter =
      match paid_sum_goal.goal.atom.arguments with
      | first :: _ -> first.span
      | [] -> paid_sum_goal.goal.atom.span
    in
    { finish = rule.span; signer = signer_goal.goal.span;
      beneficiary_fact = beneficiary_fact_span; paid_loop = paid_sum.aggregate_span;
      projection = paid_sum.target_span; filter; sum = paid_sum.aggregate_span;
      payout_threshold = payout_comparison.comparison_span; overflow = output.span;
      validity = validity_comparison.comparison_span }
  in
  let max_outputs = paid_sum.finite_bound in
  Ok { filename = canonical_filename; source = canonical_source; bounds;
       checked_program = checked; analysis; reference; tx_signatory; beneficiary;
       tx_validity_lower = validity; tx_output = output; fc05_claim = claim;
       beneficiary_fact; source_goals; rule_plan = rule; signer_goal;
       beneficiary_goal; paid_sum_goal; payout_goal; validity_goal;
       validity_comparison_goal; paid_sum; payout_comparison; validity_comparison;
       external_signer = signer; matched_outputs; validity_row; final_row;
       final_proof; beneficiary_atom; minimum; deadline; max_outputs; spans }

let build () = build_internal ()

let validate_and_rebuild candidate =
  let* expected = build_internal () in
  if candidate = expected then Ok expected
  else error "CLOG-E2758" expected.spans.finish
      "candidate C5 plan does not equal the freshly rebuilt canonical plan"

let validate candidate =
  match validate_and_rebuild candidate with Ok _ -> Ok () | Error e -> Error e

let validate_candidate = validate
