let ( let* ) result f = match result with Ok value -> f value | Error _ as error -> error

type relation_kind =
  | Tx_signatory
  | Tx_validity_lower
  | Tx_output
  | Tx_redeemer_int

let relation_name = function
  | Tx_signatory -> "tx_signatory"
  | Tx_validity_lower -> "tx_validity_lower"
  | Tx_output -> "tx_output"
  | Tx_redeemer_int -> "tx_redeemer_int"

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

type typed_external_origin = {
  relation : relation_kind;
  fixture_index : Z.t;
  fixture_values : Fact_catalog.tuple;
}

type typed_external_row = {
  id : string;
  values : Fact_catalog.tuple;
  origin : typed_external_origin;
}

type typed_external_duplicate = {
  origin : typed_external_origin;
  retained_row_id : string;
}

type typed_external_relation = {
  kind : relation_kind;
  finite_bound : Z.t;
  source_occurrence_count : Z.t;
  admitted_count : Z.t;
  rows : typed_external_row list;
  duplicates : typed_external_duplicate list;
}

type external_table =
  | Signatory_table of external_relation
  | Typed_table of typed_external_relation

type semantic_status = Supported | Deferred

type limitations = {
  tx_signatory_fixture_row_identity : semantic_status;
  tx_validity_lower_fixture_row_identity : semantic_status;
  tx_output_fixture_row_identity : semantic_status;
  tx_redeemer_int_fixture_row_identity : semantic_status;
  (* The reference model materializes tx_output with SET semantics (declared
     multiplicity is Set; duplicate identical tuples collapse to one row and
     keep duplicate provenance). Since the S1 migration's distinct-pair sum
     walk landed in the shared backend fragment (2026-08-22), the residual
     dedups byte-identical outputs the same way — model and chain agree on
     duplicate UTxOs, and this field reports Supported. *)
  tx_output_residual_sum_multiplicity : semantic_status;
  duplicate_rule_derivation_analysis : semantic_status;
  script_context_data_decoding : semantic_status;
  rule_query_execution : semantic_status;
  residual_uplc_lowering : semantic_status;
  determinism_solution_validation : semantic_status;
}

type t = {
  checked_program : Checked.program;
  planner : Planner.t;
  configured_bounds : Planner.finite_bound list;
  reserved : reserved_declaration;
  reserved_relations : reserved_declaration list;
  signatories : external_relation;
  validity_lower : typed_external_relation;
  outputs : typed_external_relation;
  redeemer_int : typed_external_relation;
  limitations : limitations;
}

type reserved_registry = {
  signatory : reserved_declaration;
  validity_lower : reserved_declaration option;
  output : reserved_declaration option;
  redeemer_int : reserved_declaration option;
  all : reserved_declaration list;
}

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

let reserved_kind name =
  if String.equal name "tx_signatory" then Some Tx_signatory
  else if String.equal name "tx_validity_lower" then Some Tx_validity_lower
  else if String.equal name "tx_output" then Some Tx_output
  else if String.equal name "tx_redeemer_int" then Some Tx_redeemer_int
  else None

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
  | Checked.Named _, (Syntax.Integer | Syntax.String) -> false

let syntax_mode_equal checked source =
  match (checked, source) with
  | Checked.In, Syntax.In | Checked.Out, Syntax.Out -> true
  | Checked.In, Syntax.Out | Checked.Out, Syntax.In -> false

let syntax_determinism_equal checked source =
  match (checked, source) with
  | Checked.Det, Syntax.Det
  | Checked.Semidet, Syntax.Semidet
  | Checked.Multi, Syntax.Multi
  | Checked.Nondet, Syntax.Nondet -> true
  | Checked.Det, (Syntax.Semidet | Syntax.Multi | Syntax.Nondet)
  | Checked.Semidet, (Syntax.Det | Syntax.Multi | Syntax.Nondet)
  | Checked.Multi, (Syntax.Det | Syntax.Semidet | Syntax.Nondet)
  | Checked.Nondet, (Syntax.Det | Syntax.Semidet | Syntax.Multi) -> false

let syntax_multiplicity_equal checked source =
  match (checked, source) with
  | Checked.Set, None -> true
  | Checked.Bag, Some { Syntax.node = Syntax.Bag; _ } -> true
  | Checked.Set, Some _ | Checked.Bag, None -> false

let registry_consistency_error span message =
  Some (error "CLOG-E2509" span message)

