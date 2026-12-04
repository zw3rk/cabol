(* T-L (gap-closure 2026-10-03) — cardalog validity upper bound + strict
   fences.

   The two new reserved views (WO-T-L): [tx_validity_end] reads the
   interval's finite UPPER bound (closed: "valid through u"); the
   non-strict upper-bound fence spells as the attested comparison over it
   ([End <= t], CLG-07 law); [tx_validity_strict_before] is the strict
   fence, computed at call time ([u < t] — the one-tick corner pinned).
   An infinite (absent) upper bound fails every upper-bound view closed:
   the readable view materializes exactly zero rows, the fence accepts no
   bound — fail-closed, never wall-clock, never a sentinel.

   Evidence classes per the work order: (a) positive semantics on
   concrete fixtures through Reference_executor, (b) boundary-tick tests
   (t-1, t, t+1 — strict vs non-strict discriminated at t = u), (c) the
   infinite-upper-bound fail-closed corner, (d) located diagnostics. *)

open OUnit2

module R = Cabol_cardalog.Cardano_relations
module E = Cabol_cardalog.Reference_executor
module RT = Cabol_cardalog.Reference_runtime
module RTY = Cabol_cardalog.Reference_types
module P = Cabol_cardalog.Planner
module S = Cabol_cardalog.Syntax
module F = Cabol_cardalog.Fact_catalog
module C = Cabol_cardalog.Checked

let signatory_decl = "pred tx_signatory(payment_key_hash::out) is nondet."

let end_decl = "pred tx_validity_end(integer::out) is semidet."

let fence_decl = "pred tx_validity_strict_before(integer::in) is semidet."

let declared_bounds source =
  (* Every declaration needs a finite bound, and a bound may not name an
     undeclared predicate — so derive the bound list from the source. *)
  let names =
    match S.parse ~filename:"tl.clog" source with
    (* Sources that intentionally duplicate a declaration fail at the
       parse conflict before bounds matter; the derived list is empty. *)
    | Error _ -> []
    | Ok program ->
        List.filter_map
          (fun (statement : S.statement S.located) ->
            match statement.S.node with
            | S.Predicate declaration ->
                Some
                  { P.predicate = declaration.S.name.S.node;
                    maximum = Z.of_int 8 }
            | S.Fact _ | S.Rule _ | S.Query _ -> None)
          program
  in
  let seen = Hashtbl.create 8 in
  List.filter
    (fun (bound : P.finite_bound) ->
      if Hashtbl.mem seen bound.P.predicate then false
      else (
        Hashtbl.add seen bound.P.predicate ();
        true))
    names

let analyze ?(filename = "tl.clog") ?validity_upper source =
  match
    R.analyze_source ~filename ~bounds:(declared_bounds source) ?validity_upper
      source
  with
  | Ok value -> value
  | Error error -> assert_failure (R.format_error error)

let expect_error ?validity_upper source code =
  match
    R.analyze_source ~filename:"tl.clog" ~bounds:(declared_bounds source)
      ?validity_upper source
  with
  | Ok _ -> assert_failure ("accepted source: " ^ source)
  | Error error ->
      assert_equal ~msg:(Printf.sprintf "diagnostic code for %S" source)
        ~printer:(fun s -> s) code error.R.code;
      error

let assert_contains label haystack needle =
  assert_bool label
    (try
       ignore (Str.search_forward (Str.regexp_string needle) haystack 0);
       true
     with Not_found -> false)

let assert_span_is line column error =
  assert_equal ~msg:"diagnostic start line" ~printer:string_of_int line
    error.R.span.S.start_pos.S.line;
  assert_equal ~msg:"diagnostic start column" ~printer:string_of_int column
    error.R.span.S.start_pos.S.column

let execute analysis =
  match E.execute analysis with
  | Ok result -> result
  | Error error -> assert_failure (E.format_error error)

let relation_of result name =
  match
    List.find_opt
      (fun (relation : E.relation) ->
        String.equal relation.declaration.C.name name)
      result.E.relations
  with
  | Some relation -> relation
  | None -> assert_failure ("missing relation " ^ name)

let rows_of result name =
  let relation = relation_of result name in
  List.map (fun (row : E.row) -> row.E.values) relation.E.rows

