open OUnit2

module R = Cabol_cardalog.Cardano_relations
module P = Cabol_cardalog.Planner
module S = Cabol_cardalog.Syntax
module C = Cabol_cardalog.Checked
module F = Cabol_cardalog.Fact_catalog
module T = Cabol_kernel.Types

let source = "pred tx_signatory(payment_key_hash::out) is nondet."

let pkh value = T.Pub_key_hash.of_string value

(** Printable 28-byte padded key (FAM-2): sources spell it as validated
    56-hex, which decodes to these exact bytes. *)
let ben_key = "ben" ^ String.make 25 '_'

let bounds maximum =
  [ { P.predicate = "tx_signatory"; maximum } ]

let int_bound maximum = bounds (Z.of_int maximum)

let analyze ?(maximum = 3) ?(signatories = []) text =
  match
    R.analyze_source ~filename:"c4a.clog" ~bounds:(int_bound maximum)
      ~signatories:(List.map pkh signatories) text
  with
  | Ok value -> value
  | Error error -> assert_failure (R.format_error error)

let assert_contains label haystack needle =
  assert_bool label
    (try
       ignore (Str.search_forward (Str.regexp_string needle) haystack 0);
       true
     with Not_found -> false)

let assert_not_contains label haystack needle =
  assert_bool label
    (try
       ignore (Str.search_forward (Str.regexp_string needle) haystack 0);
       false
     with Not_found -> true)

let expect_error ?(maximum = 3) ?(signatories = []) text code =
  match
    R.analyze_source ~filename:"c4a.clog" ~bounds:(int_bound maximum)
      ~signatories:(List.map pkh signatories) text
  with
  | Ok _ -> assert_failure ("accepted source: " ^ text)
  | Error error ->
      assert_equal code error.code;
      error

let parse_one text =
  match S.parse ~filename:"c4a.clog" text with
  | Ok [ statement ] -> statement
  | Ok _ -> assert_failure "expected one parsed statement"
  | Error error -> assert_failure (S.format_error error)

let parsed_predicate text =
  match (parse_one text).S.node with
  | S.Predicate declaration -> declaration
  | _ -> assert_failure "expected predicate declaration"

let checked_program text =
  match S.parse ~filename:"c4a.clog" text with
  | Error error -> assert_failure (S.format_error error)
  | Ok syntax_program -> (
      match C.check_declarative_program syntax_program with
      | Ok program -> program
      | Error error -> assert_failure (C.format_error error))

let checked_predicate text =
  match checked_program text with
  | [ { C.form = C.Predicate declaration; _ } ] -> declaration
  | _ -> assert_failure "expected one checked predicate"

let replace_checked_predicate declaration program =
  List.map
    (fun (statement : C.statement) ->
      match statement.form with
      | C.Predicate _ -> { statement with form = C.Predicate declaration }
      | C.Fact _ | C.Rule _ | C.Query _ -> statement)
    program

let one_argument (declaration : S.predicate_decl) =
  match declaration.arguments with
  | [ argument ] -> argument
  | _ -> assert_failure "expected one source argument"

let one_checked_argument (declaration : C.declaration) =
  match declaration.arguments with
  | [ argument ] -> argument
  | _ -> assert_failure "expected one checked argument"

let assert_span_equal expected actual =
  assert_equal (S.string_of_span expected) (S.string_of_span actual)

let predicate_plan value name =
  match
    List.find_opt
      (fun (predicate : P.predicate_plan) ->
        String.equal predicate.name name)
      value.R.planner.predicates
  with
  | Some predicate -> predicate
  | None -> assert_failure ("missing planner predicate " ^ name)

let catalog value name =
  match
    List.find_opt
      (fun (entry : F.predicate_catalog) ->
        String.equal entry.predicate name)
      value.R.planner.catalog.predicates
  with
  | Some entry -> entry
  | None -> assert_failure ("missing catalog predicate " ^ name)

let row_for_value rows value =
  match
    List.find_opt
      (fun (row : R.external_row) ->
        F.string_of_value row.value = F.string_of_value value)
      rows
  with
  | Some row -> row
  | None -> assert_failure "missing external row"

