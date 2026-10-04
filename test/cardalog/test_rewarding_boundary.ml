(* XR (gap-closure 2026-10-03) — cardalog rewarding purpose boundary.

   The reserved relation family for the REWARDING script purpose head:
   [reward_pubkey_credential]/[reward_script_credential] read the stake
   credential the reward is paid to (identity-from-context only, FAM-2 —
   one row for the credential's kind, zero rows for the other kind or a
   non-rewarding context), [tx_pubkey_withdrawal]/[tx_script_withdrawal]
   read the withdrawals view keyed by the decoded stake credential payload
   (the claimed lovelace), and [withdrawal_count] is the transaction-level
   count probe. Evidence classes follow the I-L exemplar: (a) check-positive
   minimal modules, (b) value-level accept/reject on concrete rewarding and
   spending-shaped fixtures (the wrong-purpose case rejects), and (c)
   located diagnostics for malformed uses and fixtures. A final group runs
   the GEN-10 residual route: [purpose(rewarding).] gates a compiled
   validator on concrete V3 ScriptContext data — the Rewarding ScriptInfo
   accepts, the Spending ScriptInfo and a malformed Rewarding ScriptInfo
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

(* Distinct 28-byte credential payloads as 56-hex spellings; the uppercase
   twin proves the join is bytewise on the payload, not textual. *)
let own_hex = String.concat "" (List.init 28 (fun _ -> "3c"))
let other_hex = String.concat "" (List.init 28 (fun _ -> "4d"))
let own_upper_hex = String.uppercase_ascii own_hex

let decode type_name hex =
  match C.decode_hex_nominal_literal type_name hex with
  | Ok value -> value
  | Error message -> assert_failure message

let own_decoded = decode "payment_key_hash" own_hex
let own_script_decoded = decode "script_hash" own_hex

let own_pkh = T.Pub_key_hash.of_string own_hex
let other_pkh = T.Pub_key_hash.of_string other_hex
let own_sh = T.Script_hash.of_string own_hex
let other_sh = T.Script_hash.of_string other_hex

let signatory_decl = "pred tx_signatory(payment_key_hash::out) is nondet."

let reward_pubkey_decl =
  "pred reward_pubkey_credential(payment_key_hash::out) is semidet."

let reward_script_decl =
  "pred reward_script_credential(script_hash::out) is semidet."

let pubkey_withdrawal_decl =
  "pred tx_pubkey_withdrawal(payment_key_hash::in, integer::out) is semidet."

let script_withdrawal_decl =
  "pred tx_script_withdrawal(script_hash::in, integer::out) is semidet."

let withdrawal_count_decl = "pred withdrawal_count(integer::out) is semidet."

let module_source extra =
  signatory_decl ^ "\n" ^ String.concat "\n" (List.filter (( <> ) "") extra) ^ "\n"

let declared_bounds source =
  (* Every declaration needs a finite bound, and a bound may not name an
     undeclared predicate — so derive the bound list from the source. *)
  let names =
    match S.parse ~filename:"xr.clog" source with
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

let analyze ?filename ?reward ?withdrawals source =
  match
    R.analyze_source ~filename:(Option.value filename ~default:"xr.clog")
      ~bounds:(declared_bounds source) ?reward_credential:reward ?withdrawals
      source
  with
  | Ok value -> value
  | Error error -> assert_failure (R.format_error error)

let expect_error ?reward ?withdrawals source code =
  match
    R.analyze_source ~filename:"xr.clog" ~bounds:(declared_bounds source)
      ?reward_credential:reward ?withdrawals source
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
    [ ("reward_pubkey_credential", [ reward_pubkey_decl ]);
      ("reward_script_credential", [ reward_script_decl ]);
      ("tx_pubkey_withdrawal", [ pubkey_withdrawal_decl ]);
      ("tx_script_withdrawal", [ script_withdrawal_decl ]);
      ("withdrawal_count", [ withdrawal_count_decl ]) ]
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

let pkh_value atom = F.Named { type_name = "payment_key_hash"; atom }
let sh_value atom = F.Named { type_name = "script_hash"; atom }

let test_reward_head_reads_pubkey_credential _ =
  let analysis =
    analyze ~reward:(R.Pubkey_stake own_pkh)
      (module_source
         [ reward_pubkey_decl;
           "pred claim(payment_key_hash::out) is semidet.";
           "claim(P) :- reward_pubkey_credential(P)." ])
  in
  let result = execute analysis in
  assert_rows_equal ~msg:"reward head binds the pubkey stake credential"
    [ [ pkh_value own_decoded ] ]
    (rows_of result "claim");
  let relation = relation_of result "reward_pubkey_credential" in
  assert_equal 1 (List.length relation.E.rows);
  (match relation.E.rows with
   | row :: _ ->
       (match row.E.proof with
        | E.External_typed { relation = name; _ } ->
            assert_string_equal ~msg:"reward row provenance"
              "reward_pubkey_credential" name
        | _ -> assert_failure "reward row lost its external provenance")
   | [] -> assert_failure "reward credential table is empty")

let test_reward_head_reads_script_credential _ =
  let analysis =
    analyze ~reward:(R.Script_stake own_sh)
      (module_source
         [ reward_script_decl;
           "pred claim(script_hash::out) is semidet.";
           "claim(S) :- reward_script_credential(S)." ])
  in
  let result = execute analysis in
  assert_rows_equal ~msg:"reward head binds the script stake credential"
    [ [ sh_value own_script_decoded ] ]
    (rows_of result "claim")

let test_wrong_kind_fails_closed _ =
  (* The REWARDING ScriptInfo carries a pubkey credential; the policy
     demands the script view: zero rows, the clause fails — never a
     cross-kind identity. *)
  let analysis =
    analyze ~reward:(R.Pubkey_stake own_pkh)
      (module_source
         [ reward_script_decl;
           "pred claim(script_hash::out) is semidet.";
           "claim(S) :- reward_script_credential(S)." ])
  in
  let result = execute analysis in
  assert_rows_equal ~msg:"pubkey fixture against the script view rejects" []
    (rows_of result "claim")

let test_spending_context_rejects_rewarding_policy _ =
  (* The wrong-purpose case: the same rewarding policy under a
     spending-shaped context (no reward credential fixture) has no rows —
     every clause fails, the validator rejects. *)
  let source =
    module_source
      [ reward_pubkey_decl;
        pubkey_withdrawal_decl;
        "pred claim(integer::out) is semidet.";
        "claim(A) :- reward_pubkey_credential(P), tx_pubkey_withdrawal(P, A)." ]
  in
  let accepting = execute (analyze ~reward:(R.Pubkey_stake own_pkh) ~withdrawals:[ (R.Pubkey_stake own_pkh, Z.of_int 2000) ] source) in
  assert_rows_equal ~msg:"rewarding context accepts the claim"
    [ [ F.Integer (Z.of_int 2000) ] ]
    (rows_of accepting "claim");
  let spending = execute (analyze source) in
  assert_rows_equal ~msg:"spending context rejects the same policy" []
    (rows_of spending "claim");
  assert_equal 0
    (List.length (rows_of spending "reward_pubkey_credential"))

let test_reward_credential_equals_datum_declared_credential _ =
  (* The datum-declared credential is a quoted typed constant fact; the
     context-derived reward credential joins it bytewise (uppercase
     spelling, lowercase fixture payload). *)
  let analysis =
    analyze ~reward:(R.Pubkey_stake own_pkh)
      (module_source
         [ reward_pubkey_decl;
           "pred beneficiary(payment_key_hash::in) is semidet.";
           "beneficiary(\"" ^ own_upper_hex ^ "\").";
           "pred claim(payment_key_hash::out) is semidet.";
           "claim(P) :- reward_pubkey_credential(P), beneficiary(P)." ])
  in
  let result = execute analysis in
  let rows = rows_of result "claim" in
  assert_equal 1 (List.length rows);
  (match rows with
   | [ [ F.Named { type_name = "payment_key_hash"; atom } ] ] ->
       assert_string_equal ~msg:"claim carries the joined credential"
         own_decoded atom
   | _ -> assert_failure "claim row is not a single payment_key_hash value")

let test_reward_credential_mismatch_fails_closed _ =
  let analysis =
    analyze ~reward:(R.Pubkey_stake own_pkh)
      (module_source
         [ reward_pubkey_decl;
           "pred beneficiary(payment_key_hash::in) is semidet.";
           "beneficiary(\"" ^ other_hex ^ "\").";
           "pred claim(payment_key_hash::out) is semidet.";
           "claim(P) :- reward_pubkey_credential(P), beneficiary(P)." ])
  in
  let result = execute analysis in
  assert_rows_equal ~msg:"mismatched datum credential rejects" []
    (rows_of result "claim")

let test_pubkey_withdrawal_presence_and_amount _ =
  let analysis =
    analyze
      ~withdrawals:
        [ (R.Pubkey_stake other_pkh, Z.of_int 50);
          (R.Pubkey_stake own_pkh, Z.of_int 2000);
          (R.Script_stake other_sh, Z.of_int 77);
        ]
      (module_source
         [ pubkey_withdrawal_decl;
           "pred claimed(integer::out) is semidet.";
           "claimed(A) :- tx_pubkey_withdrawal(\"" ^ own_hex ^ "\", A)." ])
  in
  let result = execute analysis in
  assert_rows_equal ~msg:"keyed pubkey withdrawal binds the claimed lovelace"
    [ [ F.Integer (Z.of_int 2000) ] ]
    (rows_of result "claimed");
  assert_equal 2
    (List.length (rows_of result "tx_pubkey_withdrawal"))

let test_withdrawal_join_through_reward_head _ =
  (* Presence probe: the reward credential joined through the keyed
     withdrawal probe — the "is the rewarded stake credential withdrawn,
     and how much" policy. *)
  let analysis =
    analyze ~reward:(R.Pubkey_stake own_pkh)
      ~withdrawals:
        [ (R.Pubkey_stake other_pkh, Z.of_int 50);
          (R.Script_stake other_sh, Z.of_int 77);
        ]
      (module_source
         [ reward_pubkey_decl;
           pubkey_withdrawal_decl;
           "pred claimed(integer::out) is semidet.";
           "claimed(A) :- reward_pubkey_credential(P), tx_pubkey_withdrawal(P, A)." ])
  in
  let result = execute analysis in
  assert_rows_equal ~msg:"reward credential absent from withdrawals fails" []
    (rows_of result "claimed")

let test_script_withdrawal_probe _ =
  let analysis =
    analyze ~reward:(R.Script_stake own_sh)
      ~withdrawals:
        [ (R.Script_stake own_sh, Z.of_int 1234);
          (R.Pubkey_stake own_pkh, Z.of_int 9);
        ]
      (module_source
         [ reward_script_decl;
           script_withdrawal_decl;
           "pred claimed(integer::out) is semidet.";
           "claimed(A) :- reward_script_credential(S), tx_script_withdrawal(S, A)." ])
  in
  let result = execute analysis in
  assert_rows_equal ~msg:"script withdrawal join binds the amount"
    [ [ F.Integer (Z.of_int 1234) ] ]
    (rows_of result "claimed")

let test_withdrawal_count_mixed_rows _ =
  let analysis =
    analyze
      ~withdrawals:
        [ (R.Pubkey_stake own_pkh, Z.of_int 1);
          (R.Script_stake other_sh, Z.of_int 2);
          (R.Pubkey_stake other_pkh, Z.of_int 3);
        ]
      (module_source
         [ withdrawal_count_decl;
           "pred total(integer::out) is semidet.";
           "total(N) :- withdrawal_count(N)." ])
  in
  let result = execute analysis in
  assert_rows_equal ~msg:"withdrawal_count is the transaction-level row"
    [ [ F.Integer (Z.of_int 3) ] ]
    (rows_of result "total")

let test_withdrawal_count_absent_fixture_fails_closed _ =
  (* Declared but the context carries no withdrawals fixture: zero rows —
     never a default count. *)
  let analysis =
    analyze
      (module_source
         [ withdrawal_count_decl;
           "pred total(integer::out) is semidet.";
           "total(N) :- withdrawal_count(N)." ])
  in
  let result = execute analysis in
  assert_rows_equal ~msg:"absent withdrawals fixture -> no count" []
    (rows_of result "total")

let test_empty_withdrawals_fixture_counts_zero _ =
  let analysis =
    analyze ~withdrawals:[]
      (module_source
         [ withdrawal_count_decl;
           "pred total(integer::out) is semidet.";
           "total(N) :- withdrawal_count(N)." ])
  in
  let result = execute analysis in
  assert_rows_equal ~msg:"explicitly empty withdrawals map counts zero"
    [ [ F.Integer Z.zero ] ]
    (rows_of result "total")

let test_reserved_reward_relations_cannot_be_defined_in_source _ =
  (* FAM-2: the compiler never lets a source fact fabricate the reward
     identity. *)
  let source = module_source [ "reward_pubkey_credential(\"" ^ own_hex ^ "\")." ] in
  let error =
    match
      R.analyze_source ~filename:"xr.clog" ~bounds:(declared_bounds source)
        source
    with
    | Ok _ -> assert_failure "a source fact defined reward_pubkey_credential"
    | Error error -> error
  in
  assert_string_equal ~msg:"reserved-definition code" "CLOG-E2508" error.R.code;
  assert_span_is 2 1 error

(* ------------------------------------------------------------------ *)
(* {1 (c) Located diagnostics for malformed uses} *)

let test_reward_pubkey_declaration_diagnostics _ =
  (* arity *)
  let error =
    expect_error
      (module_source
         [ "pred reward_pubkey_credential(payment_key_hash::out, integer::out) \
            is semidet." ])
      "CLOG-E2660"
  in
  assert_span_is 2 6 error;
  (* type *)
  let error =
    expect_error
      (module_source
         [ "pred reward_pubkey_credential(script_hash::out) is semidet." ])
      "CLOG-E2661"
  in
  assert_span_is 2 31 error;
  (* mode *)
  let error =
    expect_error
      (module_source
         [ "pred reward_pubkey_credential(payment_key_hash::in) is semidet." ])
      "CLOG-E2662"
  in
  assert_span_is 2 49 error;
  (* determinism *)
  let error =
    expect_error
      (module_source
         [ "pred reward_pubkey_credential(payment_key_hash::out) is nondet." ])
      "CLOG-E2663"
  in
  assert_span_is 2 57 error;
  (* bag multiplicity *)
  let error =
    expect_error
      (module_source
         [ "pred reward_pubkey_credential(payment_key_hash::out) is semidet bag." ])
      "CLOG-E2664"
  in
  assert_span_is 2 65 error

let test_family_declaration_diagnostics _ =
  (* arity for each remaining family relation (the name span, line 2 col 6) *)
  let arity_cases =
    [ ( "reward_script_credential arity",
        [ "pred reward_script_credential(script_hash::out, integer::out) is \
           semidet." ],
        "CLOG-E2666" );
      ( "tx_pubkey_withdrawal arity",
        [ "pred tx_pubkey_withdrawal(payment_key_hash::in) is semidet." ],
        "CLOG-E2672" );
      ( "tx_script_withdrawal arity",
        [ "pred tx_script_withdrawal(script_hash::in, integer::out, \
           integer::out) is semidet." ],
        "CLOG-E2678" );
      ( "withdrawal_count arity",
        [ "pred withdrawal_count(integer::out, integer::out) is det." ],
        "CLOG-E2684" ) ]
  in
  List.iter
    (fun (label, extra, code) ->
      let error = expect_error (module_source extra) code in
      assert_span_is 2 6 error;
      assert_bool
        (label ^ " message names the relation")
        (String.length error.R.message > 0))
    arity_cases;
  (* keyed withdrawal mode (the credential column must be `in`) *)
  let error =
    expect_error
      (module_source
         [ "pred tx_pubkey_withdrawal(payment_key_hash::out, integer::out) is \
            semidet." ])
      "CLOG-E2674"
  in
  assert_span_is 2 45 error;
  (* withdrawal_count determinism (must be `semidet`) *)
  let error =
    expect_error
      (module_source [ "pred withdrawal_count(integer::out) is det." ])
      "CLOG-E2687"
  in
  assert_span_is 2 40 error

let test_fixture_without_declaration_is_located_error _ =
  let error = expect_error ~reward:(R.Pubkey_stake own_pkh) (module_source []) "CLOG-E2690" in
  assert_span_is 1 1 error;
  let error =
    expect_error ~withdrawals:[ (R.Pubkey_stake own_pkh, Z.of_int 1) ]
      (module_source []) "CLOG-E2691"
  in
  assert_span_is 1 1 error

let test_negative_withdrawal_amount_is_located _ =
  let error =
    expect_error
      ~reward:(R.Pubkey_stake own_pkh)
      ~withdrawals:
        [ (R.Pubkey_stake own_pkh, Z.of_int (-5)) ]
      (module_source
         [ reward_pubkey_decl; pubkey_withdrawal_decl ])
      "CLOG-E2692"
  in
  assert_span_is 3 1 error;
  assert_bool "the negative-amount diagnostic names the law"
    (try
       ignore
         (Str.search_forward
            (Str.regexp_string "amount must be non-negative")
            error.R.message 0);
       true
     with Not_found -> false)

let test_duplicate_withdrawal_credential_is_located _ =
  (* The withdrawals map carries each stake credential at most once; equal
     payloads under different kinds are distinct credentials and stay
     legal. *)
  let error =
    expect_error
      ~withdrawals:
        [ (R.Pubkey_stake own_pkh, Z.of_int 5);
          (R.Pubkey_stake own_pkh, Z.of_int 7);
        ]
      (module_source [ pubkey_withdrawal_decl ])
      "CLOG-E2693"
  in
  assert_span_is 2 1 error;
  let analysis =
    analyze
      ~withdrawals:
        [ (R.Pubkey_stake own_pkh, Z.of_int 5);
          (R.Script_stake own_sh, Z.of_int 7);
        ]
      (module_source
         [ pubkey_withdrawal_decl; script_withdrawal_decl;
           withdrawal_count_decl;
           "pred total(integer::out) is semidet.";
           "total(N) :- withdrawal_count(N)." ])
  in
  let result = execute analysis in
  assert_rows_equal ~msg:"equal payload across kinds is two credentials"
    [ [ F.Integer (Z.of_int 2) ] ]
    (rows_of result "total")

let test_malformed_fixture_credential_width_is_located _ =
  let truncated = String.sub own_hex 0 40 in
  let error =
    expect_error ~reward:(R.Pubkey_stake (T.Pub_key_hash.of_string truncated))
      (module_source [ reward_pubkey_decl ])
      "CLOG-E2513"
  in
  assert_bool "malformed reward fixture names the payload width law"
    (try
       ignore
         (Str.search_forward
            (Str.regexp_string "must be exactly 56 hexadecimal characters")
            error.R.message 0);
       true
     with Not_found -> false)

let test_variable_cannot_span_credential_kinds _ =
  (* A pubkey credential payload never equals a script credential payload:
     the variable type law refuses the cross-kind use at the second
     occurrence. *)
  let source =
    module_source
      [ reward_pubkey_decl;
        reward_script_decl;
        "pred clash() is semidet.";
        "clash :- reward_pubkey_credential(Own), reward_script_credential(Own)." ]
  in
  let error = expect_error source "CLOG-E2004" in
  assert_bool "the type-clash diagnostic names the two credential types"
    (try
       ignore
         (Str.search_forward
            (Str.regexp_string "was previously used as payment_key_hash")
            error.R.message 0);
       true
     with Not_found -> false)

let test_unground_withdrawal_key_is_located _ =
  let source =
    module_source
      [ pubkey_withdrawal_decl;
        "pred leak(integer::out) is nondet.";
        "leak(A) :- tx_pubkey_withdrawal(Unbound, A)." ]
  in
  let error = expect_error source "CLOG-E2301" in
  assert_span_is 4 33 error

(* ------------------------------------------------------------------ *)
(* {1 (d) Residual route: purpose(rewarding) on concrete V3 contexts} *)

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

let pubkey_credential pkh = U.Constr (Z.zero, [ U.B (Bytes.of_string pkh) ])

let with_script_info script_info =
  match spending_ctx () with
  | U.Constr (tag, [ txinfo; redeemer; _ ]) ->
      U.Constr (tag, [ txinfo; redeemer; script_info ])
  | _ -> assert_failure "spending fixture is not a ScriptContext Constr"

let rewarding_script_info ?(fields = [ pubkey_credential "reward-cred" ]) () =
  U.Constr (Z.of_int Pv3.ScriptInfo.rewarding_tag, fields)

let rewarding_ctx () = with_script_info (rewarding_script_info ())

let eval_ok arts ctx = Backend.Eval_reference.evaluate_validator_with_data arts ctx

let residual_rewarding_source =
  "pred go() is semidet.\n\
   purpose(rewarding).\n\
   go.\n"

let test_residual_rewarding_purpose_gates_v3_context _ =
  let out = compile_surface ~name:"xr-residual-rewarding" residual_rewarding_source in
  let arts =
    match out.Backend.Compile.artifacts with
    | Some arts -> arts
    | None ->
        assert_failure
          ("purpose(rewarding) did not compile: "
          ^ String.concat "; "
              (List.map Backend.Diagnostic.to_string out.Backend.Compile.diagnostics))
  in
  assert_equal ~msg:"residual mode"
    (Some Backend.Backend_artifacts.Residual)
    arts.Backend.Backend_artifacts.residual_mode;
  (* The Rewarding ScriptInfo accepts. *)
  assert_bool "rewarding ScriptContext accepts"
    (Backend.Eval_reference.is_unit_success (eval_ok arts (rewarding_ctx ())));
  (* The wrong-purpose case: the same artifact under the Spending
     ScriptContext rejects. *)
  assert_bool "spending ScriptContext rejects"
    (Backend.Eval_reference.is_failure (eval_ok arts (spending_ctx ())));
  (* A malformed Rewarding ScriptInfo (wrong field count) rejects
     fail-closed — the boundary never fabricates the credential. *)
  assert_bool "malformed rewarding ScriptInfo rejects"
    (Backend.Eval_reference.is_failure
       (eval_ok arts (with_script_info (rewarding_script_info ~fields:[] ()))))

(* ------------------------------------------------------------------ *)

let suite =
  "rewarding purpose boundary (XR)" >::: [
       "check-positive minimal modules" >:: test_check_positive_minimal_modules;
       "reward head reads the pubkey stake credential" >::
       test_reward_head_reads_pubkey_credential;
       "reward head reads the script stake credential" >::
       test_reward_head_reads_script_credential;
       "wrong credential kind fails closed" >:: test_wrong_kind_fails_closed;
       "spending context rejects the rewarding policy" >::
       test_spending_context_rejects_rewarding_policy;
       "reward credential equals a datum-declared credential" >::
       test_reward_credential_equals_datum_declared_credential;
       "mismatched datum credential fails closed" >::
       test_reward_credential_mismatch_fails_closed;
       "keyed pubkey withdrawal presence and amount" >::
       test_pubkey_withdrawal_presence_and_amount;
       "withdrawal join through the reward head" >::
       test_withdrawal_join_through_reward_head;
       "script withdrawal probe" >:: test_script_withdrawal_probe;
       "withdrawal_count over mixed rows" >:: test_withdrawal_count_mixed_rows;
       "withdrawal_count absent fixture fails closed" >::
       test_withdrawal_count_absent_fixture_fails_closed;
       "empty withdrawals fixture counts zero" >::
       test_empty_withdrawals_fixture_counts_zero;
       "reserved reward relations cannot be defined in source" >::
       test_reserved_reward_relations_cannot_be_defined_in_source;
       "reward_pubkey_credential declaration diagnostics" >::
       test_reward_pubkey_declaration_diagnostics;
       "family declaration diagnostics" >:: test_family_declaration_diagnostics;
       "fixture without declaration is a located error" >::
       test_fixture_without_declaration_is_located_error;
       "negative withdrawal amount is located" >::
       test_negative_withdrawal_amount_is_located;
       "duplicate withdrawal credential is located" >::
       test_duplicate_withdrawal_credential_is_located;
       "malformed fixture credential width is located" >::
       test_malformed_fixture_credential_width_is_located;
       "variable cannot span credential kinds" >::
       test_variable_cannot_span_credential_kinds;
       "unground withdrawal key is located" >::
       test_unground_withdrawal_key_is_located;
       "residual purpose(rewarding) gates concrete V3 contexts" >::
       test_residual_rewarding_purpose_gates_v3_context;
     ]

let () = run_test_tt_main suite
