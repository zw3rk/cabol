let ( let* ) result f = match result with Ok value -> f value | Error _ as error -> error

type relation_kind = Tx_signatory

type error = {
  code : string;
  span : Syntax.span;
  message : string;
}

type reserved_declaration = {
  kind : relation_kind;
  declaration : Checked.declaration;
}

type external_origin = {
  relation : relation_kind;
  fixture_index : Z.t;
  opaque_value : Cabol_kernel.Types.Pub_key_hash.t;
}

type external_row = {
  id : string;
  value : Fact_catalog.value;
  origin : external_origin;
}

type external_duplicate = {
  origin : external_origin;
  retained_row_id : string;
}

type external_relation = {
  kind : relation_kind;
  finite_bound : Z.t;
  source_occurrence_count : Z.t;
  admitted_count : Z.t;
  rows : external_row list;
  duplicates : external_duplicate list;
}

type semantic_status = Supported | Deferred

type limitations = {
  tx_signatory_fixture_row_identity : semantic_status;
  duplicate_rule_derivation_analysis : semantic_status;
  script_context_data_decoding : semantic_status;
  rule_query_execution : semantic_status;
  residual_uplc_lowering : semantic_status;
  determinism_solution_validation : semantic_status;
}

type t = {
  checked_program : Checked.program;
  planner : Planner.t;
  reserved : reserved_declaration;
  signatories : external_relation;
  limitations : limitations;
}

let kind_name = function Tx_signatory -> "tx_signatory"

let format_error error =
  Printf.sprintf "%s: %s: %s" error.code
    (Syntax.string_of_span error.span) error.message

let default_span =
  {
    Syntax.start_pos = { filename = "<cardano-relations>"; line = 1; column = 1 };
    end_pos = { filename = "<cardano-relations>"; line = 1; column = 1 };
  }

let error code span message = Error { code; span; message }

let declaration_span (program : Checked.program) =
  match program with
  | (statement : Checked.statement) :: _ -> statement.span
  | [] -> default_span

let find_declarations program =
  List.filter_map
    (fun (statement : Checked.statement) ->
      match statement.form with
      | Checked.Predicate declaration -> Some declaration
      | Checked.Fact _ | Checked.Rule _ | Checked.Query _ -> None)
    program

let syntax_type_equal checked source =
  match (checked, source) with
  | Checked.Integer, Syntax.Integer -> true
  | Checked.String, Syntax.String -> true
  | Checked.Named checked, Syntax.Named source -> String.equal checked source
  | Checked.Integer, (Syntax.String | Syntax.Named _)
  | Checked.String, (Syntax.Integer | Syntax.Named _)
  | Checked.Named _, (Syntax.Integer | Syntax.String) ->
      false

let syntax_mode_equal checked source =
  match (checked, source) with
  | Checked.In, Syntax.In | Checked.Out, Syntax.Out -> true
  | Checked.In, Syntax.Out | Checked.Out, Syntax.In -> false

let syntax_determinism_equal checked source =
  match (checked, source) with
  | Checked.Det, Syntax.Det
  | Checked.Semidet, Syntax.Semidet
  | Checked.Multi, Syntax.Multi
  | Checked.Nondet, Syntax.Nondet ->
      true
  | Checked.Det, (Syntax.Semidet | Syntax.Multi | Syntax.Nondet)
  | Checked.Semidet, (Syntax.Det | Syntax.Multi | Syntax.Nondet)
  | Checked.Multi, (Syntax.Det | Syntax.Semidet | Syntax.Nondet)
  | Checked.Nondet, (Syntax.Det | Syntax.Semidet | Syntax.Multi) ->
      false

let syntax_multiplicity_equal checked source =
  match (checked, source) with
  | Checked.Set, None -> true
  | Checked.Bag, Some { Syntax.node = Syntax.Bag; _ } -> true
  | Checked.Set, Some _ | Checked.Bag, None -> false

let registry_consistency_error span message =
  Some (error "CLOG-E2509" span message)

