(* C4i — canonical typed FC01 plan.  The only fixture preparation in this
   module is the Reference/Cardano analysis input; it never enters lowering. *)

(* L51: shared skeleton, repinned so the record stays structurally
   identical for every consumer. *)
type error = Fc_live_common.error = {
  code : string;
  span : Syntax.span;
  message : string;
}

type bounds = {
  tx_signatory : Z.t;
  tx_validity_lower : Z.t;
  tx_output : Z.t;
  fc01_vested : Z.t;
}

type spans = {
  finish : Syntax.span;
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
  paid_sum_goal : Planner.scheduled_goal;
  paid_sum : Planner.aggregate_evidence;
  payout_comparison : Planner.comparison_evidence;
  validity_goal : Planner.scheduled_goal;
  validity_comparison : Planner.comparison_evidence;
  beneficiary : string;
  minimum : Z.t;
  deadline : Z.t;
  max_outputs : Z.t;
  spans : spans;
}

type candidate = t

let canonical_filename = "fc01_live.clog"

(* FAM-2 (lane 91): the canonical beneficiary is a validated 28-byte key
   (printable short name padded with '_'), spelled as 56-hex in the
   source. [beneficiary_key] is the key bytes; [beneficiary_hex] its
   source spelling. *)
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
      "pred tx_validity_lower(integer::out) is semidet.";
      "pred tx_output(payment_key_hash::out, integer::out) is nondet.";
      "pred fc01_vested(integer::out, integer::out) is semidet.";
      "fc01_vested(Paid, Lower) :- sum(tx_output(\"" ^ beneficiary_hex
      ^ "\", Amount), Amount, Paid), Paid >= 5, tx_validity_lower(Lower), Lower >= 100." ]

let default_bounds =
  { tx_signatory = Z.zero;
    tx_validity_lower = Z.one;
    tx_output = Z.of_int 8;
    fc01_vested = Z.one }

let expected_minimum = Z.of_int 5
let expected_deadline = Z.of_int 100

let ( let* ) result f = match result with Ok value -> f value | Error _ as e -> e

let default_span filename =
  { Syntax.start_pos = { filename; line = 1; column = 1 };
    end_pos = { filename; line = 1; column = 1 } }

let error = Fc_live_common.error
let format_error = Fc_live_common.format_error
let string_of_error = Fc_live_common.string_of_error

let convert_cardano_error (error : Cardano_relations.error) =
  { code = error.code; span = error.span; message = error.message }

let convert_reference_error (error : Reference_types.error) =
  { code = error.code; span = error.span; message = error.message }

let find_declaration (program : Checked.program) name =
  List.find_map
    (fun (statement : Checked.statement) ->
      match statement.form with
      | Checked.Predicate declaration when declaration.name = name ->
          Some declaration
      | Checked.Predicate _ | Checked.Fact _ | Checked.Rule _ | Checked.Query _ ->
          None)
    program

let expected_type = function
  | `Integer -> Checked.Integer
  | `Named name -> Checked.Named name

let expected_mode = function `In -> Checked.In | `Out -> Checked.Out

let validate_declaration program ~name ~types ~modes ~determinism span =
  match find_declaration program name with
  | None ->
      error "CLOG-E2734" span
        (Printf.sprintf "canonical declaration `%s` is missing" name)
  | Some declaration ->
      let shape =
        List.length declaration.arguments = List.length types
        && List.length types = List.length modes
        && List.for_all2
             (fun (argument : Checked.declaration_argument) typ ->
               argument.typ = expected_type typ)
             declaration.arguments types
        && List.for_all2
             (fun (argument : Checked.declaration_argument) mode ->
               argument.mode = expected_mode mode)
             declaration.arguments modes
      in
      if not shape || declaration.determinism <> determinism
         || declaration.multiplicity <> Checked.Set
      then
        error "CLOG-E2734" declaration.span
          (Printf.sprintf
             "canonical declaration `%s` has the wrong type, mode, multiplicity, or determinism"
             name)
      else Ok declaration

