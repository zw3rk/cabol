(* EP-F1 M3 — relation families as library clauses: each family ships
   hand-written cases on concrete V3 contexts. The fixture suite keeps
   comparing the FC01 policy with the older port; these cases pin the
   per-relation verdicts the library clauses define. *)

open OUnit2

module U = Cabol_uplc.Uplc_ast
module Eval = Cabol_backend.Eval_reference
module LL = Cabol_cardalog.Locked_lower
module LS = Cabol_cardalog.Locked_surface
module LC = Cabol_cardalog.Locked_core

(* {1 Context builders} *)

let alice = Bytes.of_string "aaaaaaaaaaaaaaaaaaaaaaaaaaaa"
let bob = Bytes.of_string "bbbbbbbbbbbbbbbbbbbbbbbbbbbb"

let i n = U.I (Z.of_int n)
let b bytes = U.B bytes
let constr tag fields = U.Constr (Z.of_int tag, fields)
let list items = U.DataList items

let closed_finite t = constr 0 [ constr 1 [ i t ]; constr 1 [] ]
let opened_finite t = constr 0 [ constr 1 [ i t ]; constr 0 [] ]
let neg_inf = constr 0 [ constr 0 []; constr 1 [] ]
let pos_inf = constr 0 [ constr 2 []; constr 1 [] ]

let default_range = constr 0 [ closed_finite 1000; closed_finite 2000000 ]

let pubkey_address pkh = constr 0 [ constr 0 [ b pkh ]; constr 1 [] ]
let script_address hash = constr 0 [ constr 1 [ b hash ]; constr 1 [] ]
let no_datum = constr 0 []
let no_ref_script = constr 1 []
let txout ~address ~value ~datum =
  constr 0 [ address; value; datum; no_ref_script ]
let ada_only lovelace =
  U.Map [ (b (Bytes.of_string ""), U.Map [ (b (Bytes.of_string ""), i lovelace) ]) ]

let default_output = txout ~address:(pubkey_address alice) ~value:(ada_only 1000) ~datum:no_datum
let default_input =
  constr 0
    [ constr 0 [ b (Bytes.of_string "in-tx-0123456789abcdef"); i 0 ];
      default_output ]

let txinfo_parts ~signatories ~range ~outputs ~inputs ~mint =
  constr 0
    [ list inputs;
      list [];
      list outputs;
      i 200;
      mint;
      list [];
      U.Map [];
      range;
      list (List.map b signatories);
      U.Map [];
      U.Map [];
      b (Bytes.of_string "synthetic-current-tx");
      U.Map [];
      list [];
      constr 1 [];
      constr 1 [];
    ]

let txinfo_raw signatories =
  txinfo_parts ~signatories ~range:default_range ~outputs:[ default_output ]
    ~inputs:[ default_input ] ~mint:(U.Map [])

let context_raw signatories script_info =
  constr 0 [ txinfo_raw signatories; i 0; script_info ]

let context_full ~signatories ~range ~redeemer ?(outputs = [ default_output ])
    ?(inputs = [ default_input ]) ?(mint = U.Map []) script_info =
  constr 0
    [ txinfo_parts ~signatories ~range ~outputs ~inputs ~mint;
      redeemer;
      script_info ]

let context_range ~signatories ~range script_info =
  context_full ~signatories ~range ~redeemer:(i 0) script_info

let any_purpose = context_raw

(* {1 Compile and evaluate} *)

let compile_source source =
  match LL.compile ~filename:"epf1-m3.clog" source with
  | Ok compiled -> (
      match compiled.LL.outcome.Cabol_backend.Compile.artifacts with
      | Some arts -> arts
      | None -> assert_failure "compile returned no artifacts")
  | Error error ->
      assert_failure
        (Printf.sprintf "expected compilation, got %s: %s" error.LL.code
           error.LL.message)

type verdict = Accept | Reject

let verdict_of_eval = function
  | Eval.Success (Eval.VConst U.Unit) -> Accept
  | Eval.Success _ -> Reject
  | Eval.Failure _ -> Reject
  | Eval.Unsupported _ -> Reject

let string_of_verdict = function Accept -> "accept" | Reject -> "reject"

let skeleton entry =
  Printf.sprintf {|
:- module(epf1_m3_test, [%s]).
:- use_module(cardano_plutus_v3).

:- plutus(v3).
:- export_validator(%s).
|} entry entry

let check_ok source =
  match LS.check_program ~filename:"epf1-m3.clog" source with
  | Ok _ -> ()
  | Error error ->
      assert_failure ("expected check acceptance: " ^ LS.format_error error)

let expect_check_refusal code source =
  match LS.check_program ~filename:"epf1-m3.clog" source with
  | Ok _ -> assert_failure (Printf.sprintf "expected %s refusal, got acceptance" code)
  | Error error -> assert_equal ~msg:"refusal code" code error.LC.code

(* {1 Signers} *)

let signed_search =
  skeleton "run/1"
  ^ {|
:- traversal_bound(tx_signer/2, signatories_of(1)).

run(script_context(TxInfo, _Redeemer, _)) :-
    tx_signer(TxInfo, _Who).
|}

let alice_hex = "61616161616161616161616161616161616161616161616161616161"

let signed_member_literal key_hex =
  skeleton "run/1"
  ^ Printf.sprintf
      {|
run(script_context(TxInfo, _Redeemer, _)) :-
    tx_signer(TxInfo, pkh('%s')).
|}
      key_hex

let test_signers_search_present _ =
  let arts = compile_source signed_search in
  assert_equal ~msg:"signer present" Accept
    (verdict_of_eval
       (Eval.evaluate_validator_with_data arts
          (any_purpose [ alice; bob ] (constr 1 []))))
    ~printer:string_of_verdict

