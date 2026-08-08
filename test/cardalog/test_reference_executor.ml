open OUnit2

module R = Cabol_cardalog.Cardano_relations
module E = Cabol_cardalog.Reference_executor
module P = Cabol_cardalog.Planner
module F = Cabol_cardalog.Fact_catalog
module C = Cabol_cardalog.Checked
module T = Cabol_kernel.Types

let tx = "pred tx_signatory(payment_key_hash::out) is nondet."

let analyze ?(bounds = [ { P.predicate = "tx_signatory"; maximum = Z.of_int 3 } ])
    ?(signatories = []) source =
  match
    R.analyze_source ~filename:"c4b.clog" ~bounds
      ~signatories:(List.map T.Pub_key_hash.of_string signatories) source
  with
  | Ok value -> value
  | Error error -> assert_failure (R.format_error error)

let execute ?bounds ?signatories source =
  match E.execute (analyze ?bounds ?signatories source) with
  | Ok value -> value
  | Error error -> assert_failure (E.format_error error)

let expect_error ?(bounds = [ { P.predicate = "tx_signatory"; maximum = Z.of_int 3 } ])
    source code =
  match E.execute (analyze ~bounds source) with
  | Ok _ -> assert_failure ("accepted: " ^ source)
  | Error error -> assert_equal code error.E.code

let assert_contains label haystack needle =
  assert_bool label
    (try
       ignore (Str.search_forward (Str.regexp_string needle) haystack 0);
       true
     with Not_found -> false)

let relation result name =
  match List.find_opt
      (fun (relation : E.relation) -> String.equal relation.declaration.name name)
      result.E.relations with
  | Some relation -> relation
  | None -> assert_failure ("missing relation " ^ name)

let test_external_lookup_and_proof _ =
  let result = execute ~signatories:[ "aa"; "bb" ] tx in
  let rows =
    match E.lookup_by_inputs result ~predicate:"tx_signatory" ~inputs:[] with
    | Ok rows -> rows
    | Error error -> assert_failure (E.format_error error)
  in
  assert_equal 2 (List.length rows);
  List.iter
    (fun (row : E.row) ->
      match row.proof with
      | E.External_signatory { fixture_index; _ } ->
          assert_bool "external index is exact" (Z.geq fixture_index Z.zero)
      | E.Source_fact _ | E.External_typed _ | E.Rule_application _ ->
          assert_failure "external lookup returned a source proof")
    rows

let test_source_and_external_are_separate _ =
  let source =
    tx ^ "\npred ordinary(payment_key_hash::out) is nondet.\nordinary(alice)."
  in
  let result =
    execute ~signatories:[ "alice" ]
      ~bounds:[ { P.predicate = "tx_signatory"; maximum = Z.of_int 3 };
                { P.predicate = "ordinary"; maximum = Z.of_int 3 } ] source
  in
  let ordinary = relation result "ordinary" in
  let tx_relation = relation result "tx_signatory" in
  assert_equal 1 (List.length ordinary.rows);
  assert_equal 1 (List.length tx_relation.rows);
  (match ordinary.rows with
  | [ { proof = E.Source_fact _; _ } ] -> ()
  | _ -> assert_failure "ordinary fact lost Source_fact proof");
  (match tx_relation.rows with
  | [ { proof = E.External_signatory _; _ } ] -> ()
  | _ -> assert_failure "signatory lost External_signatory proof")

let test_lookup_validation _ =
  let source =
    tx ^ "\npred p(integer::in) is nondet.\np(1)."
  in
  let result =
    execute ~bounds:[ { P.predicate = "tx_signatory"; maximum = Z.of_int 3 };
                      { P.predicate = "p"; maximum = Z.of_int 3 } ] source
  in
  (match E.lookup_by_inputs result ~predicate:"p" ~inputs:[] with
  | Ok _ -> assert_failure "wrong lookup arity accepted"
  | Error error -> assert_equal "CLOG-E2607" error.code);
  (match E.lookup_by_inputs result ~predicate:"p"
           ~inputs:[ F.String "1" ] with
  | Ok _ -> assert_failure "wrong lookup type accepted"
  | Error error -> assert_equal "CLOG-E2608" error.code)

