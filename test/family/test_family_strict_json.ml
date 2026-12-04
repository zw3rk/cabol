open OUnit2

let assert_raises_dup input =
  try
    Family_strict_json.check_no_duplicate_keys input;
    assert_failure "expected Duplicate_key"
  with
  | Family_strict_json.Duplicate_key _ -> ()
  | exn -> raise exn

let assert_raises_invalid input =
  try
    Family_strict_json.check_no_duplicate_keys input;
    assert_failure "expected Invalid_json"
  with
  | Family_strict_json.Invalid_json _ -> ()
  | exn -> raise exn

let tests =
  "family_strict_json"
  >::: [
         ( "accepts canonical top-level object" >:: fun _ ->
             Family_strict_json.check_no_duplicate_keys
               "{\"schema\":\"cabol.family.frozen-cases/1\",\"semantic_root\
                \":\"abc\",\"semantic_cases\":[],\"abi_cases\":[]}" );
         ( "rejects top-level duplicate keys" >:: fun _ ->
             assert_raises_dup "{\"a\":1,\"a\":2}" );
         ( "rejects nested duplicate keys" >:: fun _ ->
             assert_raises_dup "{\"outer\":{\"k\":1,\"k\":2}}" );
         ( "rejects decoded-equivalent duplicate keys" >:: fun _ ->
             assert_raises_dup "{\"a\":1,\"\\u0061\":2}" );
         ( "rejects malformed json" >:: fun _ ->
             assert_raises_invalid "{\"schema\":}" );
       ]

let () = run_test_tt_main tests
