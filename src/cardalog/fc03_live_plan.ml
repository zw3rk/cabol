(* C7 — all lowering authority is retained from the normal CardaLog pipeline. *)

type error = { code : string; span : Syntax.span; message : string }

type bounds = {
  tx_signatory : Z.t;
  authorized_signer : Z.t;
  present : Z.t;
  threshold_met : Z.t;
}

type spans = {
  finish : Syntax.span;
  present_rule : Syntax.span;
  authorized_goal : Syntax.span;
  signatory_goal : Syntax.span;
  threshold_count : Syntax.span;
  threshold_comparison : Syntax.span;
  overflow : Syntax.span;
}

type t = {
  filename : string;
  source : string;
  bounds : bounds;
  checked_program : Checked.program;
  authorized_facts : Checked.atom list;
  authorized_fact_spans : Syntax.span list;
  authorized_catalog_rows : Fact_catalog.admitted_row list;
  authorized_source_proofs : Reference_types.proof list;
  analysis : Cardano_relations.t;
  reference : Reference_executor.t;
  tx_signatory : Checked.declaration;
  authorized_signer : Checked.declaration;
  present : Checked.declaration;
  threshold_met : Checked.declaration;
  present_rule : Planner.rule_plan;
  threshold_rule : Planner.rule_plan;
  present_authorized_goal : Planner.scheduled_goal;
  present_signatory_goal : Planner.scheduled_goal;
  threshold_count_goal : Planner.scheduled_goal;
  threshold_comparison_goal : Planner.scheduled_goal;
  threshold_count : Planner.aggregate_evidence;
  threshold_comparison : Planner.comparison_evidence;
  external_signatories : Cardano_relations.external_relation;
  present_rows : Reference_executor.row list;
  count_observation : Reference_types.aggregate_check;
  comparison_observation : Reference_types.comparison_check;
  threshold_row : Reference_executor.row;
  threshold_proof : Reference_types.proof;
  authorized_bytes : bytes list;
  threshold : Z.t;
  max_signatories : Z.t;
  spans : spans;
}

type candidate = t

let canonical_filename = "fc03_live.clog"

let canonical_source =
  String.concat "\n"
    [ "pred tx_signatory(payment_key_hash::out) is nondet.";
      "pred authorized_signer(payment_key_hash::in) is semidet.";
      "pred present(payment_key_hash::out) is nondet.";
      "pred threshold_met(integer::out) is semidet.";
      "authorized_signer(alice).";
      "authorized_signer(bob).";
      "authorized_signer(carol).";
      "present(Signer) :- authorized_signer(Signer), tx_signatory(Signer).";
      "threshold_met(Count) :- count(present(_), Count), 2 <= Count." ]

let default_bounds =
  { tx_signatory = Z.of_int 8;
    authorized_signer = Z.of_int 8;
    present = Z.of_int 8;
    threshold_met = Z.one }

let ( let* ) result f = match result with Ok value -> f value | Error _ as e -> e

let anchor () =
  { Syntax.start_pos = { filename = canonical_filename; line = 1; column = 1 };
    end_pos = { filename = canonical_filename; line = 1; column = 1 } }

let error code span message = Error { code; span; message }

let format_error error =
  Printf.sprintf "%s: %s: %s" error.code
    (Syntax.string_of_span error.span) error.message

let string_of_error = format_error

let convert_cardano (e : Cardano_relations.error) = error e.code e.span e.message
let convert_reference (e : Reference_types.error) = error e.code e.span e.message

let find_declaration (program : Checked.program) name =
  List.find_map
    (fun (statement : Checked.statement) ->
      match statement.form with
      | Checked.Predicate declaration when declaration.name = name -> Some declaration
      | Checked.Predicate _ | Checked.Fact _ | Checked.Rule _ | Checked.Query _ -> None)
    program

let declaration program ~name ~typ ~mode ~determinism span =
  match find_declaration program name with
  | None -> error "CLOG-E2770" span ("missing canonical declaration `" ^ name ^ "`")
  | Some declaration ->
      let shape =
        match declaration.arguments with
        | [ argument ] -> argument.typ = typ && argument.mode = mode
        | _ -> false
      in
      if declaration.source.name.node = name && shape
         && declaration.determinism = determinism
         && declaration.multiplicity = Checked.Set
      then Ok declaration
      else error "CLOG-E2770" declaration.span
          ("canonical declaration `" ^ name ^ "` changed")

let bounds_list (bounds : bounds) =
  [ { Planner.predicate = "tx_signatory"; maximum = bounds.tx_signatory };
    { predicate = "authorized_signer"; maximum = bounds.authorized_signer };
    { predicate = "present"; maximum = bounds.present };
    { predicate = "threshold_met"; maximum = bounds.threshold_met } ]

let predicate_plan (analysis : Cardano_relations.t) name span =
  match List.find_opt (fun (p : Planner.predicate_plan) -> p.name = name)
          analysis.planner.predicates with
  | Some p -> Ok p
  | None -> error "CLOG-E2771" span ("missing predicate plan `" ^ name ^ "`")

