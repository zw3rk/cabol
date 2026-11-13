(* EP-F1 M2 — lowering refusals: `compile` lowers a locked module when
   every goal is lowerable and otherwise refuses with a located error
   that names the first goal (or pattern, or import) it cannot lower. *)

open OUnit2

module LL = Cabol_cardalog.Locked_lower
module S = Cabol_cardalog.Syntax

let skeleton entry =
  Printf.sprintf {|
:- module(epf1_lower_test, [%s]).
:- use_module(cardano_plutus_v3).

:- plutus(v3).
:- export_validator(%s).
|} entry entry

let expect_lower_error code line column source =
  match LL.compile ~filename:"epf1-lower.clog" source with
  | Ok _ -> assert_failure (Printf.sprintf "expected %s refusal, got artifact" code)
  | Error error ->
      assert_equal ~msg:"refusal code" code error.LL.code;
      assert_equal ~msg:"refusal line" line error.LL.span.S.start_pos.S.line;
      assert_equal ~msg:"refusal column" column error.LL.span.S.start_pos.S.column;
      error

(* Explicit-purpose staging merge (2026-10-13): R4-P1 (CLG-28) lets a
   locked module declare a deployment parameter, and EP-F1 lowers locked
   modules. The lowering does not bind parameter values, and a param
   relation has no clauses, so a module that reads one would compile to a
   script that rejects every transaction. `check` accepts the module;
   `compile` refuses it at the `:- param` directive. *)
let test_param_module_refused_on_lowering _ =
  let source =
    skeleton "claim/1"
    ^ ":- param(fee_pkh/1).\n"
    ^ ":- traversal_bound(tx_signer/2, signatories_of(1)).\n"
    ^ "claim(script_context(TxInfo, _Redeemer, _ScriptInfo)) :-\n\
      \    fee_pkh(Fee),\n\
      \    tx_signer(TxInfo, Fee).\n"
  in
  (match Cabol_cardalog.Locked_surface.check_program ~filename:"epf1-lower.clog" source with
   | Ok summary ->
       assert_equal ~msg:"declared param" [ "fee_pkh/1" ]
         summary.Cabol_cardalog.Locked_surface.declared_params
   | Error error ->
       assert_failure
         ("check should accept: " ^ Cabol_cardalog.Locked_surface.format_error error));
  let error = expect_lower_error "CLOG-LOCKED-ROUTE" 7 1 source in
  assert_bool "the refusal names the parameter"
    (let needle = "fee_pkh/1" in
     let n = String.length needle and m = String.length error.LL.message in
     let rec go i = i + n <= m && (String.sub error.LL.message i n = needle || go (i + 1)) in
     go 0);
  (* The same module without the parameter lowers. *)
  let without =
    skeleton "claim/1"
    ^ ":- traversal_bound(tx_signer/2, signatories_of(1)).\n"
    ^ "claim(script_context(TxInfo, _Redeemer, _ScriptInfo)) :-\n\
      \    tx_signer(TxInfo, _Fee).\n"
  in
  match LL.compile ~filename:"epf1-lower.clog" without with
  | Ok _ -> ()
  | Error error -> assert_failure ("module without the param must lower: " ^ error.LL.message)

let test_missing_import_refused_on_import _ =
  let source =
    skeleton "claim/1"
    ^ ":- use_module(no_such_datum_v9).\n"
    ^ "claim(script_context(_TxInfo, _Redeemer, _ScriptInfo)).\n"
  in
  (* `check` accepts this by inference; `compile` refuses on the import. *)
  (match Cabol_cardalog.Locked_surface.check_program ~filename:"epf1-lower.clog" source with
   | Ok _ -> ()
   | Error error ->
       assert_failure
         ("check should accept: " ^ Cabol_cardalog.Locked_surface.format_error error));
  let error = expect_lower_error "CLOG-E3102" 7 1 source in
  assert_bool "names the import"
    (try ignore (Str.search_forward (Str.regexp_string "no_such_datum_v9") error.LL.message 0); true
     with Not_found -> false)

(* FAM-2/LD-D4 (lane 91): the atom argument is refused at check time
   now (CLOG-E3012 names the atom), before lowering is reached; atoms
   have no on-chain meaning. The diagnostic still names the bad atom. *)