let validate_source_consistency kind (declaration : Checked.declaration) =
  let source_decl : Syntax.predicate_decl = declaration.source in
  let expected_name = relation_name kind in
  if not (String.equal declaration.name source_decl.name.node)
     || not (String.equal source_decl.name.node expected_name)
  then
    registry_consistency_error source_decl.name.span
      "checked reserved declaration name does not match source declaration"
  else if List.length declaration.arguments <> List.length source_decl.arguments then
    registry_consistency_error source_decl.name.span
      "checked reserved declaration arity does not match source declaration"
  else
    let rec check_arguments
        (checked : Checked.declaration_argument list)
        (source : Syntax.argument Syntax.located list) =
      match (checked, source) with
      | [], [] -> None
      | argument :: checked_rest, source_argument :: source_rest ->
          if not (syntax_type_equal argument.typ argument.source.typ.node) then
            registry_consistency_error argument.source.typ.span
              "checked reserved argument type does not match its source metadata"
          else if not (syntax_mode_equal argument.mode argument.source.mode.node) then
            registry_consistency_error argument.source.mode.span
              "checked reserved argument mode does not match its source metadata"
          else if not (syntax_type_equal argument.typ source_argument.node.typ.node) then
            registry_consistency_error source_argument.node.typ.span
              "checked reserved declaration type does not match source declaration"
          else if not (syntax_mode_equal argument.mode source_argument.node.mode.node) then
            registry_consistency_error source_argument.node.mode.span
              "checked reserved declaration mode does not match source declaration"
          else check_arguments checked_rest source_rest
      | _ ->
          registry_consistency_error source_decl.name.span
            "checked reserved declaration arguments are internally inconsistent"
    in
    match check_arguments declaration.arguments source_decl.arguments with
    | Some consistency_error -> Some consistency_error
    | None when
        not (syntax_determinism_equal declaration.determinism
               source_decl.determinism.node) ->
        registry_consistency_error source_decl.determinism.span
          "checked reserved declaration determinism does not match source declaration"
    | None when
        not (syntax_multiplicity_equal declaration.multiplicity
               source_decl.multiplicity) ->
        let span =
          match source_decl.multiplicity with
          | Some multiplicity -> multiplicity.span
          | None -> source_decl.name.span
        in
        registry_consistency_error span
          "checked reserved declaration multiplicity does not match source declaration"
    | None -> None

let expected_signature = function
  | Tx_signatory ->
      [ (Checked.Named "payment_key_hash", Checked.Out) ]
  | Tx_validity_lower -> [ (Checked.Integer, Checked.Out) ]
  | Tx_output ->
      [ (Checked.Named "payment_key_hash", Checked.Out);
        (Checked.Integer, Checked.Out) ]
  | Tx_redeemer_int -> [ (Checked.Integer, Checked.Out) ]

let validation_codes = function
  | Tx_signatory -> ("CLOG-E2503", "CLOG-E2504", "CLOG-E2505", "CLOG-E2506", "CLOG-E2507")
  | Tx_validity_lower -> ("CLOG-E2520", "CLOG-E2521", "CLOG-E2522", "CLOG-E2523", "CLOG-E2524")
  | Tx_output -> ("CLOG-E2530", "CLOG-E2531", "CLOG-E2532", "CLOG-E2533", "CLOG-E2534")
  | Tx_redeemer_int -> ("CLOG-E2540", "CLOG-E2541", "CLOG-E2542", "CLOG-E2543", "CLOG-E2544")

let validate_declaration kind (declaration : Checked.declaration) =
  match validate_source_consistency kind declaration with
  | Some consistency_error -> Some consistency_error
  | None ->
      let source : Syntax.predicate_decl = declaration.source in
      let arity_code, type_code, mode_code, determinism_code, bag_code =
        validation_codes kind
      in
      let expected = expected_signature kind in
      if List.length declaration.arguments <> List.length expected then
        Some
          (error arity_code source.name.span
             (Printf.sprintf "`%s` requires exactly %d argument%s"
                (relation_name kind) (List.length expected)
                (if List.length expected = 1 then "" else "s")))
      else
        let rec arguments index expected checked =
          match (expected, checked) with
          | [], [] -> None
          | (expected_type, expected_mode) :: expected_rest,
            (argument : Checked.declaration_argument) :: checked_rest ->
              if argument.typ <> expected_type then
                Some
                  (error type_code argument.source.typ.span
                     (Printf.sprintf
                        "%s argument %d requires type `%s`"
                        (relation_name kind) index
                        (Checked.string_of_typ expected_type)))
              else if argument.mode <> expected_mode then
                Some
                  (error mode_code argument.source.mode.span
                     (Printf.sprintf "%s argument %d requires `out`"
                        (relation_name kind) index))
              else arguments (index + 1) expected_rest checked_rest
          | _ -> Some (error arity_code source.name.span "reserved declaration arity is inconsistent")
        in
        match arguments 1 expected declaration.arguments with
        | Some argument_error -> Some argument_error
        | None when declaration.determinism <>
                         (match kind with
                         | Tx_validity_lower | Tx_redeemer_int -> Checked.Semidet
                         | Tx_signatory | Tx_output -> Checked.Nondet) ->
            let expected_name =
              match kind with
              | Tx_validity_lower | Tx_redeemer_int -> "semidet"
              | Tx_signatory | Tx_output -> "nondet"
            in
            Some
              (error determinism_code source.determinism.span
                 (Printf.sprintf "%s requires `%s` determinism"
                    (relation_name kind) expected_name))
        | None when declaration.multiplicity <> Checked.Set ->
            let span =
              match source.multiplicity with
              | Some multiplicity -> multiplicity.span
              | None -> source.name.span
            in
            Some
              (error bag_code span
                 (Printf.sprintf "%s does not permit bag multiplicity"
                    (relation_name kind)))
        | None -> None

