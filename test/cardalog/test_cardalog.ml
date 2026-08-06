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

let suite =
  "cardalog"
  >::: [
         "compile_smoke → artifacts Some, no Error" >:: test_compile_smoke_artifacts;
         "smoke_program name/params" >:: test_smoke_program_is_named;
         "facts query holds → accept" >:: test_facts_query_holds_accept;
         "facts query miss → reject" >:: test_facts_query_miss_reject;
       ]

let () = run_test_tt_main suite
