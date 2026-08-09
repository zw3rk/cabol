open OUnit2

module S = Cabol_cardalog.Syntax
module C = Cabol_cardalog.Checked
module F = Cabol_cardalog.Fact_catalog
module P = Cabol_cardalog.Planner

let parse ?(filename = "catalog.clog") source =
  match S.parse ~filename source with
  | Ok program -> program
  | Error error -> assert_failure (S.format_error error)

let checked ?(filename = "catalog.clog") source =
  match C.check_declarative_program (parse ~filename source) with
  | Ok program -> program
  | Error error -> assert_failure (C.format_error error)

let bounds maximum names =
  List.map (fun predicate -> { P.predicate; maximum }) names

let declaration_names program =
  List.filter_map
    (fun (statement : C.statement) ->
      match statement.form with
      | C.Predicate declaration -> Some declaration.name
      | C.Fact _ | C.Rule _ | C.Query _ -> None)
    program

let catalog ?(filename = "catalog.clog") source =
  let program = checked ~filename source in
  match F.build program with
  | Ok catalog -> (program, catalog)
  | Error error -> assert_failure (F.format_error error)

let planned ?(filename = "catalog.clog") ?(maximum = Z.of_int 20) source =
  let program = checked ~filename source in
  match
    P.plan ~bounds:(bounds maximum (declaration_names program)) program
  with
  | Ok plan -> (program, plan)
  | Error error -> assert_failure (P.format_error error)

let error_code = function
  | Ok _ -> assert_failure "expected an error"
  | Error error -> error

let only_predicate catalog =
  match catalog.F.predicates with
  | [ predicate ] -> predicate
  | _ -> assert_failure "expected one catalog predicate"

let only_plan_predicate plan =
  match plan.P.predicates with
  | [ predicate ] -> predicate
  | _ -> assert_failure "expected one planner predicate"

let fact_statement program index =
  match List.nth program index with
  | { C.form = C.Fact atom; _ } -> atom
  | _ -> assert_failure "expected a checked fact"

let replace_fact_atom program index atom =
  List.mapi
    (fun current (statement : C.statement) ->
      if current = index then { statement with form = C.Fact atom } else statement)
    program

let assert_span expected actual =
  assert_equal ~printer:S.string_of_span expected actual

let assert_contains text fragment =
  assert_bool ("missing `" ^ fragment ^ "`")
    (try
       ignore (Str.search_forward (Str.regexp_string fragment) text 0);
       true
     with Not_found -> false)

let test_default_set_and_pretty _ =
  let source = "pred p(integer::in) is det.\n" in
  let syntax = parse source in
  (match syntax with
  | [ { S.node = S.Predicate declaration; _ } ] ->
      assert_equal None declaration.multiplicity;
      assert_equal "pred p(integer::in) is det." (S.pretty syntax)
  | _ -> assert_failure "unexpected syntax shape");
  let program, plan = planned source in
  let declaration =
    match program with
    | [ { C.form = C.Predicate declaration; _ } ] -> declaration
    | _ -> assert_failure "unexpected checked shape"
  in
  assert_equal C.Set declaration.multiplicity;
  assert_equal C.Set (only_plan_predicate plan).multiplicity

let test_explicit_bag_is_located_and_idempotent _ =
  let source = "pred p(integer::in) is det bag.\n" in
  let syntax = parse ~filename:"bag.clog" source in
  let annotation =
    match syntax with
    | [ { S.node = S.Predicate declaration; _ } ] -> declaration.multiplicity
    | _ -> assert_failure "unexpected syntax shape"
  in
  (match annotation with
  | Some { S.node = S.Bag; span } ->
      assert_equal 28 span.start_pos.column;
      assert_equal 31 span.end_pos.column
  | None ->
      assert_failure "missing located bag annotation");
  let pretty = S.pretty syntax in
  assert_equal "pred p(integer::in) is det bag." pretty;
  assert_equal pretty (S.pretty (parse pretty));
  let program, plan = planned ~filename:"bag.clog" source in
  let declaration =
    match program with
    | [ { C.form = C.Predicate declaration; _ } ] -> declaration
    | _ -> assert_failure "unexpected checked shape"
  in
  assert_equal C.Bag declaration.multiplicity;
  assert_equal C.Bag (only_plan_predicate plan).multiplicity

