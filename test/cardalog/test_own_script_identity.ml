(* I-L (gap-closure 2026-10-03) — cardalog own-script identity + credential
   equality.

   Every new reserved relation ships the three evidence classes the work
   order requires: (a) a check-positive test on a minimal module file,
   (b) a semantic test on a concrete case through Reference_executor, and
   (c) located diagnostics for malformed uses. The identity forms assert the
   FAM-2 law: the running script's credential comes from the context fixture
   only — never a literal, never a label hash — and credential equality is
   bytewise on the decoded 28-byte payload (a quoted typed constant and a
   context-derived credential join by value, not by spelling). *)

open OUnit2

module R = Cabol_cardalog.Cardano_relations
module E = Cabol_cardalog.Reference_executor
module P = Cabol_cardalog.Planner
module S = Cabol_cardalog.Syntax
module F = Cabol_cardalog.Fact_catalog
module T = Cabol_kernel.Types
module C = Cabol_cardalog.Checked

(* Two distinct 28-byte credential payloads as 56-hex spellings, plus a
   third spelling of the own payload in uppercase — the bytewise-equality
   twin. *)
let own_hex = String.concat "" (List.init 28 (fun _ -> "1a"))
let other_hex = String.concat "" (List.init 28 (fun _ -> "2b"))
let own_upper_hex = String.uppercase_ascii own_hex

let cs = String.concat "" (List.init 28 (fun _ -> "ab"))
let tn = "beef"
let tn_other = "cafe"

let decode type_name hex =
  match C.decode_hex_nominal_literal type_name hex with
  | Ok value -> value
  | Error message -> assert_failure message

let own_decoded = decode "script_hash" own_hex
let cs_decoded = decode "currency_symbol" cs
let tn_decoded = decode "token_name" tn
let tn_other_decoded = decode "token_name" tn_other

let own_handle = T.Script_hash.of_string own_hex
let other_handle = T.Script_hash.of_string other_hex

(* Every checked module declares the registry's mandatory tx_signatory
   relation; the tests that join through the own credential add its exact
   declaration too (the fixture guard rejects an own fixture without it,
   CLOG-E2596). *)
let signatory_decl = "pred tx_signatory(payment_key_hash::out) is nondet."
let own_decl = "pred own_script_hash(script_hash::out) is semidet."

let module_source extra =
  signatory_decl ^ "\n" ^ String.concat "\n" (List.filter (( <> ) "") extra) ^ "\n"

let declared_bounds source =
  (* Every declaration needs a finite bound, and a bound may not name an
     undeclared predicate — so derive the bound list from the source. *)
  let names =
    match S.parse ~filename:"il.clog" source with
    (* Sources that intentionally fail (duplicates, malformed uses) have
       their located diagnostic pinned by expect_error; the derived bounds
       are irrelevant then. *)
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

let analyze ?(filename = "il.clog") ?own ?outputs_at_script
    ?output_assets_at_script ?input_assets_at_script source =
  match
    R.analyze_source ~filename ~bounds:(declared_bounds source)
      ?own_script_hash:own ?outputs_at_script ?output_assets_at_script
      ?input_assets_at_script source
  with
  | Ok value -> value
  | Error error -> assert_failure (R.format_error error)

let expect_error ?own ?outputs_at_script ?output_assets_at_script
    ?input_assets_at_script source code =
  match
    R.analyze_source ~filename:"il.clog" ~bounds:(declared_bounds source)
      ?own_script_hash:own ?outputs_at_script ?output_assets_at_script
      ?input_assets_at_script source
  with
  | Ok _ -> assert_failure ("accepted source: " ^ source)
  | Error error ->
      assert_equal ~msg:(Printf.sprintf "diagnostic code for %S" source) code
        error.R.code;
      error

let assert_span_is line column error =
  assert_equal ~msg:"diagnostic start line" ~printer:string_of_int line
    error.R.span.S.start_pos.S.line;
  assert_equal ~msg:"diagnostic start column" ~printer:string_of_int column
    error.R.span.S.start_pos.S.column

let assert_string_equal ~msg expected actual =
  assert_equal ~msg ~printer:(fun s -> s) expected actual

let assert_z_equal ~msg expected actual =
  assert_equal ~msg ~printer:Z.to_string expected actual

(* Fact_catalog value equality (typed nominals compare by type name and
   decoded atom; integers by value). *)