let validate_declarations program span =
  let* signatory =
    validate_declaration program ~name:"tx_signatory"
      ~types:[ `Named "payment_key_hash" ] ~modes:[ `Out ]
      ~determinism:Checked.Nondet span
  in
  let* validity =
    validate_declaration program ~name:"tx_validity_lower"
      ~types:[ `Integer ] ~modes:[ `Out ] ~determinism:Checked.Semidet span
  in
  let* output =
    validate_declaration program ~name:"tx_output"
      ~types:[ `Named "payment_key_hash"; `Integer ] ~modes:[ `Out; `Out ]
      ~determinism:Checked.Nondet span
  in
  let* vested =
    validate_declaration program ~name:"fc01_vested"
      ~types:[ `Integer; `Integer ] ~modes:[ `Out; `Out ]
      ~determinism:Checked.Semidet span
  in
  Ok (signatory, validity, output, vested)

let bounds_as_list bounds =
  [ { Planner.predicate = "tx_signatory"; maximum = bounds.tx_signatory };
    { Planner.predicate = "tx_validity_lower"; maximum = bounds.tx_validity_lower };
    { Planner.predicate = "tx_output"; maximum = bounds.tx_output };
    { Planner.predicate = "fc01_vested"; maximum = bounds.fc01_vested } ]

let predicate_plan (analysis : Cardano_relations.t) name span =
  match
    List.find_opt
      (fun (predicate : Planner.predicate_plan) -> predicate.name = name)
      analysis.planner.predicates
  with
  | Some predicate -> Ok predicate
  | None ->
      error "CLOG-E2735" span
        (Printf.sprintf "canonical predicate plan `%s` is missing" name)

let validate_predicate_plan analysis (declaration : Checked.declaration) ~name ~bound ~source_count
    ~admitted =
  let* predicate = predicate_plan analysis name declaration.span in
  if predicate.declaration_span <> declaration.span
     || predicate.finite_bound <> bound
     || predicate.source_occurrence_count <> source_count
     || predicate.admitted_count <> admitted
     || predicate.multiplicity <> Checked.Set
  then
    error "CLOG-E2735" declaration.span
      (Printf.sprintf "canonical predicate plan `%s` is inconsistent" name)
  else Ok predicate

let find_rule_plan (analysis : Cardano_relations.t) span =
  match
    List.find_opt
      (fun (rule : Planner.rule_plan) -> rule.head.predicate = "fc01_vested")
      analysis.planner.rules
  with
  | Some rule -> Ok rule
  | None -> error "CLOG-E2735" span "canonical fc01_vested rule plan is missing"

let goal_at_source_index (rule : Planner.rule_plan) index span =
  match
    List.find_opt
      (fun (goal : Planner.scheduled_goal) -> goal.source_index = index)
      rule.goals
  with
  | Some goal -> Ok goal
  | None ->
      error "CLOG-E2735" span
        (Printf.sprintf "canonical scheduled source index %d is missing" index)

let checked_comparison goal span =
  match goal.Planner.comparison_evidence with
  | Some evidence -> Ok evidence
  | None -> error "CLOG-E2737" span "canonical comparison evidence is missing"

let checked_sum goal span =
  match goal.Planner.aggregate_evidence with
  | Some evidence -> Ok evidence
  | None -> error "CLOG-E2736" span "canonical Sum evidence is missing"

let variable_is name (term : Checked.term) =
  match term.source with Syntax.Variable candidate -> candidate = name | _ -> false

let integer_is value (term : Checked.term) =
  match term.source with
  | Syntax.Integer_literal candidate -> Z.equal candidate value
  | Syntax.Atom _ | Syntax.Variable _ | Syntax.String_literal _
  | Syntax.Compound _ -> false

let source_goal_span (goal : Planner.scheduled_goal) = goal.goal.span

