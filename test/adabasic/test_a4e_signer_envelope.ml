(* A4c/A4d artifact + teaching-cost envelopes.

   CABOL_REQUIRE_PLUC=1 (adversarial review S7, 2026-08-22): when set, the
   pluc evidence axes (flat bytes, double-CBOR, measured cost) are REQUIRED
   — a missing pluc fails the tests instead of degrading them to
   unavailable-assertions, so pluc-less CI cannot silently self-disable
   cost evidence. Default remains availability-guarded. *)

open OUnit2

open Cabol_adabasic

module Envelope = Basic_signer_envelope
module Eval = Basic_eval
module Sc_fixture = Cabol_kernel.Sc_fixture
module Uplc_ast = Cabol_uplc.Uplc_ast

let a4c_filename = "a4e-a4c.abas"
let a4d_filename = "a4e-a4d.abas"

let a4c_source =
  "CONTRACT A4eSignerPresent\n\
   TARGET Cardano.PlutusV3\n\
   TYPE Signers AS LIST OF PaymentKeyHash MAX 8\n\
   VALIDATOR Authorize SPENDING\n\
   PARAMETER TxSigners AS Signers\n\
   PARAMETER RequiredSigner AS PaymentKeyHash\n\
   REQUIRE SIGNER_PRESENT(TxSigners, RequiredSigner)\n\
   ACCEPT\n\
   END VALIDATOR\n\
   END CONTRACT\n"

let a4d_source =
  "CONTRACT A4eFc03\n\
   TARGET Cardano.PlutusV3\n\
   TYPE Signers AS LIST OF PaymentKeyHash MAX 8\n\
   VALIDATOR Authorize SPENDING\n\
   PARAMETER TxSigners AS Signers\n\
   PARAMETER SignerA AS PaymentKeyHash\n\
   PARAMETER SignerB AS PaymentKeyHash\n\
   PARAMETER SignerC AS PaymentKeyHash\n\
   REQUIRE (SIGNER_PRESENT(TxSigners, SignerA) AND SIGNER_PRESENT(TxSigners, SignerB)) OR (SIGNER_PRESENT(TxSigners, SignerA) AND SIGNER_PRESENT(TxSigners, SignerC)) OR (SIGNER_PRESENT(TxSigners, SignerB) AND SIGNER_PRESENT(TxSigners, SignerC))\n\
   ACCEPT\n\
   END VALIDATOR\n\
   END CONTRACT\n"

let signer bytes = Eval.PaymentKeyHash bytes

let signers elements =
  Eval.List
    { type_name = "Signers";
      elements = List.map signer elements;
      max_size = Z.of_int 8 }

let spending_context signatories : Uplc_ast.data =
  Sc_fixture.to_script_context_data ~signatories
    (Sc_fixture.Spending
       { tx_id = "a4e-tx";
         out_index = 0;
         redeemer_int = 0;
         deadline_posix_ms = 1_000;
         lovelace_have = 10;
         lovelace_need = 1;
         datum_beneficiary = "a4e-beneficiary" })

let a = "A\000\255"
let b = "B\255\000"
let c = "C\000C"
let binary_decoy = "\000\255"

let measure ~flagship ~filename ~source ~arguments ~context () =
  match
    Envelope.measure_source ~flagship ~filename ~source ~arguments ~context ()
  with
  | Ok envelope -> envelope
  | Error error -> assert_failure (Envelope.error_to_string error)

let a4c_accept () =
  let tx_signers = [ binary_decoy; a; a; "ordinary-decoy" ] in
  measure ~flagship:Envelope.A4c_signer_present ~filename:a4c_filename
    ~source:a4c_source
    ~arguments:[ signers tx_signers; signer a ]
    ~context:(spending_context tx_signers) ()

let a4c_reject () =
  let tx_signers = [ binary_decoy; "ordinary-decoy" ] in
  measure ~flagship:Envelope.A4c_signer_present ~filename:a4c_filename
    ~source:a4c_source
    ~arguments:[ signers tx_signers; signer a ]
    ~context:(spending_context tx_signers) ()

let a4d_accept () =
  let tx_signers = [ "ordinary-decoy"; b; a; a ] in
  measure ~flagship:Envelope.A4d_fc03 ~filename:a4d_filename ~source:a4d_source
    ~arguments:[ signers tx_signers; signer a; signer b; signer c ]
    ~context:(spending_context [ a; b ]) ()

let a4d_reject () =
  let tx_signers = [ a ] in
  measure ~flagship:Envelope.A4d_fc03 ~filename:a4d_filename ~source:a4d_source
    ~arguments:[ signers tx_signers; signer a; signer b; signer c ]
    ~context:(spending_context [ a ]) ()