let test_suffix_errors_are_located_and_mapped _ =
  let unknown =
    error_code
      (S.parse ~filename:"suffix.clog"
         "pred p(integer::in) is det mystery.")
  in
  assert_span
    {
      S.start_pos = { filename = "suffix.clog"; line = 1; column = 28 };
      end_pos = { filename = "suffix.clog"; line = 1; column = 35 };
    }
    unknown.span;
  assert_equal
    "invalid predicate declaration suffix `mystery`: only `bag` is supported; SET is the default"
    unknown.message;
  let duplicate =
    error_code
      (S.parse ~filename:"suffix.clog"
         "pred p(integer::in) is det bag bag.")
  in
  assert_span
    {
      S.start_pos = { filename = "suffix.clog"; line = 1; column = 32 };
      end_pos = { filename = "suffix.clog"; line = 1; column = 35 };
    }
    duplicate.span;
  assert_equal "duplicate predicate multiplicity annotation `bag`"
    duplicate.message;
  let planner_error =
    match
      P.plan_source ~filename:"suffix.clog"
        ~bounds:[ { P.predicate = "p"; maximum = Z.of_int 1 } ]
        "pred p(integer::in) is det mystery."
    with
    | Ok _ -> assert_failure "invalid suffix unexpectedly planned"
    | Error error -> error
  in
  assert_equal "CLOG-E2100" planner_error.code;
  assert_equal unknown.span planner_error.span;
  assert_equal unknown.message planner_error.message

let test_set_and_bag_duplicate_catalogs _ =
  let set_source =
    "pred p(integer::in) is det.\n\
     p(1).\n\
     p(1).\n"
  in
  let _program, set_catalog = catalog ~filename:"set.clog" set_source in
  let set_predicate = only_predicate set_catalog in
  assert_equal (Z.of_int 2) set_predicate.source_occurrence_count;
  assert_equal (Z.of_int 1) set_predicate.admitted_count;
  assert_equal 1 (List.length set_predicate.admitted_rows);
  assert_equal 1 (List.length set_predicate.deduplications);
  let dedup = List.hd set_predicate.deduplications in
  let retained = List.hd set_predicate.admitted_rows in
  assert_equal retained.id dedup.retained_row_id;
  assert_equal 3 dedup.duplicate_span.start_pos.line;
  let bag_source =
    "pred p(integer::in) is det bag.\n\
     p(1).\n\
     p(1).\n"
  in
  let _program, bag_catalog = catalog ~filename:"bag.clog" bag_source in
  let bag_predicate = only_predicate bag_catalog in
  assert_equal (Z.of_int 2) bag_predicate.source_occurrence_count;
  assert_equal (Z.of_int 2) bag_predicate.admitted_count;
  assert_equal 2 (List.length bag_predicate.admitted_rows);
  assert_equal 0 (List.length bag_predicate.deduplications);
  let first, second =
    match bag_predicate.admitted_rows with
    | [ first; second ] -> (first, second)
    | _ -> assert_failure "expected two BAG rows"
  in
  assert_bool "BAG duplicate rows need distinct IDs" (first.id <> second.id);
  assert_bool "BAG duplicate rows need distinct spans"
    (first.span <> second.span)

