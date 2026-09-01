(* RED: canonical typed PaymentKeyHash CONST on the public AdaBasic APIs.

   CONTRACT source names Ben with [CONST Ben AS PaymentKeyHash = "<56-hex>"].
   REQUIRE TRANSACTION_SIGNED_BY(Ben) then compile and evaluate through
   [Adabasic_canonical_cli]. The matching Ben signer succeeds; a different
   signer fails. Bare untyped [CONST Raw] with the same hex must not silently
   serve as PaymentKeyHash. *)

open OUnit2

module Cli = Cabol_adabasic.Adabasic_canonical_cli
module Arts = Cabol_backend.Backend_artifacts
module Compile = Cabol_backend.Compile
module Diagnostic = Cabol_backend.Diagnostic
module Eval_reference = Cabol_backend.Eval_reference

let ben_hex = "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b"
let other_hex = "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0c"

let decode_hex hex =
  assert_bool ("expected 56-hex, got " ^ hex) (String.length hex = 56);
  Bytes.to_string
    (Bytes.init 28 (fun i ->
         Char.chr (int_of_string ("0x" ^ String.sub hex (2 * i) 2))))

let ben_signer = decode_hex ben_hex
let other_signer = decode_hex other_hex

let typed_source =
  String.concat "\n"
    [ "CONTRACT TypedConst";
      "TARGET Cardano.PlutusV3";
      "VALIDATOR Main SPENDING";
      "CONST Ben AS PaymentKeyHash = \"" ^ ben_hex ^ "\"";
      "REQUIRE TRANSACTION_SIGNED_BY(Ben)";
      "ACCEPT";
      "END VALIDATOR";
      "END CONTRACT";
      "" ]

let untyped_raw_source =
  String.concat "\n"
    [ "CONTRACT TypedConst";
      "TARGET Cardano.PlutusV3";
      "VALIDATOR Main SPENDING";
      "CONST Raw = \"" ^ ben_hex ^ "\"";
      "REQUIRE TRANSACTION_SIGNED_BY(Raw)";
      "ACCEPT";
      "END VALIDATOR";
      "END CONTRACT";
      "" ]

let compile ~filename source = Cli.compile_source ~filename source

let eval ~filename source signatories =
  Cli.eval_source ~filename source
    { Cli.eval_signatories = signatories; eval_validity_lower = 0 }

let diagnostic_text outcome =
  String.concat "; " (List.map Diagnostic.to_string outcome.Compile.diagnostics)

let assert_compiles ~filename source =
  let outcome = compile ~filename source in
  match outcome.Compile.artifacts with
  | Some arts when not (Diagnostic.has_error outcome.diagnostics) ->
      assert_bool "compiled UPLC is non-empty"
        (String.length arts.Arts.uplc_text > 0);
      arts
  | _ ->
      assert_failure
        ("expected compile artifacts; diags=[" ^ diagnostic_text outcome ^ "]")

let assert_unit_success label = function
  | Ok outcome ->
      assert_bool
        (Printf.sprintf "%s: expected unit success, got %s" label
           (Eval_reference.string_of_outcome outcome))
        (Eval_reference.is_unit_success outcome)
  | Error message -> assert_failure (label ^ ": eval compile route: " ^ message)

let assert_eval_failure label = function
  | Ok outcome ->
      assert_bool
        (Printf.sprintf "%s: expected CEK failure, got %s" label
           (Eval_reference.string_of_outcome outcome))
        (Eval_reference.is_failure outcome)
  | Error message -> assert_failure (label ^ ": eval compile route: " ^ message)

let test_typed_ben_signer_succeeds_other_fails _ =
  ignore (assert_compiles ~filename:"typed-const.abas" typed_source);
  assert_unit_success "Ben signer"
    (eval ~filename:"typed-const.abas" typed_source [ ben_signer ]);
  assert_eval_failure "different signer"
    (eval ~filename:"typed-const.abas" typed_source [ other_signer ])

let test_untyped_raw_cannot_silently_serve_as_payment_keyhash _ =
  let filename = "untyped-raw.abas" in
  let outcome = compile ~filename untyped_raw_source in
  let compiled_as_pkh =
    match outcome.Compile.artifacts with
    | Some _ when not (Diagnostic.has_error outcome.diagnostics) -> true
    | _ -> false
  in
  (match eval ~filename untyped_raw_source [ ben_signer ] with
   | Ok result when Eval_reference.is_unit_success result ->
       assert_failure
         "bare untyped CONST Raw silently served as PaymentKeyHash"
   | Ok _ | Error _ -> ());
  assert_bool
    "bare untyped CONST Raw must not compile as PaymentKeyHash"
    (not compiled_as_pkh)

let suite =
  "typed-immutable-const"
  >::: [ "CONST Ben AS PaymentKeyHash: Ben signer succeeds, other fails"
         >:: test_typed_ben_signer_succeeds_other_fails;
         "untyped CONST Raw cannot silently serve as PaymentKeyHash"
         >:: test_untyped_raw_cannot_silently_serve_as_payment_keyhash ]

let () = run_test_tt_main suite
