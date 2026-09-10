(** T9 — standalone FC05/FC06 ports decode quoted 56-hex payment_key_hash
    facts to 28 bytes.

    [pkh_atoms] used to keep Atom names only, so [beneficiary("<56-hex>").]
    missed the exact matcher and fell through to [CLOG-LC2-E-SHAPE] (or
    compared 56 UTF-8 bytes). Teaching [beneficiary(ben).] must still
    compile. FC03 hex facts stay on [authorized_signer_values]. *)

open OUnit2
open Cabol_cardalog
open Cabol_backend

let a1_hex = "070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3"

let includes text part =
  let n = String.length part in
  if n = 0 then true
  else
    let rec loop i =
      i + n <= String.length text
      && (String.sub text i n = part || loop (i + 1))
    in
    loop 0

let decode_hex hex =
  match Residual_line_dsl.decode_hex hex with
  | Some bytes -> Bytes.to_string bytes
  | None -> assert_failure ("bad hex " ^ hex)

let a1 = decode_hex a1_hex

let hex_of_ascii label =
  let buf = Buffer.create (String.length label * 2) in
  String.iter
    (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
    label;
  Buffer.contents buf

let diagnostic_codes (out : Compile.compile_outcome) =
  String.concat " "
    (List.map (fun (d : Diagnostic.t) -> d.code) out.diagnostics)

let assert_arts ~label src =
  let out = Surface.compile src in
  match out.artifacts with
  | Some arts -> arts
  | None ->
      assert_failure
        (label ^ ": compile failed: " ^ diagnostic_codes out ^ " "
        ^ String.concat "; " (List.map Diagnostic.to_string out.diagnostics))

let fc05_claim_body =
  "fc05_claim(Paid, Lower) :-\n\
  \  beneficiary(Ben),\n\
  \  tx_signatory(Ben),\n\
  \  sum(tx_output(Ben, Amount), Amount, Paid),\n\
  \  Paid >= 40,\n\
  \  tx_validity_lower(Lower),\n\
  \  Lower >= 1000.\n"

let fc05_claim_decls =
  "pred tx_signatory(payment_key_hash::out) is nondet.\n\
   pred beneficiary(payment_key_hash::in) is semidet.\n\
   pred tx_validity_lower(integer::out) is semidet.\n\
   pred tx_output(payment_key_hash::out, integer::out) is nondet.\n\
   pred fc05_claim(integer::out, integer::out) is semidet.\n"

let fc05_claim_hex =
  fc05_claim_decls ^ "beneficiary(\"" ^ a1_hex ^ "\").\n" ^ fc05_claim_body

let fc05_claim_teaching =
  fc05_claim_decls ^ "beneficiary(ben).\n" ^ fc05_claim_body

let fc05_cancel_hex =
  Printf.sprintf
    "pred tx_signatory(payment_key_hash::out) is nondet.\n\
     pred custodian(payment_key_hash::in) is semidet.\n\
     pred fc05_cancel(payment_key_hash::out) is semidet.\n\
     custodian(\"%s\").\n\
     fc05_cancel(Pkh) :- custodian(Pkh), tx_signatory(Pkh).\n"
    a1_hex

let fc06_claim_hex =
  Printf.sprintf
    "pred tx_signatory(payment_key_hash::out) is nondet.\n\
     pred buyer(payment_key_hash::in) is semidet.\n\
     pred hashlock(string::in) is semidet.\n\
     pred fc06_claim(payment_key_hash::out) is semidet.\n\
     buyer(\"%s\").\n\
     hashlock(\"d7ecdf25eaf3deba0f2628771dbdd22d4138ab6cf38f91ed02a2ca0dec7c8ab7\").\n\
     fc06_claim(Buyer) :- buyer(Buyer), hashlock(Digest), tx_signatory(Buyer).\n"
    a1_hex

let fc06_refund_hex =
  Printf.sprintf
    "pred tx_signatory(payment_key_hash::out) is nondet.\n\
     pred seller(payment_key_hash::in) is semidet.\n\
     pred tx_validity_lower(integer::out) is semidet.\n\
     pred fc06_refund(payment_key_hash::out) is semidet.\n\
     seller(\"%s\").\n\
     fc06_refund(Seller) :- seller(Seller), tx_signatory(Seller), \
     tx_validity_lower(Lower), Lower >= 2000.\n"
    a1_hex

let claim_ctx ~signatories ~outputs ~lower =
  Cabol_kernel.Sc_fixture.to_script_context_data ~signatories
    ~output_addrs:outputs ~validity_lower:lower
    (Cabol_kernel.Sc_fixture.Spending
       {
         tx_id = "tx";
         out_index = 0;
         redeemer_int = 0;
         deadline_posix_ms = lower;
         lovelace_have = 0;
         lovelace_need = 0;
         datum_beneficiary = "ben";
       })

let signer_ctx ~signatories ~lower =
  Cabol_kernel.Sc_fixture.to_script_context_data ~signatories ~output_addrs:[]
    ~validity_lower:lower
    (Cabol_kernel.Sc_fixture.c01_accept_fixture ())

let with_redeemer redeemer = function
  | Cabol_uplc.Uplc_ast.Constr (tag, fields) ->
      Cabol_uplc.Uplc_ast.Constr
        (tag, List.mapi (fun i f -> if i = 1 then redeemer else f) fields)
  | other -> other

let assert_not_shape src =
  let out = Surface.compile src in
  (match out.artifacts with
  | None ->
      assert_bool "must not refuse hex solely as CLOG-LC2-E-SHAPE"
        (not (includes (diagnostic_codes out) "CLOG-LC2-E-SHAPE"))
  | Some _ -> ());
  out

let assert_decoded_bytestring ~label arts =
  let uplc = arts.Backend_artifacts.uplc_text in
  assert_bool (label ^ ": artifact embeds decoded 56-hex") (includes uplc a1_hex);
  assert_bool (label ^ ": artifact excludes teaching ben bytes")
    (not (includes uplc "#62656e"));
  assert_bool (label ^ ": artifact excludes UTF-8 of the hex digits")
    (not (includes uplc ("#" ^ hex_of_ascii a1_hex)))

let test_fc05_claim_hex_pkh_is_28_byte_compare _ =
  let out = assert_not_shape fc05_claim_hex in
  let arts =
    match out.artifacts with
    | Some arts -> arts
    | None ->
        assert_failure
          ("FC05 hex claim produced no artifact: " ^ diagnostic_codes out)
  in
  assert_decoded_bytestring ~label:"FC05 claim" arts;
  assert_bool "28-byte beneficiary/signer accepts"
    (Eval_reference.is_unit_success
       (Eval_reference.evaluate_validator_with_data arts
          (claim_ctx ~signatories:[ a1 ] ~outputs:[ (a1, 40) ] ~lower:1000)));
  assert_bool "teaching ben does not satisfy a hex fact"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data arts
          (claim_ctx ~signatories:[ "ben" ] ~outputs:[ ("ben", 40) ] ~lower:1000)))