let test_rejections _ =
  expect_error (tx ^ "\n?- tx_signatory(X).") "CLOG-E2601";
  let negated =
    tx ^ "\npred r(string::out) is nondet.\nr(\"x\").\n\
           pred q(string::in) is nondet.\nq(\"x\").\n\
           pred p(string::out) is nondet.\n\
           p(X) :- r(X), not q(X)."
  in
  expect_error ~bounds:[ { P.predicate = "tx_signatory"; maximum = Z.of_int 3 };
                         { P.predicate = "q"; maximum = Z.of_int 3 };
                         { P.predicate = "r"; maximum = Z.of_int 3 };
                         { P.predicate = "p"; maximum = Z.of_int 3 } ]
    negated "CLOG-E2602";
  let recursive =
    tx ^ "\npred p(integer::out) is nondet.\np(1).\np(X) :- p(X)."
  in
  expect_error ~bounds:[ { P.predicate = "tx_signatory"; maximum = Z.of_int 3 };
                         { P.predicate = "p"; maximum = Z.of_int 3 } ]
    recursive "CLOG-E2603";
  let bag =
    tx ^ "\npred q(integer::out) is nondet.\npred p(integer::out) is nondet bag.\
           q(1).\np(X) :- q(X)."
  in
  expect_error ~bounds:[ { P.predicate = "tx_signatory"; maximum = Z.of_int 3 };
                         { P.predicate = "p"; maximum = Z.of_int 3 };
                         { P.predicate = "q"; maximum = Z.of_int 3 } ]
    bag "CLOG-E2605"

let test_signatory_consumer_rule _ =
  let source =
    tx ^ "\npred signer(payment_key_hash::out) is nondet.\n\
           signer(X) :- tx_signatory(X)."
  in
  let result =
    execute ~signatories:[ "aa"; "bb" ]
      ~bounds:[ { P.predicate = "tx_signatory"; maximum = Z.of_int 3 };
                { P.predicate = "signer"; maximum = Z.of_int 3 } ] source
  in
  let signer = relation result "signer" in
  assert_equal 2 (List.length signer.rows);
  List.iter
    (fun (row : E.row) ->
      match row.proof with
      | E.Rule_application { goals; _ } ->
          (match goals with
          | [ goal ] ->
              assert_equal 0 goal.scheduled_index;
              assert_equal 0 goal.source_index;
              (match goal.proof with
              | E.External_signatory _ -> ()
              | E.Source_fact _ | E.External_typed _ | E.Rule_application _ ->
                  assert_failure "signer witness is not externally proven")
          | _ -> assert_failure "signer rule has the wrong witness count")
      | E.Source_fact _ | E.External_signatory _ | E.External_typed _ ->
          assert_failure "signer row is not rule-derived")
    signer.rows

let test_planner_order_drives_execution _ =
  let source =
    tx ^ "\npred consume(integer::in) is det.\nconsume(1).\n\
           pred produce(integer::out) is det.\nproduce(1).\n\
           pred result(integer::out) is nondet.\n\
           result(X) :- consume(X), produce(X)."
  in
  let result =
    execute ~bounds:[ { P.predicate = "tx_signatory"; maximum = Z.of_int 3 };
                      { P.predicate = "consume"; maximum = Z.of_int 3 };
                      { P.predicate = "produce"; maximum = Z.of_int 3 };
                      { P.predicate = "result"; maximum = Z.of_int 3 } ] source
  in
  let result_relation = relation result "result" in
  assert_equal 1 (List.length result_relation.rows);
  match result_relation.rows with
  | [ row ] -> (match row.proof with
  | E.Rule_application { goals; _ } ->
      assert_equal [ 1; 0 ] (List.map (fun goal -> goal.E.source_index) goals);
      assert_equal [ "produce"; "consume" ]
        (List.map (fun (goal : E.goal_witness) -> goal.predicate) goals)
  | E.Source_fact _ | E.External_signatory _ | E.External_typed _ ->
      assert_failure "result row did not use its rule proof")
  | _ -> assert_failure "result relation has the wrong row count"

