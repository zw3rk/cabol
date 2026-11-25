(* EP-F1 M4 — completeness: `count/2` folds, ground negation, and the
   library-hash fingerprint. Count folds count each DISTINCT solution
   tuple once (set semantics, lane 94 B1: the typed route's
   multiplicity=Set verdict); absent rows count zero. *)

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

let default_range = constr 0 [ closed_finite 1000; closed_finite 2000000 ]

let pubkey_address pkh = constr 0 [ constr 0 [ b pkh ]; constr 1 [] ]
let no_datum = constr 0 []
let no_ref_script = constr 1 []
let txout ~address ~value ~datum =
  constr 0 [ address; value; datum; no_ref_script ]
let ada_only lovelace =
  U.Map [ (b (Bytes.of_string ""), U.Map [ (b (Bytes.of_string ""), i lovelace) ]) ]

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

let context_full ~signatories ~range ~redeemer ?(outputs = []) ?(inputs = [])
    ?(mint = U.Map []) script_info =
  constr 0
    [ txinfo_parts ~signatories ~range ~outputs ~inputs ~mint;
      redeemer;
      script_info ]

(* {1 Compile and evaluate} *)

let compile_source source =
  match LL.compile ~filename:"epf1-m4.clog" source with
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
:- module(epf1_m4_test, [%s]).
:- use_module(cardano_plutus_v3).

:- plutus(v3).
:- export_validator(%s).
|} entry entry

let check_ok source =
  match LS.check_program ~filename:"epf1-m4.clog" source with
  | Ok _ -> ()
  | Error error ->
      assert_failure ("expected check acceptance: " ^ LS.format_error error)

let expect_check_refusal code source =
  match LS.check_program ~filename:"epf1-m4.clog" source with
  | Ok _ -> assert_failure (Printf.sprintf "expected %s refusal, got acceptance" code)
  | Error error -> assert_equal ~msg:"refusal code" code error.LC.code

let value_source body =
  skeleton "run/1" ^ Printf.sprintf "\nrun(script_context(_TxInfo, _Redeemer, _)) :-\n    %s.\n" body

let run_on world body =
  verdict_of_eval
    (Eval.evaluate_validator_with_data (compile_source (value_source body)) world)

(* {1 Count} *)

let count_world =
  context_full ~signatories:[ alice; bob ] ~range:default_range ~redeemer:(i 0)
    ~outputs:
      [ txout ~address:(pubkey_address alice) ~value:(ada_only 1000) ~datum:no_datum;
        txout ~address:(pubkey_address alice) ~value:(ada_only 2000) ~datum:no_datum;
        txout ~address:(pubkey_address bob) ~value:(ada_only 500) ~datum:no_datum ]
    ~inputs:[] (constr 1 [])

let twin_world =
  context_full ~signatories:[] ~range:default_range ~redeemer:(i 0)
    ~outputs:
      [ txout ~address:(pubkey_address alice) ~value:(ada_only 1000) ~datum:no_datum;
        txout ~address:(pubkey_address alice) ~value:(ada_only 1000) ~datum:no_datum ]
    ~inputs:[] (constr 1 [])

let empty_world =
  context_full ~signatories:[] ~range:default_range ~redeemer:(i 0)
    ~outputs:[] ~inputs:[] (constr 1 [])

let count_case label world body expected =
  assert_equal ~msg:label expected (run_on world body) ~printer:string_of_verdict

let has_signer_module body =
  skeleton "run/1"
  ^ {|
:- predicate(has_signer/1).
:- argument(has_signer/1, 1, tx_info, in).
:- determinism(has_signer/1, semidet).

has_signer(TxInfo) :-
    tx_signer(TxInfo, _Who).
|}
  ^ Printf.sprintf "\nrun(script_context(TxInfo, _Redeemer, _)) :-\n    %s.\n" body

