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
let field_map_key_boundary = `Assoc [
  ("mapType", `String "BYTESTRING"); ("compactType", `String "Bytes<32>");
  ("exactByteLength", `Int 32); ("boundaryKind", `String "bytes");
  ("byteLengthPolicy", `String "exact")]
let field_map_value_boundary = `Assoc [
  ("mapType", `String "DATA"); ("compactType", `String "Field");
  ("exactByteLength", `Null); ("boundaryKind", `String "field");
  ("byteLengthPolicy", `Null); ("minimumInteger", `Null);
  ("fieldPayloadKind", `String "raw-data");
  ("fieldPayloadShape", `String "non-empty-data-payload");
  ("fieldRangePolicy", `Null); ("fieldMinimumInteger", `Null);
  ("fieldMaximumInteger", `Null); ("fieldModulus", `Null)]
let field_map_storage = [
  row "REGISTRY" "registry" [("compactType", `String "Map<Bytes<32>, Field>");
    ("storage", `String "ledger"); ("boundaryKind", `String "map");
    ("occursCount", `Null);
    ("mapOf", `Assoc [("key_type", `String "BYTESTRING");
      ("value_type", `String "DATA")]);
    ("mapBoundary", `Assoc [("key", field_map_key_boundary);
      ("value", field_map_value_boundary)])]]
let assoc_set key value = function
  | `Assoc fields ->
      `Assoc (List.map (fun (k, v) -> if k = key then (k, value) else (k, v)) fields)
  | _ -> assert_failure "expected assoc row"
let field_map_row_with key value =
  match field_map_storage with
  | [`Assoc fields] ->
      `Assoc (List.map (fun (k, v) -> if k = key then (k, value) else (k, v)) fields)
  | _ -> assert_failure "field map storage shape"
let raw_field_arg = row "PAYLOAD" "payload" [("compactType", `String "Field");
  ("boundaryKind", `String "field"); ("storage", `String "linkage");
  ("fieldPayloadKind", `String "raw-data");
  ("fieldPayloadShape", `String "non-empty-data-payload")]
let bytes32_arg = row "ACCOUNT-KEY" "account_key" [("compactType", `String "Bytes<32>");
  ("boundaryKind", `String "bytes"); ("storage", `String "linkage");
  ("exactByteLength", `Int 32); ("byteLengthPolicy", `String "exact")]
let canonical_field_arg = row "PAYLOAD" "payload" [("compactType", `String "Field");
  ("boundaryKind", `String "field"); ("storage", `String "linkage")]