let validate_source_consistency (declaration : Checked.declaration) =
  let source_decl : Syntax.predicate_decl = declaration.source in
  if not (String.equal declaration.name source_decl.name.node)
     || not (String.equal source_decl.name.node "tx_signatory")
  then
    registry_consistency_error source_decl.name.span
      "checked reserved declaration name does not match source declaration"
  else if
    List.length declaration.arguments <> List.length source_decl.arguments
  then
    registry_consistency_error source_decl.name.span
      "checked reserved declaration arity does not match source declaration"
  else
    let rec check_arguments
        (checked : Checked.declaration_argument list)
        (source : Syntax.argument Syntax.located list) =
      match (checked, source) with
      | [], [] -> None
      | argument :: checked_rest, source_argument :: source_rest ->
          if
            not
              (syntax_type_equal argument.typ argument.source.typ.node)
          then
            registry_consistency_error argument.source.typ.span
              "checked reserved argument type does not match its source metadata"
          else if
            not
              (syntax_mode_equal argument.mode argument.source.mode.node)
          then
            registry_consistency_error argument.source.mode.span
              "checked reserved argument mode does not match its source metadata"
          else if
            not
              (syntax_type_equal argument.typ source_argument.node.typ.node)
          then
            registry_consistency_error source_argument.node.typ.span
              "checked reserved declaration type does not match source declaration"
          else if
            not
              (syntax_mode_equal argument.mode source_argument.node.mode.node)
          then
            registry_consistency_error source_argument.node.mode.span
              "checked reserved declaration mode does not match source declaration"
          else check_arguments checked_rest source_rest
      | _ ->
          registry_consistency_error           source_decl.name.span
            "checked reserved declaration arguments are internally inconsistent"
    in
    match check_arguments declaration.arguments source_decl.arguments with
    | Some error -> Some error
    | None when
        not
          (syntax_determinism_equal declaration.determinism
          source_decl.determinism.node) ->
        registry_consistency_error source_decl.determinism.span
          "checked reserved declaration determinism does not match source declaration"
    | None when
        not
          (syntax_multiplicity_equal declaration.multiplicity
          source_decl.multiplicity) ->
        let span =
          match source_decl.multiplicity with
          | Some multiplicity -> multiplicity.span
          | None -> source_decl.name.span
        in
        registry_consistency_error span
          "checked reserved declaration multiplicity does not match source declaration"
    | None -> None

let validate_declaration (declaration : Checked.declaration) =
  let source : Syntax.predicate_decl = declaration.source in
  match validate_source_consistency declaration with
  | Some consistency_error -> Some consistency_error
  | None ->
      match declaration.arguments with
      | [ argument ] ->
          if argument.typ <> Checked.Named "payment_key_hash" then
            Some
              (error "CLOG-E2504" argument.source.typ.span
                 "tx_signatory requires the nominal type `payment_key_hash`")
          else if argument.mode <> Checked.Out then
            Some
              (error "CLOG-E2505" argument.source.mode.span
                 "tx_signatory requires an `out` argument")
          else if declaration.determinism <> Checked.Nondet then
            Some
              (error "CLOG-E2506" source.determinism.span
                 "tx_signatory requires `nondet` determinism")
          else if declaration.multiplicity <> Checked.Set then
            let span =
              match source.multiplicity with
              | Some multiplicity -> multiplicity.span
              | None -> source.name.span
            in
            Some
              (error "CLOG-E2507" span
                 "tx_signatory does not permit bag multiplicity")
          else None
      | _ ->
          Some
            (error "CLOG-E2503" source.name.span
               "tx_signatory requires exactly one argument")

let atom_defines_reserved (atom : Checked.atom) =
  String.equal atom.predicate "tx_signatory"
  || String.equal atom.source.predicate.node "tx_signatory"

let source_defines_reserved program =
  List.find_map
    (fun (statement : Checked.statement) ->
      match statement.form with
      | Checked.Fact atom when atom_defines_reserved atom ->
          Some (atom.source.predicate.span, "source Fact")
      | Checked.Rule rule when atom_defines_reserved rule.head ->
          Some (rule.head.source.predicate.span, "source Rule head")
      | Checked.Predicate _ | Checked.Fact _ | Checked.Rule _ | Checked.Query _ ->
          None)
    program

let validate_checked_program (program : Checked.program) =
  match source_defines_reserved program with
  | Some (span, source_kind) ->
      error "CLOG-E2508" span
        (Printf.sprintf "%s cannot define reserved relation `tx_signatory`"
           source_kind)
  | None ->
      let declarations = find_declarations program in
      let reserved =
        List.filter
          (fun declaration ->
            String.equal declaration.Checked.name "tx_signatory")
          declarations
      in
      match reserved with
      | [] ->
          error "CLOG-E2501" (declaration_span program)
            "missing exact lower-case `tx_signatory` declaration"
      | _first :: duplicate :: _ ->
          error "CLOG-E2502" duplicate.Checked.span
            "duplicate checked `tx_signatory` declarations"
      | [ declaration ] -> (
          match validate_declaration declaration with
          | Some error -> error
          | None -> Ok { kind = Tx_signatory; declaration })

let convert_planner_error (error : Planner.error) =
  { code = error.code; span = error.span; message = error.message }

let value_for value =
  Fact_catalog.Named
    {
      type_name = "payment_key_hash";
      atom = Cabol_kernel.Types.Pub_key_hash.to_string value;
    }

(* [string_of_value] uses hex-tagged nominal atoms, so this fixture-index/value
   ID is collision-safe without an extra hash. *)
let external_id index value =
  Printf.sprintf "external:%s:index=%s:value=%s" (kind_name Tx_signatory)
    (Z.to_string index) (Fact_catalog.string_of_value value)

