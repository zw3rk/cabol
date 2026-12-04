open OUnit2

let assert_digest label expected actual =
  assert_equal ~msg:label ~printer:(fun value -> value) expected actual

let test_hex_string_vectors _context =
  let vectors =
    [
      ( "empty string",
        "",
        "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855" );
      ( "abc",
        "abc",
        "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad" );
      ( "multi-block FIPS message",
        "abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq",
        "248d6a61d20638b8e5c026930c3e6039a33ce45964ff2167f6ecedd419db06c1" );
    ]
  in
  List.iter
    (fun (label, input, expected) ->
      assert_digest label expected (Cabol_common.Sha256.hex_string input))
    vectors

let test_hex_bytes_binary_input _context =
  (* NIST CAVP SHA256ShortMsg.rsp, Len = 192. This byte-oriented vector
     contains both a NUL octet and octets outside ASCII. *)
  let input =
    Bytes.of_string
      "\x47\x99\x13\x01\x15\x6d\x1d\x97\x7c\x03\x38\xef\xbc\xad\x41\x00\x41\x33\xae\xfb\xca\x6b\xcf\x7e"
  in
  let expected =
    "feeb4b2b59fec8fdb1e55194a493d8c871757b5723675e93d3ac034b380b7fc9"
  in
  assert_digest "binary bytes vector" expected
    (Cabol_common.Sha256.hex_bytes input);
  assert_digest "bytes and string APIs agree"
    (Cabol_common.Sha256.hex_string (Bytes.to_string input))
    (Cabol_common.Sha256.hex_bytes input)

let assert_hex_shape label digest =
  assert_equal ~msg:(label ^ " length") 64 (String.length digest);
  assert_bool "digest is lowercase hexadecimal"
    (String.for_all
       (fun character ->
         ('0' <= character && character <= '9')
         || ('a' <= character && character <= 'f'))
       digest)

let test_output_shape _context =
  assert_hex_shape "string API" (Cabol_common.Sha256.hex_string "shape");
  assert_hex_shape "bytes API"
    (Cabol_common.Sha256.hex_bytes (Bytes.of_string "shape"))

let () =
  run_test_tt_main
    ("sha256" >::: [
       "hex_string vectors" >:: test_hex_string_vectors;
       "hex_bytes binary input" >:: test_hex_bytes_binary_input;
       "output shape" >:: test_output_shape;
     ])