let test_fc05_claim_teaching_atom_still_compiles _ =
  let arts = assert_arts ~label:"FC05 teaching claim" fc05_claim_teaching in
  assert_bool "teaching artifact keeps 3-byte ben"
    (includes arts.uplc_text "#62656e");
  assert_bool "teaching ben still accepts"
    (Eval_reference.is_unit_success
       (Eval_reference.evaluate_validator_with_data arts
          (claim_ctx ~signatories:[ "ben" ] ~outputs:[ ("ben", 40) ] ~lower:1000)))

let test_fc05_cancel_hex_pkh_is_28_byte_compare _ =
  let out = assert_not_shape fc05_cancel_hex in
  let arts =
    match out.artifacts with
    | Some arts -> arts
    | None ->
        assert_failure
          ("FC05 hex cancel produced no artifact: " ^ diagnostic_codes out)
  in
  assert_decoded_bytestring ~label:"FC05 cancel" arts;
  assert_bool "28-byte custodian accepts"
    (Eval_reference.is_unit_success
       (Eval_reference.evaluate_validator_with_data arts
          (signer_ctx ~signatories:[ a1 ] ~lower:0)));
  assert_bool "teaching cust does not satisfy a hex fact"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data arts
          (signer_ctx ~signatories:[ "cust" ] ~lower:0)))

let test_fc06_claim_hex_pkh_is_28_byte_compare _ =
  let out = assert_not_shape fc06_claim_hex in
  let arts =
    match out.artifacts with
    | Some arts -> arts
    | None ->
        assert_failure
          ("FC06 hex claim produced no artifact: " ^ diagnostic_codes out)
  in
  assert_decoded_bytestring ~label:"FC06 claim" arts;
  let preimage = Bytes.of_string "open-sesame" in
  assert_bool "28-byte buyer + preimage accepts"
    (Eval_reference.is_unit_success
       (Eval_reference.evaluate_validator_with_data arts
          (with_redeemer
             (Cabol_uplc.Uplc_ast.B preimage)
             (signer_ctx ~signatories:[ a1 ] ~lower:0))));
  assert_bool "teaching buyer does not satisfy a hex fact"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data arts
          (with_redeemer
             (Cabol_uplc.Uplc_ast.B preimage)
             (signer_ctx ~signatories:[ "buyer" ] ~lower:0))))

let test_fc06_refund_hex_pkh_is_28_byte_compare _ =
  let out = assert_not_shape fc06_refund_hex in
  let arts =
    match out.artifacts with
    | Some arts -> arts
    | None ->
        assert_failure
          ("FC06 hex refund produced no artifact: " ^ diagnostic_codes out)
  in
  assert_decoded_bytestring ~label:"FC06 refund" arts;
  assert_bool "28-byte seller accepts"
    (Eval_reference.is_unit_success
       (Eval_reference.evaluate_validator_with_data arts
          (signer_ctx ~signatories:[ a1 ] ~lower:2000)));
  assert_bool "teaching seller does not satisfy a hex fact"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data arts
          (signer_ctx ~signatories:[ "seller" ] ~lower:2000)))

let () =
  run_test_tt_main
    ("FC05-FC06 hex PKH"
    >::: [
           "FC05 claim hex is 28-byte compare"
           >:: test_fc05_claim_hex_pkh_is_28_byte_compare;
           "FC05 claim teaching atom remains"
           >:: test_fc05_claim_teaching_atom_still_compiles;
           "FC05 cancel hex is 28-byte compare"
           >:: test_fc05_cancel_hex_pkh_is_28_byte_compare;
           "FC06 claim hex is 28-byte compare"
           >:: test_fc06_claim_hex_pkh_is_28_byte_compare;
           "FC06 refund hex is 28-byte compare"
           >:: test_fc06_refund_hex_pkh_is_28_byte_compare;
         ])
