open OUnit2

module S = Cabol_cardalog.Syntax
module C = Cabol_cardalog.Checked

let parse ?(filename = "checked.clog") source = match S.parse ~filename source with
  | Ok program -> program
  | Error error -> assert_failure (S.format_error error)

let check ?filename source = C.check_program (parse ?filename source)

let error ?filename source =
  match check ?filename source with
  | Ok _ -> assert_failure "expected a checked-program error"
  | Error error -> error

let ok ?filename source =
  match check ?filename source with
  | Ok program -> program
  | Error error -> assert_failure (C.format_error error)

let assert_code code source =
  let actual = error source in
  assert_equal ~printer:(fun value -> value) code actual.code;
  actual

let test_valid_declarations_facts_rules_queries _ =
  ignore
    (ok
       "pred source(integer::out) is semidet.\n\
        pred p(integer::in, string::out) is multi.\n\
        pred q(integer::in) is nondet.\n\
        source(1).\n\
        p(1, \"ok\").\n\
        q(1) :- source(X), p(X, Y).\n\
        ?- source(X), p(X, Y).\n")

let test_all_determinisms_and_modes _ =
  match
    ok
      "pred a(integer::in) is det.\n\
       pred b(integer::out) is semidet.\n\
       pred c(string::in, integer::out) is multi.\n\
       pred d(string::out, integer::in) is nondet.\n"
  with
  | [ { C.form = C.Predicate a; _ };
      { C.form = C.Predicate b; _ };
      { C.form = C.Predicate c; _ };
      { C.form = C.Predicate d; _ } ] ->
      assert_equal [ "a"; "b"; "c"; "d" ]
        (List.map (fun declaration -> declaration.C.name) [ a; b; c; d ]);
      assert_equal [ C.In ] (List.map (fun argument -> argument.C.mode) a.arguments);
      assert_equal [ C.Out ] (List.map (fun argument -> argument.C.mode) b.arguments);
      assert_equal [ C.In; C.Out ]
        (List.map (fun argument -> argument.C.mode) c.arguments);
      assert_equal [ C.Out; C.In ]
        (List.map (fun argument -> argument.C.mode) d.arguments);
      assert_equal C.Det a.determinism;
      assert_equal C.Semidet b.determinism;
      assert_equal C.Multi c.determinism;
      assert_equal C.Nondet d.determinism
  | _ -> assert_failure "unexpected checked declaration shape"

let test_integer_literal_preserves_huge_z _ =
  let value = "999999999999999999999999999999999999999999999999" in
  match ok ("pred p(integer::in) is det.\np(" ^ value ^ ").\n") with
  | [ _; { C.form = C.Fact atom; _ } ] -> (
      match (List.hd atom.arguments).source with
      | S.Integer_literal actual -> assert_equal value (Z.to_string actual)
      | _ -> assert_failure "expected integer literal")
  | _ -> assert_failure "unexpected checked program shape"

let test_named_nominal_fact _ =
  match ok "pred p(role::in) is det.\np(alice).\n" with
  | [ _; { C.form = C.Fact atom; _ } ] ->
      assert_equal (C.Named "role") (List.hd atom.arguments).typ
  | _ -> assert_failure "unexpected checked program shape"

(** GPT-5.6-sol scope fix: quoted exact-56-hex is payment_key_hash-only.
    Non-payment Named types keep the atom-only contract. *)
let exact_56_hex = "070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3"

let test_role_rejects_exact_56_hex_quoted_literal _ =
  let err =
    assert_code "CLOG-E2002"
      (Printf.sprintf "pred p(role::in) is det.\np(\"%s\").\n" exact_56_hex)
  in
  assert_bool "role refusal mentions role or string"
    (let m = String.lowercase_ascii err.message in
     let has needle =
       let n = String.length needle and mlen = String.length m in
       let rec go i =
         i + n <= mlen && (String.sub m i n = needle || go (i + 1))
       in
       n = 0 || go 0
     in
     has "role" || has "string" || has "atom")

let test_role_teaching_atom_remains_valid _ =
  match ok "pred p(role::in) is det.\np(alice).\n" with
  | [ _; { C.form = C.Fact atom; _ } ] -> (
      match (List.hd atom.arguments).source with
      | S.Atom "alice" ->
          assert_equal (C.Named "role") (List.hd atom.arguments).typ
      | _ -> assert_failure "expected teaching atom alice")
  | _ -> assert_failure "unexpected checked program shape"

let test_payment_key_hash_admits_exact_56_hex_quoted _ =
  match
    ok
      (Printf.sprintf
         "pred p(payment_key_hash::in) is det.\np(\"%s\").\n" exact_56_hex)
  with
  | [ _; { C.form = C.Fact atom; _ } ] -> (
      match (List.hd atom.arguments).source with
      | S.String_literal hex ->
          assert_equal exact_56_hex hex;
          assert_equal (C.Named "payment_key_hash")
            (List.hd atom.arguments).typ
      | _ -> assert_failure "expected quoted payment_key_hash literal")
  | _ -> assert_failure "unexpected checked program shape"