let test_unlowerable_goal_names_first _ =
  let source =
    skeleton "claim/1"
    ^ {|
claim(script_context(TxInfo, _Redeemer, spending_script(_Ref, nothing))) :-
    tx_signer(TxInfo, _Who),
    tx_signer(TxInfo, foo).
|}
  in
  let error = expect_lower_error "CLOG-E3012" 10 23 source in
  assert_bool "names the atom"
    (try ignore (Str.search_forward (Str.regexp_string "foo") error.LL.message 0); true
     with Not_found -> false)

(* EP-F1 M4: a count inside a helper folds now. *)
let test_count_in_helper_compiles _ =
  let source =
    skeleton "claim/1"
    ^ {|
:- predicate(has_signer/1).
:- argument(has_signer/1, 1, tx_info, in).
:- determinism(has_signer/1, semidet).

has_signer(TxInfo) :- count(tx_signer(TxInfo, Who), N), N >= 1.

claim(script_context(TxInfo, _Redeemer, spending_script(_Ref, nothing))) :-
    has_signer(TxInfo).
|}
  in
  match LL.compile ~filename:"epf1-lower.clog" source with
  | Ok _ -> ()
  | Error error ->
      assert_failure ("count in helper should lower: " ^ error.LL.message)

let test_undeclared_datum_refused _ =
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
    tx_signer(TxInfo, Beneficiary).
|}
  in
  (* The missing import refuses before any pattern is reached. *)
  expect_lower_error "CLOG-E3102" 7 1 source |> ignore

let test_undeclared_datum_in_resolved_module_refused _ =
  let source =
    skeleton "claim/1"
    ^ {|
claim(
    script_context(
        TxInfo,
        _Redeemer,
        spending_script(_TxOutRef,
                        just(vesting_datum(A, B, C)))
    )
) :-
    tx_signer(TxInfo, A).
|}
  in
  (* vesting_datum/3 is not declared (only /2 in vesting_datum_v1, which
     is not even imported here): the pattern cannot lower. *)
  let error = expect_lower_error "CLOG-E3103" 13 30 source in
  assert_bool "names the constructor"
    (try ignore (Str.search_forward (Str.regexp_string "vesting_datum") error.LL.message 0); true
     with Not_found -> false)

let test_reject_all_compiles _ =
  (* Zero entry clauses is the reject-all posture: it lowers to false. *)
  let source = skeleton "claim/1" ^ "helper(1).\n" in
  match LL.compile ~filename:"epf1-lower.clog" source with
  | Ok _ -> ()
  | Error error ->
      assert_failure ("reject-all should lower: " ^ error.LL.message)

let test_helper_inline_compiles _ =
  let source =
    skeleton "claim/1"
    ^ {|
:- predicate(signed/2).
:- argument(signed/2, 1, tx_info, in).
:- argument(signed/2, 2, payment_key_hash, out).
:- determinism(signed/2, nondet).

signed(TxInfo, Who) :- tx_signer(TxInfo, Who).

claim(script_context(TxInfo, _Redeemer, spending_script(_Ref, nothing))) :-
    signed(TxInfo, Who).
|}
  in
  match LL.compile ~filename:"epf1-lower.clog" source with
  | Ok _ -> ()
  | Error error ->
      assert_failure ("helper inline should lower: " ^ error.LL.message)

let test_minting_module_compiles _ =
  let source =
    skeleton "mint/1"
    ^ {|
mint(script_context(_TxInfo, _Redeemer, minting_script(Policy))) :-
    mint_policy_id(Policy).
|}
  in
  match LL.compile ~filename:"epf1-lower.clog" source with
  | Ok _ -> ()
  | Error error ->
      assert_failure ("minting module should lower: " ^ error.LL.message)

let suite =
  "epf1-lower" >::: [
      "missing import refused on import" >:: test_missing_import_refused_on_import;
      "param module refused on lowering" >:: test_param_module_refused_on_lowering;
      "unlowerable goal names first" >:: test_unlowerable_goal_names_first;
      "count in helper compiles" >:: test_count_in_helper_compiles;
      "undeclared datum refused" >:: test_undeclared_datum_refused;
      "undeclared datum in resolved module refused"
      >:: test_undeclared_datum_in_resolved_module_refused;
      "reject-all compiles" >:: test_reject_all_compiles;
      "helper inline compiles" >:: test_helper_inline_compiles;
      "minting module compiles" >:: test_minting_module_compiles;
    ]

let () = run_test_tt_main suite
