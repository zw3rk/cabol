open OUnit2
open Midnight_product_bridge
let json text = match Midnight_product_json.parse text with
  | Ok value -> value | Error _ -> assert_failure "valid JSON rejected"
let success operation result = Yojson.Safe.to_string (`Assoc [
  "format",`String "cabol-midnight-product-result"; "version",`Int 1;
  "ok",`Bool true; "operation",`String operation; "result",result])
let accepted text = match parse_response ~operation:"read" ~process_exit:0 text with
  | Ok response -> assert_equal 0 response.exit_code
  | Error _ -> assert_failure "valid response rejected"
let rejected ?(process_exit=0) text =
  match parse_response ~operation:"read" ~process_exit text with
  | Error e -> assert_equal 4 e.exit_code
  | Ok _ -> assert_failure "invalid response accepted"
let fixture source action =
  let path = Filename.temp_file "cabol bridge literal $() " ".py" in
  let ch = open_out_bin path in
  output_string ch ("#!/usr/bin/env python3\n" ^ source ^ "\n"); close_out ch;
  Unix.chmod path 0o700;
  Fun.protect ~finally:(fun () -> Sys.remove path) (fun () -> action path)
let request operation = `Assoc ["operation",`String operation;
  "operationId",`String "expected";
  "arguments",`List [`String "$(literal); spaces"]]