let test_canonical_parse_checked_planner _ =
  let parsed = parse_one source in
  assert_equal source (S.pretty [ parsed ]);
  assert_equal [ parsed ] (parse_one (S.pretty [ parsed ]) |> fun statement -> [ statement ]);
  let value = analyze source in
  let declaration = value.R.reserved.declaration in
  assert_equal R.Tx_signatory value.R.reserved.kind;
  assert_equal "tx_signatory" declaration.C.name;
  assert_equal (C.Named "payment_key_hash")
    (one_checked_argument declaration).C.typ;
  assert_equal C.Out (one_checked_argument declaration).C.mode;
  assert_equal C.Nondet declaration.C.determinism;
  assert_equal C.Set declaration.C.multiplicity;
  let planned = predicate_plan value "tx_signatory" in
  assert_equal "tx_signatory" planned.P.name;
  assert_equal C.Nondet planned.P.determinism;
  assert_equal C.Set planned.P.multiplicity;
  assert_equal value.R.signatories.finite_bound planned.P.finite_bound

let test_case_and_name_policy _ =
  let near_miss = expect_error "pred tx_signatoryx(payment_key_hash::out) is nondet."
      "CLOG-E2501"
  in
  assert_contains "near miss explains exact spelling" near_miss.R.message
    "tx_signatory";
  let uppercase = "pred Tx_signatory(payment_key_hash::out) is nondet." in
  let parsed_error =
    match S.parse ~filename:"c4a.clog" uppercase with
    | Ok _ -> assert_failure "uppercase spelling parsed"
    | Error error -> error
  in
  let uppercase_error = expect_error uppercase "CLOG-E2100" in
  assert_span_equal parsed_error.S.span uppercase_error.R.span;
  ignore (analyze source)

let test_signature_matrix_and_spans _ =
  let cases =
    [
      ( "pred tx_signatory() is nondet.",
        "CLOG-E2503",
        (fun declaration -> declaration.S.name.S.span) );
      ( "pred tx_signatory(payment_key_hash::out, payment_key_hash::out) is nondet.",
        "CLOG-E2503",
        (fun declaration -> declaration.S.name.S.span) );
      ( "pred tx_signatory(integer::out) is nondet.",
        "CLOG-E2504",
        (fun declaration -> (one_argument declaration).S.node.S.typ.S.span) );
      ( "pred tx_signatory(string::out) is nondet.",
        "CLOG-E2504",
        (fun declaration -> (one_argument declaration).S.node.S.typ.S.span) );
      ( "pred tx_signatory(other_nominal::out) is nondet.",
        "CLOG-E2504",
        (fun declaration -> (one_argument declaration).S.node.S.typ.S.span) );
      ( "pred tx_signatory(payment_key_hash::in) is nondet.",
        "CLOG-E2505",
        (fun declaration -> (one_argument declaration).S.node.S.mode.S.span) );
      ( "pred tx_signatory(payment_key_hash::out) is det.",
        "CLOG-E2506",
        (fun declaration -> declaration.S.determinism.S.span) );
      ( "pred tx_signatory(payment_key_hash::out) is semidet.",
        "CLOG-E2506",
        (fun declaration -> declaration.S.determinism.S.span) );
      ( "pred tx_signatory(payment_key_hash::out) is multi.",
        "CLOG-E2506",
        (fun declaration -> declaration.S.determinism.S.span) );
      ( "pred tx_signatory(payment_key_hash::out) is nondet bag.",
        "CLOG-E2507",
        (fun declaration ->
          match declaration.S.multiplicity with
          | Some multiplicity -> multiplicity.S.span
          | None -> assert_failure "missing bag annotation") );
    ]
  in
  List.iter
    (fun (text, code, expected_span) ->
      let error = expect_error text code in
      assert_span_equal (expected_span (parsed_predicate text)) error.R.span)
    cases

let test_duplicate_source_and_checked_registry _ =
  let duplicate_source =
    source ^ "\npred tx_signatory(payment_key_hash::out) is nondet."
  in
  let duplicate_error = expect_error duplicate_source "CLOG-E2100" in
  assert_equal (R.format_error duplicate_error) (R.string_of_error duplicate_error);
  assert_equal 2 duplicate_error.R.span.S.start_pos.S.line;
  assert_equal 6 duplicate_error.R.span.S.start_pos.S.column;
  let checked = checked_program source in
  let forged_duplicate =
    match checked with
    | [ statement ] -> [ statement; statement ]
    | _ -> assert_failure "expected one checked statement"
  in
  (match R.validate_checked_program forged_duplicate with
  | Ok _ -> assert_failure "forged duplicate checked declarations accepted"
  | Error error -> assert_equal "CLOG-E2502" error.R.code)

