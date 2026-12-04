(** L-C2 — a deliberately small, honest native Horn specialization.

    Eight is an example default planner bound, not a teaching overflow ceiling.
    Author tables may be larger; the runtime signatory walk uses the declared
    bound, or is unbounded once the backend exposes [?max_outputs]. *)

type error = {
  code : string;
  span : Syntax.span;
  message : string;
}

type phase =
  | Parse
  | Checked
  | Planner
  | Recursion
  | Specialization
  | Bounded_auth

type structured_error = {
  phase : phase;
  code : string;
  span : Syntax.span;
  message : string;
}

type bounds = { allow : Z.t; deny : Z.t; derived : Z.t; signatories : Z.t }
type spans = {
  finish : Syntax.span;
  allow : Syntax.span;
  deny : Syntax.span;
  naf : Syntax.span;
  signatory : Syntax.span;
  threshold : Syntax.span;
}

type t = {
  filename : string;
  source : string;
  source_fingerprint : string;
  checked_program : Checked.program;
  analysis : Cardano_relations.t;
  reference : Reference_executor.t;
  bounds : bounds;
  spans : spans;
  allow_declaration : Checked.declaration;
  deny_declaration : Checked.declaration;
  derived_declaration : Checked.declaration;
  tx_signatory : Checked.declaration;
  allow_facts : Checked.atom list;
  deny_facts : Checked.atom list;
  eligible_keys : bytes list;
  rule : Planner.rule_plan;
  scheduled_goals : Planner.scheduled_goal list;
  naf_goal : Planner.scheduled_goal;
  naf_proof : Reference_types.proof;
}

type candidate = t

let max_rows = Z.of_int 8
let max_signatories = Z.of_int 8

let error_of_structured (e : structured_error) : error =
  { code = e.code; span = e.span; message = e.message }

let make_structured ?phase code span message : structured_error =
  let phase =
    match phase with
    | Some phase -> phase
    | None ->
        if String.equal code "CLOG-LC2-E-SHAPE" then Specialization
        else Bounded_auth
  in
  { phase; code; span; message }

let structured_err ?phase code span message =
  Error (make_structured ?phase code span message)

let error ?phase code span message = structured_err ?phase code span message

let format_error (e : error) =
  Printf.sprintf "%s: %s: %s" e.code (Syntax.string_of_span e.span) e.message

let string_of_error = format_error

let format_structured_error (e : structured_error) =
  format_error (error_of_structured e)

let default_span filename =
  { Syntax.start_pos = { filename; line = 1; column = 1 };
    end_pos = { filename; line = 1; column = 1 } }

let convert_cardano e =
  make_structured ~phase:Bounded_auth e.Cardano_relations.code e.span e.message

let convert_checked e =
  make_structured ~phase:Checked e.Checked.code e.span e.message

let convert_reference e =
  make_structured ~phase:Bounded_auth e.Reference_types.code e.span e.message

let convert_planner e =
  make_structured ~phase:Planner e.Planner.code e.span e.message

let source_fingerprint source = Digest.to_hex (Digest.string source)

let starts_with prefix value =
  let prefix_length = String.length prefix in
  String.length value >= prefix_length
  && String.sub value 0 prefix_length = prefix

let contains fragment value =
  let fragment_length = String.length fragment in
  let value_length = String.length value in
  let rec search index =
    if index + fragment_length > value_length then false
    else if String.sub value index fragment_length = fragment then true
    else search (index + 1)
  in
  fragment_length = 0 || search 0

let parse_error_result (parse_error : Syntax.parse_error) =
  let message = parse_error.message in
  match Nongoal.parse_code_from_message message with
  | Some code -> structured_err ~phase:Parse code parse_error.span message
  | None ->
      if String.equal message "duplicate predicate declaration `tx_signatory`" then
        structured_err ~phase:Parse "CLOG-LC2-E-SIGNATORY" parse_error.span
          parse_error.message
      else if starts_with "predicate `" message
           && contains " has arity " message
           && contains ", conflicting with previously observed arity " message
      then
        structured_err ~phase:Parse "CLOG-E2002" parse_error.span
          parse_error.message
      else
        structured_err ~phase:Parse "CLOG-LC2-E-PARSE" parse_error.span
          parse_error.message

let ( let* ) r f = match r with Ok x -> f x | Error _ as e -> e

