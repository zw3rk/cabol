(** PasCard smoke + host-AST tests (Wave 4 Gate 3).

    Asserts the product-track package can produce UPLC artifacts via
    [Pascard.compile_smoke] / [Pascard.compile_program] with no
    Error-severity diagnostics (except intentional lower failures). *)

open OUnit2
open Cabol_backend
open Cabol_pascard

let contains_substr hay needle =
  let n = String.length needle in
  let len = String.length hay in
  let rec loop i =
    if i + n > len then false
    else if String.sub hay i n = needle then true
    else loop (i + 1)
  in
  loop 0

let assert_artifacts_ok ~label (out : Compile.compile_outcome) =
  (match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure
        (Printf.sprintf "%s: expected Some artifacts, got None; diags=[%s]"
           label diags)
  | Some arts ->
      assert_bool
        (Printf.sprintf "%s: uplc_text non-empty" label)
        (String.length arts.uplc_text > 0));
  assert_bool
    (Printf.sprintf "%s: no Error diagnostics" label)
    (not (Diagnostic.has_error out.diagnostics))

let test_compile_smoke_artifacts _ =
  let out = Pascard.compile_smoke () in
  assert_artifacts_ok ~label:"pascard smoke" out

let test_smoke_program_is_named _ =
  let prog = Pascard.smoke_program () in
  assert_equal ~printer:(fun s -> s) "PasCard-smoke" prog.name;
  assert_equal ~msg:"smoke param" [ "ctx" ] prog.params

let test_always_accept_ast _ =
  let out = Pascard.compile_program (Pascard.always_accept_ast ()) in
  assert_artifacts_ok ~label:"always_accept_ast" out

let test_always_reject_ast _ =
  (* Reject → TError; compile_from_cps still produces UPLC with an error
     term (runtime failure), not a compile Error diagnostic. *)
  let out = Pascard.compile_program (Pascard.always_reject_ast ()) in
  assert_artifacts_ok ~label:"always_reject_ast" out;
  match out.artifacts with
  | None -> assert_failure "always_reject_ast: unreachable None after ok assert"
  | Some arts ->
      (* UPLC pretty-printer emits "(error)" for Error terms. *)
      assert_bool "always_reject_ast: uplc contains error-ish term"
        (contains_substr (String.lowercase_ascii arts.uplc_text) "error")

let test_if_true_accept_ast _ =
  let out = Pascard.compile_program (Pascard.if_true_accept_ast ()) in
  assert_artifacts_ok ~label:"if_true_accept_ast" out

let test_compile_program_determinism _ =
  let prog = Pascard.always_accept_ast () in
  let a = Pascard.compile_program prog in
  let b = Pascard.compile_program prog in
  assert_artifacts_ok ~label:"determinism A" a;
  assert_artifacts_ok ~label:"determinism B" b;
  match (a.artifacts, b.artifacts) with
  | Some aa, Some bb ->
      assert_equal ~printer:(fun s -> s) ~msg:"uplc_text identical" aa.uplc_text
        bb.uplc_text
  | _ -> assert_failure "determinism: missing artifacts"

let test_lower_accept_shape _ =
  match Pascard.Lower.to_cps (Pascard.always_accept_ast ()) with
  | Error msg -> assert_failure ("lower accept: " ^ msg)
  | Ok cps ->
      assert_equal ~printer:(fun s -> s) "PasCard-accept" cps.name;
      assert_equal [ "ctx" ] cps.params;
      (match cps.body with
      | Cabol_cps.Cps_ast.THalt (TValue VUnit) -> ()
      | _ -> assert_failure "lower accept: expected THalt (TValue VUnit)")

let test_lower_reject_shape _ =
  match
    Pascard.Lower.to_cps (Pascard.always_reject_ast ~message:"nope" ())
  with
  | Error msg -> assert_failure ("lower reject: " ^ msg)
  | Ok cps -> (
      match cps.body with
      | Cabol_cps.Cps_ast.TError "nope" -> ()
      | _ -> assert_failure "lower reject: expected TError \"nope\"")

let test_require_true_then_accept _ =
  let out = Pascard.compile_program (Pascard.require_true_then_accept ()) in
  assert_artifacts_ok ~label:"require_true_then_accept" out

let test_require_false_rejects _ =
  let out =
    Pascard.compile_program
      (Pascard.require_false_rejects ~message:"require-false" ())
  in
  assert_artifacts_ok ~label:"require_false_rejects" out;
  match out.artifacts with
  | None -> assert_failure "require_false_rejects: unreachable None"
  | Some arts ->
      assert_bool "require_false_rejects: uplc contains error-ish term"
        (contains_substr (String.lowercase_ascii arts.uplc_text) "error")

let test_lovelace_leq_ok _ =
  let out = Pascard.compile_program (Pascard.lovelace_leq_ok ()) in
  assert_artifacts_ok ~label:"lovelace_leq_ok" out

