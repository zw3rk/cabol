(* ML (residual-closure R3 2026-10-08) — cardalog minting purpose boundary.

   The reserved relation family for the MINTING script purpose head, on the
   X-R (CLG-22) idiom: [mint_policy_id] reads the PolicyId the MINTING
   ScriptInfo carries (identity-from-context only, FAM-2 — one row for a
   minting context, zero rows for a non-minting or absent context),
   [tx_mint_asset] is the keyed mint view (the assets minted under a ground
   policy: names and quantities, a negative quantity a burn), and
   [mint_asset_count] is the transaction-level count of distinct minted
   assets. The keyed view and the count share the V-L tx_mint mint-map
   fixture. Evidence classes follow the XR exemplar: (a) check-positive
   minimal modules, (b) value-level accept/reject on concrete minting and
   spending-shaped fixtures (the wrong-purpose case rejects), and (c)
   located diagnostics for malformed uses and fixtures. A final group runs
   the GEN-10 residual route: [purpose(minting).] gates a compiled
   validator on concrete V3 ScriptContext data — the Minting ScriptInfo
   accepts, the Spending ScriptInfo and a malformed Minting ScriptInfo
   reject. *)

open OUnit2

module R = Cabol_cardalog.Cardano_relations
module E = Cabol_cardalog.Reference_executor
module P = Cabol_cardalog.Planner
module S = Cabol_cardalog.Syntax
module F = Cabol_cardalog.Fact_catalog
module T = Cabol_kernel.Types
module C = Cabol_cardalog.Checked

(* Residual-route (group d) modules: the GEN-10 surface + kernel fixtures. *)
module U = Cabol_uplc.Uplc_ast
module Scf = Cabol_kernel.Sc_fixture
module Purpose = Cabol_kernel.Script_context
module Pv3 = Cabol_common.Plutus_v3
module Backend = Cabol_backend

(* Distinct 28-byte policy payloads as 56-hex spellings; the uppercase twin
   proves the join is bytewise on the payload, not textual. *)
let own_hex = String.concat "" (List.init 28 (fun _ -> "3c"))
let other_hex = String.concat "" (List.init 28 (fun _ -> "4d"))
let own_upper_hex = String.uppercase_ascii own_hex

let decode type_name hex =
  match C.decode_hex_nominal_literal type_name hex with
  | Ok value -> value
  | Error message -> assert_failure message

let own_decoded = decode "currency_symbol" own_hex

let mint_policy_id_decl =
  "pred mint_policy_id(currency_symbol::out) is semidet."

let tx_mint_asset_decl =
  "pred tx_mint_asset(currency_symbol::in, token_name::out, integer::out) \
   is nondet."

let mint_asset_count_decl = "pred mint_asset_count(integer::out) is semidet."

let signatory_decl = "pred tx_signatory(payment_key_hash::out) is nondet."

let module_source extra =
  signatory_decl ^ "\n" ^ String.concat "\n" (List.filter (( <> ) "") extra) ^ "\n"

let declared_bounds source =
  (* Every declaration needs a finite bound, and a bound may not name an
     undeclared predicate — so derive the bound list from the source. *)
  let names =
    match S.parse ~filename:"ml.clog" source with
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

let analyze ?filename ?policy ?mint source =
  match
    R.analyze_source ~filename:(Option.value filename ~default:"ml.clog")
      ~bounds:(declared_bounds source) ?minting_policy:policy ?mint
      source
  with
  | Ok value -> value
  | Error error -> assert_failure (R.format_error error)

let expect_error ?policy ?mint source code =
  match
    R.analyze_source ~filename:"ml.clog" ~bounds:(declared_bounds source)
      ?minting_policy:policy ?mint source
  with
  | Ok _ -> assert_failure ("accepted source: " ^ source)
  | Error error ->
      assert_equal
        ~msg:
          (Printf.sprintf "diagnostic code for %S (got %s)" source error.R.code)
        code error.R.code;
      error

let assert_span_is line column error =
  assert_equal ~msg:"diagnostic start line" ~printer:string_of_int line
    error.R.span.S.start_pos.S.line;
  assert_equal ~msg:"diagnostic start column" ~printer:string_of_int column
    error.R.span.S.start_pos.S.column

let assert_string_equal ~msg expected actual =
  assert_equal ~msg ~printer:(fun s -> s) expected actual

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

let test_check_positive_minimal_modules _ =
  let modules =
    [ ("mint_policy_id", [ mint_policy_id_decl ]);
      ("tx_mint_asset", [ tx_mint_asset_decl ]);
      ("mint_asset_count", [ mint_asset_count_decl ]) ]
  in
  List.iter
    (fun (name, extra) ->
      let analysis = analyze (module_source extra) in
      assert_bool
        (name ^ " is a reserved declaration of the analysis")
        (List.exists
           (fun (reserved : R.reserved_declaration) ->
             String.equal reserved.declaration.C.name name)
           analysis.R.reserved_relations))
    modules

(* ------------------------------------------------------------------ *)
(* {1 (b) Value-level accept/reject on concrete fixtures} *)

let cs_value atom = F.Named { type_name = "currency_symbol"; atom }

