open OUnit2
module Emit = Cabol_midnight.Direct_zkir_emit

let ir =
  match Cabol_parser.Parse.parse_and_validate_file (Sys.getenv "CABOL_BOARD_SOURCE") with
  | Ok program -> Cabol_midnight.Midnight_ir.lower_program program
  | Error _ -> failwith "board source fixture must parse"

let with_minor value run =
  let name = "CABOL_MIDNIGHT_IR_MINOR" in
  let previous = Option.value (Sys.getenv_opt name) ~default:"" in
  Unix.putenv name value;
  Fun.protect ~finally:(fun () -> Unix.putenv name previous) run

let check expected files =
  assert_bool "provable board has candidate sources" (files <> []);
  List.iter (fun (_, _, text) ->
    let open Yojson.Safe.Util in
    let json = Yojson.Safe.from_string text in
    assert_equal expected (json |> member "version" |> member "minor" |> to_int);
    match Cabol_midnight.Zkir_binary_emit.serialize_json_text text with
    | Ok bytes -> assert_bool "candidate serializes" (String.length bytes > 0)
    | Error error -> assert_failure (Cabol_midnight.Zkir_binary_emit.error_to_string error)
  ) files

let () =
  run_test_tt_main ("explicit product emitter profile" >::: [
    "profile 0 overrides ambient 1" >:: (fun _ -> with_minor "1" (fun () ->
      check 0 (Emit.official_ir_source_candidate_files ~ir_minor:0 ir)));
    "profile 1 overrides ambient 0" >:: (fun _ -> with_minor "0" (fun () ->
      check 1 (Emit.official_ir_source_candidate_files ~ir_minor:1 ir)));
    "legacy defaults stay compatible" >:: (fun _ -> with_minor "0" (fun () ->
      check 0 (Emit.official_ir_source_candidate_files ir)));
    "explicit invalid minor refuses" >:: (fun _ ->
      assert_raises (Invalid_argument "Unsupported ZKIR IR minor")
        (fun () -> ignore (Emit.official_ir_source_candidate_files ~ir_minor:2 ir)));
    "product ABI describes the actual package" >:: (fun _ ->
      let open Yojson.Safe.Util in
      let abi = Cabol_midnight.Backend.product_abi ir |> Yojson.Safe.from_string in
      assert_equal "direct-zkir" (abi |> member "backendMode" |> to_string);
      assert_equal "manifest.json" (abi |> member "sourceArtifacts" |> member "manifest" |> to_string);
      assert_equal `Null (abi |> member "officialZkir");
      assert_equal `Null (abi |> member "sourceArtifacts" |> member "compact"))
  ])