let test_signers_search_absent _ =
  let arts = compile_source signed_search in
  assert_equal ~msg:"no signers" Reject
    (verdict_of_eval
       (Eval.evaluate_validator_with_data arts (any_purpose [] (constr 1 []))))
    ~printer:string_of_verdict

let test_signers_member_first _ =
  let arts = compile_source (signed_member_literal alice_hex) in
  assert_equal ~msg:"alice signs" Accept
    (verdict_of_eval
       (Eval.evaluate_validator_with_data arts
          (any_purpose [ alice; bob ] (constr 1 []))))
    ~printer:string_of_verdict

let bob_hex = "62626262626262626262626262626262626262626262626262626262"

let test_signers_member_second _ =
  (* The walk finds the second signer, not just the first. *)
  let arts = compile_source (signed_member_literal bob_hex) in
  assert_equal ~msg:"bob signs" Accept
    (verdict_of_eval
       (Eval.evaluate_validator_with_data arts
          (any_purpose [ alice; bob ] (constr 1 []))))
    ~printer:string_of_verdict

let test_signers_member_missing _ =
  let arts = compile_source (signed_member_literal alice_hex) in
  assert_equal ~msg:"alice absent" Reject
    (verdict_of_eval
       (Eval.evaluate_validator_with_data arts (any_purpose [ bob ] (constr 1 []))))
    ~printer:string_of_verdict

let test_signers_malformed_first_rejects _ =
  (* A non-bytes element fails the strict decode: the walk rejects
     instead of skipping it. *)
  let arts = compile_source (signed_member_literal alice_hex) in
  let bad_signatories =
    constr 0
      [ list []; list []; list []; i 0; U.Map []; list []; U.Map [];
        constr 0 [ closed_finite 1000; closed_finite 2000000 ];
        list [ i 5; b alice ];
        U.Map []; U.Map []; b (Bytes.of_string "t"); U.Map []; list [];
        constr 1 []; constr 1 [] ]
  in
  let ctx = constr 0 [ bad_signatories; i 0; constr 1 [] ] in
  assert_equal ~msg:"malformed signatories" Reject
    (verdict_of_eval (Eval.evaluate_validator_with_data arts ctx))
    ~printer:string_of_verdict

let test_signers_member_primitive_direct _ =
  (* The member primitive is callable directly: project, then walk. *)
  let source =
    skeleton "run/1"
    ^ {|
run(script_context(TxInfo, _Redeemer, _)) :-
    tx_info_signatories(TxInfo, Sigs),
    signatories_member(Sigs, _Key).
|}
  in
  check_ok source;
  let arts = compile_source source in
  assert_equal ~msg:"direct member walk" Accept
    (verdict_of_eval
       (Eval.evaluate_validator_with_data arts
          (any_purpose [ bob ] (constr 1 []))))
    ~printer:string_of_verdict

let test_signers_member_wrong_collection_type _ =
  (* The collection position pins list(payment_key_hash); a TxInfo there
     is a type error. *)
  let source =
    skeleton "run/1"
    ^ {|
run(script_context(TxInfo, _Redeemer, _)) :-
    signatories_member(TxInfo, _Key).
|}
  in
  expect_check_refusal "CLOG-E3010" source

let test_signers_projector_needs_bound_tx _ =
  let source =
    skeleton "run/1"
    ^ {|
run(script_context(_TxInfo, _Redeemer, _)) :-
    tx_info_signatories(Tx, _Sigs).
|}
  in
  expect_check_refusal "CLOG-E3009" source

(* {1 Validity} *)

let validity_after deadline =
  skeleton "run/1"
  ^ Printf.sprintf
      {|
run(script_context(TxInfo, _Redeemer, _)) :-
    tx_validity_start(TxInfo, From),
    From >= %d.
|}
      deadline

let validity_before deadline =
  skeleton "run/1"
  ^ Printf.sprintf
      {|
run(script_context(TxInfo, _Redeemer, _)) :-
    tx_validity_end(TxInfo, To),
    To <= %d.
|}
      deadline

let strict_after fence =
  skeleton "run/1"
  ^ Printf.sprintf
      {|
run(script_context(_TxInfo, _Redeemer, _)) :-
    tx_validity_strict_after(%d).
|}
      fence

let range_case label arts range expected =
  assert_equal ~msg:label expected
    (verdict_of_eval
       (Eval.evaluate_validator_with_data arts
          (context_range ~signatories:[ alice ] ~range (constr 1 []))))
    ~printer:string_of_verdict

let test_validity_closed_lower _ =
  let arts = compile_source (validity_after 1000) in
  range_case "at deadline" arts (constr 0 [ closed_finite 1000; closed_finite 2000000 ]) Accept;
  range_case "too early" arts (constr 0 [ closed_finite 500; closed_finite 2000000 ]) Reject

let test_validity_open_lower_adds_one _ =
  (* An open lower bound excludes its instant: the endpoint is +1. *)
  let arts = compile_source (validity_after 1000) in
  range_case "open 999 reads 1000" arts
    (constr 0 [ opened_finite 999; closed_finite 2000000 ]) Accept;
  range_case "open 1000 reads 1001" arts
    (constr 0 [ opened_finite 1000; closed_finite 2000000 ]) Accept;
  let arts = compile_source (validity_after 1001) in
  range_case "open 999 below 1001" arts
    (constr 0 [ opened_finite 999; closed_finite 2000000 ]) Reject

let test_validity_upper _ =
  let arts = compile_source (validity_before 2000000) in
  range_case "through upper" arts
    (constr 0 [ closed_finite 1000; closed_finite 2000000 ]) Accept;
  let arts = compile_source (validity_before 1500) in
  range_case "past upper" arts
    (constr 0 [ closed_finite 1000; closed_finite 2000000 ]) Reject