(* Token-name atoms canonicalize to the decoded payload, exactly what the
   fixture rows and quoted literals decode to. *)
let tn_value hex = F.Named { type_name = "token_name"; atom = decode "token_name" hex }

let test_mint_head_reads_policy_id _ =
  let analysis =
    analyze ~policy:own_hex
      (module_source
         [ mint_policy_id_decl;
           "pred claim(currency_symbol::out) is semidet.";
           "claim(P) :- mint_policy_id(P)." ])
  in
  let result = execute analysis in
  assert_rows_equal ~msg:"mint head binds the MINTING ScriptInfo policy id"
    [ [ cs_value own_decoded ] ]
    (rows_of result "claim");
  let relation = relation_of result "mint_policy_id" in
  assert_equal 1 (List.length relation.E.rows);
  (match relation.E.rows with
   | row :: _ ->
       (match row.E.proof with
        | E.External_typed { relation = name; _ } ->
            assert_string_equal ~msg:"mint head row provenance"
              "mint_policy_id" name
        | _ -> assert_failure "mint head row lost its external provenance")
   | [] -> assert_failure "mint policy table is empty")

let test_keyed_mint_view_binds_names_and_quantities _ =
  let analysis =
    analyze ~policy:own_hex
      ~mint:
        [ (own_hex, "beef", Z.of_int 2);
          (own_hex, "cafe", Z.of_int 3);
          (other_hex, "beef", Z.of_int 9);
        ]
      (module_source
         [ mint_policy_id_decl; tx_mint_asset_decl;
           "pred minted(token_name::out, integer::out) is nondet.";
           "minted(T, Q) :- mint_policy_id(P), tx_mint_asset(P, T, Q)." ])
  in
  let result = execute analysis in
  assert_rows_equal
    ~msg:"keyed mint view yields the head policy's assets"
    [ [ tn_value "beef"; F.Integer (Z.of_int 2) ];
      [ tn_value "cafe"; F.Integer (Z.of_int 3) ] ]
    (rows_of result "minted")

let test_burn_quantities_materialize _ =
  (* A negative quantity is a burn (the V-L mint law); the keyed view
     carries it unchanged — the policy sees what it burns. *)
  let analysis =
    analyze
      ~mint:[ (own_hex, "dead", Z.of_int (-5)) ]
      (module_source
         [ tx_mint_asset_decl;
           "pred burned(token_name::out, integer::out) is nondet.";
           "burned(T, Q) :- tx_mint_asset(\"" ^ own_hex ^ "\", T, Q)." ])
  in
  let result = execute analysis in
  assert_rows_equal ~msg:"burn quantity materializes"
    [ [ tn_value "dead"; F.Integer (Z.of_int (-5)) ] ]
    (rows_of result "burned")

let test_ground_policy_literal_keys_the_view _ =
  let analysis =
    analyze
      ~mint:
        [ (own_hex, "beef", Z.of_int 2);
          (other_hex, "cafe", Z.of_int 7);
        ]
      (module_source
         [ tx_mint_asset_decl;
           "pred minted(token_name::out, integer::out) is nondet.";
           "minted(T, Q) :- tx_mint_asset(\"" ^ other_hex ^ "\", T, Q)." ])
  in
  let result = execute analysis in
  assert_rows_equal ~msg:"ground policy literal selects its own rows"
    [ [ tn_value "cafe"; F.Integer (Z.of_int 7) ] ]
    (rows_of result "minted")

let test_wrong_policy_join_fails_closed _ =
  (* The mint map carries only the other policy's assets; the head policy's
     keyed view has no rows — the clause fails, never a cross-policy row. *)
  let analysis =
    analyze ~policy:own_hex
      ~mint:[ (other_hex, "beef", Z.of_int 9) ]
      (module_source
         [ mint_policy_id_decl; tx_mint_asset_decl;
           "pred minted(token_name::out, integer::out) is nondet.";
           "minted(T, Q) :- mint_policy_id(P), tx_mint_asset(P, T, Q)." ])
  in
  let result = execute analysis in
  assert_rows_equal ~msg:"assets of another policy reject" []
    (rows_of result "minted")

let test_mint_asset_count_is_the_map_size _ =
  let analysis =
    analyze
      ~mint:
        [ (own_hex, "beef", Z.of_int 2);
          (own_hex, "cafe", Z.of_int 3);
          (other_hex, "beef", Z.of_int 9);
        ]
      (module_source
         [ mint_asset_count_decl;
           "pred total(integer::out) is semidet.";
           "total(N) :- mint_asset_count(N)." ])
  in
  let result = execute analysis in
  assert_rows_equal ~msg:"mint_asset_count is the transaction-level row"
    [ [ F.Integer (Z.of_int 3) ] ]
    (rows_of result "total")

let test_mint_asset_count_dedups_decoded_keys _ =
  (* The count is the distinct decoded asset key set — a repeated key under
     a different hex spelling is one asset, never an inflated count. *)
  let analysis =
    analyze
      ~mint:
        [ (own_hex, "beef", Z.of_int 2);
          (own_upper_hex, "BEEF", Z.of_int 4);
          (other_hex, "cafe", Z.of_int 9);
        ]
      (module_source
         [ mint_asset_count_decl;
           "pred total(integer::out) is semidet.";
           "total(N) :- mint_asset_count(N)." ])
  in
  let result = execute analysis in
  assert_rows_equal ~msg:"spelling variants are one asset key"
    [ [ F.Integer (Z.of_int 2) ] ]
    (rows_of result "total")