let atom_defines_reserved (atom : Checked.atom) =
  match (reserved_kind atom.predicate, reserved_kind atom.source.predicate.node) with
  | Some _, _ | _, Some _ -> true
  | None, None -> false

let source_defines_reserved program =
  List.find_map
    (fun (statement : Checked.statement) ->
      match statement.form with
      | Checked.Fact atom when atom_defines_reserved atom ->
          Some (atom.source.predicate.span, "source Fact", atom.predicate)
      | Checked.Rule rule when atom_defines_reserved rule.head ->
          Some (rule.head.source.predicate.span, "source Rule head", rule.head.predicate)
      | Checked.Predicate _ | Checked.Fact _ | Checked.Rule _ | Checked.Query _ -> None)
    program

let source_syntax_defines_reserved (program : Syntax.program) =
  List.find_map
    (fun (statement : Syntax.statement Syntax.located) ->
      match statement.node with
      | Syntax.Fact atom when Option.is_some (reserved_kind atom.node.predicate.node) ->
          Some (atom.node.predicate.span, "source Fact", atom.node.predicate.node)
      | Syntax.Rule rule when Option.is_some (reserved_kind rule.head.node.predicate.node) ->
          Some (rule.head.node.predicate.span, "source Rule head", rule.head.node.predicate.node)
      | Syntax.Predicate _ | Syntax.Fact _ | Syntax.Rule _ | Syntax.Query _ -> None)
    program

let duplicate_code = function
  | Tx_signatory -> "CLOG-E2502"
  | Tx_validity_lower | Tx_output -> "CLOG-E2525"
  | Tx_redeemer_int -> "CLOG-E2545"

let validate_registry (program : Checked.program) =
  match source_defines_reserved program with
  | Some (span, source_kind, name) ->
      error "CLOG-E2508" span
        (Printf.sprintf "%s cannot define reserved relation `%s`" source_kind name)
  | None ->
      let declarations : (relation_kind * Checked.declaration) list =
        List.filter_map
          (fun declaration ->
            reserved_kind declaration.Checked.name
            |> Option.map (fun kind -> (kind, declaration)))
          (find_declarations program)
      in
      let rec check_unique (seen : (relation_kind * Checked.declaration) list) = function
        | [] -> Ok ()
        | (kind, (declaration : Checked.declaration)) :: rest ->
            if List.exists (fun (other, _) -> other = kind) seen then
              error (duplicate_code kind) declaration.Checked.span
                (Printf.sprintf "duplicate checked reserved `%s` declarations"
                   (relation_name kind))
            else check_unique ((kind, declaration) :: seen) rest
      in
      let* () = check_unique [] declarations in
      let find kind =
        List.find_map
          (fun (candidate, declaration) ->
            if candidate = kind then Some { kind; declaration } else None)
          declarations
      in
      match find Tx_signatory with
      | None ->
          error "CLOG-E2501" (declaration_span program)
            "missing exact lower-case `tx_signatory` declaration"
      | Some signatory ->
          let rec validate_all = function
            | [] -> Ok ()
            | (kind, declaration) :: rest ->
                (match validate_declaration kind declaration with
                | Some validation_error -> validation_error
                | None -> validate_all rest)
          in
          let* () = validate_all declarations in
          Ok
            {
              signatory;
              validity_lower = find Tx_validity_lower;
              output = find Tx_output;
              redeemer_int = find Tx_redeemer_int;
              all = List.map (fun (kind, declaration) -> { kind; declaration }) declarations;
            }

let validate_checked_program program =
  match validate_registry program with
  | Ok registry -> Ok registry.signatory
  | Error _ as error -> error

let convert_planner_error (error : Planner.error) =
  { code = error.code; span = error.span; message = error.message }

let value_for value =
  Fact_catalog.Named
    {
      type_name = "payment_key_hash";
      atom = Cabol_kernel.Types.Pub_key_hash.to_string value;
    }

let external_id kind index value =
  Printf.sprintf "external:%s:index=%s:value=%s" (relation_name kind)
    (Z.to_string index) (Fact_catalog.string_of_value value)

