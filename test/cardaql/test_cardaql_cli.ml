open OUnit2
open Cardaql_test_support

let exe = "../../src/cardaql/cardaql_main.exe"
let run args =
  match Pluc.run_contained ~program:exe ~argv:(Array.of_list (exe :: args))
    ~environment:(Unix.environment ()) ~cwd:(Sys.getcwd ())
    ~stdin:Pluc.Dev_null_stdin ~wall_seconds:90.0
    ~term_grace_seconds:0.25 ~kill_grace_seconds:0.5
    ~output_bytes:Pluc.max_output_bytes with
  | Error failure -> assert_failure (Pluc.contained_failure_message failure)
  | Ok result ->
      let code = match result.Pluc.status with Pluc.Exited c -> c | _ -> 255 in
      code, Bytes.to_string result.stdout, Bytes.to_string result.stderr
let succeeds args =
  let code, out, err = run args in
  assert_equal ~msg:(String.concat " " args ^ "\n" ^ err ^ out) ~printer:string_of_int 0 code;
  out, err
let write path s = Out_channel.with_open_bin path (fun oc -> output_string oc s)
let rec remove path =
  if (Unix.lstat path).Unix.st_kind = Unix.S_DIR then begin
    Array.iter (fun name -> remove (Filename.concat path name)) (Sys.readdir path);
    Unix.rmdir path
  end else Sys.remove path
let with_scratch f =
  let path = Filename.temp_file ~temp_dir:"." ".cardaql-cli-" "" in
  Sys.remove path; Unix.mkdir path 0o700;
  Fun.protect ~finally:(fun () -> remove path) (fun () -> f path)
let sample = "TARGET CARDANO_UPLC_V3; CREATE VALIDATOR Seven (SPENDING) DATUM d INT AS ASSERT seven: d = 7;\n"
let with_source f = with_scratch (fun dir ->
  let path = Filename.concat dir "seven.upql" in write path sample; f dir path)

let test_version_help _ =
  let out, _ = succeeds ["version"] in
  assert_bool "language identity" (contains out "cardaql" && contains out "language_id=cardaql");
  let out, err = succeeds ["help"] in
  List.iter (fun word -> assert_bool ("help names " ^ word) (contains (out ^ err) word))
    ["compile"; "check"; "run"; "eval"; "cost"; "test"; "blaster"]

let test_compile_order_and_map _ = with_source (fun dir path ->
  let out1 = Filename.concat dir "before.uplc" in
  let out2 = Filename.concat dir "after.uplc" in
  ignore (succeeds ["compile"; "-O1"; "-o"; out1; "--source-map"; path]);
  ignore (succeeds ["compile"; path; "--source-map"; "-o"; out2; "-O1"]);
  assert_equal ~msg:"flag order preserves output" (read_file out1) (read_file out2);
  let map = read_file (out1 ^ ".map") in
  assert_bool "source map names source" (contains map "seven.upql");
  assert_bool "source map version" (contains map "\"version\":3" || contains map "\"version\": 3");
  ignore (succeeds ["check"; "-O0"; path]);
  ignore (succeeds ["check"; path; "-O3"]);
  let flat = Filename.concat dir "out.flat" in
  ignore (succeeds ["compile"; "--flat"; path; "-o"; flat]);
  assert_bool "Flat artifact nonempty" (String.length (read_file flat) > 0);
  List.iter (fun level -> ignore (succeeds ["compile"; level; path])) ["-O0"; "-O2"; "-O3"])

let test_bare_unchecked _ = with_source (fun dir path ->
  let out = Filename.concat dir "unchecked.uplc" in
  ignore (succeeds ["compile"; "--unchecked"; path; "-o"; out]);
  assert_bool "unchecked classes in source map" (contains (read_file (out ^ ".map")) "unchecked");
  ignore (succeeds ["run"; path; "--unchecked"; "--datum"; "07"]);
  ignore (succeeds ["check"; path; "--unchecked"; "--checked=all"]);
  let code, _, _ = run ["run"; "--unchecked"; "--datum"; "06"; path] in
  assert_bool "unchecked retains user assertion" (code <> 0))

let test_run_eval_cost _ = with_source (fun _ path ->
  List.iter (fun command ->
    let out1, _ = succeeds [command; "--datum"; "07"; path] in
    let out2, _ = succeeds [command; path; "--datum"; "07"] in
    assert_equal ~msg:"input flag order" out1 out2;
    ignore (succeeds [command; "--pluc"; path; "--datum"; "07"]);
    let code, _, _ = run [command; path; "--datum"; "06"] in
    assert_bool "wrong datum rejects" (code <> 0)) ["run"; "eval"];
  let out, _ = succeeds ["cost"; "--datum"; "07"; path] in
  List.iter (fun key -> assert_bool ("cost field " ^ key) (contains out key))
    ["flat_bytes="; "ast_size="; "cpu="; "mem="];
  assert_bool "authoritative measured CPU" (not (contains out "cpu=none")))