let validate_predicate analysis (declaration : Checked.declaration)
    ~name ~bound ~source_count ~admitted ~scc_id ~stratum =
  let* predicate = predicate_plan analysis name declaration.span in
  if predicate.name = name && predicate.declaration_span = declaration.span
     && predicate.determinism = declaration.determinism
     && predicate.multiplicity = Checked.Set
     && predicate.finite_bound = bound
     && predicate.source_occurrence_count = source_count
     && predicate.admitted_count = admitted
     && predicate.scc_id = scc_id
     && predicate.stratum = stratum
     && predicate.recursion = Planner.Acyclic
  then Ok predicate
  else error "CLOG-E2771" declaration.span
      ("predicate plan `" ^ name ^ "` changed")

let rule_for (analysis : Cardano_relations.t) name span =
  match List.find_opt (fun (r : Planner.rule_plan) -> r.head.predicate = name)
          analysis.planner.rules with
  | Some rule -> Ok rule
  | None -> error "CLOG-E2772" span ("missing rule plan `" ^ name ^ "`")

let goal_at (rule : Planner.rule_plan) index span =
  match List.find_opt (fun (g : Planner.scheduled_goal) -> g.source_index = index)
          rule.goals with
  | Some goal -> Ok goal
  | None -> error "CLOG-E2772" span (Printf.sprintf "missing scheduled source index %d" index)

let variable name (term : Checked.term) =
  term.source = Syntax.Variable name

let integer_literal value (term : Checked.term) =
  match term.source with
  | Syntax.Integer_literal actual -> Z.equal actual value
  | Syntax.Atom _ | Syntax.Variable _ | Syntax.String_literal _ | Syntax.Compound _ -> false

let ordinary_goal (goal : Planner.scheduled_goal) ~predicate ~before ~after ~arguments span =
  if not goal.goal.negated && goal.goal.atom.predicate = predicate
     && goal.goal.atom.arguments = arguments
     && goal.goal.atom.span = goal.goal.source.atom.span
     && goal.goal.atom.source = goal.goal.source.atom.node
     && goal.binding_before = before && goal.binding_after = after
     && Option.is_none goal.goal.aggregate && Option.is_none goal.goal.comparison
  then Ok ()
  else error "CLOG-E2772" span ("canonical goal `" ^ predicate ^ "` changed")

let extract_facts (checked : Checked.program) (declaration : Checked.declaration) =
  let facts =
    List.filter_map
      (fun (statement : Checked.statement) ->
        match statement.form with
        | Checked.Fact atom when atom.predicate = declaration.name -> Some atom
        | Checked.Predicate _ | Checked.Fact _ | Checked.Rule _ | Checked.Query _ -> None)
      checked
  in
  let* () =
    if List.length facts = 3 then Ok ()
    else error "CLOG-E2773" declaration.span "authorized source fact count is not three"
  in
  let is_hex_digit = function
    | '0' .. '9' | 'a' .. 'f' | 'A' .. 'F' -> true
    | _ -> false
  in
  let is_exact_56_hex value =
    String.length value = 56 && String.for_all is_hex_digit value
  in
  let rec check = function
    | [] -> Ok ()
    | (atom : Checked.atom) :: rest ->
        (match atom.arguments with
         | [ term ] when term.typ = Checked.Named "payment_key_hash" ->
             (match term.source with
              | Syntax.Atom name when name <> "" -> check rest
              | Syntax.Atom _ -> error "CLOG-E2773" term.span "empty authorized key atom"
              | Syntax.String_literal hex when is_exact_56_hex hex -> check rest
              | Syntax.String_literal _ ->
                  error "CLOG-E2773" term.span
                    "authorized quoted keyhash must be exactly 56 hexadecimal \
                     characters"
              | Syntax.Variable _ | Syntax.Integer_literal _ | Syntax.Compound _ ->
                  error "CLOG-E2773" term.span
                    "authorized source fact is not a nominal atom or exact \
                     56-hex literal")
         | _ -> error "CLOG-E2773" atom.span "authorized source fact shape changed")
  in
  let* () = check facts in
  Ok facts

let fact_spans (checked : Checked.program) declaration =
  List.filter_map
    (fun (statement : Checked.statement) ->
      match statement.form with
      | Checked.Fact atom when atom.predicate = declaration.Checked.name ->
          Some statement.span
      | Checked.Predicate _ | Checked.Fact _ | Checked.Rule _ | Checked.Query _ -> None)
    checked

