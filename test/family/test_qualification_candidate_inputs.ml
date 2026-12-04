open OUnit2
module Input = Qualification_candidate_inputs.For_test
let reject action = try action (); false with
  | Invalid_argument _ | Family_strict_json.Duplicate_key _ | Family_strict_json.Invalid_json _ -> true
let test_json _ =
  List.iter (fun bytes -> assert_bool ("reject " ^ bytes)
      (reject (fun () -> ignore (Input.parse (Bytes.of_string bytes)))))
    ["{\"a\":1,\"a\":2}"; "{\"a\":1,\"\\u0061\":2}"; "1e999"; "-1e999";
     "{\"nested\":[1e999]}"; "NaN"; "Infinity"];
  List.iter (fun bytes -> ignore (Input.parse (Bytes.of_string bytes)))
    ["1.25"; "{\"nested\":[1e100,-2]}"; "[true,null,\"plain\"]"]
let test_same_compile _ =
  (* Neutral byte fixtures exercise the join only; they contain no acceptance,
     route verdict, reviewer or publication data. *)
  let bytes = Bytes.of_string in
  let source = bytes "neutral source" and pretty = bytes "neutral compiled bytes" in
  let row = `Assoc ["compile", `Assoc ["source_path", `String "neutral.source";
      "source", `Assoc ["path", `String "s"];
      "pretty_uplc", `Assoc ["path", `String "p"]]] in
  let payloads = ["s",source; "p",pretty] in
  let check sources source_path source pretty =
    Input.check_same_compile ~sources ~payloads ~source_path ~source ~pretty in
  check [row] "neutral.source" source pretty;
  List.iter (fun action -> assert_bool "misbound source/UPLC rejected" (reject action))
    [(fun () -> check [] "neutral.source" source pretty);
     (fun () -> check [row;row] "neutral.source" source pretty);
     (fun () -> check [row] "other.source" source pretty);
     (fun () -> check [row] "neutral.source" (bytes "changed") pretty);
     (fun () -> check [row] "neutral.source" source (bytes "changed"))]
let test_descriptor _ =
  let directory = Filename.temp_file "qualification-input-tests-" ".tmp" in
  Sys.remove directory; Unix.mkdir directory 0o700;
  let directory = Unix.realpath directory in
  let path = Filename.concat directory "payload" in
  let bytes = "neutral bytes" in
  let store bytes = Out_channel.with_open_bin path (fun channel -> output_string channel bytes) in
  store bytes;
  let desc = `Assoc ["path", `String "payload"; "bytes", `Int (String.length bytes);
      "sha256", `String (Cabol_common.Sha256.hex_string bytes)] in
  Fun.protect ~finally:(fun () ->
      Array.iter (fun name -> Unix.unlink (Filename.concat directory name)) (Sys.readdir directory);
      Unix.rmdir directory) (fun () ->
      assert_equal ("payload", Bytes.of_string bytes) (Input.descriptor directory desc);
      store (bytes ^ "changed");
      assert_bool "stale payload" (reject (fun () -> ignore (Input.descriptor directory desc)));
      store bytes;
      Unix.link path (Filename.concat directory "hard");
      assert_bool "hard-linked payload" (reject (fun () -> ignore (Input.descriptor directory desc)));
      Unix.unlink (Filename.concat directory "hard");
      Unix.unlink path; Unix.symlink "missing" path;
      assert_bool "symlink payload" (reject (fun () -> ignore (Input.descriptor directory desc))))
let () = run_test_tt_main ("private-qualification-inputs" >::: [
    "strict finite JSON" >:: test_json;
    "same compile source and UPLC binding" >:: test_same_compile;
    "actual descriptor bytes and file ownership" >:: test_descriptor])
