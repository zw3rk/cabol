open OUnit2
open Midnight_product_cli

let parsed args = match parse args with
  | Parsed command -> command
  | _ -> assert_failure "expected a parsed product command"
let invalid args = match parse args with
  | Error _ -> () | _ -> assert_failure "expected an input error"

let tests = "Midnight product grammar" >::: [
  "source check and include" >:: (fun _ ->
    match parsed ["check"; "board.cabol"; "-I"; "copybooks"] with
    | Check {path; scenarios_file; copy_dirs; _} ->
        assert_equal "board.cabol" path;
        assert_equal None scenarios_file;
        assert_equal ["copybooks"] copy_dirs
    | _ -> assert_failure "wrong command");
  "explicit proof" >:: (fun _ ->
    match parsed ["check"; "board"; "--prove"; "scenarios.json"; "--json"] with
    | Check {scenarios_file; common; _} ->
        assert_equal (Some "scenarios.json") scenarios_file;
        assert_bool "JSON output" common.json
    | _ -> assert_failure "wrong command");
  "deployment options" >:: (fun _ ->
    let c = common (parsed ["deploy"; "board"; "--profile"; "profile.json";
      "--network"; "preprod"; "--state-dir"; "state"; "--timeout"; "42";
      "--witness-config"; "witnesses.json"]) in
    assert_equal (Some "profile.json") c.profile_path;
    assert_equal (Some "preprod") c.network;
    assert_equal (Some "state") c.state_directory;
    assert_equal (Some 42) c.timeout_seconds;
    assert_equal (Some "witnesses.json") c.witness_config_path;
    assert_bool "default address output" (not c.json));
  "ABI names and arguments are unchanged" >:: (fun _ ->
    match parsed ["contract"; "address"; "POST-MESSAGE"; "hello world";
      "$(touch sentinel)"; "18446744073709551615"] with
    | Contract {action = Call {entrypoint; arguments; arguments_file}; _} ->
        assert_equal "POST-MESSAGE" entrypoint;
        assert_equal ["hello world"; "$(touch sentinel)";
          "18446744073709551615"] arguments;
        assert_equal None arguments_file
    | _ -> assert_failure "wrong command");
  "read with package" >:: (fun _ ->
    match parsed ["contract"; "address"; "--read"; "--package"; "board"] with
    | Contract {action = Read; package; _} -> assert_equal (Some "board") package
    | _ -> assert_failure "wrong command");
  "describe" >:: (fun _ ->
    match parsed ["contract"; "address"; "--describe"] with
    | Contract {action = Describe; _} -> ()
    | _ -> assert_failure "wrong command");
  "typed argument collection" >:: (fun _ ->
    match parsed ["contract"; "address"; "post_message"; "--args"; "args.json"] with
    | Contract {action = Call {arguments = []; arguments_file; _}; _} ->
        assert_equal (Some "args.json") arguments_file
    | _ -> assert_failure "wrong command");
  "literal option-like argument" >:: (fun _ ->
    match parsed ["contract"; "address"; "POST-MESSAGE"; "--"; "--read"] with
    | Contract {action = Call {arguments; _}; _} -> assert_equal ["--read"] arguments
    | _ -> assert_failure "wrong command");
  "observe transaction" >:: (fun _ ->
    match parsed ["transaction"; "operation"; "status"] with
    | Transaction {operation_id; resume = false; _} -> assert_equal "operation" operation_id
    | _ -> assert_failure "wrong command");
  "resume transaction" >:: (fun _ ->
    match parsed ["transaction"; "operation"; "resume"] with
    | Transaction {resume = true; _} -> () | _ -> assert_failure "wrong command");
  "legacy untouched" >:: (fun _ ->
    assert_equal Unhandled (parse ["compile"; "board.cabol"]);
    assert_equal Unhandled (parse []));
  "command help" >:: (fun _ ->
    match parse ["deploy"; "--help"] with Help _ -> ()
    | _ -> assert_failure "expected help");
  "invalid command combinations" >:: (fun _ ->
    List.iter invalid [
      ["check"]; ["check"; "a"; "b"]; ["deploy"; "board"; "--prove"; "s"];
      ["deploy"; "board"; "--profile"]; ["deploy"; "board"; "--profile"; ""];
      ["deploy"; "board"; "--timeout"; "0"];
      ["deploy"; "board"; "--timeout"; "-1"];
      ["deploy"; "board"; "--timeout"; "nan"];
      ["deploy"; "board"; "--network"; "preprod"; "--network"; "mainnet"];
      ["contract"; "address"]; ["contract"; "address"; "--read"; "--describe"];
      ["contract"; "address"; "--read"; "POST-MESSAGE"];
      ["contract"; "address"; "POST-MESSAGE"; "value"; "--args"; "args.json"];
      ["transaction"; "operation"; "resubmit"];
      ["transaction"; "operation"; "status"; "extra"];
      ["check"; "board"; "--unknown-secret"]]);
  "errors do not echo values" >:: (fun _ ->
    match parse ["deploy"; "board"; "--timeout"; "private-value-needle"] with
    | Error message -> assert_bool "private value not in error"
        (let needle = "private-value-needle" in
         let rec contains i =
           i + String.length needle <= String.length message &&
           (String.sub message i (String.length needle) = needle || contains (i + 1))
         in not (contains 0))
    | _ -> assert_failure "expected error")
]
let () = run_test_tt_main tests