let authorized_bytes facts span =
  let is_hex_digit = function
    | '0' .. '9' | 'a' .. 'f' | 'A' .. 'F' -> true
    | _ -> false
  in
  let decode_56 hex =
    if String.length hex <> 56 || not (String.for_all is_hex_digit hex) then None
    else
      try
        Some
          (Bytes.init 28 (fun i ->
               Char.chr (int_of_string ("0x" ^ String.sub hex (2 * i) 2))))
      with _ -> None
  in
  let rec loop acc = function
    | [] -> Ok (List.rev acc)
    | (atom : Checked.atom) :: rest ->
        (match atom.arguments with
         | [ term ] ->
             (match term.source with
              | Syntax.Atom name -> loop (Bytes.of_string name :: acc) rest
              | Syntax.String_literal hex -> (
                  match decode_56 hex with
                  | Some bytes -> loop (bytes :: acc) rest
                  | None ->
                      error "CLOG-E2773" term.span
                        "authorized quoted keyhash must be exactly 56 \
                         hexadecimal characters")
              | Syntax.Variable _ | Syntax.Integer_literal _ | Syntax.Compound _ ->
                  error "CLOG-E2773" term.span "authorized byte extraction lost its atom")
         | _ -> error "CLOG-E2773" atom.span "authorized byte extraction lost its arity")
  in
  let* bytes = loop [] facts in
  if List.length bytes = 3 && List.for_all (fun value -> Bytes.length value > 0) bytes
  then Ok bytes
  else error "CLOG-E2773" span "authorized byte axis is not exactly three nonempty keys"

let validate_present_rule (rule : Planner.rule_plan) (authorized : Checked.declaration)
    (signatory : Checked.declaration)
    (present : Checked.declaration) span =
  let indices = List.mapi (fun index (g : Planner.scheduled_goal) -> index, g.source_index)
      rule.goals in
  if indices <> [ (0, 1); (1, 0) ] then
    error "CLOG-E2772" rule.span "present schedule indices changed"
  else
    let* authorized_goal = goal_at rule 0 span in
    let* signatory_goal = goal_at rule 1 span in
    let* () =
      match rule.head.arguments with
      | [ signer ] when rule.head.predicate = present.name
                         && signer.typ = Checked.Named "payment_key_hash"
                         && variable "Signer" signer -> Ok ()
      | _ -> error "CLOG-E2772" rule.head.span "present head changed"
    in
    let* () =
      match authorized_goal.goal.atom.arguments with
      | [ signer ] when signer.typ = Checked.Named "payment_key_hash"
                       && variable "Signer" signer ->
          ordinary_goal authorized_goal ~predicate:authorized.name ~before:[ "Signer" ]
            ~after:[ "Signer" ] ~arguments:[ signer ] authorized_goal.goal.span
      | _ -> error "CLOG-E2772" authorized_goal.goal.span "present authorized goal changed"
    in
    let* () =
      match signatory_goal.goal.atom.arguments with
      | [ signer ] when signer.typ = Checked.Named "payment_key_hash"
                       && variable "Signer" signer ->
          ordinary_goal signatory_goal ~predicate:signatory.name ~before:[]
            ~after:[ "Signer" ] ~arguments:[ signer ] signatory_goal.goal.span
      | _ -> error "CLOG-E2772" signatory_goal.goal.span "present signatory goal changed"
    in
    Ok (authorized_goal, signatory_goal)