let test_typed_identity_and_exact_z _ =
  let source =
    "pred p(integer::in, string::in, role::in) is det.\n\
     p(1, \"1\", one).\n\
     p(-999999999999999999999999999999999999999999999999, \"1\", one).\n"
  in
  let _program, catalog = catalog source in
  let predicate = only_predicate catalog in
  match predicate.admitted_rows with
  | [ first; second ] ->
      (match first.values with
      | [ F.Integer integer; F.String string; F.Named named ] ->
          assert_equal "1" (Z.to_string integer);
          assert_equal "1" string;
          assert_equal "role" named.type_name;
          assert_equal "one" named.atom;
          let integer_canonical = F.string_of_value (F.Integer Z.one) in
          let string_canonical = F.string_of_value (F.String "1") in
          let named_canonical =
            F.string_of_value (F.Named { type_name = "role"; atom = "one" })
          in
          assert_equal "integer(1)" integer_canonical;
          assert_equal "string(hex:31)" string_canonical;
          assert_equal
            "named(type_hex:726f6c65,atom_hex:6f6e65)"
            named_canonical;
          assert_bool "integer and string canonical values collide"
            (integer_canonical <> string_canonical);
          assert_bool "integer and named canonical values collide"
            (integer_canonical <> named_canonical);
          assert_bool "string and named canonical values collide"
            (string_canonical <> named_canonical);
          assert_equal
            "(integer(1), string(hex:31), named(type_hex:726f6c65,atom_hex:6f6e65))"
            (F.string_of_tuple first.values)
      | _ -> assert_failure "unexpected typed tuple");
      (match second.values with
      | F.Integer integer :: _ ->
          assert_equal
            "-999999999999999999999999999999999999999999999999"
            (Z.to_string integer)
      | _ -> assert_failure "missing exact integer")
  | _ -> assert_failure "expected two typed rows"

let test_repeat_is_byte_stable_and_ids_are_location_bound _ =
  let source =
    "pred p(integer::in, string::in, role::in) is det.\n\
     p(1, \"1\", one).\n"
  in
  let _program, first = planned ~filename:"stable.clog" source in
  let _program, second = planned ~filename:"stable.clog" source in
  assert_equal first.P.catalog second.P.catalog;
  assert_equal (P.explain first) (P.explain second);
  let first_row =
    match (only_predicate first.P.catalog).admitted_rows with
    | [ row ] -> row
    | _ -> assert_failure "expected one stable row"
  in
  let second_row =
    match (only_predicate second.P.catalog).admitted_rows with
    | [ row ] -> row
    | _ -> assert_failure "expected one stable row"
  in
  assert_equal first_row.id second_row.id;
  assert_equal first_row.span second_row.span;
  assert_contains (P.explain first) first_row.id

let test_direct_and_source_plans_are_equal _ =
  let source =
    "pred source(integer::out) is det.\n\
     pred result(integer::out) is det.\n\
     source(1).\n\
     result(X) :- source(X).\n"
  in
  let program = checked ~filename:"same.clog" source in
  let direct =
    match
      P.plan ~bounds:(bounds (Z.of_int 5) (declaration_names program)) program
    with
    | Ok plan -> plan
    | Error error -> assert_failure (P.format_error error)
  in
  let source_plan =
    match
      P.plan_source ~filename:"same.clog"
        ~bounds:[ { P.predicate = "source"; maximum = Z.of_int 5 };
                  { P.predicate = "result"; maximum = Z.of_int 5 } ]
        source
    with
    | Ok plan -> plan
    | Error error -> assert_failure (P.format_error error)
  in
  assert_equal direct source_plan

let canonical_tuples predicate =
  List.map
    (fun (row : F.admitted_row) -> F.string_of_tuple row.values)
    predicate.F.admitted_rows
  |> List.sort String.compare

let row_ids predicate =
  List.map (fun (row : F.admitted_row) -> row.id) predicate.F.admitted_rows

let row_for_tuple predicate tuple =
  match
    List.find_opt
      (fun (row : F.admitted_row) ->
        String.equal (F.string_of_tuple row.values) tuple)
      predicate.F.admitted_rows
  with
  | Some row -> row
  | None -> assert_failure ("missing tuple " ^ tuple)

