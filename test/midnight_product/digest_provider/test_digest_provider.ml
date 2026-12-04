(* Provider-independent characterization: these constants are not produced by
   Digestif or by CABOL. Python 3.12.10 stdlib hashlib generated the SHA-256,
   SHA3-256 and BLAKE2b constants on 2026-10-04 from these exact public inputs:
     b'', b'abc', bytes(range(256)), b'a' * n
   using sha256/sha3_256(data).hexdigest() and
   blake2b(data, digest_size=32 or 28).hexdigest().
   SHA-256 boundary lengths are 55, 56, 63, 64, 65 and 1_000_000.
   Keccak constants are the Len=0 and Len=8 (CC) vectors from:
   https://raw.githubusercontent.com/Legrandin/pycryptodome/cde63f8f9b64f1c8cd86249128cfd5986c2c43af/test_vectors/pycryptodome_test_vectors/Hash/keccak/ShortMsgKAT_256.txt
   The tests deliberately select no Digestif provider themselves, so they use
   the production dependency closure. No timing assertions belong here. *)

module Hash = Cabol_common.Sha256
module Backend = Cabol_midnight.Backend

let require label condition = if not condition then failwith label

let equal label expected actual =
  if not (String.equal expected actual) then
    failwith (Printf.sprintf "%s: expected %S, got %S" label expected actual)

let hex bytes =
  Bytes.to_seq bytes
  |> Seq.map (fun ch -> Printf.sprintf "%02x" (Char.code ch))
  |> List.of_seq |> String.concat ""

let binary = String.init 256 Char.chr
let million_a () = String.make 1_000_000 'a'

let sha256_vectors =
  [
    ("empty", "",
     "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855");
    ("abc", "abc",
     "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad");
    ("binary256", binary,
     "40aff2e9d2d8922e47afd4648e6967497158785fbd1da870e7110266bf944880");
    ("a55", String.make 55 'a',
     "9f4390f8d30c2dd92ec9f095b65e2b9ae9b0a925a5258e241c9f1e910f734318");
    ("a56", String.make 56 'a',
     "b35439a4ac6f0948b6d6f9e3c6af0f5f590ce20f1bde7090ef7970686ec6738a");
    ("a63", String.make 63 'a',
     "7d3e74a05d7db15bce4ad9ec0658ea98e3f06eeecf16b4c6fff2da457ddc2f34");
    ("a64", String.make 64 'a',
     "ffe054fe7ae0cb6dc65c3af9b61d5209f439851db43d0ba5997337df154668eb");
    ("a65", String.make 65 'a',
     "635361c48bb9eab14198e76ea8ab7f1a41685d6ad62aa9146d301d4f17eb0ae0");
    ("million-a", million_a (),
     "cdc76e5c9914fb9281a1c7e284d73e67f1809a48a497200e046d39ccc7112cd0");
  ]

let mutated input =
  if String.length input = 0 then "\000"
  else
    let bytes = Bytes.of_string input in
    Bytes.set bytes 0 (Char.chr (Char.code (Bytes.get bytes 0) lxor 1));
    Bytes.to_string bytes

let wrong_digest expected =
  let bytes = Bytes.of_string expected in
  Bytes.set bytes 0 (if Bytes.get bytes 0 = '0' then '1' else '0');
  Bytes.to_string bytes

let check_digest label expected actual =
  equal label expected actual;
  require (label ^ ": lowercase hex")
    (String.for_all (function '0' .. '9' | 'a' .. 'f' -> true | _ -> false) actual);
  require (label ^ ": reject wrong digest")
    (not (String.equal (wrong_digest expected) actual))

let check_raw label digest size input expected =
  let bytes = Bytes.of_string input in
  let actual = digest bytes in
  require (label ^ ": raw length") (Bytes.length actual = size);
  check_digest label expected (hex actual);
  equal (label ^ ": input preserved") input (Bytes.to_string bytes);
  require (label ^ ": reject altered input")
    (not (String.equal expected (hex (digest (Bytes.of_string (mutated input))))))

let test_sha256 () =
  List.iter
    (fun (label, input, expected) ->
      check_digest (label ^ ": string") expected (Hash.hex_string input);
      let bytes = Bytes.of_string input in
      check_digest (label ^ ": bytes") expected (Hash.hex_bytes bytes);
      equal (label ^ ": hex input preserved") input (Bytes.to_string bytes);
      check_raw (label ^ ": raw") Hash.sha256_bytes 32 input expected;
      check_digest (label ^ ": backend") expected (Backend.sha256_hex input);
      check_digest (label ^ ": semantic fingerprint") expected
        (Backend.semantic_value_digest input);
      let changed = mutated input in
      List.iter
        (fun (name, actual) ->
          require (label ^ ": altered input rejected by " ^ name)
            (not (String.equal expected actual)))
        [ ("hex_string", Hash.hex_string changed);
          ("hex_bytes", Hash.hex_bytes (Bytes.of_string changed));
          ("backend", Backend.sha256_hex changed);
          ("semantic fingerprint", Backend.semantic_value_digest changed) ])
    sha256_vectors;
  equal "semantic digest algorithm"
    "sha256-normalized-proof-output-value-fingerprint-v1"
    Backend.semantic_value_digest_algorithm