let test_forged_checked_consistency _ =
  let program = checked_program source in
  let declaration = checked_predicate source in
  let checked_argument = one_checked_argument declaration in
  let source_declaration = declaration.C.source in
  let cases =
    [
      {
        declaration with
        source =
          {
            source_declaration with
            S.name =
              {
                (source_declaration.S.name) with
                S.node = "not_tx_signatory";
              };
          };
      };
      {
        declaration with
        arguments =
          [
            {
              checked_argument with
              C.typ = C.String;
            };
          ];
      };
      {
        declaration with
        arguments =
          [
            {
              checked_argument with
              C.mode = C.In;
            };
          ];
      };
      { declaration with C.determinism = C.Det };
      { declaration with C.multiplicity = C.Bag };
    ]
  in
  List.iter
    (fun forged ->
      match R.validate_checked_program (replace_checked_predicate forged program) with
      | Ok _ -> assert_failure "inconsistent checked declaration accepted"
      | Error error -> assert_equal "CLOG-E2509" error.R.code)
    cases

let reserved_source_definition_error text =
  let program = checked_program text in
  let expected_span =
    match program with
    | statement :: _ -> (
        match statement.C.form with
        | C.Predicate _ -> (
            match List.find_opt
                    (fun (candidate : C.statement) ->
                      match candidate.C.form with
                      | C.Fact _ | C.Rule _ -> true
                      | C.Predicate _ | C.Query _ -> false)
                    program with
            | Some { C.form = C.Fact atom; _ } -> atom.C.source.S.predicate.S.span
            | Some { C.form = C.Rule rule; _ } ->
                rule.C.head.C.source.S.predicate.S.span
            | _ -> assert_failure "missing reserved source definition")
        | C.Fact atom -> atom.C.source.S.predicate.S.span
        | C.Rule rule -> rule.C.head.C.source.S.predicate.S.span
        | C.Query _ -> assert_failure "expected source definition")
    | [] -> assert_failure "empty checked program"
  in
  let error =
    match R.validate_checked_program program with
    | Ok _ -> assert_failure "reserved source definition accepted publicly"
    | Error error -> error
  in
  assert_equal "CLOG-E2508" error.R.code;
  assert_span_equal expected_span error.R.span;
  error

