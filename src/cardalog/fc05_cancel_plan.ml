(** C4j — one canonical typed fact/rule plan for live FC05 cancel. *)

(* L51: shared skeleton, repinned so the record stays structurally
   identical for every consumer. *)
type error = Fc_live_common.error = {
  code : string;
  span : Syntax.span;
  message : string;
}

type bounds = {
  tx_signatory : Z.t;
  custodian : Z.t;
  fc05_cancel : Z.t;
}

type spans = {
  rule : Syntax.span;
  head : Syntax.span;
  fact : Syntax.span;
  signer_goal : Syntax.span;
}

type t = {
  filename : string;
  source : string;
  bounds : bounds;
  checked_program : Checked.program;
  analysis : Cardano_relations.t;
  reference : Reference_executor.t;
  tx_signatory : Checked.declaration;
  custodian : Checked.declaration;
  fc05_cancel : Checked.declaration;
  custodian_fact : Checked.atom;
  source_goals : Checked.goal list;
  rule_plan : Planner.rule_plan;
  signer_goal : Planner.scheduled_goal;
  custodian_goal : Planner.scheduled_goal;
  final_row : Reference_executor.row;
  final_proof : Reference_types.proof;
  custodian_authority : string;
  spans : spans;
}

type candidate = t

let canonical_filename = "fc05_cancel_live.clog"

(* FAM-2 (lane 91): the canonical custodian is a validated 28-byte key
   (printable short name padded with '_'), spelled as 56-hex in the
   source. *)
let custodian_key = "cust" ^ String.make 24 '_'

let hex_of_bytes bytes =
  let buffer = Buffer.create (String.length bytes * 2) in
  String.iter
    (fun c -> Buffer.add_string buffer (Printf.sprintf "%02x" (Char.code c)))
    bytes;
  Buffer.contents buffer

let custodian_hex = hex_of_bytes custodian_key

let canonical_source =
  String.concat "\n"
    [ "pred tx_signatory(payment_key_hash::out) is nondet.";
      "pred custodian(payment_key_hash::in) is semidet.";
      "pred fc05_cancel(payment_key_hash::out) is semidet.";
      "custodian(\"" ^ custodian_hex ^ "\").";
      "fc05_cancel(Pkh) :- custodian(Pkh), tx_signatory(Pkh)." ]

let default_bounds =
  { tx_signatory = Z.of_int 8; custodian = Z.one; fc05_cancel = Z.one }

let ( let* ) result f = match result with Ok value -> f value | Error _ as e -> e

let format_error = Fc_live_common.format_error
let string_of_error = Fc_live_common.string_of_error

let error = Fc_live_common.error

let fallback_span () =
  { Syntax.start_pos = { filename = canonical_filename; line = 1; column = 1 };
    end_pos = { filename = canonical_filename; line = 1; column = 1 } }

let checked_type = function
  | `Named name -> Checked.Named name

let checked_mode = function `In -> Checked.In | `Out -> Checked.Out

let exact_declaration (declaration : Checked.declaration) ~name ~mode ~determinism =
  match declaration.arguments with
  | [ argument ] ->
      String.equal declaration.name name
      && String.equal declaration.source.name.node name
      && argument.typ = checked_type (`Named "payment_key_hash")
      && argument.mode = checked_mode mode
      && declaration.determinism = determinism
      && declaration.multiplicity = Checked.Set
  | _ -> false

(* FAM-2 (lane 91): the canonical key fact is a 56-hex literal, not an
   atom; canonical-ness pins the exact [custodian_hex] spelling. *)
let term_key term hex typ =
  term.Checked.typ = Checked.Named typ
  && term.source = Syntax.String_literal hex

let term_variable term name typ =
  term.Checked.typ = Checked.Named typ
  && term.source = Syntax.Variable name

let atom_one atom predicate term =
  String.equal atom.Checked.predicate predicate
  && atom.source.predicate.node = predicate
  && atom.arguments = [ term ]

let ordinary_goal (goal : Checked.goal) predicate term =
  not goal.negated && goal.aggregate = None && goal.comparison = None
  && atom_one goal.atom predicate term

let ordinary_variable_goal (goal : Checked.goal) predicate name =
  match goal.atom.arguments with
  | [ term ] -> ordinary_goal goal predicate term
                && term_variable term name "payment_key_hash"
  | _ -> false