(* CABOL_REQUIRE_PLUC=1 (adversarial review S7, 2026-08-22): when set, the
   pluc axes (flat bytes, double-CBOR, measured cost) must be AVAILABLE —
   an unavailable pluc degrades the cost assertions to failure instead of
   skipping them, so pluc-less CI cannot silently self-disable cost
   evidence. Default stays availability-guarded. *)
let pluc_required () =
  match Sys.getenv_opt "CABOL_REQUIRE_PLUC" with
  | Some ("1" | "true" | "yes") -> true
  | _ -> false

let pluc_available envelope =
  match envelope.Envelope.flat_uplc_bytes, envelope.Envelope.execution_cost with
  | Envelope.Available _, _ -> true
  | Envelope.Unavailable reason, Envelope.Cost_unavailable _ ->
      if pluc_required () then
        assert_failure
          (Printf.sprintf
             "CABOL_REQUIRE_PLUC=1 is set but pluc evidence is unavailable: %s"
             reason);
      false
  | Envelope.Unavailable _, Envelope.Measured _ ->
      assert_failure "cost was measured while flat encoding was unavailable"

let availability_value label = function
  | Envelope.Available value -> value
  | Envelope.Unavailable reason ->
      assert_failure (label ^ ": unavailable: " ^ reason)

let assert_positive_availability label value =
  assert_bool (label ^ ": expected positive byte count")
    (availability_value label value > 0)

let assert_unavailable label = function
  | Envelope.Unavailable reason ->
      assert_bool (label ^ ": unavailable reason is non-empty")
        (String.trim reason <> "")
  | Envelope.Available value ->
      assert_failure
        (Printf.sprintf "%s: unexpectedly available (%d)" label value)

let assert_honesty envelope =
  let honesty = envelope.Envelope.honesty in
  assert_equal true honesty.actual_script_context_data_supplied;
  assert_equal true honesty.fixture_signer_values_embedded;
  assert_equal false honesty.live_context_signer_decode;
  assert_equal false honesty.general_n_of_m;
  assert_equal false honesty.deployment_cost_model_pin;
  assert_bool "cost-model label names teaching pluc"
    (String.length honesty.deployment_cost_model_label > 0
     && String.contains honesty.deployment_cost_model_label 'p');
  assert_bool "context limitation is explicit"
    (String.length honesty.residual_context_limitation > 0);
  assert_equal 5 (List.length honesty.limitations)

let assert_common_artifacts label (envelope : Envelope.t) =
  assert_equal (Envelope.flagship_label envelope.flagship)
    envelope.flagship_label;
  assert_equal Cabol_backend.Backend_artifacts.Fixture_residual
    envelope.residual_mode;
  assert_bool (label ^ ": fingerprint is non-empty")
    (String.length envelope.build_fingerprint > 0);
  assert_bool (label ^ ": pretty text uses byte length")
    (envelope.uplc_pretty_text_bytes > 0);
  assert_positive_availability (label ^ " compact")
    envelope.uplc_compact_text_bytes;
  assert_positive_availability (label ^ " source map")
    envelope.source_map_json_bytes;
  assert_honesty envelope

let assert_cost_positive label = function
  | Envelope.Measured cost ->
      Printf.printf "%s: cpu=%d memory=%d\n" label cost.cpu cost.memory;
      assert_bool (label ^ ": cpu positive") (cost.cpu > 0);
      assert_bool (label ^ ": memory positive") (cost.memory > 0)
  | Envelope.Cost_unavailable reason ->
      assert_failure (label ^ ": expected measured cost: " ^ reason)

let assert_cost_unavailable label = function
  | Envelope.Cost_unavailable reason ->
      assert_bool (label ^ ": unavailable reason is non-empty")
        (String.trim reason <> "")
  | Envelope.Measured cost ->
      assert_failure
        (Printf.sprintf "%s: unexpectedly measured cpu=%d memory=%d" label
           cost.cpu cost.memory)

let assert_pluc_axes label ~expect_cost (envelope : Envelope.t) =
  if pluc_available envelope then (
    assert_positive_availability (label ^ " flat") envelope.flat_uplc_bytes;
    assert_positive_availability (label ^ " double-CBOR")
      envelope.double_cbor_bytes;
    if expect_cost then assert_cost_positive (label ^ " cost") envelope.execution_cost
    else assert_cost_unavailable (label ^ " cost") envelope.execution_cost)
  else (
    assert_unavailable (label ^ " flat") envelope.flat_uplc_bytes;
    assert_unavailable (label ^ " double-CBOR") envelope.double_cbor_bytes;
    assert_cost_unavailable (label ^ " cost") envelope.execution_cost)

let test_a4c_accept _ =
  let envelope = a4c_accept () in
  assert_equal Envelope.A4c_signer_present envelope.flagship;
  assert_equal Envelope.Unit_success envelope.runtime_verdict;
  assert_common_artifacts "A4c accept" envelope;
  assert_pluc_axes "A4c accept" ~expect_cost:true envelope