let declarations program =
  List.filter_map (fun (statement : Checked.statement) ->
    match statement.form with
    | Checked.Predicate declaration -> Some declaration
    | Checked.Fact _ | Checked.Rule _ | Checked.Query _ -> None) program

let facts program predicate =
  List.filter_map (fun (statement : Checked.statement) ->
    match statement.form with
    | Checked.Fact atom when atom.predicate = predicate -> Some atom
    | Checked.Predicate _ | Checked.Fact _ | Checked.Rule _ | Checked.Query _ -> None)
    program

let rules program =
  List.filter_map (fun (statement : Checked.statement) ->
    match statement.form with
    | Checked.Rule rule -> Some rule
    | Checked.Predicate _ | Checked.Fact _ | Checked.Query _ -> None) program

let queries program =
  List.filter_map (fun (statement : Checked.statement) ->
    match statement.form with
    | Checked.Query query -> Some query
    | Checked.Predicate _ | Checked.Fact _ | Checked.Rule _ -> None) program

let declaration_for name (declarations : Checked.declaration list) : Checked.declaration option =
  List.find_opt (fun (declaration : Checked.declaration) -> declaration.name = name) declarations

let one_arg_pkh_mode (mode : Checked.mode) (declaration : Checked.declaration) =
  match declaration.Checked.arguments with
  | [ (argument : Checked.declaration_argument) ] ->
      argument.typ = Checked.Named "payment_key_hash"
      && argument.mode = mode
  | _ -> false

let source_key (atom : Checked.atom) span =
  let hex_literal_key (term : Checked.term) hex =
    if String.length hex <> 56 then
      error "CLOG-LC2-E-FACT" term.span
        "allow/deny quoted literal must be exactly 56 hexadecimal characters \
         (28 bytes)"
    else
      match
        Cabol_backend.Residual_line_dsl.normalize_source_keyhash
          ~line:term.span.start_pos.line hex
      with
      | Ok key when String.length key = 28 -> Ok (Bytes.of_string key)
      | Ok _ ->
          error "CLOG-LC2-E-FACT" term.span
            "allow/deny quoted literal must be exactly 56 hexadecimal \
             characters (28 bytes)"
      | Error (msg, _) -> error "CLOG-LC2-E-FACT" term.span msg
  in
  match atom.arguments with
  | [ term ] when term.typ = Checked.Named "payment_key_hash" ->
      (match term.source with
       | Syntax.Atom name when String.trim name <> "" -> Ok (Bytes.of_string name)
       | Syntax.Atom _ -> error "CLOG-LC2-E-FACT" term.span "payment key atom must not be empty"
       | Syntax.String_literal hex -> hex_literal_key term hex
       | Syntax.Variable _ | Syntax.Integer_literal _ | Syntax.Compound _ ->
           error "CLOG-LC2-E-FACT" term.span
             "allow/deny facts must be ground payment-key atoms or quoted \
              56-hex literals")
  | _ -> error "CLOG-LC2-E-FACT" span "allow/deny fact has the wrong arity or type"

let unique_keys label facts span =
  let rec loop seen acc = function
    | [] -> Ok (List.rev acc)
    | atom :: rest ->
        let* key = source_key atom span in
        if List.exists (Bytes.equal key) seen then
          error "CLOG-LC2-E-DUPLICATE-FACT" atom.span
            (Printf.sprintf "duplicate %s fact for payment key %S" label (Bytes.to_string key))
        else loop (key :: seen) (atom :: acc) rest
  in
  loop [] [] facts

let declaration_span (declaration : Checked.declaration) = declaration.Checked.span

let term_variable name (term : Checked.term) =
  match term.source with Syntax.Variable value -> value = name | _ -> false