let test_validity_open_upper_subtracts_one _ =
  let arts = compile_source (validity_before 2000) in
  range_case "open 2001 reads 2000" arts
    (constr 0 [ closed_finite 1000; opened_finite 2001 ]) Accept;
  range_case "open 2000 reads 1999" arts
    (constr 0 [ closed_finite 1000; opened_finite 2000 ]) Accept;
  let arts = compile_source (validity_before 1999) in
  range_case "open 2001 above 1999" arts
    (constr 0 [ closed_finite 1000; opened_finite 2001 ]) Reject

let test_validity_infinite_bounds_have_no_row _ =
  let arts = compile_source (validity_after 0) in
  range_case "infinite lower" arts
    (constr 0 [ neg_inf; closed_finite 2000000 ]) Reject;
  let arts = compile_source (validity_before 999999999) in
  range_case "infinite upper" arts
    (constr 0 [ closed_finite 1000; pos_inf ]) Reject

let test_validity_malformed_range_rejects _ =
  let arts = compile_source (validity_after 0) in
  range_case "bad tag" arts (constr 99 []) Reject;
  range_case "non-constr" arts (i 5) Reject

let test_strict_after _ =
  let arts = compile_source (strict_after 999) in
  range_case "999 before 1000" arts default_range Accept;
  let arts = compile_source (strict_after 1000) in
  range_case "1000 not before 1000" arts default_range Reject;
  range_case "1000 before open-1000 (1001)" arts
    (constr 0 [ opened_finite 1000; closed_finite 2000000 ]) Accept;
  range_case "infinite lower" arts (constr 0 [ neg_inf; closed_finite 2000000 ]) Reject

let test_arithmetic_direct _ =
  let source =
    skeleton "run/1"
    ^ {|
run(script_context(_TxInfo, _Redeemer, _)) :-
    int_add(40, 2, Sum),
    int_sub(Sum, 1, Diff),
    Diff >= 41.
|}
  in
  check_ok source;
  let arts = compile_source source in
  assert_equal ~msg:"40+2-1 >= 41" Accept
    (verdict_of_eval
       (Eval.evaluate_validator_with_data arts (any_purpose [] (constr 1 []))))
    ~printer:string_of_verdict

let test_arithmetic_needs_bound_operands _ =
  let source =
    skeleton "run/1"
    ^ {|
run(script_context(_TxInfo, _Redeemer, _)) :-
    int_add(A, 1, _C).
|}
  in
  expect_check_refusal "CLOG-E3009" source

(* {1 Redeemer} *)

let redeemer_at_least tag =
  skeleton "run/1"
  ^ Printf.sprintf
      {|
run(script_context(_TxInfo, _Redeemer, _)) :-
    tx_redeemer_constr(Tag),
    Tag >= %d.
|}
      tag

let redeemer_is tag =
  skeleton "run/1"
  ^ Printf.sprintf
      {|
run(script_context(_TxInfo, _Redeemer, _)) :-
    tx_redeemer_constr(%d).
|}
      tag

let test_redeemer_tag_read _ =
  let arts = compile_source (redeemer_at_least 2) in
  let run redeemer =
    verdict_of_eval
      (Eval.evaluate_validator_with_data arts
         (context_full ~signatories:[] ~range:default_range ~redeemer
            (constr 1 [])))
  in
  assert_equal ~msg:"tag 3" Accept (run (constr 3 [ i 7 ])) ~printer:string_of_verdict;
  assert_equal ~msg:"tag 0" Reject (run (constr 0 [ b alice ])) ~printer:string_of_verdict;
  assert_equal ~msg:"non-constr" Reject (run (i 5)) ~printer:string_of_verdict

let test_redeemer_tag_bound _ =
  let arts = compile_source (redeemer_is 3) in
  let run redeemer =
    verdict_of_eval
      (Eval.evaluate_validator_with_data arts
         (context_full ~signatories:[] ~range:default_range ~redeemer
            (constr 1 [])))
  in
  assert_equal ~msg:"tag 3 matches" Accept (run (constr 3 [])) ~printer:string_of_verdict;
  assert_equal ~msg:"tag 0 differs" Reject (run (constr 0 [])) ~printer:string_of_verdict

let test_redeemer_tag_needs_bound_data _ =
  let source =
    skeleton "run/1"
    ^ {|
run(script_context(_TxInfo, _Redeemer, _)) :-
    redeemer_constr_tag(R, _Tag).
|}
  in
  expect_check_refusal "CLOG-E3009" source

(* {1 Minting} *)

let policy_a = Bytes.of_string "aaaaaaaaaaaaaaaaaaaaaaaaaaaa"
let policy_a_hex = "61616161616161616161616161616161616161616161616161616161"

let minting_module policy_hex =
  {|
:- module(epf1_m3_test, [mint/1]).
:- use_module(cardano_plutus_v3).

:- plutus(v3).
:- export_validator(mint/1).
|}
  ^ Printf.sprintf
      {|
mint(script_context(_TxInfo, _Redeemer, minting_script(_Policy))) :-
    mint_policy_id("%s").
|}
      policy_hex

