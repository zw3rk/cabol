type error = Reference_types.error
open Reference_types
type proof = Reference_types.proof
type goal_witness = Reference_types.goal_witness
type row = Reference_types.row
type relation = Reference_types.relation
type derivation = {
  values : Fact_catalog.tuple;
  proof : proof;
}

let ( let* ) result f = match result with Ok value -> f value | Error _ as e -> e

let error code span message = Error { Reference_types.code; span; message }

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
             context declaration.name actual_arity (List.length declaration.arguments))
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
    | Checked.Rule rule ->
        rule.head :: List.map (fun (g : Checked.goal) -> g.atom) rule.body
    | Checked.Query q -> List.map (fun (g : Checked.goal) -> g.atom) q.goals
  in
  List.find_map
    (fun (s : Checked.statement) ->
      List.find_map
        (fun atom ->
          Option.map (fun (t : Checked.term) -> t.span)
            (first_compound_in_atom atom))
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
          let* () = validate_tuple declaration entry.span "source row tuple" entry.values in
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

let typed_external_rows declaration
    (external_relation : Cardano_relations.typed_external_relation) =
  let rec loop acc = function
    | [] -> Ok (List.rev acc)
    | (entry : Cardano_relations.typed_external_row) :: rest ->
        let* () =
          validate_tuple declaration declaration.span "external row tuple" entry.values
        in
        if entry.origin.relation <> external_relation.kind
           || not (tuple_equal entry.origin.fixture_values entry.values)
        then
          error "CLOG-E2619" declaration.span
            (Printf.sprintf
               "external provenance for `%s` does not match its typed tuple or relation"
               declaration.name)
        else
          loop
            ({
               id = entry.id;
               predicate = declaration.name;
               values = entry.values;
               proof =
                 External_typed
                   {
                     relation = Cardano_relations.relation_name external_relation.kind;
                     row_id = entry.id;
                     fixture_index = entry.origin.fixture_index;
                   };
               discarded_derivations = [];
             }
             :: acc)
            rest
  in
  loop [] external_relation.rows

let relation_for declaration catalog external_table computed =
  let* rows = source_rows declaration catalog in
  let* external_values =
    match external_table with
    | None -> Ok []
    | Some (Cardano_relations.Signatory_table external_relation) ->
        external_rows declaration external_relation
    | Some (Cardano_relations.Typed_table external_relation) ->
        typed_external_rows declaration external_relation
  in
  Ok { declaration; rows = rows @ external_values; computed }

(* V-L (gap-closure 2026-10-03): the summed-asset relations are computed
   over their enumeration tables. A sum declaration reaches this only after
   Cardano_relations.validate_external_tables confirmed the matching
   enumeration declaration exists; the None arm here is the fail-closed
   backstop for direct callers that bypassed that seam.
   T-L (gap-closure 2026-10-03): the strict upper-bound fence is computed
   by definition — its single In column is source-side (the datum/literal
   bound), and it reads the interval bound captured on the analysis. The
   declaration's exact reserved shape (integer::in, semidet) was validated
   by the registry before execution, so no cross-declaration gate applies. *)
let computed_for declaration (cardano : Cardano_relations.t) =
  let reserved name =
    List.exists
      (fun (reserved : Cardano_relations.reserved_declaration) ->
        String.equal reserved.declaration.name name)
      cardano.reserved_relations
  in
  match declaration.Checked.name with
  | "sum_output_asset" when reserved "tx_output_value" ->
      Some (Computed_sum_assets "tx_output_value")
  | "sum_input_asset" when reserved "tx_input_value" ->
      Some (Computed_sum_assets "tx_input_value")
  (* I-L (gap-closure 2026-10-03): the at-script summed relations are
     computed over their at-script enumeration tables under the same
     fail-closed registry guard (a sum without its enumeration declaration
     never reaches this match with a Some). *)
  | "sum_output_asset_at_script" when reserved "tx_output_value_at_script" ->
      Some (Computed_sum_assets "tx_output_value_at_script")
  | "sum_input_asset_at_script" when reserved "tx_input_value_at_script" ->
      Some (Computed_sum_assets "tx_input_value_at_script")
  | "tx_validity_strict_before" ->
      Some (Computed_validity_strict_before cardano.validity_upper)
  | "sum_output_asset" | "sum_input_asset"
  | "sum_output_asset_at_script" | "sum_input_asset_at_script" ->
      None
  | _ -> None

let build_relations cardano =
  let catalogs = cardano.Cardano_relations.planner.Planner.catalog.predicates in
  let catalog_for name =
    List.find_opt
      (fun (catalog : Fact_catalog.predicate_catalog) ->
        String.equal catalog.predicate name)
      catalogs
  in
  let declaration_is_reserved name =
    List.exists
      (fun (reserved : Cardano_relations.reserved_declaration) ->
        String.equal reserved.declaration.name name)
      cardano.reserved_relations
  in
  let table_for_name name =
    if String.equal name "tx_signatory" then
      Some (Cardano_relations.Signatory_table cardano.signatories)
    else if String.equal name "tx_validity_lower"
            && declaration_is_reserved name then
      Some (Cardano_relations.Typed_table cardano.validity_lower)
    else if String.equal name "tx_validity_end"
            && declaration_is_reserved name then
      Some (Cardano_relations.Typed_table cardano.validity_end)
    else if String.equal name "tx_output" && declaration_is_reserved name then
      Some (Cardano_relations.Typed_table cardano.outputs)
    else if String.equal name "tx_redeemer_int" && declaration_is_reserved name then
      Some (Cardano_relations.Typed_table cardano.redeemer_int)
    else if String.equal name "tx_output_value" && declaration_is_reserved name then
      Some (Cardano_relations.Typed_table cardano.output_assets)
    else if String.equal name "tx_output_lovelace" && declaration_is_reserved name then
      Some (Cardano_relations.Typed_table cardano.output_lovelace)
    else if String.equal name "tx_input_value" && declaration_is_reserved name then
      Some (Cardano_relations.Typed_table cardano.input_assets)
    else if String.equal name "tx_mint" && declaration_is_reserved name then
      Some (Cardano_relations.Typed_table cardano.mint)
    (* I-L (gap-closure 2026-10-03): own-script identity tables. *)
    else if String.equal name "own_script_hash" && declaration_is_reserved name then
      Some (Cardano_relations.Typed_table cardano.own_script_hash)
    else if String.equal name "tx_output_at_script" && declaration_is_reserved name then
      Some (Cardano_relations.Typed_table cardano.outputs_at_script)
    else if
      String.equal name "tx_output_lovelace_at_script"
      && declaration_is_reserved name
    then
      Some (Cardano_relations.Typed_table cardano.output_lovelace_at_script)
    else if
      String.equal name "tx_output_value_at_script"
      && declaration_is_reserved name
    then
      Some (Cardano_relations.Typed_table cardano.output_assets_at_script)
    else if
      String.equal name "tx_input_value_at_script"
      && declaration_is_reserved name
    then
      Some (Cardano_relations.Typed_table cardano.input_assets_at_script)
    (* D-L (gap-closure 2026-10-03): the output-datum read tables — the tag
       view and the two typed field reads over the raw Constr datum an
       output carries. *)
    else if String.equal name "tx_output_datum" && declaration_is_reserved name then
      Some (Cardano_relations.Typed_table cardano.output_datums)
    else if String.equal name "tx_output_datum_integer"
            && declaration_is_reserved name then
      Some (Cardano_relations.Typed_table cardano.output_datum_integers)
    else if String.equal name "tx_output_datum_bytes"
            && declaration_is_reserved name then
      Some (Cardano_relations.Typed_table cardano.output_datum_bytes)
    (* XR (gap-closure 2026-10-03): the rewarding purpose boundary tables —
       the two purpose-head credential views, the keyed withdrawals probes,
       and the transaction-level count view. *)
    else if
      String.equal name "reward_pubkey_credential" && declaration_is_reserved name
    then
      Some (Cardano_relations.Typed_table cardano.reward_pubkey_credential)
    else if
      String.equal name "reward_script_credential" && declaration_is_reserved name
    then
      Some (Cardano_relations.Typed_table cardano.reward_script_credential)
    else if
      String.equal name "tx_pubkey_withdrawal" && declaration_is_reserved name
    then
      Some (Cardano_relations.Typed_table cardano.pubkey_withdrawals)
    else if
      String.equal name "tx_script_withdrawal" && declaration_is_reserved name
    then
      Some (Cardano_relations.Typed_table cardano.script_withdrawals)
    else if
      String.equal name "withdrawal_count" && declaration_is_reserved name
    then
      Some (Cardano_relations.Typed_table cardano.withdrawal_count)
    (* ML (residual-closure R3 2026-10-08): the minting purpose boundary
       tables — the purpose-head PolicyId view, the keyed mint view, and
       the transaction-level minted-asset count view. *)
    else if
      String.equal name "mint_policy_id" && declaration_is_reserved name
    then
      Some (Cardano_relations.Typed_table cardano.mint_policy_id)
    else if
      String.equal name "tx_mint_asset" && declaration_is_reserved name
    then
      Some (Cardano_relations.Typed_table cardano.mint_assets)
    else if
      String.equal name "mint_asset_count" && declaration_is_reserved name
    then
      Some (Cardano_relations.Typed_table cardano.mint_asset_count)
    (* R4MV: the per-policy mint census table. *)
    else if
      String.equal name "mint_policy_asset_count"
      && declaration_is_reserved name
    then
      Some (Cardano_relations.Typed_table cardano.mint_policy_assets)
    (* XL (residual-closure R3 wave 2, 2026-10-08): the certifying, voting,
       and proposing purpose-boundary tables — the certificate's kind tag
       and credential views, the voter's role tag and key views, and the
       proposal's action and deposit views. *)
    else if String.equal name "cert_kind" && declaration_is_reserved name then
      Some (Cardano_relations.Typed_table cardano.cert_kind)
    else if
      String.equal name "cert_pubkey_credential" && declaration_is_reserved name
    then
      Some (Cardano_relations.Typed_table cardano.cert_pubkey_credential)
    else if
      String.equal name "cert_script_credential" && declaration_is_reserved name
    then
      Some (Cardano_relations.Typed_table cardano.cert_script_credential)
    else if String.equal name "voter_role" && declaration_is_reserved name then
      Some (Cardano_relations.Typed_table cardano.voter_role)
    else if
      String.equal name "voter_pubkey_credential" && declaration_is_reserved name
    then
      Some (Cardano_relations.Typed_table cardano.voter_pubkey_credential)
    else if
      String.equal name "voter_script_credential" && declaration_is_reserved name
    then
      Some (Cardano_relations.Typed_table cardano.voter_script_credential)
    else if
      String.equal name "proposal_action" && declaration_is_reserved name
    then
      Some (Cardano_relations.Typed_table cardano.proposal_action)
    else if
      String.equal name "proposal_deposit" && declaration_is_reserved name
    then
      Some (Cardano_relations.Typed_table cardano.proposal_deposit)
    else None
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
              relation_for declaration catalog
                (table_for_name declaration.name)
                (computed_for declaration cardano)
            in
            loop (relation :: acc) rest)
  in
  loop [] (declarations cardano.checked_program)

let sorted_keys substitution =
  List.map fst
    (List.sort
       (fun (left, _) (right, _) -> String.compare left right)
       substitution)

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
  | Checked.Named type_name, Syntax.String_literal hex
    when Checked.nominal_accepts_hex_literal type_name -> (
      match Checked.decode_hex_nominal_literal type_name hex with
      | Ok atom -> Ok (Fact_catalog.Named { type_name; atom })
      | Error msg -> error "CLOG-E2613" term.span msg)
  | _ ->
      error "CLOG-E2613" term.span
        "checked literal does not have the exact declared tagged type"

let ground_goal_tuple substitution (goal : Checked.goal)
    (declaration : Checked.declaration) =
  let rec loop arguments terms values =
    match arguments, terms with
    | [], [] -> Ok (List.rev values)
    | (argument : Checked.declaration_argument) :: arguments,
      (term : Checked.term) :: terms ->
        if argument.typ <> term.typ then
          error "CLOG-E2612" term.span
            "checked negative goal term type does not match its declared relation column"
        else if argument.mode = Checked.Out then
          error "CLOG-E2617" term.span
            "planner-certified negative goal has an output argument"
        else
          let* value =
            match term.source with
            | Syntax.Variable name -> (
                match find_binding name substitution with
                | None ->
                    error "CLOG-E2611" term.span
                      (Printf.sprintf
                         "negative goal variable `%s` is not bound at runtime" name)
                | Some (_, value) when type_matches term.typ value -> Ok value
                | Some _ ->
                    error "CLOG-E2612" term.span
                      "negative goal binding has the wrong tagged type")
            | Syntax.Integer_literal _ | Syntax.String_literal _ | Syntax.Atom _ ->
                literal_value term
            | Syntax.Compound _ ->
                error "CLOG-E2604" term.span "Compound terms are unsupported"
          in
          loop arguments terms (value :: values)
    | [], _ :: _ | _ :: _, [] ->
        error "CLOG-E2612" goal.span
          "checked negative goal and relation declaration have inconsistent arity"
  in
  loop declaration.arguments goal.atom.arguments []

let negative_inspection declaration span grounded_tuple (relation : relation) =
  (* T-L (gap-closure 2026-10-03, round-2 review F2): a computed relation
     derives its rows at call time and materializes none, so its
     [relation.rows] is always empty and a negated ground call would
     succeed vacuously for every bound — fail-open. Fail closed instead:
     refuse the inspection with a located diagnostic, mirroring the
     planner's "negative goal has an out argument" block and its runtime
     E2617 mirror in [ground_goal_tuple]. Materialized relations keep the
     ordinary absence law. *)
  let* () =
    match relation.computed with
    | None -> Ok ()
    | Some _ ->
        error "CLOG-E2617" span
          (Printf.sprintf
             "negative goal over computed relation `%s` has no inspectable absence"
             declaration.Checked.name)
  in
  let rec loop inspected = function
    | [] -> Ok (false, List.rev inspected)
    | (row : row) :: rows ->
        let* () = validate_tuple declaration span "negative relation row" row.values in
        let inspected = row.id :: inspected in
        if tuple_equal grounded_tuple row.values then Ok (true, List.rev inspected)
        else loop inspected rows
  in
  loop [] relation.rows

let comparison_integer substitution (term : Checked.term) =
  match term.typ, term.source with
  | Checked.Integer, Syntax.Integer_literal value -> Ok value
  | Checked.Integer, Syntax.Variable name -> (
      match find_binding name substitution with
      | Some (_, Fact_catalog.Integer value) -> Ok value
      | Some _ ->
          error "CLOG-E2617" term.span
            "comparison variable has a non-Integer runtime value"
      | None ->
          error "CLOG-E2611" term.span
            (Printf.sprintf "comparison variable `%s` is not bound at runtime" name))
  | _ ->
      error "CLOG-E2617" term.span
        "comparison operand does not have the exact checked Integer representation"

let evaluate_comparison substitution (scheduled : Planner.scheduled_goal) =
  let* evidence =
    match scheduled.comparison_evidence with
    | Some evidence -> Ok evidence
    | None ->
        error "CLOG-E2617" scheduled.goal.span
          "comparison scheduled goal has no planner-certified evidence"
  in
  let* comparison =
    match scheduled.goal.comparison, scheduled.goal.source.comparison with
    | Some comparison, Some source -> Ok (comparison, source)
    | _ ->
        error "CLOG-E2617" scheduled.goal.span
          "comparison evidence has no checked and located source goal"
  in
  let checked, source = comparison in
  let* () =
    if scheduled.goal.span = source.span
       && not scheduled.goal.negated
       && scheduled.goal.aggregate = None
       && scheduled.aggregate_evidence = None
       && scheduled.goal.source.atom.node.predicate.node = "<comparison>"
       && scheduled.goal.source.atom.node.arguments = []
       && scheduled.goal.atom.source = scheduled.goal.source.atom.node
       && scheduled.goal.atom.span = scheduled.goal.source.atom.span
       && scheduled.goal.atom.predicate = "<comparison>"
       && scheduled.goal.atom.arguments = []
       && checked.source = source.node && checked.span = source.span
       && checked.left = evidence.left && checked.right = evidence.right
       && checked.operator = evidence.operator
       && checked.left.typ = Checked.Integer
       && checked.right.typ = Checked.Integer
       && evidence.left_type = Checked.Integer
       && evidence.right_type = Checked.Integer
       && evidence.comparison_span = source.span
       && evidence.left_span = source.node.left.span
       && evidence.operator_span = source.node.operator.span
       && evidence.right_span = source.node.right.span
    then Ok ()
    else
      error "CLOG-E2617" scheduled.goal.span
        "comparison evidence does not match its checked goal, types, or located spans"
  in
  let* left = comparison_integer substitution checked.left in
  let* right = comparison_integer substitution checked.right in
  let passed =
    match evidence.operator with
    | Syntax.Greater_equal -> Z.compare left right >= 0
    | Syntax.Less_equal -> Z.compare left right <= 0
  in
  Ok
    {
      left;
      right;
      operator = evidence.operator;
      goal_span = scheduled.goal.span;
      comparison_span = evidence.comparison_span;
      source_index = scheduled.source_index;
      passed;
    }

(* M-L (gap-closure 2026-10-03): execute one planner-certified arithmetic
   evaluation goal. Operands are read exactly like comparison operands
   (integer literals or bound Integer variables, located errors otherwise).
   The law for a zero divisor is fail-closed (midnight DIVIDE precedent,
   ce87ef3ea): division or modulo by zero at runtime REJECTS with a located
   diagnostic (CLOG-E2918) — never a default value, never a silently
   dropped goal. Sign behavior (tested explicitly): [Div] truncates toward
   zero ([Z.div], UPLC [divideInteger]); [Mod] is the remainder of that
   truncating division, so its sign follows the DIVIDEND ([Z.rem], UPLC
   [remainderInteger]) and [(A div B)*B + (A mod B) = A] always holds. *)
let evaluate_arithmetic substitution (scheduled : Planner.scheduled_goal) =
  let* evidence =
    match scheduled.arithmetic_evidence with
    | Some evidence -> Ok evidence
    | None ->
        error "CLOG-E2919" scheduled.goal.span
          "arithmetic scheduled goal has no planner-certified evidence"
  in
  let* arithmetic =
    match scheduled.goal.arithmetic, scheduled.goal.source.arithmetic with
    | Some arithmetic, Some source -> Ok (arithmetic, source)
    | _ ->
        error "CLOG-E2919" scheduled.goal.span
          "arithmetic evidence has no checked and located source goal"
  in
  let checked, source = arithmetic in
  let* () =
    if scheduled.goal.span = source.span
       && not scheduled.goal.negated
       && scheduled.goal.aggregate = None
       && scheduled.goal.comparison = None
       && scheduled.aggregate_evidence = None
       && scheduled.comparison_evidence = None
       && scheduled.goal.source.atom.node.predicate.node = "<arithmetic>"
       && scheduled.goal.source.atom.node.arguments = []
       && scheduled.goal.atom.source = scheduled.goal.source.atom.node
       && scheduled.goal.atom.span = scheduled.goal.source.atom.span
       && scheduled.goal.atom.predicate = "<arithmetic>"
       && scheduled.goal.atom.arguments = []
       && checked.source = source.node
       && checked.span = source.span
       && checked.left = evidence.left
       && checked.right = evidence.right
       && checked.result = evidence.result
       && checked.operator = evidence.operator
       && checked.left.typ = Checked.Integer
       && checked.right.typ = Checked.Integer
       && checked.result.typ = Checked.Integer
       && evidence.arithmetic_span = source.span
       && evidence.left_span = source.node.left.span
       && evidence.operator_span = source.node.operator.span
       && evidence.right_span = source.node.right.span
       && evidence.result_span = source.node.result.span
    then Ok ()
    else
      error "CLOG-E2919" scheduled.goal.span
        "arithmetic evidence does not match its checked goal, types, or located spans"
  in
  let* () =
    match checked.result.source, evidence.result_name with
    | Syntax.Variable name, result_name when String.equal name result_name ->
        Ok ()
    | _ ->
        error "CLOG-E2919" scheduled.goal.span
          "arithmetic evidence result name does not match the checked result variable"
  in
  let* left = comparison_integer substitution checked.left in
  let* right = comparison_integer substitution checked.right in
  let* () =
    match evidence.operator, right with
    | (Syntax.Div | Syntax.Mod), zero when Z.equal zero Z.zero ->
        let verb =
          match evidence.operator with
          | Syntax.Div -> "division"
          | Syntax.Mod -> "modulo"
          | Syntax.Mul -> assert false
        in
        error "CLOG-E2918" source.node.right.span
          (Printf.sprintf
             "%s by zero at runtime: the %s goal rejects fail-closed with a \
              located diagnostic (no default value, no silent goal failure)"
             verb verb)
    | _ -> Ok ()
  in
  let result =
    match evidence.operator with
    | Syntax.Mul -> Z.mul left right
    | Syntax.Div -> Z.div left right
    | Syntax.Mod -> Z.rem left right
  in
  Ok
    {
      operator = evidence.operator;
      left;
      right;
      result;
      result_name = evidence.result_name;
      goal_span = scheduled.goal.span;
      arithmetic_span = evidence.arithmetic_span;
      source_index = scheduled.source_index;
    }

let arithmetic_row_id (check : arithmetic_check) =
  Printf.sprintf "arithmetic:%s:left=%s:right=%s:result=%s:source=%d"
    (Syntax.string_of_arithmetic_operator check.operator)
    (Z.to_string check.left) (Z.to_string check.right)
    (Z.to_string check.result) check.source_index

let unify_term (term : Checked.term) row_value substitution =
  if not (type_matches term.typ row_value) then
    error "CLOG-E2612" term.span
      (Printf.sprintf "row value %s does not have goal type %s"
         (Fact_catalog.string_of_value row_value)
         (Checked.string_of_typ term.typ))
  else
    match term.source with
    | Syntax.Compound _ -> error "CLOG-E2604" term.span "Compound terms are unsupported"
    | Syntax.Variable name -> (
        match find_binding name substitution with
        | None -> Ok (Some (bind name row_value substitution))
        | Some (_, previous) ->
            if value_equal previous row_value then Ok (Some substitution) else Ok None)
    | Syntax.Integer_literal _ | Syntax.String_literal _ | Syntax.Atom _ ->
        let* expected = literal_value term in
        if value_equal expected row_value then Ok (Some substitution) else Ok None

let unify_goal declaration (goal : Checked.goal) (row : row) substitution =
  let* () = validate_tuple declaration goal.span "goal row tuple" row.values in
  let rec loop (arguments : Checked.declaration_argument list)
      (terms : Checked.term list) (values : Fact_catalog.value list) substitution =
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
          | Some substitution -> loop arguments terms values substitution)
    | [], [], _ :: _ | [], _ :: _, _ | _ :: _, [], _ | _ :: _, _ :: _, [] ->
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