let declaration_shape program span =
  match program with
  | [ { Checked.form = Checked.Predicate tx; _ };
      { Checked.form = Checked.Predicate custodian; _ };
      { Checked.form = Checked.Predicate cancel; _ };
      { Checked.form = Checked.Fact fact; span = fact_span; source = _ };
      { Checked.form = Checked.Rule rule; _ } ] ->
      if not (exact_declaration tx ~name:"tx_signatory" ~mode:`Out
                ~determinism:Checked.Nondet)
         || not (exact_declaration custodian ~name:"custodian" ~mode:`In
                   ~determinism:Checked.Semidet)
         || not (exact_declaration cancel ~name:"fc05_cancel" ~mode:`Out
                   ~determinism:Checked.Semidet)
      then error "CLOG-E2741" span "canonical declaration shape changed"
      else
        (match fact.arguments with
         | [ term ] when atom_one fact "custodian" term
                         && term_key term custodian_hex "payment_key_hash" ->
             (match rule.head.arguments, rule.body with
              | [ head_term ], [ first; second ]
                when atom_one rule.head "fc05_cancel" head_term
                     && term_variable head_term "Pkh" "payment_key_hash"
                     && ordinary_variable_goal first "custodian" "Pkh"
                     && ordinary_variable_goal second "tx_signatory" "Pkh" ->
                  Ok (tx, custodian, cancel, fact, fact_span, rule)
              | _ -> error "CLOG-E2743" rule.span "canonical cancel rule changed")
         | _ -> error "CLOG-E2743" fact.span "canonical custodian fact changed")
  | _ -> error "CLOG-E2740" span "canonical program has extra or missing statements"

let find_predicate (analysis : Cardano_relations.t) name span =
  match
    List.find_opt
      (fun (predicate : Planner.predicate_plan) -> predicate.name = name)
      analysis.planner.predicates
  with
  | Some predicate -> Ok predicate
  | None -> error "CLOG-E2742" span ("missing predicate plan `" ^ name ^ "`")

let check_predicate (predicate : Planner.predicate_plan) ~name ~determinism
    ~bound ~source_count ~admitted ~declaration_span span =
  if predicate.name <> name || predicate.determinism <> determinism
     || not (Z.equal predicate.finite_bound bound)
     || not (Z.equal predicate.source_occurrence_count source_count)
     || not (Z.equal predicate.admitted_count admitted)
     || predicate.declaration_span <> declaration_span
     || predicate.multiplicity <> Checked.Set
     || predicate.recursion <> Planner.Acyclic
  then error "CLOG-E2742" span ("predicate plan `" ^ name ^ "` changed")
  else Ok predicate

let source_fact_row (reference : Reference_executor.t) span =
  match
    List.find_opt
      (fun (relation : Reference_executor.relation) ->
        relation.declaration.name = "custodian")
      reference.relations
  with
  | None -> error "CLOG-E2746" span "custodian reference relation is missing"
  | Some relation ->
      (match relation.rows with
       | [ row ] ->
           let values_ok =
             row.values =
               [ Fact_catalog.Named
                   { type_name = "payment_key_hash"; atom = custodian_key } ]
           in
           let provenance_ok =
             row.predicate = "custodian"
             &&
             match row.proof with
             | Reference_types.Source_fact { predicate; row_id; span = actual_span } ->
                 predicate = "custodian" && row_id = row.id && actual_span = span
             | _ -> false
           in
           if values_ok && provenance_ok
           then Ok row
           else error "CLOG-E2746" span "custodian source row provenance or value changed"
       | _ -> error "CLOG-E2746" span "custodian must have exactly one source row")

let checked_custodian_atom (fact : Checked.atom) span =
  match fact.arguments with
  | [ term ] ->
      (match term.source, term.typ with
       (* FAM-2 (lane 91): the canonical custodian is a validated 56-hex
          key literal decoding to the 28 key bytes. *)
       | Syntax.String_literal hex, Checked.Named "payment_key_hash" -> (
           match Checked.decode_payment_key_hash_literal hex with
           | Ok atom -> Ok atom
           | Error msg -> error "CLOG-E2743" term.span msg)
       | _ -> error "CLOG-E2743" span "canonical custodian fact key changed")
  | _ -> error "CLOG-E2743" span "canonical custodian fact arity changed"

let signer_row (analysis : Cardano_relations.t) span =
  match analysis.signatories.rows with
  | [ _; row ] when row.origin.fixture_index = Z.one
                    && row.value = Fact_catalog.Named
                         { type_name = "payment_key_hash"; atom = custodian_key } ->
      Ok row
  | _ -> error "CLOG-E2745" span "fixture signer row cust at index 1 is missing"

let goal_shape (rule_plan : Planner.rule_plan) (checked_rule : Checked.rule) _span =
  match rule_plan.goals, checked_rule.body with
  | [ signer; custodian ], [ source_custodian; source_signer ] ->
      let signer_ok =
        signer.source_index = 1
        && signer.binding_before = []
        && signer.binding_after = [ "Pkh" ]
        && signer.goal.span = source_signer.span
        && ordinary_variable_goal signer.goal "tx_signatory" "Pkh"
      in
      let custodian_ok =
        custodian.source_index = 0
        && custodian.binding_before = [ "Pkh" ]
        && custodian.binding_after = [ "Pkh" ]
        && custodian.goal.span = source_custodian.span
        && ordinary_variable_goal custodian.goal "custodian" "Pkh"
      in
      if signer_ok && custodian_ok then Ok (signer, custodian)
      else error "CLOG-E2744" rule_plan.span "cancel schedule or bindings changed"
  | _ -> error "CLOG-E2744" rule_plan.span "cancel schedule must contain two goals"

let proof_shape ~rule_span ~fact_span (signer_goal : Planner.scheduled_goal)
    (custodian_goal : Planner.scheduled_goal)
    (_analysis : Cardano_relations.t) (fact_row : Reference_executor.row)
    (signer_row : Cardano_relations.external_row)
    (row : Reference_executor.row) span =
  let signer_id = signer_row.Cardano_relations.id in
  let fact_id = fact_row.Reference_executor.id in
  let expected_signer =
    { Reference_types.scheduled_index = 0; source_index = 1;
      goal_span = signer_goal.goal.span; predicate = "tx_signatory";
      row_id = signer_id; proof = Reference_types.External_signatory
        { row_id = signer_id; fixture_index = Z.one };
      count_observation = None; comparison_observation = None;
      arithmetic_observation = None }
  in
  let expected_fact =
    { Reference_types.scheduled_index = 1; source_index = 0;
      goal_span = custodian_goal.goal.span; predicate = "custodian";
      row_id = fact_id; proof = Reference_types.Source_fact
        { predicate = "custodian"; row_id = fact_id; span = fact_span };
      count_observation = None; comparison_observation = None;
      arithmetic_observation = None }
  in
  match row.proof with
  | Reference_types.Rule_application { predicate; rule_span = actual; goals } ->
      if predicate = "fc05_cancel" && actual = rule_span
         && goals = [ expected_signer; expected_fact ]
      then Ok (row.proof, goals)
      else
        error "CLOG-E2746" span
          (Printf.sprintf "final cancel proof changed: predicate=%s rule=%s goals=%d"
             predicate (Syntax.string_of_span actual) (List.length goals))
  | _ -> error "CLOG-E2746" span "final cancel row lacks rule proof"

let final_row (reference : Reference_executor.t) span =
  match
    List.find_opt
      (fun (relation : Reference_executor.relation) ->
        relation.declaration.name = "fc05_cancel")
      reference.relations
  with
  | Some { rows = [ row ]; _ }
    when row.values =
           [ Fact_catalog.Named { type_name = "payment_key_hash"; atom = custodian_key } ] ->
      Ok row
  | _ -> error "CLOG-E2746" span "final cancel relation is not exactly cust"

let calls_are_valid (reference : Reference_executor.t) span =
  let has predicate =
    List.exists
      (fun (check : Reference_executor.call_check) -> check.predicate = predicate)
      reference.call_checks
  in
  if has "tx_signatory" && has "custodian"
     && List.for_all (fun (check : Reference_executor.call_check) -> check.passed)
          reference.call_checks
  then Ok ()
  else error "CLOG-E2746" span "observed-call determinism evidence changed"

let build () =
  let fallback = fallback_span () in
  let* syntax_program =
    match Syntax.parse ~filename:canonical_filename canonical_source with
    | Ok program -> Ok program
    | Error parse_error ->
        error "CLOG-E2740" parse_error.span parse_error.message
  in
  let* () =
    if Syntax.pretty syntax_program = canonical_source then Ok ()
    else error "CLOG-E2740" fallback "canonical source does not pretty-print exactly"
  in
  let* checked_program =
    match Checked.check_declarative_program syntax_program with
    | Ok program -> Ok program
    | Error checked_error ->
        error "CLOG-E2741" checked_error.span checked_error.message
  in
  let* tx_signatory, custodian, fc05_cancel, fact, fact_span, checked_rule =
    declaration_shape checked_program fallback
  in
  let* custodian_authority = checked_custodian_atom fact fact_span in
  let bounds =
    [ { Planner.predicate = "tx_signatory"; maximum = default_bounds.tx_signatory };
      { predicate = "custodian"; maximum = default_bounds.custodian };
      { predicate = "fc05_cancel"; maximum = default_bounds.fc05_cancel } ]
  in
  let other = Cabol_kernel.Types.Pub_key_hash.of_string "other" in
  let cust = Cabol_kernel.Types.Pub_key_hash.of_string custodian_key in
  let* analysis =
    match
      Cardano_relations.analyze_source ~filename:canonical_filename ~bounds
        ~signatories:[ other; cust ] canonical_source
    with
    | Ok analysis -> Ok analysis
    | Error relation_error ->
        error "CLOG-E2742" relation_error.span relation_error.message
  in
  let* () =
    if analysis.checked_program = checked_program then Ok ()
    else error "CLOG-E2742" fallback "analysis did not retain the checked program"
  in
  let* tx_plan =
    find_predicate analysis "tx_signatory" tx_signatory.span
    |> fun result ->
    let* p = result in
    check_predicate p ~name:"tx_signatory" ~determinism:Checked.Nondet
      ~bound:(Z.of_int 8) ~source_count:Z.zero ~admitted:Z.zero
      ~declaration_span:tx_signatory.span tx_signatory.span
  in
  let* cust_plan =
    find_predicate analysis "custodian" custodian.span
    |> fun result ->
    let* p = result in
    check_predicate p ~name:"custodian" ~determinism:Checked.Semidet
      ~bound:Z.one ~source_count:Z.one ~admitted:Z.one
      ~declaration_span:custodian.span custodian.span
  in
  let* cancel_plan =
    find_predicate analysis "fc05_cancel" fc05_cancel.span
    |> fun result ->
    let* p = result in
    check_predicate p ~name:"fc05_cancel" ~determinism:Checked.Semidet
      ~bound:Z.one ~source_count:Z.zero ~admitted:Z.zero
      ~declaration_span:fc05_cancel.span fc05_cancel.span
  in
  let _ = tx_plan, cust_plan, cancel_plan in
  let* rule_plan =
    match analysis.planner.rules with
    | [ rule_plan ] when rule_plan.head = checked_rule.head
                         && rule_plan.span = checked_rule.span -> Ok rule_plan
    | _ -> error "CLOG-E2744" checked_rule.span "canonical rule plan is missing"
  in
  let* signer_goal, custodian_goal = goal_shape rule_plan checked_rule checked_rule.span in
  let* reference =
    match Reference_executor.execute analysis with
    | Ok reference -> Ok reference
    | Error reference_error ->
        error "CLOG-E2746" reference_error.span reference_error.message
  in
  let* source_row = source_fact_row reference fact_span in
  let* signer = signer_row analysis signer_goal.goal.span in
  let* final_row = final_row reference checked_rule.span in
  let* final_proof, _witnesses =
    proof_shape ~rule_span:checked_rule.span ~fact_span signer_goal
      custodian_goal analysis source_row signer final_row checked_rule.span
  in
  let* () = calls_are_valid reference checked_rule.span in
  Ok
    { filename = canonical_filename; source = canonical_source; bounds = default_bounds;
      checked_program; analysis; reference; tx_signatory; custodian; fc05_cancel;
      custodian_fact = fact; source_goals = checked_rule.body; rule_plan;
      signer_goal; custodian_goal; final_row; final_proof;
      custodian_authority;
      spans = { rule = checked_rule.span; head = checked_rule.head.span;
                fact = fact_span; signer_goal = signer_goal.goal.span } }

let validate_and_rebuild candidate =
  let* rebuilt = build () in
  if candidate = rebuilt then Ok rebuilt
  else
    error "CLOG-E2748" rebuilt.spans.rule
      "candidate is not the freshly rebuilt canonical C4j plan"

let validate_candidate candidate =
  match validate_and_rebuild candidate with Ok _ -> Ok () | Error _ as error -> error

let validate = validate_candidate
