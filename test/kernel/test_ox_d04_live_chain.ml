open OUnit2

module Data = Cabol_uplc.Uplc_ast
module Decoder = Cabol_kernel.Plutus_data_cbor
module P = Cabol_common.Plutus_v3

let fixture_dir = "fixtures/ox-d04-live-chain"

let fixtures =
  [ ("a4d04d-spending-0.cborhex", P.ScriptInfo.spending_tag);
    ("e9b92d-spending-1.cborhex", P.ScriptInfo.spending_tag);
    ("e9b92d-minting-0.cborhex", P.ScriptInfo.minting_tag);
    ("e9b92d-minting-1.cborhex", P.ScriptInfo.minting_tag);
    ("e9b92d-rewarding-0.cborhex", P.ScriptInfo.rewarding_tag) ]

let read_file path =
  let channel = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in channel)
    (fun () -> really_input_string channel (in_channel_length channel))

let fixture_hex name =
  String.trim (read_file (Filename.concat fixture_dir name))

let decode_fixture name =
  match Decoder.decode_hex (fixture_hex name) with
  | Ok data -> data
  | Error error ->
      assert_failure
        (Printf.sprintf "%s: %s" name (Decoder.error_to_string error))

let field fields index label =
  match List.nth_opt fields index with
  | Some value -> value
  | None -> assert_failure (Printf.sprintf "missing TxInfo.%s" label)

let assert_list label = function
  | Data.DataList _ -> ()
  | _ -> assert_failure (label ^ " must be a Plutus Data list")

let assert_map label = function
  | Data.Map _ -> ()
  | _ -> assert_failure (label ^ " must be a Plutus Data map")

let assert_constr label = function
  | Data.Constr _ -> ()
  | _ -> assert_failure (label ^ " must be a Plutus Data constructor")

let assert_integer label = function
  | Data.I _ -> ()
  | _ -> assert_failure (label ^ " must be a Plutus Data integer")

let assert_bytes label = function
  | Data.B _ -> ()
  | _ -> assert_failure (label ^ " must be a Plutus Data byte string")

let assert_canonical_context ~purpose_tag = function
  | Data.Constr (context_tag, [ Data.Constr (tx_tag, fields); _redeemer;
                                Data.Constr (actual_purpose_tag, _purpose_fields) ]) ->
      assert_equal ~printer:Z.to_string (Z.of_int P.ScriptContext.constr_tag)
        context_tag;
      assert_equal ~printer:Z.to_string (Z.of_int P.TxInfo.constr_tag) tx_tag;
      assert_equal ~printer:string_of_int 16 (List.length fields);
      assert_equal ~printer:Z.to_string (Z.of_int purpose_tag)
        actual_purpose_tag;
      assert_list "inputs" (field fields P.TxInfo.inputs "inputs");
      assert_list "reference inputs"
        (field fields P.TxInfo.reference_inputs "reference_inputs");
      assert_list "outputs" (field fields P.TxInfo.outputs "outputs");
      assert_integer "fee" (field fields P.TxInfo.fee "fee");
      assert_map "mint" (field fields P.TxInfo.mint "mint");
      assert_list "certificates" (field fields P.TxInfo.tx_certs "tx_certs");
      assert_map "withdrawals" (field fields P.TxInfo.wdrl "wdrl");
      assert_constr "valid range"
        (field fields P.TxInfo.valid_range "valid_range");
      assert_list "signatories"
        (field fields P.TxInfo.signatories "signatories");
      assert_map "redeemers" (field fields P.TxInfo.redeemers "redeemers");
      assert_map "datums" (field fields P.TxInfo.datums "datums");
      assert_bytes "transaction id" (field fields P.TxInfo.tx_id "tx_id");
      assert_map "votes" (field fields P.TxInfo.votes "votes");
      assert_list "proposal procedures"
        (field fields P.TxInfo.proposal_procedures "proposal_procedures");
      assert_constr "current treasury amount"
        (field fields P.TxInfo.current_treasury_amount
           "current_treasury_amount");
      assert_constr "treasury donation"
        (field fields P.TxInfo.treasury_donation "treasury_donation")
  | _ ->
      assert_failure
        "expected canonical Plutus V3 Constr 0 [TxInfo; Redeemer; ScriptInfo]"

let test_official_ledger_contexts_decode _ctxt =
  List.iter
    (fun (name, purpose_tag) ->
      assert_canonical_context ~purpose_tag (decode_fixture name))
    fixtures

let test_corruptions_fail_closed _ctxt =
  let hex = fixture_hex "a4d04d-spending-0.cborhex" in
  let raw =
    match Decoder.bytes_of_hex hex with
    | Ok bytes -> bytes
    | Error error -> assert_failure (Decoder.error_to_string error)
  in
  let expect_error label bytes =
    match Decoder.decode bytes with
    | Error _ -> ()
    | Ok _ -> assert_failure (label ^ " unexpectedly decoded")
  in
  expect_error "truncated context" (Bytes.sub raw 0 (Bytes.length raw - 1));
  expect_error "trailing byte" (Bytes.cat raw (Bytes.make 1 '\000'));
  let unknown_constructor = Bytes.copy raw in
  Bytes.set unknown_constructor 1 '\x78';
  expect_error "unknown constructor tag" unknown_constructor;
  (match Decoder.decode_hex "not-hex" with
  | Error _ -> ()
  | Ok _ -> assert_failure "invalid hex unexpectedly decoded")

let suite =
  "OX-D04 live-chain conformance"
  >::: [ "official ledger contexts decode"
         >:: test_official_ledger_contexts_decode;
         "corrupted bytes fail closed" >:: test_corruptions_fail_closed ]

let () = run_test_tt_main suite