(* V-L (gap-closure 2026-10-03): a computed summed-asset relation is
   evaluated at call time. Its ground In key selects rows of the enumeration
   relation; the single solution carries the summed quantity as the Out
   value, so an absent asset totals zero (a zero-match sum is still exactly
   one det solution). The synthetic row's provenance is [Computed_sum]: it
   is derived evidence, never a fixture or source fact. *)

(* T-L (gap-closure 2026-10-03): the ground In key shared by every computed
   relation — literals resolve directly, variables through the substitution
   at call time. *)
let computed_in_key arguments terms substitution (goal : Checked.goal) =
  let rec in_key arguments terms acc =
    match (arguments, terms) with
    | [], [] -> Ok (List.rev acc)
    | (argument : Checked.declaration_argument) :: arguments,
      (term : Checked.term) :: terms ->
        if argument.typ <> term.typ then
          error "CLOG-E2612" term.span
            "checked goal term type does not match its declared relation column"
        else (
          match argument.mode with
          | Checked.Out -> in_key arguments terms acc
          | Checked.In -> (
              let* value =
                match term.source with
                | Syntax.Variable name -> (
                    match find_binding name substitution with
                    | Some (_, value) -> Ok value
                    | None ->
                        error "CLOG-E2611" term.span
                          (Printf.sprintf "scheduled input variable `%s` is not bound" name))
                | Syntax.Integer_literal _ | Syntax.String_literal _ | Syntax.Atom _ ->
                    literal_value term
                | Syntax.Compound _ ->
                    error "CLOG-E2604" term.span "Compound terms are unsupported"
              in
              in_key arguments terms (value :: acc)))
    | [], _ :: _ | _ :: _, [] ->
        error "CLOG-E2612" goal.span "checked goal has inconsistent arity"
  in
  in_key arguments terms []