let test_minting_policy_match _ =
  let arts = compile_source (minting_module policy_a_hex) in
  let run script_info =
    verdict_of_eval
      (Eval.evaluate_validator_with_data arts
         (context_full ~signatories:[] ~range:default_range ~redeemer:(i 0)
            script_info))
  in
  assert_equal ~msg:"policy matches" Accept
    (run (constr 0 [ b policy_a ])) ~printer:string_of_verdict;
  assert_equal ~msg:"policy differs" Reject
    (run (constr 0 [ b bob ])) ~printer:string_of_verdict;
  assert_equal ~msg:"spending purpose" Reject
    (run
       (constr 1
          [ constr 0 [ b (Bytes.of_string "t"); i 0 ];
            constr 0 [ constr 0 [ b alice; i 0 ] ] ]))
    ~printer:string_of_verdict;
  assert_equal ~msg:"malformed info" Reject (run (constr 0 []))
    ~printer:string_of_verdict

let test_minting_policy_bound_from_head _ =
  (* The head-bound policy and the relation read agree by construction;
     a spending context still rejects at the head. *)
  let source =
    {|
:- module(epf1_m3_test, [mint/1]).
:- use_module(cardano_plutus_v3).

:- plutus(v3).
:- export_validator(mint/1).

mint(script_context(_TxInfo, _Redeemer, minting_script(Policy))) :-
    mint_policy_id(Policy).
|}
  in
  check_ok source;
  let arts = compile_source source in
  assert_equal ~msg:"minting accepts" Accept
    (verdict_of_eval
       (Eval.evaluate_validator_with_data arts
          (context_full ~signatories:[] ~range:default_range ~redeemer:(i 0)
             (constr 0 [ b policy_a ]))))
    ~printer:string_of_verdict

let test_minting_needs_bound_context _ =
  let source =
    skeleton "run/1"
    ^ {|
run(script_context(_TxInfo, _Redeemer, _)) :-
    minting_policy(Ctx, _Policy).
|}
  in
  expect_check_refusal "CLOG-E3009" source

(* {1 Outputs and values} *)

let cs_a = Bytes.of_string "cccccccccccccccccccccccccccc"
let cs_a_hex = "63636363636363636363636363636363636363636363636363636363"
let tn_x = Bytes.of_string "FairCoin"
let tn_x_hex = "46616972436f696e"
let script_h = Bytes.of_string "ssssssssssssssssssssssssssss"
let script_h_hex = "73737373737373737373737373737373737373737373737373737373"

let rich_alice =
  txout
    ~address:(pubkey_address alice)
    ~value:
      (U.Map
         [ (b (Bytes.of_string ""), U.Map [ (b (Bytes.of_string ""), i 1000) ]);
           (b cs_a, U.Map [ (b tn_x, i 5) ]);
         ])
    ~datum:no_datum

let token_only_bob =
  txout
    ~address:(pubkey_address bob)
    ~value:(U.Map [ (b cs_a, U.Map [ (b tn_x, i 7) ]) ])
    ~datum:no_datum

let at_script_output =
  txout ~address:(script_address script_h) ~value:(ada_only 500) ~datum:no_datum

let value_world =
  context_full ~signatories:[] ~range:default_range ~redeemer:(i 0)
    ~outputs:[ rich_alice; token_only_bob; at_script_output ]
    ~inputs:
      [ constr 0
          [ constr 0 [ b (Bytes.of_string "in-tx-0123456789abcdef"); i 0 ];
            rich_alice ];
      ]
    ~mint:(U.Map [ (b cs_a, U.Map [ (b tn_x, i 42); (b (Bytes.of_string "Burn"), i (-2)) ]) ])
    (constr 1 [])

let value_source body = skeleton "run/1" ^ Printf.sprintf "\nrun(script_context(_TxInfo, _Redeemer, _)) :-\n    %s.\n" body
let run_value body = verdict_of_eval (Eval.evaluate_validator_with_data (compile_source (value_source body)) value_world)
let value_case label body expected =
  assert_equal ~msg:label expected (run_value body) ~printer:string_of_verdict

let test_output_value_rows _ =
  value_case "alice token row"
    (Printf.sprintf "tx_output_value(pkh('%s'), \"%s\", \"%s\", 5)" alice_hex cs_a_hex tn_x_hex)
    Accept;
  value_case "wrong qty"
    (Printf.sprintf "tx_output_value(pkh('%s'), \"%s\", \"%s\", 6)" alice_hex cs_a_hex tn_x_hex)
    Reject;
  value_case "wrong party"
    (Printf.sprintf "tx_output_value(pkh('%s'), \"%s\", \"%s\", 5)" bob_hex cs_a_hex tn_x_hex)
    Reject;
  value_case "alice ada row"
    (Printf.sprintf
       "tx_output_value(pkh('%s'), Cs, \"\", 1000), empty_currency_symbol(Cs)" alice_hex)
    Accept;
  value_case "bob has no ada row"
    (Printf.sprintf
       "tx_output_value(pkh('%s'), Cs, \"\", Amt), empty_currency_symbol(Cs)" bob_hex)
    Reject

let test_output_value_script_invisible _ =
  (* The only unbound-search success comes from pubkey outputs; with
     only script outputs the search fails. *)
  let script_only =
    context_full ~signatories:[] ~range:default_range ~redeemer:(i 0)
      ~outputs:[ at_script_output ] ~inputs:[] (constr 1 [])
  in
  let source = value_source "tx_output_value(_, _, _, _)" in
  assert_equal ~msg:"no pubkey rows" Reject
    (verdict_of_eval
       (Eval.evaluate_validator_with_data (compile_source source) script_only))
    ~printer:string_of_verdict

let test_output_lovelace_view _ =
  value_case "alice 1000 lovelace"
    (Printf.sprintf "tx_output(pkh('%s'), 1000)" alice_hex)
    Accept;
  value_case "alice 999 lovelace"
    (Printf.sprintf "tx_output(pkh('%s'), 999)" alice_hex)
    Reject;
  value_case "bob token-only has no lovelace row"
    (Printf.sprintf "tx_output(pkh('%s'), Amt)" bob_hex)
    Reject;
  value_case "lovelace alias agrees"
    (Printf.sprintf "tx_output_lovelace(pkh('%s'), 1000)" alice_hex)
    Accept