let assert_rows_equal label result name expected =
  let rows = rows_of result name in
  let printer rows = String.concat ";" (List.map F.string_of_tuple rows) in
  assert_equal ~msg:label ~printer expected rows

let assert_fence_call_check label result bound ~passed ~match_count =
  let check =
    List.find_opt
      (fun (check : E.call_check) ->
        String.equal check.E.predicate "tx_validity_strict_before")
      result.E.call_checks
  in
  match check with
  | None -> assert_failure (label ^ ": fence call has no observed check")
  | Some check ->
      assert_bool (label ^ ": fence call passed its semidet determinism")
        check.E.passed;
      assert_equal ~msg:(label ^ ": fence match_count (observed, not hardcoded)")
        ~printer:Z.to_string match_count check.E.match_count;
      (match check.E.inputs with
       | [ F.Integer observed_bound ] ->
           assert_equal ~msg:(label ^ ": fence input is the ground bound")
             ~printer:Z.to_string bound observed_bound
       | inputs ->
           assert_failure
             (label ^ ": fence input is not one Integer bound: "
             ^ F.string_of_tuple inputs));
      assert_bool (label ^ ": fence call passed flag") passed

(* ------------------------------------------------------------------ *)
(* {1 (a) Check-positive: each view on a minimal module} *)

let test_check_positive_minimal_modules _ =
  let end_module = signatory_decl ^ "\n" ^ end_decl ^ "\n" in
  let fence_module = signatory_decl ^ "\n" ^ fence_decl ^ "\n" in
  (* Both analyze without an upper-bound fixture: the absent fixture is
     the infinite corner, an accepted program state, not an error. *)
  let end_analysis = analyze end_module in
  assert_bool "tx_validity_end is a reserved declaration of the analysis"
    (List.exists
       (fun (reserved : R.reserved_declaration) ->
         String.equal reserved.declaration.C.name "tx_validity_end")
       end_analysis.R.reserved_relations);
  assert_equal ~msg:"the absent fixture is the infinite upper bound" None
    end_analysis.R.validity_upper;
  let fence_analysis = analyze fence_module in
  assert_bool "tx_validity_strict_before is a reserved declaration"
    (List.exists
       (fun (reserved : R.reserved_declaration) ->
         String.equal reserved.declaration.C.name "tx_validity_strict_before")
       fence_analysis.R.reserved_relations);
  assert_equal ~msg:"the fence-only module also reads the absent fixture as infinite"
    None fence_analysis.R.validity_upper

(* ------------------------------------------------------------------ *)
(* {1 (b) Positive semantics on concrete fixtures} *)

let end_reader =
  signatory_decl ^ "\n\
   " ^ end_decl
  ^ "\n\
   pred end(integer::out) is semidet.\n\
   end(E) :- tx_validity_end(E).\n"

let test_validity_end_reads_the_finite_upper_bound _ =
  (* 2024-01-01T00:00:00Z in POSIX ms. *)
  let upper = Z.of_int 1704067200000 in
  let analysis = analyze ~validity_upper:upper end_reader in
  assert_equal ~printer:(function
    | Some u -> Z.to_string u | None -> "infinite") (Some upper)
    analysis.R.validity_upper;
  (* The view materializes the single closed row "valid through u" with
     typed external provenance. *)
  (match analysis.R.validity_end.R.rows with
   | [ row ] ->
       assert_equal ~msg:"the fixture row is the closed upper bound"
         ~printer:F.string_of_tuple [ F.Integer upper ] row.R.values;
       assert_bool "the row carries tx_validity_end provenance"
         (row.R.origin.R.relation = R.Tx_validity_end);
       assert_equal ~msg:"fixture index is zero-based" ~printer:Z.to_string
         Z.zero row.R.origin.R.fixture_index
   | rows ->
       assert_failure
         (Printf.sprintf "expected one validity_end row, found %d"
            (List.length rows)));
  let result = execute analysis in
  assert_rows_equal "the policy goal reads the closed upper bound" result
    "end" [ [ F.Integer upper ] ];
  assert_contains "the explain tree names the upper-bound table"
    (R.explain analysis)
    "external ledger-origin fixture relation tx_validity_end"

