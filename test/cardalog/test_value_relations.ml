(* V-L (gap-closure 2026-10-03) — bounded value relations for cardalog.

   Every new reserved relation ships the three evidence classes the work
   order requires: (a) a check-positive test on a minimal module file,
   (b) a semantic test asserting the resolved facts on a concrete case
   through Reference_executor, and (c) located diagnostics for malformed
   uses. The enumerated relations assert real Set-fixture rows and typed
   external provenance; the summed relations assert the computed det
   semantics (exactly one solution per ground key; absent assets total
   zero). *)

open OUnit2

module R = Cabol_cardalog.Cardano_relations
module E = Cabol_cardalog.Reference_executor
module P = Cabol_cardalog.Planner
module S = Cabol_cardalog.Syntax
module F = Cabol_cardalog.Fact_catalog
module T = Cabol_kernel.Types
module C = Cabol_cardalog.Checked

let pkh value = T.Pub_key_hash.of_string value

(* FAM-2 (lane 91): on the typed route a key position takes only a
   56-hex string literal or a declared key — never a free atom. (pkh('..')
   is the locked-route spelling; the typed parser has no quoted atoms.)
   The synthetic owner is 28 raw bytes spelled as a hex string in sources
   and as raw bytes in rows. *)
let owner_hex = String.concat "" (List.init 28 (fun _ -> "6f"))
let owner = pkh (Bytes.make 28 'o' |> Bytes.to_string)
let owner_lit = "\"" ^ owner_hex ^ "\""

(* Exactly 56 lowercase hex characters (28 bytes) and two 4-char token
   names — the typed quoted-literal spelling of the currency_symbol and
   token_name nominals. *)
let cs = String.concat "" (List.init 28 (fun _ -> "ab"))
let tn = "beef"
let tn_other = "cafe"

(* Fixture rows canonicalize quoted hex literals to their decoded bytes
   (the same value a quoted literal decodes to at a goal), so the row
   patterns below compare against the decoded atoms. *)
let decode type_name hex =
  match Cabol_cardalog.Checked.decode_hex_nominal_literal type_name hex with
  | Ok value -> value
  | Error message -> assert_failure message

let cs_decoded = decode "currency_symbol" cs
let tn_decoded = decode "token_name" tn
let tn_other_decoded = decode "token_name" tn_other

let signatory_decl = "pred tx_signatory(payment_key_hash::out) is nondet."

let declared_bounds source =
  (* Every declaration needs a finite bound, and a bound may not name an
     undeclared predicate — so derive the bound list from the source. *)
  let names =
    match S.parse ~filename:"vl.clog" source with
    (* Sources that intentionally duplicate a declaration fail the parse
       later in expect_error; the derived bounds are irrelevant then. *)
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
  (* Duplicate declarations stay in the bound list only once; the parse or
     registry owns the located duplicate diagnostic. *)
  let seen = Hashtbl.create 8 in
  List.filter
    (fun (bound : P.finite_bound) ->
      if Hashtbl.mem seen bound.P.predicate then false
      else (
        Hashtbl.add seen bound.P.predicate ();
        true))
    names

let analyze ?(filename = "vl.clog") ?outputs ?output_assets ?input_assets ?mint
    source =
  match
    R.analyze_source ~filename ~bounds:(declared_bounds source) ?outputs
      ?output_assets ?input_assets ?mint source
  with
  | Ok value -> value
  | Error error -> assert_failure (R.format_error error)

let expect_error ?outputs ?output_assets ?input_assets ?mint source code =
  match
    R.analyze_source ~filename:"vl.clog" ~bounds:(declared_bounds source)
      ?outputs ?output_assets ?input_assets ?mint source
  with
  | Ok _ -> assert_failure ("accepted source: " ^ source)
  | Error error ->
      assert_equal ~msg:(Printf.sprintf "diagnostic code for %S" source) code
        error.R.code;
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

let execute analysis =
  match E.execute analysis with
  | Ok result -> result
  | Error error -> assert_failure (E.format_error error)

(* ------------------------------------------------------------------ *)
(* {1 (a) Check-positive: each relation on a minimal module file} *)

let output_value_module =
  signatory_decl ^ "\n\
   pred tx_output_value(payment_key_hash::out, currency_symbol::out, \
   token_name::out, integer::out) is nondet.\n"

let output_lovelace_module =
  signatory_decl ^ "\n\
   pred tx_output_lovelace(payment_key_hash::out, integer::out) is nondet.\n"