let test_reserved_source_fact_and_rule_head _ =
  let fact_text =
    source ^ "\ntx_signatory(\"616c6963655f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f\")." in
  let fact_error = reserved_source_definition_error fact_text in
  let analyzed_fact_error = expect_error fact_text "CLOG-E2508" in
  assert_span_equal fact_error.R.span analyzed_fact_error.R.span;
  let checked_name_only_fact =
    let program = checked_program fact_text in
    List.map
      (fun (statement : C.statement) ->
        match statement.C.form with
        | C.Fact atom ->
            let source_atom = atom.C.source in
            let source_predicate = source_atom.S.predicate in
            let forged_source =
              {
                source_atom with
                S.predicate =
                  { source_predicate with S.node = "not_tx_signatory" };
              }
            in
            {
              statement with
              C.form =
                C.Fact
                  {
                    atom with
                    C.source = forged_source;
                    C.predicate = "tx_signatory";
                  };
            }
        | C.Predicate _ | C.Rule _ | C.Query _ -> statement)
      program
  in
  let fact_predicate_span =
    match checked_name_only_fact with
    | _ :: { C.form = C.Fact atom; _ } :: _ ->
        atom.C.source.S.predicate.S.span
    | _ -> assert_failure "expected forged fact"
  in
  (match R.validate_checked_program checked_name_only_fact with
  | Ok _ -> assert_failure "checked-name-only fact accepted publicly"
  | Error error ->
      assert_equal "CLOG-E2508" error.R.code;
      assert_span_equal fact_predicate_span error.R.span);
  let source_name_only_fact =
    let program = checked_program fact_text in
    List.map
      (fun (statement : C.statement) ->
        match statement.C.form with
        | C.Fact atom ->
            {
              statement with
              C.form =
                C.Fact
                  {
                    atom with
                    C.predicate = "not_tx_signatory";
                  };
            }
        | C.Predicate _ | C.Rule _ | C.Query _ -> statement)
      program
  in
  let source_name_only_fact_predicate_span =
    match source_name_only_fact with
    | _ :: { C.form = C.Fact atom; _ } :: _ ->
        atom.C.source.S.predicate.S.span
    | _ -> assert_failure "expected forged source-name-only fact"
  in
  (match R.validate_checked_program source_name_only_fact with
  | Ok _ -> assert_failure "source-name-only fact accepted publicly"
  | Error error ->
      assert_equal "CLOG-E2508" error.R.code;
      assert_span_equal source_name_only_fact_predicate_span error.R.span);
  let rule_text =
    source
    ^ "\npred helper(payment_key_hash::out) is nondet.\n\
       tx_signatory(Signer) :- helper(Signer)."
  in
  let rule_error = reserved_source_definition_error rule_text in
  let analyzed_rule_error = expect_error rule_text "CLOG-E2508" in
  assert_span_equal rule_error.R.span analyzed_rule_error.R.span;
  let checked_name_only_rule =
    let text =
      source
      ^ "\npred helper(payment_key_hash::out) is nondet.\n\
         pred ordinary(payment_key_hash::out) is nondet.\n\
         ordinary(Signer) :- helper(Signer)."
    in
    let program = checked_program text in
    List.map
      (fun (statement : C.statement) ->
        match statement.C.form with
        | C.Rule rule ->
            let head = rule.C.head in
            let source_atom = head.C.source in
            let source_predicate = source_atom.S.predicate in
            let forged_source =
              {
                source_atom with
                S.predicate =
                  { source_predicate with S.node = "not_tx_signatory" };
              }
            in
            {
              statement with
              C.form =
                C.Rule
                  {
                    rule with
                    C.head =
                      {
                        head with
                        C.source = forged_source;
                        C.predicate = "tx_signatory";
                      };
                  };
            }
        | C.Predicate _ | C.Fact _ | C.Query _ -> statement)
      program
  in
  let rule_predicate_span =
    match
      List.find_opt
        (fun (statement : C.statement) ->
          match statement.C.form with
          | C.Rule _ -> true
          | C.Predicate _ | C.Fact _ | C.Query _ -> false)
        checked_name_only_rule
    with
    | Some { C.form = C.Rule rule; _ } ->
        rule.C.head.C.source.S.predicate.S.span
    | _ -> assert_failure "expected forged rule"
  in
  match R.validate_checked_program checked_name_only_rule with
  | Ok _ -> assert_failure "checked-name-only rule head accepted publicly"
  | Error error ->
      assert_equal "CLOG-E2508" error.R.code;
      assert_span_equal rule_predicate_span error.R.span

let test_rule_body_and_query_policy _ =
  let rule_source =
    source
    ^ "\npred ordinary(payment_key_hash::out) is nondet.\n\
       ordinary(Signer) :- tx_signatory(Signer)."
  in
  let value =
    match
      R.analyze_source ~filename:"c4a.clog"
        ~bounds:
          [
            { P.predicate = "tx_signatory"; maximum = Z.of_int 2 };
            { P.predicate = "ordinary"; maximum = Z.of_int 2 };
          ]
        ~signatories:[ pkh "aa" ] rule_source
    with
    | Ok value -> value
    | Error error -> assert_failure (R.format_error error)
  in
  assert_equal 1 (List.length value.R.planner.rules);
  assert_equal 1 (List.length value.R.planner.dependencies);
  let query_value =
    match
      R.analyze_source ~filename:"c4a.clog" ~bounds:(int_bound 2)
        ~signatories:[ pkh "aa" ]
        (source ^ "\n?- tx_signatory(Signer).")
    with
    | Ok value -> value
    | Error error -> assert_failure (R.format_error error)
  in
  assert_equal 1 (List.length query_value.R.signatories.rows);
  assert_contains "query execution remains deferred" (R.explain query_value)
    "query execution Deferred"