let computed_sum_rows relations (relation : relation) (goal : Checked.goal)
    substitution =
  let* enumeration_name =
    match relation.computed with
    | Some (Computed_sum_assets enumeration) -> Ok enumeration
    | Some (Computed_validity_strict_before _) | None ->
        error "CLOG-E2617" goal.span
          (Printf.sprintf "`%s` is not a computed sum relation" relation.declaration.name)
  in
  let* enumeration =
    match declaration_for_relation relations enumeration_name with
    | Some enumeration -> Ok enumeration
    | None ->
        error "CLOG-E2614" goal.span
          (Printf.sprintf
             "computed sum relation `%s` refers to unknown enumeration `%s`"
             relation.declaration.name enumeration_name)
  in
  let* key =
    computed_in_key relation.declaration.arguments goal.atom.arguments
      substitution goal
  in
  let key_width = List.length key in
  let rec walk total = function
    | [] -> Ok total
    | (row : row) :: rest ->
        let* () =
          validate_tuple enumeration.declaration goal.span "enumeration row"
            row.values
        in
        if List.length row.values <> key_width + 1 then
          error "CLOG-E2617" goal.span
            (Printf.sprintf
               "enumeration `%s` row shape does not match the summed key of `%s`"
               enumeration_name relation.declaration.name)
        else
          match List.rev row.values with
          | Fact_catalog.Integer quantity :: prefix_rev ->
              if tuple_equal (List.rev prefix_rev) key then
                walk (Z.add total quantity) rest
              else walk total rest
          | _ ->
              error "CLOG-E2617" goal.span
                (Printf.sprintf
                   "enumeration `%s` quantity column is not a tagged Integer"
                   enumeration_name)
  in
  let* total = walk Z.zero enumeration.rows in
  let name = relation.declaration.name in
  let values = key @ [ Fact_catalog.Integer total ] in
  let computed_row : row =
    { id =
        Printf.sprintf "computed:%s:key=%s:total=%s" name
          (Fact_catalog.string_of_tuple key) (Z.to_string total);
      predicate = name;
      values;
      proof =
        Computed_sum
          { relation = name; enumeration = enumeration_name; key; total };
      discarded_derivations = [];
    }
  in
  Ok [ computed_row ]