let test_annotation_runner _ = with_scratch (fun dir ->
  let path = Filename.concat dir "tests.upql" in
  write path "CREATE VALIDATOR Fee (SPENDING) AS ASSERT fee_positive: tx_info.fee > 0;\n-- @test 'positive fee'\n-- @set fee = 2\n-- @expect accept\n-- @end\n-- @test 'zero fee'\n-- @set fee = 0\n-- @expect reject\n-- @end\n";
  ignore (succeeds ["test"; "-O1"; path]);
  ignore (succeeds ["test"; path; "--unchecked"]))

let test_blaster_emission _ = with_source (fun dir path ->
  write path (sample ^ "BLASTER INVARIANT positive: d > 0;\n");
  let out = Filename.concat dir "proof" in
  let stdout, _ = succeeds ["blaster"; "-o"; out; path] in
  assert_bool "emission is not proof" (contains stdout "not yet proved");
  let manifest = read_file (Filename.concat out "manifest.json") in
  assert_bool "honest manifest" (contains manifest "emitted-not-proved");
  List.iter (fun name ->
    assert_bool (name ^ " emitted") (Sys.file_exists (Filename.concat out name)))
    ["artifacts/validator.uplc"; "artifacts/invariant_0.uplc"; "CabolBlaster/Theorems.lean"];
  (* Replay the emitted files themselves: d=1 satisfies the invariant but
     not the validator's d=7 assertion, proving independent compilation. *)
  let replay file expected =
    let script = Filename.concat out ("artifacts/" ^ file) in
    let ctx = context (spending (uI 1)) in
    match Pluc.run_contained ~program:"pluc"
      ~argv:[|"pluc"; "--arg"; Pluc.data_constant ctx; script|]
      ~environment:(Unix.environment ()) ~cwd:(Sys.getcwd ())
      ~stdin:Pluc.Dev_null_stdin ~wall_seconds:30.0
      ~term_grace_seconds:0.25 ~kill_grace_seconds:0.5
      ~output_bytes:Pluc.max_output_bytes with
    | Error failure -> assert_failure (Pluc.contained_failure_message failure)
    | Ok result ->
        let text = Bytes.to_string result.Pluc.stdout ^ Bytes.to_string result.stderr in
        if expected then
          assert_bool ("emitted invariant accepts d=1: " ^ text)
            (result.status = Pluc.Exited 0 && contains text "(con unit ())")
        else
          assert_bool ("emitted validator rejects d=1: " ^ text)
            (result.status <> Pluc.Exited 0 && contains text "Encountered error term")
  in
  replay "validator.uplc" false;
  replay "invariant_0.uplc" true)

let test_clean_failure_and_source_protection _ = with_source (fun dir path ->
  let original = read_file path in
  let code, _, err = run ["compile"; path; "-o"; path] in
  assert_bool "source path overwrite rejected" (code <> 0 && contains err "distinct");
  assert_equal original (read_file path);
  let code, _, _ = run ["compile"; path; "--map-output"; Filename.concat dir "map"] in
  assert_bool "map without output rejected" (code <> 0);
  let code, _, _ = run ["check"; path; "--unknown"] in
  assert_bool "unknown flag rejected" (code <> 0);
  let code, _, err = run ["compile"; Filename.concat dir "missing.upql"] in
  assert_bool "unreadable file diagnosed" (code <> 0 && contains err "cannot read"))

let test_shared_spending_fixture_shape _ =
  let datum_option (d : U.data) = match d with
    | U.Constr (_, [_tx; _redeemer; U.Constr (purpose, [_outref; maybe])]) ->
        assert_equal ~printer:Z.to_string Z.one purpose;
        maybe
    | _ -> assert_failure "shared CLI fixture is not Spending ScriptContext"
  in
  let make datum =
    Cabol_backend.Cli_eval.spending_context_data ~datum ~redeemer:None |> datum_option
  in
  assert_equal ~msg:"Just datum uses tag zero" (uC 0 [uI 7]) (make (Some (uI 7)));
  assert_equal ~msg:"Nothing datum uses tag one" (uC 1 []) (make None)

let () = run_test_tt_main ("cardaql_cli" >::: [
  "shared Spending fixture Maybe tags" >:: test_shared_spending_fixture_shape;
  "version and help" >:: test_version_help;
  "compile order map and optimization" >:: test_compile_order_and_map;
  "bare unchecked" >:: test_bare_unchecked;
  "run eval and measured cost" >:: test_run_eval_cost;
  "SQL comment test annotations" >:: test_annotation_runner;
  "Blaster obligation emission" >:: test_blaster_emission;
  "clean failures preserve source" >:: test_clean_failure_and_source_protection ])