let test_reordering_preserves_relation_but_not_location_identity _ =
  let first_source =
    "pred p(integer::in, string::in, role::in) is det.\n\
     p(1, \"1\", one).\n\
     p(2, \"2\", two).\n"
  in
  let second_source =
    "pred p(integer::in, string::in, role::in) is det.\n\
     p(2, \"2\", two).\n\
     p(1, \"1\", one).\n"
  in
  let _program, first = catalog ~filename:"order.clog" first_source in
  let _program, second = catalog ~filename:"order.clog" second_source in
  let first_predicate = only_predicate first in
  let second_predicate = only_predicate second in
  assert_equal (canonical_tuples first_predicate)
    (canonical_tuples second_predicate);
  assert_equal first_predicate.source_occurrence_count
    second_predicate.source_occurrence_count;
  assert_equal first_predicate.admitted_count second_predicate.admitted_count;
  let first_one =
    row_for_tuple first_predicate
      "(integer(1), string(hex:31), named(type_hex:726f6c65,atom_hex:6f6e65))"
  in
  let second_one =
    row_for_tuple second_predicate
      "(integer(1), string(hex:31), named(type_hex:726f6c65,atom_hex:6f6e65))"
  in
  let first_two =
    row_for_tuple first_predicate
      "(integer(2), string(hex:32), named(type_hex:726f6c65,atom_hex:74776f))"
  in
  let second_two =
    row_for_tuple second_predicate
      "(integer(2), string(hex:32), named(type_hex:726f6c65,atom_hex:74776f))"
  in
  assert_equal 2 first_one.span.start_pos.line;
  assert_equal 3 second_one.span.start_pos.line;
  assert_equal 3 first_two.span.start_pos.line;
  assert_equal 2 second_two.span.start_pos.line;
  assert_bool "reordering must change the ID of the same source occurrence"
    (first_one.id <> second_one.id);
  assert_bool "reordering must change the ID of the same source occurrence"
    (first_two.id <> second_two.id);
  assert_bool "location-bound IDs should reflect reordered occurrences"
    (row_ids first_predicate <> row_ids second_predicate)

let test_bounds_use_admitted_cardinality _ =
  let zero_fact_source = "pred empty(integer::in) is det.\n" in
  let _program, zero_fact_plan =
    planned ~maximum:Z.zero zero_fact_source
  in
  assert_equal Z.zero (only_plan_predicate zero_fact_plan).admitted_count;
  let set_source =
    "pred p(integer::in) is det.\n\
     p(1).\n\
     p(1).\n\
     p(2).\n"
  in
  ignore (planned ~maximum:(Z.of_int 2) set_source);
  let program = checked set_source in
  let error =
    match
      P.plan ~bounds:[ { P.predicate = "p"; maximum = Z.of_int 1 } ] program
    with
    | Ok _ -> assert_failure "SET lower bound unexpectedly passed"
    | Error error -> error
  in
  assert_equal "CLOG-E2304" error.code;
  assert_equal 4 error.span.start_pos.line;
  let bag_source =
    "pred p(integer::in) is det bag.\n\
     p(1).\n\
     p(1).\n"
  in
  ignore (planned ~maximum:(Z.of_int 2) bag_source);
  let bag_program = checked bag_source in
  let bag_error =
    match
      P.plan ~bounds:[ { P.predicate = "p"; maximum = Z.of_int 1 } ]
        bag_program
    with
    | Ok _ -> assert_failure "BAG lower bound unexpectedly passed"
    | Error error -> error
  in
  assert_equal "CLOG-E2304" bag_error.code;
  assert_equal 3 bag_error.span.start_pos.line

let test_forged_facts_fail_closed _ =
  let source = "pred p(integer::in) is det.\np(1).\n" in
  let program = checked source in
  let atom = fact_statement program 1 in
  let original_term = List.hd atom.arguments in
  let variable_atom =
    {
      atom with
      source =
        { atom.source with
          arguments =
            [ { S.node = S.Variable "X"; span = original_term.span } ] };
      arguments =
        [ { original_term with C.source = S.Variable "X" } ];
    }
  in
  let variable_error =
    error_code
      (F.build (replace_fact_atom program 1 variable_atom))
  in
  assert_equal "CLOG-E2401" variable_error.code;
  assert_span original_term.span variable_error.span;
  let compound =
    S.Compound
      {
        name =
          { S.node = "wrapper"; span = original_term.span };
        arguments = [];
      }
  in
  let compound_atom =
    {
      atom with
      source = { atom.source with arguments = [ { S.node = compound; span = original_term.span } ] };
      arguments = [ { original_term with C.source = compound } ];
    }
  in
  assert_equal "CLOG-E2401"
    (error_code (F.build (replace_fact_atom program 1 compound_atom))).code;
  let mismatched_atom =
    {
      atom with
      source =
        { atom.source with
          arguments =
            [ { S.node = S.Integer_literal Z.one; span = original_term.span } ] };
      arguments =
        [ { original_term with C.source = S.Integer_literal Z.one; typ = C.String } ];
    }
  in
  assert_equal "CLOG-E2401"
    (error_code (F.build (replace_fact_atom program 1 mismatched_atom))).code;
  let undeclared =
    {
      atom with
      predicate = "missing";
      source = { atom.source with predicate = { atom.source.predicate with node = "missing" } };
    }
  in
  assert_equal "CLOG-E2402"
    (error_code (F.build (replace_fact_atom program 1 undeclared))).code