let abi_3way field_arg = `Assoc [("declarationAbi", `Assoc [
  ("entries", `List [
    row "UPDATE-REGISTRY" "update_registry"
      [("publicArgs", `List [bytes32_arg; field_arg])];
    row "INSERT-AND-READ-REGISTRY" "insert_and_read_registry"
      [("publicArgs", `List [bytes32_arg; field_arg])];
    row "READ-REGISTRY" "read_registry"
      [("publicArgs", `List [bytes32_arg])]]);
  ("storage", `List field_map_storage)])]
let encode_3way field_arg entrypoint input =
  encode_arguments ~abi:(abi_3way field_arg) ~entrypoint input
let valid_3way field_arg entrypoint expected_name input expected =
  match encode_3way field_arg entrypoint input with
  | Ok (name, values) -> assert_equal expected_name name; assert_equal expected values
  | Error _ -> assert_failure ("expected valid 3-entry arguments for " ^ entrypoint)
let invalid_3way field_arg entrypoint input =
  match encode_3way field_arg entrypoint input with
  | Error {exit_code = 2; _} -> () | _ -> assert_failure ("expected 3-entry refusal for " ^ entrypoint)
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
    | _ -> assert_failure "ranged raw-data field admitted");
    (let bad_map_of = field_map_row_with "mapOf"
       (`Assoc [("key_type", `String "BYTESTRING");
         ("value_type", `String "INTEGER")]) in
     match encode_with_storage [raw_field_arg; bytes32_arg] [bad_map_of]
       (Text ["42"; "hex:" ^ key_hex]) with
     | Error {exit_code = 2; _} -> ()
     | _ -> assert_failure "INTEGER mapOf admitted for field map");
    (let bad_key = assoc_set "exactByteLength" (`Int 16) field_map_key_boundary in
     let bad_row = field_map_row_with "mapBoundary"
       (`Assoc [("key", bad_key); ("value", field_map_value_boundary)]) in
     match encode_with_storage [raw_field_arg; bytes32_arg] [bad_row]
       (Text ["42"; "hex:" ^ key_hex]) with
     | Error {exit_code = 2; _} -> ()
     | _ -> assert_failure "16-byte map key admitted for field map");
    (let bad_value = assoc_set "fieldPayloadKind"
       (`String "bounded-integer") field_map_value_boundary in
     let bad_row = field_map_row_with "mapBoundary"
       (`Assoc [("key", field_map_key_boundary); ("value", bad_value)]) in
     match encode_with_storage [raw_field_arg; bytes32_arg] [bad_row]
       (Text ["42"; "hex:" ^ key_hex]) with
     | Error {exit_code = 2; _} -> ()
     | _ -> assert_failure "bounded-integer field payload admitted for field map");
    (let bad_value = assoc_set "fieldRangePolicy"
       (`String "range") field_map_value_boundary in
     let bad_row = field_map_row_with "mapBoundary"
       (`Assoc [("key", field_map_key_boundary); ("value", bad_value)]) in
     match encode_with_storage [raw_field_arg; bytes32_arg] [bad_row]
       (Text ["42"; "hex:" ^ key_hex]) with
     | Error {exit_code = 2; _} -> ()
     | _ -> assert_failure "ranged field value admitted for field map");
    (let extra_ledger = row "EXTRA" "extra" [("compactType", `String "Uint<64>");
       ("storage", `String "ledger"); ("boundaryKind", `String "uint")] in
     match encode_with_storage [raw_field_arg; bytes32_arg]
       (field_map_storage @ [extra_ledger])
       (Text ["42"; "hex:" ^ key_hex]) with
     | Error {exit_code = 2; _} -> ()
     | _ -> assert_failure "raw-data field admitted with a second ledger row"));
  "3-entry field map encodes update, insert-and-read and read with raw-data field" >:: (fun _ ->
    let key_hex = String.make 64 '0' in
    let key_json = hex key_hex in
    List.iter (fun field_arg ->
      valid_3way field_arg "update-registry" "update_registry"
        (Text ["hex:" ^ key_hex; "42"]) [key_json; decimal "field" "42"];
      valid_3way field_arg "insert-and-read-registry" "insert_and_read_registry"
        (Text ["hex:" ^ key_hex; "43"]) [key_json; decimal "field" "43"];
      valid_3way field_arg "read-registry" "read_registry"
        (Text ["hex:" ^ key_hex]) [key_json];
      valid_3way field_arg "update-registry" "update_registry"
        (Json (`List [key_json; decimal "field" "7"])) [key_json; decimal "field" "7"];
      valid_3way field_arg "insert-and-read-registry" "insert_and_read_registry"
        (Json (`Assoc [("account_key", key_json); ("payload", decimal "field" "8")]))
        [key_json; decimal "field" "8"];
      valid_3way field_arg "read-registry" "read_registry"
        (Json (`Assoc [("ACCOUNT-KEY", key_json)])) [key_json];
      invalid_3way field_arg "update-registry" (Text ["hex:" ^ key_hex]);
      invalid_3way field_arg "update-registry" (Text ["hex:" ^ key_hex; "42"; "extra"]);
      invalid_3way field_arg "insert-and-read-registry" (Text ["hex:" ^ key_hex]);
      invalid_3way field_arg "read-registry" (Text ["hex:" ^ key_hex; "42"]);
      invalid_3way field_arg "read-registry" (Text ["hex:00"]);
      invalid_3way field_arg "read-registry" (Text [Cabol_midnight.Field_policy.modulus]);
      invalid_3way field_arg "update-registry"
        (Text ["hex:" ^ key_hex; Cabol_midnight.Field_policy.modulus]);
      invalid_3way field_arg "update-registry"
        (Json (`Assoc [("unknown", key_json); ("payload", decimal "field" "1")]));
      invalid_3way field_arg "missing" (Text ["hex:" ^ key_hex])
    ) [raw_field_arg; canonical_field_arg]);
  "3-entry field map encodes canonical field alongside raw-data linkage" >:: (fun _ ->
    let key_hex = String.make 64 'a' in
    let key_json = hex key_hex in
    valid_3way canonical_field_arg "update-registry" "update_registry"
      (Text ["hex:" ^ key_hex; Cabol_midnight.Field_policy.maximum_value])
      [key_json; decimal "field" Cabol_midnight.Field_policy.maximum_value];
    valid_3way raw_field_arg "update-registry" "update_registry"
      (Text ["hex:" ^ key_hex; Cabol_midnight.Field_policy.maximum_value])
      [key_json; decimal "field" Cabol_midnight.Field_policy.maximum_value];
    invalid_3way canonical_field_arg "update-registry"
      (Text ["hex:" ^ key_hex; Cabol_midnight.Field_policy.modulus]);
    invalid_3way canonical_field_arg "read-registry" (Text []);
    invalid_3way canonical_field_arg "read-registry"
      (Json (`List [key_json; decimal "field" "1"])))
])