let test_non_strict_fence_is_the_attested_comparison _ =
  (* CLG-07 law: read the bound through the relation, compare once with
     both sides ground. The non-strict upper fence is `End <= t`. *)
  let upper = Z.of_int 1000 in
  let module_for tick =
    analyze ~validity_upper:upper
      (signatory_decl ^ "\n\
        " ^ end_decl
      ^ "\n\
        pred before(integer::out) is semidet.\n\
        before(E) :- tx_validity_end(E), E <= " ^ Z.to_string tick ^ ".\n")
  in
  (* t-1 = 999: the interval ends after the bound — fence fails, and the
     failing comparison is recorded with passed=false. *)
  let before_tick = execute (module_for (Z.of_int 999)) in
  assert_rows_equal "u=1000 is not <= 999" before_tick "before" [];
  (match
     List.filter (fun (check : E.comparison_check) -> not check.E.passed)
       before_tick.E.comparison_checks
   with
   | [ check ] ->
       assert_equal ~printer:Z.to_string upper check.E.left;
       assert_equal ~printer:Z.to_string (Z.of_int 999) check.E.right;
       assert_bool "the fence comparison is Less_equal"
         (check.E.operator = S.Less_equal)
   | checks ->
       assert_failure
         (Printf.sprintf "expected one failing comparison, found %d"
            (List.length checks)));
  (* t = 1000: closed bound means "valid through t", so u <= t holds —
     the non-strict fence accepts exactly at the bound tick. *)
  let at_tick = execute (module_for upper) in
  assert_rows_equal "u=1000 is <= 1000 (closed bound)" at_tick "before"
    [ [ F.Integer upper ] ];
  (* t+1 = 1001: strictly inside — accepted. *)
  let after_tick = execute (module_for (Z.of_int 1001)) in
  assert_rows_equal "u=1000 is <= 1001" after_tick "before"
    [ [ F.Integer upper ] ]

let strict_fence_module bound_literal =
  (* The datum-deadline stand-in: a ground fact relation the policy joins
     before the fence goal, the way a decoded datum deadline joins. *)
  signatory_decl ^ "\n\
   " ^ fence_decl
  ^ "\n\
   pred deadline(integer::out) is semidet.\n\
   deadline(" ^ bound_literal ^ ").\n\
   pred gate(integer::out) is semidet.\n\
   gate(D) :- deadline(D), tx_validity_strict_before(D).\n"

let test_strict_fence_boundary_ticks _ =
  let upper = Z.of_int 1000 in
  (* t-1 = 999: u < t is false — the fence rejects. *)
  let before_tick = execute (analyze ~validity_upper:upper (strict_fence_module "999")) in
  assert_rows_equal "u=1000 is not strictly before 999" before_tick "gate" [];
  assert_fence_call_check "strict fence at t-1" before_tick (Z.of_int 999)
    ~passed:true ~match_count:Z.zero;
  (* t = 1000: the one-tick corner — u = t is NOT strictly before t, so
     the strict fence rejects where the non-strict comparison accepted. *)
  let at_tick = execute (analyze ~validity_upper:upper (strict_fence_module "1000")) in
  assert_rows_equal "u=1000 is not strictly before 1000 (one-tick corner)"
    at_tick "gate" [];
  assert_fence_call_check "strict fence at t" at_tick upper ~passed:true
    ~match_count:Z.zero;
  (* t+1 = 1001: u < t holds — the fence accepts, with derived fence
     provenance naming the bound and the finite upper. *)
  let after_tick = execute (analyze ~validity_upper:upper (strict_fence_module "1001")) in
  assert_rows_equal "u=1000 is strictly before 1001" after_tick "gate"
    [ [ F.Integer (Z.of_int 1001) ] ];
  assert_fence_call_check "strict fence at t+1" after_tick (Z.of_int 1001)
    ~passed:true ~match_count:Z.one;
  assert_contains "the accepted fence solution carries fence provenance"
    (E.explain after_tick)
    "validity-strict-before-proof relation=tx_validity_strict_before bound=1001 upper=1000"

