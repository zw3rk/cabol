open OUnit2
open Cabol_backend

module Decoder = Cabol_kernel.Plutus_data_cbor

let fixture_dirs =
  [ "test/kernel/fixtures/ox-d04-live-chain";
    "../kernel/fixtures/ox-d04-live-chain" ]

let read_file path =
  let channel = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in channel)
    (fun () -> really_input_string channel (in_channel_length channel))

let fixture_path name =
  match
    List.find_opt Sys.file_exists
      (List.map (fun directory -> Filename.concat directory name) fixture_dirs)
  with
  | Some path -> path
  | None -> assert_failure ("live-chain fixture is absent: " ^ name)

let decode_fixture name =
  match Decoder.decode_hex (String.trim (read_file (fixture_path name))) with
  | Ok context -> context
  | Error error ->
      assert_failure
        (Printf.sprintf "%s: %s" name (Decoder.error_to_string error))

let string_of_hex value =
  match Decoder.bytes_of_hex value with
  | Ok bytes -> Bytes.to_string bytes
  | Error error -> assert_failure (Decoder.error_to_string error)

let assert_success label (_, verdict) =
  assert_bool
    (Printf.sprintf "%s: expected unit success, got %s" label
       (Eval_reference.string_of_outcome verdict))
    (Eval_reference.is_unit_success verdict)

let assert_failure_verdict label (_, verdict) =
  assert_bool
    (Printf.sprintf "%s: expected failure, got %s" label
       (Eval_reference.string_of_outcome verdict))
    (Eval_reference.is_failure verdict)

let test_a4d04d_residual_verdicts _ctxt =
  let context = decode_fixture "a4d04d-spending-0.cborhex" in
  let signer =
    string_of_hex
      "d767c6f96cdeb1d8ae3f129f4822aa9c58c62570af3b79114dba5951"
  in
  let absent = String.make 28 '\000' in
  assert_success "certified signer"
    (Residual_sc_pred.eval_signer_member ~pkh:signer context);
  assert_failure_verdict "absent signer"
    (Residual_sc_pred.eval_signer_member ~pkh:absent context);
  assert_success "exact effective lower bound"
    (Residual_sc_pred.eval_validity_lower_ok ~deadline:1_788_271_252_000
       context);
  assert_failure_verdict "one millisecond before deadline"
    (Residual_sc_pred.eval_validity_lower_ok ~deadline:1_788_271_252_001
       context);
  assert_success "exact public-key output value"
    (Residual_sc_pred.eval_value_paid_to_ge ~addr:signer ~need:2_464_377
       context);
  assert_failure_verdict "one lovelace above public-key output value"
    (Residual_sc_pred.eval_value_paid_to_ge ~addr:signer ~need:2_464_378
       context)

let test_e9b92d_residual_verdicts _ctxt =
  let context = decode_fixture "e9b92d-spending-1.cborhex" in
  let recipient =
    string_of_hex
      "eae2c3232a201a20d10b3e8aad858f11306ff86ec785015e6f6747d0"
  in
  assert_failure_verdict "empty signatory set"
    (Residual_sc_pred.eval_signer_member ~pkh:recipient context);
  assert_failure_verdict "negative-infinite validity lower bound"
    (Residual_sc_pred.eval_validity_lower_ok ~deadline:min_int context);
  assert_success "rich transaction exact output value"
    (Residual_sc_pred.eval_value_paid_to_ge ~addr:recipient
       ~need:2_404_178_765 context);
  assert_failure_verdict "rich transaction output threshold plus one"
    (Residual_sc_pred.eval_value_paid_to_ge ~addr:recipient
       ~need:2_404_178_766 context)

let suite =
  "OX-D04 live-chain residual verdicts"
  >::: [ "a4d04d spending" >:: test_a4d04d_residual_verdicts;
         "e9b92d spending" >:: test_e9b92d_residual_verdicts ]

let () = run_test_tt_main suite