let test_exact_tagged_values_do_not_collide _ =
  let source =
    tx ^ "\npred ints(integer::out) is nondet.\nints(1).\n\
           pred strings(string::out) is nondet.\nstrings(\"1\").\n\
           pred names(role::out) is nondet.\nnames(alice).\n\
           pred int_copy(integer::out) is nondet.\nint_copy(X) :- ints(X).\n\
           pred string_copy(string::out) is nondet.\nstring_copy(X) :- strings(X).\n\
           pred name_copy(role::out) is nondet.\nname_copy(X) :- names(X)."
  in
  let result =
    execute ~bounds:[ { P.predicate = "tx_signatory"; maximum = Z.of_int 3 };
                      { P.predicate = "ints"; maximum = Z.of_int 3 };
                      { P.predicate = "strings"; maximum = Z.of_int 3 };
                      { P.predicate = "names"; maximum = Z.of_int 3 };
                      { P.predicate = "int_copy"; maximum = Z.of_int 3 };
                      { P.predicate = "string_copy"; maximum = Z.of_int 3 };
                      { P.predicate = "name_copy"; maximum = Z.of_int 3 } ] source
  in
  let one name =
    match (relation result name).rows with
    | [ row ] -> row.values
    | _ -> assert_failure ("unexpected row count for " ^ name)
  in
  assert_equal [ F.Integer Z.one ] (one "int_copy");
  assert_equal [ F.String "1" ] (one "string_copy");
  assert_equal [ F.Named { type_name = "role"; atom = "alice" } ] (one "name_copy")

let test_identical_rules_retain_one_primary_and_one_discard _ =
  let source =
    tx ^ "\npred seed(integer::out) is nondet.\nseed(1).\n\
           pred result(integer::out) is nondet.\n\
           result(X) :- seed(X).\nresult(X) :- seed(X)."
  in
  let bounds = [ { P.predicate = "tx_signatory"; maximum = Z.of_int 3 };
                 { P.predicate = "seed"; maximum = Z.of_int 3 };
                 { P.predicate = "result"; maximum = Z.of_int 3 } ]
  in
  let first = execute ~bounds source in
  let second = execute ~bounds source in
  let row =
    match (relation first "result").rows with
    | [ row ] -> row
    | _ -> assert_failure "identical rules produced the wrong row count"
  in
  assert_equal 1 (List.length row.discarded_derivations);
  (match row.proof with
  | E.Rule_application { goals; _ } ->
      (match goals with
      | [ goal ] -> assert_equal "seed" goal.predicate
      | _ -> assert_failure "primary proof has the wrong witness count")
  | E.Source_fact _ | E.External_signatory _ | E.External_typed _ ->
      assert_failure "primary proof was not the first rule proof");
  assert_equal (E.explain first) (E.explain second);
  assert_equal 1
    (List.length
       (match (relation second "result").rows with
       | [ row ] -> row.discarded_derivations
       | _ -> []))

let test_derived_bound_equality_and_exceed _ =
  let equal_source =
    tx ^ "\npred seed(integer::out) is nondet.\nseed(1).\n\
           pred result(integer::out) is nondet.\nresult(X) :- seed(X)."
  in
  ignore
    (execute
       ~bounds:[ { P.predicate = "tx_signatory"; maximum = Z.of_int 3 };
                 { P.predicate = "seed"; maximum = Z.of_int 3 };
                 { P.predicate = "result"; maximum = Z.one } ] equal_source);
  let exceed_source =
    tx ^ "\npred seed(integer::out) is nondet.\nseed(1).\nseed(2).\n\
           pred result(integer::out) is nondet.\nresult(X) :- seed(X)."
  in
  match
    E.execute
      (analyze
         ~bounds:[ { P.predicate = "tx_signatory"; maximum = Z.of_int 3 };
                   { P.predicate = "seed"; maximum = Z.of_int 3 };
                   { P.predicate = "result"; maximum = Z.one } ] exceed_source)
  with
  | Ok _ -> assert_failure "derived bound exceed unexpectedly passed"
  | Error error ->
      assert_equal ~printer:(fun value -> value) "CLOG-E2615" error.code;
      assert_equal ~printer:string_of_int 6 error.span.start_pos.line