let test_other_hashes () =
  let inputs = [ ""; "abc"; binary; million_a () ] in
  List.iter
    (fun (name, digest, size, expected) ->
      List.iter2
        (fun input expected -> check_raw name digest size input expected)
        inputs expected)
    [
      ("sha3_256", Hash.sha3_256_bytes, 32,
       [ "a7ffc6f8bf1ed76651c14756a061d662f580ff4de43b49fa82d80a4b80f8434a";
         "3a985da74fe225b2045c172d6bd390bd855f086e3e9d525b46bfe24511431532";
         "9b04c091da96b997afb8f2585d608aebe9c4a904f7d52c8f28c7e4d2dd9fba5f";
         "5c8875ae474a3634ba4fd55ec85bffd661f32aca75c6d699d0cdcb6c115891c1" ]);
      ("blake2b_256", Hash.blake2b_256_bytes, 32,
       [ "0e5751c026e543b2e8ab2eb06099daa1d1e5df47778f7787faab45cdf12fe3a8";
         "bddd813c634239723171ef3fee98579b94964e3bb1cb3e427262c8c068d52319";
         "39a7eb9fedc19aabc83425c6755dd90e6f9d0c804964a1f4aaeea3b9fb599835";
         "0741850f36cba4259628355d1073e24ddb9ca0e1bfac36fd39ae5dc2101e23a4" ]);
      ("blake2b_224", Hash.blake2b_224_bytes, 28,
       [ "836cc68931c2e4e3e838602eca1902591d216837bafddfe6f0c8cb07";
         "9bd237b02a29e43bdd6738afa5b53ff0eee178d6210b618e4511aec8";
         "36b87bde0ee2893d8f0e7fe59f60c6cb4a2d8aebdc8b1966380bfd57";
         "8210c7bde6f6facbac4d28df681ce79da473cb1cf286dabda1ac4554" ]);
    ];
  List.iter
    (fun (input, expected) ->
      check_raw "keccak_256" Hash.keccak_256_bytes 32 input expected;
      require "Keccak and SHA3 padding remain distinct"
        (not (Bytes.equal (Hash.keccak_256_bytes (Bytes.of_string input))
                (Hash.sha3_256_bytes (Bytes.of_string input)))))
    [ ("", "c5d2460186f7233c927e7db2dcc703c0e500b653ca82273b7bfad8045d85a470");
      ("\204", "eead6dbfc7340a56caedc044696a168870549a6a7f6f56961e84a54bd9970b8a") ]

let write_file path contents =
  let channel = open_out_bin path in
  Fun.protect ~finally:(fun () -> close_out_noerr channel)
    (fun () -> output_string channel contents)

let expected_status path size digest : Yojson.Safe.t =
  `Assoc
    [ ("path", `String path);
      ("present", `Bool (Option.is_some size));
      ("byteLength", match size with Some n -> `Int n | None -> `Null);
      ("nonEmpty", `Bool (Option.fold ~none:false ~some:(fun n -> n > 0) size));
      ("contentDigest", match digest with Some d -> `String d | None -> `Null);
      ("digestAlgorithm", match digest with Some _ -> `String "sha256" | None -> `Null) ]

let check_file output_dir name size digest =
  let path = Filename.concat output_dir name in
  List.iter
    (fun (label, actual) -> require (name ^ ": " ^ label) (actual = digest))
    [ ("file digest", Backend.file_sha256_digest path);
      ("absolute digest", Backend.absolute_file_sha256_digest path);
      ("artifact digest", Backend.artifact_sha256_digest ~output_dir name) ];
  List.iter
    (fun (label, expected, actual) ->
      equal (name ^ ": " ^ label)
        (Yojson.Safe.to_string expected) (Yojson.Safe.to_string actual))
    [ ("absolute status", expected_status path size digest,
        Backend.absolute_file_sha256_status_json path);
      ("artifact status", expected_status name size digest,
        Backend.artifact_sha256_status_json ~output_dir name) ]

let test_files () =
  let output_dir = Filename.temp_file "cabol-digest-provider-" "" in
  Sys.remove output_dir;
  Unix.mkdir output_dir 0o700;
  let path name = Filename.concat output_dir name in
  Fun.protect
    ~finally:(fun () ->
      Array.iter
        (fun name ->
          let file = path name in
          if (Unix.lstat file).Unix.st_kind = Unix.S_DIR then Unix.rmdir file
          else Sys.remove file)
        (Sys.readdir output_dir);
      Unix.rmdir output_dir)
    (fun () ->
      List.iter
        (fun (name, input, expected) ->
          write_file (path name) input;
          check_file output_dir name (Some (String.length input)) (Some expected);
          require (name ^ ": wrong file digest rejected")
            (Backend.file_sha256_digest (path name) <> Some (wrong_digest expected));
          write_file (path name) (mutated input);
          List.iter
            (fun observed ->
              require (name ^ ": altered file digest exists") (Option.is_some observed);
              require (name ^ ": altered file rejected") (observed <> Some expected))
            [ Backend.file_sha256_digest (path name);
              Backend.absolute_file_sha256_digest (path name);
              Backend.artifact_sha256_digest ~output_dir name ])
        sha256_vectors;
      check_file output_dir "missing" None None;
      Unix.mkdir (path "directory") 0o700;
      check_file output_dir "directory" None None;
      Unix.mkfifo (path "fifo") 0o600;
      check_file output_dir "fifo" None None;
      Unix.symlink (path "missing") (path "dangling");
      check_file output_dir "dangling" None None;
      check_file output_dir "abc/not-a-directory" None None)

let () =
  test_sha256 ();
  test_other_hashes ();
  test_files ();
  print_endline "digest provider characterization: PASS"
