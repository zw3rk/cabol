open OUnit2
open Midnight_product_values
let row name compact fields = `Assoc ([("sourceName", `String name);
  ("compactName", `String compact)] @ fields)
let uint = row "COUNT" "count" [("compactType", `String "Uint<64>");
  ("boundaryKind", `String "uint")]
let field = row "SCALAR" "scalar" [("compactType", `String "Field");
  ("boundaryKind", `String "field")]
let bytes policy width = row "MESSAGE" "message" [
  ("compactType", `String (Printf.sprintf "Bytes<%d>" width));
  ("boundaryKind", `String "bytes"); ("exactByteLength", `Int width);
  ("byteLengthPolicy", `String policy)]
let bool = row "FLAG" "flag" [("compactType", `String "Boolean");
  ("boundaryKind", `String "boolean")]
let abi args = `Assoc [("declarationAbi", `Assoc [("entries", `List [
  row "POST-MESSAGE" "post_message" [("publicArgs", `List args)]])])]
let abi_with_storage args storage = `Assoc [("declarationAbi", `Assoc [
  ("entries", `List [row "UPDATE-REGISTRY" "update_registry" [("publicArgs", `List args)]]);
  ("storage", `List storage)])]
let field_map_storage = [
  row "REGISTRY" "registry" [("compactType", `String "Map<Bytes<32>, Field>");
    ("storage", `String "ledger")]]
let raw_field_arg = row "PAYLOAD" "payload" [("compactType", `String "Field");
  ("boundaryKind", `String "field"); ("storage", `String "linkage");
  ("fieldPayloadKind", `String "raw-data");
  ("fieldPayloadShape", `String "non-empty-data-payload")]
let bytes32_arg = row "ACCOUNT-KEY" "account_key" [("compactType", `String "Bytes<32>");
  ("boundaryKind", `String "bytes"); ("storage", `String "linkage");
  ("exactByteLength", `Int 32); ("byteLengthPolicy", `String "exact")]
let encode args input = encode_arguments ~abi:(abi args) ~entrypoint:"post-message" input
let encode_with_storage args storage input =
  encode_arguments ~abi:(abi_with_storage args storage) ~entrypoint:"update-registry" input
let valid args input expected = match encode args input with
  | Ok (name, values) -> assert_equal "post_message" name; assert_equal expected values
  | Error _ -> assert_failure "expected valid public argument"
let invalid args input = match encode args input with
  | Error {exit_code = 2; _} -> () | _ -> assert_failure "expected input refusal"
let decimal kind value = `Assoc [("kind", `String kind); ("decimal", `String value)]
let hex value = `Assoc [("kind", `String "bytes"); ("hex", `String value)]
let () = run_test_tt_main ("typed bridge arguments" >::: [
  "Uint64 survives OCaml transport" >:: (fun _ ->
    valid [uint] (Text ["18446744073709551615"])
      [decimal "uint" "18446744073709551615"];
    invalid [uint] (Text ["18446744073709551616"]);
    invalid [uint] (Text ["-1"]);
    invalid [uint] (Json (`List [`Int 42])));
  "field limits" >:: (fun _ ->
    valid [field] (Text [Cabol_midnight.Field_policy.maximum_value])
      [decimal "field" Cabol_midnight.Field_policy.maximum_value];
    invalid [field] (Text [Cabol_midnight.Field_policy.modulus]));
  "UTF-8 is counted in bytes" >:: (fun _ ->
    valid [bytes "max" 4] (Text ["é"]) [hex "c3a90000"];
    valid [bytes "max" 4] (Text ["éé"]) [hex "c3a9c3a9"];
    invalid [bytes "max" 4] (Text ["ééé"]);
    invalid [bytes "max" 4] (Text ["\xff"]));
  "octets are exact" >:: (fun _ ->
    valid [bytes "exact" 2] (Text ["hex:00FF"]) [hex "00ff"];
    invalid [bytes "exact" 2] (Text ["hi"]);
    invalid [bytes "exact" 2] (Text ["hex:00"]);
    invalid [bytes "exact" 2] (Text ["hex:0gff"]);
    invalid [bytes "max" 2] (Json (`List [hex "00"])));
  "named typed scalars and boolean" >:: (fun _ ->
    valid [uint; bool] (Json (`Assoc [("count", decimal "uint" "00042");
      ("FLAG", `Assoc [("kind", `String "boolean"); ("value", `Bool true)])]))
      [decimal "uint" "42"; `Assoc [("kind", `String "boolean"); ("value", `Bool true)]];
    invalid [uint] (Json (`Assoc [("COUNT", decimal "uint" "1");
      ("count", decimal "uint" "1")])));
  "count aliases and shape refusal" >:: (fun _ ->
    invalid [uint] (Text []); invalid [uint] (Text ["1"; "2"]);
    invalid [uint] (Json (`Assoc [("unknown", decimal "uint" "1")])));
  "unsupported matrix" >:: (fun _ ->
    invalid [row "COUNT" "count" [("compactType", `String "Uint<7>");
      ("boundaryKind", `String "uint")]] (Text ["1"]);
    invalid [row "ITEMS" "items" [("compactType", `String "Vector<2, Uint<64>>");
      ("boundaryKind", `String "vector")]] (Text ["1"]));
  "errors exclude supplied values" >:: (fun _ ->
    match encode [uint] (Text ["secret-sentinel-76341"]) with
    | Error e -> assert_equal "Invalid contract arguments" e.message
    | _ -> assert_failure "expected error");
  "field map admits raw-data field with ledger, rejects standalone" >:: (fun _ ->
    let key_hex = String.make 64 '0' in
    (match encode_with_storage [raw_field_arg; bytes32_arg] field_map_storage
      (Text ["42"; "hex:" ^ key_hex]) with
    | Ok (name, values) ->
        assert_equal "update_registry" name;
        assert_equal [decimal "field" "42"; hex key_hex] values
    | Error _ -> assert_failure "field map raw-data field refused");
    (match encode_with_storage [bytes32_arg; raw_field_arg] field_map_storage
      (Text ["hex:" ^ key_hex; "42"]) with
    | Ok _ -> ()
    | Error _ -> assert_failure "field map either-order refused");
    (match encode [raw_field_arg] (Text ["42"]) with
    | Error {exit_code = 2; _} -> ()
    | _ -> assert_failure "standalone raw-data field admitted");
    (match encode_with_storage [raw_field_arg; bytes32_arg] [] (Text ["42"; "hex:" ^ key_hex]) with
    | Error {exit_code = 2; _} -> ()
    | _ -> assert_failure "raw-data field without ledger admitted");
    let ranged = row "PAYLOAD" "payload" [("compactType", `String "Field");
      ("boundaryKind", `String "field"); ("storage", `String "linkage");
      ("fieldPayloadKind", `String "raw-data");
      ("fieldPayloadShape", `String "non-empty-data-payload");
      ("fieldRangePolicy", `String "range")] in
    (match encode_with_storage [ranged; bytes32_arg] field_map_storage
      (Text ["42"; "hex:" ^ key_hex]) with
    | Error {exit_code = 2; _} -> ()
    | _ -> assert_failure "ranged raw-data field admitted"))
])