let materialize_signatories ~span ~finite_bound values :
    (external_relation, error) result =
  let rec loop index admitted_count (rows : external_row list)
      (duplicates : external_duplicate list)
      (retained : (Cabol_kernel.Types.Pub_key_hash.t * string) list) = function
    | [] ->
        let relation : external_relation =
          {
            kind = Tx_signatory;
            finite_bound;
            source_occurrence_count = index;
            admitted_count;
            rows = List.rev rows;
            duplicates = List.rev duplicates;
          }
        in
        Ok relation
    | opaque_value :: rest ->
        let occurrence_count = Z.add index Z.one in
        if Z.compare occurrence_count finite_bound > 0 then
          error "CLOG-E2511" span
            (Printf.sprintf
               "tx_signatory fixture index %s exceeds finite bound %s"
               (Z.to_string index) (Z.to_string finite_bound))
        else
          let origin = { relation = Tx_signatory; fixture_index = index; opaque_value } in
          let value = value_for opaque_value in
          let row_id = external_id Tx_signatory index value in
          match
            List.find_opt
              (fun (retained_value, _) ->
                Cabol_kernel.Types.Pub_key_hash.equal retained_value opaque_value)
              retained
          with
          | Some (_, retained_row_id) ->
              loop (Z.add index Z.one) admitted_count rows
                ({ origin; retained_row_id } :: duplicates) retained rest
          | None ->
              loop (Z.add index Z.one) (Z.add admitted_count Z.one)
                ({ id = row_id; value; origin } :: rows) duplicates
                ((opaque_value, row_id) :: retained) rest
  in
  loop Z.zero Z.zero [] [] [] values

let typed_external_id kind index values =
  Printf.sprintf "external:%s:index=%s:tuple=%s" (relation_name kind)
    (Z.to_string index) (Fact_catalog.string_of_tuple values)

let value_equal left right =
  match left, right with
  | Fact_catalog.Integer left, Fact_catalog.Integer right -> Z.equal left right
  | Fact_catalog.String left, Fact_catalog.String right -> String.equal left right
  | Fact_catalog.Named left, Fact_catalog.Named right ->
      String.equal left.type_name right.type_name
      && String.equal left.atom right.atom
  | Fact_catalog.Integer _, (Fact_catalog.String _ | Fact_catalog.Named _)
  | Fact_catalog.String _, (Fact_catalog.Integer _ | Fact_catalog.Named _)
  | Fact_catalog.Named _, (Fact_catalog.Integer _ | Fact_catalog.String _) ->
      false

let tuple_equal left right =
  List.length left = List.length right && List.for_all2 value_equal left right

let empty_typed_external_relation kind finite_bound =
  {
    kind;
    finite_bound;
    source_occurrence_count = Z.zero;
    admitted_count = Z.zero;
    rows = [];
    duplicates = [];
  }

let materialize_typed ~span ~kind ~finite_bound values :
    (typed_external_relation, error) result =
  let rec loop index admitted_count (rows : typed_external_row list)
      (duplicates : typed_external_duplicate list)
      (retained : (Fact_catalog.tuple * string) list) = function
    | [] ->
        let relation : typed_external_relation =
          {
            kind;
            finite_bound;
            source_occurrence_count = index;
            admitted_count;
            rows = List.rev rows;
            duplicates = List.rev duplicates;
          }
        in
        Ok relation
    | values :: rest ->
        let occurrence_count = Z.add index Z.one in
        if Z.compare occurrence_count finite_bound > 0 then
          error "CLOG-E2511" span
            (Printf.sprintf "%s fixture index %s exceeds finite bound %s"
               (relation_name kind) (Z.to_string index) (Z.to_string finite_bound))
        else
          let origin = { relation = kind; fixture_index = index; fixture_values = values } in
          let row_id = typed_external_id kind index values in
          match
            List.find_opt
              (fun (retained_values, _) -> tuple_equal retained_values values)
              retained
          with
          | Some (_, retained_row_id) ->
              loop (Z.add index Z.one) admitted_count rows
                ({ origin; retained_row_id } :: duplicates) retained rest
          | None ->
              loop (Z.add index Z.one) (Z.add admitted_count Z.one)
                ({ id = row_id; values; origin } :: rows) duplicates
                ((values, row_id) :: retained) rest
  in
  loop Z.zero Z.zero [] [] [] values

let planner_predicate (planner : Planner.t) kind span =
  match
    List.find_opt
      (fun (predicate : Planner.predicate_plan) ->
        String.equal predicate.name (relation_name kind))
      planner.predicates
  with
  | Some predicate -> Ok predicate
  | None ->
      error "CLOG-E2510" span
        (Printf.sprintf "planner did not produce `%s`" (relation_name kind))

