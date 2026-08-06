(** PasCard smoke tests (Wave 4 Gate 3).

    Asserts the product-track package can produce UPLC artifacts via
    [Pascard.compile_smoke] with no Error-severity diagnostics. *)

open OUnit2
open Cabol_backend
open Cabol_pascard

let test_compile_smoke_artifacts _ =
  let out = Pascard.compile_smoke () in
  (match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure
        (Printf.sprintf
           "pascard smoke: expected Some artifacts, got None; diags=[%s]" diags)
  | Some arts ->
      assert_bool "pascard smoke: uplc_text non-empty"
        (String.length arts.uplc_text > 0));
  assert_bool "pascard smoke: no Error diagnostics"
    (not (Diagnostic.has_error out.diagnostics))

let test_smoke_program_is_named _ =
  let prog = Pascard.smoke_program () in
  assert_equal ~printer:(fun s -> s) "PasCard-smoke" prog.name;
  assert_equal ~msg:"smoke param" [ "ctx" ] prog.params

let suite =
  "pascard"
  >::: [
         "compile_smoke → artifacts Some, no Error" >:: test_compile_smoke_artifacts;
         "smoke_program name/params" >:: test_smoke_program_is_named;
       ]

let () = run_test_tt_main suite
