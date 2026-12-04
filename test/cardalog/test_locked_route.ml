(* Q-R (gap-closure 2026-10-03, landed 2026-10-04) — value-level tests for
   the locked FC01 surface route landing on the base `cardalog check`
   route.

   Each locked form ships: acceptance on a minimal program of this test's
   own writing (module skeleton, use_module/plutus/export_validator/
   traversal_bound, nested compound heads with the schema-checked V3 path,
   imported relations with mode-flow grounding, comma conjunction, `:-`
   clauses, LD-D3 declarations, facts, pkh constants, the CLG-17(b)
   no-clause reject-all posture), located diagnostic tests for malformed
   uses (CLOG-E30xx codes and exact spans), a regression that pins the
   FC00–FC07 locked examples to clean locked-surface checks, and
   retirement cells (lane 94 r25, ADDENDUM 12(3)(7)): every non-locked
   source refuses at the CLI with the one located CLOG-SURFACE-RETIRED
   diagnostic and never produces an artifact.

   The fixture itself is byte-frozen at test/family/locked_fc01/ — the
   route is invoked on it read-only, both through the library API and
   through the real cardalog CLI. *)

open OUnit2
module LS = Cabol_cardalog.Locked_surface
module LC = Cabol_cardalog.Locked_core
module S = Cabol_cardalog.Syntax
module Tooling = Cabol_cardalog.Cardalog_tooling

let project_root =
  let rec loop directory =
    if Sys.file_exists (Filename.concat directory "dune-project") then directory
    else
      let parent = Filename.dirname directory in
      if parent = directory then failwith "could not find project root" else loop parent
  in
  loop (Filename.dirname Sys.executable_name)

let cardalog_exe = Filename.concat project_root "_build/default/src/cardalog/cardalog_main.exe"

let locked_fixture_path =
  Filename.concat project_root "test/family/locked_fc01/family_vesting_claim.clog"

module Tooling_for_test = struct
  let read_file path =
    let ic = open_in_bin path in
    Fun.protect
      ~finally:(fun () -> close_in_noerr ic)
      (fun () ->
        let length = in_channel_length ic in
        really_input_string ic length)
end

let fixture_source = Tooling_for_test.read_file locked_fixture_path

let run_cli args =
  let argv = Array.of_list (cardalog_exe :: args) in
  let stdout_channel, stdin_channel, stderr_channel =
    Unix.open_process_args_full cardalog_exe argv (Unix.environment ())
  in
  close_out stdin_channel;
  let read_all channel =
    let buffer = Buffer.create 1024 in
    (try while true do Buffer.add_channel buffer channel 4096 done with End_of_file -> ());
    Buffer.contents buffer
  in
  let stdout = read_all stdout_channel in
  let stderr = read_all stderr_channel in
  let status =
    match Unix.close_process_full (stdout_channel, stdin_channel, stderr_channel) with
    | Unix.WEXITED code -> code
    | Unix.WSIGNALED signal -> 128 + signal
    | Unix.WSTOPPED signal -> 128 + signal
  in
  (stdout, stderr, status)

let check_ok ?(filename = "qr-locked.clog") source =
  match LS.check_program ~filename source with
  | Ok summary -> summary
  | Error error ->
      assert_failure (Printf.sprintf "expected acceptance, got %s" (LS.format_error error))

let expect_refusal ?(filename = "qr-locked.clog") code line column source =
  match LS.check_program ~filename source with
  | Ok _summary ->
      assert_failure (Printf.sprintf "expected %s refusal, got acceptance" code)
  | Error error ->
      assert_equal ~msg:"refusal code" code error.LC.code;
      assert_equal ~msg:"refusal line" line error.LC.span.S.start_pos.S.line;
      assert_equal ~msg:"refusal column" column error.LC.span.S.start_pos.S.column;
      assert_equal ~msg:"refusal filename" filename error.LC.span.S.start_pos.S.filename;
      error