let analyze_checked_impl ~bounds ?(signatories = []) ?validity_lower ?outputs
    ?redeemer_int checked_program =
          let* registry = validate_registry checked_program in
          let* () =
            match validity_lower, registry.validity_lower with
            | None, _ | Some _, Some _ -> Ok ()
            | Some _, None ->
                error "CLOG-E2512" (declaration_span checked_program)
                  "provided tx_validity_lower fixture has no exact declaration"
          in
          let* () =
            match outputs, registry.output with
            | None, _ | Some _, Some _ -> Ok ()
            | Some _, None ->
                error "CLOG-E2512" (declaration_span checked_program)
                  "provided tx_output fixture has no exact declaration"
          in
          let* () =
            match redeemer_int, registry.redeemer_int with
            | None, _ | Some _, Some _ -> Ok ()
            | Some _, None ->
                error "CLOG-E2546" (declaration_span checked_program)
                  "provided tx_redeemer_int fixture has no exact declaration"
          in
          let* planner =
            match Planner.plan ~bounds checked_program with
            | Ok planner -> Ok planner
            | Error planner_error -> Error (convert_planner_error planner_error)
          in
          let* signatory_plan =
            planner_predicate planner Tx_signatory registry.signatory.declaration.span
          in
          let* signatories =
            materialize_signatories ~span:registry.signatory.declaration.span
              ~finite_bound:signatory_plan.finite_bound signatories
          in
          let* validity_plan =
            match registry.validity_lower with
            | Some declaration ->
                planner_predicate planner Tx_validity_lower declaration.declaration.span
            | None -> Ok { Planner.name = relation_name Tx_validity_lower;
                           determinism = Checked.Semidet; multiplicity = Checked.Set;
                           source_occurrence_count = Z.zero; admitted_count = Z.zero;
                           scc_id = 0; stratum = 0; finite_bound = Z.zero;
                           recursion = Planner.Acyclic;
                           declaration_span = registry.signatory.declaration.span }
          in
          let* output_plan =
            match registry.output with
            | Some declaration -> planner_predicate planner Tx_output declaration.declaration.span
            | None -> Ok { Planner.name = relation_name Tx_output;
                           determinism = Checked.Nondet; multiplicity = Checked.Set;
                           source_occurrence_count = Z.zero; admitted_count = Z.zero;
                           scc_id = 0; stratum = 0; finite_bound = Z.zero;
                           recursion = Planner.Acyclic;
                           declaration_span = registry.signatory.declaration.span }
          in
          let* redeemer_int_plan =
            match registry.redeemer_int with
            | Some declaration ->
                planner_predicate planner Tx_redeemer_int declaration.declaration.span
            | None -> Ok { Planner.name = relation_name Tx_redeemer_int;
                           determinism = Checked.Semidet; multiplicity = Checked.Set;
                           source_occurrence_count = Z.zero; admitted_count = Z.zero;
                           scc_id = 0; stratum = 0; finite_bound = Z.zero;
                           recursion = Planner.Acyclic;
                           declaration_span = registry.signatory.declaration.span }
          in
          let validity_values =
            match validity_lower with
            | None -> []
            | Some value -> [ [ Fact_catalog.Integer value ] ]
          in
          let output_values =
            match outputs with
            | None -> []
            | Some values ->
                List.map
                  (fun (payment_key_hash, amount) ->
                    [ value_for payment_key_hash; Fact_catalog.Integer amount ])
                  values
          in
          let redeemer_int_values =
            match redeemer_int with
            | None -> []
            | Some value -> [ [ Fact_catalog.Integer value ] ]
          in
          let* validity_lower =
            match registry.validity_lower with
            | None -> Ok (empty_typed_external_relation Tx_validity_lower Z.zero)
            | Some declaration ->
                materialize_typed ~span:declaration.declaration.span
                  ~kind:Tx_validity_lower ~finite_bound:validity_plan.finite_bound
                  validity_values
          in
          let* outputs =
            match registry.output with
            | None -> Ok (empty_typed_external_relation Tx_output Z.zero)
            | Some declaration ->
                materialize_typed ~span:declaration.declaration.span
                  ~kind:Tx_output ~finite_bound:output_plan.finite_bound output_values
          in
          let* redeemer_int =
            match registry.redeemer_int with
            | None -> Ok (empty_typed_external_relation Tx_redeemer_int Z.zero)
            | Some declaration ->
                materialize_typed ~span:declaration.declaration.span
                  ~kind:Tx_redeemer_int ~finite_bound:redeemer_int_plan.finite_bound
                  redeemer_int_values
          in
          Ok
            {
              checked_program;
              planner;
              configured_bounds = bounds;
              reserved = registry.signatory;
              reserved_relations = registry.all;
              signatories;
              validity_lower;
              outputs;
              redeemer_int;
              limitations =
                {
                  tx_signatory_fixture_row_identity = Supported;
                  tx_validity_lower_fixture_row_identity = Supported;
                  tx_output_fixture_row_identity = Supported;
                  tx_redeemer_int_fixture_row_identity = Supported;
                  (* S1: the shared residual paid-value walk now dedups
                     byte-identical outputs (PEqualsData seen-list), matching
                     this model Set semantics. *)
                  tx_output_residual_sum_multiplicity = Supported;
                  duplicate_rule_derivation_analysis = Deferred;
                  script_context_data_decoding = Deferred;
                  rule_query_execution = Deferred;
                  residual_uplc_lowering = Deferred;
                  determinism_solution_validation = Deferred;
                };
            }