(* T-L (gap-closure 2026-10-03): the strict upper-bound fence is evaluated
   at call time from the captured interval bound. [None] — the infinite
   upper bound — yields no solution for ANY bound: the fence is FALSE,
   fail-closed (never wall-clock, never a sentinel). [Some u] — the finite
   closed bound "valid through u" — yields exactly one semidet solution
   for ground bound [t] exactly when [u < t] (strictly before t; at
   [u = t] the fence fails — the one-tick corner this relation pins).
   The synthetic row's provenance is [Validity_strict_before]: derived
   evidence naming the fence, the ground bound, and the finite upper. *)
let validity_strict_before_rows (relation : relation) (goal : Checked.goal)
    substitution upper =
  let* key =
    computed_in_key relation.declaration.arguments goal.atom.arguments
      substitution goal
  in
  let name = relation.declaration.name in
  match key with
  | [ Fact_catalog.Integer bound ] -> (
      match upper with
      | None -> Ok []
      | Some upper when Z.compare upper bound < 0 ->
          let computed_row : row =
            { id =
                Printf.sprintf "computed:%s:bound=%s:upper=%s" name
                  (Z.to_string bound) (Z.to_string upper);
              predicate = name;
              values = key;
              proof =
                Validity_strict_before
                  { relation = name; bound; upper };
              discarded_derivations = [];
            }
          in
          Ok [ computed_row ]
      | Some _upper -> Ok [])
  | values ->
      error "CLOG-E2617" goal.span
        (Printf.sprintf
           "computed fence `%s` key %s is not a single ground Integer bound"
           name (Fact_catalog.string_of_tuple values))