let expect_parse_refusal ?(filename = "qr-locked.clog") line column source =
  match LS.check_program ~filename source with
  | Ok _summary -> assert_failure "expected a parse-shape refusal, got acceptance"
  | Error error ->
      assert_equal ~msg:"parse refusal code" "CLOG-LC2-E-PARSE" error.LC.code;
      assert_equal ~msg:"parse refusal kind" `Parse error.LC.kind;
      assert_equal ~msg:"parse refusal line" line error.LC.span.S.start_pos.S.line;
      assert_equal ~msg:"parse refusal column" column error.LC.span.S.start_pos.S.column;
      error

(* {1 Skeleton gate} *)

let skeleton_source entry = Printf.sprintf {|
:- module(qr_test_module, [%s]).
:- use_module(cardano_plutus_v3).

:- plutus(v3).
:- export_validator(%s).
|} entry entry

let test_gate_prefers_locked_skeleton _ =
  assert_bool "fixture detected" (LS.has_module_skeleton fixture_source);
  assert_bool
    "module-first directive detected across comment lines"
    (LS.has_module_skeleton "% provenance\n\n:- module(m, [run/1]).\n");
  assert_bool "multiline export list detected" (LS.has_module_skeleton ":- module(m,\n  [run/1]).\n");
  assert_bool "typed route not gated" (not (LS.has_module_skeleton "pred p(integer::in) is det.\np(1).\n"));
  assert_bool
    "narrowing route not gated"
    (not (LS.has_module_skeleton ":- context(Ctx).\nscript(Ctx, spending(_Ref, just(D))).\n"));
  assert_bool "residual route not gated" (not (LS.has_module_skeleton "tx_signed_by(ben).\n"));
  assert_bool "empty not gated" (not (LS.has_module_skeleton ""));
  (* `modules(...)` or `module_foo(...)` are not the locked skeleton. *)
  assert_bool "modules/1 not gated" (not (LS.has_module_skeleton ":- modules(m, []).\n"));
  assert_bool "module_foo/1 not gated" (not (LS.has_module_skeleton ":- module_foo(m).\n"))

(* {2 Fixture acceptance (through the library API and the real CLI)} *)

let test_fixture_checks_clean_via_api _ =
  let summary = check_ok ~filename:locked_fixture_path fixture_source in
  assert_equal ~msg:"module name" "family_vesting_claim" summary.LS.module_name;
  assert_equal ~msg:"exports" [ "claim/1" ] summary.LS.exports;
  assert_equal ~msg:"imports" [ "cardano_plutus_v3"; "vesting_datum_v1" ] summary.LS.imports;
  assert_equal ~msg:"entry" "claim/1" summary.LS.entry;
  assert_equal ~msg:"traversal bounds" [ ("tx_signer/2", "signatories_of(1)") ]
    summary.LS.traversal_bounds;
  assert_equal ~msg:"entry clauses" 1 summary.LS.entry_clauses;
  assert_equal ~msg:"clause count" 1 summary.LS.clauses

let test_fixture_checks_clean_via_cli _ =
  skip_if (not (Sys.file_exists cardalog_exe)) "cardalog_main.exe not built";
  let stdout, stderr, status = run_cli [ "check"; locked_fixture_path ] in
  assert_equal ~msg:"fixture check exit" 0 status;
  assert_bool "manifest opens with the locked schema"
    (String.length stdout >= 38
     && Str.first_chars stdout 38 = "{\"schema\":\"cardalog.locked.manifest.v1");
  assert_bool "no stderr noise" (stderr = "")

let test_fixture_check_manifest_route_fields _ =
  skip_if (not (Sys.file_exists cardalog_exe)) "cardalog_main.exe not built";
  let stdout, _stderr, status = run_cli [ "check"; locked_fixture_path ] in
  assert_equal 0 status;
  assert_bool "manifest carries the module name"
    (let needle = "\"module\":{\"name\":\"family_vesting_claim\"" in
     try
       let index = Str.search_forward (Str.regexp_string needle) stdout 0 in
       index >= 0
     with Not_found -> false);
  assert_bool "manifest carries the entry"
    (try
       let index = Str.search_forward (Str.regexp_string "\"entry\":\"claim/1\"") stdout 0 in
       index >= 0
     with Not_found -> false);
  assert_bool "manifest records the M2 lowering posture"
    (try
       let index =
         Str.search_forward (Str.regexp_string "general lowering (EP-F1 M2)") stdout 0
       in
       index >= 0
     with Not_found -> false)

(* EP-F1 M2 intended change: `compile`, `cost`, and `map` joined the
   locked route (this test pinned their CLOG-LOCKED-ROUTE refusal).
   `plan`, `eval`, `explain`, and `format` still refuse. *)
let test_locked_module_refused_off_route _ =
  skip_if (not (Sys.file_exists cardalog_exe)) "cardalog_main.exe not built";
  List.iter
    (fun command ->
      let _stdout, stderr, status = run_cli [ command; locked_fixture_path ] in
      assert_equal ~msg:(command ^ " exit") 1 status;
      assert_bool (command ^ " refuses with the locked-route boundary")
        (try
           ignore (Str.search_forward (Str.regexp_string "CLOG-LOCKED-ROUTE") stderr 0);
           true
         with Not_found -> false);
      assert_bool (command ^ " refusal is located at the skeleton")
        (try
           ignore
             (Str.search_forward
                (Str.regexp_string ":1:1-1:1:")
                stderr 0);
           true
         with Not_found -> false))
    [ "plan"; "format"; "eval"; "explain" ]

let test_locked_module_served_on_route _ =
  skip_if (not (Sys.file_exists cardalog_exe)) "cardalog_main.exe not built";
  let stdout, _stderr, status = run_cli [ "compile"; locked_fixture_path ] in
  assert_equal ~msg:"compile exit" 0 status;
  (* The backend reports its optimization count on stderr, as for every
     compile; only the UPLC text is asserted here. *)
  assert_bool "compile emits UPLC" (String.length stdout > 0);
  let stdout, _stderr, status = run_cli [ "map"; locked_fixture_path ] in
  assert_equal ~msg:"map exit" 0 status;
  assert_bool "map emits a source map"
    (try
       ignore (Str.search_forward (Str.regexp_string "\"version\": 3") stdout 0);
       true
     with Not_found -> false);
  let stdout, _stderr, status = run_cli [ "cost"; locked_fixture_path ] in
  assert_equal ~msg:"cost exit" 0 status;
  assert_bool "cost emits the locked cost schema"
    (try
       ignore (Str.search_forward (Str.regexp_string "cardalog.locked.cost.v1") stdout 0);
       true
     with Not_found -> false)

(* {3 Per-form acceptance (minimal programs of this test's own writing)} *)

let test_module_skeleton_with_reject_all_entry _ =
  (* CLG-17(b): export_validator with NO clause is the sanctioned
     reject-all posture — the entry never succeeds, which IS the
     fail-closed rejection path (LD-D1). *)
  let summary = check_ok (skeleton_source "run/1") in
  assert_equal "qr_test_module" summary.LS.module_name;
  assert_equal 0 summary.LS.entry_clauses

let test_nested_schema_head_with_datum_and_imported_relations _ =
  let source =
    skeleton_source "claim/1"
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
  let summary = check_ok source in
  assert_equal 1 summary.LS.entry_clauses;
  assert_equal [ "claim/1" ] summary.LS.exports

let test_purpose_agnostic_head_with_declared_deployment_relation _ =
  (* CU-111 pattern: purpose left a checked named ignore; a deployment
     fact (:- param, R4-P1) consumes the bound key. A bare
     :- predicate declaration with no clauses that is called is a
     program defect (CLOG-E3013, lane 91 r7); deployment facts use
     :- param and stay clauseless in source by sanction (SUB-PARAM-1). *)
  let source =
    skeleton_source "validate_script/1"
    ^ {|
:- param(deployed_require_signature/1).

validate_script(
    script_context(TxInfo, _Redeemer, _ScriptInfo)
) :-
    tx_signer(TxInfo, Required),
    deployed_require_signature(Required).
|}
  in
  let summary = check_ok source in
  assert_equal ~msg:"deployment fact recorded" [ "deployed_require_signature/1" ]
    summary.LS.declared_params

let test_datum_module_plutus_and_nothing_option _ =
  let source =
    skeleton_source "claim/1"
    ^ ":- use_module(vesting_datum_v1).\n\n"
    ^ {|
claim(
    script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, nothing))
) :-
    tx_validity_start(TxInfo, From),
    From > 2000.
|}
  in
  let summary = check_ok source in
  assert_equal ~msg:"imports keep the datum module"
    [ "cardano_plutus_v3"; "vesting_datum_v1" ]
    summary.LS.imports

let test_comma_conjunction_multi_clause_entry_and_tag_dispatch _ =
  (* CU-021 pattern: ground integer tag facts, a helper dispatch clause over
     tx_redeemer_constr/1, alternative entry clauses (CLG-08), comma
     conjunction, strict `From > Expiration` (CLG-16). *)
  let source =
    skeleton_source "htlc_redeem/1"
    ^ ":- use_module(htlc_datum_v1).\n\n"
    ^ {|
:- predicate(guess_tag/1).
:- argument(guess_tag/1, 1, integer, in).
:- determinism(guess_tag/1, semidet).
:- predicate(selected_withdraw/1).
:- argument(selected_withdraw/1, 1, integer, out).
:- determinism(selected_withdraw/1, semidet).

guess_tag(0).
selected_withdraw(Action) :-
    tx_redeemer_constr(Action),
    guess_tag(Action).
htlc_redeem(
    script_context(
        TxInfo,
        _Redeemer,
        spending_script(_TxOutRef,
                        just(htlc_datum(_SecretDigest, Expiration, Owner)))
    )
) :-
    selected_withdraw(Action),
    tx_signer(TxInfo, Owner),
    tx_validity_start(TxInfo, From),
    From > Expiration.
|}
  in
  let summary = check_ok source in
  assert_equal ~msg:"entry clauses" 1 summary.LS.entry_clauses;
  assert_equal ~msg:"total clauses" 3 summary.LS.clauses

let test_alternative_entry_clauses_and_facts _ =
  let source =
    skeleton_source "policy/1"
    ^ {|
:- predicate(authorized/1).
:- argument(authorized/1, 1, payment_key_hash, in).
:- determinism(authorized/1, semidet).

authorized("070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3").

policy(
    script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, nothing))
) :-
    tx_signer(TxInfo, Who),
    authorized(Who).
policy(
    script_context(_TxInfo, _Redeemer, _ScriptInfo)
).
|}
  in
  let summary = check_ok source in
  assert_equal ~msg:"two entry clauses" 2 summary.LS.entry_clauses

let test_pkh_constant_fact _ =
  (* LD-D4 / CLG-10: a payment-key constant takes the typed constructor with
     a quoted 56-hex literal. *)
  let source =
    skeleton_source "claim/1"
    ^ {|
:- predicate(beneficiary/1).
:- argument(beneficiary/1, 1, payment_key_hash, in).
:- determinism(beneficiary/1, semidet).

beneficiary(pkh('070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3')).

claim(
    script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, nothing))
) :-
    tx_signer(TxInfo, Who),
    beneficiary(Who).
|}
  in
  let summary = check_ok source in
  assert_equal 2 summary.LS.clauses

let test_own_script_identity_relation _ =
  (* I-L amendment: own_script_hash/1 and a script_hash typed constant. *)
  let source =
    skeleton_source "claim/1"
    ^ {|
:- predicate(role_script/1).
:- argument(role_script/1, 1, script_hash, in).
:- determinism(role_script/1, semidet).

role_script("aa11000000000000000000000000000000000000000000000000aa11").

claim(
    script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, nothing))
) :-
    own_script_hash(Own),
    role_script(Own),
    tx_signer(TxInfo, Who).
|}
  in
  check_ok source |> ignore

(* {4 Diagnostic spot-checks (malformed variants reject located)} *)

let test_wrong_script_context_arity _ =
  let source =
    skeleton_source "claim/1"
    ^ {|
claim(script_context(TxInfo, _Redeemer)) :-
    tx_signer(TxInfo, Who).
|}
  in
  let error = expect_refusal "CLOG-E3007" 8 7 source in
  assert_bool "names the schema constructor"
    (try
       ignore
         (Str.search_forward (Str.regexp_string "script_context") error.LC.message 0);
       true
     with Not_found -> false)

let test_minting_purpose_constructor_checks _ =
  (* EP-F1 M1 intended change: this test pinned the pre-library
     spending-only refusal (CLOG-E3007 at 8:40). The six declared purpose
     shapes now check; only a wrong arity refuses. *)
  let source =
    skeleton_source "mint/1"
    ^ {|
mint(script_context(TxInfo, _Redeemer, minting_script(_PolicyId))) :-
    tx_signer(TxInfo, Who).
|}
  in
  check_ok source |> ignore

let test_minting_purpose_wrong_arity _ =
  let source =
    skeleton_source "mint/1"
    ^ {|
mint(script_context(TxInfo, _Redeemer, minting_script(_PolicyId, _Extra))) :-
    tx_signer(TxInfo, Who).
|}
  in
  expect_refusal "CLOG-E3007" 8 40 source |> ignore

let test_bare_atom_purpose _ =
  (* Round-2 review fix (F2/MINOR-1): a bare atom is not an attested
     purpose spelling either — `claim(script_context(T, R, minting))` and
     every other non-spending purpose stays rejected, located. *)
  let source =
    skeleton_source "claim/1"
    ^ {|
claim(script_context(TxInfo, _Redeemer, minting)) :-
    tx_signer(TxInfo, Who).
|}
  in
  expect_refusal "CLOG-E3007" 8 41 source |> ignore

let test_just_arity_violation _ =
  let source =
    skeleton_source "claim/1"
    ^ {|
claim(
    script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, just(a, b)))
) :-
    tx_signer(TxInfo, Who).
|}
  in
  expect_refusal "CLOG-E3007" 9 66 source |> ignore

let test_unknown_relation_in_body _ =
  let source =
    skeleton_source "claim/1"
    ^ {|
claim(
    script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, nothing))
) :-
    tx_signer(TxInfo, Who),
    undeclared_relation(Who).
|}
  in
  expect_refusal "CLOG-E3008" 12 5 source |> ignore

let test_comparison_before_grounding _ =
  (* CLG-07: compare only after both sides bind. *)
  let source =
    skeleton_source "claim/1"
    ^ {|
claim(
    script_context(TxInfo, _Redeemer, spending_script(_TxOutRef,
                        just(vesting_datum(_Beneficiary, Deadline))))
) :-
    tx_signer(TxInfo, Who),
    Deadline >= From.
|}
  in
  let error = expect_refusal "CLOG-E3009" 13 17 source in
  assert_bool "names the unbound variable"
    (try ignore (Str.search_forward (Str.regexp_string "From") error.LC.message 0); true
     with Not_found -> false)

let test_declared_in_called_unbound _ =
  (* LD-D3: an In position consumes a ground value; the CU-212 class (the
     typed route refuses the same program as CLOG-E2301). *)
  let source =
    skeleton_source "claim/1"
    ^ {|
:- predicate(escrow_seller/1).
:- argument(escrow_seller/1, 1, payment_key_hash, in).
:- determinism(escrow_seller/1, semidet).

claim(
    script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, nothing))
) :-
    escrow_seller(Seller),
    tx_signer(TxInfo, Seller).
|}
  in
  expect_refusal "CLOG-E3009" 15 19 source |> ignore

let test_duplicate_traversal_bound _ =
  let source =
    skeleton_source "claim/1"
    ^ {|
:- traversal_bound(tx_signer/2, signatories_of(1)).
:- traversal_bound(tx_signer/2, signatories_of(1)).

claim(
    script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, nothing))
) :-
    tx_signer(TxInfo, Who).
|}
  in
  expect_refusal "CLOG-E3005" 9 1 source |> ignore

let test_unknown_traversal_bound_relation _ =
  let source =
    skeleton_source "claim/1"
    ^ ":- traversal_bound(not_a_relation/3, signatories_of(1)).\n\n"
    ^ {|
claim(
    script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, nothing))
) :-
    tx_signer(TxInfo, Who).
|}
  in
  expect_refusal "CLOG-E3005" 7 1 source |> ignore

let test_unused_traversal_bound _ =
  let source =
    skeleton_source "claim/1"
    ^ ":- traversal_bound(tx_validity_start/2, signatories_of(1)).\n\n"
    ^ {|
claim(
    script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, nothing))
) :-
    tx_signer(TxInfo, Who).
|}
  in
  expect_refusal "CLOG-E3005" 7 1 source |> ignore

let test_unknown_directive_is_a_parse_refusal _ =
  (* A7 / CLG-02: no `:- import/1`, `:- include/1`, `:- uses/1`,
     `:- purpose/1`. *)
  let source =
    skeleton_source "claim/1"
    ^ ":- import(foreign_module).\n\n"
    ^ {|
claim(
    script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, nothing))
) :-
    tx_signer(TxInfo, Who).
|}
  in
  let error = expect_parse_refusal 7 4 source in
  assert_bool "names the unknown directive"
    (try
       ignore (Str.search_forward (Str.regexp_string "unknown directive") error.LC.message 0);
       true
     with Not_found -> false)

let test_negation_refused_located _ =
  let source =
    skeleton_source "claim/1"
    ^ {|
claim(
    script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, nothing))
) :-
    tx_signer(TxInfo, Who),
    not denied(Who).
|}
  in
  match LS.check_program ~filename:"neg.clog" source with
  | Ok _ -> assert_failure "negation must refuse"
  | Error error ->
      assert_equal "CLOG-LC2-E-PARSE" error.LC.code;
      assert_bool "explains the CLG-15 posture"
        (try
           ignore (Str.search_forward (Str.regexp_string "locked module surface") error.LC.message 0);
           true
         with Not_found -> false)

(* L2a (residual-closure 2026-10-05): the CLG-11 bounded aggregates land on
   the check route. This test previously pinned the pre-landing posture
   (`count` refused at parse with the aggregate-gap message); the work order
   lands count/2 and sum/3, so the same sanctioned shape — a bounded count
   over an imported relation with a bound filter — is now the expected
   ACCEPT, with the aggregate recorded in the manifest. The remaining
   malformed-aggregate refusals live in test_locked_aggregates.ml. *)
let test_aggregate_sanctioned_shape_accepted _ =
  let source =
    skeleton_source "claim/1"
    ^ {|
claim(
    script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, nothing))
) :-
    tx_output(Who, Paid),
    count(tx_output(Who, _), Total).
|}
  in
  match LS.check_program ~filename:"agg.clog" source with
  | Ok summary ->
      assert_bool
        "the count is recorded in the manifest"
        (List.exists
           (fun (goal, relation, line, column) ->
             String.equal goal "count"
             && String.equal relation "tx_output/2"
             && line = 12
             && column = 5)
           summary.LS.aggregates)
  | Error error ->
      assert_failure
        (Printf.sprintf "the sanctioned count must accept, got %s" (LS.format_error error))

let test_arithmetic_builtin_refused_located _ =
  let source =
    skeleton_source "claim/1"
    ^ {|
claim(
    script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, nothing))
) :-
    tx_validity_start(TxInfo, From),
    mul(2, 3, Product),
    From >= Product.
|}
  in
  match LS.check_program ~filename:"arith.clog" source with
  | Ok _ -> assert_failure "arithmetic must refuse on the locked route"
  | Error error ->
      assert_bool "names the arithmetic builtin"
        (try ignore (Str.search_forward (Str.regexp_string "arithmetic evaluation") error.LC.message 0); true
         with Not_found -> false)

let test_recursion_refused_located _ =
  let source =
    skeleton_source "claim/1"
    ^ {|
:- predicate(chain/1).
:- argument(chain/1, 1, integer, in).
:- determinism(chain/1, semidet).

chain(1).
chain(N) :-
    chain(1).

claim(
    script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, nothing))
) :-
    tx_signer(TxInfo, Who).
|}
  in
  expect_refusal "CLOG-E3016" 14 5 source |> ignore

let test_export_validator_not_in_export_list _ =
  let source =
    skeleton_source "claim/1"
    ^ ":- export_validator(other/1).\n\n"
    ^ {|
claim(
    script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, nothing))
) :-
    tx_signer(TxInfo, Who).
|}
  in
  expect_refusal "CLOG-E3004" 7 1 source |> ignore

let test_datum_field_type_conflict_across_clauses _ =
  (* The datum schema pins field types by use: the same constructor's field
     used as a key in one clause and as an integer in another conflicts. *)
  let source =
    skeleton_source "claim/1"
    ^ {|
claim(
    script_context(TxInfo, _Redeemer, spending_script(_TxOutRef,
                        just(vesting_datum(Beneficiary, Deadline))))
) :-
    tx_signer(TxInfo, Beneficiary),
    tx_validity_start(TxInfo, From),
    From >= Deadline.
claim(
    script_context(TxInfo2, _Redeemer, spending_script(_TxOutRef,
                        just(vesting_datum(Beneficiary2, Deadline2))))
) :-
    tx_signer(TxInfo2, Beneficiary2),
    tx_validity_start(TxInfo2, From2),
    Deadline2 >= From2.
claim(
    script_context(TxInfo3, _Redeemer, spending_script(_TxOutRef,
                        just(vesting_datum(Beneficiary3, Deadline3))))
) :-
    tx_signer(TxInfo3, Deadline3),
    tx_validity_start(TxInfo3, From3),
    From3 >= Beneficiary3.
|}
  in
  expect_refusal "CLOG-E3010" 28 14 source |> ignore

let test_wrong_hex_literal_length_in_fact _ =
  let source =
    skeleton_source "claim/1"
    ^ {|
:- predicate(beneficiary/1).
:- argument(beneficiary/1, 1, payment_key_hash, in).
:- determinism(beneficiary/1, semidet).

beneficiary("aabb").

claim(
    script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, nothing))
) :-
    tx_signer(TxInfo, Who),
    beneficiary(Who).
|}
  in
  expect_refusal "CLOG-E3011" 12 13 source |> ignore

let test_free_atom_key_fact_refused _ =
  (* FAM-2/LD-D4: a free atom in a payment_key_hash fact position is a
     located check error, not a compile-time "no on-chain meaning". *)
  let source =
    skeleton_source "claim/1"
    ^ {|
:- predicate(beneficiary/1).
:- argument(beneficiary/1, 1, payment_key_hash, in).
:- determinism(beneficiary/1, semidet).

beneficiary(ben).

claim(
    script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, nothing))
) :-
    tx_signer(TxInfo, Who),
    beneficiary(Who).
|}
  in
  expect_refusal "CLOG-E3012" 12 13 source |> ignore

let test_free_atom_key_body_goal_refused _ =
  (* FAM-2/LD-D4: same rule in a rule-body goal position. *)
  let source =
    skeleton_source "claim/1"
    ^ {|
:- predicate(beneficiary/1).
:- argument(beneficiary/1, 1, payment_key_hash, in).
:- determinism(beneficiary/1, semidet).

claim(
    script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, nothing))
) :-
    tx_signer(TxInfo, Who),
    beneficiary(ben).
|}
  in
  expect_refusal "CLOG-E3012" 16 17 source |> ignore

let test_incomplete_declaration _ =
  let source =
    skeleton_source "claim/1"
    ^ {|
:- predicate(partial/1).
:- argument(partial/1, 1, integer, in).

claim(
    script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, nothing))
) :-
    tx_signer(TxInfo, Who).
|}
  in
  expect_refusal "CLOG-E3006" 8 1 source |> ignore

let test_duplicate_use_module _ =
  let source =
    skeleton_source "claim/1"
    ^ ":- use_module(cardano_plutus_v3).\n\n"
    ^ {|
claim(
    script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, nothing))
) :-
    tx_signer(TxInfo, Who).
|}
  in
  expect_refusal "CLOG-E3002" 7 1 source |> ignore

let test_wrong_plutus_version _ =
  let source =
    skeleton_source "claim/1"
    ^ ":- plutus(v2).\n\n"
    ^ {|
claim(
    script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, nothing))
) :-
    tx_signer(TxInfo, Who).
|}
  in
  expect_refusal "CLOG-E3003" 7 1 source |> ignore

(* {5 Post-landing regression: FC00–FC07 canonical examples on their final routes} *)

(* FAM-1 (lane 91) moved eleven canonical examples to locked modules:
   they check clean (exit 0); FC06 dispatch joined in the Item-4
   rewrite (G9 htlc datum schema, G9b redeemer field bytes). The FC06
   claim now enrolls the validated buyer key (r7) and checks clean on
   the older route; only port.clog cannot move yet and stays typed:
   the live older route refuses it with exactly the recorded code
   below (verified against the restored route chooser). R2-B1 (lane 91
   r9, user decision 2026-11-17): the FC05 dispatch is the older-route
   program again, so it leaves this list (its verdicts are pinned by
   the family suite on the older route instead). Controller decision (C)
   on R3-B1 (lane 91 r11): the FC05 claim is main's text and route with
   ONLY the key literal enrolled, so it leaves this list and the STOP
   set too: it compiles on the older route (pinned by the family suite
   and the CLI compile list instead, as the FC06 claim since r7).
   FAM-2/LD-D4 atom errors fire on the library route
   (Surface.compile) and on the locked route (CLOG-E3012). *)
let pre_lock_regression_clean : string list =
  [ "examples/family/contracts/FC00-always-accept/cardalog/port.clog";
    "examples/family/contracts/FC01-vesting/cardalog/claim.clog";
    "examples/family/contracts/FC01-vesting/cardalog/port.clog";
    "examples/family/contracts/FC01-vesting/cardalog/refund.clog";
    "examples/family/contracts/FC02-hello-owner/cardalog/port.clog";
    "examples/family/contracts/FC03-multisig-threshold/cardalog/port.clog";
    "examples/family/contracts/FC04-nft-mint-one-shot/cardalog/port.clog";
    "examples/family/contracts/FC05-vault-claim-cancel/cardalog/cancel.clog";
    "examples/family/contracts/FC06-htlc-hashlock/cardalog/refund.clog";
    "examples/family/contracts/FC06-htlc-hashlock/cardalog/dispatch.clog";
    "examples/family/contracts/FC07-gift-simple/cardalog/port.clog";
  ]

(* STOP set (lane 94 r25, ADDENDUM 12(3)(7)): the older routes are
   retired, so the remaining typed support file no longer refuses with
   its older-route code: it refuses with the one located
   CLOG-SURFACE-RETIRED diagnostic and never produces an artifact
   (recorded gap; port.clog is not the enrolled policy and stays
   uncompiled until a locked rewrite lands). *)
let pre_lock_regression_stop : (string * string) list =
  [ ("examples/family/contracts/FC06-htlc-hashlock/cardalog/port.clog", "CLOG-SURFACE-RETIRED");
  ]

let test_pre_lock_fc_examples_reject_with_their_recorded_codes _ =
  skip_if (not (Sys.file_exists cardalog_exe)) "cardalog_main.exe not built";
  List.iter
    (fun relative ->
      let path = Filename.concat project_root relative in
      let stdout, stderr, status = run_cli [ "check"; path ] in
      assert_equal ~msg:(relative ^ " exit") 0 status;
      assert_bool
        (Printf.sprintf "%s checks clean on the locked route: %s" relative stdout)
        (try
           ignore (Str.search_forward (Str.regexp_string "\"route\":\"locked-surface\"") stdout 0);
           true
         with Not_found -> false);
      assert_bool
        (Printf.sprintf "%s has no refusal: %s" relative stderr)
        (try
           ignore (Str.search_forward (Str.regexp_string "CLOG-") stderr 0);
           false
         with Not_found -> true))
    pre_lock_regression_clean;
  List.iter
    (fun (relative, expected_code) ->
      let path = Filename.concat project_root relative in
      let _stdout, stderr, status = run_cli [ "check"; path ] in
      assert_equal ~msg:(relative ^ " exit") 1 status;
      assert_bool
        (Printf.sprintf "%s refuses with %s" relative expected_code)
        (let needle = expected_code in
         try
           ignore (Str.search_forward (Str.regexp_string needle) stderr 0);
           true
         with Not_found -> false))
    pre_lock_regression_stop

(* ADDENDUM 12(3)(7) (lane 94 r25): the bounded-auth typed route is
   retired. The fixture refuses at the CLI with the one located
   CLOG-SURFACE-RETIRED diagnostic and never produces an artifact; the
   shipped example is rewritten to a locked module, so it checks clean
   on the locked route alongside the locked twin
   (examples/cardalog/shared_signer.clog) at the same strength. *)
let test_retired_bounded_auth_refused _ =
  skip_if (not (Sys.file_exists cardalog_exe)) "cardalog_main.exe not built";
  let retired_paths = [ "test/cardalog/fixtures/lc2_bounded_auth.clog" ] in
  List.iter
    (fun relative ->
      let path = Filename.concat project_root relative in
      skip_if (not (Sys.file_exists path)) (relative ^ " not present");
      let _stdout, stderr, check_status = run_cli [ "check"; path ] in
      assert_equal ~msg:(relative ^ " check exit") 1 check_status;
      assert_bool (relative ^ " check refuses retired")
        (try
           ignore (Str.search_forward (Str.regexp_string "CLOG-SURFACE-RETIRED") stderr 0);
           true
         with Not_found -> false);
      assert_bool (relative ^ " check refusal is located")
        (try
           ignore (Str.search_forward (Str.regexp_string ":1:1-1:1:") stderr 0);
           true
         with Not_found -> false);
      let output = Filename.temp_file "r25-retired" ".uplc" in
      (try Sys.remove output with Sys_error _ -> ());
      let _stdout, stderr, compile_status = run_cli [ "compile"; path; "-o"; output ] in
      assert_equal ~msg:(relative ^ " compile exit") 1 compile_status;
      assert_bool (relative ^ " compile refuses retired")
        (try
           ignore (Str.search_forward (Str.regexp_string "CLOG-SURFACE-RETIRED") stderr 0);
           true
         with Not_found -> false);
      assert_bool (relative ^ " compile writes no artifact") (not (Sys.file_exists output));
      (try Sys.remove output with Sys_error _ -> ()))
    retired_paths;
  let twins =
    [ "examples/cardalog/shared_signer.clog"; "examples/cardalog/bounded_auth.clog" ]
  in
  List.iter
    (fun relative ->
      let twin = Filename.concat project_root relative in
      skip_if (not (Sys.file_exists twin)) (relative ^ " not present");
      let stdout, _stderr, twin_status = run_cli [ "check"; twin ] in
      assert_equal ~msg:(relative ^ " locked check exit") 0 twin_status;
      assert_bool (relative ^ " checks on the locked route")
        (try
           ignore (Str.search_forward (Str.regexp_string "\"route\":\"locked-surface\"") stdout 0);
           true
         with Not_found -> false))
    twins

(* {6 Suite} *)

let suite =
  "qr-locked-route" >::: [
      "skeleton gate" >:: test_gate_prefers_locked_skeleton;
      "fixture via api" >:: test_fixture_checks_clean_via_api;
      "fixture via cli" >:: test_fixture_checks_clean_via_cli;
      "fixture manifest fields" >:: test_fixture_check_manifest_route_fields;
      "locked module refused off route" >:: test_locked_module_refused_off_route;
      "locked module served on route" >:: test_locked_module_served_on_route;
      "reject-all entry posture" >:: test_module_skeleton_with_reject_all_entry;
      "nested schema head + imported relations" >::
      test_nested_schema_head_with_datum_and_imported_relations;
      "purpose-agnostic head + deployment relation" >::
      test_purpose_agnostic_head_with_declared_deployment_relation;
      "datum module + nothing option" >:: test_datum_module_plutus_and_nothing_option;
      "conjunction + tag dispatch" >::
      test_comma_conjunction_multi_clause_entry_and_tag_dispatch;
      "alternative entry clauses + facts" >:: test_alternative_entry_clauses_and_facts;
      "pkh constant fact" >:: test_pkh_constant_fact;
      "own-script identity relations" >:: test_own_script_identity_relation;
      "script_context arity" >:: test_wrong_script_context_arity;
      "minting purpose constructor" >:: test_minting_purpose_constructor_checks;
      "minting purpose wrong arity" >:: test_minting_purpose_wrong_arity;
      "bare atom purpose" >:: test_bare_atom_purpose;
      "just arity" >:: test_just_arity_violation;
      "unknown relation" >:: test_unknown_relation_in_body;
      "comparison before grounding" >:: test_comparison_before_grounding;
      "declared In called unbound" >:: test_declared_in_called_unbound;
      "duplicate traversal bound" >:: test_duplicate_traversal_bound;
      "unknown traversal bound" >:: test_unknown_traversal_bound_relation;
      "unused traversal bound" >:: test_unused_traversal_bound;
      "unknown directive" >:: test_unknown_directive_is_a_parse_refusal;
      "negation refused" >:: test_negation_refused_located;
      "aggregate sanctioned shape accepted" >:: test_aggregate_sanctioned_shape_accepted;
      "arithmetic refused" >:: test_arithmetic_builtin_refused_located;
      "recursion refused" >:: test_recursion_refused_located;
      "export not in list" >:: test_export_validator_not_in_export_list;
      "datum field type conflict" >:: test_datum_field_type_conflict_across_clauses;
      "wrong hex literal" >:: test_wrong_hex_literal_length_in_fact;
      "free atom key fact refused" >:: test_free_atom_key_fact_refused;
      "free atom key body goal refused" >:: test_free_atom_key_body_goal_refused;
      "incomplete declaration" >:: test_incomplete_declaration;
      "duplicate use_module" >:: test_duplicate_use_module;
      "wrong plutus version" >:: test_wrong_plutus_version;
      "FC00-FC07 regression" >::
      test_pre_lock_fc_examples_reject_with_their_recorded_codes;
      "bounded-auth retired" >:: test_retired_bounded_auth_refused;
    ]

let () = run_test_tt_main suite