let test_input_value_rows _ =
  (* The one input resolves to rich_alice. *)
  value_case "input token row"
    (Printf.sprintf "tx_input_value(pkh('%s'), \"%s\", \"%s\", 5)" alice_hex cs_a_hex tn_x_hex)
    Accept;
  value_case "input ada row"
    (Printf.sprintf
       "tx_input_value(pkh('%s'), Cs, \"\", Qty), empty_currency_symbol(Cs), Qty >= 1000"
       alice_hex)
    Accept;
  value_case "no input from bob"
    (Printf.sprintf "tx_input_value(pkh('%s'), Cs, Tn, Qty)" bob_hex)
    Reject

let test_mint_rows _ =
  value_case "minted 42"
    (Printf.sprintf "tx_mint(\"%s\", \"%s\", 42)" cs_a_hex tn_x_hex)
    Accept;
  value_case "burnt 2"
    (Printf.sprintf "tx_mint(\"%s\", \"4275726e\", -2)" cs_a_hex)
    Accept;
  value_case "wrong qty"
    (Printf.sprintf "tx_mint(\"%s\", \"%s\", 43)" cs_a_hex tn_x_hex)
    Reject;
  value_case "any row exists"
    "tx_mint(_, _, _)"
    Accept;
  let no_mint =
    context_full ~signatories:[] ~range:default_range ~redeemer:(i 0)
      ~outputs:[ rich_alice ] ~inputs:[] ~mint:(U.Map []) (constr 1 [])
  in
  let source = value_source "tx_mint(_, _, _)" in
  assert_equal ~msg:"empty mint has no rows" Reject
    (verdict_of_eval
       (Eval.evaluate_validator_with_data (compile_source source) no_mint))
    ~printer:string_of_verdict

let test_at_script_rows _ =
  value_case "script ada row"
    (Printf.sprintf "tx_output_value_at_script(\"%s\", Cs, \"\", Amt), empty_currency_symbol(Cs)" script_h_hex)
    Accept;
  value_case "script 500"
    (Printf.sprintf "tx_output_at_script(\"%s\", 500)" script_h_hex)
    Accept;
  value_case "script lovelace alias"
    (Printf.sprintf "tx_output_lovelace_at_script(\"%s\", 500)" script_h_hex)
    Accept;
  value_case "wrong script"
    (Printf.sprintf "tx_output_at_script(\"%s\", Amt)" policy_a_hex)
    Reject;
  value_case "pubkey outputs invisible at script"
    (Printf.sprintf "tx_output_value_at_script(\"%s\", Cs, Tn, Qty)" policy_a_hex)
    Reject;
  value_case "input at script"
    (Printf.sprintf "tx_input_value_at_script(\"%s\", Cs, Tn, Qty)" script_h_hex)
    Reject

(* {1 Sums} *)

let carol_hex = "64646464646464646464646464646464646464646464646464646464"

let sum_world =
  context_full ~signatories:[] ~range:default_range ~redeemer:(i 0)
    ~outputs:
      [ txout
          ~address:(pubkey_address alice)
          ~value:
            (U.Map
               [ (b (Bytes.of_string ""), U.Map [ (b (Bytes.of_string ""), i 1000) ]);
                 (b cs_a, U.Map [ (b tn_x, i 5) ]);
               ])
          ~datum:no_datum;
        txout
          ~address:(pubkey_address alice)
          ~value:
            (U.Map
               [ (b (Bytes.of_string ""), U.Map [ (b (Bytes.of_string ""), i 2000) ]);
                 (b cs_a, U.Map [ (b tn_x, i 7) ]);
               ])
          ~datum:no_datum;
        txout ~address:(pubkey_address bob) ~value:(ada_only 500) ~datum:no_datum ]
    ~inputs:[] (constr 1 [])

let twin_world =
  context_full ~signatories:[] ~range:default_range ~redeemer:(i 0)
    ~outputs:
      [ txout
          ~address:(pubkey_address alice)
          ~value:(U.Map [ (b cs_a, U.Map [ (b tn_x, i 5) ]) ])
          ~datum:no_datum;
        txout
          ~address:(pubkey_address alice)
          ~value:(U.Map [ (b cs_a, U.Map [ (b tn_x, i 5) ]) ])
          ~datum:no_datum ]
    ~inputs:[] (constr 1 [])

let run_on world body =
  verdict_of_eval
    (Eval.evaluate_validator_with_data (compile_source (value_source body)) world)

let sum_case label world body expected =
  assert_equal ~msg:label expected (run_on world body) ~printer:string_of_verdict

let test_sum_output_asset _ =
  sum_case "alice token totals 12" sum_world
    (Printf.sprintf
       "sum_output_asset(pkh('%s'), \"%s\", \"%s\", Total), Total >= 12" alice_hex
       cs_a_hex tn_x_hex)
    Accept;
  sum_case "alice token totals no more" sum_world
    (Printf.sprintf
       "sum_output_asset(pkh('%s'), \"%s\", \"%s\", Total), Total >= 13" alice_hex
       cs_a_hex tn_x_hex)
    Reject;
  (* The Ada symbol has no literal spelling: a witness row binds it. *)
  sum_case "alice ada totals 3000" sum_world
    (Printf.sprintf
       "tx_output_value(pkh('%s'), Cs, \"\", _), empty_currency_symbol(Cs), \
        sum_output_asset(pkh('%s'), Cs, \"\", Total), Total >= 3000"
       alice_hex alice_hex)
    Accept;
  sum_case "alice ada totals no more" sum_world
    (Printf.sprintf
       "tx_output_value(pkh('%s'), Cs, \"\", _), empty_currency_symbol(Cs), \
        sum_output_asset(pkh('%s'), Cs, \"\", Total), Total >= 3001"
       alice_hex alice_hex)
    Reject;
  sum_case "absent rows total zero" sum_world
    (Printf.sprintf
       "sum_output_asset(pkh('%s'), \"%s\", \"%s\", Total), Total >= 0" carol_hex
       cs_a_hex tn_x_hex)
    Accept;
  sum_case "absent rows total no more" sum_world
    (Printf.sprintf
       "sum_output_asset(pkh('%s'), \"%s\", \"%s\", Total), Total >= 1" carol_hex
       cs_a_hex tn_x_hex)
    Reject

