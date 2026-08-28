open OUnit2

let assert_raises_dup input =
  try
    Family_strict_json.check_no_duplicate_keys input;
    assert_failure "expected Duplicate_key"
  with
  | Family_strict_json.Duplicate_key _ -> ()
  | exn -> raise exn

let tests =
  "family_strict_json"
  >::: [
         ( "accepts canonical object" >:: fun _ ->
             Family_strict_json.check_no_duplicate_keys
               "{\"schema\":\"cabol.family.frozen-cases/1\",\"semantic_root\
                \":\"abc\",\"semantic_cases\":[],\"abi_cases\":[]}" );
         ( "rejects duplicate keys" >:: fun _ ->
             assert_raises_dup "{\"a\":1,\"a\":2}" );
         ( "rejects nested duplicate keys" >:: fun _ ->
             assert_raises_dup "{\"outer\":{\"k\":1,\"k\":2}}" );
       ]

let () = run_test_tt_main tests