let analyze_source ?(filename = "<string>") ~bounds ?(signatories = [])
    ?validity_lower ?outputs ?redeemer_int source =
  match Cardalog_public_private.current () with
  | Some context ->
      analyze_checked_impl ~bounds ~signatories ?validity_lower ?outputs
        ?redeemer_int context.checked
  | None -> (
      match Syntax.parse ~filename source with
      | Error parse_error ->
          error "CLOG-E2100" parse_error.span parse_error.message
      | Ok syntax_program ->
      match source_syntax_defines_reserved syntax_program with
      | Some (span, source_kind, name) ->
          error "CLOG-E2508" span
            (Printf.sprintf "%s cannot define reserved relation `%s`" source_kind
               name)
      | None ->
          let* checked_program =
            match Checked.check_declarative_program syntax_program with
            | Ok checked_program -> Ok checked_program
            | Error checked_error ->
                error checked_error.code checked_error.span checked_error.message
          in
          analyze_checked_impl ~bounds ~signatories ?validity_lower ?outputs
            ?redeemer_int checked_program)

let ordered_raw ~span ~name ~source_occurrence_count entries =
  let entries = List.sort (fun (left, _) (right, _) -> Z.compare left right) entries in
  let rec loop expected acc = function
    | [] ->
        if Z.equal expected source_occurrence_count then Ok (List.rev acc)
        else
          error "CLOG-E2619" span
            (Printf.sprintf "%s raw origin count is inconsistent" name)
    | (index, value) :: rest when Z.equal index expected ->
        loop (Z.add expected Z.one) (value :: acc) rest
    | (index, _) :: _ ->
        error "CLOG-E2619" span
          (Printf.sprintf
             "%s raw origins are not an exact zero-based sequence at index %s"
             name (Z.to_string index))
  in
  loop Z.zero [] entries

let raw_count entries =
  List.fold_left (fun count _ -> Z.add count Z.one) Z.zero entries

let validate_raw_bound ~span ~name ~finite_bound entries =
  let count = raw_count entries in
  if Z.compare count finite_bound > 0 then
    error "CLOG-E2618" span
      (Printf.sprintf "%s raw occurrence count %s exceeds finite bound %s"
         name (Z.to_string count) (Z.to_string finite_bound))
  else Ok ()

let typed_tuple_matches kind = function
  | [ Fact_catalog.Integer _ ] when kind = Tx_validity_lower -> true
  | [ Fact_catalog.Integer _ ] when kind = Tx_redeemer_int -> true
  | [ Fact_catalog.Named { type_name; _ }; Fact_catalog.Integer _ ]
    when kind = Tx_output -> String.equal type_name "payment_key_hash"
  | _ -> false