let test_a4c_reject _ =
  let envelope = a4c_reject () in
  assert_common_artifacts "A4c reject" envelope;
  (match envelope.runtime_verdict with
   | Envelope.Real_failure _ -> ()
   | Envelope.Unit_success -> assert_failure "A4c reject unexpectedly accepted"
   | Envelope.Unsupported message ->
       assert_failure ("A4c reject unsupported: " ^ message));
  (match envelope.execution_cost with
   | Envelope.Cost_unavailable reason ->
       assert_bool "A4c reject cost unavailable reason"
         (String.trim reason <> "")
   | Envelope.Measured _ -> assert_failure "A4c reject cost was fabricated");
  assert_pluc_axes "A4c reject" ~expect_cost:false envelope

let test_a4d_accept _ =
  let envelope = a4d_accept () in
  assert_equal Envelope.A4d_fc03 envelope.flagship;
  assert_equal Envelope.Unit_success envelope.runtime_verdict;
  assert_common_artifacts "A4d accept" envelope;
  assert_pluc_axes "A4d accept" ~expect_cost:true envelope

let test_a4d_reject _ =
  let envelope = a4d_reject () in
  assert_common_artifacts "A4d reject" envelope;
  (match envelope.runtime_verdict with
   | Envelope.Real_failure _ -> ()
   | Envelope.Unit_success -> assert_failure "A4d reject unexpectedly accepted"
   | Envelope.Unsupported message ->
       assert_failure ("A4d reject unsupported: " ^ message));
  (match envelope.execution_cost with
   | Envelope.Cost_unavailable reason ->
       assert_bool "A4d reject cost unavailable reason"
         (String.trim reason <> "")
   | Envelope.Measured _ -> assert_failure "A4d reject cost was fabricated");
  assert_pluc_axes "A4d reject" ~expect_cost:false envelope

type baseline = {
  pretty : int;
  compact : int;
  flat : int;
  double_cbor : int;
  source_map : int;
}

let a4c_baseline =
  { pretty = 4636; compact = 3502; flat = 220; double_cbor = 224;
    source_map = 3083 }

let a4d_baseline =
  { pretty = 14046; compact = 10024; flat = 716; double_cbor = 722;
    source_map = 7499 }

let a4c_ceiling =
  { pretty = 6000; compact = 5000; flat = 1000; double_cbor = 1000;
    source_map = 5000 }

let a4d_ceiling =
  { pretty = 20000; compact = 15000; flat = 2000; double_cbor = 2200;
    source_map = 12000 }

let assert_baseline label expected (envelope : Envelope.t) =
  if expected.pretty <> 0 then (
    assert_equal ~msg:(label ^ " pretty baseline") expected.pretty
      envelope.uplc_pretty_text_bytes;
    assert_equal ~msg:(label ^ " compact baseline") expected.compact
      (availability_value (label ^ " compact") envelope.uplc_compact_text_bytes);
    assert_equal ~msg:(label ^ " source-map baseline") expected.source_map
      (availability_value (label ^ " source map") envelope.source_map_json_bytes);
    if pluc_available envelope then (
      assert_equal ~msg:(label ^ " flat baseline") expected.flat
        (availability_value (label ^ " flat") envelope.flat_uplc_bytes);
      assert_equal ~msg:(label ^ " double-CBOR baseline") expected.double_cbor
        (availability_value (label ^ " double-CBOR") envelope.double_cbor_bytes)))

let assert_ceiling label ceiling (envelope : Envelope.t) =
  let assert_at_most axis value maximum =
    assert_bool (label ^ " " ^ axis ^ " ceiling") (value <= maximum)
  in
  assert_at_most "pretty" envelope.uplc_pretty_text_bytes ceiling.pretty;
  assert_at_most "compact"
    (availability_value (label ^ " compact") envelope.uplc_compact_text_bytes)
    ceiling.compact;
  assert_at_most "source-map"
    (availability_value (label ^ " source map") envelope.source_map_json_bytes)
    ceiling.source_map;
  if pluc_available envelope then (
    assert_at_most "flat"
      (availability_value (label ^ " flat") envelope.flat_uplc_bytes)
      ceiling.flat;
    assert_at_most "double-CBOR"
      (availability_value (label ^ " double-CBOR") envelope.double_cbor_bytes)
      ceiling.double_cbor)