let test_strict_fence_accepts_a_literal_bound _ =
  let upper = Z.of_int 1000 in
  let source =
    signatory_decl ^ "\n\
     " ^ fence_decl
    ^ "\n\
     pred gate() is semidet.\n\
     gate() :- tx_validity_strict_before(1001).\n"
  in
  let accepted = execute (analyze ~validity_upper:upper source) in
  assert_rows_equal "literal bound 1001 accepts upper 1000" accepted "gate"
    [ [] ];
  let rejected =
    execute
      (analyze ~validity_upper:upper
         (signatory_decl ^ "\n\
          " ^ fence_decl
         ^ "\n\
          pred gate() is semidet.\n\
          gate() :- tx_validity_strict_before(1000).\n"))
  in
  assert_rows_equal "literal bound 1000 rejects upper 1000 at the tick"
    rejected "gate" []

let test_strict_and_non_strict_disagree_exactly_at_the_bound _ =
  (* The helper-mapping law (CLG-16 family): the two upper-bound readings
     are distinct pinned spellings. At u = t the non-strict comparison
     accepts and the strict fence rejects — one program states both. *)
  let upper = Z.of_int 500 in
  let source =
    signatory_decl ^ "\n\
     " ^ end_decl
    ^ "\n\
     " ^ fence_decl
    ^ "\n\
     pred inclusive(integer::out) is semidet.\n\
     inclusive(E) :- tx_validity_end(E), E <= 500.\n\
     pred strict() is semidet.\n\
     strict() :- tx_validity_strict_before(500).\n"
  in
  let result = execute (analyze ~validity_upper:upper source) in
  assert_rows_equal "the inclusive fence accepts at u = t" result "inclusive"
    [ [ F.Integer upper ] ];
  assert_rows_equal "the strict fence rejects at u = t" result "strict" []

(* ------------------------------------------------------------------ *)
(* {1 (c) The infinite-upper-bound corner is fail-closed} *)

let test_infinite_upper_bound_fails_every_upper_view _ =
  (* No fixture = the interval's upper bound is infinite. The readable
     view materializes EXACTLY zero rows — never a sentinel value, never
     a clock read. *)
  let analysis = analyze end_reader in
  assert_equal None analysis.R.validity_upper;
  assert_equal 0 (List.length analysis.R.validity_end.R.rows);
  assert_equal ~msg:"the infinite corner admits zero rows"
    ~printer:Z.to_string Z.zero analysis.R.validity_end.R.admitted_count;
  let result = execute analysis in
  assert_rows_equal "reading the infinite upper bound yields no value"
    result "end" [];
  (* The strict fence is FALSE for every bound — including bounds a
     careless sentinel implementation would accept. *)
  let fence_source =
    signatory_decl ^ "\n\
     " ^ fence_decl
    ^ "\n\
     pred gate() is semidet.\n\
     gate() :- tx_validity_strict_before(999999999999).\n"
  in
  let fence_result = execute (analyze fence_source) in
  assert_rows_equal "the fence rejects every bound when the upper is infinite"
    fence_result "gate" [];
  assert_fence_call_check "infinite-corner fence" fence_result
    (Z.of_int 999999999999) ~passed:true ~match_count:Z.zero;
  assert_contains "the analysis states the captured infinite bound"
    (R.explain (analyze fence_source))
    "computed fence relation tx_validity_strict_before captured \
     upper_bound=infinite";
  (* The non-strict spelling fails closed the same way: the view is
     empty, so the comparison never fires. *)
  let before_source =
    signatory_decl ^ "\n\
     " ^ end_decl
    ^ "\n\
     pred before(integer::out) is semidet.\n\
     before(E) :- tx_validity_end(E), E <= 999999999999.\n"
  in
  assert_rows_equal "the non-strict fence fails closed on the infinite corner"
    (execute (analyze before_source)) "before" []

(* ------------------------------------------------------------------ *)
(* {1 (d) Located diagnostics} *)

let test_unbound_fence_argument_is_located _ =
  (* The route's binding law lives in the planner: a fence goal whose In
     bound is not ground cannot be scheduled, and the refusal is located
     at the offending variable. *)
  let error =
    expect_error
      (signatory_decl ^ "\n\
       " ^ fence_decl
      ^ "\n\
       pred gate() is semidet.\n\
       gate() :- tx_validity_strict_before(B).\n")
      "CLOG-E2301"
  in
  assert_contains "the diagnostic names the blocked fence goal"
    error.R.message "has no mode-safe schedule";
  assert_contains "the diagnostic names the unbound fence variable `B`"
    error.R.message "variables: B";
  (* `B` sits at line 4, column 37 (after `gate() :- tx_validity_strict_before(`). *)
  assert_span_is 4 37 error