let test_fixture_cardinality_and_identity _ =
  let empty = analyze ~maximum:0 source in
  assert_equal Z.zero empty.R.signatories.source_occurrence_count;
  assert_equal Z.zero empty.R.signatories.admitted_count;
  assert_equal [] empty.R.signatories.rows;
  let one = analyze ~maximum:1 ~signatories:[ "aa" ] source in
  assert_equal Z.one one.R.signatories.source_occurrence_count;
  assert_equal Z.one one.R.signatories.admitted_count;
  let row =
    match one.R.signatories.rows with
    | [ row ] -> row
    | _ -> assert_failure "expected one external row"
  in
  assert_equal
    (F.Named { type_name = "payment_key_hash"; atom = "aa" })
    row.R.value;
  assert_equal Z.zero row.R.origin.fixture_index;
  assert_bool "typed origin is preserved"
    (T.Pub_key_hash.equal (pkh "aa") row.R.origin.opaque_value);
  let many = analyze ~maximum:3 ~signatories:[ "aa"; "bb"; "cc" ] source in
  assert_equal (Z.of_int 3) many.R.signatories.source_occurrence_count;
  assert_equal (Z.of_int 3) many.R.signatories.admitted_count;
  let duplicate = analyze ~maximum:3 ~signatories:[ "aa"; "aa"; "bb" ] source in
  assert_equal (Z.of_int 3) duplicate.R.signatories.source_occurrence_count;
  assert_equal (Z.of_int 2) duplicate.R.signatories.admitted_count;
  let first_row =
    match duplicate.R.signatories.rows with
    | first :: _ -> first
    | [] -> assert_failure "missing retained duplicate row"
  in
  let duplicate_row =
    match duplicate.R.signatories.duplicates with
    | [ duplicate ] -> duplicate
    | _ -> assert_failure "expected one duplicate"
  in
  assert_equal Z.one duplicate_row.R.origin.fixture_index;
  assert_bool "duplicate origin preserves typed value"
    (T.Pub_key_hash.equal (pkh "aa") duplicate_row.R.origin.opaque_value);
  assert_equal first_row.R.id duplicate_row.R.retained_row_id;
  assert_equal Z.zero first_row.R.origin.fixture_index

let test_bounds_and_huge_z _ =
  let equality = analyze ~maximum:2 ~signatories:[ "aa"; "bb" ] source in
  assert_equal (Z.of_int 2) equality.R.signatories.finite_bound;
  let zero_error = expect_error ~maximum:0 ~signatories:[ "aa" ] source "CLOG-E2511" in
  assert_contains "zero bound reports first index" zero_error.R.message "index 0";
  let too_small = expect_error ~maximum:1 ~signatories:[ "aa"; "bb" ] source "CLOG-E2511" in
  assert_contains "small bound reports first exceeding index" too_small.R.message
    "index 1";
  let duplicate_guard =
    expect_error ~maximum:1 ~signatories:[ "aa"; "aa" ] source "CLOG-E2511"
  in
  assert_contains "duplicate occurrence counts toward bound" duplicate_guard.R.message
    "index 1";
  let negative =
    expect_error ~maximum:(-1) ~signatories:[] source "CLOG-E2303"
  in
  assert_contains "negative bound is planner error" negative.R.message
    "nonnegative";
  let huge = Z.of_string "1000000000000000000000000000000000000000000" in
  let value =
    match
      R.analyze_source ~filename:"c4a.clog"
        ~bounds:[ { P.predicate = "tx_signatory"; maximum = huge } ]
        ~signatories:[ pkh "aa" ] source
    with
    | Ok value -> value
    | Error error -> assert_failure (R.format_error error)
  in
  assert_equal huge value.R.signatories.finite_bound;
  assert_equal huge (predicate_plan value "tx_signatory").P.finite_bound;
  assert_equal Z.one value.R.signatories.source_occurrence_count;
  assert_bool "huge bound remains exact"
    (Z.equal huge (predicate_plan value "tx_signatory").P.finite_bound)