let tests = "Midnight JSON bridge" >::: [
  "standard JSON and lossless integers" >:: (fun _ ->
    assert_equal (`Assoc ["x",`Intlit "18446744073709551615"])
      (json "{\"x\":18446744073709551615}"));
  "strict JSON negative forms" >:: (fun _ ->
    List.iter (fun text -> match Midnight_product_json.parse text with
      | Error _ -> () | Ok _ -> assert_failure "nonstandard JSON accepted")
      ["{\"x\":1}// harmless comment\n"; "{\"x\":1,\"x\":2}";
       "{\"x\":{\"n\":1,\"n\":2}}"; "NaN"; "(1,2)";
       "{\"x\":\"unescaped\nline\"}"; "{} {}"; "\255";
       "+1"; "01"; "1."; "1e"; "0x10"; "1_000"; "1e400"]);
  "escaped strings remain data" >:: (fun _ ->
    assert_equal (`String "// literal \n text") (json "\"// literal \\n text\""));
  "success response" >:: (fun _ -> accepted (success "read" (`Assoc [])));
  "reject malformed protocol" >:: (fun _ ->
    List.iter rejected ["private-needle"; "{}";
      success "deploy" (`Assoc []); success "read" (`List []);
      (success "read" (`Assoc [])) ^ "\n{}";
      "{\"format\":\"cabol-midnight-product-result\",\"version\":1,\"ok\":true,\"operation\":\"read\",\"result\":{},\"secret\":\"private-needle\"}" ]);
  "process exit agrees with response" >:: (fun _ ->
    rejected ~process_exit:6 (success "read" (`Assoc [])));
  "runtime errors use fixed local messages" >:: (fun _ ->
    let text = "{\"format\":\"cabol-midnight-product-result\",\"version\":1,\"ok\":false,\"error\":{\"code\":\"MIDNIGHT-PRODUCT-INPUT\",\"message\":\"private-needle\",\"exitCode\":2}}" in
    match parse_response ~operation:"read" ~process_exit:2 text with
    | Error e -> assert_equal 2 e.exit_code; assert_equal "Invalid runtime input" e.message
    | Ok _ -> assert_failure "expected runtime error");
  "write operation identity cannot change" >:: (fun _ ->
    let text = success "deploy" (`Assoc ["operationId",`String "other";"exitCode",`Int 0]) in
    match parse_response ~operation:"deploy" ~operation_id:"expected" ~process_exit:0 text with
    | Error e -> assert_equal 7 e.exit_code; assert_equal (Some "expected") e.operation_id
    | Ok _ -> assert_failure "operation retargeting accepted");
  "pending outcome remains distinct" >:: (fun _ ->
    let text = success "deploy" (`Assoc ["operationId",`String "expected";"exitCode",`Int 7]) in
    match parse_response ~operation:"deploy" ~operation_id:"expected" ~process_exit:7 text with
    | Ok r -> assert_equal 7 r.exit_code
    | Error _ -> assert_failure "pending response rejected");
  "status and resume replies bind the requested operation" >:: (fun _ ->
    List.iter (fun operation ->
      let parse result = parse_response ~operation ~operation_id:"expected" ~process_exit:0 (success operation result) in
      (match parse (`Assoc ["operationId",`String "expected"]) with
       | Ok _ -> () | Error _ -> assert_failure "matching reconciliation identity rejected");
      List.iter (fun result -> match parse result with
        | Error e -> assert_equal 4 e.exit_code
        | Ok _ -> assert_failure "unbound reconciliation identity accepted")
        [`Assoc [];`Assoc ["operationId",`String "other"]])
      ["transaction-status";"transaction-resume"]);
  "status and resume preserve documented local exit codes" >:: (fun _ ->
    List.iter (fun operation -> List.iter (fun code ->
      let result = `Assoc ["operationId",`String "expected";"exitCode",`Int code;
        "phase",`String "reconciled";"status",`String "failure"] in
      match parse_response ~operation ~operation_id:"expected" ~process_exit:code
          (success operation result) with
      | Ok response -> assert_equal code response.exit_code
      | Error _ -> assert_failure "documented local outcome rejected") [1;2;3;4;5;7])
      ["transaction-status";"transaction-resume"]);
  "status and resume reject out-of-range or mismatched exit codes" >:: (fun _ ->
    List.iter (fun operation -> List.iter (fun (code,process_exit) ->
      let result = `Assoc ["operationId",`String "expected";"exitCode",`Int code] in
      match parse_response ~operation ~operation_id:"expected" ~process_exit
          (success operation result) with
      | Error e -> assert_equal 4 e.exit_code
      | Ok _ -> assert_failure "invalid local outcome accepted") [(-1,-1);(8,8);(4,0)])
      ["transaction-status";"transaction-resume"]);
  "strict file JSON" >:: (fun _ ->
    let path = Filename.temp_file "cabol json " ".json" in
    Fun.protect ~finally:(fun () -> Sys.remove path) (fun () ->
      let write text = let ch = open_out path in output_string ch text; close_out ch in
      write "{\"ok\":true}";
      assert_equal (Ok (`Assoc ["ok",`Bool true])) (Midnight_product_json.read_file path);
      write "{}// comment";
      assert_bool "invalid file rejected" (Result.is_error (Midnight_product_json.read_file path))));
  "bounded argv bridge preserves data" >:: (fun _ ->
    fixture "import json,sys\nr=json.load(sys.stdin)\nassert r['arguments']==['$(literal); spaces']\nprint(json.dumps({'format':'cabol-midnight-product-result','version':1,'ok':True,'operation':'read','result':{}}))"
      (fun runner -> match invoke ~runner ~timeout_seconds:5. ~request:(request "read") () with
       | Ok r -> assert_equal 0 r.exit_code | Error _ -> assert_failure "bridge transport failed"));
  "write timeout preserves recovery identity" >:: (fun _ ->
    fixture "import time\ntime.sleep(5)" (fun runner ->
      match invoke ~runner ~timeout_seconds:0.1 ~request:(request "deploy") () with
      | Error e -> assert_equal 7 e.exit_code; assert_equal (Some "expected") e.operation_id
      | Ok _ -> assert_failure "timeout accepted"));
  "operation ID utility" >:: (fun _ ->
    fixture "import sys\nassert sys.argv[1:]==['--new-operation-id']\nprint('11111111-2222-4333-8444-555555555555')"
      (fun runner -> assert_equal (Ok "11111111-2222-4333-8444-555555555555")
        (new_operation_id ~runner ())))
]
let () = run_test_tt_main tests