let test_multiple_rules_and_provenance _ =
  let source =
    tx ^ "\npred source(integer::out) is nondet.\nsource(1).\nsource(2).\n\
           pred left(integer::out) is nondet.\n\
           left(X) :- source(X).\n\
           pred right(integer::out) is nondet.\n\
           right(X) :- source(X)."
  in
  let result =
    execute
      ~bounds:[ { P.predicate = "tx_signatory"; maximum = Z.of_int 3 };
                { P.predicate = "source"; maximum = Z.of_int 3 };
                { P.predicate = "left"; maximum = Z.of_int 3 };
                { P.predicate = "right"; maximum = Z.of_int 3 } ] source
  in
  List.iter
    (fun name ->
      let rows = (relation result name).rows in
      assert_equal 2 (List.length rows);
      List.iter
        (fun (row : E.row) ->
          match row.proof with
          | E.Rule_application { goals; _ } ->
              (match goals with
              | [ goal ] ->
                  (match goal.proof with
                  | E.Source_fact _ -> ()
                  | E.External_signatory _ | E.External_typed _ | E.Rule_application _ ->
                      assert_failure "derived provenance was not source fact")
              | _ -> assert_failure "derived rule has the wrong witness count")
          | E.Source_fact _ | E.External_signatory _ | E.External_typed _ ->
              assert_failure "derived relation row has no rule proof")
        rows)
    [ "left"; "right" ]

let test_forged_external_rows_fail_closed _ =
  let analysis = analyze ~signatories:[ "aa" ] tx in
  let signatory =
    match analysis.R.signatories.rows with
    | row :: _ -> { row with R.value = F.String "forged" }
    | [] -> assert_failure "analysis did not materialize external signer"
  in
  let forged_signatories = { analysis.R.signatories with R.rows = [ signatory ] } in
  let forged = { analysis with R.signatories = forged_signatories } in
  match E.execute forged with
  | Ok _ -> assert_failure "forged external row was accepted"
  | Error error -> assert_equal "CLOG-E2610" error.code

(* WORK ORDER determinism item: observed-call determinism validation.
   Det     -> exactly 1
   Semidet -> at most 1
   Multi   -> at least 1
   Nondet  -> any count
   Validation happens only for concrete observed calls; never observed
   predicates are not checked. *)

let det_bounds ?(extra = []) () =
  [ { P.predicate = "tx_signatory"; maximum = Z.of_int 3 } ] @ extra

let det_result_relation result =
  match List.find_opt
          (fun (relation : E.relation) ->
            String.equal relation.declaration.name "result")
      result.E.relations with
  | Some relation -> relation
  | None -> assert_failure "missing derived result relation"

let test_det_one_solution_passes _ =
  let source =
    tx
    ^ "\npred seed(integer::out) is nondet.\nseed(1).\n\
       pred lookup(integer::in) is det.\nlookup(1).\n\
       pred result(integer::out) is nondet.\n\
       result(X) :- seed(X), lookup(X)."
  in
  let result =
    execute
      ~bounds:
        (det_bounds
           ~extra:
             [
               { P.predicate = "seed"; maximum = Z.of_int 3 };
               { P.predicate = "lookup"; maximum = Z.of_int 3 };
               { P.predicate = "result"; maximum = Z.of_int 3 };
             ] ())
      source
  in
  let result_relation = det_result_relation result in
  assert_equal 1 (List.length result_relation.rows);
  let lookup_checks =
    List.filter
      (fun (check : E.call_check) ->
        String.equal check.predicate "lookup")
      result.E.call_checks
  in
  assert_equal 1 (List.length lookup_checks);
  (match lookup_checks with
  | [ check ] ->
      assert_bool "det one-solution check passed" check.passed;
      assert_equal (Z.of_int 1) check.match_count;
      assert_equal C.Det check.determinism
  | _ -> assert_failure "det one-solution call was not deduplicated")

let expect_det_error ?(extra = []) source code =
  match
    E.execute
      (analyze
         ~bounds:(det_bounds ~extra ())
         source)
  with
  | Ok _ -> assert_failure ("det source accepted: " ^ source)
  | Error error -> assert_equal ~printer:(fun v -> v) code error.code