let validate_threshold_rule (rule : Planner.rule_plan) (present : Checked.declaration)
    (present_plan : Planner.predicate_plan) (threshold : Checked.declaration) span =
  let indices = List.mapi (fun index (g : Planner.scheduled_goal) -> index, g.source_index)
      rule.goals in
  if indices <> [ (0, 0); (1, 1) ] then
    error "CLOG-E2772" rule.span "threshold schedule indices changed"
  else
    let* count_goal = goal_at rule 0 span in
    let* comparison_goal = goal_at rule 1 span in
    let* () =
      match rule.head.arguments with
      | [ count ] when rule.head.predicate = threshold.name
                      && count.typ = Checked.Integer && variable "Count" count -> Ok ()
      | _ -> error "CLOG-E2772" rule.head.span "threshold head changed"
    in
    let* () =
      match count_goal.goal.atom.arguments with
      | [ anonymous ] when anonymous.source = Syntax.Variable "_"
                           && anonymous.typ = Checked.Named "payment_key_hash"
                           && count_goal.binding_before = []
                           && count_goal.binding_after = [ "Count" ]
                           && count_goal.goal.atom.predicate = present.name
                           && not count_goal.goal.negated
                           && Option.is_none count_goal.goal.comparison -> Ok ()
      | _ -> error "CLOG-E2772" count_goal.goal.span "threshold Count target changed"
    in
    let* () =
      match count_goal.goal.aggregate, count_goal.goal.source.aggregate with
      | Some (Checked.Count { source; span; result }),
        Some ({ Syntax.node = Syntax.Count { name = source_name; result = source_result; _ };
                span = source_span })
        when source = Syntax.Count { name = source_name; result = source_result }
             && span = source_span && result.span = source_result.span
             && result.source = source_result.node -> Ok ()
      | Some (Checked.Count _), Some _ | Some (Checked.Count _), None
      | Some (Checked.Sum _), _ | None, _ ->
          error "CLOG-E2774" count_goal.goal.span "checked Count source marker changed"
    in
    let* count =
      match count_goal.aggregate_evidence with
      | Some evidence -> Ok evidence
      | None -> error "CLOG-E2774" count_goal.goal.span "threshold Count evidence is missing"
    in
    let* () =
      match count.operation with
      | Planner.Count ->
          if count.aggregate_span = count_goal.goal.span
             && count.target_span = count_goal.goal.atom.span
             && count.result_span =
                (match count_goal.goal.aggregate with
                 | Some (Checked.Count { result; _ }) -> result.span
                 | Some (Checked.Sum _) | None -> count_goal.goal.span)
             && count.counted_relation = present.name
             && count.counted_declaration = present
             && count.multiplicity = Checked.Set
             && count.finite_bound = present_plan.finite_bound
             && count.predicate_plan_name = present.name
             && count.predicate_plan_declaration_span = present.span
             && count.predicate_plan_identity =
                Printf.sprintf "predicate:%s:declaration=%s:scc=%d:stratum=%d:bound=%s"
                  present_plan.name (Syntax.string_of_span present_plan.declaration_span)
                  present_plan.scc_id present_plan.stratum
                  (Z.to_string present_plan.finite_bound)
             && count.predicate_plan_scc_id = present_plan.scc_id
             && count.predicate_plan_stratum = present_plan.stratum
             && count.result_name = "Count"
             && count.result_type = Checked.Integer
          then Ok ()
          else error "CLOG-E2774" count.aggregate_span "threshold Count evidence changed"
      | Planner.Sum _ -> error "CLOG-E2774" count_goal.goal.span "threshold aggregate is not Count"
    in
    let* comparison =
      match comparison_goal.comparison_evidence with
      | Some evidence -> Ok evidence
      | None -> error "CLOG-E2775" comparison_goal.goal.span "threshold comparison evidence missing"
    in
    let* () =
      if comparison.comparison_span = comparison_goal.goal.span
         && comparison.operator = Syntax.Less_equal
         && integer_literal (Z.of_int 2) comparison.left
         && comparison.left.typ = Checked.Integer
         && variable "Count" comparison.right
         && comparison.right.typ = Checked.Integer
         && comparison.left_type = Checked.Integer
         && comparison.right_type = Checked.Integer
         && comparison_goal.binding_before = [ "Count" ]
         && comparison_goal.binding_after = [ "Count" ]
         && comparison_goal.goal.atom.predicate = "<comparison>"
      then Ok ()
      else error "CLOG-E2775" comparison.comparison_span "threshold comparison evidence changed"
    in
    let* () =
      match comparison_goal.goal.comparison, comparison_goal.goal.source.comparison with
      | Some checked, Some source
        when checked.source = source.node && checked.span = comparison.comparison_span
             && checked.left = comparison.left && checked.right = comparison.right
             && checked.operator = comparison.operator -> Ok ()
      | Some _, Some _ | Some _, None | None, _ ->
          error "CLOG-E2775" comparison_goal.goal.span "checked comparison source marker changed"
    in
    Ok (count_goal, comparison_goal, count, comparison)

let find_catalog_rows (catalog : Fact_catalog.t) name span =
  match List.find_opt (fun (p : Fact_catalog.predicate_catalog) -> p.predicate = name)
          catalog.predicates with
  | Some predicate ->
      if predicate.multiplicity = Checked.Set && predicate.source_occurrence_count = Z.of_int 3
         && predicate.admitted_count = Z.of_int 3
      then Ok predicate.admitted_rows
      else error "CLOG-E2773" span "authorized catalog cardinalities changed"
  | None -> error "CLOG-E2773" span "authorized catalog is missing"

let row_values_of_facts facts =
  let is_hex_digit = function
    | '0' .. '9' | 'a' .. 'f' | 'A' .. 'F' -> true
    | _ -> false
  in
  let decode_56 hex =
    if String.length hex <> 56 || not (String.for_all is_hex_digit hex) then None
    else
      try
        Some
          (Bytes.to_string
             (Bytes.init 28 (fun i ->
                  Char.chr (int_of_string ("0x" ^ String.sub hex (2 * i) 2)))))
      with _ -> None
  in
  List.map
    (fun (atom : Checked.atom) ->
      match atom.arguments with
      | [ term ] ->
          (match term.source with
           | Syntax.Atom atom ->
               [ Fact_catalog.Named { type_name = "payment_key_hash"; atom } ]
           | Syntax.String_literal hex -> (
               match decode_56 hex with
               | Some atom ->
                   [ Fact_catalog.Named { type_name = "payment_key_hash"; atom } ]
               | None -> [ Fact_catalog.String "<invalid>" ])
           | Syntax.Variable _ | Syntax.Integer_literal _ | Syntax.Compound _ ->
               [ Fact_catalog.String "<invalid>" ])
      | _ -> [ Fact_catalog.String "<invalid>" ])
    facts

let external_row_id index value =
  Printf.sprintf "external:tx_signatory:index=%s:value=%s"
    (Z.to_string index) (Fact_catalog.string_of_value value)