let validate_external_tables analysis =
  let span = declaration_span analysis.checked_program in
  let* registry = validate_registry analysis.checked_program in
  let* () =
    let valid_origin (origin : external_origin) = origin.relation = Tx_signatory in
    if List.for_all (fun (row : external_row) -> valid_origin row.origin)
         analysis.signatories.rows
       && List.for_all
            (fun (duplicate : external_duplicate) -> valid_origin duplicate.origin)
            analysis.signatories.duplicates
    then Ok ()
    else
      error "CLOG-E2619" registry.signatory.declaration.span
        "tx_signatory external provenance has the wrong relation tag"
  in
  let* () =
    if analysis.reserved = registry.signatory
       && analysis.reserved_relations = registry.all
    then Ok ()
    else
      error "CLOG-E2619" span
        "reserved-relation registry does not match checked declarations"
  in
  let* signatory_plan =
    planner_predicate analysis.planner Tx_signatory
      registry.signatory.declaration.span
  in
  let signatory_entries =
    List.map
      (fun (row : external_row) ->
        row.origin.fixture_index, row.origin.opaque_value)
      analysis.signatories.rows
    @ List.map
        (fun (duplicate : external_duplicate) ->
          duplicate.origin.fixture_index, duplicate.origin.opaque_value)
        analysis.signatories.duplicates
  in
  let* () =
    validate_raw_bound ~span:registry.signatory.declaration.span
      ~name:"tx_signatory" ~finite_bound:signatory_plan.finite_bound
      signatory_entries
  in
  let* signatory_raw =
    ordered_raw ~span:registry.signatory.declaration.span ~name:"tx_signatory"
      ~source_occurrence_count:analysis.signatories.source_occurrence_count
      signatory_entries
  in
  let* expected_signatories =
    materialize_signatories ~span:registry.signatory.declaration.span
      ~finite_bound:signatory_plan.finite_bound signatory_raw
  in
  let* () =
    if
      List.exists
        (fun (row : external_row) ->
          match row.value with
          | Fact_catalog.Named { type_name; _ } ->
              not (String.equal type_name "payment_key_hash")
          | Fact_catalog.Integer _ | Fact_catalog.String _ -> true)
        analysis.signatories.rows
    then
      error "CLOG-E2610" registry.signatory.declaration.span
        "tx_signatory external row has the wrong tagged type"
    else if analysis.signatories = expected_signatories then Ok ()
    else
      error "CLOG-E2619" registry.signatory.declaration.span
        "tx_signatory table is not the exact materialization of its raw origins"
  in
  let validate_typed kind reserved table =
    match reserved with
    | None ->
        if table = empty_typed_external_relation kind Z.zero then Ok ()
        else
          error "CLOG-E2619" span
            (Printf.sprintf "undeclared %s table is not exactly empty"
               (relation_name kind))
    | Some reserved ->
        let* plan = planner_predicate analysis.planner kind reserved.declaration.span in
        let* () =
          if table.kind = kind then Ok ()
          else
            error "CLOG-E2619" reserved.declaration.span
              (Printf.sprintf "%s table has the wrong relation tag" (relation_name kind))
        in
        let entries =
          List.map
            (fun (row : typed_external_row) ->
              row.origin.fixture_index, row.origin.fixture_values)
            table.rows
          @ List.map
              (fun (duplicate : typed_external_duplicate) ->
                duplicate.origin.fixture_index, duplicate.origin.fixture_values)
              table.duplicates
        in
        let* () =
          validate_raw_bound ~span:reserved.declaration.span
            ~name:(relation_name kind) ~finite_bound:plan.finite_bound entries
        in
        let* raw =
          ordered_raw ~span:reserved.declaration.span ~name:(relation_name kind)
            ~source_occurrence_count:table.source_occurrence_count entries
        in
        let rec validate_types = function
          | [] -> Ok ()
          | values :: rest ->
              if typed_tuple_matches kind values then validate_types rest
              else
                error "CLOG-E2610" reserved.declaration.span
                  (Printf.sprintf "%s raw fixture tuple has the wrong tagged type"
                     (relation_name kind))
        in
        let* () =
          let rec validate_origins = function
            | [] -> Ok ()
            | (relation, _) :: rest when relation = kind -> validate_origins rest
            | _ :: _ ->
                error "CLOG-E2619" reserved.declaration.span
                  (Printf.sprintf "%s raw fixture origin has the wrong relation tag"
                     (relation_name kind))
          in
          let origins =
            List.map
              (fun (row : typed_external_row) -> row.origin.relation, row.values)
              table.rows
            @ List.map
                (fun (duplicate : typed_external_duplicate) ->
                  duplicate.origin.relation, duplicate.origin.fixture_values)
                table.duplicates
          in
          validate_origins origins
        in
        let* () = validate_types raw in
        let* () =
          validate_types
            (List.map (fun (row : typed_external_row) -> row.values) table.rows)
        in
        let* expected =
          materialize_typed ~span:reserved.declaration.span ~kind
            ~finite_bound:plan.finite_bound raw
        in
        if table = expected then Ok ()
        else
          error "CLOG-E2619" reserved.declaration.span
            (Printf.sprintf
               "%s table is not the exact Set materialization of its raw origins"
               (relation_name kind))
  in
  let* () =
    validate_typed Tx_validity_lower registry.validity_lower
      analysis.validity_lower
  in
  let* () = validate_typed Tx_output registry.output analysis.outputs in
  validate_typed Tx_redeemer_int registry.redeemer_int analysis.redeemer_int

let status_name = function Supported -> "Supported" | Deferred -> "Deferred"

let typed_explain kind declared (relation : typed_external_relation) =
  let finite_bound = if declared then Z.to_string relation.finite_bound else "unavailable" in
  let header =
    Printf.sprintf
      "external ledger-origin fixture relation %s declared=%b finite_bound=%s source_occurrences=%s admitted=%s"
      (relation_name kind) declared finite_bound
      (Z.to_string relation.source_occurrence_count)
      (Z.to_string relation.admitted_count)
  in
  let rows =
    List.map
      (fun (row : typed_external_row) ->
        Printf.sprintf
          "external ledger-origin fixture row relation=%s id=%s fixture_index=%s value=%s"
          (relation_name kind) row.id (Z.to_string row.origin.fixture_index)
          (Fact_catalog.string_of_tuple row.values))
      relation.rows
  in
  let duplicates =
    List.map
      (fun (duplicate : typed_external_duplicate) ->
        Printf.sprintf
          "external ledger-origin duplicate relation=%s fixture_index=%s value=%s retained=%s"
          (relation_name kind) (Z.to_string duplicate.origin.fixture_index)
          (Fact_catalog.string_of_tuple duplicate.origin.fixture_values)
          duplicate.retained_row_id)
      relation.duplicates
  in
  header :: rows @ duplicates