let test_malformed_payment_key_hash_literal_distinct_code _ =
  let bad = String.make 55 '0' ^ "g" in
  ignore
    (assert_code "CLOG-E2013"
       (Printf.sprintf
          "pred p(payment_key_hash::in) is det.\np(\"%s\").\n" bad))

(** FAM-2/LD-D4: a free atom is never a key, in facts and in rule bodies. *)
let test_free_atom_in_payment_key_hash_fact_refused _ =
  ignore
    (assert_code "CLOG-E2013"
       "pred p(payment_key_hash::in) is det.\np(alice).\n")

let test_free_atom_in_payment_key_hash_body_goal_refused _ =
  ignore
    (assert_code "CLOG-E2013"
       "pred p(payment_key_hash::in) is det.\n\
        pred q(integer::out) is semidet.\n\
        q(1) :- p(alice).\n")

let test_type_mismatch _ =
  ignore (assert_code "CLOG-E2002" "pred p(integer::in) is det.\np(\"x\").\n")

let test_variable_type_conflict _ =
  ignore
    (assert_code "CLOG-E2004"
       "pred p(integer::in, string::in) is det.\n\
        pred q(integer::out) is det.\n\
        q(X) :- p(X, X).\n")

let test_fact_groundness_has_priority _ =
  ignore
    (assert_code "CLOG-E2005"
       "pred p(integer::in, string::in) is det.\np(X, X).\n")

let test_compound_typing_is_not_recursive _ =
  ignore
    (assert_code "CLOG-E2008"
       "pred p(integer::in) is det.\np(wrapper(X)).\n")

let test_undeclared_fact _ =
  ignore (assert_code "CLOG-E2001" "missing(1).\n")

let test_undeclared_rule_head _ =
  ignore (assert_code "CLOG-E2001" "missing(X) :- known(X).\n")

let test_undeclared_rule_body _ =
  ignore (assert_code "CLOG-E2001" "pred p(integer::in) is det.\np(X) :- missing(X).\n")

let test_undeclared_query _ =
  ignore (assert_code "CLOG-E2001" "?- missing(1).\n")

let test_out_to_in_success _ =
  ignore
    (ok
       "pred produce(integer::out) is det.\n\
        pred consume(integer::in) is det.\n\
        consume(X) :- produce(X).\n")

let test_out_to_in_reversal_rejected _ =
  let actual =
    assert_code "CLOG-E2003"
      "pred produce(integer::out) is det.\n\
       pred consume(integer::in) is det.\n\
       consume(X) :- consume(X), produce(X).\n"
  in
  assert_equal "checked.clog" actual.span.start_pos.filename;
  assert_equal 3 actual.span.start_pos.line;
  assert_equal 23 actual.span.start_pos.column;
  assert_equal 24 actual.span.end_pos.column

let test_non_variable_out_rejected _ =
  ignore
    (assert_code "CLOG-E2009"
       "pred produce(integer::out) is det.\n\
        pred consume(integer::in) is det.\n\
        consume(X) :- produce(1).\n")

let test_negation_head_safety _ =
  ignore
    (assert_code "CLOG-E2007"
       "pred known(integer::in) is semidet.\n\
        pred result(integer::out) is semidet.\n\
        result(X) :- known(1).\n")

let test_negation_unbound_variable _ =
  ignore
    (assert_code "CLOG-E2006"
       "pred blocked(integer::in) is semidet.\n\
        pred result(integer::in) is semidet.\n\
        result(X) :- not blocked(Y).\n")

let test_negation_rejects_ground_out _ =
  let actual =
    assert_code "CLOG-E2009"
      "pred blocked(integer::out) is semidet.\n\
       ?- not blocked(1).\n"
  in
  assert_equal 2 actual.span.start_pos.line

let test_negation_rejects_bound_out _ =
  ignore
    (assert_code "CLOG-E2009"
       "pred source(integer::out) is det.\n\
        pred blocked(integer::out) is semidet.\n\
        pred result(integer::out) is semidet.\n\
        result(X) :- source(X), not blocked(X).\n")