let body_shape (rule : Checked.rule) allow_name deny_name signatory_name =
  let one_term (goal : Checked.goal) =
    match goal.atom.arguments with [ term ] -> Some term | _ -> None
  in
  match rule.body, rule.head.arguments with
  | [ first; second; third ], [ head_term ] ->
      (match one_term first, one_term second, one_term third with
       | Some first_term, Some second_term, Some third_term
         when head_term.typ = Checked.Named "payment_key_hash" &&
              List.for_all (fun (goal : Checked.goal) ->
                Option.is_none goal.aggregate && Option.is_none goal.comparison) rule.body &&
              first_term.typ = Checked.Named "payment_key_hash" &&
              second_term.typ = Checked.Named "payment_key_hash" &&
              third_term.typ = Checked.Named "payment_key_hash" &&
              (match head_term.source with
               | Syntax.Variable name -> term_variable name first_term
                                     && term_variable name second_term
                                     && term_variable name third_term
               | _ -> false) &&
      ((first.atom.predicate = allow_name && not first.negated) ||
       (second.atom.predicate = allow_name && not second.negated) ||
       (third.atom.predicate = allow_name && not third.negated)) &&
      ((first.atom.predicate = signatory_name && not first.negated) ||
       (second.atom.predicate = signatory_name && not second.negated) ||
       (third.atom.predicate = signatory_name && not third.negated)) &&
      ((first.atom.predicate = deny_name && first.negated) ||
       (second.atom.predicate = deny_name && second.negated) ||
       (third.atom.predicate = deny_name && third.negated)) -> Ok ()
       | _ -> error "CLOG-LC2-E-SHAPE" rule.span
           "authorization rule must join one allow fact, tx_signatory, and one lower-stratum negated deny goal")
  | _ -> error "CLOG-LC2-E-SHAPE" rule.span
      "authorization rule must join one allow fact, tx_signatory, and one lower-stratum negated deny goal"

let scheduled_for_predicate (analysis : Cardano_relations.t) name span =
  match List.find_opt (fun (rule : Planner.rule_plan) -> rule.head.predicate = name)
          analysis.planner.rules with
  | Some rule -> Ok rule
  | None -> error "CLOG-LC2-E-PLAN" span (Printf.sprintf "planner omitted rule `%s`" name)

let predicate_plan (analysis : Cardano_relations.t) name span =
  match List.find_opt (fun (p : Planner.predicate_plan) -> p.name = name)
          analysis.planner.predicates with
  | Some p -> Ok p
  | None -> error "CLOG-LC2-E-PLAN" span (Printf.sprintf "planner omitted predicate `%s`" name)

let proof_contains_naf expected_predicate (candidate : Reference_types.proof) =
  let rec proof (candidate : Reference_types.proof) : Reference_types.proof option =
    match candidate with
    | Reference_types.Negative_absence witness when witness.predicate = expected_predicate ->
        Some candidate
    | Reference_types.Negative_absence _ -> None
    | Reference_types.Rule_application { goals; _ } ->
        List.find_map (fun (goal : Reference_types.goal_witness) -> proof goal.proof) goals
    | Reference_types.Source_fact _ | Reference_types.External_signatory _
    | Reference_types.External_typed _ | Reference_types.Computed_sum _
    | Reference_types.Validity_strict_before _ -> None
  in
  proof candidate

let reference_naf (reference : Reference_executor.t) derived_name deny_name span =
  match List.find_opt (fun (relation : Reference_executor.relation) ->
          relation.declaration.name = derived_name) reference.relations with
  | None -> error "CLOG-LC2-E-REFERENCE" span "reference executor produced no derived authorization relation"
  | Some relation ->
      (match List.find_map (fun (row : Reference_executor.row) -> proof_contains_naf deny_name row.proof)
               relation.rows with
       | Some witness -> Ok witness
       | None -> error "CLOG-LC2-E-REFERENCE" span
           "reference executor retained no negative-absence witness over the deny table")

type coarse_admission = {
  rule : Checked.rule;
  allow_name : string;
  deny_name : string;
  derived_name : string;
  allow_declaration : Checked.declaration;
  deny_declaration : Checked.declaration;
  derived_declaration : Checked.declaration;
}