let explain relation =
  let planner = Planner.explain relation.planner in
  let signatory = relation.signatories in
  let signatory_rows =
    List.map
      (fun (row : external_row) ->
        Printf.sprintf
          "external ledger-origin fixture row relation=tx_signatory id=%s index=%s value=%s"
          row.id (Z.to_string row.origin.fixture_index)
          (Fact_catalog.string_of_value row.value))
      signatory.rows
  in
  let signatory_duplicates =
    List.map
      (fun (duplicate : external_duplicate) ->
        Printf.sprintf
          "external ledger-origin duplicate relation=tx_signatory index=%s value=%s retained=%s"
          (Z.to_string duplicate.origin.fixture_index)
          (Fact_catalog.string_of_value (value_for duplicate.origin.opaque_value))
          duplicate.retained_row_id)
      signatory.duplicates
  in
  String.concat "\n"
    ([ planner;
       "Cardano relations C4g";
       "source Fact_catalog: reserved relations remain source-only; external rows are not forged facts";
       Printf.sprintf
         "external ledger-origin fixture relation tx_signatory bound=%s source_occurrences=%s admitted=%s"
         (Z.to_string signatory.finite_bound)
         (Z.to_string signatory.source_occurrence_count)
         (Z.to_string signatory.admitted_count);
       "fixture-row identity Supported for typed extensional fixtures";
       "live ScriptContext decoding Deferred";
       "rule execution Deferred";
       "query execution Deferred";
       "CLI/query support Deferred";
       "Sum aggregation Deferred";
       "cost accounting Deferred";
       "validator decision Deferred";
       "residual/UPLC lowering Deferred";
       "determinism/solution validation Deferred";
       "duplicate rule derivation analysis Deferred";
       "bag and det remain declaration metadata; no semantic overclaim";
       "broad Planner ledger/stable identity unchanged/deferred";
       Printf.sprintf "limitation tx_signatory_fixture_row_identity=%s"
         (status_name relation.limitations.tx_signatory_fixture_row_identity);
       Printf.sprintf "limitation tx_validity_lower_fixture_row_identity=%s"
         (status_name relation.limitations.tx_validity_lower_fixture_row_identity);
       Printf.sprintf "limitation tx_output_fixture_row_identity=%s"
         (status_name relation.limitations.tx_output_fixture_row_identity);
       Printf.sprintf "limitation tx_output_residual_sum_multiplicity=%s \
                       (model Set-deduplicates duplicate identical outputs; the \
                       shared residual paid-value walk deduplicates \
                       byte-identical outputs the same way)"
         (status_name relation.limitations.tx_output_residual_sum_multiplicity);
       Printf.sprintf "limitation tx_redeemer_int_fixture_row_identity=%s"
         (status_name relation.limitations.tx_redeemer_int_fixture_row_identity);
       Printf.sprintf "limitation duplicate_rule_derivation_analysis=%s"
         (status_name relation.limitations.duplicate_rule_derivation_analysis);
       Printf.sprintf "limitation script_context_data_decoding=%s"
         (status_name relation.limitations.script_context_data_decoding);
       Printf.sprintf "limitation rule_query_execution=%s"
         (status_name relation.limitations.rule_query_execution);
       Printf.sprintf "limitation residual_uplc_lowering=%s"
         (status_name relation.limitations.residual_uplc_lowering);
       Printf.sprintf "limitation determinism_solution_validation=%s"
         (status_name relation.limitations.determinism_solution_validation) ]
    @ signatory_rows @ signatory_duplicates
    @ typed_explain Tx_validity_lower (Option.is_some
        (List.find_opt
           (fun (r : reserved_declaration) -> r.kind = Tx_validity_lower)
           relation.reserved_relations))
        relation.validity_lower
    @ typed_explain Tx_output (Option.is_some
        (List.find_opt
           (fun (r : reserved_declaration) -> r.kind = Tx_output)
           relation.reserved_relations))
        relation.outputs
    @ typed_explain Tx_redeemer_int (Option.is_some
        (List.find_opt
           (fun (r : reserved_declaration) -> r.kind = Tx_redeemer_int)
           relation.reserved_relations))
        relation.redeemer_int)

let string_of_error = format_error