let value_equal left right =
  match (left, right) with
  | F.Integer a, F.Integer b -> Z.equal a b
  | F.Named a, F.Named b ->
      String.equal a.type_name b.type_name && String.equal a.atom b.atom
  | _ -> false

let rec row_equal left right =
  match (left, right) with
  | [], [] -> true
  | a :: rest_left, b :: rest_right ->
      value_equal a b && row_equal rest_left rest_right
  | _ -> false

let rec rows_equal left right =
  match (left, right) with
  | [], [] -> true
  | a :: rest_left, b :: rest_right ->
      row_equal a b && rows_equal rest_left rest_right
  | _ -> false

let assert_rows_equal ~msg expected actual =
  assert_bool
    (msg ^ ": expected [" ^ String.concat "; " (List.map F.string_of_tuple expected)
         ^ "] actual [" ^ String.concat "; " (List.map F.string_of_tuple actual)
         ^ "]")
    (rows_equal expected actual)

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

let output_at_script_decl =
  "pred tx_output_at_script(script_hash::in, integer::out) is nondet."

let lovelace_at_script_decl =
  "pred tx_output_lovelace_at_script(script_hash::in, integer::out) is nondet."

let output_value_at_script_decl =
  "pred tx_output_value_at_script(script_hash::in, currency_symbol::out, \
   token_name::out, integer::out) is nondet."

let input_value_at_script_decl =
  "pred tx_input_value_at_script(script_hash::in, currency_symbol::out, \
   token_name::out, integer::out) is nondet."

let sum_output_at_script_decls =
  [ output_value_at_script_decl;
    "pred sum_output_asset_at_script(script_hash::in, currency_symbol::in, \
     token_name::in, integer::out) is det." ]

let sum_input_at_script_decls =
  [ input_value_at_script_decl;
    "pred sum_input_asset_at_script(script_hash::in, currency_symbol::in, \
     token_name::in, integer::out) is det." ]

let test_check_positive_minimal_modules _ =
  let modules =
    [ ("own_script_hash", [ own_decl ], Some own_handle);
      ("tx_output_at_script", [ output_at_script_decl ], None);
      ("tx_output_lovelace_at_script", [ lovelace_at_script_decl ], None);
      ("tx_output_value_at_script", [ output_value_at_script_decl ], None);
      ("tx_input_value_at_script", [ input_value_at_script_decl ], None);
      ("sum_output_asset_at_script", sum_output_at_script_decls, None);
      ("sum_input_asset_at_script", sum_input_at_script_decls, None) ]
  in
  List.iter
    (fun (name, extra, own) ->
      let analysis = analyze ?own (module_source extra) in
      assert_bool
        (name ^ " is a reserved declaration of the analysis")
        (List.exists
           (fun (reserved : R.reserved_declaration) ->
             String.equal reserved.declaration.C.name name)
           analysis.R.reserved_relations))
    modules

(* ------------------------------------------------------------------ *)
(* {1 (b) Semantic evidence on concrete cases} *)

let script_hash_value atom = F.Named { type_name = "script_hash"; atom }

let test_own_script_hash_reads_the_context_credential _ =
  let analysis =
    analyze ~own:own_handle
      (module_source
         [ own_decl;
           "pred my_hash(script_hash::out) is semidet.";
           "my_hash(H) :- own_script_hash(H)." ])
  in
  let result = execute analysis in
  (* The policy goal bound exactly the context-derived credential payload,
     hex-decoded to the same bytes a quoted literal decodes to. *)
  assert_rows_equal ~msg:"my_hash binds the own credential"
    [ [ script_hash_value own_decoded ] ]
    (rows_of result "my_hash");
  let relation = relation_of result "own_script_hash" in
  assert_equal 1 (List.length relation.E.rows);
  (match relation.E.rows with
   | row :: _ ->
       (match row.E.proof with
        | E.External_typed { relation = name; _ } ->
            assert_string_equal ~msg:"own row provenance" "own_script_hash"
              name
        | _ -> assert_failure "own credential row lost its external provenance")
   | [] -> assert_failure "own credential table is empty")