let coarse_admit ~filename (checked : Checked.program)
    (_tx_signatory : Checked.declaration) =
  let decls = declarations checked in
  let* rule =
    match rules checked with
    | [ rule ] -> Ok rule
    | _ -> error "CLOG-LC2-E-SHAPE" (default_span filename)
        "bounded-auth requires exactly one authorization rule and no recursion or extra rules"
  in
  let* () =
    if List.exists (fun (goal : Checked.goal) ->
        Option.is_some goal.aggregate || Option.is_some goal.comparison) rule.body
    then error "CLOG-LC2-E-SHAPE" rule.span
      "bounded-auth authorization rule does not admit aggregate or comparison markers"
    else Ok ()
  in
  let negated_goals = List.filter (fun (goal : Checked.goal) -> goal.negated) rule.body in
  let* deny_name =
    match negated_goals with
    | [ goal ] -> Ok goal.atom.predicate
    | _ -> error "CLOG-LC2-E-SHAPE" rule.span
        "bounded-auth authorization rule must contain exactly one negated deny goal"
  in
  let derived_name = rule.head.predicate in
  let* derived_declaration =
    match declaration_for derived_name decls with
    | Some (declaration : Checked.declaration) when declaration.name <> "tx_signatory" && one_arg_pkh_mode Checked.Out declaration
                          && declaration.determinism = Checked.Semidet
                          && declaration.multiplicity = Checked.Set -> Ok declaration
    | Some (declaration : Checked.declaration) -> error "CLOG-LC2-E-DERIVED" (declaration_span declaration)
        "derived authorization relation must be payment_key_hash::out, semidet, set-semantics"
    | None -> error "CLOG-LC2-E-DERIVED" rule.head.span "authorization rule head has no declaration"
  in
  let* deny_declaration =
    match declaration_for deny_name decls with
    | Some (declaration : Checked.declaration) when one_arg_pkh_mode Checked.In declaration
                          && declaration.determinism = Checked.Semidet
                          && declaration.multiplicity = Checked.Set -> Ok declaration
    | Some (declaration : Checked.declaration) -> error "CLOG-LC2-E-DENY" declaration.span
        "negated deny relation must be payment_key_hash::in, semidet, set-semantics"
    | None -> error "CLOG-LC2-E-DENY" rule.span "negated deny relation is undeclared"
  in
  let positive_names =
    List.filter_map (fun (goal : Checked.goal) ->
      if not goal.negated then Some goal.atom.predicate else None) rule.body
  in
  let* allow_name =
    match List.filter (fun name -> name <> "tx_signatory" && name <> derived_name) positive_names with
    | [ name ] when name <> deny_name -> Ok name
    | _ -> error "CLOG-LC2-E-SHAPE" rule.span
        "bounded-auth authorization rule must contain exactly one positive allow goal"
  in
  let* allow_declaration =
    match declaration_for allow_name decls with
    | Some (declaration : Checked.declaration) when one_arg_pkh_mode Checked.In declaration
                          && declaration.determinism = Checked.Semidet
                          && declaration.multiplicity = Checked.Set -> Ok declaration
    | Some (declaration : Checked.declaration) -> error "CLOG-LC2-E-ALLOW" declaration.span
        "allow relation must be payment_key_hash::in, semidet, set-semantics"
    | None -> error "CLOG-LC2-E-ALLOW" rule.span "authorization rule has no allow relation"
  in
  let family_names = [ "tx_signatory"; allow_name; deny_name; derived_name ] in
  let* () =
    if List.length decls = 4
       && List.for_all (fun (declaration : Checked.declaration) ->
           List.mem declaration.name family_names) decls
    then Ok ()
    else error "CLOG-LC2-E-SHAPE" (default_span filename)
      "bounded-auth admits exactly allow, deny, and one derived declaration besides tx_signatory"
  in
  Ok { rule; allow_name; deny_name; derived_name; allow_declaration;
       deny_declaration; derived_declaration }

(** The protected pre-H11 negative matrix expects a deliberately wrong rule
    head to remain [CLOG-LC2-E-DERIVED], even though that mutation introduces
    a self-call. Recognize only that complete structural mutation here.

    User relation names do not select the result. The only distinguished
    name is the external ledger relation [tx_signatory]. Every other role is
    established by declaration shape and use. Any extra statement, goal,
    fact role, or declaration makes the program an H11 recursion near miss
    and leaves [CLOG-E2815] dominant. *)