(* The one dispatch seam for computed relations: sums walk their enumeration
   table; the validity fence reads its captured interval bound. *)
let computed_rows relations (relation : relation) (goal : Checked.goal)
    substitution =
  match relation.computed with
  | Some (Computed_sum_assets _) ->
      computed_sum_rows relations relation goal substitution
  | Some (Computed_validity_strict_before upper) ->
      validity_strict_before_rows relation goal substitution upper
  | None ->
      error "CLOG-E2617" goal.span
        (Printf.sprintf "`%s` is not a computed relation" relation.declaration.name)

let execute_rule analysis relations (rule : Planner.rule_plan) =
  let* head_relation =
    match declaration_for_relation relations rule.head.predicate with
    | Some relation -> Ok relation
    | None ->
        error "CLOG-E2614" rule.head.span
          (Printf.sprintf "rule head refers to unknown relation `%s`" rule.head.predicate)
  in
  let scheduled =
    List.mapi (fun scheduled_index goal -> (scheduled_index, goal)) rule.goals
  in
  let comparison_row_id (check : comparison_check) =
    Printf.sprintf "comparison:%s:left=%s:right=%s:source=%d"
      (Syntax.string_of_comparison_operator check.operator)
      (Z.to_string check.left) (Z.to_string check.right) check.source_index
  in
  let rec goal_steps states comparisons arithmetics = function
    | [] -> Ok (states, List.rev comparisons, List.rev arithmetics)
    | (scheduled_index, (goal : Planner.scheduled_goal)) :: rest ->
        let rec states_for acc comparisons arithmetics = function
          | [] -> Ok (List.rev acc, comparisons, arithmetics)
          | (substitution, witnesses) :: remaining ->
              let* () =
                ensure_binding_state goal.goal.span "before goal" goal.binding_before substitution
              in
              match goal.comparison_evidence, goal.arithmetic_evidence with
              | Some _, _ ->
                  let* check = evaluate_comparison substitution goal in
                  if not check.passed then
                    states_for acc (check :: comparisons) arithmetics remaining
                  else
                    let* () =
                      ensure_binding_state goal.goal.span "after comparison"
                        goal.binding_after substitution
                    in
                    let witness =
                      {
                        scheduled_index;
                        source_index = goal.source_index;
                        goal_span = goal.goal.span;
                        predicate = "<comparison>";
                        row_id = comparison_row_id check;
                        proof =
                          Rule_application
                            {
                              predicate = "<comparison>";
                              rule_span = check.comparison_span;
                              goals = [];
                            };
                        count_observation = None;
                        comparison_observation = Some check;
                        arithmetic_observation = None;
                      }
                    in
                    states_for ((substitution, witness :: witnesses) :: acc)
                      (check :: comparisons) arithmetics remaining
              | None, Some _ ->
                  (* M-L: a planner-certified mul/div/mod evaluation goal. It
                     always succeeds or fails the whole execution (CLOG-E2918
                     on a zero divisor); on success it binds its fresh result
                     variable exactly as the planner's binding_after says. *)
                  let* () =
                    ensure_binding_state goal.goal.span "before arithmetic"
                      goal.binding_before substitution
                  in
                  let* check = evaluate_arithmetic substitution goal in
                  let next_substitution =
                    bind check.result_name (Fact_catalog.Integer check.result)
                      substitution
                  in
                  let* () =
                    ensure_binding_state goal.goal.span "after arithmetic"
                      goal.binding_after next_substitution
                  in
                  let witness =
                    {
                      scheduled_index;
                      source_index = goal.source_index;
                      goal_span = goal.goal.span;
                      predicate = "<arithmetic>";
                      row_id = arithmetic_row_id check;
                      proof =
                        Rule_application
                          {
                            predicate = "<arithmetic>";
                            rule_span = check.arithmetic_span;
                            goals = [];
                          };
                      count_observation = None;
                      comparison_observation = None;
                      arithmetic_observation = Some check;
                    }
                  in
                  states_for
                    ((next_substitution, witness :: witnesses) :: acc)
                    comparisons (check :: arithmetics)
                    remaining
              | None, None ->
                  let* relation =
                    match declaration_for_relation relations goal.goal.atom.predicate with
                    | Some relation -> Ok relation
                    | None ->
                        error "CLOG-E2614" goal.goal.span
                          (Printf.sprintf "goal refers to unknown relation `%s`"
                             goal.goal.atom.predicate)
                  in
                  if goal.goal.negated then
                    let* grounded_tuple =
                      ground_goal_tuple substitution goal.goal relation.declaration
                    in
                    let* caller_plan =
                      match plan_for analysis rule.head.predicate with
                      | Some plan -> Ok plan
                      | None ->
                          error "CLOG-E2617" rule.head.span
                            "negative rule caller has no authoritative predicate plan"
                    in
                    let* callee_plan =
                      match plan_for analysis goal.goal.atom.predicate with
                      | Some plan -> Ok plan
                      | None ->
                          error "CLOG-E2617" goal.goal.span
                            "negative goal callee has no authoritative predicate plan"
                    in
                    let* () =
                      if goal.aggregate_evidence = None
                         && goal.comparison_evidence = None
                         && goal.goal.aggregate = None
                         && goal.goal.comparison = None
                         && caller_plan.stratum > callee_plan.stratum
                         && Z.sign callee_plan.finite_bound >= 0
                      then Ok ()
                      else
                        error "CLOG-E2617" goal.goal.span
                          "negative goal is not a planner-certified ground lower-stratum call"
                    in
                    let* matched, inspected_row_ids =
                      negative_inspection relation.declaration goal.goal.span
                        grounded_tuple relation
                    in
                    let* () =
                      ensure_binding_state goal.goal.span "after negative goal"
                        goal.binding_after substitution
                    in
                    if matched then states_for acc comparisons arithmetics remaining
                    else
                      let absence_proof =
                        Negative_absence
                          {
                            predicate = goal.goal.atom.predicate;
                            grounded_tuple;
                            source_index = goal.source_index;
                            scheduled_index;
                            goal_span = goal.goal.span;
                            finite_bound = callee_plan.finite_bound;
                            caller_stratum = caller_plan.stratum;
                            callee_stratum = callee_plan.stratum;
                            inspected_row_ids;
                          }
                      in
                      let witness =
                        {
                          scheduled_index;
                          source_index = goal.source_index;
                          goal_span = goal.goal.span;
                          predicate = goal.goal.atom.predicate;
                          row_id =
                            Printf.sprintf "absence:%s:tuple=%s"
                              goal.goal.atom.predicate
                              (Fact_catalog.string_of_tuple grounded_tuple);
                          proof = absence_proof;
                          count_observation = None;
                          comparison_observation = None;
                          arithmetic_observation = None;
                        }
                      in
                      states_for ((substitution, witness :: witnesses) :: acc)
                        comparisons arithmetics remaining
                  else
                    let* candidate_rows =
                      match relation.computed with
                      | Some _ -> computed_rows relations relation goal.goal substitution
                      | None -> Ok relation.rows
                    in
                    let rec rows_for matches = function
                      | [] -> Ok (List.rev matches)
                      | (row : row) :: rows ->
                          let* unified =
                            unify_goal relation.declaration goal.goal row substitution
                          in
                          (match unified with
                           | None -> rows_for matches rows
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
                                   count_observation = None;
                                   comparison_observation = None;
                                   arithmetic_observation = None;
                                 }
                               in
                               rows_for ((substitution, witness :: witnesses) :: matches) rows)
                    in
                    let* matched = rows_for [] candidate_rows in
                    states_for (List.rev_append matched acc) comparisons
                      arithmetics remaining
        in
        let* next, goal_comparisons, goal_arithmetics = states_for [] [] [] states in
        goal_steps next
          (List.rev_append goal_comparisons comparisons)
          (List.rev_append goal_arithmetics arithmetics)
          rest
  in
  let* states, comparisons, arithmetics = goal_steps [ ([], []) ] [] [] scheduled in
  let rec derivations acc = function
    | [] -> Ok (List.rev acc)
    | (substitution, witnesses) :: rest ->
        let expected_after =
          match List.rev rule.goals with
          | [] -> []
          | goal :: _ -> goal.binding_after
        in
        let* () = ensure_binding_state rule.head.span "after goals" expected_after substitution in
        let rec head_values values = function
          | [] -> Ok (List.rev values)
          | term :: terms ->
              let* value = head_value substitution term in
              head_values (value :: values) terms
        in
        let* values = head_values [] rule.head.arguments in
        let* () =
          validate_tuple ~code:"CLOG-E2613" head_relation.declaration rule.head.span
            "rule head tuple" values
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
  let* derivations = derivations [] states in
  Ok (derivations, comparisons, arithmetics)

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
             (fun ((left_rule, left_plan) : Planner.rule_plan * Planner.predicate_plan)
                  ((right_rule, right_plan) : Planner.rule_plan * Planner.predicate_plan) ->
               let stratum = Int.compare left_plan.stratum right_plan.stratum in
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
              (Printf.sprintf "planner has no predicate plan for `%s`" rule.head.predicate))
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
  | Source_fact _ | External_signatory _ | External_typed _ | Negative_absence _
  | Computed_sum _ | Validity_strict_before _ -> None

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
          (Printf.sprintf "cannot add row to unknown relation `%s`" rule.head.predicate)
  in
  let* () =
    validate_tuple ~code:"CLOG-E2613" relation.declaration rule.head.span
      "rule head tuple" derivation.values
  in
  match List.find_opt (fun (row : row) -> tuple_equal row.values derivation.values) relation.rows with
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
            || List.exists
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
                        discarded_derivations = row.discarded_derivations @ [ derivation.proof ];
                      }
                    else row)
                  relation.rows
              in
              Ok { relation with rows })
            relations
        in
        Ok (relations, false)