let validate_external (relation : Cardano_relations.external_relation)
    authorized ~bound span =
  let expected =
    match authorized with
    | first :: second :: _ ->
        [ (Z.zero, Cabol_kernel.Types.Pub_key_hash.of_string "unrelated");
          (Z.one, Cabol_kernel.Types.Pub_key_hash.of_string (Bytes.to_string second));
          (Z.of_int 2, Cabol_kernel.Types.Pub_key_hash.of_string (Bytes.to_string first)) ]
    | _ -> []
  in
  let expected_value opaque =
    Fact_catalog.Named
      { type_name = "payment_key_hash";
        atom = Cabol_kernel.Types.Pub_key_hash.to_string opaque }
  in
  let row_ok (row : Cardano_relations.external_row) (index, opaque) =
    row.id <> ""
    && row.id = external_row_id index (expected_value opaque)
    && row.value = expected_value opaque
    && row.origin.relation = Cardano_relations.Tx_signatory
    && row.origin.fixture_index = index
    && Cabol_kernel.Types.Pub_key_hash.equal row.origin.opaque_value opaque
  in
  match relation.rows, expected, relation.duplicates with
  | ([ first; second; third ],
     [ expected_first; (expected_second_index, second_opaque); expected_third ],
     [ duplicate ])
    when relation.kind = Cardano_relations.Tx_signatory
         && relation.finite_bound = bound
         && relation.source_occurrence_count = Z.of_int 4
         && relation.admitted_count = Z.of_int 3
         && expected_second_index = Z.one
         && row_ok first expected_first
         && row_ok second (expected_second_index, second_opaque)
         && row_ok third expected_third
         && duplicate.origin.relation = Cardano_relations.Tx_signatory
         && duplicate.origin.fixture_index = Z.of_int 3
         && Cabol_kernel.Types.Pub_key_hash.equal duplicate.origin.opaque_value second_opaque
         && duplicate.retained_row_id = second.id
         && duplicate.retained_row_id <> "" -> Ok ()
  | _ -> error "CLOG-E2776" span "external signatory admitted rows or deduplication changed"

let relation_named (reference : Reference_executor.t) name span =
  match List.find_opt (fun (r : Reference_executor.relation) -> r.declaration.name = name)
          reference.relations with
  | Some relation -> Ok relation
  | None -> error "CLOG-E2777" span ("reference relation `" ^ name ^ "` is missing")