let materialize ~span ~finite_bound values =
  let rec loop index admitted_count rows duplicates retained = function
    | [] ->
        Ok
          {
            kind = Tx_signatory;
            finite_bound;
            source_occurrence_count = index;
            admitted_count;
            rows = List.rev rows;
            duplicates = List.rev duplicates;
          }
    | opaque_value :: rest ->
        let occurrence_count = Z.add index Z.one in
        if Z.compare occurrence_count finite_bound > 0 then
          error "CLOG-E2511" span
            (Printf.sprintf
               "tx_signatory fixture index %s exceeds finite bound %s"
               (Z.to_string index) (Z.to_string finite_bound))
        else
          let origin =
            { relation = Tx_signatory; fixture_index = index; opaque_value }
          in
          let value = value_for opaque_value in
          let row_id = external_id index value in
          match
            List.find_opt
              (fun (retained_value, _retained_row_id) ->
                Cabol_kernel.Types.Pub_key_hash.equal retained_value opaque_value)
              retained
          with
          | Some (_retained_value, retained_row_id) ->
              loop (Z.add index Z.one) admitted_count rows
                ({ origin; retained_row_id } :: duplicates) retained rest
          | None ->
              loop (Z.add index Z.one) (Z.add admitted_count Z.one)
                ({ id = row_id; value; origin } :: rows)
                duplicates
                ((opaque_value, row_id) :: retained)
                rest
  in
  loop Z.zero Z.zero [] [] [] values

let analyze_source ?(filename = "<string>") ~bounds ~signatories source =
  match Syntax.parse ~filename source with
  | Error parse_error ->
      error "CLOG-E2100" parse_error.span parse_error.message
  | Ok syntax_program ->
      let* checked_program =
        match Checked.check_declarative_program syntax_program with
        | Ok checked_program -> Ok checked_program
        | Error checked_error ->
            error checked_error.code checked_error.span checked_error.message
      in
      let* reserved = validate_checked_program checked_program in
      let* planner =
        match Planner.plan ~bounds checked_program with
        | Ok planner -> Ok planner
        | Error planner_error -> Error (convert_planner_error planner_error)
      in
      let* predicate =
        match
          List.find_opt
            (fun predicate ->
              String.equal predicate.Planner.name "tx_signatory")
            planner.predicates
        with
        | Some predicate -> Ok predicate
        | None ->
            error "CLOG-E2510" reserved.declaration.span
              "planner did not produce tx_signatory"
      in
      let* signatories =
        materialize ~span:reserved.declaration.span
          ~finite_bound:predicate.finite_bound signatories
      in
      Ok
        {
          checked_program;
          planner;
          reserved;
          signatories;
          limitations =
            {
              tx_signatory_fixture_row_identity = Supported;
              duplicate_rule_derivation_analysis = Deferred;
              script_context_data_decoding = Deferred;
              rule_query_execution = Deferred;
              residual_uplc_lowering = Deferred;
              determinism_solution_validation = Deferred;
            };
        }

let status_name = function Supported -> "Supported" | Deferred -> "Deferred"

let explain relation =
  let planner = Planner.explain relation.planner in
  let external_relation = relation.signatories in
  let row_lines =
    List.map
      (fun row ->
        Printf.sprintf
          "external ledger-origin fixture row id=%s index=%s value=%s"
          row.id (Z.to_string row.origin.fixture_index)
          (Fact_catalog.string_of_value row.value))
      external_relation.rows
  in
  let duplicate_lines =
    List.map
      (fun duplicate ->
        Printf.sprintf
          "external ledger-origin duplicate index=%s value=%s retained=%s"
          (Z.to_string duplicate.origin.fixture_index)
          (Fact_catalog.string_of_value (value_for duplicate.origin.opaque_value))
          duplicate.retained_row_id)
      external_relation.duplicates
  in
  String.concat "\n"
    ([
      planner;
      "Cardano relations C4a";
      "source Fact_catalog: tx_signatory remains source-only; external rows are not forged facts";
      Printf.sprintf
        "external ledger-origin fixture relation tx_signatory bound=%s source_occurrences=%s admitted=%s"
        (Z.to_string external_relation.finite_bound)
        (Z.to_string external_relation.source_occurrence_count)
        (Z.to_string external_relation.admitted_count);
      "fixture-row identity Supported only unchanged fixture";
      "ScriptContext decoding Deferred";
      "rule execution Deferred";
      "query execution Deferred";
      "validator decision Deferred";
      "residual/UPLC lowering Deferred";
      "determinism/solution validation Deferred";
      "duplicate rule derivation analysis Deferred";
      "bag and det remain declaration metadata; no semantic overclaim";
      "broad Planner ledger/stable identity unchanged/deferred";
      Printf.sprintf "limitation tx_signatory_fixture_row_identity=%s"
        (status_name relation.limitations.tx_signatory_fixture_row_identity);
      Printf.sprintf "limitation duplicate_rule_derivation_analysis=%s"
        (status_name relation.limitations.duplicate_rule_derivation_analysis);
      Printf.sprintf "limitation script_context_data_decoding=%s"
        (status_name relation.limitations.script_context_data_decoding);
      Printf.sprintf "limitation rule_query_execution=%s"
        (status_name relation.limitations.rule_query_execution);
      Printf.sprintf "limitation residual_uplc_lowering=%s"
        (status_name relation.limitations.residual_uplc_lowering);
      Printf.sprintf "limitation determinism_solution_validation=%s"
        (status_name relation.limitations.determinism_solution_validation);
    ]
    @ row_lines @ duplicate_lines)

let string_of_error = format_error