let test_sum_set_semantics _ =
  (* Lane 94 r7 ("Every output counts", supersedes the collapse): two
     byte-identical rows contribute twice — the total is 10, not 5. *)
  sum_case "twin rows count twice" twin_world
    (Printf.sprintf
       "sum_output_asset(pkh('%s'), \"%s\", \"%s\", Total), Total >= 5" alice_hex
       cs_a_hex tn_x_hex)
    Accept;
  sum_case "twin rows total exact" twin_world
    (Printf.sprintf
       "sum_output_asset(pkh('%s'), \"%s\", \"%s\", Total), Total >= 10, Total <= 10"
       alice_hex cs_a_hex tn_x_hex)
    Accept;
  sum_case "twin rows total no more" twin_world
    (Printf.sprintf
       "sum_output_asset(pkh('%s'), \"%s\", \"%s\", Total), Total >= 11" alice_hex
       cs_a_hex tn_x_hex)
    Reject

let test_sum_input_asset _ =
  (* value_world's one input resolves to rich_alice: 5 FairCoin. *)
  assert_equal ~msg:"input token total" Accept
    (verdict_of_eval
       (Eval.evaluate_validator_with_data
          (compile_source
             (value_source
                (Printf.sprintf
                   "sum_input_asset(pkh('%s'), \"%s\", \"%s\", Total), Total >= 5"
                   alice_hex cs_a_hex tn_x_hex)))
          value_world))
    ~printer:string_of_verdict;
  assert_equal ~msg:"input token total no more" Reject
    (verdict_of_eval
       (Eval.evaluate_validator_with_data
          (compile_source
             (value_source
                (Printf.sprintf
                   "sum_input_asset(pkh('%s'), \"%s\", \"%s\", Total), Total >= 6"
                   alice_hex cs_a_hex tn_x_hex)))
          value_world))
    ~printer:string_of_verdict

let test_sum_at_script _ =
  (* value_world's script output holds 500 Ada; a witness row binds Cs. *)
  let script_case label bound expected =
    assert_equal ~msg:label expected
      (verdict_of_eval
         (Eval.evaluate_validator_with_data
            (compile_source
               (value_source
                  (Printf.sprintf
                     "tx_output_value_at_script(\"%s\", Cs, \"\", _), \
                      empty_currency_symbol(Cs), \
                      sum_output_asset_at_script(\"%s\", Cs, \"\", Total), \
                      Total >= %d"
                     script_h_hex script_h_hex bound)))
            value_world))
      ~printer:string_of_verdict
  in
  script_case "script total 500" 500 Accept;
  script_case "script total no more" 501 Reject

let test_sum_over_helper _ =
  (* A user sum over a user helper folds through the helper's clauses. *)
  let source =
    skeleton "run/1"
    ^ Printf.sprintf
        {|
:- predicate(out_amt/1).
:- argument(out_amt/1, 1, integer, out).
:- determinism(out_amt/1, nondet).

out_amt(Amt) :-
    tx_output(pkh('%s'), Amt).

run(script_context(_TxInfo, _Redeemer, _)) :-
    sum(out_amt(Amt), Amt, Total),
    Total >= 3000.
|}
        alice_hex
  in
  check_ok source;
  assert_equal ~msg:"helper sum 3000" Accept
    (verdict_of_eval
       (Eval.evaluate_validator_with_data (compile_source source) sum_world))
    ~printer:string_of_verdict

let test_sum_over_sum_refused _ =
  (* A sum over a sum-defined library relation is a nested aggregate. *)
  let source =
    skeleton "run/1"
    ^ Printf.sprintf
        {|
run(script_context(_TxInfo, _Redeemer, _)) :-
    sum(sum_output_asset(pkh('%s'), "%s", "%s", T), T, Grand).
|}
        alice_hex cs_a_hex tn_x_hex
  in
  expect_check_refusal "CLOG-E3021" source

(* {1 Own-script identity} *)

let own_ref = constr 0 [ b (Bytes.of_string "own-tx-0123456789abcdef01234567"); i 1 ]

let own_input =
  constr 0
    [ own_ref;
      txout ~address:(script_address script_h) ~value:(ada_only 500) ~datum:no_datum ]

let spending_world =
  context_full ~signatories:[] ~range:default_range ~redeemer:(i 0)
    ~outputs:[ at_script_output ] ~inputs:[ default_input; own_input ]
    (constr 1 [ own_ref; constr 1 [] ])

let purpose_source head body =
  skeleton "run/1" ^ Printf.sprintf "\nrun(%s) :-\n    %s.\n" head body

let run_head world head body =
  verdict_of_eval
    (Eval.evaluate_validator_with_data
       (compile_source (purpose_source head body))
       world)

(* `own_script_hash` requires a narrowed purpose (M1 contract). *)
let spending_head = "script_context(_TxInfo, _Redeemer, spending_script(_, _))"
let minting_head = "script_context(_TxInfo, _Redeemer, minting_script(_))"
let rewarding_head = "script_context(_TxInfo, _Redeemer, rewarding_script(_))"
let voting_head = "script_context(_TxInfo, _Redeemer, voting_script(_))"

let own_case label world body expected =
  assert_equal ~msg:label expected
    (run_head world spending_head body)
    ~printer:string_of_verdict

let test_own_script_hash_spending _ =
  own_case "own hash reads off own input" spending_world
    (Printf.sprintf "own_script_hash(\"%s\")" script_h_hex)
    Accept;
  own_case "wrong hash rejects" spending_world
    (Printf.sprintf "own_script_hash(\"%s\")" policy_a_hex)
    Reject

let test_own_script_hash_joins_at_script _ =
  (* The credential-equality join: the derived hash selects rows. *)
  own_case "join finds script output" spending_world
    "own_script_hash(H), tx_output_at_script(H, 500)" Accept;
  own_case "join misses wrong amount" spending_world
    "own_script_hash(H), tx_output_at_script(H, 501)" Reject

let test_own_script_hash_pubkey_own_input _ =
  (* The own input resolves to a pubkey output: no script hash row. *)
  let pubkey_own =
    context_full ~signatories:[] ~range:default_range ~redeemer:(i 0)
      ~outputs:[ default_output ] ~inputs:[ default_input ]
      (constr 1
         [ constr 0 [ b (Bytes.of_string "in-tx-0123456789abcdef"); i 0 ];
           constr 1 [] ])
  in
  own_case "pubkey own input fails closed" pubkey_own
    (Printf.sprintf "own_script_hash(\"%s\")" script_h_hex)
    Reject

let test_own_script_hash_minting _ =
  let minting_world =
    context_full ~signatories:[] ~range:default_range ~redeemer:(i 0)
      ~outputs:[] ~inputs:[] (constr 0 [ b policy_a ])
  in
  let minting_case label body expected =
    assert_equal ~msg:label expected
      (run_head minting_world minting_head body)
      ~printer:string_of_verdict
  in
  minting_case "policy is own hash"
    (Printf.sprintf "own_script_hash(\"%s\")" policy_a_hex)
    Accept;
  minting_case "other policy rejects"
    (Printf.sprintf "own_script_hash(\"%s\")" script_h_hex)
    Reject

let test_own_script_hash_rewarding _ =
  let rewarding_world cred =
    context_full ~signatories:[] ~range:default_range ~redeemer:(i 0)
      ~outputs:[] ~inputs:[] (constr 2 [ cred ])
  in
  let rewarding_case label world body expected =
    assert_equal ~msg:label expected
      (run_head world rewarding_head body)
      ~printer:string_of_verdict
  in
  rewarding_case "script credential" (rewarding_world (constr 1 [ b script_h ]))
    (Printf.sprintf "own_script_hash(\"%s\")" script_h_hex)
    Accept;
  rewarding_case "pubkey credential fails closed"
    (rewarding_world (constr 0 [ b alice ]))
    (Printf.sprintf "own_script_hash(\"%s\")" script_h_hex)
    Reject

let test_own_script_hash_other_purposes_closed _ =
  let voting_world =
    context_full ~signatories:[] ~range:default_range ~redeemer:(i 0)
      ~outputs:[] ~inputs:[] (constr 4 [ constr 0 [] ])
  in
  assert_equal ~msg:"voting has no row" Reject
    (run_head voting_world voting_head
       (Printf.sprintf "own_script_hash(\"%s\")" script_h_hex))
    ~printer:string_of_verdict

let test_own_script_hash_open_purpose_refused _ =
  (* The M1 contract: an open head cannot call `own_script_hash`. *)
  expect_check_refusal "CLOG-E3101"
    (value_source (Printf.sprintf "own_script_hash(\"%s\")" script_h_hex))

(* {1 Output datums and the keyed mint view} *)

let dave = Bytes.of_string "eeeeeeeeeeeeeeeeeeeeeeeeeeee"
let dave_hex = "65656565656565656565656565656565656565656565656565656565"

let datum_alice =
  txout ~address:(pubkey_address alice) ~value:(ada_only 1000)
    ~datum:(constr 2 [ constr 5 [ i 42; b (Bytes.of_string "hello") ] ])

let hash_only_dave =
  txout ~address:(pubkey_address dave) ~value:(ada_only 100)
    ~datum:(constr 1 [ b (Bytes.of_string "dddddddddddddddddddddddddddd") ])

let datum_world =
  context_full ~signatories:[] ~range:default_range ~redeemer:(i 0)
    ~outputs:[ datum_alice; token_only_bob; hash_only_dave ]
    ~inputs:[] (constr 1 [])

let datum_case label body expected =
  assert_equal ~msg:label expected (run_on datum_world body)
    ~printer:string_of_verdict

let test_output_datum_enumerates _ =
  datum_case "alice tag 5"
    (Printf.sprintf "tx_output_datum(pkh('%s'), 5)" alice_hex)
    Accept;
  datum_case "alice tag 6"
    (Printf.sprintf "tx_output_datum(pkh('%s'), 6)" alice_hex)
    Reject;
  datum_case "unbound search finds alice" "tx_output_datum(_, 5)" Accept;
  datum_case "bob has no datum"
    (Printf.sprintf "tx_output_datum(pkh('%s'), _)" bob_hex)
    Reject;
  datum_case "datum hash alone has no row"
    (Printf.sprintf "tx_output_datum(pkh('%s'), _)" dave_hex)
    Reject

let test_output_datum_integer _ =
  datum_case "field 0 is 42"
    (Printf.sprintf "tx_output_datum_integer(pkh('%s'), 5, 0, 42)" alice_hex)
    Accept;
  datum_case "field 0 is not 43"
    (Printf.sprintf "tx_output_datum_integer(pkh('%s'), 5, 0, 43)" alice_hex)
    Reject;
  datum_case "bytes field rejects an integer read"
    (Printf.sprintf "tx_output_datum_integer(pkh('%s'), 5, 1, _)" alice_hex)
    Reject;
  datum_case "index past the end rejects"
    (Printf.sprintf "tx_output_datum_integer(pkh('%s'), 5, 2, _)" alice_hex)
    Reject;
  datum_case "negative index rejects"
    (Printf.sprintf "tx_output_datum_integer(pkh('%s'), 5, -1, _)" alice_hex)
    Reject;
  datum_case "wrong tag rejects"
    (Printf.sprintf "tx_output_datum_integer(pkh('%s'), 6, 0, _)" alice_hex)
    Reject;
  datum_case "datumless party rejects"
    (Printf.sprintf "tx_output_datum_integer(pkh('%s'), 5, 0, _)" bob_hex)
    Reject

let test_output_datum_bytes _ =
  datum_case "field 1 is hello"
    (Printf.sprintf "tx_output_datum_bytes(pkh('%s'), 5, 1, \"hello\")" alice_hex)
    Accept;
  datum_case "field 1 is not bye"
    (Printf.sprintf "tx_output_datum_bytes(pkh('%s'), 5, 1, \"bye\")" alice_hex)
    Reject;
  datum_case "integer field rejects a bytes read"
    (Printf.sprintf "tx_output_datum_bytes(pkh('%s'), 5, 0, _)" alice_hex)
    Reject

let test_mint_asset _ =
  value_case "keyed faircoin"
    (Printf.sprintf "tx_mint_asset(\"%s\", \"%s\", 42)" cs_a_hex tn_x_hex)
    Accept;
  value_case "keyed burn"
    (Printf.sprintf "tx_mint_asset(\"%s\", \"4275726e\", -2)" cs_a_hex)
    Accept;
  value_case "token names enumerate"
    (Printf.sprintf "tx_mint_asset(\"%s\", Tn, Qty)" cs_a_hex)
    Accept;
  value_case "absent policy has no rows"
    (Printf.sprintf "tx_mint_asset(\"%s\", Tn, Qty)" policy_a_hex)
    Reject;
  value_case "wrong qty"
    (Printf.sprintf "tx_mint_asset(\"%s\", \"%s\", 43)" cs_a_hex tn_x_hex)
    Reject

let suite =
  "epf1-m3" >::: [
      "signers search present" >:: test_signers_search_present;
      "signers search absent" >:: test_signers_search_absent;
      "signers member first" >:: test_signers_member_first;
      "signers member second" >:: test_signers_member_second;
      "signers member missing" >:: test_signers_member_missing;
      "signers malformed first rejects" >:: test_signers_malformed_first_rejects;
      "signers member primitive direct" >:: test_signers_member_primitive_direct;
      "signers member wrong collection type" >:: test_signers_member_wrong_collection_type;
      "signers projector needs bound tx" >:: test_signers_projector_needs_bound_tx;
      "validity closed lower" >:: test_validity_closed_lower;
      "validity open lower adds one" >:: test_validity_open_lower_adds_one;
      "validity upper" >:: test_validity_upper;
      "validity open upper subtracts one" >:: test_validity_open_upper_subtracts_one;
      "validity infinite bounds have no row" >:: test_validity_infinite_bounds_have_no_row;
      "validity malformed range rejects" >:: test_validity_malformed_range_rejects;
      "strict after" >:: test_strict_after;
      "arithmetic direct" >:: test_arithmetic_direct;
      "arithmetic needs bound operands" >:: test_arithmetic_needs_bound_operands;
      "redeemer tag read" >:: test_redeemer_tag_read;
      "redeemer tag bound" >:: test_redeemer_tag_bound;
      "redeemer tag needs bound data" >:: test_redeemer_tag_needs_bound_data;
      "minting policy match" >:: test_minting_policy_match;
      "minting policy bound from head" >:: test_minting_policy_bound_from_head;
      "minting needs bound context" >:: test_minting_needs_bound_context;
      "output value rows" >:: test_output_value_rows;
      "output value script invisible" >:: test_output_value_script_invisible;
      "output lovelace view" >:: test_output_lovelace_view;
      "input value rows" >:: test_input_value_rows;
      "mint rows" >:: test_mint_rows;
      "at script rows" >:: test_at_script_rows;
      "sum output asset" >:: test_sum_output_asset;
      "sum set semantics" >:: test_sum_set_semantics;
      "sum input asset" >:: test_sum_input_asset;
      "sum at script" >:: test_sum_at_script;
      "sum over helper" >:: test_sum_over_helper;
      "sum over sum refused" >:: test_sum_over_sum_refused;
      "own hash spending" >:: test_own_script_hash_spending;
      "own hash joins at script" >:: test_own_script_hash_joins_at_script;
      "own hash pubkey own input" >:: test_own_script_hash_pubkey_own_input;
      "own hash minting" >:: test_own_script_hash_minting;
      "own hash rewarding" >:: test_own_script_hash_rewarding;
      "own hash other purposes closed" >:: test_own_script_hash_other_purposes_closed;
      "own hash open purpose refused" >:: test_own_script_hash_open_purpose_refused;
      "output datum enumerates" >:: test_output_datum_enumerates;
      "output datum integer" >:: test_output_datum_integer;
      "output datum bytes" >:: test_output_datum_bytes;
      "mint asset" >:: test_mint_asset;
    ]

let () = run_test_tt_main suite
