(* EP-F1 M1 — the checker reads the declarations: purpose forms, declared
   datum modules, and sibling resolution, end to end through [check_program].

   Each purpose form ships an accept and a reject case; each declared-datum
   behaviour ships an accept and a reject case. *)

open OUnit2

module LS = Cabol_cardalog.Locked_surface
module LC = Cabol_cardalog.Locked_core
module S = Cabol_cardalog.Syntax

let check_ok ?(filename = "epf1-schema.clog") source =
  match LS.check_program ~filename source with
  | Ok summary -> summary
  | Error error ->
      assert_failure (Printf.sprintf "expected acceptance, got %s" (LS.format_error error))

let expect_refusal ?(filename = "epf1-schema.clog") code line column source =
  match LS.check_program ~filename source with
  | Ok _summary ->
      assert_failure (Printf.sprintf "expected %s refusal, got acceptance" code)
  | Error error ->
      assert_equal ~msg:"refusal code" code error.LC.code;
      assert_equal ~msg:"refusal line" line error.LC.span.S.start_pos.S.line;
      assert_equal ~msg:"refusal column" column error.LC.span.S.start_pos.S.column;
      error

let skeleton entry =
  Printf.sprintf {|
:- module(epf1_schema_test, [%s]).
:- use_module(cardano_plutus_v3).

:- plutus(v3).
:- export_validator(%s).
|} entry entry

(* {1 Purpose forms} *)

let test_purpose_none_checks _ =
  (* `main(_).` checks; the empty body calls no context relation. *)
  let summary = check_ok (skeleton "main/1" ^ "main(_).\n") in
  assert_equal 1 summary.LS.entry_clauses

let test_purpose_none_refuses_context_call _ =
  let source =
    skeleton "main/1"
    ^ {|
main(_) :-
    tx_signer(TxInfo, Who).
|}
  in
  let error = expect_refusal "CLOG-E3101" 9 5 source in
  assert_bool "names the relation"
    (try ignore (Str.search_forward (Str.regexp_string "tx_signer/2") error.LC.message 0); true
     with Not_found -> false)

let test_purpose_any_variable_checks _ =
  let source =
    skeleton "claim/1"
    ^ {|
claim(script_context(TxInfo, _Redeemer, Purpose)) :-
    tx_signer(TxInfo, Who),
    tx_validity_start(TxInfo, From),
    From >= 1000.
|}
  in
  check_ok source |> ignore

let test_purpose_any_underscore_checks _ =
  let source =
    skeleton "claim/1"
    ^ {|
claim(script_context(TxInfo, _Redeemer, _)) :-
    tx_signer(TxInfo, Who).
|}
  in
  check_ok source |> ignore

let test_purpose_any_refuses_own_script_hash _ =
  (* own_script_hash/1 requires a narrowed purpose. *)
  let source =
    skeleton "claim/1"
    ^ {|
claim(script_context(TxInfo, _Redeemer, _ScriptInfo)) :-
    own_script_hash(Own).
|}
  in
  expect_refusal "CLOG-E3101" 9 5 source |> ignore

let purpose_shapes =
  [ ("minting_script", [ "Policy" ]);
    ("spending_script", [ "_TxOutRef"; "nothing" ]);
    ("rewarding_script", [ "Cred" ]);
    ("certifying_script", [ "Ix"; "Cert" ]);
    ("voting_script", [ "Voter" ]);
    ("proposing_script", [ "Ix"; "Proposal" ]) ]

let test_all_six_shapes_check _ =
  List.iter
    (fun (shape, fields) ->
      let source =
        skeleton "run/1"
        ^ Printf.sprintf "run(script_context(_TxInfo, _Redeemer, %s(%s))).\n" shape
            (String.concat ", " fields)
      in
      check_ok ~filename:("epf1-" ^ shape ^ ".clog") source |> ignore)
    purpose_shapes

let test_all_six_shapes_refuse_wrong_arity _ =
  List.iter
    (fun (shape, _fields) ->
      let source =
        skeleton "run/1"
        ^ Printf.sprintf
            "run(script_context(_TxInfo, _Redeemer, %s(_A, _B, _C, _D, _E))).\n" shape
      in
      expect_refusal ~filename:("epf1-" ^ shape ^ "-arity.clog") "CLOG-E3007" 7 40
        source
      |> ignore)
    purpose_shapes

