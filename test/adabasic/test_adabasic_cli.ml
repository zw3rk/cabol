(** The [adabasic] executable: compile/check through the single lowering
    path, [-O] levels, [--validator], SUB-PARAM-1 [--param]/[--params]
    application (hash-after-apply must equal the library's applied
    artifact), Source Map v3 sidecar, and refusal exit codes. *)

open OUnit2
open Ab_support

let cli = Sys.getenv "ADABASIC_CLI"
let examples = "../../examples/adabasic"

let run ?(stderr_to = "/dev/null") args =
  Sys.command
    (Printf.sprintf "%s %s >/dev/null 2>%s" (Filename.quote cli)
       (String.concat " " (List.map Filename.quote args))
       (Filename.quote stderr_to))

let tmp suffix = Filename.temp_file "adabasic_cli_" suffix

let test_compile_matches_library _ =
  let path = Filename.concat examples "english_auction_cu005.abas" in
  let src = read_file path in
  List.iter
    (fun (flag, level) ->
      let out = tmp ".uplc" in
      assert_equal ~printer:string_of_int 0
        (run [ "compile"; path; flag; "-o"; out; "--source-map" ]);
      assert_equal ~msg:("CLI artifact equals library artifact " ^ flag)
        (compile_text ~filename:path level src)
        (read_file out);
      assert_bool "source map sidecar" (Sys.file_exists (out ^ ".map")))
    [ ("-O3", O.O3); ("-O1", O.O1) ]

let test_param_application _ =
  let path = Filename.concat examples "family/fc01_vesting.abas" in
  let src = read_file path in
  let ben = Bytes.make 28 'B' in
  let hex =
    String.concat ""
      (List.init 28 (fun i -> Printf.sprintf "%02x" (Char.code (Bytes.get ben i))))
  in
  let want =
    compile_text ~validator:"Claim"
      ~params:[ ("beneficiary", uB ben); ("deadline", uI 1000) ]
      ~filename:path O.O3 src
  in
  let out = tmp ".uplc" in
  assert_equal ~printer:string_of_int 0
    (run
       [ "compile"; path; "--validator"; "Claim"; "--param";
         "Beneficiary=" ^ hex; "--param"; "Deadline=1000"; "-o"; out ]);
  assert_equal ~msg:"--param equals applied library artifact" want (read_file out);
  let side = tmp ".json" in
  let oc = open_out side in
  output_string oc
    (Printf.sprintf {|{"params": {"Beneficiary": "%s", "Deadline": 1000}}|} hex);
  close_out oc;
  let out2 = tmp ".uplc" in
  assert_equal ~printer:string_of_int 0
    (run [ "compile"; path; "--validator"; "Claim"; "--params"; side; "-o"; out2 ]);
  assert_equal ~msg:"--params sidecar equals applied library artifact" want
    (read_file out2);
  (* audit form: no values -> curried, different artifact *)
  let out3 = tmp ".uplc" in
  assert_equal ~printer:string_of_int 0
    (run [ "compile"; path; "--validator"; "Claim"; "-o"; out3 ]);
  assert_bool "audit form differs from applied" (read_file out3 <> want)

let test_refusals _ =
  let path = Filename.concat examples "family/fc01_vesting.abas" in
  let err = tmp ".err" in
  assert_equal ~msg:"two validators need --validator" ~printer:string_of_int 1
    (run ~stderr_to:err [ "compile"; path ]);
  assert_bool "ABAS-E2502" (includes (read_file err) "ABAS-E2502");
  assert_equal ~printer:string_of_int 1
    (run [ "compile"; path; "--validator"; "Claim"; "--param"; "Nope=00" ]);
  assert_equal ~printer:string_of_int 1
    (run [ "compile"; path; "--validator"; "Claim"; "--param"; "Beneficiary=zz" ]);
  let bad = tmp ".abas" in
  let oc = open_out bad in
  output_string oc
    "CONTRACT T\nTARGET Cardano.PlutusV3\nVALIDATOR M SPENDING CONTEXT Ctx\n  GOTO Done\n  ACCEPT\nEND VALIDATOR\nEND CONTRACT\n";
  close_out oc;
  assert_equal ~printer:string_of_int 1 (run ~stderr_to:err [ "compile"; bad ]);
  assert_bool "ABAS-E2302 on stderr" (includes (read_file err) "ABAS-E2302");
  assert_equal ~printer:string_of_int 1 (run [ "check"; bad ]);
  assert_equal ~printer:string_of_int 1 (run [ "compile"; "/nonexistent.abas" ]);
  assert_equal ~printer:string_of_int 0 (run [ "version" ])

let test_examples_check _ =
  Array.iter
    (fun f ->
      if Filename.check_suffix f ".abas" then
        assert_equal ~msg:f ~printer:string_of_int 0
          (run [ "check"; Filename.concat examples f ]))
    (Sys.readdir examples)

let suite =
  "adabasic_cli"
  >::: [
        "compile-matches-library" >:: test_compile_matches_library;
        "param-application" >:: test_param_application;
        "refusals" >:: test_refusals;
        "examples-check" >:: test_examples_check;
      ]

let () = run_test_tt_main suite