let test_det_zero_solutions_fails _ =
  (* lookup(1) but seed(2) — the observed key [2] matches zero rows, which
     violates Det (requires exactly 1). *)
  let source =
    tx
    ^ "\npred seed(integer::out) is nondet.\nseed(2).\n\
       pred lookup(integer::in) is det.\nlookup(1).\n\
       pred result(integer::out) is nondet.\n\
       result(X) :- seed(X), lookup(X)."
  in
  expect_det_error
    ~extra:
      [
        { P.predicate = "seed"; maximum = Z.of_int 3 };
        { P.predicate = "lookup"; maximum = Z.of_int 3 };
        { P.predicate = "result"; maximum = Z.of_int 3 };
      ]
    source "CLOG-E2616"

let test_det_two_solutions_fails _ =
  (* pair(1,10) and pair(1,20): observed key [1] matches two rows, which
     violates Det (requires exactly 1). *)
  let source =
    tx
    ^ "\npred seed(integer::out) is nondet.\nseed(1).\n\
       pred pair(integer::in, integer::out) is det.\npair(1, 10).\npair(1, 20).\n\
       pred result(integer::out) is nondet.\n\
       result(Y) :- seed(X), pair(X, Y)."
  in
  expect_det_error
    ~extra:
      [
        { P.predicate = "seed"; maximum = Z.of_int 3 };
        { P.predicate = "pair"; maximum = Z.of_int 3 };
        { P.predicate = "result"; maximum = Z.of_int 3 };
      ]
    source "CLOG-E2616"

let test_nondet_zero_solutions_passes _ =
  (* nondet predicate with zero matching rows for the observed key: Nondet
     allows any count, so this passes (no result derived). *)
  let source =
    tx
    ^ "\npred seed(integer::out) is nondet.\nseed(2).\n\
       pred sink(integer::in) is nondet.\nsink(1).\n\
       pred result(integer::out) is nondet.\n\
       result(X) :- seed(X), sink(X)."
  in
  let result =
    execute
      ~bounds:
        (det_bounds
           ~extra:
             [
               { P.predicate = "seed"; maximum = Z.of_int 3 };
               { P.predicate = "sink"; maximum = Z.of_int 3 };
               { P.predicate = "result"; maximum = Z.of_int 3 };
             ] ())
      source
  in
  let result_relation = det_result_relation result in
  assert_equal ~printer:string_of_int 0 (List.length result_relation.rows);
  let sink_checks =
    List.filter
      (fun (check : E.call_check) ->
        String.equal check.predicate "sink")
      result.E.call_checks
  in
  assert_bool "nondet zero-solution call was observed"
    (List.length sink_checks >= 1);
  List.iter
    (fun (check : E.call_check) ->
      assert_bool "nondet zero-solution check passed" check.passed;
      assert_equal (Z.of_int 0) check.match_count;
      assert_equal C.Nondet check.determinism)
    sink_checks

let test_unequal_second_join_key_derives_no_row _ =
  let source =
    tx
    ^ "\npred consumer(integer::in) is nondet.\nconsumer(2).\n\
       pred producer(integer::out) is nondet.\nproducer(1).\n\
       pred result(integer::out) is nondet.\n\
       result(X) :- consumer(X), producer(X)."
  in
  let result =
    execute
      ~bounds:
        (det_bounds
           ~extra:
             [ { P.predicate = "consumer"; maximum = Z.of_int 3 };
               { P.predicate = "producer"; maximum = Z.of_int 3 };
               { P.predicate = "result"; maximum = Z.of_int 3 } ]
           ())
      source
  in
  assert_equal 0 (List.length (det_result_relation result).rows)