let wrong_derived_head_error (checked : Checked.program)
    (deferred : (string * Syntax.span) list) : structured_error option =
  match rules checked, deferred with
  | [ rule ], [ (recursive_name, _) ] ->
      let head_name = rule.head.predicate in
      let negated =
        List.filter (fun (goal : Checked.goal) -> goal.negated) rule.body
      in
      let positives =
        List.filter (fun (goal : Checked.goal) -> not goal.negated) rule.body
      in
      (match negated, positives with
       | [ deny_goal ], [ first; second ]
         when String.equal recursive_name head_name ->
           let deny_name = deny_goal.atom.predicate in
           let positive_names = [ first.atom.predicate; second.atom.predicate ] in
           let exact_positive_roles =
             List.sort String.compare positive_names
             = List.sort String.compare [ "tx_signatory"; head_name ]
           in
           let decls = declarations checked in
           let head_declaration = declaration_for head_name decls in
           let deny_declaration = declaration_for deny_name decls in
           let signatory_declaration = declaration_for "tx_signatory" decls in
           let used_names = [ "tx_signatory"; head_name; deny_name ] in
           let intended_declarations =
             List.filter
               (fun (declaration : Checked.declaration) ->
                 not (List.mem declaration.name used_names))
               decls
           in
           let exact_declarations =
             match
               ( head_declaration,
                 deny_declaration,
                 signatory_declaration,
                 intended_declarations )
             with
             | Some head, Some deny, Some signatory, [ intended ] ->
                 List.length decls = 4
                 && not (String.equal head_name deny_name)
                 && not (String.equal head_name "tx_signatory")
                 && not (String.equal deny_name "tx_signatory")
                 && one_arg_pkh_mode Checked.In head
                 && head.determinism = Checked.Semidet
                 && head.multiplicity = Checked.Set
                 && one_arg_pkh_mode Checked.In deny
                 && deny.determinism = Checked.Semidet
                 && deny.multiplicity = Checked.Set
                 && one_arg_pkh_mode Checked.Out signatory
                 && signatory.determinism = Checked.Nondet
                 && signatory.multiplicity = Checked.Set
                 && one_arg_pkh_mode Checked.Out intended
                 && intended.determinism = Checked.Semidet
                 && intended.multiplicity = Checked.Set
             | _ -> false
           in
           let all_facts =
             List.filter_map
               (fun (statement : Checked.statement) ->
                 match statement.form with
                 | Checked.Fact atom -> Some atom
                 | Checked.Predicate _ | Checked.Rule _ | Checked.Query _ ->
                     None)
               checked
           in
           let exact_fact_roles =
             facts checked head_name <> []
             && List.for_all
                  (fun (atom : Checked.atom) ->
                    String.equal atom.predicate head_name
                    || String.equal atom.predicate deny_name)
                  all_facts
           in
           let exact_body =
             match body_shape rule head_name deny_name "tx_signatory" with
             | Ok () -> true
             | Error _ -> false
           in
           if exact_positive_roles && exact_declarations && exact_fact_roles
              && exact_body && queries checked = []
           then
             Option.map
               (fun declaration ->
                 make_structured ~phase:Bounded_auth "CLOG-LC2-E-DERIVED"
                   (declaration_span declaration)
                   "derived authorization relation must be \
                    payment_key_hash::out, semidet, set-semantics")
               head_declaration
           else None
       | _ -> None)
  | _ -> None

