(* Real CLI calls, bounded and shell-free. All temporary artifacts stay in cwd. *)
open OUnit2
let () = Unix.putenv "TMPDIR" (Sys.getcwd ())
module P = Cabol_backend.Pluc_process

let exe =
  let path = Filename.concat (Filename.dirname Sys.executable_name)
      "../../src/uplc_c/uplcc_main.exe" in
  if Filename.is_relative path then Filename.concat (Sys.getcwd ()) path else path

let read path = In_channel.with_open_bin path In_channel.input_all
let write path text = Out_channel.with_open_bin path (fun oc -> output_string oc text)
let contains text part =
  let n = String.length text and m = String.length part in
  let rec search i = i + m <= n &&
    (String.sub text i m = part || search (i+1)) in search 0

let invoke args =
  match P.run_contained ~program:exe ~argv:(Array.of_list (exe::args))
      ~environment:(Unix.environment ()) ~cwd:(Sys.getcwd ()) ~stdin:P.Dev_null_stdin
      ~wall_seconds:90. ~term_grace_seconds:1. ~kill_grace_seconds:1.
      ~output_bytes:(2 * 1024 * 1024) with
  | Error e -> assert_failure (P.contained_failure_message e)
  | Ok result ->
      let code = match result.status with P.Exited n -> n | P.Signaled n -> 128+n in
      code, Bytes.to_string result.stdout ^ Bytes.to_string result.stderr

let succeeds args =
  let code, text = invoke args in
  assert_equal ~msg:(String.concat " " args ^ "\n" ^ text) ~printer:string_of_int 0 code;
  text

let rec remove path =
  match (Unix.lstat path).Unix.st_kind with
  | Unix.S_DIR -> Array.iter (fun name -> remove (Filename.concat path name)) (Sys.readdir path); Unix.rmdir path
  | _ -> Sys.remove path

let fixture source body =
  let root = Filename.temp_file ~temp_dir:(Sys.getcwd ()) "uplc-cli-" ".d" in
  Sys.remove root; Unix.mkdir root 0o700;
  Fun.protect ~finally:(fun () -> remove root) (fun () ->
    let file = Filename.concat root "contract.upc" in
    write file source; body root file)

let accept = {|
[[plutus::validator(spending)]]
bool accepts(const ScriptContext *ctx, data_t datum, data_t redeemer) {
    return true;
}
|}

let ordering _ = fixture accept (fun root file ->
  ignore (succeeds ["version"]);
  ignore (succeeds ["--version"]);
  List.iter (fun flags -> ignore (succeeds ("check"::flags@[file]));
      ignore (succeeds ("check"::file::flags))) [["-O0"];["--unchecked"];["--checked"]];
  List.iteri (fun i before ->
    let out = Filename.concat root (Printf.sprintf "out%d.uplc" i) in
    let flags = ["-O1";"-o";out] in
    ignore (succeeds ("compile"::(if before then flags@[file] else file::flags)));
    assert_bool "UPLC artifact" (String.length (read out) > 20);
    assert_bool "source map artifact" (Sys.file_exists (out ^ ".map"));
    let json = Yojson.Safe.from_string (read (out ^ ".map")) in
    assert_equal (`Int 3) (Yojson.Safe.Util.member "version" json)) [true;false];
  let flat = Filename.concat root "contract.flat" in
  ignore (succeeds ["compile";"--flat";file;"-o";flat]);
  assert_bool "nonempty direct Flat" (String.length (read flat) > 0);
  List.iter (fun cmd ->
    let flags = ["--datum";"d87980";"--redeemer";"00";"-O1"] in
    let before = succeeds (cmd::flags@[file]) in
    let after = succeeds (cmd::file::flags) in
    assert_equal ~msg:(cmd ^ " positional ordering") before after)
    ["run";"eval";"cost"])

let include_flags _ = fixture "#include \"value.h\"\n" (fun root file ->
  let includes = Filename.concat root "include" in
  Unix.mkdir includes 0o700;
  write (Filename.concat includes "value.h") accept;
  ignore (succeeds ["check";"-I";includes;file]);
  ignore (succeeds ["check";file;"-I" ^ includes]))

let tests _ = fixture (accept ^ {|
#ifdef NEVER_DEFINED
#pragma test "not active": EXPECT REJECT
#endif
#pragma test "accepts": EXPECT ACCEPT
|}) (fun _ file ->
  let a = succeeds ["test";"--seed";"42";file] in
  let b = succeeds ["test";file;"--seed";"42"] in
  assert_equal a b;
  assert_bool "inline test ran" (contains a "accepts");
  ignore (succeeds ["test";file;"--pluc"]))

let blaster _ = fixture {|
typedef struct { plutus_int_t amount; } Amount;
[[plutus::validator(spending)]]
bool positive(const ScriptContext *ctx, const Amount *d, data_t r) {
    return d->amount >= 0;
}
#pragma blaster invariant "Nonnegative": d->amount >= 0
|} (fun root file ->
  List.iteri (fun i before ->
    let out = Filename.concat root ("proof" ^ string_of_int i) in
    let flags = ["-o";out;"--blaster-prep-fuel";"100"] in
    ignore (succeeds ("blaster"::(if before then flags@[file] else file::flags)));
    assert_bool "manifest emitted" (Sys.file_exists (Filename.concat out "manifest.json"))) [true;false])

let malformed_test _ = fixture (accept ^ "\n#pragma test \"bad\": TYPO; EXPECT ACCEPT\n") (fun _ file ->
  let code,text = invoke ["test";file] in
  assert_bool "unknown test directive must fail" (code <> 0);
  assert_bool "located test diagnostic" (contains text "UPLC-TEST"))

let failures _ = fixture accept (fun root file ->
  let code,text = invoke ["compile";"--target";"uplcrane-v1";file] in
  assert_bool "native codegen must fail" (code <> 0);
  assert_bool "target diagnostic" (contains text "uplcrane");
  let out = Filename.concat root "preserved.uplc" in
  write out "preserved";
  write file "[[plutus::validator(spending)]] bool bad(const ScriptContext *ctx) { return missing; }";
  let code,_ = invoke ["compile";file;"-o";out] in
  assert_bool "invalid source fails" (code <> 0);
  assert_equal "preserved" (read out))

let () = run_test_tt_main ("uplC CLI" >::: [
  "ordering and artifacts" >:: ordering;
  "includes" >:: include_flags;
  "test directives" >:: tests;
  "Blaster safety invariant" >:: blaster;
  "failures preserve artifacts" >:: failures;
  "malformed inline test" >:: malformed_test;
])