let validate_scheduled_shape (rule : Planner.rule_plan)
    (validity_decl : Checked.declaration) (vested_decl : Checked.declaration)
    output_decl ~output_bound span =
  let scheduled_indices =
    List.mapi
      (fun scheduled_index (goal : Planner.scheduled_goal) ->
        (scheduled_index, goal.source_index)) rule.goals
  in
  if scheduled_indices <> [ (0, 0); (1, 1); (2, 2); (3, 3) ] then
    error "CLOG-E2735" rule.span "canonical rule source indices or schedule order changed"
  else
    let* paid_sum_goal = goal_at_source_index rule 0 span in
    let* payout_goal = goal_at_source_index rule 1 span in
    let* validity_goal = goal_at_source_index rule 2 span in
    let* validity_comparison_goal = goal_at_source_index rule 3 span in
    let* paid_sum = checked_sum paid_sum_goal span in
    let* payout_comparison = checked_comparison payout_goal span in
    let* validity_comparison = checked_comparison validity_comparison_goal span in
    let* () =
      match rule.head.arguments with
      | [ paid; lower ]
        when rule.head.predicate = vested_decl.name
             && vested_decl.name = "fc01_vested"
             && paid.source = Syntax.Variable "Paid"
             && paid.typ = Checked.Integer
             && lower.source = Syntax.Variable "Lower"
             && lower.typ = Checked.Integer -> Ok ()
      | _ -> error "CLOG-E2735" rule.head.span
               "canonical fc01_vested head or checked result type changed"
    in
    let* () =
      match validity_decl.arguments with
      | [ argument ]
        when validity_decl.name = "tx_validity_lower"
             && argument.typ = Checked.Integer
             && argument.mode = Checked.Out
             && validity_goal.source_index = 2
             && validity_goal.goal.atom.predicate = validity_decl.name -> Ok ()
      | _ -> error "CLOG-E2735" validity_decl.span
               "canonical tx_validity_lower declaration identity or type changed"
    in
    let* () =
      match paid_sum_goal.goal.atom.arguments with
      | [ filter; amount ]
        when paid_sum_goal.binding_before = []
             && paid_sum_goal.binding_after = [ "Paid" ]
             && filter.source = Syntax.String_literal beneficiary_hex
             && amount.source = Syntax.Variable "Amount" -> Ok ()
      | _ -> error "CLOG-E2735" (source_goal_span paid_sum_goal)
               "invalid FC01 Sum target or binding transition"
    in
    let* () =
      match paid_sum.operation with
      | Planner.Sum { value_name; value_selector; value_span; value_target_span;
                      value_column; value_type } ->
          let selector_target_span =
            match paid_sum_goal.goal.atom.arguments with
            | _filter :: amount :: _ -> amount.span
            | [] -> paid_sum_goal.goal.atom.span
            | [ _filter ] -> paid_sum_goal.goal.atom.span
          in
          let check label condition =
            if condition then Ok ()
            else error "CLOG-E2736" paid_sum_goal.goal.span
                   ("canonical Sum evidence changed: " ^ label)
          in
          let* () = check "value name" (value_name = "Amount") in
          let* () = check "selector column" (value_column = 1) in
          let* () = check "selector type" (value_type = Checked.Integer) in
          let* () = check "selector variable" (variable_is "Amount" value_selector) in
          let* () = check "selector span" (value_span = value_selector.span) in
          let* () =
            if value_target_span = selector_target_span then Ok ()
            else
              error "CLOG-E2736" paid_sum_goal.goal.span
                (Printf.sprintf "canonical Sum evidence changed: target span %s vs %s"
                   (Syntax.string_of_span value_target_span)
                   (Syntax.string_of_span selector_target_span))
          in
          let* () = check "aggregate span"
              (paid_sum.aggregate_span = paid_sum_goal.goal.span) in
          let* () = check "target atom span"
              (paid_sum.target_span = paid_sum_goal.goal.atom.span) in
          let* () = check "result name" (paid_sum.result_name = "Paid") in
          let* () = check "result type" (paid_sum.result_type = Checked.Integer) in
          let* () = check "counted relation" (paid_sum.counted_relation = "tx_output") in
          let* () = check "counted declaration"
              (paid_sum.counted_declaration = output_decl) in
          let* () = check "multiplicity" (paid_sum.multiplicity = Checked.Set) in
          check "finite bound" (paid_sum.finite_bound = output_bound)
      | Planner.Count ->
          error "CLOG-E2736" paid_sum_goal.goal.span "canonical aggregate is not Sum"
    in
    let* () =
      if not (variable_is "Paid" payout_comparison.left)
         || not (integer_is expected_minimum payout_comparison.right)
         || payout_comparison.operator <> Syntax.Greater_equal
         || payout_comparison.left_type <> Checked.Integer
         || payout_comparison.right_type <> Checked.Integer
         || payout_comparison.comparison_span <> payout_goal.goal.span
      then
        error "CLOG-E2737" payout_goal.goal.span "canonical Paid >= 5 evidence changed"
      else Ok ()
    in
    let* () =
      match validity_goal.goal.atom.arguments with
      | [ lower ]
        when validity_goal.binding_before = [ "Paid" ]
             && validity_goal.binding_after = [ "Lower"; "Paid" ]
             && lower.source = Syntax.Variable "Lower"
             && lower.typ = Checked.Integer
             && (match validity_goal.goal.source.atom.node.arguments with
                 | [ source_lower ] ->
                     validity_goal.goal.source.atom.node.predicate.node
                     = "tx_validity_lower"
                     && validity_goal.goal.source.atom.span = validity_goal.goal.atom.span
                     && source_lower.node = lower.source
                     && source_lower.span = lower.span
                 | _ -> false)
             && not validity_goal.goal.negated
             && Option.is_none validity_goal.goal.aggregate
             && Option.is_none validity_goal.goal.comparison -> Ok ()
      | _ -> error "CLOG-E2735" validity_goal.goal.span
               "invalid tx_validity_lower binding transition"
    in
    let* () =
      if not (variable_is "Lower" validity_comparison.left)
         || not (integer_is expected_deadline validity_comparison.right)
         || validity_comparison.operator <> Syntax.Greater_equal
         || validity_comparison.left_type <> Checked.Integer
         || validity_comparison.right_type <> Checked.Integer
         || validity_comparison.comparison_span <> validity_comparison_goal.goal.span
      then
        error "CLOG-E2737" validity_comparison_goal.goal.span
          "canonical Lower >= 100 evidence changed"
      else Ok ()
    in
    let* () =
      match validity_comparison_goal.goal.comparison with
      | Some comparison
        when comparison.left.source = Syntax.Variable "Lower"
             && comparison.left.typ = Checked.Integer
             && comparison.right.source = Syntax.Integer_literal expected_deadline
             && comparison.right.typ = Checked.Integer
             && comparison.operator = Syntax.Greater_equal
             && comparison.span = validity_comparison.comparison_span
             && comparison.source.left.node = comparison.left.source
             && comparison.source.left.span = comparison.left.span
             && comparison.source.right.node = comparison.right.source
             && comparison.source.right.span = comparison.right.span
             && comparison.source.operator.node = comparison.operator -> Ok ()
      | _ -> error "CLOG-E2737" validity_comparison_goal.goal.span
               "canonical tx_validity_lower comparison atom or span changed"
    in
    Ok
      ( paid_sum_goal, paid_sum, payout_goal, payout_comparison, validity_goal,
        validity_comparison_goal, validity_comparison )