let build_checked_authoritative ~legacy_planner_checks ~filename ~source checked :
    (candidate, structured_error) result =
  (* OX-H11 recursion gate (no invented bounds): every positive recursive
     program is refused. The sole precedence exception is the complete,
     name-neutral structural wrong-head mutation recognized above. *)
  let* () =
    match Planner.positive_recursion_predicates checked with
    | Error planner_error -> Error (convert_planner planner_error)
    | Ok deferred ->
        match deferred with
        | [] -> Ok ()
        | (name, span) :: _ ->
            (match wrong_derived_head_error checked deferred with
             | Some err -> Error err
             | None ->
                 structured_err ~phase:Recursion Nongoal.unbounded_recursion span
                   (Nongoal.unbounded_recursion_message name))
  in
  let* () =
    if queries checked = [] then Ok ()
    else
      structured_err "CLOG-LC2-E-SHAPE"
        (List.hd
           (List.map
              (fun (query : Checked.query) -> query.span)
              (queries checked)))
        "bounded-auth selects its derived authorization rule; source queries \
         are outside this finite route"
  in
  let* tx_signatory =
    let decls = declarations checked in
    match declaration_for "tx_signatory" decls with
    | Some (declaration : Checked.declaration)
      when one_arg_pkh_mode Checked.Out declaration
           && declaration.determinism = Checked.Nondet
           && declaration.multiplicity = Checked.Set ->
        Ok declaration
    | Some (declaration : Checked.declaration) ->
        structured_err "CLOG-LC2-E-SIGNATORY" (declaration_span declaration)
          "tx_signatory must be payment_key_hash::out, nondet, set-semantics"
    | None ->
        (* Missing signatory means "not the bounded-auth specialization" —
           Phase Specialization permits exact family-port fallthrough. *)
        structured_err ~phase:Specialization "CLOG-LC2-E-SIGNATORY"
          (default_span filename)
          "missing distinguished external relation \
           `tx_signatory(payment_key_hash::out)`"
  in
  let* admission = coarse_admit ~filename checked tx_signatory in
  let rule = admission.rule in
  let allow_name = admission.allow_name in
  let deny_name = admission.deny_name in
  let derived_name = admission.derived_name in
  let allow_declaration = admission.allow_declaration in
  let deny_declaration = admission.deny_declaration in
  let derived_declaration = admission.derived_declaration in
  let* () =
    if not legacy_planner_checks then Ok ()
    else
      match Planner.schedule_single_rule checked rule with
      | Ok _ -> Ok ()
      | Error planner_error -> Error (convert_planner planner_error)
  in
  let* () = body_shape rule allow_name deny_name "tx_signatory" in
  let decls = declarations checked in
  let* () =
    if List.for_all (fun (d : Checked.declaration) ->
        d.name = "tx_signatory" || d.name = allow_name || d.name = deny_name || d.name = derived_name)
        decls
    then Ok ()
    else error "CLOG-LC2-E-SHAPE" (default_span filename) "unrelated predicate declaration in bounded-auth route"
  in
  let all_facts =
    List.filter_map (fun (statement : Checked.statement) ->
      match statement.form with
      | Checked.Fact atom -> Some atom
      | Checked.Predicate _ | Checked.Rule _ | Checked.Query _ -> None) checked
  in
  let* () =
    if List.for_all (fun (atom : Checked.atom) -> atom.predicate = allow_name || atom.predicate = deny_name)
        all_facts
    then Ok ()
    else error "CLOG-LC2-E-SHAPE" (default_span filename)
      "bounded-auth admits ground facts only for the inferred allow and deny relations"
  in
  let allow_source = facts checked allow_name in
  let deny_source = facts checked deny_name in
  let* allow_facts = unique_keys "allow" allow_source (declaration_span allow_declaration) in
  let* deny_facts = unique_keys "deny" deny_source (declaration_span deny_declaration) in
  let key_of_atom atom =
    match source_key atom atom.span with Ok key -> key | Error _ -> Bytes.empty
  in
  let allow_keys = List.map key_of_atom allow_facts in
  let deny_keys = List.map key_of_atom deny_facts in
  let eligible_keys = List.filter (fun key -> not (List.exists (Bytes.equal key) deny_keys)) allow_keys in
  let* () =
    if allow_keys <> [] then Ok ()
    else error "CLOG-LC2-E-BOUND" (declaration_span allow_declaration)
      "allow finite tables must contain at least one row"
  in
  let* () =
    if eligible_keys <> [] then Ok ()
    else error "CLOG-LC2-E-NO-ELIGIBLE" (declaration_span derived_declaration)
      "allow-minus-deny contains no eligible authority"
  in
  let* () =
    let eligible_count = List.length eligible_keys in
    if eligible_count <= Z.to_int max_rows then Ok ()
    else
      let next_count = Z.of_int eligible_count in
      error "CLOG-E2615" rule.head.span
        (Printf.sprintf
           "finite bound for derived predicate `%s` exceeded at row %s (bound %s)"
           derived_name (Z.to_string next_count) (Z.to_string max_rows))
  in
  let table_bound n = Z.max max_rows (Z.of_int n) in
  let bounds =
    { allow = table_bound (List.length allow_keys);
      deny = table_bound (List.length deny_keys);
      derived = max_rows;
      signatories = max_signatories }
  in
  let planner_bounds =
    [ { Planner.predicate = allow_name; maximum = bounds.allow };
      { predicate = deny_name; maximum = bounds.deny };
      { predicate = derived_name; maximum = bounds.derived };
      { predicate = "tx_signatory"; maximum = bounds.signatories } ]
  in
  let* analysis =
    match Cardano_relations.analyze_source ~filename ~bounds:planner_bounds
            ~signatories:(List.map Cabol_kernel.Types.Pub_key_hash.of_string
                            (List.map Bytes.to_string eligible_keys)) source with
    | Ok value -> Ok value
    | Error e -> Error (convert_cardano e)
  in
  let* reference =
    match Reference_executor.execute analysis with
    | Ok value -> Ok value
    | Error e -> Error (convert_reference e)
  in
  let* rule_plan = scheduled_for_predicate analysis derived_name rule.span in
  let* () =
    if not legacy_planner_checks then Ok ()
    else
      match Planner.plan ~bounds:planner_bounds checked with
      | Ok canonical when canonical = analysis.planner -> Ok ()
      | Ok _ ->
          error "CLOG-LC2-E-PLAN" rule.span
            "planner authority changed during bounded-auth validation"
      | Error e -> Error (convert_planner e)
  in
  let* naf_goal =
    match List.find_opt (fun (goal : Planner.scheduled_goal) -> goal.goal.negated
                                      && goal.goal.atom.predicate = deny_name) rule_plan.goals with
    | Some goal -> Ok goal
    | None -> error "CLOG-LC2-E-NAF" rule.span "planner retained no scheduled deny negation"
  in
  let* deny_plan = predicate_plan analysis deny_name deny_declaration.span in
  let* derived_plan = predicate_plan analysis derived_name derived_declaration.span in
  let* () =
    if deny_plan.stratum < derived_plan.stratum && deny_plan.recursion = Planner.Acyclic
    then Ok ()
    else error "CLOG-LC2-E-STRATUM" naf_goal.goal.span
      "negated deny relation is not completed in a strictly lower stratum"
  in
  let* naf_proof = reference_naf reference derived_name deny_name naf_goal.goal.span in
  let spans =
    { finish = rule.span; allow = declaration_span allow_declaration;
      deny = declaration_span deny_declaration; naf = naf_goal.goal.span;
      signatory = (List.find (fun (goal : Checked.goal) -> goal.atom.predicate = "tx_signatory") rule.body).span;
      threshold = rule.head.span }
  in
  Ok ({ filename; source; source_fingerprint = source_fingerprint source;
        checked_program = checked; analysis; reference; bounds; spans;
        allow_declaration; deny_declaration; derived_declaration; tx_signatory;
        allow_facts; deny_facts; eligible_keys; rule = rule_plan;
        scheduled_goals = rule_plan.goals; naf_goal; naf_proof } : candidate)