let test_empty_mint_fixture_counts_zero _ =
  let analysis =
    analyze ~mint:[]
      (module_source
         [ mint_asset_count_decl;
           "pred total(integer::out) is semidet.";
           "total(N) :- mint_asset_count(N)." ])
  in
  let result = execute analysis in
  assert_rows_equal ~msg:"explicitly empty mint map counts zero"
    [ [ F.Integer Z.zero ] ]
    (rows_of result "total")

let test_absent_fixtures_fail_every_view_closed _ =
  (* Declared but the context carries no mint fixtures: zero rows for every
     view — never a default policy id, asset, or count. *)
  let analysis =
    analyze
      (module_source
         [ mint_policy_id_decl; tx_mint_asset_decl; mint_asset_count_decl;
           "pred head(currency_symbol::out) is semidet.";
           "head(P) :- mint_policy_id(P).";
           "pred minted(token_name::out, integer::out) is nondet.";
           "minted(T, Q) :- mint_policy_id(P), tx_mint_asset(P, T, Q).";
           "pred total(integer::out) is semidet.";
           "total(N) :- mint_asset_count(N)." ])
  in
  let result = execute analysis in
  assert_rows_equal ~msg:"absent policy fixture -> no head row" []
    (rows_of result "head");
  assert_rows_equal ~msg:"absent mint fixture -> no keyed rows" []
    (rows_of result "minted");
  assert_rows_equal ~msg:"absent mint fixture -> no count" []
    (rows_of result "total")

let test_spending_context_rejects_minting_policy _ =
  (* The wrong-purpose case: the same minting policy under a spending-shaped
     context (no minting fixtures) has no rows — every clause fails, the
     validator rejects. *)
  let source =
    module_source
      [ mint_policy_id_decl; tx_mint_asset_decl; mint_asset_count_decl;
        "pred issue(integer::out) is semidet.";
        "issue(Q) :- mint_policy_id(P), tx_mint_asset(P, _Tn, Q), Q >= 0." ]
  in
  let accepting =
    execute
      (analyze ~policy:own_hex ~mint:[ (own_hex, "beef", Z.of_int 2) ] source)
  in
  assert_rows_equal ~msg:"minting context accepts the issue"
    [ [ F.Integer (Z.of_int 2) ] ]
    (rows_of accepting "issue");
  let spending = execute (analyze source) in
  assert_rows_equal ~msg:"spending context rejects the same policy" []
    (rows_of spending "issue");
  assert_equal 0 (List.length (rows_of spending "mint_policy_id"))

let test_policy_id_equals_quoted_constant_bytewise _ =
  (* The deployment-declared policy id is a quoted currency_symbol constant;
     the context-derived mint head joins it bytewise (uppercase spelling,
     lowercase fixture payload). *)
  let analysis =
    analyze ~policy:own_hex
      (module_source
         [ mint_policy_id_decl;
           "pred authority(currency_symbol::in) is semidet.";
           "authority(\"" ^ own_upper_hex ^ "\").";
           "pred claim() is semidet.";
           "claim :- mint_policy_id(P), authority(P)." ])
  in
  let result = execute analysis in
  assert_equal 1 (List.length (rows_of result "claim"))

let test_mismatched_policy_constant_fails_closed _ =
  let analysis =
    analyze ~policy:own_hex
      (module_source
         [ mint_policy_id_decl;
           "pred authority(currency_symbol::in) is semidet.";
           "authority(\"" ^ other_hex ^ "\").";
           "pred claim() is semidet.";
           "claim :- mint_policy_id(P), authority(P)." ])
  in
  let result = execute analysis in
  assert_rows_equal ~msg:"mismatched policy constant rejects" []
    (rows_of result "claim")