let validate_reference (analysis : Cardano_relations.t)
    (reference : Reference_executor.t) (count_goal : Planner.scheduled_goal)
    (comparison_goal : Planner.scheduled_goal)
    (present_rule : Planner.rule_plan)
    (present_authorized_goal : Planner.scheduled_goal)
    (present_signatory_goal : Planner.scheduled_goal)
    (threshold_rule : Planner.rule_plan)
    authorized_facts authorized_fact_spans authorized_catalog_rows span =
  let* () =
    if reference.analysis = analysis.planner && reference.cardano_analysis = analysis
    then Ok ()
    else error "CLOG-E2777" span "reference analysis is not the retained planner/Cardano analysis"
  in
  let* authorized_relation = relation_named reference "authorized_signer" span in
  let* signatory_relation = relation_named reference "tx_signatory" span in
  let* present_relation = relation_named reference "present" span in
  let* threshold_relation = relation_named reference "threshold_met" span in
  let* () =
    if List.length authorized_relation.rows = 3
       && List.length authorized_facts = 3
       && List.length authorized_fact_spans = 3
       && List.length authorized_catalog_rows = 3
       && List.for_all2
            (fun (row : Reference_executor.row) (atom, fact_span, catalog_row) ->
              row.predicate = "authorized_signer"
              && row.id = catalog_row.Fact_catalog.id
              && row.values = catalog_row.values
              && row.values =
                 (match row_values_of_facts [ atom ] with
                  | [ values ] -> values
                  | [] | _ :: _ :: _ -> [])
              && row.discarded_derivations = []
              && (match row.proof with
                  | Reference_types.Source_fact { predicate; row_id; span } ->
                      predicate = "authorized_signer" && row_id = catalog_row.id
                      && span = fact_span && span = catalog_row.span
                  | Reference_types.External_signatory _ | Reference_types.External_typed _
                  | Reference_types.Negative_absence _ | Reference_types.Rule_application _ -> false))
            authorized_relation.rows
            (List.map2
               (fun atom fact_span_catalog ->
                 let fact_span, catalog_row = fact_span_catalog in
                 atom, fact_span, catalog_row)
               authorized_facts
               (List.combine authorized_fact_spans authorized_catalog_rows))
    then Ok ()
    else error "CLOG-E2777" span "authorized Source_fact proof association changed"
  in
  let* () =
    if List.length signatory_relation.rows = 3
       && List.for_all2
            (fun (row : Reference_executor.row)
                 (ext : Cardano_relations.external_row) ->
              row.predicate = "tx_signatory" && row.id = ext.id
              && row.values = [ ext.value ]
              && row.discarded_derivations = []
              && row.proof = Reference_types.External_signatory
                   { row_id = ext.id; fixture_index = ext.origin.fixture_index })
            signatory_relation.rows analysis.signatories.rows
    then Ok ()
    else error "CLOG-E2777" span "external signatory proof association changed"
  in
  let* present_rows =
    match present_relation.rows, authorized_relation.rows, signatory_relation.rows with
    | [ first; second ], [ authorized_first; authorized_second; _ ],
      [ _; signatory_second; signatory_first ]
      when first.values <> second.values
           && first.predicate = "present" && second.predicate = "present"
           && first.discarded_derivations = [] && second.discarded_derivations = []
           && first.values = authorized_second.values
           && second.values = authorized_first.values
           && first.proof <> second.proof ->
        let witness_shape index (scheduled : Planner.scheduled_goal)
            (witness : Reference_types.goal_witness) =
          witness.scheduled_index = index
          && witness.source_index = scheduled.source_index
          && witness.goal_span = scheduled.goal.span
          && Option.is_none witness.count_observation
          && Option.is_none witness.comparison_observation
        in
        let source_witness_ok scheduled (source_row : Reference_executor.row)
            (witness : Reference_types.goal_witness) =
          witness_shape 1 scheduled witness
          && witness.predicate = "authorized_signer"
          && witness.row_id = source_row.id
          && witness.proof = source_row.proof
        in
        let signatory_witness_ok scheduled (signatory_row : Reference_executor.row)
            (witness : Reference_types.goal_witness) =
          witness_shape 0 scheduled witness
          && witness.predicate = "tx_signatory"
          && witness.row_id = signatory_row.id
          && witness.proof = signatory_row.proof
        in
        let proof_ok (row : Reference_executor.row) source_row signatory_row =
          match row.proof with
          | Reference_types.Rule_application
              { predicate; rule_span; goals = [ signatory_witness; authorized_witness ] } ->
              predicate = "present" && rule_span = present_rule.span
               && signatory_witness_ok present_signatory_goal signatory_row signatory_witness
              && source_witness_ok present_authorized_goal source_row authorized_witness
          | Reference_types.Source_fact _ | Reference_types.External_signatory _
          | Reference_types.External_typed _ | Reference_types.Negative_absence _
          | Reference_types.Rule_application _ -> false
        in
        if proof_ok first authorized_second signatory_second
           && proof_ok second authorized_first signatory_first
        then Ok [ first; second ]
        else error "CLOG-E2777" present_rule.span "present proof association changed"
    | _ -> error "CLOG-E2777" span "present Set relation did not derive exactly two rows"
  in
  let* count_observation =
    match reference.aggregate_checks with
    | [ observation ] -> Ok observation
    | _ -> error "CLOG-E2774" span "reference Count observation is not unique"
  in
  let* () =
    let count_bound =
      match count_goal.aggregate_evidence with
      | Some (evidence : Planner.aggregate_evidence) -> evidence.finite_bound
      | None -> Z.zero
    in
    if count_observation.operation = Planner.Count
       && count_observation.relation = "present"
       && count_observation.key = []
       && count_observation.result_name = "Count"
       && count_observation.count = Z.of_int 2
       && count_observation.result = Z.of_int 2
       && count_observation.match_count = Z.of_int 2
       && count_observation.finite_bound = count_bound
       && count_observation.multiplicity = Checked.Set
       && count_observation.aggregate_source_index = count_goal.source_index
       && count_observation.aggregate_span = count_goal.goal.span
       && count_observation.yielded_solutions = Z.one
       && count_observation.passed
       && count_observation.matched =
          List.map
            (fun (row : Reference_executor.row) ->
              { Reference_types.matched_row_id = row.id; matched_proof = row.proof })
            present_rows
    then Ok ()
    else error "CLOG-E2774" count_goal.goal.span "reference Count observation changed"
  in
  let* comparison_observation =
    match reference.comparison_checks with
    | [ observation ] -> Ok observation
    | _ -> error "CLOG-E2775" span "reference threshold comparison is not unique"
  in
  let* () =
    if Z.equal comparison_observation.left Z.(of_int 2)
       && Z.equal comparison_observation.right Z.(of_int 2)
       && comparison_observation.operator = Syntax.Less_equal
       && comparison_observation.goal_span = comparison_goal.goal.span
       && comparison_observation.comparison_span = comparison_goal.goal.span
       && comparison_observation.source_index = comparison_goal.source_index
       && comparison_observation.passed
    then Ok ()
    else error "CLOG-E2775" comparison_goal.goal.span "reference comparison observation changed"
  in
  let* threshold_row =
    match threshold_relation.rows with
    | [ row ] when row.values = [ Fact_catalog.Integer (Z.of_int 2) ] -> Ok row
    | _ -> error "CLOG-E2777" span "threshold reference result changed"
  in
  let* () =
    let count_row_id =
      Printf.sprintf "count:%s:key=%s:count=%s" count_observation.relation
        (Fact_catalog.string_of_tuple count_observation.key)
        (Z.to_string count_observation.count)
    in
    let comparison_row_id =
      Printf.sprintf "comparison:%s:left=%s:right=%s:source=%d"
        (Syntax.string_of_comparison_operator comparison_observation.operator)
        (Z.to_string comparison_observation.left)
        (Z.to_string comparison_observation.right)
        comparison_observation.source_index
    in
    let count_witness =
      { Reference_types.scheduled_index = 0;
        source_index = count_goal.source_index;
        goal_span = count_goal.goal.span;
        predicate = "present";
        row_id = count_row_id;
        proof = Reference_types.Rule_application
          { predicate = "present"; rule_span = count_observation.aggregate_span; goals = [] };
        count_observation = Some count_observation;
        comparison_observation = None }
    in
    let comparison_witness =
      { Reference_types.scheduled_index = 1;
        source_index = comparison_goal.source_index;
        goal_span = comparison_goal.goal.span;
        predicate = "<comparison>";
        row_id = comparison_row_id;
        proof = Reference_types.Rule_application
          { predicate = "<comparison>";
            rule_span = comparison_observation.comparison_span; goals = [] };
        count_observation = None;
        comparison_observation = Some comparison_observation }
    in
    match threshold_row.proof with
    | Reference_types.Rule_application
        { predicate; rule_span; goals } ->
        (match goals with
         | [ actual_count; actual_comparison ] ->
             if threshold_row.predicate = "threshold_met"
                && threshold_row.id <> ""
                && threshold_row.discarded_derivations = []
                && predicate = "threshold_met" && rule_span = threshold_rule.span
                && actual_count = count_witness && actual_comparison = comparison_witness
             then Ok ()
             else error "CLOG-E2777" rule_span "threshold Rule_application proof changed"
         | _ -> error "CLOG-E2777" rule_span "threshold proof witness count changed")
    | Reference_types.Source_fact _ | Reference_types.External_signatory _
    | Reference_types.External_typed _ | Reference_types.Negative_absence _ ->
        error "CLOG-E2777" span "threshold result lacks its Rule_application proof"
  in
  let threshold_proof = threshold_row.proof in
  Ok (present_rows, count_observation, comparison_observation, threshold_row, threshold_proof,
      List.map (fun (row : Reference_executor.row) -> row.proof) authorized_relation.rows)