let test_duplicate_row_id_collision_fails_closed _ =
  let program =
    checked
      ~filename:"collision.clog"
        "pred p(integer::in) is det.\n\
         p(1).\n\
         p(1).\n"
  in
  let first_span = (List.nth program 1).span in
  let forged =
    List.mapi
      (fun index (statement : C.statement) ->
        if index = 2 then { statement with span = first_span } else statement)
      program
  in
  let error = error_code (F.build forged) in
  assert_equal "CLOG-E2403" error.code;
  assert_equal first_span error.span

let test_explain_records_catalog_and_limitations _ =
  let _program, plan =
    planned
      "pred source(integer::out) is det.\n\
       pred p(integer::out) is det bag.\n\
       source(1).\n\
       p(1).\n\
       p(X) :- source(X).\n"
  in
  let explanation = P.explain plan in
  assert_equal P.Supported plan.P.limitations.P.relation_multiplicity;
  assert_equal P.Deferred plan.P.limitations.P.rule_solution_multiplicity;
  assert_equal P.Deferred plan.P.limitations.P.stable_row_identity;
  assert_equal P.Supported plan.P.limitations.P.source_fact_row_identity;
  assert_equal P.Deferred
    plan.P.limitations.P.transaction_ledger_row_identity;
  assert_equal P.Deferred plan.P.limitations.P.duplicate_derivation_analysis;
  List.iter (assert_contains explanation)
    [
      "multiplicity=Bag";
      "source_occurrences=1";
      "admitted=1";
      "fact-row p id=";
      "tuple=(integer(1))";
      "semantic relation multiplicity (extensional source-fact SET/BAG admission only): Supported";
      "det bag semantics: declaration metadata plus extensional source-fact admission only; planner does not validate determinism against bag solution counts, execute rules, or analyze duplicate rule derivations";
      "semantic rule-solution multiplicity: Deferred";
      "semantic stable row identity (broad transaction/semantic identity): Deferred";
      "semantic source-fact row identity (location-bound/stable only for unchanged source): Supported";
      "semantic transaction/ledger row identity: Deferred";
      "semantic duplicate-derivation analysis: Deferred";
    ]

let suite =
  "fact_catalog"
  >::: [
         "default set and pretty" >:: test_default_set_and_pretty;
         "explicit bag" >:: test_explicit_bag_is_located_and_idempotent;
         "suffix errors" >:: test_suffix_errors_are_located_and_mapped;
         "set and bag duplicates" >:: test_set_and_bag_duplicate_catalogs;
         "typed identity and exact z" >:: test_typed_identity_and_exact_z;
         "repeat stability" >:: test_repeat_is_byte_stable_and_ids_are_location_bound;
         "direct/source equality" >:: test_direct_and_source_plans_are_equal;
         "source reorder" >:: test_reordering_preserves_relation_but_not_location_identity;
         "admitted bounds" >:: test_bounds_use_admitted_cardinality;
         "forged facts" >:: test_forged_facts_fail_closed;
         "row collision" >:: test_duplicate_row_id_collision_fails_closed;
         "catalog explain" >:: test_explain_records_catalog_and_limitations;
       ]

let () = run_test_tt_main suite