let test_repeat_reorder_and_ids _ =
  let first = analyze ~signatories:[ "aa"; "bb" ] source in
  let second = analyze ~signatories:[ "aa"; "bb" ] source in
  assert_equal first.R.signatories.rows second.R.signatories.rows;
  assert_equal (R.explain first) (R.explain second);
  List.iter
    (fun (row : R.external_row) -> assert_contains "row ID appears in explain"
       (R.explain first) row.R.id)
    first.R.signatories.rows;
  let reordered = analyze ~signatories:[ "bb"; "aa" ] source in
  let values (relation : R.external_relation) =
    List.map
      (fun (row : R.external_row) -> F.string_of_value row.R.value)
      relation.R.rows
    |> List.sort String.compare
  in
  assert_equal (values first.R.signatories) (values reordered.R.signatories);
  assert_equal first.R.signatories.admitted_count
    reordered.R.signatories.admitted_count;
  let first_aa =
    row_for_value first.R.signatories.rows
      (F.Named { type_name = "payment_key_hash"; atom = "aa" })
  in
  let reordered_aa =
    row_for_value reordered.R.signatories.rows
      (F.Named { type_name = "payment_key_hash"; atom = "aa" })
  in
  assert_equal Z.zero first_aa.R.origin.fixture_index;
  assert_equal Z.one reordered_aa.R.origin.fixture_index;
  assert_bool "reordering changes aa fixture-index/value-bound ID"
    (not (String.equal first_aa.R.id reordered_aa.R.id));
  let first_bb =
    row_for_value first.R.signatories.rows
      (F.Named { type_name = "payment_key_hash"; atom = "bb" })
  in
  let reordered_bb =
    row_for_value reordered.R.signatories.rows
      (F.Named { type_name = "payment_key_hash"; atom = "bb" })
  in
  assert_equal Z.one first_bb.R.origin.fixture_index;
  assert_equal Z.zero reordered_bb.R.origin.fixture_index;
  assert_bool "reordering changes bb fixture-index/value-bound ID"
    (not (String.equal first_bb.R.id reordered_bb.R.id))

let test_nominal_tags_and_source_external_separation _ =
  let payment =
    F.Named { type_name = "payment_key_hash"; atom = "same-opaque-atom" }
  in
  let script = F.Named { type_name = "script_hash"; atom = "same-opaque-atom" } in
  assert_bool "nominal tags cannot collide"
    (not (String.equal (F.string_of_value payment) (F.string_of_value script)));
  let text =
    source
    ^ "\npred ordinary(payment_key_hash::out) is nondet.\nordinary(\"616c6963655f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f\")."
  in
  let value =
    match
      R.analyze_source ~filename:"c4a.clog"
        ~bounds:
          [
            { P.predicate = "tx_signatory"; maximum = Z.of_int 2 };
            { P.predicate = "ordinary"; maximum = Z.of_int 2 };
          ]
        ~signatories:[ pkh "bob" ] text
    with
    | Ok value -> value
    | Error error -> assert_failure (R.format_error error)
  in
  let tx_catalog = catalog value "tx_signatory" in
  let ordinary_catalog = catalog value "ordinary" in
  assert_equal Z.zero tx_catalog.F.source_occurrence_count;
  assert_equal Z.zero tx_catalog.F.admitted_count;
  assert_equal Z.one ordinary_catalog.F.source_occurrence_count;
  assert_equal Z.one ordinary_catalog.F.admitted_count;
  assert_equal (Z.of_int 1) value.R.signatories.admitted_count;
  assert_equal value.R.signatories.finite_bound
    (predicate_plan value "tx_signatory").P.finite_bound;
  assert_bool "external admitted count is within planner bound"
    (Z.compare value.R.signatories.admitted_count
       value.R.signatories.finite_bound <= 0);
  assert_bool "ordinary source row is not external"
    (not
       (List.exists
          (fun (row : R.external_row) ->
            String.equal (F.string_of_value row.R.value)
              (F.string_of_value (F.Named { type_name = "payment_key_hash"; atom = "alice" })))
          value.R.signatories.rows))