let build_internal () =
  let span = anchor () in
  let* syntax =
    match Syntax.parse ~filename:canonical_filename canonical_source with
    | Ok syntax when Syntax.pretty syntax = canonical_source -> Ok syntax
    | Ok _ -> error "CLOG-E2769" span "canonical parse/pretty round trip changed"
    | Error e -> error "CLOG-E2769" e.span e.message
  in
  let* reparsed =
    match Syntax.parse ~filename:canonical_filename (Syntax.pretty syntax) with
    | Ok program -> Ok program
    | Error e -> error "CLOG-E2769" e.span e.message
  in
  let* () =
    if Syntax.pretty reparsed = canonical_source then Ok ()
    else error "CLOG-E2769" span "canonical reparse stability changed"
  in
  let* checked =
    match Checked.check_declarative_program syntax with
    | Ok checked -> Ok checked
    | Error e -> error "CLOG-E2770" e.span e.message
  in
  let* tx_signatory = declaration checked ~name:"tx_signatory"
      ~typ:(Checked.Named "payment_key_hash") ~mode:Checked.Out
      ~determinism:Checked.Nondet span in
  let* authorized_signer = declaration checked ~name:"authorized_signer"
      ~typ:(Checked.Named "payment_key_hash") ~mode:Checked.In
      ~determinism:Checked.Semidet span in
  let* present = declaration checked ~name:"present"
      ~typ:(Checked.Named "payment_key_hash") ~mode:Checked.Out
      ~determinism:Checked.Nondet span in
  let* threshold_met = declaration checked ~name:"threshold_met"
      ~typ:Checked.Integer ~mode:Checked.Out ~determinism:Checked.Semidet span in
  let* authorized_facts = extract_facts checked authorized_signer in
  let authorized_fact_spans = fact_spans checked authorized_signer in
  let* authorized_bytes = authorized_bytes authorized_facts span in
  let bounds = default_bounds in
  let witness =
    match authorized_bytes with
    | first :: second :: _ ->
        [ Cabol_kernel.Types.Pub_key_hash.of_string "unrelated";
          Cabol_kernel.Types.Pub_key_hash.of_string (Bytes.to_string second);
          Cabol_kernel.Types.Pub_key_hash.of_string (Bytes.to_string first);
          Cabol_kernel.Types.Pub_key_hash.of_string (Bytes.to_string second) ]
    | _ -> []
  in
  let* analysis =
    match Cardano_relations.analyze_source ~filename:canonical_filename
      ~bounds:(bounds_list bounds) ~signatories:witness canonical_source with
    | Ok analysis -> Ok analysis
    | Error e -> convert_cardano e
  in
  let* () =
    if analysis.checked_program = checked then Ok ()
    else error "CLOG-E2771" span "Cardano analysis did not retain Checked authority"
  in
  let* catalog_rows = find_catalog_rows analysis.planner.catalog "authorized_signer" span in
  let* () =
    if List.map (fun (row : Fact_catalog.admitted_row) -> row.predicate) catalog_rows
       = [ "authorized_signer"; "authorized_signer"; "authorized_signer" ]
       && List.for_all (fun (row : Fact_catalog.admitted_row) -> row.id <> "") catalog_rows
       && List.map (fun (row : Fact_catalog.admitted_row) -> row.values) catalog_rows
       = row_values_of_facts authorized_facts
       && List.map (fun (row : Fact_catalog.admitted_row) -> row.span) catalog_rows
          = authorized_fact_spans
    then Ok ()
    else error "CLOG-E2773" span "authorized catalog rows are not source facts"
  in
  let* () =
    validate_external analysis.signatories authorized_bytes
      ~bound:bounds.tx_signatory span
  in
  let* reference =
    match Reference_executor.execute analysis with
    | Ok reference -> Ok reference
    | Error e -> convert_reference e
  in
  let* _ = validate_predicate analysis tx_signatory ~name:"tx_signatory"
      ~bound:bounds.tx_signatory ~source_count:Z.zero ~admitted:Z.zero ~scc_id:3 ~stratum:0 in
  let* _ =
    validate_predicate analysis authorized_signer ~name:"authorized_signer"
      ~bound:bounds.authorized_signer ~source_count:(Z.of_int 3) ~admitted:(Z.of_int 3)
      ~scc_id:0 ~stratum:0
  in
  let* present_plan = validate_predicate analysis present ~name:"present"
      ~bound:bounds.present ~source_count:Z.zero ~admitted:Z.zero ~scc_id:1 ~stratum:0 in
  let* _ = validate_predicate analysis threshold_met ~name:"threshold_met"
      ~bound:bounds.threshold_met ~source_count:Z.zero ~admitted:Z.zero ~scc_id:2 ~stratum:0 in
  let* present_rule = rule_for analysis "present" span in
  let* threshold_rule = rule_for analysis "threshold_met" span in
  let* present_authorized_goal, present_signatory_goal =
    validate_present_rule present_rule authorized_signer tx_signatory present span in
  let* threshold_count_goal, threshold_comparison_goal, threshold_count, threshold_comparison =
    validate_threshold_rule threshold_rule present present_plan threshold_met span in
  let* () =
    if integer_literal (Z.of_int 2) threshold_comparison.left
    then Ok () else error "CLOG-E2775" threshold_comparison.left.span "threshold literal changed"
  in
  let* threshold =
    match threshold_comparison.left.source with
    | Syntax.Integer_literal value when Z.sign value > 0
                                      && Z.compare value (Z.of_int 3) <= 0 -> Ok value
    | Syntax.Atom _ | Syntax.Variable _ | Syntax.String_literal _ | Syntax.Compound _
    | Syntax.Integer_literal _ ->
        error "CLOG-E2775" threshold_comparison.left.span
          "threshold is not a positive admitted checked Integer literal"
  in
  let* present_rows, count_observation, comparison_observation, threshold_row, threshold_proof,
      authorized_source_proofs =
    validate_reference analysis reference threshold_count_goal
      threshold_comparison_goal present_rule present_authorized_goal present_signatory_goal
      threshold_rule authorized_facts authorized_fact_spans catalog_rows span
  in
  let spans =
    { finish = threshold_rule.span; present_rule = present_rule.span;
      authorized_goal = present_authorized_goal.goal.span;
      signatory_goal = present_signatory_goal.goal.span;
      threshold_count = threshold_count.aggregate_span;
      threshold_comparison = threshold_comparison.comparison_span;
      overflow = present_signatory_goal.goal.span }
  in
  Ok { filename = canonical_filename; source = canonical_source; bounds;
       checked_program = checked; authorized_facts; authorized_fact_spans;
       authorized_catalog_rows = catalog_rows;
       authorized_source_proofs; analysis; reference; tx_signatory; authorized_signer; present;
       threshold_met; present_rule; threshold_rule; present_authorized_goal;
       present_signatory_goal; threshold_count_goal; threshold_comparison_goal; threshold_count;
       threshold_comparison; external_signatories = analysis.signatories; present_rows;
       count_observation; comparison_observation; threshold_row; threshold_proof;
       authorized_bytes; threshold; max_signatories = bounds.tx_signatory; spans }

let build () = build_internal ()

let validate_and_rebuild candidate =
  let* expected = build_internal () in
  if candidate = expected then Ok expected
  else error "CLOG-E2778" expected.spans.finish
      "candidate C7 plan does not equal the freshly rebuilt canonical plan"

let validate candidate =
  match validate_and_rebuild candidate with Ok _ -> Ok () | Error e -> Error e

let validate_candidate = validate

let limitations =
  "typed finite CardaLog relations; native checked Count/comparison authority; " ^
  "live teaching ScriptContext signatories; bounded N <= 8 and M <= 8; one " ^
  "canonical residual specialization; no general aggregate lowering, no full " ^
  "ledger decoder, no unbounded resolution; reference fixtures are evidence, " ^
  "not policy verdicts."

let explain plan =
  String.concat "\n"
    [ "CardaLog C7 FC03 live native residual";
      "source: " ^ plan.filename;
      "authorized keys: " ^ string_of_int (List.length plan.authorized_bytes);
      "checked threshold: " ^ Z.to_string plan.threshold;
      "reference present rows: " ^ string_of_int (List.length plan.present_rows);
      limitations;
      "policy decision is made by live signatories in ScriptContext Data." ]