let input_value_module =
  signatory_decl ^ "\n\
   pred tx_input_value(payment_key_hash::out, currency_symbol::out, \
   token_name::out, integer::out) is nondet.\n"

let mint_module =
  signatory_decl ^ "\n\
   pred tx_mint(currency_symbol::out, token_name::out, integer::out) \
   is nondet.\n"

let sum_output_module =
  signatory_decl ^ "\n\
   pred tx_output_value(payment_key_hash::out, currency_symbol::out, \
   token_name::out, integer::out) is nondet.\n\
   pred sum_output_asset(payment_key_hash::in, currency_symbol::in, \
   token_name::in, integer::out) is det.\n"

let sum_input_module =
  signatory_decl ^ "\n\
   pred tx_input_value(payment_key_hash::out, currency_symbol::out, \
   token_name::out, integer::out) is nondet.\n\
   pred sum_input_asset(payment_key_hash::in, currency_symbol::in, \
   token_name::in, integer::out) is det.\n"

let test_check_positive_minimal_modules _ =
  let modules =
    [ ("tx_output_value", output_value_module);
      ("tx_output_lovelace", output_lovelace_module);
      ("tx_input_value", input_value_module);
      ("tx_mint", mint_module);
      ("sum_output_asset", sum_output_module);
      ("sum_input_asset", sum_input_module) ]
  in
  List.iter
    (fun (name, module_source) ->
      let analysis = analyze module_source in
      assert_bool
        (name ^ " is a reserved declaration of the analysis")
        (List.exists
           (fun (reserved : R.reserved_declaration) ->
             String.equal reserved.declaration.C.name name)
           analysis.R.reserved_relations))
    modules

(* ------------------------------------------------------------------ *)
(* {1 (b) Semantic evidence on concrete cases} *)

let test_tx_output_value_enumerates_fixture_rows _ =
  let analysis =
    analyze ~output_assets:
      [
        (pkh "ben", cs, tn, Z.of_int 2);
        (pkh "ben", cs, tn_other, Z.of_int 7);
      ]
      (output_value_module
     ^ "pred use(payment_key_hash::out, currency_symbol::out, \
        token_name::out, integer::out) is nondet.\n\
        use(P, Cs, Tn, Q) :- tx_output_value(P, Cs, Tn, Q).\n")
  in
  let result = execute analysis in
  (* The policy goal enumerated both concrete fixture rows. *)
  let cafe_row =
    List.find_opt
      (function
        | [ F.Named { type_name = "payment_key_hash"; atom = "ben" };
            F.Named { type_name = "currency_symbol"; atom = policy };
            F.Named { type_name = "token_name"; atom = token };
            F.Integer quantity ] ->
            String.equal policy cs_decoded
            && String.equal token tn_other_decoded
            && Z.equal (Z.of_int 7) quantity
        | _ -> false)
      (rows_of result "use")
  in
  assert_bool "the policy goal enumerated the concrete cafe-asset row"
    (Option.is_some cafe_row);
  (* The full enumeration table kept both fixture rows with typed
     external provenance. *)
  let relation = relation_of result "tx_output_value" in
  assert_equal 2 (List.length relation.E.rows);
  (match relation.E.rows with
   | row :: _ ->
       (match row.E.proof with
        | E.External_typed { relation = name; _ } ->
            assert_equal "tx_output_value" name
        | _ -> assert_failure "enumeration row lost its external provenance")
   | [] -> assert_failure "enumeration table is empty")

let test_tx_output_lovelace_shares_the_ledger_fixture _ =
  let analysis =
    analyze ~outputs:[ (pkh "ben", Z.of_int 12) ]
      (output_lovelace_module
     ^ "pred view(payment_key_hash::out, integer::out) is nondet.\n\
        view(P, A) :- tx_output_lovelace(P, A).\n")
  in
  match rows_of (execute analysis) "view" with
  | [ [ F.Named { type_name = "payment_key_hash"; atom = "ben" };
          F.Integer amount ] ] ->
      assert_equal (Z.of_int 12) amount
  | rows ->
      assert_failure
        ("lovelace view is not the ledger output row: "
         ^ String.concat "; " (List.map F.string_of_tuple rows))

