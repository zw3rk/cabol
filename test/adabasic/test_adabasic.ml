(** AdaBasic smoke tests (Gate 4 prototype).

    Asserts the prototype package can produce UPLC artifacts via
    [Adabasic.compile_smoke] with no Error-severity diagnostics. *)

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

let suite =
  "adabasic"
  >::: [
         "compile_smoke → artifacts Some, no Error" >:: test_compile_smoke_artifacts;
         "smoke_program name/params" >:: test_smoke_program_is_named;
       ]

let () = run_test_tt_main suite