let test_public_ast_negated_arity_is_located _ =
  let declaration =
    match
      parse ~filename:"negated-arity.clog"
        "pred blocked(integer::in) is semidet.\n"
    with
    | [ declaration ] -> declaration
    | _ -> assert_failure "unexpected declaration shape"
  in
  let atom_span =
    {
      S.start_pos =
        { filename = "negated-arity.clog"; line = 2; column = 8 };
      end_pos = { filename = "negated-arity.clog"; line = 2; column = 16 };
    }
  in
  let atom =
    {
      S.predicate = { node = "blocked"; span = atom_span };
      arguments = [];
    }
  in
  let goal =
    {
      S.node =
        {
          S.negated = true;
          atom = { node = atom; span = atom_span };
          aggregate = None;
          comparison = None;
          arithmetic = None;
        };
      span = atom_span;
    }
  in
  let query = { S.node = S.Query [ goal ]; span = atom_span } in
  match C.check_program [ declaration; query ] with
  | Ok _ -> assert_failure "negated arity mismatch unexpectedly checked"
  | Error actual ->
      assert_equal "CLOG-E2002" actual.code;
      assert_equal atom_span actual.span

let test_negation_all_in_is_consumptive _ =
  match
    ok
      "pred source(integer::out) is det.\n\
       pred blocked(integer::in) is semidet.\n\
       pred result(integer::out) is semidet.\n\
       result(X) :- source(X), not blocked(X).\n"
  with
  | [ _; _; _;
      { C.form = C.Rule { C.body = [ _; negated ]; _ }; _ } ] ->
      assert_bool "negation does not bind"
        (negated.binding_before = negated.binding_after);
      assert_bool "negation sees produced variable"
        (List.mem "X" negated.binding_before &&
         List.mem "X" negated.binding_after)
  | _ -> assert_failure "unexpected checked negation rule shape"

let test_anonymous_fact _ =
  ignore
    (assert_code "CLOG-E2011" "pred p(integer::in) is det.\np(_).\n")

let test_anonymous_head _ =
  ignore
    (assert_code "CLOG-E2011"
       "pred p(integer::in) is det.\n\
        pred q(integer::out) is det.\n\
        q(_) :- p(1).\n")

let test_anonymous_positive_goal _ =
  ignore
    (assert_code "CLOG-E2011"
       "pred p(integer::in) is det.\n\
        pred q(integer::in) is det.\n\
        q(X) :- p(_).\n")

let test_anonymous_negative_goal _ =
  ignore
    (assert_code "CLOG-E2011"
       "pred p(integer::in) is semidet.\n\
        ?- not p(_).\n")

let test_anonymous_negative_out_goal _ =
  ignore
    (assert_code "CLOG-E2011"
       "pred p(integer::out) is semidet.\n\
        ?- not p(_).\n")

let test_anonymous_query _ =
  ignore
    (assert_code "CLOG-E2011"
       "pred p(integer::in) is det.\n\
        ?- p(_).\n")

let test_named_underscore_variable_unifies _ =
  ignore
    (assert_code "CLOG-E2004"
       "pred p(integer::in, string::in) is det.\n\
        ?- p(_X, _X).\n")

let test_exact_second_site_span _ =
  let actual =
    assert_code "CLOG-E2004"
      "pred p(integer::in, string::in) is det.\n\
       ?- p(X, X).\n"
  in
  assert_equal "checked.clog" actual.span.start_pos.filename;
  assert_equal 2 actual.span.start_pos.line;
  assert_equal 9 actual.span.start_pos.column;
  assert_equal 10 actual.span.end_pos.column;
  assert_bool "diagnostic includes half-open span"
    (let text = C.format_error actual in
     String.length text > 0 &&
     try ignore (Str.search_forward (Str.regexp "checked.clog:2:9-2:10") text 0); true
     with Not_found -> false)

let test_binding_snapshots_source_order _ =
  match
    ok
      "pred source(integer::out) is det.\n\
       pred use(integer::in) is det.\n\
       pred result(integer::out) is det.\n\
       result(X) :- source(X), use(X).\n"
  with
  | [ _; _; _; { C.form = C.Rule rule; _ } ] ->
      let first, second = (List.nth rule.body 0, List.nth rule.body 1) in
      assert_equal [] first.binding_before;
      assert_equal [ "X" ] first.binding_after;
      assert_equal [ "X" ] second.binding_before;
      assert_equal [ "X" ] second.binding_after
  | _ -> assert_failure "unexpected checked rule shape"

let test_reentrant_checking _ =
  let first = ok ~filename:"first.clog" "pred first(integer::in) is det.\nfirst(1).\n" in
  let failure =
    let actual =
      match error ~filename:"failure.clog"
          "pred failed(integer::in) is det.\nfailed(\"x\").\n" with
      | error -> error
    in
    assert_equal "failure.clog" actual.span.start_pos.filename;
    actual
  in
  assert_equal "CLOG-E2002" failure.code;
  let second =
    ok ~filename:"second.clog"
      "pred second(string::in) is det.\nsecond(\"ok\").\n"
  in
  (match first with
   | [ { C.form = C.Predicate declaration; _ };
       { C.form = C.Fact fact; _ } ] ->
       assert_equal "first" declaration.name;
       assert_equal C.Integer (List.hd declaration.arguments).typ;
       assert_equal C.Integer (List.hd fact.arguments).typ
   | _ -> assert_failure "unexpected reentrant first result");
  match second with
  | [ { C.form = C.Predicate declaration; _ }; { C.form = C.Fact fact; _ } ] ->
      assert_equal "second" declaration.name;
      assert_equal C.String (List.hd declaration.arguments).typ;
      assert_equal C.String (List.hd fact.arguments).typ
  | _ -> assert_failure "unexpected reentrant second result"