let test_spending_shape_with_tx_reads_checks _ =
  let source =
    skeleton "claim/1"
    ^ {|
claim(script_context(TxInfo, _Redeemer, spending_script(_Ref, nothing))) :-
    tx_signer(TxInfo, Who),
    tx_validity_start(TxInfo, From),
    From >= 1000.
|}
  in
  check_ok source |> ignore

let test_minting_shape_with_policy_head_checks _ =
  let source =
    skeleton "mint/1"
    ^ {|
mint(script_context(_TxInfo, _Redeemer, minting_script(Policy))) :-
    mint_policy_id(Policy).
|}
  in
  check_ok source |> ignore

let test_cross_purpose_spending_with_mint_head_refused _ =
  let source =
    skeleton "claim/1"
    ^ {|
claim(script_context(TxInfo, _Redeemer, spending_script(_Ref, nothing))) :-
    mint_policy_id(Policy).
|}
  in
  let error = expect_refusal "CLOG-E3101" 9 5 source in
  assert_bool "names both purposes"
    (try
       ignore (Str.search_forward (Str.regexp_string "minting_script") error.LC.message 0);
       ignore (Str.search_forward (Str.regexp_string "spending_script") error.LC.message 0);
       true
     with Not_found -> false)

let test_cross_purpose_any_with_mint_head_refused _ =
  let source =
    skeleton "claim/1"
    ^ {|
claim(script_context(TxInfo, _Redeemer, _ScriptInfo)) :-
    mint_policy_id(Policy).
|}
  in
  expect_refusal "CLOG-E3101" 9 5 source |> ignore

let test_named_purpose_allows_own_script_hash _ =
  let source =
    skeleton "claim/1"
    ^ {|
claim(script_context(TxInfo, _Redeemer, spending_script(_Ref, nothing))) :-
    own_script_hash(Own).
|}
  in
  check_ok source |> ignore

let test_undeclared_purpose_constructor_refused _ =
  let source =
    skeleton "run/1"
    ^ {|
run(script_context(_TxInfo, _Redeemer, forging_script(_X))).
|}
  in
  expect_refusal "CLOG-E3007" 8 40 source |> ignore

(* {1 Declared datum modules} *)

let vesting_skeleton entry =
  Printf.sprintf {|
:- module(epf1_datum_test, [%s]).
:- use_module(cardano_plutus_v3).
:- use_module(vesting_datum_v1).

:- plutus(v3).
:- export_validator(%s).
|} entry entry

let test_declared_datum_checks _ =
  (* vesting_datum/2 takes its field types from vesting_datum_v1.clog. *)
  let source =
    vesting_skeleton "claim/1"
    ^ {|
claim(
    script_context(
        TxInfo,
        _Redeemer,
        spending_script(_TxOutRef,
                        just(vesting_datum(Beneficiary, Deadline)))
    )
) :-
    tx_signer(TxInfo, Beneficiary),
    tx_validity_start(TxInfo, From),
    From >= Deadline.
|}
  in
  check_ok source |> ignore

let test_declared_datum_field_conflict_refused _ =
  (* The declaration pins field 1 to payment_key_hash: using it as an
     integer conflicts. *)
  let source =
    vesting_skeleton "claim/1"
    ^ {|
claim(
    script_context(
        TxInfo,
        _Redeemer,
        spending_script(_TxOutRef,
                        just(vesting_datum(Beneficiary, Deadline)))
    )
) :-
    tx_validity_start(TxInfo, From),
    From >= Beneficiary.
|}
  in
  expect_refusal "CLOG-E3010" 18 13 source |> ignore

let test_declared_datum_integer_literal_checks _ =
  let source =
    vesting_skeleton "claim/1"
    ^ {|
claim(
    script_context(
        TxInfo,
        _Redeemer,
        spending_script(_TxOutRef,
                        just(vesting_datum(Beneficiary, 5000)))
    )
) :-
    tx_signer(TxInfo, Beneficiary).
|}
  in
  check_ok source |> ignore