let validate_reference (outputs : Cardano_relations.typed_external_relation)
    (reference : Reference_executor.t) (vested_decl : Checked.declaration)
    (rule : Planner.rule_plan) (paid_sum_goal : Planner.scheduled_goal)
    (paid_sum : Planner.aggregate_evidence)
    (payout_goal : Planner.scheduled_goal)
    (payout_comparison : Planner.comparison_evidence)
    (validity_goal : Planner.scheduled_goal)
    (validity_comparison_goal : Planner.scheduled_goal)
    (validity_comparison : Planner.comparison_evidence) span =
  let* sum =
    match reference.aggregate_checks with
    | [ sum ] -> Ok sum
    | _ -> error "CLOG-E2736" span "Reference FC01 aggregate evidence is not unique"
  in
  let* () =
    if sum.operation <> paid_sum.operation
       || sum.relation <> "tx_output"
       || sum.key
          <> [ Fact_catalog.Named
                 { type_name = "payment_key_hash"; atom = beneficiary_key } ]
       || sum.result_name <> "Paid"
       || sum.count <> Z.of_int 2
       || sum.result <> Z.of_int 5
       || sum.match_count <> Z.of_int 2 || sum.finite_bound <> paid_sum.finite_bound
       || sum.multiplicity <> Checked.Set
       || sum.aggregate_source_index <> paid_sum_goal.source_index
       || sum.aggregate_span <> paid_sum.aggregate_span
       || not (Z.equal sum.yielded_solutions Z.one)
       || not sum.passed
    then
      error "CLOG-E2736" sum.aggregate_span
        "Reference FC01 Sum result or provenance changed"
    else Ok ()
  in
  let* () =
    if List.length sum.matched <> 2 then
      error "CLOG-E2736" sum.aggregate_span "Reference FC01 Sum match count is not exact"
    else
      let expected =
        [ ( Z.one,
            [ Fact_catalog.Named { type_name = "payment_key_hash"; atom = beneficiary_key };
              Fact_catalog.Integer (Z.of_int 2) ] );
          ( Z.of_int 2,
            [ Fact_catalog.Named { type_name = "payment_key_hash"; atom = beneficiary_key };
              Fact_catalog.Integer (Z.of_int 3) ] ) ]
      in
      let valid =
        List.for_all2
          (fun (match_row : Reference_types.count_match) (fixture_index, values) ->
            match match_row.matched_proof with
            | Reference_types.External_typed { relation = "tx_output"; row_id;
                                               fixture_index = proof_index } ->
                Z.equal proof_index fixture_index
                && String.equal row_id match_row.matched_row_id
                &&
                (match
                   List.find_opt
                     (fun (row : Cardano_relations.typed_external_row) ->
                       String.equal row.id row_id)
                     outputs.rows
                 with
                 | Some row ->
                     row.values = values
                     && row.origin.relation = Cardano_relations.Tx_output
                     && Z.equal row.origin.fixture_index fixture_index
                     && row.origin.fixture_values = values
                 | None -> false)
            | Reference_types.External_typed _ | Reference_types.Source_fact _
            | Reference_types.External_signatory _ | Reference_types.Negative_absence _
            | Reference_types.Rule_application _
            | Reference_types.Computed_sum _
            | Reference_types.Validity_strict_before _ -> false)
          sum.matched expected
      in
      if valid then Ok ()
      else
        error "CLOG-E2736" sum.aggregate_span
          "Reference FC01 Sum origins are not External_typed"
  in
  let comparison_source_indices =
    List.map
      (fun (check : Reference_types.comparison_check) -> check.source_index)
      reference.comparison_checks
  in
  let* () =
    if comparison_source_indices = [ 1; 3 ] then Ok ()
    else error "CLOG-E2737" span "Reference FC01 comparison source indices are not exact"
  in
  let* payout_check =
    match
      List.find_opt
        (fun (check : Reference_types.comparison_check) -> check.source_index = 1)
        reference.comparison_checks
    with
    | Some check
      when check.left = Z.of_int 5 && check.right = Z.of_int 5
           && check.operator = Syntax.Greater_equal
           && check.goal_span = payout_goal.goal.span
           && check.comparison_span = payout_comparison.comparison_span
           && check.passed -> Ok check
    | Some check ->
        error "CLOG-E2737" check.comparison_span
          "Reference FC01 payout comparison observation changed"
    | None -> error "CLOG-E2737" span "Reference FC01 payout comparison is missing"
  in
  let* validity_check =
    match
      List.find_opt
        (fun (check : Reference_types.comparison_check) -> check.source_index = 3)
        reference.comparison_checks
    with
    | Some check
      when check.left = Z.of_int 100 && check.right = Z.of_int 100
           && check.operator = Syntax.Greater_equal
           && check.goal_span = validity_comparison_goal.goal.span
           && check.comparison_span = validity_comparison.comparison_span
           && check.passed -> Ok check
    | Some check ->
        error "CLOG-E2737" check.comparison_span
          "Reference FC01 validity comparison observation changed"
    | None -> error "CLOG-E2737" span "Reference FC01 validity comparison is missing"
  in
  let* validity_row =
    match reference.cardano_analysis.validity_lower.rows with
    | [ row ]
      when row.values = [ Fact_catalog.Integer expected_deadline ]
           && row.origin.relation = Cardano_relations.Tx_validity_lower
           && Z.equal row.origin.fixture_index Z.zero -> Ok row
    | _ -> error "CLOG-E2735" validity_goal.goal.span
             "canonical tx_validity_lower fixture row is not exact"
  in
  let* vested_relation =
    match
      List.filter
        (fun (relation : Reference_types.relation) ->
          relation.declaration.name = "fc01_vested")
        reference.relations
    with
    | [ relation ] when relation.declaration = vested_decl -> Ok relation
    | [ relation ] -> error "CLOG-E2735" relation.declaration.span
                     "Reference fc01_vested declaration identity changed"
    | _ -> error "CLOG-E2735" rule.span
             "Reference fc01_vested relation is not unique"
  in
  let* final_row =
    match vested_relation.rows with
    | [ row ]
      when row.predicate = "fc01_vested"
           && row.values =
              [ Fact_catalog.Integer (Z.of_int 5);
                Fact_catalog.Integer expected_deadline ]
           && row.discarded_derivations = [] -> Ok row
    | _ -> error "CLOG-E2735" rule.span
             "Reference fc01_vested result is not exactly the canonical row"
  in
  let witness_shape scheduled_index (scheduled : Planner.scheduled_goal)
      (witness : Reference_types.goal_witness) =
    witness.scheduled_index = scheduled_index
    && witness.source_index = scheduled.source_index
    && witness.goal_span = scheduled.goal.span
  in
  let inner_rule_application predicate rule_span = function
    | Reference_types.Rule_application
        { predicate = actual; rule_span = actual_span; goals = [] } ->
        actual = predicate && actual_span = rule_span
    | Reference_types.Source_fact _ | Reference_types.External_signatory _
    | Reference_types.External_typed _ | Reference_types.Negative_absence _
    | Reference_types.Rule_application _ | Reference_types.Computed_sum _
    | Reference_types.Validity_strict_before _ -> false
  in
  let* () =
    match final_row.proof with
    | Reference_types.Rule_application { predicate; rule_span; goals } ->
        let valid_rule_head =
          predicate = "fc01_vested" && predicate = rule.head.predicate
          && rule_span = rule.span
        in
        (match goals with
         | [ sum_witness; payout_witness; validity_witness;
             validity_comparison_witness ] ->
             let valid_sum_witness =
               witness_shape 0 paid_sum_goal sum_witness
               && sum_witness.predicate = "tx_output"
               && sum_witness.row_id <> ""
               && sum_witness.count_observation = Some sum
               && Option.is_none sum_witness.comparison_observation
               && inner_rule_application "tx_output" paid_sum.aggregate_span
                    sum_witness.proof
             in
             let valid_payout_witness =
               witness_shape 1 payout_goal payout_witness
               && payout_witness.predicate = "<comparison>"
               && payout_witness.row_id <> ""
               && Option.is_none payout_witness.count_observation
               && payout_witness.comparison_observation = Some payout_check
               && inner_rule_application "<comparison>"
                    payout_comparison.comparison_span payout_witness.proof
             in
             let valid_validity_witness =
               witness_shape 2 validity_goal validity_witness
               && validity_witness.predicate = "tx_validity_lower"
               && validity_witness.row_id = validity_row.id
               && Option.is_none validity_witness.count_observation
               && Option.is_none validity_witness.comparison_observation
               && (match validity_witness.proof with
                   | Reference_types.External_typed
                       { relation = "tx_validity_lower"; row_id; fixture_index } ->
                       row_id = validity_row.id && Z.equal fixture_index Z.zero
                   | Reference_types.Source_fact _
                   | Reference_types.External_signatory _
                   | Reference_types.External_typed _
                   | Reference_types.Negative_absence _
                   | Reference_types.Rule_application _
                   | Reference_types.Computed_sum _
                   | Reference_types.Validity_strict_before _ -> false)
             in
             let valid_validity_comparison_witness =
               witness_shape 3 validity_comparison_goal validity_comparison_witness
               && validity_comparison_witness.predicate = "<comparison>"
               && validity_comparison_witness.row_id <> ""
               && Option.is_none validity_comparison_witness.count_observation
               && validity_comparison_witness.comparison_observation = Some validity_check
               && inner_rule_application "<comparison>"
                    validity_comparison.comparison_span
                    validity_comparison_witness.proof
             in
             if valid_rule_head && valid_sum_witness && valid_payout_witness
                && valid_validity_witness && valid_validity_comparison_witness
             then Ok ()
             else error "CLOG-E2735" rule.span
                    "Reference fc01_vested proof is not tied to the canonical rule and goals"
         | _ -> error "CLOG-E2735" rule.span
                  "Reference fc01_vested proof goal witnesses are not exact")
    | Reference_types.Source_fact _ | Reference_types.External_signatory _
    | Reference_types.External_typed _ | Reference_types.Negative_absence _
    | Reference_types.Computed_sum _ | Reference_types.Validity_strict_before _ ->
        error "CLOG-E2735" rule.span
          "Reference fc01_vested result lacks its canonical Rule_application proof"
  in
  Ok ()