let test_exact_sizes_and_ceilings _ =
  let a4c = a4c_accept () in
  let a4d = a4d_accept () in
  Printf.printf
    "A4e baselines: A4c pretty=%d compact=%d flat=%s double=%s map=%d; A4d pretty=%d compact=%d flat=%s double=%s map=%d\n"
    a4c.uplc_pretty_text_bytes
    (availability_value "A4c compact" a4c.uplc_compact_text_bytes)
    (match a4c.flat_uplc_bytes with
     | Envelope.Available n -> string_of_int n
     | Envelope.Unavailable reason -> "unavailable:" ^ reason)
    (match a4c.double_cbor_bytes with
     | Envelope.Available n -> string_of_int n
     | Envelope.Unavailable reason -> "unavailable:" ^ reason)
    (availability_value "A4c source map" a4c.source_map_json_bytes)
    a4d.uplc_pretty_text_bytes
    (availability_value "A4d compact" a4d.uplc_compact_text_bytes)
    (match a4d.flat_uplc_bytes with
     | Envelope.Available n -> string_of_int n
     | Envelope.Unavailable reason -> "unavailable:" ^ reason)
    (match a4d.double_cbor_bytes with
     | Envelope.Available n -> string_of_int n
     | Envelope.Unavailable reason -> "unavailable:" ^ reason)
    (availability_value "A4d source map" a4d.source_map_json_bytes);
  assert_baseline "A4c" a4c_baseline a4c;
  assert_baseline "A4d" a4d_baseline a4d;
  assert_ceiling "A4c" a4c_ceiling a4c;
  assert_ceiling "A4d" a4d_ceiling a4d

let test_determinism_and_relative_size _ =
  let first = a4d_accept () in
  let second = a4d_accept () in
  assert_equal first second;
  let a4c = a4c_accept () in
  assert_bool "A4d materially larger pretty artifact"
    (first.uplc_pretty_text_bytes > a4c.uplc_pretty_text_bytes);
  let compare_available axis left right =
    match left, right with
    | Envelope.Available l, Envelope.Available r ->
        assert_bool ("A4d materially larger " ^ axis) (l > r)
    | _ -> ()
  in
  compare_available "compact artifact" first.uplc_compact_text_bytes
    a4c.uplc_compact_text_bytes;
  compare_available "flat artifact" first.flat_uplc_bytes a4c.flat_uplc_bytes;
  compare_available "double-CBOR artifact" first.double_cbor_bytes
    a4c.double_cbor_bytes;
  compare_available "source-map artifact" first.source_map_json_bytes
    a4c.source_map_json_bytes

let test_double_cbor_is_not_hex_length _ =
  let envelope = a4c_accept () in
  match envelope.flat_uplc_bytes, envelope.double_cbor_bytes with
  | Envelope.Available flat, Envelope.Available double_cbor ->
      assert_bool "double-CBOR is byte length, not flat hex-character length"
        (double_cbor < flat * 2);
      assert_bool "double-CBOR is larger than real flat bytes"
        (double_cbor > flat)
  | Envelope.Unavailable _, Envelope.Unavailable _ -> ()
  | _ -> assert_failure "flat and double-CBOR availability diverged"

let test_cost_line_valid _ =
  match Envelope.parse_cost_line "({cpu: 16100 | mem: 200})" with
  | Some { cpu = 16100; memory = 200 } -> ()
  | Some cost ->
      assert_failure
        (Printf.sprintf "unexpected cost cpu=%d memory=%d" cost.cpu cost.memory)
  | None -> assert_failure "valid pluc cost line was rejected"

let test_cost_line_invalid _ =
  let overflow = string_of_int max_int ^ "0" in
  let invalid_lines =
    [ "({cpu: 12junk | mem: 3})";
      "({cpu: 12 | mem: 3junk})";
      "({cpu: 0 | mem: 3})";
      "({cpu: 12 | mem: 0})";
      "({cpu: -12 | mem: 3})";
      "({cpu: 12 | mem: -3})";
      "({cpu: " ^ overflow ^ " | mem: 3})";
      "({cpu: 12 mem: 3})";
      "({cpu: 12 |})";
      "cpu: 12 and mem: 3";
      "diagnostic ({cpu: 12 | mem: 3}) suffix" ]
  in
  List.iter
    (fun line ->
      assert_equal ~msg:("accepted invalid cost line: " ^ line) None
        (Envelope.parse_cost_line line))
    invalid_lines

let suite =
  "a4e-signer-envelope" >::: [
    "a4c accept" >:: test_a4c_accept;
    "a4c reject" >:: test_a4c_reject;
    "a4d accept" >:: test_a4d_accept;
    "a4d reject" >:: test_a4d_reject;
    "exact sizes and ceilings" >:: test_exact_sizes_and_ceilings;
    "determinism and relative size" >:: test_determinism_and_relative_size;
    "double-CBOR uses bytes" >:: test_double_cbor_is_not_hex_length;
    "cost line valid" >:: test_cost_line_valid;
    "cost line invalid" >:: test_cost_line_invalid;
  ]

let () = run_test_tt_main suite