let test_declared_datum_integer_literal_conflict_refused _ =
  let source =
    vesting_skeleton "claim/1"
    ^ {|
claim(
    script_context(
        TxInfo,
        _Redeemer,
        spending_script(_TxOutRef,
                        just(vesting_datum(5000, Deadline)))
    )
) :-
    tx_signer(TxInfo, Beneficiary).
|}
  in
  (* 5000 sits where the declaration has payment_key_hash. *)
  expect_refusal "CLOG-E3010" 14 44 source |> ignore

let test_undeclared_datum_arity_keeps_inference _ =
  (* vesting_datum/3 is not declared: `check` keeps the pre-library
     inference instead of refusing (the CU-041/CU-164 corpus posture). *)
  let source =
    vesting_skeleton "claim/1"
    ^ {|
claim(
    script_context(
        TxInfo,
        _Redeemer,
        spending_script(_TxOutRef,
                        just(vesting_datum(A, B, C)))
    )
) :-
    tx_signer(TxInfo, A),
    tx_validity_start(TxInfo, From),
    From >= B.
|}
  in
  check_ok source |> ignore

let test_missing_datum_module_keeps_check _ =
  (* An import that resolves to no file keeps today's `check` behaviour. *)
  let source =
    skeleton "claim/1"
    ^ ":- use_module(no_such_datum_v9).\n"
    ^ {|
claim(
    script_context(
        TxInfo,
        _Redeemer,
        spending_script(_TxOutRef,
                        just(mystery_datum(Beneficiary, Deadline)))
    )
) :-
    tx_signer(TxInfo, Beneficiary),
    tx_validity_start(TxInfo, From),
    From >= Deadline.
|}
  in
  let summary = check_ok source in
  assert_equal [ "cardano_plutus_v3"; "no_such_datum_v9" ] summary.LS.imports

(* {1 Sibling resolution end to end} *)

let write_temp_file directory name contents =
  let path = Filename.concat directory name in
  let channel = open_out_bin path in
  Fun.protect
    ~finally:(fun () -> close_out_noerr channel)
    (fun () -> output_string channel contents);
  path

let with_temp_dir f =
  let directory = Filename.temp_file "epf1-sibling-" "" in
  Sys.remove directory;
  Unix.mkdir directory 0o700;
  Fun.protect
    ~finally:(fun () ->
      Array.iter
        (fun entry ->
          if entry <> "." && entry <> ".." then
            Sys.remove (Filename.concat directory entry))
        (Sys.readdir directory);
      Unix.rmdir directory)
    (fun () -> f directory)

let test_sibling_datum_module_end_to_end _ =
  with_temp_dir (fun directory ->
      ignore
        (write_temp_file directory "escrow_datum_v1.clog"
           ":- constructor(escrow_datum, 0, escrow_datum(payment_key_hash, integer)).\n");
      let importing = Filename.concat directory "validator.clog" in
      let source =
        skeleton "claim/1"
        ^ ":- use_module(escrow_datum_v1).\n"
        ^ {|
claim(
    script_context(
        TxInfo,
        _Redeemer,
        spending_script(_TxOutRef,
                        just(escrow_datum(Owner, Release)))
    )
) :-
    tx_signer(TxInfo, Owner),
    tx_validity_start(TxInfo, From),
    From >= Release.
|}
      in
      check_ok ~filename:importing source |> ignore)

let test_sibling_datum_conflict_refused _ =
  with_temp_dir (fun directory ->
      ignore
        (write_temp_file directory "escrow_datum_v1.clog"
           ":- constructor(escrow_datum, 0, escrow_datum(payment_key_hash, integer)).\n");
      let importing = Filename.concat directory "validator.clog" in
      let source =
        skeleton "claim/1"
        ^ ":- use_module(escrow_datum_v1).\n"
        ^ {|
claim(
    script_context(
        TxInfo,
        _Redeemer,
        spending_script(_TxOutRef,
                        just(escrow_datum(Owner, Release)))
    )
) :-
    tx_signer(TxInfo, Release),
    tx_validity_start(TxInfo, From),
    From >= Owner.
|}
      in
      (* Field 1 is payment_key_hash but used as an integer; field 2 is
         integer but used as a key. The first conflict in goal order is
         the tx_signer use of Release. *)
      expect_refusal ~filename:importing "CLOG-E3010" 17 23 source |> ignore)

let test_broken_sibling_is_a_located_check_error _ =
  with_temp_dir (fun directory ->
      ignore (write_temp_file directory "broken_datum_v1.clog" ":- constructor(.\n");
      let importing = Filename.concat directory "validator.clog" in
      let source =
        skeleton "claim/1"
        ^ ":- use_module(broken_datum_v1).\n"
        ^ "claim(script_context(_TxInfo, _Redeemer, _ScriptInfo)).\n"
      in
      match LS.check_program ~filename:importing source with
      | Ok _ -> assert_failure "broken sibling must refuse"
      | Error error ->
          assert_equal ~msg:"schema refusal code" "CLOG-E3100" error.LC.code;
          assert_equal ~msg:"schema refusal kind" `Checked error.LC.kind)

(* {1 Imported relations from the library} *)

let test_imported_relation_redeclaration_refused _ =
  let source =
    skeleton "claim/1"
    ^ {|
:- predicate(tx_signer/2).
:- argument(tx_signer/2, 1, tx_info, in).
:- argument(tx_signer/2, 2, payment_key_hash, out).
:- determinism(tx_signer/2, nondet).

claim(script_context(_TxInfo, _Redeemer, _ScriptInfo)).
|}
  in
  expect_refusal "CLOG-E3006" 8 14 source |> ignore

let test_mint_policy_id_redeclaration_refused _ =
  let source =
    skeleton "claim/1"
    ^ {|
:- predicate(mint_policy_id/1).
:- argument(mint_policy_id/1, 1, currency_symbol, out).
:- determinism(mint_policy_id/1, semidet).

claim(script_context(_TxInfo, _Redeemer, _ScriptInfo)).
|}
  in
  expect_refusal "CLOG-E3006" 8 14 source |> ignore

let test_schema_constructor_declaration_refused _ =
  let source =
    skeleton "claim/1"
    ^ {|
:- predicate(minting_script/1).
:- argument(minting_script/1, 1, currency_symbol, in).
:- determinism(minting_script/1, semidet).

claim(script_context(_TxInfo, _Redeemer, _ScriptInfo)).
|}
  in
  expect_refusal "CLOG-E3006" 8 14 source |> ignore

let suite =
  "epf1-schema-check" >::: [
      "purpose none checks" >:: test_purpose_none_checks;
      "purpose none refuses context call" >:: test_purpose_none_refuses_context_call;
      "purpose any variable checks" >:: test_purpose_any_variable_checks;
      "purpose any underscore checks" >:: test_purpose_any_underscore_checks;
      "purpose any refuses own_script_hash" >:: test_purpose_any_refuses_own_script_hash;
      "all six shapes check" >:: test_all_six_shapes_check;
      "all six shapes refuse wrong arity" >:: test_all_six_shapes_refuse_wrong_arity;
      "spending with tx reads checks" >:: test_spending_shape_with_tx_reads_checks;
      "minting with policy head checks" >:: test_minting_shape_with_policy_head_checks;
      "cross purpose spending/mint refused" >:: test_cross_purpose_spending_with_mint_head_refused;
      "cross purpose any/mint refused" >:: test_cross_purpose_any_with_mint_head_refused;
      "named purpose allows own_script_hash" >:: test_named_purpose_allows_own_script_hash;
      "undeclared purpose constructor refused" >:: test_undeclared_purpose_constructor_refused;
      "declared datum checks" >:: test_declared_datum_checks;
      "declared datum field conflict refused" >:: test_declared_datum_field_conflict_refused;
      "declared datum integer literal checks" >:: test_declared_datum_integer_literal_checks;
      "declared datum integer conflict refused"
      >:: test_declared_datum_integer_literal_conflict_refused;
      "undeclared datum arity keeps inference" >:: test_undeclared_datum_arity_keeps_inference;
      "missing datum module keeps check" >:: test_missing_datum_module_keeps_check;
      "sibling datum module end to end" >:: test_sibling_datum_module_end_to_end;
      "sibling datum conflict refused" >:: test_sibling_datum_conflict_refused;
      "broken sibling is a located check error" >:: test_broken_sibling_is_a_located_check_error;
      "imported relation redeclaration refused" >:: test_imported_relation_redeclaration_refused;
      "mint_policy_id redeclaration refused" >:: test_mint_policy_id_redeclaration_refused;
      "schema constructor declaration refused" >:: test_schema_constructor_declaration_refused;
    ]

let () = run_test_tt_main suite