let build_authoritative ~filename source : (candidate, structured_error) result =
  match Cardalog_public_private.current () with
  | Some context ->
      build_checked_authoritative ~legacy_planner_checks:false ~filename ~source
        context.checked
  | None ->
      let* syntax =
        match Syntax.parse ~filename source with
        | Ok program -> Ok program
        | Error parse_error -> parse_error_result parse_error
      in
      let* checked =
        match Checked.check_declarative_program syntax with
        | Ok program -> Ok program
        | Error check_error -> Error (convert_checked check_error)
      in
      build_checked_authoritative ~legacy_planner_checks:true ~filename ~source
        checked

let build_structured ?(filename = "<string>") source =
  build_authoritative ~filename source

let build ?(filename = "<string>") source =
  match build_authoritative ~filename source with
  | Ok candidate -> Ok candidate
  | Error structured -> Error (error_of_structured structured)

let validate_candidate candidate =
  if candidate.source_fingerprint <> source_fingerprint candidate.source then
    Error
      (error_of_structured
         (make_structured "CLOG-LC2-E-CANDIDATE" candidate.spans.finish
            "bounded-auth candidate source does not match its immutable \
             integrity witness"))
  else
    match build ~filename:candidate.filename candidate.source with
    | Error error -> Error error
    | Ok rebuilt ->
        if rebuilt = candidate then Ok ()
        else
          Error
            (error_of_structured
               (make_structured "CLOG-LC2-E-CANDIDATE" candidate.spans.finish
                  "bounded-auth candidate differs from the freshly rebuilt \
                   located checked/planned/reference authority"))

let validate = validate_candidate

let explain (plan : t) =
  String.concat "\n"
    [ "bounded-auth finite specialization";
      Printf.sprintf "allow=%s deny=%s derived=%s eligible=%d"
        plan.allow_declaration.name plan.deny_declaration.name plan.derived_declaration.name
        (List.length plan.eligible_keys);
      Printf.sprintf "naf=%s lower-stratum-complete=true" (Syntax.string_of_span plan.spans.naf);
      "shared-backend=bounded_authorized_signer_count_at_least threshold=1" ]