let test_tx_input_value_enumerates_fixture_rows _ =
  let analysis =
    analyze ~input_assets:
      [ (pkh "alice", cs, tn, Z.of_int 4); (pkh "bob", cs, tn, Z.of_int 1) ]
      (input_value_module
     ^ "pred fed(payment_key_hash::out, currency_symbol::out, \
        token_name::out, integer::out) is nondet.\n\
        fed(P, Cs, Tn, Q) :- tx_input_value(P, Cs, Tn, Q).\n")
  in
  let rows = rows_of (execute analysis) "fed" in
  assert_equal 2 (List.length rows);
  let total =
    List.fold_left
      (fun acc row ->
        match row with
        | [ F.Named { type_name = "payment_key_hash"; _ }; _; _;
            F.Integer quantity ] ->
            Z.add acc quantity
        | values ->
            assert_failure ("unexpected input row " ^ F.string_of_tuple values))
      Z.zero rows
  in
  assert_equal (Z.of_int 5) total

let test_tx_mint_enumerates_with_burns _ =
  let analysis =
    analyze ~mint:[ (cs, tn, Z.of_int 5); (cs, tn_other, Z.of_int (-2)) ]
      (mint_module
     ^ "pred minted(currency_symbol::out, token_name::out, integer::out) \
        is nondet.\n\
        minted(C, T, Q) :- tx_mint(C, T, Q).\n")
  in
  let rows = rows_of (execute analysis) "minted" in
  let find token_name =
    List.find_opt
      (function
        | [ _; F.Named { type_name = "token_name"; atom }; F.Integer _ ] ->
            String.equal atom token_name
        | _ -> false)
      rows
  in
  (match find tn_decoded, find tn_other_decoded with
   | Some [ _; _; F.Integer minted ], Some [ _; _; F.Integer burned ] ->
       assert_equal (Z.of_int 5) minted;
       assert_equal (Z.of_int (-2)) burned
   | _ ->
       assert_failure
         ("mint view did not resolve the burn entry: "
          ^ String.concat "; " (List.map F.string_of_tuple rows)))

let test_tx_mint_duplicate_identical_rows_follow_set_semantics _ =
  let analysis =
    analyze ~mint:[ (cs, tn, Z.of_int 5); (cs, tn, Z.of_int 5) ] mint_module
  in
  assert_equal (Z.of_int 2) analysis.R.mint.R.source_occurrence_count;
  assert_equal (Z.of_int 1) analysis.R.mint.R.admitted_count;
  assert_equal 1 (List.length analysis.R.mint.R.duplicates)

