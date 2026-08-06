(** CardaLog smoke + Facts det-query tests (Gate 4 / PARALLEL-FE D1). *)

open OUnit2
open Cabol_backend
open Cabol_cardalog

let test_compile_smoke_artifacts _ =
  let out = Cardalog.compile_smoke () in
  (match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure
        (Printf.sprintf
           "cardalog smoke: expected Some artifacts, got None; diags=[%s]" diags)
  | Some arts ->
      assert_bool "cardalog smoke: uplc_text non-empty"
        (String.length arts.uplc_text > 0));
  assert_bool "cardalog smoke: no Error diagnostics"
    (not (Diagnostic.has_error out.diagnostics))

let test_smoke_program_is_named _ =
  let prog = Cardalog.smoke_program () in
  assert_equal ~printer:(fun s -> s) "CardaLog-smoke" prog.name;
  assert_equal ~msg:"smoke param" [ "ctx" ] prog.params

(** D1: ground fact + query_holds true → accept compile. *)
let test_facts_query_holds_accept _ =
  let store = Facts.fixture_authorized_alice () in
  assert_bool "alice authorized"
    (Facts.query_holds store ~pred:"authorized" ~args:[ "alice" ]);
  assert_bool "bob not authorized"
    (not (Facts.query_holds store ~pred:"authorized" ~args:[ "bob" ]));
  let out =
    Facts.compile_query ~name:"CardaLog-auth-ok" store ~pred:"authorized"
      ~args:[ "alice" ] ~reject_message:"not authorized"
  in
  (match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure
        (Printf.sprintf "facts accept: expected artifacts; diags=[%s]" diags)
  | Some arts ->
      assert_bool "facts accept: uplc non-empty"
        (String.length arts.uplc_text > 0));
  assert_bool "facts accept: no Error" (not (Diagnostic.has_error out.diagnostics))

(** D1: missing fact → reject CPS program still compiles. *)
let test_facts_query_miss_reject _ =
  let store = Facts.fixture_authorized_alice () in
  let out =
    Facts.compile_query ~name:"CardaLog-auth-miss" store ~pred:"authorized"
      ~args:[ "bob" ] ~reject_message:"not authorized"
  in
  (match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure
        (Printf.sprintf
           "facts reject: expected artifacts for reject program; diags=[%s]"
           diags)
  | Some arts ->
      assert_bool "facts reject: uplc non-empty"
        (String.length arts.uplc_text > 0));
  assert_bool "facts reject: no compiler Error"
    (not (Diagnostic.has_error out.diagnostics))

(** D2: Horn rule allowed(X) :- authorized(X), active(X) — host derive. *)
let test_rule_derive_allowed _ =
  let store = Facts.fixture_allowed_rule () in
  assert_bool "alice allowed after rule"
    (Facts.query_holds store ~pred:"allowed" ~args:[ "alice" ]);
  assert_bool "bob not allowed (no active)"
    (not (Facts.query_holds store ~pred:"allowed" ~args:[ "bob" ]));
  let base =
    Facts.empty
    |> fun s -> Facts.assert_fact s ~pred:"authorized" ~args:[ "alice" ]
    |> fun s -> Facts.assert_fact s ~pred:"active" ~args:[ "alice" ]
  in
  assert_bool "body holds for alice"
    (Facts.body_holds base Facts.rule_allowed.body ~args:[ "alice" ]);
  let out =
    Facts.compile_from_rule ~name:"CardaLog-rule-ok" base Facts.rule_allowed
      ~args:[ "alice" ] ~reject_message:"not allowed"
  in
  (match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure
        (Printf.sprintf "rule accept: expected artifacts; diags=[%s]" diags)
  | Some arts ->
      assert_bool "rule accept: uplc non-empty"
        (String.length arts.uplc_text > 0));
  assert_bool "rule accept: no Error" (not (Diagnostic.has_error out.diagnostics))

(** D2: rule body incomplete → reject compile. *)
let test_rule_miss_reject _ =
  let base =
    Facts.empty
    |> fun s -> Facts.assert_fact s ~pred:"authorized" ~args:[ "bob" ]
  in
  let out =
    Facts.compile_from_rule ~name:"CardaLog-rule-miss" base Facts.rule_allowed
      ~args:[ "bob" ] ~reject_message:"not allowed"
  in
  (match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure
        (Printf.sprintf "rule reject: expected artifacts; diags=[%s]" diags)
  | Some arts ->
      assert_bool "rule reject: uplc non-empty"
        (String.length arts.uplc_text > 0));
  assert_bool "rule reject: no compiler Error"
    (not (Diagnostic.has_error out.diagnostics))

(** D3: witness label stable on hold and miss. *)
let test_witness_label_stable _ =
  let store = Facts.fixture_authorized_alice () in
  let hold = Facts.witness_label store ~pred:"authorized" ~args:[ "alice" ] in
  let miss = Facts.witness_label store ~pred:"authorized" ~args:[ "bob" ] in
  assert_equal ~printer:(fun s -> s) "witness:authorized(alice)" hold;
  assert_equal ~printer:(fun s -> s) "witness:missing:authorized(bob)" miss;
  (* Stability: second call identical. *)
  assert_equal ~printer:(fun s -> s) hold
    (Facts.witness_label store ~pred:"authorized" ~args:[ "alice" ]);
  assert_equal ~printer:(fun s -> s) miss
    (Facts.witness_label store ~pred:"authorized" ~args:[ "bob" ]);
  let rej = Facts.reject_with_witness store ~pred:"authorized" ~args:[ "bob" ] in
  assert_equal ~printer:(fun s -> s)
    "not proven: witness:missing:authorized(bob)" rej;
  let out =
    Facts.compile_query_with_witness ~name:"CardaLog-witness-miss" store
      ~pred:"authorized" ~args:[ "bob" ]
  in
  (match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure
        (Printf.sprintf "witness reject: expected artifacts; diags=[%s]" diags)
  | Some arts ->
      assert_bool "witness reject: uplc non-empty"
        (String.length arts.uplc_text > 0));
  assert_bool "witness reject: no Error"
    (not (Diagnostic.has_error out.diagnostics));
  (* Accept path with witness-aware compiler still green. *)
  let out_ok =
    Facts.compile_query_with_witness ~name:"CardaLog-witness-ok" store
      ~pred:"authorized" ~args:[ "alice" ]
  in
  assert_bool "witness accept artifacts"
    (Option.is_some out_ok.artifacts
    && not (Diagnostic.has_error out_ok.diagnostics))

let suite =
  "cardalog"
  >::: [
         "compile_smoke → artifacts Some, no Error" >:: test_compile_smoke_artifacts;
         "smoke_program name/params" >:: test_smoke_program_is_named;
         "facts query holds → accept" >:: test_facts_query_holds_accept;
         "facts query miss → reject" >:: test_facts_query_miss_reject;
         "rule allowed(X) derive → accept" >:: test_rule_derive_allowed;
         "rule body miss → reject" >:: test_rule_miss_reject;
         "witness label stable + reject compile" >:: test_witness_label_stable;
       ]

let () = run_test_tt_main suite