let test_credential_equality_datum_declared_join _ =
  (* The datum-declared credential is a quoted typed constant fact; the
     context-derived credential joins it through the In column. *)
  let analysis =
    analyze ~own:own_handle
      (module_source
         [ own_decl;
           "pred role_script(script_hash::in) is semidet.";
           "role_script(\"" ^ own_hex ^ "\").";
           "pred claim(script_hash::out) is semidet.";
           "claim(Own) :- own_script_hash(Own), role_script(Own)." ])
  in
  let result = execute analysis in
  let rows = rows_of result "claim" in
  assert_equal 1 (List.length rows);
  (match rows with
   | [ [ F.Named { type_name = "script_hash"; atom } ] ] ->
       assert_string_equal ~msg:"claim carries the joined credential"
         own_decoded atom
   | _ -> assert_failure "claim row is not a single script_hash value")

let test_credential_equality_mismatch_fails_closed _ =
  (* A datum-declared credential that is not OURS fails the clause —
     ordinary clause failure is the rejection path (LD-D1); no solution,
     no error. *)
  let analysis =
    analyze ~own:own_handle
      (module_source
         [ own_decl;
           "pred role_script(script_hash::in) is semidet.";
           "role_script(\"" ^ other_hex ^ "\").";
           "pred claim(script_hash::out) is semidet.";
           "claim(Own) :- own_script_hash(Own), role_script(Own)." ])
  in
  let result = execute analysis in
  assert_rows_equal ~msg:"mismatched credential rejects the claim" []
    (rows_of result "claim")

let test_credential_equality_is_bytewise_not_textual _ =
  (* The datum-declared constant spelled in uppercase hex decodes to the
     same 28-byte payload, so the join still succeeds: equality is on the
     credential payload, not on the source spelling. *)
  let analysis =
    analyze ~own:own_handle
      (module_source
         [ own_decl;
           "pred role_script(script_hash::in) is semidet.";
           "role_script(\"" ^ own_upper_hex ^ "\").";
           "pred claim(script_hash::out) is semidet.";
           "claim(Own) :- own_script_hash(Own), role_script(Own)." ])
  in
  let result = execute analysis in
  assert_equal 1 (List.length (rows_of result "claim"))