let test_count_signers _ =
  (* Lane 94 r3 F3: a derived relation keys by its head tuple alone.
     has_signer/1 projects only the entry-bound TxInfo, so every
     derivation shares one head tuple and the Set count is 1 however
     many signers the transaction carries (like flag(1)). This
     supersedes the bag-meaning pin (two signers counted 2): the
     per-signer idiom is count(tx_signer(Tx, _), N) or
     count(owner_signed(TxInfo, _), N), whose heads vary. *)
  let run body =
    verdict_of_eval
      (Eval.evaluate_validator_with_data
         (compile_source (has_signer_module body))
         count_world)
  in
  assert_equal ~msg:"constant head counts once" Accept
    (run "count(has_signer(TxInfo), N), N >= 1")
    ~printer:string_of_verdict;
  assert_equal ~msg:"no second head tuple" Reject
    (run "count(has_signer(TxInfo), N), N >= 2")
    ~printer:string_of_verdict

let test_count_outputs _ =
  count_case "three outputs" count_world
    "count(tx_output(Pkh, Amt), N), N >= 3" Accept;
  count_case "no fourth output" count_world
    "count(tx_output(Pkh, Amt), N), N >= 4" Reject

let test_count_set_semantics _ =
  (* Lane 94 r7 (USER DECISION 2026-11-14 "Every output counts", supersedes
     the B1 collapse): each ledger walk row is its own derivation, so two
     byte-identical outputs count two. Derived relations still dedup by
     head tuple (see has_signer above). *)
  count_case "twin rows count two" twin_world
    "count(tx_output(Pkh, Amt), N), N >= 2" Accept;
  count_case "twin rows count no more" twin_world
    "count(tx_output(Pkh, Amt), N), N >= 3" Reject

let test_count_absent_zero _ =
  count_case "absent rows count zero" empty_world
    "count(tx_output(Pkh, Amt), N), N >= 0" Accept;
  count_case "absent rows count no more" empty_world
    "count(tx_output(Pkh, Amt), N), N >= 1" Reject;
  let run body =
    verdict_of_eval
      (Eval.evaluate_validator_with_data
         (compile_source (has_signer_module body))
         empty_world)
  in
  assert_equal ~msg:"no signers count zero" Accept
    (run "count(has_signer(TxInfo), N), N >= 0")
    ~printer:string_of_verdict

let alice_hex = "61616161616161616161616161616161616161616161616161616161"
let cs_a_hex = "63636363636363636363636363636363636363636363636363636363"
let tn_x_hex = "46616972436f696e"

let test_count_over_sum_refused _ =
  (* A count over a sum-defined library relation is a nested aggregate. *)
  let source =
    skeleton "run/1"
    ^ Printf.sprintf
        {|
run(script_context(_TxInfo, _Redeemer, _)) :-
    count(sum_output_asset(pkh('%s'), "%s", "%s", T), N).
|}
        alice_hex cs_a_hex tn_x_hex
  in
  expect_check_refusal "CLOG-E3021" source

let test_sum_over_count_refused _ =
  (* A sum over a count-defined helper is a nested aggregate. *)
  let source =
    skeleton "run/1"
    ^ {|
:- predicate(n_outputs/1).
:- argument(n_outputs/1, 1, integer, out).
:- determinism(n_outputs/1, det).

n_outputs(N) :-
    count(tx_output(Pkh, Amt), N).

run(script_context(_TxInfo, _Redeemer, _)) :-
    sum(n_outputs(N), N, Total).
|}
  in
  expect_check_refusal "CLOG-E3021" source

(* {1 Ground negation} *)

let carol_hex = "64646464646464646464646464646464646464646464646464646464"

let unsigned_world =
  context_full ~signatories:[ alice ] ~range:default_range ~redeemer:(i 0)
    ~outputs:
      [ txout ~address:(pubkey_address alice) ~value:(ada_only 1000) ~datum:no_datum;
        txout ~address:(pubkey_address bob) ~value:(ada_only 500) ~datum:no_datum ]
    ~inputs:[] (constr 1 [])

let tx_source body =
  skeleton "run/1"
  ^ Printf.sprintf "\nrun(script_context(TxInfo, _Redeemer, _)) :-\n    %s.\n" body