let test_explain_evidence_and_limitations _ =
  let value = analyze ~maximum:3 ~signatories:[ "aa"; "aa"; "bb" ] source in
  let explanation = R.explain value in
  assert_contains "exact bound" explanation "bound=3";
  assert_contains "exact occurrence count" explanation "source_occurrences=3";
  assert_contains "exact admitted count" explanation "admitted=2";
  List.iter
    (fun (row : R.external_row) ->
      assert_contains "row value evidence" explanation
        (F.string_of_value row.R.value);
      assert_contains "row index evidence" explanation
        (Z.to_string row.R.origin.fixture_index);
      assert_contains "row ID evidence" explanation row.R.id)
    value.R.signatories.rows;
  List.iter
    (fun (duplicate : R.external_duplicate) ->
      assert_contains "duplicate index evidence" explanation
        (Z.to_string duplicate.R.origin.fixture_index);
      assert_contains "duplicate retained ID evidence" explanation
        duplicate.R.retained_row_id)
    value.R.signatories.duplicates;
  List.iter
    (fun field ->
      assert_contains ("limitation " ^ field) explanation field)
    [
      "tx_signatory_fixture_row_identity=Supported";
      (* S1 ABI migration: the residual walk dedups byte-identical
         outputs, matching the Set model. *)
      "tx_output_residual_sum_multiplicity=Supported";
      "duplicate_rule_derivation_analysis=Deferred";
      "script_context_data_decoding=Deferred";
      "rule_query_execution=Deferred";
      "residual_uplc_lowering=Deferred";
      "determinism_solution_validation=Deferred";
    ];
  List.iter
    (fun fragment -> assert_contains ("deferred capability " ^ fragment) explanation fragment)
    [
      "ScriptContext decoding Deferred";
      "rule execution Deferred";
      "query execution Deferred";
      "validator decision Deferred";
      "residual/UPLC lowering Deferred";
      "determinism/solution validation Deferred";
      "duplicate rule derivation analysis Deferred";
      "broad Planner ledger/stable identity unchanged/deferred";
    ];
  assert_contains "bag and det caveat" explanation
    "bag and det remain declaration metadata; no semantic overclaim";
  assert_not_contains "no bag support overclaim" explanation
    "bag semantics Supported";
  assert_not_contains "no det support overclaim" explanation
    "determinism_solution_validation=Supported";
  assert_equal "Deferred" (match value.R.limitations.duplicate_rule_derivation_analysis with
    | R.Deferred -> "Deferred" | R.Supported -> "Supported")

(** {1 S3 regression — duplicate identical outputs follow SET semantics}

    [tx_output] is materialized with SET semantics (declared multiplicity
    is Set; the flagship plans validate [Checked.Set]; duplicate identical
    tuples collapse to one admitted row with duplicate provenance). This
    end-to-end regression runs the canonical FC01 sum policy over
    DUPLICATE IDENTICAL outputs: the Set model must decide the policy —
    [(ben 3); (ben 3)] sums the DISTINCT tuple (3 < 5 → reject) where a
    bag sum (6 ≥ 5) would accept. Since the S1 ABI migration the on-chain
    residual paid-value walk dedups byte-identical outputs the same way,
    so model and residual AGREE; the parity is recorded as
    [tx_output_residual_sum_multiplicity=Supported] instead of a
    divergence. *)
let fc01_sum_source =
  "pred tx_signatory(payment_key_hash::out) is nondet.\n\
   pred tx_validity_lower(integer::out) is semidet.\n\
   pred tx_output(payment_key_hash::out, integer::out) is nondet.\n\
   pred fc01_vested(integer::out, integer::out) is semidet.\n\
   fc01_vested(Paid, Lower) :- sum(tx_output(\"62656e5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f\", Amount), Amount, Paid), \
   Paid >= 5, tx_validity_lower(Lower), Lower >= 100.\n"

let fc01_bounds =
  [
    { P.predicate = "tx_signatory"; maximum = Z.of_int 8 };
    { P.predicate = "tx_validity_lower"; maximum = Z.of_int 1 };
    { P.predicate = "tx_output"; maximum = Z.of_int 8 };
    { P.predicate = "fc01_vested"; maximum = Z.of_int 1 };
  ]

let analyze_fc01 ~outputs =
  match
    R.analyze_source ~filename:"fc01-set.clog" ~bounds:fc01_bounds
      ~signatories:[] ~validity_lower:(Z.of_int 100) ~outputs fc01_sum_source
  with
  | Ok value -> value
  | Error error -> assert_failure (R.format_error error)

let vested_rows analysis =
  match Cabol_cardalog.Reference_executor.execute analysis with
  | Ok result -> (
      match
        List.find_opt
          (fun (relation : Cabol_cardalog.Reference_executor.relation) ->
            relation.declaration.C.name = "fc01_vested")
          result.Cabol_cardalog.Reference_executor.relations
      with
      | Some relation -> relation.rows
      | None -> assert_failure "missing fc01_vested relation")
  | Error error ->
      assert_failure (Cabol_cardalog.Reference_executor.format_error error)