let test_unbound_comparison_operand_is_located _ =
  let error =
    expect_error
      (signatory_decl ^ "\n\
       " ^ end_decl
      ^ "\n\
       pred before() is semidet.\n\
       before() :- tx_validity_end(E), E <= Late.\n")
      "CLOG-E2301"
  in
  assert_contains "the diagnostic reports the unbound comparison input"
    error.R.message "unbound comparison input";
  assert_contains "the diagnostic names the unbound operand `Late`"
    error.R.message "variables: Late";
  assert_span_is 4 38 error

let test_declaration_shape_diagnostics _ =
  (* Each reserved view keeps the exact-shape law: located errors on the
     offending token for wrong mode/type/determinism/multiplicity. *)
  let wrong_mode =
    expect_error
      (signatory_decl ^ "\npred tx_validity_end(integer::in) is semidet.\n")
      "CLOG-E2945"
  in
  assert_contains "the end mode diagnostic names the required mode"
    wrong_mode.message "tx_validity_end argument 1 requires `out`";
  let wrong_type =
    expect_error
      (signatory_decl ^ "\npred tx_validity_strict_before(string::in) is semidet.\n")
      "CLOG-E2950"
  in
  assert_contains "the fence type diagnostic names the required type"
    wrong_type.message "tx_validity_strict_before argument 1 requires type `integer`";
  let wrong_determinism =
    expect_error
      (signatory_decl ^ "\npred tx_validity_strict_before(integer::in) is nondet.\n")
      "CLOG-E2952"
  in
  assert_contains "the fence determinism diagnostic names the requirement"
    wrong_determinism.message "tx_validity_strict_before requires `semidet` determinism";
  let wrong_end_determinism =
    expect_error (signatory_decl ^ "\npred tx_validity_end(integer::out) is det.\n")
      "CLOG-E2946"
  in
  assert_contains "the end determinism diagnostic names the requirement"
    wrong_end_determinism.message "tx_validity_end requires `semidet` determinism"

let test_duplicate_declarations_are_located _ =
  (* The route rejects a duplicate reserved declaration at the parse
     conflict, located at the second declaration's name. (The registry
     E2595/E2620 duplicate codes guard the checked-program seam that
     bypasses the parser.) *)
  let end_duplicate =
    expect_error
      (signatory_decl ^ "\n"
     ^ end_decl ^ "\n"
     ^ end_decl ^ "\n")
      "CLOG-E2100"
  in
  assert_contains "the duplicate end diagnostic says so"
    end_duplicate.message "duplicate predicate declaration `tx_validity_end`";
  assert_span_is 3 6 end_duplicate;
  let fence_duplicate =
    expect_error
      (signatory_decl ^ "\n"
     ^ fence_decl ^ "\n"
     ^ fence_decl ^ "\n")
      "CLOG-E2100"
  in
  assert_contains "the duplicate fence diagnostic says so"
    fence_duplicate.message
    "duplicate predicate declaration `tx_validity_strict_before`"

let test_upper_fixture_without_a_declaring_view_is_rejected _ =
  (* Reject-on-malformed (no defaults): an upper-bound fixture delivered
     to a program that declares neither upper view is a located error,
     never a silently-ignored input. *)
  let error =
    expect_error ~validity_upper:(Z.of_int 1000) signatory_decl "CLOG-E2512"
  in
  assert_contains "the diagnostic names the undeliverable fixture"
    error.message "provided tx_validity_end fixture has no exact declaration"

let test_fence_only_program_receives_the_fixture _ =
  (* The strict fence observes the interval on its own: a program that
     declares only the fence is an admissible fixture target, and the
     fence works without the readable view. *)
  let analysis =
    analyze ~validity_upper:(Z.of_int 1000) (strict_fence_module "1001")
  in
  assert_rows_equal "the fence-only program accepts u=1000 < t=1001"
    (execute analysis) "gate" [ [ F.Integer (Z.of_int 1001) ] ]