let extract_lowering_constants (paid_sum_goal : Planner.scheduled_goal)
    (paid_sum : Planner.aggregate_evidence)
    (payout_comparison : Planner.comparison_evidence)
    (validity_comparison : Planner.comparison_evidence) =
  match ( paid_sum_goal.Planner.goal.atom.arguments,
          payout_comparison.Planner.right.source,
          validity_comparison.Planner.right.source )
  with
  | filter :: _, Syntax.Integer_literal minimum, Syntax.Integer_literal deadline ->
      (match filter.Checked.source with
       (* FAM-2 (lane 91): the canonical beneficiary is a validated 56-hex
          key literal; it decodes to the 28 key bytes. Free atoms stay
          refused (CLOG-E2735 keeps its nominal-atom contract for them). *)
       | Syntax.String_literal hex -> (
           match Checked.decode_payment_key_hash_literal hex with
           | Ok beneficiary ->
               Ok
                 ( beneficiary,
                   minimum,
                   deadline,
                   paid_sum.Planner.finite_bound )
           | Error msg -> error "CLOG-E2735" filter.span msg)
       | Syntax.Atom _ | Syntax.Variable _ | Syntax.Integer_literal _
       | Syntax.Compound _ ->
           error "CLOG-E2735" filter.span
             "canonical FC01 beneficiary is not a validated key literal")
  | _ ->
      error "CLOG-E2737" paid_sum_goal.goal.span
        "canonical FC01 lowering constants cannot be extracted from checked evidence"

