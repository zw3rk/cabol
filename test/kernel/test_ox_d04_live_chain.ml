open OUnit2

module Data = Cabol_uplc.Uplc_ast
module Decoder = Cabol_kernel.Plutus_data_cbor
module P = Cabol_common.Plutus_v3

let fixture_dirs =
  [ "test/kernel/fixtures/ox-d04-live-chain"; "fixtures/ox-d04-live-chain" ]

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

let fixture_path name =
  match
    List.find_opt Sys.file_exists
      (List.map (fun directory -> Filename.concat directory name) fixture_dirs)
  with
  | Some path -> path
  | None ->
      assert_failure
        (Printf.sprintf "fixture %s is absent from source and Dune roots" name)

let fixture_hex name =
  String.trim (read_file (fixture_path name))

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

let assert_list label (d : Data.data) =
  match d with
  | Data.DataList _ -> ()
  | _ -> assert_failure (label ^ " must be a Plutus Data list")

let assert_map label (d : Data.data) =
  match d with
  | Data.Map _ -> ()
  | _ -> assert_failure (label ^ " must be a Plutus Data map")

let assert_constr label (d : Data.data) =
  match d with
  | Data.Constr _ -> ()
  | _ -> assert_failure (label ^ " must be a Plutus Data constructor")

let assert_integer label (d : Data.data) =
  match d with
  | Data.I _ -> ()
  | _ -> assert_failure (label ^ " must be a Plutus Data integer")

let assert_bytes label = function
  | Data.B _ -> ()
  | _ -> assert_failure (label ^ " must be a Plutus Data byte string")

let hex_of_string value =
  let result = Buffer.create (2 * String.length value) in
  String.iter
    (fun character ->
      Buffer.add_string result (Printf.sprintf "%02x" (Char.code character)))
    value;
  Buffer.contents result

let string_of_hex value =
  match Decoder.bytes_of_hex value with
  | Ok bytes -> Bytes.to_string bytes
  | Error error -> assert_failure (Decoder.error_to_string error)

let public_key_outputs (d : Data.data) =
  match d with
  | Data.Constr (_, Data.Constr (_, fields) :: _) -> (
      match field fields P.TxInfo.outputs "outputs" with
      | Data.DataList outputs ->
          List.filter_map
            (function
              | (Data.Constr
                   ( _,
                     Data.Constr
                       (_, Data.Constr (credential_tag, [ Data.B pkh ]) :: _)
                     :: value :: _ ) :
                 Data.data)
                when Z.equal credential_tag Z.zero -> (
                  match Cabol_kernel.Sc_fixture.project_lovelace_from_value value with
                  | Ok lovelace -> Some (Bytes.to_string pkh, lovelace)
                  | Error error -> assert_failure error)
              | _ -> None)
            outputs
      | _ -> assert_failure "outputs must be a list")
  | _ -> assert_failure "expected ScriptContext with TxInfo"

let txinfo_fields (ctx : Data.data) =
  match ctx with
  | Data.Constr (_, Data.Constr (_, fields) :: _) -> fields
  | _ -> assert_failure "expected ScriptContext with TxInfo"

let container_size label (d : Data.data) =
  match d with
  | Data.DataList values -> List.length values
  | Data.Map entries -> List.length entries
  | _ -> assert_failure (label ^ " must be a list or map")

let assert_field_size fields index label expected =
  assert_equal ~msg:label ~printer:string_of_int expected
    (container_size label (field fields index label))