let test_semidet_zero_one_two _ =
  let zero_source =
    tx
    ^ "\npred seed(integer::out) is nondet.\nseed(2).\n\
       pred lookup(integer::in) is semidet.\nlookup(1).\n\
       pred result(integer::out) is nondet.\nresult(X) :- seed(X), lookup(X)."
  in
  let common_bounds =
    [ { P.predicate = "seed"; maximum = Z.of_int 3 };
      { P.predicate = "lookup"; maximum = Z.of_int 3 };
      { P.predicate = "result"; maximum = Z.of_int 3 } ]
  in
  let zero = execute ~bounds:(det_bounds ~extra:common_bounds ()) zero_source in
  assert_equal 0 (List.length (det_result_relation zero).rows);
  let one_source = String.concat "\n"
      [ tx; "pred seed(integer::out) is nondet."; "seed(1).";
        "pred lookup(integer::in) is semidet."; "lookup(1).";
        "pred result(integer::out) is nondet.";
        "result(X) :- seed(X), lookup(X)." ]
  in
  ignore (execute ~bounds:(det_bounds ~extra:common_bounds ()) one_source);
  let two_source = String.concat "\n"
      [ tx; "pred seed(integer::out) is nondet."; "seed(1).";
        "pred lookup(integer::in, integer::out) is semidet.";
        "lookup(1, 10)."; "lookup(1, 20).";
        "pred result(integer::out) is nondet.";
        "result(Y) :- seed(X), lookup(X, Y)." ]
  in
  match
    E.execute
      (analyze ~bounds:(det_bounds ~extra:common_bounds ()) two_source)
  with
  | Ok _ -> assert_failure "semidet two-solution call unexpectedly passed"
  | Error error -> assert_equal "CLOG-E2616" error.code

let test_multi_one_many_zero _ =
  let run rows expected_error =
    let source =
      tx ^ "\npred seed(integer::out) is nondet.\nseed(1).\n\
             pred lookup(integer::in, integer::out) is multi.\n" ^ rows
      ^ "pred result(integer::out) is nondet.\nresult(Y) :- seed(X), lookup(X, Y)."
    in
    match
      E.execute
        (analyze
           ~bounds:[ { P.predicate = "tx_signatory"; maximum = Z.of_int 3 };
                     { P.predicate = "seed"; maximum = Z.of_int 3 };
                     { P.predicate = "lookup"; maximum = Z.of_int 3 };
                     { P.predicate = "result"; maximum = Z.of_int 3 } ] source)
    with
    | Ok result ->
        (match expected_error with
        | None ->
            assert_bool "multi call produced no result"
              (List.length (relation result "result").rows > 0)
        | Some _ -> assert_failure "multi zero-solution call unexpectedly passed")
    | Error error ->
        (match expected_error with
        | Some code -> assert_equal code error.code
        | None -> assert_failure (E.format_error error))
  in
  run "lookup(1, 10).\n" None;
  run "lookup(1, 10).\nlookup(1, 20).\n" None;
  run "lookup(2, 10).\n" (Some "CLOG-E2616")

let test_nondet_many_solutions_passes _ =
  let source =
    tx
    ^ "\npred seed(integer::out) is nondet.\nseed(1).\n\
       pred lookup(integer::in, integer::out) is nondet.\n\
       lookup(1, 10).\nlookup(1, 20).\n\
       pred result(integer::out) is nondet.\nresult(Y) :- seed(X), lookup(X, Y)."
  in
  let result =
    execute
      ~bounds:
        [ { P.predicate = "tx_signatory"; maximum = Z.of_int 3 };
          { P.predicate = "seed"; maximum = Z.of_int 3 };
          { P.predicate = "lookup"; maximum = Z.of_int 3 };
          { P.predicate = "result"; maximum = Z.of_int 3 } ]
      source
  in
  assert_equal 2 (List.length (relation result "result").rows)

let test_call_checks_are_per_key_and_deterministic _ =
  let source =
    tx
    ^ "\npred seed(integer::out) is nondet.\nseed(1).\nseed(2).\n\
       pred lookup(integer::in, integer::out) is semidet.\n\
       lookup(1, 10).\nlookup(2, 20).\n\
       pred result(integer::out) is nondet.\nresult(Y) :- seed(X), lookup(X, Y)."
  in
  let bounds =
    [ { P.predicate = "tx_signatory"; maximum = Z.of_int 3 };
      { P.predicate = "seed"; maximum = Z.of_int 3 };
      { P.predicate = "lookup"; maximum = Z.of_int 3 };
      { P.predicate = "result"; maximum = Z.of_int 3 } ]
  in
  let result = execute ~bounds source in
  let checks =
    List.filter (fun (check : E.call_check) -> check.predicate = "lookup")
      result.call_checks
  in
  assert_equal 2 (List.length checks);
  List.iter
    (fun (check : E.call_check) ->
      assert_bool "per-key check failed" check.passed)
    checks;
  assert_equal (E.explain result) (E.explain (execute ~bounds source))