let run_tx world body =
  verdict_of_eval
    (Eval.evaluate_validator_with_data (compile_source (tx_source body)) world)

let not_case label world body expected =
  assert_equal ~msg:label expected (run_tx world body) ~printer:string_of_verdict

let test_not_absent_signer _ =
  not_case "carol absent" count_world
    (Printf.sprintf "not(tx_signer(TxInfo, pkh('%s')))" carol_hex)
    Accept;
  not_case "alice present" count_world
    (Printf.sprintf "not(tx_signer(TxInfo, pkh('%s')))" alice_hex)
    Reject

let test_not_anonymous _ =
  (* `_` binds nothing: absence over the whole column. *)
  not_case "empty world unsigned" empty_world "not(tx_signer(TxInfo, _))" Accept;
  not_case "signed world" count_world "not(tx_signer(TxInfo, _))" Reject

let test_not_over_helper _ =
  let source body =
    skeleton "run/1"
    ^ Printf.sprintf
        {|
:- predicate(has_alice/1).
:- argument(has_alice/1, 1, tx_info, in).
:- determinism(has_alice/1, semidet).

has_alice(Tx) :-
    tx_signer(Tx, pkh('%s')).

run(script_context(TxInfo, _Redeemer, _)) :-
    %s.
|}
        alice_hex body
  in
  let run world body =
    verdict_of_eval
      (Eval.evaluate_validator_with_data (compile_source (source body)) world)
  in
  assert_equal ~msg:"alice signs" Reject
    (run count_world "not(has_alice(TxInfo))")
    ~printer:string_of_verdict;
  assert_equal ~msg:"alice absent" Accept
    (run empty_world "not(has_alice(TxInfo))")
    ~printer:string_of_verdict

let test_not_inside_fold _ =
  (* Negation inside a counted helper: outputs whose party does not sign. *)
  let source =
    skeleton "run/1"
    ^ {|
:- predicate(unsigned_output/2).
:- argument(unsigned_output/2, 1, tx_info, in).
:- argument(unsigned_output/2, 2, integer, out).
:- determinism(unsigned_output/2, nondet).

unsigned_output(Tx, Amt) :-
    tx_output(Pkh, Amt),
    not(tx_signer(Tx, Pkh)).

run(script_context(TxInfo, _Redeemer, _)) :-
    count(unsigned_output(TxInfo, Amt), N),
    N >= 1.
|}
  in
  check_ok source;
  assert_equal ~msg:"bob unsigned" Accept
    (verdict_of_eval
       (Eval.evaluate_validator_with_data (compile_source source) unsigned_world))
    ~printer:string_of_verdict;
  assert_equal ~msg:"all sign" Reject
    (verdict_of_eval
       (Eval.evaluate_validator_with_data (compile_source source) count_world))
    ~printer:string_of_verdict

let test_not_unbound_refused _ =
  expect_check_refusal "CLOG-E3009"
    (tx_source
       (Printf.sprintf "not(tx_signer(Tx, pkh('%s')))" alice_hex))

let test_not_nested_refused _ =
  expect_check_refusal "CLOG-LC2-E-PARSE"
    (tx_source "not(not(tx_signer(TxInfo, _Who)))")

let test_not_aggregate_refused _ =
  expect_check_refusal "CLOG-LC2-E-PARSE"
    (tx_source "not(count(tx_signer(TxInfo, Who), N))")

let test_not_over_sum_refused _ =
  let source =
    skeleton "run/1"
    ^ Printf.sprintf
        {|
run(script_context(_TxInfo, _Redeemer, _)) :-
    not(sum_output_asset(pkh('%s'), "%s", "%s", 12)).
|}
        alice_hex cs_a_hex tn_x_hex
  in
  expect_check_refusal "CLOG-E3021" source

let test_not_purpose_gated _ =
  (* The inner call passes the purpose gate. *)
  expect_check_refusal "CLOG-E3101" (value_source "not(mint_policy_id(_))")

(* {1 Library fingerprint} *)

module Schema = Cabol_cardalog.Locked_schema