let assert_purpose_shape purpose_tag (purpose_fields : Data.data list) =
  if purpose_tag = P.ScriptInfo.spending_tag then
    match purpose_fields with
    | [ Data.Constr (_, [ Data.B tx_id; Data.I output_index ]);
        Data.Constr (maybe_tag, maybe_fields) ] ->
        assert_equal ~msg:"spending transaction id width" 32
          (Bytes.length tx_id);
        assert_bool "spending output index must be non-negative"
          (Z.sign output_index >= 0);
        assert_bool "spending datum must be canonical Maybe"
          ((Z.equal maybe_tag (Z.of_int P.Maybe.just_tag)
           && List.length maybe_fields = 1)
          || (Z.equal maybe_tag (Z.of_int P.Maybe.nothing_tag)
             && maybe_fields = []))
    | _ -> assert_failure "spending purpose payload has a non-ledger shape"
  else if purpose_tag = P.ScriptInfo.minting_tag then
    match purpose_fields with
    | [ Data.B policy_id ] ->
        assert_equal ~msg:"minting policy id width" 28 (Bytes.length policy_id)
    | _ -> assert_failure "minting purpose payload has a non-ledger shape"
  else if purpose_tag = P.ScriptInfo.rewarding_tag then
    match purpose_fields with
    | [ Data.Constr (credential_tag, [ Data.B credential_hash ]) ] ->
        assert_bool "reward credential tag must name a key or script"
          (Z.equal credential_tag Z.zero || Z.equal credential_tag Z.one);
        assert_equal ~msg:"reward credential hash width" 28
          (Bytes.length credential_hash)
    | _ -> assert_failure "rewarding purpose payload has a non-ledger shape"
  else assert_failure "fixture uses an unexpected purpose"

let assert_canonical_context ~purpose_tag (ctx : Data.data) =
  match ctx with
  | Data.Constr (context_tag, [ Data.Constr (tx_tag, fields); _redeemer;
                                Data.Constr (actual_purpose_tag, _purpose_fields) ]) ->
      assert_equal ~printer:Z.to_string (Z.of_int P.ScriptContext.constr_tag)
        context_tag;
      assert_equal ~printer:Z.to_string (Z.of_int P.TxInfo.constr_tag) tx_tag;
      assert_equal ~printer:string_of_int 16 (List.length fields);
      assert_equal ~printer:Z.to_string (Z.of_int purpose_tag)
        actual_purpose_tag;
      assert_purpose_shape purpose_tag _purpose_fields;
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

let test_hex_error_byte_offsets _ctxt =
  let assert_error source expected =
    match Decoder.bytes_of_hex source with
    | Error error ->
        assert_equal ~printer:Fun.id expected (Decoder.error_to_string error)
    | Ok _ -> assert_failure (Printf.sprintf "%S unexpectedly decoded" source)
  in
  assert_error "00g0"
    "Plutus Data CBOR byte 1: invalid hexadecimal digit";
  assert_error "00 \n\t0g"
    "Plutus Data CBOR byte 1: invalid hexadecimal digit";
  assert_error "00 \n f\t"
    "Plutus Data CBOR byte 1: hex input ends with an incomplete byte"

let assert_signatories context expected =
  match Cabol_kernel.Sc_predicates.project_signatories_from_ctx context with
  | Error error -> assert_failure error
  | Ok actual ->
      assert_equal ~printer:(fun values ->
          "[" ^ String.concat ", " (List.map hex_of_string values) ^ "]")
        (List.map string_of_hex expected) actual

let assert_paid_to context (address_hex, expected_lovelace) =
  match
    Cabol_kernel.Sc_predicates.value_paid_to ~sc:context
      ~address:(string_of_hex address_hex)
  with
  | Error error -> assert_failure error
  | Ok actual ->
      assert_equal ~msg:("value paid to " ^ address_hex)
        ~printer:string_of_int expected_lovelace actual

let assert_transaction_id fields expected =
  match field fields P.TxInfo.tx_id "tx_id" with
  | Data.B actual -> assert_equal expected (hex_of_string (Bytes.to_string actual))
  | _ -> assert_failure "transaction id must be bytes"