let test_sum_output_asset_sums_across_outputs _ =
  let analysis =
    analyze ~output_assets:
      [
        (owner, cs, tn, Z.of_int 2);
        (owner, cs, tn, Z.of_int 3);
        (owner, cs, tn_other, Z.of_int 9);
      ]
      (sum_output_module
     ^ "pred paid(integer::out) is semidet.\n\
        paid(Total) :- sum_output_asset("
       ^ owner_lit ^ ", \"" ^ cs ^ "\", \"" ^ tn ^ "\", Total), Total >= 5.\n")
  in
  let result = execute analysis in
  (match rows_of result "paid" with
   | [ [ F.Integer total ] ] -> assert_equal (Z.of_int 5) total
   | rows ->
       assert_failure
         ("paid is not the summed 2+3=5 row: "
          ^ String.concat "; " (List.map F.string_of_tuple rows)));
  (* The det computed call is observed with exactly one solution. *)
  let call_check =
    List.find_opt
      (fun (check : E.call_check) ->
        String.equal check.E.predicate "sum_output_asset")
      result.E.call_checks
  in
  (match call_check with
   | Some check ->
       assert_bool "computed det call passed" check.E.passed;
       assert_equal ~printer:Z.to_string Z.one check.E.match_count
   | None -> assert_failure "computed call has no observed determinism check");
  (* The synthetic row's provenance names the sum and its enumeration. *)
  assert_contains "computed proof appears in the explain tree"
    (E.explain result)
    "computed-sum-proof relation=sum_output_asset enumeration=tx_output_value"

let test_empty_token_name_sums_through_value_views _ =
  (* DEBT-CLG-EMPTY-TOKEN-NAME: an output asset row may carry the empty
     token name, and a quoted "" token-name literal keys the sum. *)
  let analysis =
    analyze ~output_assets:
      [
        (owner, cs, "", Z.of_int 2);
        (owner, cs, "", Z.of_int 3);
        (owner, cs, tn_other, Z.of_int 9);
      ]
      (sum_output_module
     ^ "pred paid(integer::out) is semidet.\n\
        paid(Total) :- sum_output_asset("
       ^ owner_lit ^ ", \"" ^ cs ^ "\", \"\", Total), Total >= 5.\n")
  in
  let result = execute analysis in
  (match rows_of result "paid" with
   | [ [ F.Integer total ] ] -> assert_equal (Z.of_int 5) total
   | rows ->
       assert_failure
         ("paid is not the summed 2+3=5 row: "
          ^ String.concat "; " (List.map F.string_of_tuple rows)))

let test_sum_output_asset_absent_asset_totals_zero _ =
  let analysis =
    analyze ~output_assets:
      [ (owner, cs, tn, Z.of_int 2); (owner, cs, tn, Z.of_int 3) ]
      (sum_output_module
     ^ "pred summed(integer::out) is semidet.\n\
        summed(Total) :- sum_output_asset("
       ^ owner_lit ^ ", \"" ^ cs ^ "\", \"" ^ tn_other ^ "\", Total).\n")
  in
  match rows_of (execute analysis) "summed" with
  | [ [ F.Integer zero ] ] -> assert_equal Z.zero zero
  | rows ->
      assert_failure
        ("an absent asset must total exactly one zero row, found: "
         ^ String.concat "; " (List.map F.string_of_tuple rows))

let alice_hex = String.concat "" (List.init 28 (fun _ -> "70"))
let alice = pkh (Bytes.make 28 'p' |> Bytes.to_string)
let alice_lit = "\"" ^ alice_hex ^ "\""
let bob = pkh (Bytes.make 28 'q' |> Bytes.to_string)

let test_sum_input_asset_mirrors_inputs _ =
  let analysis =
    analyze ~input_assets:
      [
        (alice, cs, tn, Z.of_int 4);
        (bob, cs, tn, Z.of_int 1);
      ]
      (sum_input_module
     ^ "pred provided(integer::out) is semidet.\n\
        provided(Total) :- sum_input_asset("
       ^ alice_lit ^ ", \"" ^ cs ^ "\", \"" ^ tn ^ "\", Total), Total >= 4.\n")
  in
  match rows_of (execute analysis) "provided" with
  | [ [ F.Integer total ] ] -> assert_equal (Z.of_int 4) total
  | rows ->
      assert_failure
        ("provided is not alice's summed input row: "
         ^ String.concat "; " (List.map F.string_of_tuple rows))

let test_duplicate_identical_asset_rows_count_once_in_the_sum _ =
  (* Set semantics: two byte-identical asset fixture rows collapse to one,
     so the summed total is 2, not 4. Asset fixtures keep Set
     materialization; only the tx_output tables admit per-index rows. *)
  let analysis =
    analyze ~output_assets:
      [
        (owner, cs, tn, Z.of_int 2);
        (owner, cs, tn, Z.of_int 2);
      ]
      (sum_output_module
     ^ "pred summed(integer::out) is semidet.\n\
        summed(Total) :- sum_output_asset("
       ^ owner_lit ^ ", \"" ^ cs ^ "\", \"" ^ tn ^ "\", Total).\n")
  in
  assert_equal (Z.of_int 2) analysis.R.output_assets.R.source_occurrence_count;
  assert_equal (Z.of_int 1) analysis.R.output_assets.R.admitted_count;
  match rows_of (execute analysis) "summed" with
  | [ [ F.Integer total ] ] -> assert_equal (Z.of_int 2) total
  | rows ->
      assert_failure
        ("duplicate identical rows inflated the Set sum: "
         ^ String.concat "; " (List.map F.string_of_tuple rows))

(* ------------------------------------------------------------------ *)
(* {1 (c) Located diagnostics} *)

let test_declaration_signature_diagnostics _ =
  (* Each case: label, source, expected code, and the located span of the
     offending token. The arity error points at the declaration name; the
     type/mode/determinism/bag errors point at the offending token. *)
  let cases =
    [ ( "wrong arity",
        signatory_decl
        ^ "\npred tx_output_value(payment_key_hash::out) is nondet.\n",
        "CLOG-E2550",
        Some (2, 6) );
      ( "wrong type",
        signatory_decl
        ^ "\npred tx_output_value(payment_key_hash::out, string::out, \
           token_name::out, integer::out) is nondet.\n",
        "CLOG-E2551",
        None );
      ( "wrong mode",
        signatory_decl
        ^ "\npred tx_output_value(payment_key_hash::in, currency_symbol::out, \
           token_name::out, integer::out) is nondet.\n",
        "CLOG-E2552",
        None );
      ( "wrong determinism",
        signatory_decl
        ^ "\npred tx_output_value(payment_key_hash::out, currency_symbol::out, \
           token_name::out, integer::out) is semidet.\n",
        "CLOG-E2553",
        None );
      ( "bag multiplicity",
        signatory_decl
        ^ "\npred tx_output_value(payment_key_hash::out, currency_symbol::out, \
           token_name::out, integer::out) is nondet bag.\n",
        "CLOG-E2554",
        None );
      ( "sum requires det",
        signatory_decl
        ^ "\npred tx_output_value(payment_key_hash::out, currency_symbol::out, \
           token_name::out, integer::out) is nondet.\n\
           pred sum_output_asset(payment_key_hash::in, currency_symbol::in, \
           token_name::in, integer::out) is nondet.\n",
        "CLOG-E2577",
        None );
      ( "lovelace arity",
        signatory_decl
        ^ "\npred tx_output_lovelace(payment_key_hash::out) is nondet.\n",
        "CLOG-E2556",
        Some (2, 6) );
      ( "lovelace mode",
        signatory_decl
        ^ "\npred tx_output_lovelace(payment_key_hash::in, integer::out) \
           is nondet.\n",
        "CLOG-E2558",
        Some (2, 43) );
      ( "lovelace determinism",
        signatory_decl
        ^ "\npred tx_output_lovelace(payment_key_hash::out, integer::out) \
           is semidet.\n",
        "CLOG-E2559",
        Some (2, 65) );
      ( "mint mode",
        signatory_decl
        ^ "\npred tx_mint(currency_symbol::in, token_name::out, \
           integer::out) is nondet.\n",
        "CLOG-E2570",
        Some (2, 31) ) ]
  in
  List.iter
    (fun (label, source, code, span) ->
      let error = expect_error source code in
      (match span with
       | Some (line, column) -> assert_span_is line column error
       | None -> ());
      assert_contains (label ^ " names the relation") error.R.message
        (match code with
         | "CLOG-E2550" | "CLOG-E2551" | "CLOG-E2552" | "CLOG-E2553"
         | "CLOG-E2554" ->
             "tx_output_value"
         | "CLOG-E2556" | "CLOG-E2557" | "CLOG-E2558" | "CLOG-E2559"
         | "CLOG-E2560" ->
             "tx_output_lovelace"
         | "CLOG-E2577" -> "sum_output_asset"
         | "CLOG-E2570" -> "tx_mint"
         | other -> other))
    cases

let test_duplicate_and_arity_diagnostics_for_the_mirrors _ =
  (* A duplicate declaration is rejected at the same located parse seam as
     the tx_signatory duplicate (CLOG-E2100). *)
  let duplicate =
    sum_input_module
    ^ "pred sum_input_asset(payment_key_hash::in, currency_symbol::in, \
       token_name::in, integer::out) is det.\n"
  in
  let error = expect_error duplicate "CLOG-E2100" in
  assert_span_is 4 6 error;
  let input_arity =
    signatory_decl
    ^ "\npred tx_input_value(payment_key_hash::out, currency_symbol::out) \
       is nondet.\n"
  in
  let input_arity_error = expect_error input_arity "CLOG-E2562" in
  (* The arity error points at the declaration name, like the tx_output_value
     arity case. *)
  assert_span_is 2 6 input_arity_error

let test_sum_without_enumeration_declaration_is_located _ =
  let output_sum_only =
    signatory_decl ^ "\n\
     pred sum_output_asset(payment_key_hash::in, currency_symbol::in, \
     token_name::in, integer::out) is det.\n"
  in
  let error = expect_error output_sum_only "CLOG-E2586" in
  assert_span_is 2 1 error;
  assert_contains "the message names the missing enumeration"
    error.R.message "tx_output_value";
  let input_sum_only =
    signatory_decl ^ "\n\
     pred sum_input_asset(payment_key_hash::in, currency_symbol::in, \
     token_name::in, integer::out) is det.\n"
  in
  let input_error = expect_error input_sum_only "CLOG-E2587" in
  assert_span_is 2 1 input_error;
  assert_contains "the message names the missing input enumeration"
    input_error.R.message "tx_input_value"

let test_malformed_fixture_structure_fails_closed _ =
  let short_policy = "abcd" in
  let error =
    expect_error ~output_assets:[ (pkh "ben", short_policy, tn, Z.of_int 1) ]
      output_value_module "CLOG-E2513"
  in
  assert_contains "short policy id is rejected" error.R.message
    "tx_output_value";
  let odd_token_name = "abc" in
  let token_error =
    expect_error ~output_assets:[ (pkh "ben", cs, odd_token_name, Z.of_int 1) ]
      output_value_module "CLOG-E2513"
  in
  assert_contains "odd-length token name is rejected" token_error.R.message
    "tx_output_value"

let test_duplicate_mint_keys_fail_closed_at_execution _ =
  let analysis =
    analyze ~mint:[ (cs, tn, Z.of_int 5); (cs, tn, Z.of_int 7) ] mint_module
  in
  match E.execute analysis with
  | Ok _ -> assert_failure "a repeated mint asset key must fail execution"
  | Error error ->
      assert_equal "CLOG-E2588" error.E.code;
      assert_contains "the diagnostic names the repeated key"
        error.E.message "tx_mint"

let test_unground_sum_call_is_located _ =
  let source =
    sum_output_module
    ^ "pred bad(integer::out) is det.\n\
       bad(Total) :-\n\
      \  sum_output_asset(P, \""
    ^ cs ^ "\", \"" ^ tn ^ "\", Total).\n"
  in
  (* The declarative check defers binding states to the planner, which
     refuses the mode-unsafe schedule at the unbound variable's span. *)
  let error = expect_error source "CLOG-E2301" in
  assert_span_is 6 20 error;
  assert_contains "the message names the unbound input" error.R.message
    "unbound input"

let test_unknown_relation_is_located _ =
  let source =
    output_value_module
    ^ "pred u(integer::out) is semidet.\n\
       u(Q) :- tx_output_quantity(\""
    ^ cs ^ "\", \"" ^ tn ^ "\", Q).\n"
  in
  let error = expect_error source "CLOG-E2001" in
  assert_contains "the message names the unknown predicate" error.R.message
    "tx_output_quantity"

let test_bad_bound_is_located_at_the_declaration _ =
  let source = output_value_module in
  (* Bounds for every declaration except tx_output_value. *)
  let bounds =
    [ { P.predicate = "tx_signatory"; maximum = Z.of_int 8 } ]
  in
  match R.analyze_source ~filename:"vl.clog" ~bounds source with
  | Ok _ -> assert_failure "a missing finite bound must be rejected"
  | Error error ->
      assert_equal "CLOG-E2302" error.R.code;
      assert_contains "the diagnostic names the unbound predicate"
        error.R.message "tx_output_value";
      (* The span is the whole `pred` statement, starting at column 1. *)
      assert_span_is 2 1 error

let test_fixture_without_declaration_is_located _ =
  let error =
    expect_error ~output_assets:[ (pkh "ben", cs, tn, Z.of_int 1) ]
      signatory_decl "CLOG-E2512"
  in
  assert_contains "the guard names the fixture relation" error.R.message
    "tx_output_value"

let test_negated_computed_call_is_rejected _ =
  let source =
    sum_output_module
    ^ "pred blocked() is semidet.\n\
       blocked :- not sum_output_asset("
    ^ owner_lit ^ ", \"" ^ cs ^ "\", \"" ^ tn ^ "\", Total).\n"
  in
  (* The planner refuses the negative goal over an Out argument at
     that argument's span (probe-verified 5:161 with the hex owner). *)
  let error = expect_error source "CLOG-E2301" in
  assert_span_is 5 161 error;
  assert_contains "the message names the negative Out argument"
    error.R.message "negative goal has an out argument"

let test_computed_relation_is_not_an_aggregate_target _ =
  let source =
    sum_output_module
    ^ "pred n(integer::out) is semidet.\n\
       n(N) :- count(sum_output_asset("
    ^ owner_lit ^ ", \"" ^ cs ^ "\", \"" ^ tn ^ "\", _), N).\n"
  in
  let analysis = analyze source in
  match E.execute analysis with
  | Ok _ -> assert_failure "a Count over a computed relation must be rejected"
  | Error error ->
      assert_equal "CLOG-E2617" error.E.code;
      assert_contains "the diagnostic names the computed relation"
        error.E.message "sum_output_asset"

let test_sum_aggregate_over_computed_relation_is_rejected _ =
  (* The register DON'T example `twice(X) :- sum(sum_output_asset(...), T, X)`
     is double aggregation: the relation already yields its own summed det
     solution, so the Sum aggregate over it fails closed like Count. *)
  let source =
    sum_output_module
    ^ "pred twice(integer::out) is semidet.\n\
       twice(X) :- sum(sum_output_asset("
    ^ owner_lit ^ ", \"" ^ cs ^ "\", \"" ^ tn ^ "\", T), T, X).\n"
  in
  let analysis = analyze source in
  match E.execute analysis with
  | Ok _ -> assert_failure "a Sum over a computed relation must be rejected"
  | Error error ->
      assert_equal "CLOG-E2617" error.E.code;
      assert_contains "the diagnostic names the computed relation"
        error.E.message "sum_output_asset"

let test_hex_literal_laws_are_located _ =
  let short_source =
    sum_output_module
    ^ "pred paid(integer::out) is semidet.\n\
       paid(Total) :- sum_output_asset("
    ^ owner_lit ^ ", \"abcd\", \"" ^ tn ^ "\", Total).\n"
  in
  let error = expect_error short_source "CLOG-E2013" in
  assert_span_is 5 93 error;
  let odd_source =
    sum_output_module
    ^ "pred paid(integer::out) is semidet.\n\
       paid(Total) :- sum_output_asset("
    ^ owner_lit ^ ", \"" ^ cs ^ "\", \"abc\", Total).\n"
  in
  let odd_error = expect_error odd_source "CLOG-E2013" in
  assert_span_is 5 153 odd_error;
  assert_contains "the message names the token name law" odd_error.R.message
    "token_name"

let suite =
  "value-relations"
  >::: [
         "check_positive_minimal_modules" >:: test_check_positive_minimal_modules;
         "tx_output_value_enumerates_fixture_rows"
         >:: test_tx_output_value_enumerates_fixture_rows;
         "tx_output_lovelace_shares_the_ledger_fixture"
         >:: test_tx_output_lovelace_shares_the_ledger_fixture;
         "tx_input_value_enumerates_fixture_rows"
         >:: test_tx_input_value_enumerates_fixture_rows;
         "tx_mint_enumerates_with_burns" >:: test_tx_mint_enumerates_with_burns;
         "tx_mint_duplicate_identical_rows_follow_set_semantics"
         >:: test_tx_mint_duplicate_identical_rows_follow_set_semantics;
         "sum_output_asset_sums_across_outputs"
         >:: test_sum_output_asset_sums_across_outputs;
         "empty_token_name_sums_through_value_views"
         >:: test_empty_token_name_sums_through_value_views;
         "sum_output_asset_absent_asset_totals_zero"
         >:: test_sum_output_asset_absent_asset_totals_zero;
         "sum_input_asset_mirrors_inputs" >:: test_sum_input_asset_mirrors_inputs;
         "duplicate_identical_asset_rows_count_once_in_the_sum"
         >:: test_duplicate_identical_asset_rows_count_once_in_the_sum;
         "declaration_signature_diagnostics"
         >:: test_declaration_signature_diagnostics;
         "duplicate_and_arity_diagnostics_for_the_mirrors"
         >:: test_duplicate_and_arity_diagnostics_for_the_mirrors;
         "sum_without_enumeration_declaration_is_located"
         >:: test_sum_without_enumeration_declaration_is_located;
         "malformed_fixture_structure_fails_closed"
         >:: test_malformed_fixture_structure_fails_closed;
         "duplicate_mint_keys_fail_closed_at_execution"
         >:: test_duplicate_mint_keys_fail_closed_at_execution;
         "unground_sum_call_is_located" >:: test_unground_sum_call_is_located;
         "unknown_relation_is_located" >:: test_unknown_relation_is_located;
         "bad_bound_is_located_at_the_declaration"
         >:: test_bad_bound_is_located_at_the_declaration;
         "fixture_without_declaration_is_located"
         >:: test_fixture_without_declaration_is_located;
         "negated_computed_call_is_rejected"
         >:: test_negated_computed_call_is_rejected;
         "computed_relation_is_not_an_aggregate_target"
         >:: test_computed_relation_is_not_an_aggregate_target;
         "sum_aggregate_over_computed_relation_is_rejected"
         >:: test_sum_aggregate_over_computed_relation_is_rejected;
         "hex_literal_laws_are_located" >:: test_hex_literal_laws_are_located;
       ]

let () = run_test_tt_main suite