let test_call_check_duplicate_from_bag_is_one _ =
  let source =
    tx
    ^ "\npred bag_seed(integer::out) is nondet bag.\n\
       bag_seed(1).\nbag_seed(1).\n\
       pred lookup(integer::in) is semidet.\nlookup(1).\n\
       pred result(integer::out) is nondet.\nresult(X) :- bag_seed(X), lookup(X)."
  in
  let result =
    execute
      ~bounds:
        [ { P.predicate = "tx_signatory"; maximum = Z.of_int 3 };
          { P.predicate = "bag_seed"; maximum = Z.of_int 3 };
          { P.predicate = "lookup"; maximum = Z.of_int 3 };
          { P.predicate = "result"; maximum = Z.of_int 3 } ]
      source
  in
  let checks =
    List.filter (fun (check : E.call_check) -> check.predicate = "lookup")
      result.call_checks
  in
  assert_equal 1 (List.length checks)

let test_fixed_point_consumer_waits_for_producer _ =
  let source =
    tx
    ^ "\npred source(integer::out) is det.\nsource(7).\n\
       pred consumer(integer::out) is det.\nconsumer(X) :- producer(X).\n\
       pred producer(integer::out) is det.\nproducer(X) :- source(X)."
  in
  let bounds =
    [ { P.predicate = "tx_signatory"; maximum = Z.of_int 3 };
      { P.predicate = "source"; maximum = Z.of_int 3 };
      { P.predicate = "consumer"; maximum = Z.of_int 3 };
      { P.predicate = "producer"; maximum = Z.of_int 3 } ]
  in
  let result = execute ~bounds source in
  assert_equal [ "consumer"; "producer" ]
    (List.map (fun (rule : P.rule_plan) -> rule.head.predicate)
       result.analysis.rules);
  match (relation result "consumer").rows with
  | [ { values = [ F.Integer value ]; proof = E.Rule_application { goals; _ }; _ } ] ->
      assert_equal (Z.of_int 7) value;
      (match goals with
      | [ consumer_goal ] ->
          assert_equal "producer" consumer_goal.predicate;
          (match consumer_goal.proof with
          | E.Rule_application { goals; _ } ->
              (match goals with
              | [ producer_goal ] ->
                  assert_equal "source" producer_goal.predicate;
                  (match producer_goal.proof with
                  | E.Source_fact _ -> ()
                  | E.External_signatory _ | E.External_typed _ | E.Rule_application _ ->
                      assert_failure "producer proof did not reach the source fact")
              | _ -> assert_failure "producer witness is missing")
          | E.Source_fact _ | E.External_signatory _ | E.External_typed _ ->
              assert_failure "consumer witness was not producer-derived")
      | _ -> assert_failure "consumer witness is missing")
  | _ -> assert_failure "fixed-point consumer row or proof is missing"

let test_unobserved_det_is_not_globally_rejected _ =
  let source =
    tx ^ "\npred unused(integer::in) is det.\nunused(1)."
  in
  let result =
    execute
      ~bounds:[ { P.predicate = "tx_signatory"; maximum = Z.of_int 3 };
                { P.predicate = "unused"; maximum = Z.of_int 3 } ]
      source
  in
  assert_equal [] result.call_checks