let test_a4d04d_projections _ctxt =
  let context = decode_fixture "a4d04d-spending-0.cborhex" in
  let fields = txinfo_fields context in
  let signer =
    "d767c6f96cdeb1d8ae3f129f4822aa9c58c62570af3b79114dba5951"
  in
  assert_transaction_id fields
    "a4d04df82d7ee75090a670d5972a5f2e39471a502f709f4469d4c21afeb6c83a";
  assert_field_size fields P.TxInfo.inputs "inputs" 2;
  assert_field_size fields P.TxInfo.reference_inputs "reference inputs" 0;
  assert_field_size fields P.TxInfo.outputs "outputs" 2;
  assert_field_size fields P.TxInfo.mint "mint" 0;
  assert_field_size fields P.TxInfo.wdrl "withdrawals" 0;
  assert_field_size fields P.TxInfo.redeemers "redeemers" 1;
  assert_signatories context [ signer ];
  (match Cabol_kernel.Sc_predicates.project_validity_lower_from_ctx context with
  | Error error -> assert_failure error
  | Ok actual -> assert_equal ~printer:string_of_int 1_788_271_252_000 actual);
  (match
     Cabol_kernel.Sc_predicates.has_signed_by ~sc:context
       ~pkh:(string_of_hex signer)
   with
  | Ok true -> ()
  | Ok false -> assert_failure "certified signatory was not projected"
  | Error error -> assert_failure error);
  assert_equal
    [ (signer, 2_464_377) ]
    (List.map
       (fun (pkh, lovelace) -> (hex_of_string pkh, lovelace))
       (public_key_outputs context));
  assert_paid_to context (signer, 2_464_377)

let test_e9b92d_projections _ctxt =
  let expected_outputs =
    [ ("bb099d0772054cfc7eeaa4ec05842c9a1135a4ab31432c01b0ff4899", 1_159_390);
      ("00958a2db8b2933bdbca3797bfef0635ce09d9d8578391b2840cf905", 1_159_390);
      ("eae2c3232a201a20d10b3e8aad858f11306ff86ec785015e6f6747d0", 2_404_178_765) ]
  in
  List.iter
    (fun name ->
      let context = decode_fixture name in
      let fields = txinfo_fields context in
      assert_transaction_id fields
        "e9b92de3376f0d75cd1ababc2be8b729f7c571ff44d246d5db4d6788663748f6";
      assert_field_size fields P.TxInfo.inputs "inputs" 2;
      assert_field_size fields P.TxInfo.reference_inputs "reference inputs" 4;
      assert_field_size fields P.TxInfo.outputs "outputs" 5;
      assert_field_size fields P.TxInfo.mint "mint" 2;
      assert_field_size fields P.TxInfo.wdrl "withdrawals" 1;
      assert_field_size fields P.TxInfo.redeemers "redeemers" 4;
      assert_signatories context [];
      (match
         Cabol_kernel.Sc_predicates.project_validity_lower_from_ctx context
       with
      | Error "Sc_predicates.valid_range: NegInf lower bound" -> ()
      | Error error -> assert_failure ("unexpected validity error: " ^ error)
      | Ok actual ->
          assert_failure
            (Printf.sprintf "negative-infinite lower bound projected as %d" actual));
      assert_equal expected_outputs
        (List.map
           (fun (pkh, lovelace) -> (hex_of_string pkh, lovelace))
           (public_key_outputs context));
      List.iter (assert_paid_to context) expected_outputs)
    [ "e9b92d-spending-1.cborhex"; "e9b92d-minting-0.cborhex";
      "e9b92d-minting-1.cborhex"; "e9b92d-rewarding-0.cborhex" ]

let suite =
  "OX-D04 live-chain conformance"
  >::: [ "official ledger contexts decode"
         >:: test_official_ledger_contexts_decode;
         "corrupted bytes fail closed" >:: test_corruptions_fail_closed;
         "hex errors report decoded-byte offsets" >:: test_hex_error_byte_offsets;
         "a4d04d CABOL projections" >:: test_a4d04d_projections;
         "e9b92d CABOL projections" >:: test_e9b92d_projections ]

let () = run_test_tt_main suite