let test_legacy_relcore_characterization _ =
  let open Cabol_cardalog.Relcore in
  let base = assert_fact empty_base { pred = "p"; args = [ TStr "a" ] } in
  assert_equal 1 (List.length (pred_atoms base "p"));
  let safe =
    { name = "safe"; head = "p"; head_args = [ PVar "X" ];
      body = [ pos "q" [ PVar "X" ] ]; det = Det }
  in
  let unsafe =
    { safe with name = "unsafe"; body = [] }
  in
  assert_equal (Ok ()) (check_mode safe);
  assert_equal
    (Error "CLOG-E1004 rule unsafe: head variable(s) X not bound by body")
    (check_mode unsafe)

let test_legacy_surface_characterization _ =
  let compiled = Cabol_cardalog.Surface.compile "FACT payment(1).\nTHRESHOLD 1.\n" in
  assert_bool "legacy Surface compile artifacts present"
    (Option.is_some compiled.artifacts);
  match Cabol_cardalog.Surface.parse "FACT payment(1).\nTHRESHOLD 1.\n" with
  | Ok [ Cabol_cardalog.Surface.Fact { pred; args; _ };
         Cabol_cardalog.Surface.Threshold { value; _ } ] ->
      assert_equal "payment" pred;
      assert_equal [ 1 ] args;
      assert_equal 1 value
  | _ -> assert_failure "legacy Surface characterization changed"

let suite =
  "checked"
  >::: [
         "valid declarations/facts/rules/queries" >:: test_valid_declarations_facts_rules_queries;
         "all determinisms and modes" >:: test_all_determinisms_and_modes;
         "huge Z preservation" >:: test_integer_literal_preserves_huge_z;
         "named nominal fact" >:: test_named_nominal_fact;
         "role rejects exact 56-hex quoted literal"
         >:: test_role_rejects_exact_56_hex_quoted_literal;
         "role teaching atom remains valid"
         >:: test_role_teaching_atom_remains_valid;
         "payment_key_hash admits exact 56-hex quoted"
         >:: test_payment_key_hash_admits_exact_56_hex_quoted;
         "malformed payment_key_hash literal distinct code"
         >:: test_malformed_payment_key_hash_literal_distinct_code;
         "free atom in payment_key_hash fact refused"
         >:: test_free_atom_in_payment_key_hash_fact_refused;
         "free atom in payment_key_hash body goal refused"
         >:: test_free_atom_in_payment_key_hash_body_goal_refused;
         "type mismatch" >:: test_type_mismatch;
         "variable type conflict" >:: test_variable_type_conflict;
         "fact groundness priority" >:: test_fact_groundness_has_priority;
         "compound typing" >:: test_compound_typing_is_not_recursive;
         "undeclared fact" >:: test_undeclared_fact;
         "undeclared rule head" >:: test_undeclared_rule_head;
         "undeclared rule body" >:: test_undeclared_rule_body;
         "undeclared query" >:: test_undeclared_query;
         "out to in success" >:: test_out_to_in_success;
         "out to in reversal" >:: test_out_to_in_reversal_rejected;
         "non-variable out" >:: test_non_variable_out_rejected;
         "negation head safety" >:: test_negation_head_safety;
         "negation unbound variable" >:: test_negation_unbound_variable;
         "negation ground out" >:: test_negation_rejects_ground_out;
         "negation bound out" >:: test_negation_rejects_bound_out;
         "public AST negated arity" >:: test_public_ast_negated_arity_is_located;
         "negation all in" >:: test_negation_all_in_is_consumptive;
         "anonymous fact" >:: test_anonymous_fact;
         "anonymous head" >:: test_anonymous_head;
         "anonymous positive goal" >:: test_anonymous_positive_goal;
         "anonymous negative goal" >:: test_anonymous_negative_goal;
         "anonymous negative out goal" >:: test_anonymous_negative_out_goal;
         "anonymous query" >:: test_anonymous_query;
         "named underscore variable" >:: test_named_underscore_variable_unifies;
         "second-site span" >:: test_exact_second_site_span;
         "binding snapshots" >:: test_binding_snapshots_source_order;
         "reentrancy" >:: test_reentrant_checking;
         "legacy Relcore" >:: test_legacy_relcore_characterization;
         "legacy Surface" >:: test_legacy_surface_characterization;
       ]

let () = run_test_tt_main suite
