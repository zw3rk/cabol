open OUnit2
open Midnight_product_config
let common : Midnight_product_cli.common = {profile_path=None;network=None;
  state_directory=None;witness_config_path=None;timeout_seconds=None;json=false;
  zkir_version=None;ledger_version=None;ir_major=None}
let env entries key = List.assoc_opt key entries
let fixture () = match Midnight_product_json.read_file (Sys.getenv "CABOL_PROTOCOL_FIXTURE") with
  | Ok (`Assoc xs) -> List.assoc "profile" xs
  | _ -> assert_failure "profile fixture unavailable"
let write path json = let ch = open_out path in
  output_string ch (Yojson.Safe.to_string json); close_out ch
let temporary action =
  let path = Filename.temp_file "cabol config literal $() " ".json" in
  Fun.protect ~finally:(fun () -> Sys.remove path) (fun () -> action path)
let tests = "Midnight profile selection" >::: [
  "XDG state directory" >:: (fun _ ->
    assert_equal (Ok "/tmp/state/cabol/midnight")
      (state_directory ~getenv:(env ["XDG_STATE_HOME","/tmp/state";"HOME","/tmp/home"]) common));
  "HOME fallback" >:: (fun _ ->
    assert_equal (Ok "/tmp/home/.local/state/cabol/midnight")
      (state_directory ~getenv:(env ["HOME","/tmp/home"]) common));
  "explicit state directory" >:: (fun _ ->
    assert_equal (Ok (absolute "state with spaces"))
      (state_directory ~getenv:(env []) {common with state_directory=Some "state with spaces"}));
  "invalid environment does not fallback" >:: (fun _ ->
    match state_directory ~getenv:(env ["XDG_STATE_HOME","";"HOME","/tmp/home"]) common with
    | Error e -> assert_equal 2 e.exit_code | Ok _ -> assert_failure "empty explicit state root accepted");
  "canonical profile before legacy" >:: (fun _ -> temporary (fun profile ->
    write profile (fixture ());
    match load ~getenv:(env ["HOME","/tmp/home";"CABOL_MIDNIGHT_PROFILE",profile;
      "CABOL_MIDNIGHT_OFFICIAL_PROFILE","/missing legacy profile"]) common with
    | Ok selected -> assert_equal profile selected.profile_path;
        assert_equal "preprod" selected.tool_profile.network_id
    | Error _ -> assert_failure "canonical profile rejected"));
  "explicit invalid profile cannot fallback" >:: (fun _ -> temporary (fun profile ->
    write profile (fixture ());
    match load ~getenv:(env ["HOME","/tmp/home";"CABOL_MIDNIGHT_PROFILE",profile])
      {common with profile_path=Some "/missing explicit profile"} with
    | Error _ -> () | Ok _ -> assert_failure "explicit profile ignored"));
  "installed default profile works without user selection" >:: (fun _ -> temporary (fun profile ->
    write profile (fixture ());
    match load ~getenv:(env ["HOME","/tmp/home";"CABOL_MIDNIGHT_DEFAULT_PROFILE",profile]) common with
    | Ok selected -> assert_equal profile selected.profile_path
    | Error _ -> assert_failure "installed default unavailable"));
  "invalid user profile cannot fallback to installed default" >:: (fun _ -> temporary (fun profile ->
    write profile (fixture ());
    List.iter (fun variable ->
      match load ~getenv:(env ["HOME","/tmp/home";variable,"/missing selected profile";
        "CABOL_MIDNIGHT_DEFAULT_PROFILE",profile]) common with
      | Error _ -> () | Ok _ -> assert_failure "invalid user choice silently ignored")
      ["CABOL_MIDNIGHT_PROFILE";"CABOL_MIDNIGHT_OFFICIAL_PROFILE"]));
  "wrong network and mainnet fail closed" >:: (fun _ -> temporary (fun profile ->
    write profile (fixture ());
    List.iter (fun network -> match load ~getenv:(env ["HOME","/tmp/home"])
      {common with profile_path=Some profile;network=Some network} with
      | Error _ -> () | Ok _ -> assert_failure "wrong network accepted") ["devnet";"mainnet"]));
  "profile JSON remains private on errors" >:: (fun _ -> temporary (fun profile ->
    let json = fixture () in
    let json = match json with `Assoc xs -> `Assoc (("networkId",`String "private-needle")::List.remove_assoc "networkId" xs) | _ -> json in
    write profile json;
    match load ~getenv:(env ["HOME","/tmp/home"]) {common with profile_path=Some profile} with
    | Error e -> assert_equal "Runtime environment unavailable" e.message
    | Ok _ -> assert_failure "unsupported profile accepted"));
  "runtime runner path requires installed absolute reference" >:: (fun _ ->
    assert_equal (Ok "/nix/store/example/bin/cabol-midnight-runtime")
      (runner ~getenv:(env ["CABOL_MIDNIGHT_RUNTIME_RUNNER","/nix/store/example/bin/cabol-midnight-runtime"]) ());
    assert_bool "relative runner rejected"
      (Result.is_error (runner ~getenv:(env ["CABOL_MIDNIGHT_RUNTIME_RUNNER","runner"]) ())))
]
let () = run_test_tt_main tests