let test_forged_scheduled_state_fails_closed _ =
  let source =
    tx ^ "\npred seed(integer::out) is nondet.\nseed(1).\n\
           pred result(integer::out) is nondet.\nresult(X) :- seed(X)."
  in
  let analysis = analyze
      ~bounds:[ { P.predicate = "tx_signatory"; maximum = Z.of_int 3 };
                { P.predicate = "seed"; maximum = Z.of_int 3 };
                { P.predicate = "result"; maximum = Z.of_int 3 } ]
      source
  in
  let forged_rule =
    match analysis.R.planner.P.rules with
    | [ (rule : P.rule_plan) ] ->
        (match rule.goals with
        | [ goal ] ->
            let bad_goal : P.scheduled_goal =
              { goal with binding_before = [ "forged" ] }
            in
            { rule with goals = [ bad_goal ] }
        | _ -> assert_failure "unexpected scheduled goal count")
    | _ -> assert_failure "unexpected rule count"
  in
  let forged_planner =
    { analysis.R.planner with P.rules = [ forged_rule ] }
  in
  let forged = { analysis with R.planner = forged_planner } in
  match E.execute forged with
  | Ok _ -> assert_failure "forged scheduled state was accepted"
  | Error error -> assert_equal "CLOG-E2611" error.code

let test_call_checks_recorded_in_explain _ =
  let source =
    tx
    ^ "\npred seed(integer::out) is nondet.\nseed(1).\n\
       pred lookup(integer::in) is det.\nlookup(1).\n\
       pred result(integer::out) is nondet.\n\
       result(X) :- seed(X), lookup(X)."
  in
  let result =
    execute
      ~bounds:
        (det_bounds
           ~extra:
             [
               { P.predicate = "seed"; maximum = Z.of_int 3 };
               { P.predicate = "lookup"; maximum = Z.of_int 3 };
               { P.predicate = "result"; maximum = Z.of_int 3 };
             ] ())
      source
  in
  let explanation = E.explain result in
  assert_contains "explain records call-check" explanation "call-check";
  assert_contains "explain records determinism" explanation "determinism=det";
  assert_contains "explain records match count" explanation "match_count=1";
  assert_contains "explain records passed flag" explanation "passed=true"

let test_explain_contains_evidence _ =
  let result = execute ~signatories:[ "aa" ] tx in
  let explanation = E.explain result in
  assert_contains "explain documents bounds" explanation "bound predicate=tx_signatory";
  assert_contains "explain renders external proof" explanation "external-proof";
  assert_contains "explain claims observed-call determinism supported" explanation
    "observed-call determinism validation Supported"

let suite =
  "reference_executor"
  >::: [ "external lookup and proof" >:: test_external_lookup_and_proof;
         "source and external provenance" >:: test_source_and_external_are_separate;
         "lookup validation" >:: test_lookup_validation;
         "validation rejections" >:: test_rejections;
         "signatory consumer rule" >:: test_signatory_consumer_rule;
         "planner order drives execution" >:: test_planner_order_drives_execution;
         "exact tagged values" >:: test_exact_tagged_values_do_not_collide;
         "identical rules" >:: test_identical_rules_retain_one_primary_and_one_discard;
         "derived bounds" >:: test_derived_bound_equality_and_exceed;
         "multiple rules and provenance" >:: test_multiple_rules_and_provenance;
         "forged external rows" >:: test_forged_external_rows_fail_closed;
         "det one-solution passes" >:: test_det_one_solution_passes;
         "det zero-solutions fails" >:: test_det_zero_solutions_fails;
         "det two-solutions fails" >:: test_det_two_solutions_fails;
         "nondet zero-solutions passes" >:: test_nondet_zero_solutions_passes;
         "unequal second join key" >:: test_unequal_second_join_key_derives_no_row;
         "semidet zero one two" >:: test_semidet_zero_one_two;
         "multi one many zero" >:: test_multi_one_many_zero;
         "nondet many-solutions passes" >:: test_nondet_many_solutions_passes;
         "call checks per key" >:: test_call_checks_are_per_key_and_deterministic;
         "call check bag dedup" >:: test_call_check_duplicate_from_bag_is_one;
         "forged scheduled state" >:: test_forged_scheduled_state_fails_closed;
         "fixed-point consumer" >:: test_fixed_point_consumer_waits_for_producer;
         "unobserved det" >:: test_unobserved_det_is_not_globally_rejected;
         "call checks in explain" >:: test_call_checks_recorded_in_explain;
         "explain evidence" >:: test_explain_contains_evidence ]

let () = run_test_tt_main suite
