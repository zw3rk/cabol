open OUnit2
let source = Sys.getenv "CABOL_BOARD_SOURCE"
let tests = "Midnight offline source checks" >::: [
  "board checks without tools or providers" >:: (fun _ ->
    match Midnight_product_commands.check_source ~copy_dirs:[] source with
    | Ok report ->
        let open Yojson.Safe.Util in
        assert_equal (`String "source") (member "kind" report);
        assert_equal (`String "not-requested") (member "proofVerified" report);
        assert_equal (`Bool false) (member "artifactReady" report);
        assert_equal 2 (report |> member "circuits" |> to_list |> List.length)
    | Error _ -> assert_failure "valid board source rejected");
  "missing source is input failure" >:: (fun _ ->
    match Midnight_product_commands.check_source ~copy_dirs:[] "/missing source.cabol" with
    | Error e -> assert_equal 2 e.exit_code | Ok _ -> assert_failure "missing source accepted");
  "unsupported syntax rejected" >:: (fun _ ->
    let path = Filename.temp_file "cabol source " ".cabol" in
    let ch = open_out path in output_string ch "not valid source"; close_out ch;
    Fun.protect ~finally:(fun () -> Sys.remove path) (fun () ->
      match Midnight_product_commands.check_source ~copy_dirs:[] path with
      | Error e -> assert_equal 2 e.exit_code | Ok _ -> assert_failure "bad source accepted"))
]
let () = run_test_tt_main tests