let test_lovelace_leq_fail _ =
  let out =
    Pascard.compile_program
      (Pascard.lovelace_leq_fail ~message:"lovelace-insufficient" ())
  in
  assert_artifacts_ok ~label:"lovelace_leq_fail" out;
  match out.artifacts with
  | None -> assert_failure "lovelace_leq_fail: unreachable None"
  | Some arts ->
      assert_bool "lovelace_leq_fail: uplc contains error-ish term"
        (contains_substr (String.lowercase_ascii arts.uplc_text) "error")

let test_lower_require_true_shape _ =
  match Pascard.Lower.to_cps (Pascard.require_true_then_accept ()) with
  | Error msg -> assert_failure ("lower require true: " ^ msg)
  | Ok cps -> (
      match cps.body with
      | Cabol_cps.Cps_ast.TIf
          ( TValue (VBool true),
            THalt (TValue VUnit),
            TError "should-not-fail" ) ->
          ()
      | _ ->
          assert_failure
            "lower require true: expected TIf (true, THalt unit, TError)")

let test_lower_require_false_shape _ =
  match
    Pascard.Lower.to_cps
      (Pascard.require_false_rejects ~message:"require-false" ())
  with
  | Error msg -> assert_failure ("lower require false: " ^ msg)
  | Ok cps -> (
      match cps.body with
      | Cabol_cps.Cps_ast.TIf
          (TValue (VBool false), THalt (TValue VUnit), TError "require-false")
        ->
          ()
      | _ ->
          assert_failure
            "lower require false: expected TIf (false, THalt unit, TError)")

let test_lower_lovelace_ok_shape _ =
  match Pascard.Lower.to_cps (Pascard.lovelace_leq_ok ()) with
  | Error msg -> assert_failure ("lower lovelace ok: " ^ msg)
  | Ok cps -> (
      match cps.body with
      | Cabol_cps.Cps_ast.THalt (TValue VUnit) -> ()
      | _ ->
          assert_failure
            "lower lovelace ok: expected host-folded THalt unit (no residual If)")

let test_lower_lovelace_fail_shape _ =
  match
    Pascard.Lower.to_cps
      (Pascard.lovelace_leq_fail ~message:"lovelace-insufficient" ())
  with
  | Error msg -> assert_failure ("lower lovelace fail: " ^ msg)
  | Ok cps -> (
      match cps.body with
      | Cabol_cps.Cps_ast.TError "lovelace-insufficient" -> ()
      | _ ->
          assert_failure
            "lower lovelace fail: expected host-folded TError message")

let test_lower_seq_if_left_errors _ =
  let prog : Pascard.Ast.program =
    {
      name = "PasCard-bad-seq";
      params = [ "ctx" ];
      body =
        Pascard.Ast.Seq
          ( Pascard.Ast.If
              (Pascard.Ast.Bool true, Pascard.Ast.Accept, Pascard.Ast.Accept),
            Pascard.Ast.Accept );
    }
  in
  match Pascard.Lower.to_cps prog with
  | Error msg ->
      assert_bool "seq If left error mentions Seq"
        (contains_substr msg "Seq left")
  | Ok _ -> assert_failure "expected Error for Seq(If, _)"

let suite =
  "pascard"
  >::: [
         "compile_smoke → artifacts Some, no Error"
         >:: test_compile_smoke_artifacts;
         "smoke_program name/params" >:: test_smoke_program_is_named;
         "always_accept_ast → artifacts Some, no Error"
         >:: test_always_accept_ast;
         "always_reject_ast → artifacts Some (TError UPLC)"
         >:: test_always_reject_ast;
         "if_true_accept_ast → succeeds like accept"
         >:: test_if_true_accept_ast;
         "require_true_then_accept → artifacts Some"
         >:: test_require_true_then_accept;
         "require_false_rejects → artifacts Some (TError UPLC)"
         >:: test_require_false_rejects;
         "lovelace_leq_ok → artifacts Some" >:: test_lovelace_leq_ok;
         "lovelace_leq_fail → artifacts Some (TError UPLC)"
         >:: test_lovelace_leq_fail;
         "compile_program determinism (same uplc_text)"
         >:: test_compile_program_determinism;
         "lower accept → THalt unit" >:: test_lower_accept_shape;
         "lower reject → TError" >:: test_lower_reject_shape;
         "lower require true → TIf true/halt/error"
         >:: test_lower_require_true_shape;
         "lower require false → TIf false/halt/error"
         >:: test_lower_require_false_shape;
         "lower lovelace ok → THalt unit (host fold)"
         >:: test_lower_lovelace_ok_shape;
         "lower lovelace fail → TError (host fold)"
         >:: test_lower_lovelace_fail_shape;
         "lower Seq(If,_) → Error" >:: test_lower_seq_if_left_errors;
       ]

let () = run_test_tt_main suite