let test_tx_mint_and_keyed_view_share_the_mint_map _ =
  (* The V-L enumeration and the ML keyed view read the same fixture: the
     enumeration lists every asset, the keyed view projects one policy's. *)
  let analysis =
    analyze
      ~mint:
        [ (own_hex, "beef", Z.of_int 2);
          (other_hex, "cafe", Z.of_int 7);
        ]
      (module_source
         [ "pred tx_mint(currency_symbol::out, token_name::out, integer::out) \
            is nondet.";
           tx_mint_asset_decl;
           "pred minted(token_name::out, integer::out) is nondet.";
           "minted(T, Q) :- tx_mint_asset(\"" ^ own_hex ^ "\", T, Q)." ])
  in
  let result = execute analysis in
  assert_equal 2 (List.length (rows_of result "tx_mint"));
  assert_rows_equal ~msg:"keyed view projects the same map"
    [ [ tn_value "beef"; F.Integer (Z.of_int 2) ] ]
    (rows_of result "minted")

let test_reserved_minting_relations_cannot_be_defined_in_source _ =
  (* FAM-2: the compiler never lets a source fact fabricate the minting
     policy identity. *)
  let source = module_source [ "mint_policy_id(\"" ^ own_hex ^ "\")." ] in
  let error =
    match
      R.analyze_source ~filename:"ml.clog" ~bounds:(declared_bounds source)
        source
    with
    | Ok _ -> assert_failure "a source fact defined mint_policy_id"
    | Error error -> error
  in
  assert_string_equal ~msg:"reserved-definition code" "CLOG-E2508" error.R.code;
  assert_span_is 2 1 error

(* ------------------------------------------------------------------ *)
(* {1 (c) Located diagnostics for malformed uses} *)

let test_mint_policy_id_declaration_diagnostics _ =
  (* arity *)
  let error =
    expect_error
      (module_source
         [ "pred mint_policy_id(currency_symbol::out, integer::out) is \
            semidet." ])
      "CLOG-E2961"
  in
  assert_span_is 2 6 error;
  (* type *)
  let error =
    expect_error
      (module_source
         [ "pred mint_policy_id(payment_key_hash::out) is semidet." ])
      "CLOG-E2962"
  in
  assert_span_is 2 21 error;
  (* mode *)
  let error =
    expect_error
      (module_source
         [ "pred mint_policy_id(currency_symbol::in) is semidet." ])
      "CLOG-E2963"
  in
  assert_span_is 2 38 error;
  (* determinism *)
  let error =
    expect_error
      (module_source
         [ "pred mint_policy_id(currency_symbol::out) is nondet." ])
      "CLOG-E2964"
  in
  assert_span_is 2 46 error;
  (* bag multiplicity *)
  let error =
    expect_error
      (module_source
         [ "pred mint_policy_id(currency_symbol::out) is semidet bag." ])
      "CLOG-E2965"
  in
  assert_span_is 2 54 error

let test_family_declaration_diagnostics _ =
  (* arity for the keyed view and the count view (the name span, line 2
     col 6) *)
  let arity_cases =
    [ ( "tx_mint_asset arity",
        [ "pred tx_mint_asset(currency_symbol::in, token_name::out) is \
           nondet." ],
        "CLOG-E2967" );
      ( "mint_asset_count arity",
        [ "pred mint_asset_count(integer::out, integer::out) is semidet." ],
        "CLOG-E2973" ) ]
  in
  List.iter
    (fun (label, extra, code) ->
      let error = expect_error (module_source extra) code in
      assert_span_is 2 6 error;
      assert_bool
        (label ^ " message names the relation")
        (String.length error.R.message > 0))
    arity_cases;
  (* keyed mint view mode (the policy column must be `in`) *)
  let error =
    expect_error
      (module_source
         [ "pred tx_mint_asset(currency_symbol::out, token_name::out, \
            integer::out) is nondet." ])
      "CLOG-E2969"
  in
  assert_span_is 2 37 error;
  (* mint_asset_count determinism (must be `semidet`) *)
  let error =
    expect_error
      (module_source [ "pred mint_asset_count(integer::out) is det." ])
      "CLOG-E2976"
  in
  assert_span_is 2 40 error

let test_fixture_without_declaration_is_located_error _ =
  let error = expect_error ~policy:own_hex (module_source []) "CLOG-E2979" in
  assert_span_is 1 1 error;
  let error =
    expect_error ~mint:[ (own_hex, "beef", Z.of_int 1) ] (module_source [])
      "CLOG-E2512"
  in
  assert_span_is 1 1 error;
  assert_bool "the mint pairing diagnostic names the family"
    (try
       ignore
         (Str.search_forward
            (Str.regexp_string "tx_mint_asset")
            error.R.message 0);
       true
     with Not_found -> false)

let test_malformed_policy_width_is_located _ =
  let truncated = String.sub own_hex 0 40 in
  let error =
    expect_error ~policy:truncated
      (module_source [ mint_policy_id_decl ])
      "CLOG-E2513"
  in
  assert_bool "malformed mint policy fixture names the payload width law"
    (try
       ignore
         (Str.search_forward
            (Str.regexp_string "must be exactly 56 hexadecimal characters")
            error.R.message 0);
       true
     with Not_found -> false)

let test_variable_cannot_span_policy_and_signer_nominals _ =
  (* A currency symbol payload never equals a payment key hash: the
     variable type law refuses the cross-nominal use. *)
  let source =
    module_source
      [ mint_policy_id_decl;
        "pred clash() is semidet.";
        "clash :- mint_policy_id(P), tx_signatory(P)." ]
  in
  let error = expect_error source "CLOG-E2004" in
  assert_bool "the type-clash diagnostic names the variable reuse"
    (try
       ignore
         (Str.search_forward
            (Str.regexp_string "previously used as")
            error.R.message 0);
       true
     with Not_found -> false)

let test_unground_mint_key_is_located _ =
  let source =
    module_source
      [ tx_mint_asset_decl;
        "pred leak(token_name::out, integer::out) is nondet.";
        "leak(T, Q) :- tx_mint_asset(Unbound, T, Q)." ]
  in
  let error = expect_error source "CLOG-E2301" in
  assert_span_is 4 29 error

(* ------------------------------------------------------------------ *)
(* {1 (d) Residual route: purpose(minting) on concrete V3 contexts} *)

let compile_surface ~name source =
  try Cabol_cardalog.Surface.compile ~name source
  with Invalid_argument message ->
    {
      Backend.Compile.artifacts = None;
      diagnostics =
        [
          Backend.Diagnostic.error ~code:"CLOG-LC2-E-SHAPE" ~message
            ~origin:Backend.Diagnostic.Lowering ~language_id:"cardalog" ();
        ];
    }

let spending_ctx () =
  Scf.to_script_context_data ~signatories:[] ~output_addrs:[] ~validity_lower:0
    (Scf.c01_accept_fixture ())

let policy_bytes = Bytes.of_string own_hex

let with_script_info script_info =
  match spending_ctx () with
  | U.Constr (tag, [ txinfo; redeemer; _ ]) ->
      U.Constr (tag, [ txinfo; redeemer; script_info ])
  | _ -> assert_failure "spending fixture is not a ScriptContext Constr"

let minting_script_info ?(fields = [ U.B policy_bytes ]) () =
  U.Constr (Z.of_int Pv3.ScriptInfo.minting_tag, fields)

let minting_ctx () =
  Scf.to_script_context_data
    ~mint:(Scf.data_mint_value [ (own_hex, [ ("beef", 2) ]) ])
    (Scf.Minting
       { currency_symbol = own_hex; redeemer_int = 0;
         lovelace_have = 0; lovelace_need = 0 })

let eval_ok arts ctx = Backend.Eval_reference.evaluate_validator_with_data arts ctx

let residual_minting_source =
  "pred go() is semidet.\n\
   purpose(minting).\n\
   go.\n"

let test_residual_minting_purpose_gates_v3_context _ =
  let out = compile_surface ~name:"ml-residual-minting" residual_minting_source in
  let arts =
    match out.Backend.Compile.artifacts with
    | Some arts -> arts
    | None ->
        assert_failure
          ("purpose(minting) did not compile: "
          ^ String.concat "; "
              (List.map Backend.Diagnostic.to_string out.Backend.Compile.diagnostics))
  in
  assert_equal ~msg:"residual mode"
    (Some Backend.Backend_artifacts.Residual)
    arts.Backend.Backend_artifacts.residual_mode;
  (* The Minting ScriptInfo accepts. *)
  assert_bool "minting ScriptContext accepts"
    (Backend.Eval_reference.is_unit_success (eval_ok arts (minting_ctx ())));
  (* The wrong-purpose case: the same artifact under the Spending
     ScriptContext rejects. *)
  assert_bool "spending ScriptContext rejects"
    (Backend.Eval_reference.is_failure (eval_ok arts (spending_ctx ())));
  (* A malformed Minting ScriptInfo (wrong field count) rejects
     fail-closed — the boundary never fabricates the policy id. The
     purpose gate validates the ScriptInfo tag and exact field count; the
     payload's bytestring decode is demanded by the policy-binding legs
     (the A4G minting_policy guard), not by the purpose-only skeleton. *)
  assert_bool "malformed minting ScriptInfo rejects"
    (Backend.Eval_reference.is_failure
       (eval_ok arts (with_script_info (minting_script_info ~fields:[] ()))))

(* ------------------------------------------------------------------ *)

(* ------------------------------------------------------------------ *)
(* R4MV: mint_policy_asset_count — the per-policy mint census. The In   *)
(* currency_symbol key selects the policy; the Out integer is that      *)
(* policy's distinct token-name count (burn entries count; a policy     *)
(* absent from the mint map has no row — the join fails closed).        *)

let mint_policy_asset_count_decl =
  "pred mint_policy_asset_count(currency_symbol::in, integer::out) is semidet."

let test_r4mv_per_policy_census_binds_counts _ =
  let analysis =
    analyze
      ~mint:
        [ (own_hex, "beef", Z.of_int 2);
          (own_hex, "cafe", Z.of_int (-3));
          (other_hex, "beef", Z.of_int 9);
        ]
      (module_source
         [ mint_policy_asset_count_decl;
           "pred census(integer::out) is semidet.";
           "census(N) :- mint_policy_asset_count(\"" ^ own_hex ^ "\", N)." ])
  in
  let result = execute analysis in
  assert_rows_equal
    ~msg:"per-policy census counts the queried policy's names"
    [ [ F.Integer (Z.of_int 2) ] ]
    (rows_of result "census")

let test_r4mv_per_policy_census_absent_policy_fails _ =
  (* The queried policy carries no mint entries: no row — the census
     clause fails closed, never a default 0 row. *)
  let analysis =
    analyze
      ~mint:[ (other_hex, "beef", Z.of_int 9) ]
      (module_source
         [ mint_policy_asset_count_decl;
           "pred census(integer::out) is semidet.";
           "census(N) :- mint_policy_asset_count(\"" ^ own_hex ^ "\", N)." ])
  in
  let result = execute analysis in
  assert_rows_equal
    ~msg:"absent policy has no census row"
    []
    (rows_of result "census")

let test_r4mv_per_policy_census_counts_burn_entries _ =
  let analysis =
    analyze
      ~mint:
        [ (own_hex, "dead", Z.of_int (-1));
          (own_hex, "cafe", Z.of_int 1);
        ]
      (module_source
         [ mint_policy_asset_count_decl;
           "pred census(integer::out) is semidet.";
           "census(N) :- mint_policy_asset_count(\"" ^ own_hex ^ "\", N)." ])
  in
  let result = execute analysis in
  assert_rows_equal
    ~msg:"burn entries count toward the census"
    [ [ F.Integer (Z.of_int 2) ] ]
    (rows_of result "census")

let test_r4mv_per_policy_census_keys_by_literal _ =
  (* The ground quoted literal keys the census exactly like the keyed
     mint view (the uppercase twin is the same policy, bytewise); the
     two spellings of one token count once (user decision 2026-10-24). *)
  let analysis =
    analyze
      ~mint:
        [ (own_hex, "beef", Z.of_int 2);
          (own_upper_hex, "BEEF", Z.of_int 4);
          (other_hex, "cafe", Z.of_int 7);
        ]
      (module_source
         [ mint_policy_asset_count_decl;
           "pred census(integer::out) is semidet.";
           "census(N) :- mint_policy_asset_count(\"" ^ own_upper_hex
           ^ "\", N)." ])
  in
  let result = execute analysis in
  assert_rows_equal
    ~msg:"literal key counts the bytewise-decoded policy's names"
    [ [ F.Integer (Z.of_int 1) ] ]
    (rows_of result "census")

(* User decision 2026-10-24 (DEBT-RC-CLG-MINT-COUNT, register CLG-29):
   the per-policy census counts DISTINCT token names per policy, exactly
   like mint_asset_count — repeated canonical keys under different hex
   spellings count once. "gold" is 676f6c64; "silver" is 73696c766572. *)
let test_r4mv_per_policy_census_dedups_token_spellings _ =
  let analysis =
    analyze
      ~mint:
        [ (own_hex, "676f6c64", Z.of_int 5);
          (own_hex, "676F6C64", Z.of_int 5);
          (own_hex, "73696c766572", Z.of_int 1);
        ]
      (module_source
         [ mint_policy_asset_count_decl;
           "pred census(integer::out) is semidet.";
           "census(N) :- mint_policy_asset_count(\"" ^ own_hex ^ "\", N)." ])
  in
  let result = execute analysis in
  assert_rows_equal
    ~msg:"repeated token spellings count once per policy"
    [ [ F.Integer (Z.of_int 2) ] ]
    (rows_of result "census")

let test_r4mv_per_policy_census_without_repeats_is_row_count _ =
  (* No repeated token: the distinct count is the row count (unchanged). *)
  let analysis =
    analyze
      ~mint:
        [ (own_hex, "beef", Z.of_int 2);
          (own_hex, "cafe", Z.of_int 3);
          (other_hex, "beef", Z.of_int 9);
        ]
      (module_source
         [ mint_policy_asset_count_decl;
           "pred census(integer::out) is semidet.";
           "census(N) :- mint_policy_asset_count(\"" ^ own_hex ^ "\", N)." ])
  in
  let result = execute analysis in
  assert_rows_equal
    ~msg:"policy without repeated tokens counts its rows"
    [ [ F.Integer (Z.of_int 2) ] ]
    (rows_of result "census")

let test_r4mv_per_policy_census_absent_mint_has_no_rows _ =
  (* An absent mint fixture materializes zero census rows — never a
     default count; an explicitly empty mint has no policy either. *)
  let source =
    module_source
      [ mint_policy_asset_count_decl;
        "pred census(integer::out) is semidet.";
        "census(N) :- mint_policy_asset_count(\"" ^ own_hex ^ "\", N)." ]
  in
  let absent = execute (analyze source) in
  assert_rows_equal ~msg:"absent mint has no census row" []
    (rows_of absent "census");
  let empty = execute (analyze ~mint:[] source) in
  assert_rows_equal ~msg:"empty mint has no census row" []
    (rows_of empty "census")

let test_r4mv_per_policy_census_sums_to_whole_count _ =
  (* Agreement: on a multi-policy fixture with repeated spellings, the
     whole-mint count equals the sum of the per-policy counts. *)
  let analysis =
    analyze
      ~mint:
        [ (own_hex, "beef", Z.of_int 2);
          (own_upper_hex, "BEEF", Z.of_int 4);
          (other_hex, "cafe", Z.of_int 9);
          (other_hex, "CAFE", Z.of_int 1);
        ]
      (module_source
         [ mint_asset_count_decl; mint_policy_asset_count_decl;
           "pred total(integer::out) is semidet.";
           "total(N) :- mint_asset_count(N).";
           "pred census_own(integer::out) is semidet.";
           "census_own(N) :- mint_policy_asset_count(\"" ^ own_hex ^ "\", N).";
           "pred census_other(integer::out) is semidet.";
           "census_other(N) :- mint_policy_asset_count(\"" ^ other_hex
           ^ "\", N)." ])
  in
  let result = execute analysis in
  assert_rows_equal ~msg:"whole count dedups spellings"
    [ [ F.Integer (Z.of_int 2) ] ]
    (rows_of result "total");
  assert_rows_equal ~msg:"own policy counts one distinct token"
    [ [ F.Integer (Z.of_int 1) ] ]
    (rows_of result "census_own");
  assert_rows_equal ~msg:"other policy counts one distinct token"
    [ [ F.Integer (Z.of_int 1) ] ]
    (rows_of result "census_other")

(* DEBT-CLG-EMPTY-TOKEN-NAME: the ledger allows an empty token name (the
   common single-asset/NFT shape; ada itself is the empty token under the
   empty policy), so the mint fixture and quoted token-name literals decode
   "" to the empty byte string. The policy id keeps its 56-hex law — an
   empty policy is still refused wherever it was refused before. *)

let test_empty_token_name_mint_counts_one _ =
  (* (P1, "", 1) is accepted: the whole-mint and per-policy counts are 1,
     and the keyed mint view yields the empty-name row. *)
  let analysis =
    analyze
      ~mint:[ (own_hex, "", Z.of_int 1) ]
      (module_source
         [ mint_asset_count_decl; mint_policy_asset_count_decl; tx_mint_asset_decl;
           "pred total(integer::out) is semidet.";
           "total(N) :- mint_asset_count(N).";
           "pred census(integer::out) is semidet.";
           "census(N) :- mint_policy_asset_count(\"" ^ own_hex ^ "\", N).";
           "pred minted(token_name::out, integer::out) is nondet.";
           "minted(T, Q) :- tx_mint_asset(\"" ^ own_hex ^ "\", T, Q)." ])
  in
  let result = execute analysis in
  assert_rows_equal ~msg:"whole mint counts the empty-name asset"
    [ [ F.Integer (Z.of_int 1) ] ]
    (rows_of result "total");
  assert_rows_equal ~msg:"per-policy census counts the empty-name asset"
    [ [ F.Integer (Z.of_int 1) ] ]
    (rows_of result "census");
  assert_rows_equal ~msg:"keyed view yields the empty token name"
    [ [ tn_value ""; F.Integer (Z.of_int 1) ] ]
    (rows_of result "minted")

let test_empty_token_name_is_distinct_from_zero_byte _ =
  (* (P1, "", 1) plus (P1, "00", 1) are two distinct tokens: the empty
     name is not the one-zero-byte name. *)
  let analysis =
    analyze
      ~mint:[ (own_hex, "", Z.of_int 1); (own_hex, "00", Z.of_int 1) ]
      (module_source
         [ mint_asset_count_decl; mint_policy_asset_count_decl;
           "pred total(integer::out) is semidet.";
           "total(N) :- mint_asset_count(N).";
           "pred census(integer::out) is semidet.";
           "census(N) :- mint_policy_asset_count(\"" ^ own_hex ^ "\", N)." ])
  in
  let result = execute analysis in
  assert_rows_equal ~msg:"empty and zero-byte names count twice"
    [ [ F.Integer (Z.of_int 2) ] ]
    (rows_of result "total");
  assert_rows_equal ~msg:"per-policy census counts both names"
    [ [ F.Integer (Z.of_int 2) ] ]
    (rows_of result "census")

let test_quoted_empty_token_name_literal_joins_fixture _ =
  (* A quoted "" token_name literal in a source fact decodes to the empty
     byte string and joins the empty-name fixture row from the keyed view
     (the view's token column is Out, so the literal enters through a user
     predicate, like the policy-id bytewise-join test above). *)
  let analysis =
    analyze
      ~mint:[ (own_hex, "", Z.of_int 1); (own_hex, "beef", Z.of_int 2) ]
      (module_source
         [ tx_mint_asset_decl;
           "pred is_empty(token_name::in) is semidet.";
           "is_empty(\"\").";
           "pred empty_qty(integer::out) is nondet.";
           "empty_qty(Q) :- tx_mint_asset(\"" ^ own_hex
           ^ "\", T, Q), is_empty(T)." ])
  in
  let result = execute analysis in
  assert_rows_equal ~msg:"quoted empty literal joins the empty-name row"
    [ [ F.Integer (Z.of_int 1) ] ]
    (rows_of result "empty_qty")

let test_empty_policy_id_is_refused _ =
  (* An empty policy id is still refused: the 56-hex law is unchanged. *)
  let error =
    expect_error
      ~mint:[ ("", "beef", Z.of_int 1) ]
      (module_source [ tx_mint_asset_decl ])
      "CLOG-E2513"
  in
  assert_bool "empty mint policy fixture names the payload width law"
    (try
       ignore
         (Str.search_forward
            (Str.regexp_string "must be exactly 56 hexadecimal characters")
            error.R.message 0);
       true
     with Not_found -> false);
  let literal_error =
    expect_error
      (module_source
         [ tx_mint_asset_decl;
           "pred minted(token_name::out, integer::out) is nondet.";
           "minted(T, Q) :- tx_mint_asset(\"\", T, Q)." ])
      "CLOG-E2013"
  in
  assert_bool "empty policy literal names the payload width law"
    (try
       ignore
         (Str.search_forward
            (Str.regexp_string "must be exactly 56 hexadecimal characters")
            literal_error.R.message 0);
       true
     with Not_found -> false)

let test_malformed_token_names_are_refused _ =
  (* Odd-length, non-hex, and 33-byte token names are still refused with
     CLOG-E2513 exactly as before — both as fixtures and as quoted
     literals (CLOG-E2013 at check time). *)
  let bad_names =
    [ "abc"; "zz"; String.concat "" (List.init 33 (fun _ -> "ab")) ]
  in
  List.iter
    (fun bad ->
      let error =
        expect_error
          ~mint:[ (own_hex, bad, Z.of_int 1) ]
          (module_source [ tx_mint_asset_decl ])
          "CLOG-E2513"
      in
      assert_bool
        ("malformed fixture token name " ^ bad ^ " names the width law")
        (try
           ignore
             (Str.search_forward
                (Str.regexp_string "must be 0-64 hexadecimal characters")
                error.R.message 0);
           true
         with Not_found -> false);
      let literal_error =
        expect_error
          (module_source
             [ tx_mint_asset_decl;
               "pred minted(token_name::out, integer::out) is nondet.";
               "minted(T, Q) :- tx_mint_asset(\"" ^ own_hex ^ "\", \"" ^ bad
               ^ "\", Q)." ])
          "CLOG-E2013"
      in
      assert_bool
        ("malformed literal token name " ^ bad ^ " names the width law")
        (try
           ignore
             (Str.search_forward
                (Str.regexp_string "must be 0-64 hexadecimal characters")
                literal_error.R.message 0);
           true
         with Not_found -> false))
    bad_names

let suite =
  "minting purpose boundary (ML)" >::: [
       "check-positive minimal modules" >:: test_check_positive_minimal_modules;
       "mint head reads the policy id" >:: test_mint_head_reads_policy_id;
       "keyed mint view binds names and quantities" >::
       test_keyed_mint_view_binds_names_and_quantities;
       "burn quantities materialize" >:: test_burn_quantities_materialize;
       "ground policy literal keys the view" >::
       test_ground_policy_literal_keys_the_view;
       "wrong policy join fails closed" >:: test_wrong_policy_join_fails_closed;
       "mint_asset_count is the map size" >::
       test_mint_asset_count_is_the_map_size;
       "mint_asset_count dedups decoded keys" >::
       test_mint_asset_count_dedups_decoded_keys;
       "empty mint fixture counts zero" >::
       test_empty_mint_fixture_counts_zero;
       "absent fixtures fail every view closed" >::
       test_absent_fixtures_fail_every_view_closed;
       "spending context rejects the minting policy" >::
       test_spending_context_rejects_minting_policy;
       "policy id equals a quoted constant bytewise" >::
       test_policy_id_equals_quoted_constant_bytewise;
       "mismatched policy constant fails closed" >::
       test_mismatched_policy_constant_fails_closed;
       "tx_mint and the keyed view share the mint map" >::
       test_tx_mint_and_keyed_view_share_the_mint_map;
       "reserved minting relations cannot be defined in source" >::
       test_reserved_minting_relations_cannot_be_defined_in_source;
       "mint_policy_id declaration diagnostics" >::
       test_mint_policy_id_declaration_diagnostics;
       "family declaration diagnostics" >:: test_family_declaration_diagnostics;
       "fixture without declaration is a located error" >::
       test_fixture_without_declaration_is_located_error;
       "malformed policy width is located" >::
       test_malformed_policy_width_is_located;
       "variable cannot span policy and signer nominals" >::
       test_variable_cannot_span_policy_and_signer_nominals;
       "unground mint key is located" >:: test_unground_mint_key_is_located;
       "residual purpose(minting) gates concrete V3 contexts" >::
       test_residual_minting_purpose_gates_v3_context;
       "R4MV per-policy mint census binds counts" >::
       test_r4mv_per_policy_census_binds_counts;
       "R4MV per-policy census absent policy fails closed" >::
       test_r4mv_per_policy_census_absent_policy_fails;
       "R4MV per-policy census counts burn entries" >::
       test_r4mv_per_policy_census_counts_burn_entries;
       "R4MV per-policy census keys by literal bytewise" >::
       test_r4mv_per_policy_census_keys_by_literal;
       "R4MV per-policy census dedups token spellings" >::
       test_r4mv_per_policy_census_dedups_token_spellings;
       "R4MV per-policy census without repeats is row count" >::
       test_r4mv_per_policy_census_without_repeats_is_row_count;
       "R4MV per-policy census absent mint has no rows" >::
       test_r4mv_per_policy_census_absent_mint_has_no_rows;
       "R4MV per-policy census sums to whole count" >::
       test_r4mv_per_policy_census_sums_to_whole_count;
       "empty token name mints and counts one" >::
       test_empty_token_name_mint_counts_one;
       "empty token name is distinct from zero byte" >::
       test_empty_token_name_is_distinct_from_zero_byte;
       "quoted empty token name literal joins the fixture" >::
       test_quoted_empty_token_name_literal_joins_fixture;
       "empty policy id is refused" >:: test_empty_policy_id_is_refused;
       "malformed token names are refused" >::
       test_malformed_token_names_are_refused;
     ]

let () = run_test_tt_main suite