let build_internal () =
  let anchor = default_span canonical_filename in
  let* syntax_program =
    match Syntax.parse ~filename:canonical_filename canonical_source with
    | Ok program -> Ok program
    | Error parse_error -> error "CLOG-E2730" parse_error.span parse_error.message
  in
  let* checked_program =
    match Checked.check_declarative_program syntax_program with
    | Ok program -> Ok program
    | Error checked_error -> error "CLOG-E2731" checked_error.span checked_error.message
  in
  let* signatory_decl, validity_decl, output_decl, vested_decl =
    validate_declarations checked_program anchor
  in
  let bounds = default_bounds in
  let* analysis =
    match
      Cardano_relations.analyze_source ~filename:canonical_filename
        ~bounds:(bounds_as_list bounds) ~signatories:[]
        ~validity_lower:expected_deadline
        ~outputs:
          [ (Cabol_kernel.Types.Pub_key_hash.of_string "other", Z.of_int 9);
            ( Cabol_kernel.Types.Pub_key_hash.of_string beneficiary_key,
              Z.of_int 2 );
            ( Cabol_kernel.Types.Pub_key_hash.of_string beneficiary_key,
              Z.of_int 3 ) ]
        canonical_source
    with
    | Ok analysis -> Ok analysis
    | Error relation_error ->
        let converted = convert_cardano_error relation_error in
        error "CLOG-E2732" converted.span converted.message
  in
  let* () =
    if analysis.checked_program = checked_program then Ok ()
    else
      error "CLOG-E2732" anchor
        "Cardano analysis did not retain the canonical Checked program"
  in
  let* reference =
    match Reference_executor.execute analysis with
    | Ok reference -> Ok reference
    | Error reference_error ->
        let converted = convert_reference_error reference_error in
        error "CLOG-E2733" converted.span converted.message
  in
  let* () =
    let* _ = validate_predicate_plan analysis signatory_decl ~name:"tx_signatory"
        ~bound:bounds.tx_signatory ~source_count:Z.zero ~admitted:Z.zero in
    let* _ = validate_predicate_plan analysis validity_decl ~name:"tx_validity_lower"
        ~bound:bounds.tx_validity_lower ~source_count:Z.zero ~admitted:Z.zero in
    let* _ = validate_predicate_plan analysis output_decl ~name:"tx_output"
        ~bound:bounds.tx_output ~source_count:Z.zero ~admitted:Z.zero in
    let* _ = validate_predicate_plan analysis vested_decl ~name:"fc01_vested"
        ~bound:bounds.fc01_vested ~source_count:Z.zero ~admitted:Z.zero in
    Ok ()
  in
  let* rule = find_rule_plan analysis anchor in
  let* paid_sum_goal, paid_sum, payout_goal, payout_comparison, validity_goal,
      validity_comparison_goal, validity_comparison =
    validate_scheduled_shape rule validity_decl vested_decl output_decl
      ~output_bound:bounds.tx_output anchor
  in
  let* () =
    validate_reference analysis.outputs reference vested_decl rule paid_sum_goal
      paid_sum payout_goal payout_comparison validity_goal validity_comparison_goal
      validity_comparison anchor
  in
  let* beneficiary, minimum, deadline, max_outputs =
    extract_lowering_constants paid_sum_goal paid_sum payout_comparison
      validity_comparison
  in
  let filter_span =
    match paid_sum_goal.goal.atom.arguments with
    | filter :: _ -> filter.span
    | [] -> paid_sum_goal.goal.atom.span
  in
  let spans =
    { finish = rule.span;
      paid_loop = paid_sum.aggregate_span;
      projection = paid_sum.target_span;
      filter = filter_span;
      sum = paid_sum.aggregate_span;
      payout_threshold = payout_comparison.comparison_span;
      overflow = output_decl.span;
      validity = validity_comparison.comparison_span }
  in
  Ok
    { filename = canonical_filename;
      source = canonical_source;
      bounds;
      checked_program;
      analysis;
      reference;
      paid_sum_goal;
      paid_sum;
      payout_comparison;
      validity_goal;
      validity_comparison;
      beneficiary;
      minimum;
      deadline;
      max_outputs;
      spans }

let build () = build_internal ()

let validate_and_rebuild candidate =
  let* expected = build_internal () in
  if candidate = expected then Ok expected
  else
    error "CLOG-E2739" expected.spans.finish
      "candidate C4i plan does not equal the freshly rebuilt canonical plan"

let validate candidate =
  match validate_and_rebuild candidate with Ok _ -> Ok () | Error _ as error -> error

let validate_candidate = validate