let run_rules analysis relations rules =
  let stratum_of_rule (rule : Planner.rule_plan) =
    match plan_for analysis rule.head.predicate with
    | Some predicate -> Ok predicate.stratum
    | None ->
        error "CLOG-E2614" rule.head.span
          (Printf.sprintf "planner has no predicate plan for `%s`" rule.head.predicate)
  in
  let add_to_group stratum rule groups =
    let rec loop before = function
      | [] -> Ok (List.rev_append before [ (stratum, [ rule ]) ])
      | ((group_stratum, group_rules) as group) :: rest ->
          if group_stratum = stratum then
            Ok
              (List.rev_append before
                 ((group_stratum, group_rules @ [ rule ]) :: rest))
          else loop (group :: before) rest
    in
    loop [] groups
  in
  let rec group_rules groups = function
    | [] -> Ok groups
    | (rule : Planner.rule_plan) :: rest ->
        let* stratum = stratum_of_rule rule in
        let* groups = add_to_group stratum rule groups in
        group_rules groups rest
  in
  let* grouped = group_rules [] rules in
  let grouped =
    List.sort
      (fun (left_stratum, _) (right_stratum, _) -> Int.compare left_stratum right_stratum)
      grouped
  in
  let rec run_strata relations comparisons arithmetics = function
    | [] -> Ok (relations, comparisons, arithmetics)
    | (_stratum, stratum_rules) :: rest ->
        let rec pass relations comparisons arithmetics =
          let rec one_rule relations new_row comparisons arithmetics = function
            | [] ->
                if new_row then pass relations comparisons arithmetics
                else Ok (relations, comparisons, arithmetics)
            | rule :: remaining ->
                let* derivations, rule_comparisons, rule_arithmetics =
                  execute_rule analysis relations rule
                in
                let comparisons = List.rev_append rule_comparisons comparisons in
                let arithmetics = List.rev_append rule_arithmetics arithmetics in
                let rec one_derivation relations new_row = function
                  | [] -> one_rule relations new_row comparisons arithmetics remaining
                  | derivation :: derivations ->
                      let* relations, derived =
                        add_derivation analysis relations rule derivation
                      in
                      one_derivation relations (new_row || derived) derivations
                in
                one_derivation relations new_row derivations
          in
          one_rule relations false comparisons arithmetics stratum_rules
        in
        let* relations, comparisons, arithmetics = pass relations comparisons arithmetics in
        run_strata relations comparisons arithmetics rest
  in
  run_strata relations [] [] grouped
