(** AdaBasic smoke + BasicIR tests (Gate 4 prototype / PARALLEL-FE A1).

    Asserts the prototype package can produce UPLC via smoke and via
    host-folded [Basic_ir] REQUIRE programs. *)

open OUnit2
open Cabol_backend
open Cabol_adabasic

let test_compile_smoke_artifacts _ =
  let out = Adabasic.compile_smoke () in
  (match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure
        (Printf.sprintf
           "adabasic smoke: expected Some artifacts, got None; diags=[%s]" diags)
  | Some arts ->
      assert_bool "adabasic smoke: uplc_text non-empty"
        (String.length arts.uplc_text > 0));
  assert_bool "adabasic smoke: no Error diagnostics"
    (not (Diagnostic.has_error out.diagnostics))

let test_smoke_program_is_named _ =
  let prog = Adabasic.smoke_program () in
  assert_equal ~printer:(fun s -> s) "AdaBasic-smoke" prog.name;
  assert_equal ~msg:"smoke param" [ "ctx" ] prog.params

(** A1: DIM x=5; REQUIRE x > 0 → accept compile. *)
let test_basic_ir_require_positive_ok _ =
  let p = Basic_ir.require_positive ~name:"AdaBasic-req-ok" ~x:5 in
  (match Basic_ir.to_cps p with
  | Error m -> assert_failure ("to_cps: " ^ m)
  | Ok cps ->
      assert_equal ~printer:(fun s -> s) "AdaBasic-req-ok" cps.name);
  let out = Basic_ir.compile_program p in
  (match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure
        (Printf.sprintf "basic_ir ok: expected artifacts; diags=[%s]" diags)
  | Some arts ->
      assert_bool "basic_ir ok: uplc non-empty" (String.length arts.uplc_text > 0));
  assert_bool "basic_ir ok: no Error" (not (Diagnostic.has_error out.diagnostics))

(** A1: DIM x=0; REQUIRE x > 0 → reject CPS (still compiles to UPLC Error term). *)
let test_basic_ir_require_positive_fail _ =
  let p = Basic_ir.require_positive ~name:"AdaBasic-req-fail" ~x:0 in
  (match Basic_ir.to_cps p with
  | Error m -> assert_failure ("to_cps: " ^ m)
  | Ok cps ->
      (* Body should be TError path — still a well-formed program. *)
      assert_equal ~printer:(fun s -> s) "AdaBasic-req-fail" cps.name);
  let out = Basic_ir.compile_program p in
  (match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure
        (Printf.sprintf
           "basic_ir fail: expected artifacts for reject program; diags=[%s]"
           diags)
  | Some arts ->
      assert_bool "basic_ir fail: uplc non-empty"
        (String.length arts.uplc_text > 0));
  assert_bool "basic_ir fail: no Error diagnostics from compiler"
    (not (Diagnostic.has_error out.diagnostics))

let suite =
  "adabasic"
  >::: [
         "compile_smoke → artifacts Some, no Error" >:: test_compile_smoke_artifacts;
         "smoke_program name/params" >:: test_smoke_program_is_named;
         "basic_ir REQUIRE x>0 (x=5) accept" >:: test_basic_ir_require_positive_ok;
         "basic_ir REQUIRE x>0 (x=0) reject" >:: test_basic_ir_require_positive_fail;
       ]

let () = run_test_tt_main suite
