open OUnit2

module Frozen = Family_frozen_data

let rec find_repo_root directory =
  let marker = Filename.concat directory "test/family/frozen_semantic_cases.json" in
  if Sys.file_exists marker then Unix.realpath directory
  else
    let parent = Filename.dirname directory in
    if String.equal parent directory then
      assert_failure "cannot locate repository root"
    else find_repo_root parent

let cases () =
  let root = find_repo_root (Sys.getcwd ()) in
  Frozen.load (Filename.concat root "test/family/frozen_semantic_cases.json")

let all loaded = loaded.Frozen.semantic_cases @ loaded.Frozen.abi_cases

let test_retains_canonical_input_and_pluc_argument_bytes _ =
  let loaded = cases () in
  let values = all loaded in
  assert_equal 131 (List.length values);
  List.iter
    (fun case ->
      let input_json = case.Frozen.input_json_bytes in
      let pluc_argument = case.Frozen.pluc_argument_bytes in
      assert_bool (case.id ^ " input JSON is nonempty")
        (String.length input_json > 0);
      assert_equal '[' input_json.[0];
      assert_bool (case.id ^ " input JSON has no framing newline")
        (not (String.contains input_json '\n'));
      let parsed_json = Yojson.Safe.from_string input_json in
      assert_equal input_json (Yojson.Safe.to_string parsed_json);
      assert_equal case.input (Frozen.parse_json parsed_json);
      assert_equal
        (Cabol_backend.Pluc_process.data_constant case.input)
        pluc_argument;
      assert_bool (case.id ^ " PluC argument is one NUL-free argv token")
        (String.length pluc_argument > 0
         && not (String.contains pluc_argument '\000')))
    values

let test_pins_first_semantic_and_abi_json_bytes _ =
  let loaded = cases () in
  let semantic = List.hd loaded.Frozen.semantic_cases
  and abi = List.hd loaded.Frozen.abi_cases in
  assert_equal "fc00-accept" semantic.id;
  assert_equal
    "c116898a750cb76b75e6f8d909f0b5394e568abaa2453b9a6de3a918e68ffa4a"
    (Cabol_common.Sha256.hex_string semantic.input_json_bytes);
  assert_equal "abi-always-accept-wrong-known-purpose" abi.id;
  assert_equal
    "f21b46ff2763c7e505cb349e01dc0e4766bd8fcc48632d836516d09651584da2"
    (Cabol_common.Sha256.hex_string abi.input_json_bytes)

let test_every_input_sha256_is_c32_digest _ =
  let loaded = cases () in
  List.iter
    (fun case ->
      assert_equal ~msg:(case.Frozen.id ^ " C32 input_sha256")
        case.Frozen.input_sha256
        (Frozen.c32_input_digest case.Frozen.input_json_bytes))
    (all loaded)

let test_repeated_load_is_byte_identical _ =
  let first = cases () |> all
  and second = cases () |> all in
  assert_equal
    (List.map
       (fun case ->
         (case.Frozen.id, case.input_json_bytes, case.pluc_argument_bytes))
       first)
    (List.map
       (fun case ->
         (case.Frozen.id, case.input_json_bytes, case.pluc_argument_bytes))
       second)

let test_changed_input_or_digest_is_rejected _ =
  let loaded = cases () in
  let first = List.hd loaded.Frozen.semantic_cases in
  let check replacement =
    let changed =
      { loaded with
        Frozen.semantic_cases = replacement :: List.tl loaded.semantic_cases }
    in
    assert_raises
      (Invalid_argument ("family_frozen_data: input_sha256 mismatch " ^ first.id))
      (fun () -> ignore (Frozen.validate changed))
  in
  check { first with input_json_bytes = "[\"i\",123456789]" };
  check { first with input_sha256 = String.make 64 '0' }

let suite =
  "family-frozen-data" >::: [
    "retained JSON and PluC argv bytes"
    >:: test_retains_canonical_input_and_pluc_argument_bytes;
    "pinned canonical JSON bytes" >:: test_pins_first_semantic_and_abi_json_bytes;
    "every input_sha256 is the C32 digest"
    >:: test_every_input_sha256_is_c32_digest;
    "repeated load identity" >:: test_repeated_load_is_byte_identical;
    "changed input or digest rejected" >:: test_changed_input_or_digest_is_rejected;
  ]

let () = run_test_tt_main suite