let test_outputs_at_own_script_value_probe _ =
  (* The "is this output at MY script" policy: identity comes from the
     context (own_script_hash), never a literal, and the probe enumerates
     only the assets at the running script's credential. *)
  let analysis =
    analyze ~own:own_handle
      ~output_assets_at_script:
        [ (own_handle, cs, tn, Z.of_int 7);
          (own_handle, cs, tn_other, Z.of_int 2);
          (other_handle, cs, tn, Z.of_int 9);
        ]
      (module_source
         [ own_decl;
           output_value_at_script_decl;
           "pred held(script_hash::out, currency_symbol::out, token_name::out, \
            integer::out) is nondet.";
           "held(Own, Cs, Tn, Q) :- own_script_hash(Own), \
            tx_output_value_at_script(Own, Cs, Tn, Q)." ])
  in
  let result = execute analysis in
  let rows = rows_of result "held" in
  assert_equal 2 (List.length rows);
  let quantities =
    List.map
      (function
        | [ F.Named { atom = sh; _ };
            F.Named { atom = policy; _ };
            F.Named { atom = token; _ };
            F.Integer quantity ] ->
            assert_bool "held rows are at the own credential only"
              (String.equal sh own_decoded);
            assert_bool "policy id decodes to the fixture bytes"
              (String.equal policy cs_decoded);
            (token, quantity)
        | _ -> assert_failure "held row is not a script asset tuple")
      rows
  in
  assert_bool "the beef row (7) is held"
    (List.exists
       (fun (token, quantity) ->
         String.equal token tn_decoded && Z.equal quantity (Z.of_int 7))
       quantities);
  assert_bool "the cafe row (2) is held"
    (List.exists
       (fun (token, quantity) ->
         String.equal token tn_other_decoded && Z.equal quantity (Z.of_int 2))
       quantities)

let test_quoted_credential_ground_query_selects_row _ =
  (* A datum-declared credential used directly as the ground In key (no
     own_script_hash in this policy) selects bytewise, excluding rows at
     other scripts' credentials. *)
  let analysis =
    analyze
      ~output_assets_at_script:
        [ (own_handle, cs, tn, Z.of_int 7);
          (other_handle, cs, tn, Z.of_int 9);
        ]
      (module_source
         [ output_value_at_script_decl;
           "pred mine(currency_symbol::out, token_name::out, integer::out) \
            is nondet.";
           "mine(Cs, Tn, Q) :- tx_output_value_at_script(\"" ^ own_upper_hex
           ^ "\", Cs, Tn, Q)." ])
  in
  let result = execute analysis in
  assert_rows_equal ~msg:"ground-key query returns only the own row"
    [
      [ F.Named { type_name = "currency_symbol"; atom = cs_decoded };
        F.Named { type_name = "token_name"; atom = tn_decoded };
        F.Integer (Z.of_int 7) ];
    ]
    (rows_of result "mine")

let test_lovelace_at_script_shares_outputs_fixture _ =
  let analysis =
    analyze ~own:own_handle
      ~outputs_at_script:
        [ (own_handle, Z.of_int 12); (other_handle, Z.of_int 40) ]
      (module_source
         [ own_decl;
           lovelace_at_script_decl;
           "pred view(integer::out) is nondet.";
           "view(A) :- tx_output_lovelace_at_script(\"" ^ own_hex ^ "\", A).";
           "pred own_view(integer::out) is nondet.";
           "own_view(A) :- own_script_hash(Own), \
            tx_output_lovelace_at_script(Own, A)." ])
  in
  let result = execute analysis in
  (* A keyed lovelace view at the ground own credential returns only that
     row; the table itself carries both fixture rows (shared with
     tx_output_at_script's ledger fixture). *)
  (match rows_of result "view" with
   | [ [ F.Integer amount ] ] ->
       assert_z_equal ~msg:"own lovelace" (Z.of_int 12) amount
   | rows ->
       assert_failure
         ("own-keyed lovelace view is not the single 12-lovelace row: "
         ^ Int.to_string (List.length rows)));
  (match rows_of result "own_view" with
   | [ [ F.Integer amount ] ] ->
       assert_z_equal ~msg:"context-keyed lovelace" (Z.of_int 12) amount
   | rows ->
       assert_failure ("own_view is not one row: " ^ Int.to_string (List.length rows)));
  assert_equal 2
    (List.length (rows_of result "tx_output_lovelace_at_script"))

let test_tx_output_at_script_keyed_enumeration _ =
  let analysis =
    analyze ~own:own_handle
      ~outputs_at_script:
        [ (own_handle, Z.of_int 12); (other_handle, Z.of_int 40) ]
      (module_source
         [ own_decl;
           output_at_script_decl;
           "pred at_own(script_hash::out, integer::out) is nondet.";
           "at_own(Own, A) :- own_script_hash(Own), \
            tx_output_at_script(Own, A)." ])
  in
  let result = execute analysis in
  assert_rows_equal ~msg:"at_own is the single own-script output"
    [ [ script_hash_value own_decoded; F.Integer (Z.of_int 12) ] ]
    (rows_of result "at_own")

let test_input_value_at_script_mirror _ =
  let analysis =
    analyze ~own:own_handle
      ~input_assets_at_script:
        [ (own_handle, cs, tn, Z.of_int 4);
          (other_handle, cs, tn, Z.of_int 6);
        ]
      (module_source
         [ own_decl;
           input_value_at_script_decl;
           "pred consumed(script_hash::out, currency_symbol::out, \
            token_name::out, integer::out) is nondet.";
           "consumed(Own, Cs, Tn, Q) :- own_script_hash(Own), \
            tx_input_value_at_script(Own, Cs, Tn, Q)." ])
  in
  let result = execute analysis in
  assert_rows_equal ~msg:"input mirror is keyed at own"
    [
      [ script_hash_value own_decoded;
        F.Named { type_name = "currency_symbol"; atom = cs_decoded };
        F.Named { type_name = "token_name"; atom = tn_decoded };
        F.Integer (Z.of_int 4) ];
    ]
    (rows_of result "consumed")

let test_sum_output_asset_at_script_computed_det _ =
  let analysis =
    analyze ~own:own_handle
      ~output_assets_at_script:
        [ (own_handle, cs, tn, Z.of_int 2);
          (own_handle, cs, tn, Z.of_int 5);
          (other_handle, cs, tn, Z.of_int 9);
        ]
      (module_source
         (sum_output_at_script_decls
          @ [ own_decl;
              "pred paid(script_hash::out, integer::out) is det.";
              "paid(Own, Total) :- own_script_hash(Own), \
               sum_output_asset_at_script(Own, \"" ^ cs ^ "\", \"" ^ tn
               ^ "\", Total)." ]))
  in
  let result = execute analysis in
  (match rows_of result "paid" with
   | [ [ F.Named { atom = sh; _ }; F.Integer total ] ] ->
       assert_string_equal ~msg:"sum is keyed at own" own_decoded sh;
       (* 2 + 5 across the two own-script rows; the other script's 9 never
          leaks into the own-keyed sum. *)
       assert_z_equal ~msg:"own-keyed sum" (Z.of_int 7) total
   | rows ->
       assert_failure
         ("paid is not one det row: " ^ Int.to_string (List.length rows)));
  (* The computed-sum proof names the at-script relation and enumeration. *)
  let explanation = E.explain result in
  assert_bool
    "explain carries the computed-sum proof for the at-script relation"
    (try
       ignore
         (Str.search_forward
            (Str.regexp_string
               "computed-sum-proof relation=sum_output_asset_at_script \
                enumeration=tx_output_value_at_script")
            explanation 0);
       true
     with Not_found -> false)

let test_sum_output_asset_at_script_absent_asset_totals_zero _ =
  let analysis =
    analyze ~own:own_handle
      ~output_assets_at_script:[ (other_handle, cs, tn, Z.of_int 9) ]
      (module_source
         (sum_output_at_script_decls
          @ [ own_decl;
              "pred paid(script_hash::out, integer::out) is det.";
              "paid(Own, Total) :- own_script_hash(Own), \
               sum_output_asset_at_script(Own, \"" ^ cs ^ "\", \"" ^ tn_other
               ^ "\", Total)." ]))
  in
  let result = execute analysis in
  (match rows_of result "paid" with
   | [ [ _; F.Integer total ] ] ->
       assert_z_equal ~msg:"absent asset totals zero at the own key" Z.zero
         total
   | rows ->
       assert_failure
         ("paid is not one det row: " ^ Int.to_string (List.length rows)))

let test_sum_input_asset_at_script_mirror _ =
  let analysis =
    analyze ~own:own_handle
      ~input_assets_at_script:
        [ (own_handle, cs, tn, Z.of_int 3);
          (own_handle, cs, tn_other, Z.of_int 4);
        ]
      (module_source
         (sum_input_at_script_decls
          @ [ own_decl;
              "pred spent(script_hash::out, integer::out) is det.";
              "spent(Own, Total) :- own_script_hash(Own), \
               sum_input_asset_at_script(Own, \"" ^ cs ^ "\", \"" ^ tn_other
               ^ "\", Total)." ]))
  in
  let result = execute analysis in
  (match rows_of result "spent" with
   | [ [ _; F.Integer total ] ] ->
       assert_z_equal ~msg:"input sum" (Z.of_int 4) total
   | rows ->
       assert_failure
         ("spent is not one det row: " ^ Int.to_string (List.length rows)))

let test_own_credential_absent_fails_closed _ =
  (* Declared but the context carries no own credential (no fixture): the
     relation is empty, so every identity-derived policy clause fails. *)
  let analysis =
    analyze
      (module_source
         [ own_decl;
           "pred claim(script_hash::out) is semidet.";
           "claim(Own) :- own_script_hash(Own)." ])
  in
  let result = execute analysis in
  assert_rows_equal ~msg:"no context identity -> no claim" []
    (rows_of result "claim")

let test_reserved_relations_cannot_be_defined_in_source _ =
  (* FAM-2: the compiler never lets a source fact invent the identity. *)
  let source =
    module_source [ "own_script_hash(\"" ^ own_hex ^ "\")." ]
  in
  let error =
    match
      R.analyze_source ~filename:"il.clog" ~bounds:(declared_bounds source)
        source
    with
    | Ok _ -> assert_failure "a source fact defined own_script_hash"
    | Error error -> error
  in
  assert_string_equal ~msg:"reserved-definition code" "CLOG-E2508" error.R.code;
  assert_span_is 2 1 error

(* ------------------------------------------------------------------ *)
(* {1 (c) Located diagnostics for malformed uses} *)

let test_own_script_hash_declaration_diagnostics _ =
  (* arity *)
  let error =
    expect_error
      (module_source
         [ "pred own_script_hash(script_hash::out, integer::out) is semidet." ])
      "CLOG-E2590"
  in
  assert_span_is 2 6 error;
  (* type *)
  let error =
    expect_error
      (module_source [ "pred own_script_hash(payment_key_hash::out) is semidet." ])
      "CLOG-E2591"
  in
  assert_span_is 2 22 error;
  (* mode *)
  let error =
    expect_error
      (module_source [ "pred own_script_hash(script_hash::in) is semidet." ])
      "CLOG-E2592"
  in
  assert_span_is 2 35 error;
  (* determinism *)
  let error =
    expect_error
      (module_source [ "pred own_script_hash(script_hash::out) is nondet." ])
      "CLOG-E2593"
  in
  assert_span_is 2 43 error;
  (* bag multiplicity *)
  let error =
    expect_error
      (module_source
         [ "pred own_script_hash(script_hash::out) is semidet bag." ])
      "CLOG-E2594"
  in
  assert_span_is 2 51 error

let test_at_script_declaration_diagnostics _ =
  (* tx_output_at_script arity *)
  let error =
    expect_error
      (module_source [ "pred tx_output_at_script(script_hash::in) is nondet." ])
      "CLOG-E2620"
  in
  assert_span_is 2 6 error;
  (* tx_output_at_script mode (the script key must be `in`) *)
  let error =
    expect_error
      (module_source
         [ "pred tx_output_at_script(script_hash::out, integer::out) is nondet." ])
      "CLOG-E2622"
  in
  assert_span_is 2 39 error;
  (* lovelace-at-script determinism *)
  let error =
    expect_error
      (module_source
         [ "pred tx_output_lovelace_at_script(script_hash::in, integer::out) \
            is det." ])
      "CLOG-E2629"
  in
  assert_span_is 2 69 error;
  (* output-value-at-script mode (the script key must be `in`) *)
  let error =
    expect_error
      (module_source
         [ "pred tx_output_value_at_script(script_hash::out, \
            currency_symbol::out, token_name::out, integer::out) is nondet." ])
      "CLOG-E2634"
  in
  assert_span_is 2 45 error;
  (* input-value-at-script arity *)
  let error =
    expect_error
      (module_source
         [ "pred tx_input_value_at_script(script_hash::in, \
            currency_symbol::out, integer::out) is nondet." ])
      "CLOG-E2638"
  in
  assert_span_is 2 6 error

let test_sum_at_script_requires_enumeration _ =
  let error =
    expect_error
      (module_source
         [ "pred sum_output_asset_at_script(script_hash::in, \
            currency_symbol::in, token_name::in, integer::out) is det." ])
      "CLOG-E2650"
  in
  assert_span_is 2 1 error;
  let error =
    expect_error
      (module_source
         [ "pred sum_input_asset_at_script(script_hash::in, \
            currency_symbol::in, token_name::in, integer::out) is det." ])
      "CLOG-E2657"
  in
  assert_span_is 2 1 error

let test_fixture_without_declaration_is_located_error _ =
  let error =
    expect_error ~own:own_handle (module_source []) "CLOG-E2596"
  in
  assert_span_is 1 1 error;
  let error =
    expect_error ~outputs_at_script:[ (own_handle, Z.of_int 1) ]
      (module_source []) "CLOG-E2512"
  in
  assert_span_is 1 1 error

let test_malformed_fixture_script_hash_fails_closed _ =
  let truncated = String.sub own_hex 0 54 in
  let error =
    expect_error ~own:(T.Script_hash.of_string truncated)
      (module_source [ own_decl ]) "CLOG-E2513"
  in
  assert_bool "malformed own fixture names the payload width law"
    (try
       ignore
         (Str.search_forward
            (Str.regexp_string "must be exactly 56 hexadecimal characters")
            error.R.message 0);
       true
     with Not_found -> false);
  let error =
    expect_error
      ~outputs_at_script:
        [ (T.Script_hash.of_string (own_hex ^ "ff"), Z.of_int 1) ]
      (module_source [ output_at_script_decl ]) "CLOG-E2513"
  in
  assert_bool "malformed at-script fixture party is a located error"
    (String.length error.R.message > 0)

let test_quoted_literal_width_is_located_at_use _ =
  let source =
    module_source
      [ own_decl;
        "pred role_script(script_hash::in) is semidet.";
        "role_script(\"" ^ String.sub own_hex 0 40 ^ "\")." ]
  in
  let error = expect_error source "CLOG-E2013" in
  assert_span_is 4 13 error

let test_variable_cannot_span_credential_types _ =
  (* A credential payload never equals a payment key: the variable type law
     refuses the cross-credential use at the second occurrence. *)
  let source =
    module_source
      [ own_decl;
        "pred claim(script_hash::out) is semidet.";
        "claim(Own) :- own_script_hash(Own), tx_signatory(Own)." ]
  in
  let error = expect_error source "CLOG-E2004" in
  assert_bool "the type-clash diagnostic names the two credential types"
    (try
       ignore
         (Str.search_forward
            (Str.regexp_string "was previously used as script_hash")
            error.R.message 0);
       true
     with Not_found -> false)

let test_unground_script_key_is_located _ =
  (* An In credential that nothing bound is a planner scheduling error at
     the variable's span — identity is never silently unbound. *)
  let source =
    module_source
      [ output_at_script_decl;
        "pred leak(integer::out) is nondet.";
        "leak(A) :- tx_output_at_script(Unbound, A)." ]
  in
  let error = expect_error source "CLOG-E2301" in
  assert_span_is 4 32 error

let test_count_over_computed_at_script_relation_is_rejected _ =
  let source =
    module_source
      (sum_output_at_script_decls
       @ [ own_decl;
           "pred twice(integer::out) is det.";
           "twice(N) :- count(sum_output_asset_at_script(\"" ^ own_hex
           ^ "\", \"" ^ cs ^ "\", \"" ^ tn ^ "\", _), N)." ])
  in
  let analysis =
    match
      R.analyze_source ~filename:"il.clog" ~bounds:(declared_bounds source)
        ~own_script_hash:own_handle source
    with
    | Ok analysis -> analysis
    | Error error ->
        assert_failure
          ("analysis rejected before execution: " ^ R.format_error error)
  in
  let error =
    match E.execute analysis with
    | Ok _ -> assert_failure "count over a computed at-script relation executed"
    | Error error -> error
  in
  assert_string_equal ~msg:"computed-relation count rejection" "CLOG-E2617"
    error.E.code

(* ------------------------------------------------------------------ *)

let suite =
  "own-script identity + credential equality (I-L)" >::: [
       "check-positive minimal modules" >:: test_check_positive_minimal_modules;
       "own_script_hash reads the context credential" >::
       test_own_script_hash_reads_the_context_credential;
       "credential equality: datum-declared join" >::
       test_credential_equality_datum_declared_join;
       "credential equality: mismatch fails closed" >::
       test_credential_equality_mismatch_fails_closed;
       "credential equality is bytewise, not textual" >::
       test_credential_equality_is_bytewise_not_textual;
       "outputs-at-own-script value probe" >::
       test_outputs_at_own_script_value_probe;
       "quoted credential ground query" >::
       test_quoted_credential_ground_query_selects_row;
       "lovelace-at-script shares the outputs fixture" >::
       test_lovelace_at_script_shares_outputs_fixture;
       "tx_output_at_script keyed enumeration" >::
       test_tx_output_at_script_keyed_enumeration;
       "tx_input_value_at_script mirror" >:: test_input_value_at_script_mirror;
       "sum_output_asset_at_script computed det" >::
       test_sum_output_asset_at_script_computed_det;
       "sum_output_asset_at_script absent asset totals zero" >::
       test_sum_output_asset_at_script_absent_asset_totals_zero;
       "sum_input_asset_at_script mirror" >::
       test_sum_input_asset_at_script_mirror;
       "absent own credential fails closed" >::
       test_own_credential_absent_fails_closed;
       "reserved identity cannot be defined in source" >::
       test_reserved_relations_cannot_be_defined_in_source;
       "own_script_hash declaration diagnostics" >::
       test_own_script_hash_declaration_diagnostics;
       "at-script declaration diagnostics" >::
       test_at_script_declaration_diagnostics;
       "at-script sums require their enumerations" >::
       test_sum_at_script_requires_enumeration;
       "fixture without declaration is a located error" >::
       test_fixture_without_declaration_is_located_error;
       "malformed fixture script hash fails closed" >::
       test_malformed_fixture_script_hash_fails_closed;
       "quoted literal width is located at use" >::
       test_quoted_literal_width_is_located_at_use;
       "variable cannot span credential types" >::
       test_variable_cannot_span_credential_types;
       "unground script key is located" >:: test_unground_script_key_is_located;
       "count over computed at-script relation is rejected" >::
       test_count_over_computed_at_script_relation_is_rejected;
     ]

let () = run_test_tt_main suite
