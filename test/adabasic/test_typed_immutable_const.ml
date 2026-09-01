(* Canonical typed PaymentKeyHash CONST on the public AdaBasic APIs.

   CONTRACT source names Ben with [CONST Ben AS PaymentKeyHash = "<56-hex>"].
   REQUIRE TRANSACTION_SIGNED_BY(Ben) then compile and evaluate through
   [Adabasic_canonical_cli]. The matching Ben signer succeeds; a different
   signer fails. Bare untyped [CONST Raw] with the same hex must not silently
   serve as PaymentKeyHash. *)

open OUnit2

module Cli = Cabol_adabasic.Adabasic_canonical_cli
module Check = Cabol_adabasic.Basic_check
module Core = Cabol_adabasic.Basic_core
module Syntax = Cabol_adabasic.Syntax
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

let standalone_untyped_raw_source =
  String.concat "\n"
    [ "CONTRACT RawConst";
      "TARGET Cardano.PlutusV3";
      "VALIDATOR Main SPENDING";
      "CONST Raw = \"" ^ ben_hex ^ "\"";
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

let checked_contract ~filename source =
  match Check.check_source ~filename source with
  | Ok contract -> contract
  | Error error ->
      assert_failure
        ("expected checked Core; diagnostic=" ^ Check.error_to_string error)

let only_validator (contract : Core.contract) =
  match contract.validators with
  | [ validator ] -> validator
  | validators ->
      assert_failure
        (Printf.sprintf "expected one validator, got %d" (List.length validators))

let test_checked_core_keeps_nominal_and_raw_literals _ =
  let typed = checked_contract ~filename:"typed-core.abas" typed_source in
  (match (only_validator typed).body with
   | { Core.node = Core.Bind (binding, value); _ } :: _ ->
       assert_equal Core.Const binding.kind;
       assert_equal Core.PaymentKeyHash binding.typ;
       (match value.Core.node with
        | Core.Keyhash bytes -> assert_equal ben_signer (Bytes.to_string bytes)
        | _ -> assert_failure "typed PaymentKeyHash CONST did not keep Keyhash")
   | _ -> assert_failure "typed PaymentKeyHash CONST did not keep Core Bind");
  let raw =
    checked_contract ~filename:"raw-core.abas" standalone_untyped_raw_source
  in
  match (only_validator raw).body with
  | { Core.node = Core.Bind (binding, value); _ } :: _ ->
      assert_equal Core.Const binding.kind;
      assert_equal Core.ByteString binding.typ;
      (match value.Core.node with
       | Core.Bytes_literal bytes ->
           assert_equal ben_hex (Bytes.to_string bytes)
       | _ -> assert_failure "untyped quoted CONST did not keep Bytes_literal")
  | _ -> assert_failure "untyped quoted CONST did not keep Core Bind"

let malformed_typed_source literal =
  String.concat "\n"
    [ "CONTRACT BadTypedConst";
      "TARGET Cardano.PlutusV3";
      "VALIDATOR Main SPENDING";
      "CONST Bad AS PaymentKeyHash = \"" ^ literal ^ "\"";
      "ACCEPT";
      "END VALIDATOR";
      "END CONTRACT";
      "" ]

let assert_located_typed_failure literal =
  match
    Check.check_source ~filename:"bad-typed.abas"
      (malformed_typed_source literal)
  with
  | Ok _ -> assert_failure ("malformed typed keyhash checked: " ^ literal)
  | Error error ->
      assert_equal ~msg:"initializer diagnostic line" 4 error.span.start.line;
      assert_equal ~msg:"initializer diagnostic filename" "bad-typed.abas"
        error.span.start.filename

let test_typed_keyhash_literal_shape_failures _ =
  assert_located_typed_failure (String.make 55 'a');
  assert_located_typed_failure (String.make 55 'a' ^ "z");
  assert_located_typed_failure (String.make 58 'a')

let test_formatter_roundtrip_preserves_typed_const _ =
  match Cli.format_source ~filename:"typed-format.abas" typed_source with
  | Error error -> assert_failure (Syntax.error_to_string error)
  | Ok formatted ->
      assert_bool "formatter preserves typed CONST"
        (String.contains formatted '='
         && String.split_on_char '\n' formatted
            |> List.exists
                 (String.equal
                    ("  CONST Ben AS PaymentKeyHash = \"" ^ ben_hex ^ "\"")));
      (match Cli.format_source ~filename:"typed-format-2.abas" formatted with
       | Error error -> assert_failure (Syntax.error_to_string error)
       | Ok formatted_again -> assert_equal formatted formatted_again)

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
         >:: test_untyped_raw_cannot_silently_serve_as_payment_keyhash;
         "checked Core distinguishes typed keyhash and raw bytes"
         >:: test_checked_core_keeps_nominal_and_raw_literals;
         "typed PaymentKeyHash rejects malformed quoted literals"
         >:: test_typed_keyhash_literal_shape_failures;
         "formatter roundtrip preserves typed CONST"
         >:: test_formatter_roundtrip_preserves_typed_const ]

let () = run_test_tt_main suite