(* ------------------------------------------------------------------ *)
(* {1 Negation over the computed fence is refused (round-2 review F2)} *)

(* The round-1 probe: the fence's columns are all In, so `not
   tx_validity_strict_before(D)` scheduled — and the negative path inspects
   the computed relation's always-empty rows, succeeding vacuously for
   every ground bound (both the fence and its negation derived in the same
   program). Round 2 makes it fail closed: the planner refuses the
   schedule with a located diagnostic, and the runtime inspection backs
   the refusal up. *)

let negated_fence_program =
  signatory_decl ^ "\n\
   " ^ fence_decl
  ^ "\n\
   pred deadline(integer::out) is semidet.\n\
   deadline(1001).\n\
   pred late() is semidet.\n\
   late() :- deadline(D), tx_validity_strict_before(D).\n\
   pred not_late() is semidet.\n\
   not_late() :- deadline(D), not tx_validity_strict_before(D).\n"

let test_negated_computed_fence_is_refused _ =
  (* Ground D, finite u < t (1000 < 1001) — exactly the state where the
     negation would have derived vacuously alongside the fence itself. *)
  let error =
    expect_error ~validity_upper:(Z.of_int 1000) negated_fence_program
      "CLOG-E2301"
  in
  assert_contains "the diagnostic is the mode-schedule refusal"
    error.R.message "has no mode-safe schedule";
  assert_contains "the diagnostic names the negated fence goal"
    error.R.message "goal `tx_validity_strict_before`";
  assert_contains "the diagnostic names the computed-relation block"
    error.R.message "negative goal over a computed relation";
  assert_contains "the diagnostic names the offending rule"
    error.R.message "rule `not_late`";
  (* The refusal is located at the negated goal (line 8). *)
  assert_span_is 8 28 error;
  (* The identical program with the negated rule dropped still accepts,
     and the fence itself derives — the refusal is caused by the negation,
     not by the fence. *)
  let positive_only =
    signatory_decl ^ "\n\
     " ^ fence_decl
    ^ "\n\
     pred deadline(integer::out) is semidet.\n\
     deadline(1001).\n\
     pred late() is semidet.\n\
     late() :- deadline(D), tx_validity_strict_before(D).\n"
  in
  assert_rows_equal "the positive fence still derives next to the refusal"
    (execute (analyze ~validity_upper:(Z.of_int 1000) positive_only))
    "late" [ [] ]

let test_negated_computed_fence_is_refused_on_the_infinite_corner _ =
  (* No fixture = infinite upper bound. The refusal is static and
     fixture-independent: the negated spelling is rejected in the infinite
     corner too — the very corner where the vacuous round-1 behavior would
     have succeeded for every bound. *)
  let error = expect_error negated_fence_program "CLOG-E2301" in
  assert_contains "the infinite-corner diagnostic names the computed block"
    error.R.message "negative goal over a computed relation";
  assert_span_is 8 28 error

let test_negative_inspection_refuses_computed_relations _ =
  (* The runtime backstop behind the planner refusal: negative_inspection
     over a computed relation is a located refusal, never a vacuous
     absence. The declaration is the fence's real reserved declaration
     from an analysis; only the runtime relation record is synthetic. *)
  let analysis = analyze (signatory_decl ^ "\n" ^ fence_decl ^ "\n") in
  let fence_declaration =
    (List.find
       (fun (reserved : R.reserved_declaration) ->
         String.equal reserved.declaration.C.name "tx_validity_strict_before")
       analysis.R.reserved_relations)
      .R.declaration
  in
  let span = fence_declaration.C.span in
  let bound = [ F.Integer (Z.of_int 1001) ] in
  let computed : RTY.relation =
    {
      declaration = fence_declaration;
      rows = [];
      computed =
        Some (RTY.Computed_validity_strict_before (Some (Z.of_int 1000)));
    }
  in
  (match RT.negative_inspection fence_declaration span bound computed with
   | Ok _ -> assert_failure "the computed fence inspected negatively (vacuous absence)"
   | Error refusal ->
       assert_equal ~msg:"runtime refusal code" ~printer:(fun s -> s)
         "CLOG-E2617" refusal.code;
       assert_contains "the runtime refusal says absence is not inspectable"
         refusal.message "no inspectable absence";
       assert_equal ~msg:"runtime refusal is located at the negative goal"
         span refusal.span);
  (* Control: a MATERIALIZED relation with no rows keeps the ordinary
     absence law — the refusal keys on computed-ness, never on emptiness. *)
  let materialized : RTY.relation =
    { declaration = fence_declaration; rows = []; computed = None }
  in
  (match RT.negative_inspection fence_declaration span bound materialized with
   | Ok (matched, inspected) ->
       assert_bool "absence over an empty materialized relation still holds"
         (not matched);
       assert_equal ~msg:"no rows were inspected" 0 (List.length inspected)
   | Error refusal ->
       assert_failure
         ("materialized empty relation lost its negative absence: "
         ^ refusal.message))

(* ------------------------------------------------------------------ *)
(* {1 Lower-bound family unchanged (additive-only guard)} *)

let test_lower_bound_semantics_unchanged _ =
  (* The CLG-16 inclusive lower family keeps its exact behavior: the same
     relation, the same >= comparison, and an absent lower fixture still
     yields the empty table. *)
  let source =
    signatory_decl ^ "\n\
     pred tx_validity_lower(integer::out) is semidet.\n\
     pred after(integer::out) is semidet.\n\
     after(L) :- tx_validity_lower(L), L >= 1000.\n"
  in
  let analysis =
    match
      R.analyze_source ~filename:"tl-lower.clog"
        ~bounds:(declared_bounds source)
        ~validity_lower:(Z.of_int 1000) source
    with
    | Ok value -> value
    | Error error -> assert_failure (R.format_error error)
  in
  assert_rows_equal "the inclusive lower fence accepts at the bound"
    (execute analysis) "after" [ [ F.Integer (Z.of_int 1000) ] ];
  (* And the lower fixture stays inadmissible for a program without the
     lower declaration — the untouched pre-existing law. *)
  (match
     R.analyze_source ~filename:"tl-lower-none.clog"
       ~bounds:(declared_bounds signatory_decl)
       ~validity_lower:(Z.of_int 1000) signatory_decl
   with
   | Ok _ -> assert_failure "lower fixture accepted without its declaration"
   | Error error -> assert_equal "CLOG-E2512" error.R.code)

let suite =
  "validity-upper"
  >::: [
         "check_positive_minimal_modules" >:: test_check_positive_minimal_modules;
         "validity_end_reads_the_finite_upper_bound" >::
         test_validity_end_reads_the_finite_upper_bound;
         "non_strict_fence_is_the_attested_comparison" >::
         test_non_strict_fence_is_the_attested_comparison;
         "strict_fence_boundary_ticks" >:: test_strict_fence_boundary_ticks;
         "strict_fence_accepts_a_literal_bound" >::
         test_strict_fence_accepts_a_literal_bound;
         "strict_and_non_strict_disagree_exactly_at_the_bound" >::
         test_strict_and_non_strict_disagree_exactly_at_the_bound;
         "infinite_upper_bound_fails_every_upper_view" >::
         test_infinite_upper_bound_fails_every_upper_view;
         "unbound_fence_argument_is_located" >::
         test_unbound_fence_argument_is_located;
         "unbound_comparison_operand_is_located" >::
         test_unbound_comparison_operand_is_located;
         "declaration_shape_diagnostics" >:: test_declaration_shape_diagnostics;
         "duplicate_declarations_are_located" >::
         test_duplicate_declarations_are_located;
         "upper_fixture_without_a_declaring_view_is_rejected" >::
         test_upper_fixture_without_a_declaring_view_is_rejected;
         "fence_only_program_receives_the_fixture" >::
         test_fence_only_program_receives_the_fixture;
         "negated_computed_fence_is_refused" >::
         test_negated_computed_fence_is_refused;
         "negated_computed_fence_is_refused_on_the_infinite_corner" >::
         test_negated_computed_fence_is_refused_on_the_infinite_corner;
         "negative_inspection_refuses_computed_relations" >::
         test_negative_inspection_refuses_computed_relations;
         "lower_bound_semantics_unchanged" >:: test_lower_bound_semantics_unchanged;
       ]

let () = run_test_tt_main suite