let test_tx_output_duplicate_set_semantics _ =
  (* Duplicate identical outputs collapse to ONE admitted row with
     duplicate provenance — the Set materialization. *)
  let duplicates =
    analyze_fc01 ~outputs:[ pkh ben_key, Z.of_int 3; pkh ben_key, Z.of_int 3 ]
  in
  assert_equal (Z.of_int 2) duplicates.R.outputs.R.source_occurrence_count;
  assert_equal (Z.of_int 1) duplicates.R.outputs.R.admitted_count;
  (match duplicates.R.outputs.R.duplicates with
   | [ duplicate ] ->
       assert_equal (Z.of_int 1) duplicate.R.origin.R.fixture_index
   | _ -> assert_failure "duplicate output provenance is missing");
  (* The Set model decides the policy: the distinct tuple sums to 3 < 5, so
     the rule yields no rows. A bag sum (3 + 3 = 6 >= 5) would accept —
     this assertion is what a silent model change to bag semantics would
     break. *)
  (match vested_rows duplicates with
   | [] -> ()
   | rows ->
       assert_failure
         ("duplicate identical outputs inflated the Set sum: "
          ^ String.concat "; "
              (List.map
                 (fun (row : Cabol_cardalog.Reference_executor.row) ->
                   F.string_of_tuple row.values)
                 rows)));
  (* Distinct outputs sum normally (3 + 2 = 5 >= 5): the Set semantics is
     not an under-restriction, just duplicate-collapsing. *)
  let distinct =
    analyze_fc01 ~outputs:[ pkh ben_key, Z.of_int 3; pkh ben_key, Z.of_int 2 ]
  in
  assert_equal (Z.of_int 2) distinct.R.outputs.R.admitted_count;
  (match vested_rows distinct with
   | [ row ] ->
       (match row.values with
        | [ F.Integer paid; F.Integer lower ] ->
            assert_equal (Z.of_int 5) paid;
            assert_equal (Z.of_int 100) lower
        | values ->
            assert_failure ("unexpected vested tuple: " ^ F.string_of_tuple values))
   | [] -> assert_failure "distinct outputs did not sum to the threshold"
   | _ -> assert_failure "distinct outputs produced more than one vested row");
  (* S1 ABI migration: the residual walk dedups byte-identical outputs
     the same way this model materializes them, so the multiplicity status
     is now Supported and the explain text records parity, not divergence. *)
  let empty_outputs = analyze_fc01 ~outputs:[] in
  assert_equal "Supported"
    (match empty_outputs.R.limitations.tx_output_residual_sum_multiplicity with
     | R.Deferred -> "Deferred" | R.Supported -> "Supported");
  assert_contains "explain names the residual sum multiplicity boundary"
    (R.explain empty_outputs)
    "tx_output_residual_sum_multiplicity=Supported"

let suite =
  "cardano-relations"
  >::: [
         "canonical_parse_checked_planner" >:: test_canonical_parse_checked_planner;
         "case_and_name_policy" >:: test_case_and_name_policy;
         "signature_matrix_and_spans" >:: test_signature_matrix_and_spans;
         "duplicate_source_and_checked_registry"
         >:: test_duplicate_source_and_checked_registry;
         "forged_checked_consistency" >:: test_forged_checked_consistency;
         "reserved_source_fact_and_rule_head"
         >:: test_reserved_source_fact_and_rule_head;
         "rule_body_and_query_policy" >:: test_rule_body_and_query_policy;
         "fixture_cardinality_and_identity" >:: test_fixture_cardinality_and_identity;
         "bounds_and_huge_z" >:: test_bounds_and_huge_z;
         "repeat_reorder_and_ids" >:: test_repeat_reorder_and_ids;
         "nominal_tags_and_source_external_separation"
         >:: test_nominal_tags_and_source_external_separation;
         "explain_evidence_and_limitations" >:: test_explain_evidence_and_limitations;
         "S3 tx_output duplicate identical outputs follow Set semantics"
         >:: test_tx_output_duplicate_set_semantics;
       ]

let () = run_test_tt_main suite