let test_library_fingerprint_pinned _ =
  (* Any library edit changes this (that is the point). Re-pinned on the
     lane 94 r13 merge to the framed-text MD5, covering both lanes' library
     text: lane 94 r7's "Every output counts" comment fix on
     sum_output_asset (comment-only: the 4 changed lines all start with
     `%`; no clause added, removed, or altered) and lane 91's
     redeemer_field_bytes/3 addition (item3 G9b). Re-pinned lane 94 r26
     for the governance readers (certifying_cert/2,
     certificate_constr_tag/2, voting_voter/2, voter_constr_tag/2,
     proposing_proposal/2, proposal_field_integer/3, proposal_deposit/2)
     plus the reference_inputs pos1 correction (list(tx_out_ref) to
     list(tx_in_info)): value evidence is the 271-source sweep (542
     cells, 0 moves vs r25 HEAD) and the 14/14 purpose-evidence suite
     on authentic V3 encodings. Re-pinned lane 94 r31 for the
     datum_as_bytes/2 addition (review r30 B4, bare-bytes datum reads):
     value evidence is the CU-136 17-row battery (17/17, dflt/-O1 agree)
     and the datum-as-bytes user-data cells. The digest covers the library text;
     verified against md5("cardano_plutus_v3" ^ \000 ^ text) replicated
     in Python: HEAD's text gives b858420c..., main's text gives
     a4251e1e..., the r13 merged text gives b0e74559..., the r26 text
     gives the digest below. *)
  let source = tx_source "tx_signer(TxInfo, _Who)" in
  let summary =
    match LS.check_program ~filename:"epf1-m4.clog" source with
    | Ok summary -> summary
    | Error error ->
        assert_failure ("expected check acceptance: " ^ LS.format_error error)
  in
  assert_equal ~msg:"library fingerprint" "5cc51e68b3c7bf0ed80c582382dd927c"
    summary.LS.library_fingerprint;
  let manifest = LS.manifest_json ~input_file:"epf1-m4.clog" ~source summary in
  assert_bool "manifest carries the library fingerprint"
    (try
       ignore
         (Str.search_forward
            (Str.regexp_string "\"library_fingerprint\":\"5cc51e68b3c7bf0ed80c582382dd927c\"")
            manifest 0);
       true
     with Not_found -> false)

let test_library_fingerprint_properties _ =
  let file name =
    match Schema.embedded name with
    | Ok file -> file
    | Error error ->
        assert_failure ("embedded library must load: " ^ error.Schema.message)
  in
  let v3 = file "cardano_plutus_v3" in
  let vesting = file "vesting_datum_v1" in
  assert_equal ~msg:"empty env" "d41d8cd98f00b204e9800998ecf8427e"
    (Schema.library_fingerprint []);
  assert_bool "import order matters"
    (Schema.library_fingerprint [ v3; vesting ]
    <> Schema.library_fingerprint [ vesting; v3 ])

let suite =
  "epf1-m4" >::: [
      "count signers" >:: test_count_signers;
      "count outputs" >:: test_count_outputs;
      "count ledger multiplicity" >:: test_count_set_semantics;
      "count absent zero" >:: test_count_absent_zero;
      "count over sum refused" >:: test_count_over_sum_refused;
      "sum over count refused" >:: test_sum_over_count_refused;
      "not absent signer" >:: test_not_absent_signer;
      "not anonymous" >:: test_not_anonymous;
      "not over helper" >:: test_not_over_helper;
      "not inside fold" >:: test_not_inside_fold;
      "not unbound refused" >:: test_not_unbound_refused;
      "not nested refused" >:: test_not_nested_refused;
      "not aggregate refused" >:: test_not_aggregate_refused;
      "not over sum refused" >:: test_not_over_sum_refused;
      "not purpose gated" >:: test_not_purpose_gated;
      "library fingerprint pinned" >:: test_library_fingerprint_pinned;
      "library fingerprint properties" >:: test_library_fingerprint_properties;
    ]

let () = run_test_tt_main suite
