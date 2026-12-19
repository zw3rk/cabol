(** Live uplC [uplcrane-v1] FFI tests (v0.8.0 final integration).

    Sources are compiled through the public [Uplc_c] route (and, for
    the CLI cases, the real [uplcc] binary) and executed on the live
    [uplcrane] companion binary. Binary resolution: [$UPLCRANE_BIN]
    when set (failing loudly if set-but-missing), else the sibling
    release binary; live cases skip when neither exists. Rejection
    cases ([FFI-E4001]/[FFI-E4005]) always run. *)

open OUnit2

let () = Unix.putenv "TMPDIR" (Sys.getcwd ())

module C = Cabol_uplc_c.Uplc_c
module B = Cabol_backend
module FF = B.Foreign_ffi
module P = B.Pluc_process

let default_bin =
  "/Users/angerman/Projects/zw3rk/uplcrane/target/release/uplcrane"

let binary () =
  match Sys.getenv_opt "UPLCRANE_BIN" with
  | Some p ->
      if Sys.file_exists p then Some p
      else assert_failure (Printf.sprintf "UPLCRANE_BIN=%s is set but missing" p)
  | None -> if Sys.file_exists default_bin then Some default_bin else None

let bin_or_skip () =
  match binary () with
  | Some b -> b
  | None ->
      skip_if true "uplcrane binary not found";
      assert_failure "unreachable: skip_if raises"

let contains haystack needle =
  let n = String.length needle in
  let rec find i =
    i + n <= String.length haystack
    && (String.sub haystack i n = needle || find (i + 1))
  in
  find 0

let run_with_env ~env argv =
  let rd, wr = Unix.pipe () in
  let pid = Unix.fork () in
  if pid = 0 then begin
    Unix.dup2 wr Unix.stdout;
    Unix.dup2 wr Unix.stderr;
    Unix.close rd;
    Unix.close wr;
    (try Unix.execve (Array.get argv 0) argv env
     with Unix.Unix_error _ -> ());
    exit 127
  end;
  Unix.close wr;
  let buf = Buffer.create 1024 in
  let chunk = Bytes.create 4096 in
  let deadline = Unix.gettimeofday () +. 30.0 in
  let rec loop () =
    if Unix.gettimeofday () > deadline then begin
      Unix.kill pid Sys.sigkill;
      ignore (Unix.waitpid [] pid);
      assert_failure "uplcrane subprocess timed out after 30s"
    end;
    let ready, _, _ = Unix.select [ rd ] [] [] 1.0 in
    if ready = [] then loop ()
    else
      match Unix.read rd chunk 0 (Bytes.length chunk) with
      | 0 -> ()
      | n ->
          Buffer.add_subbytes buf chunk 0 n;
          loop ()
  in
  loop ();
  Unix.close rd;
  let _, status = Unix.waitpid [] pid in
  (status, Buffer.contents buf)

let run_uplcrane args =
  let env = Array.of_list (Array.to_list (Unix.environment ())) in
  run_with_env ~env (Array.of_list (bin_or_skip () :: args))

let write_temp content suffix =
  let path = Filename.temp_file "uplc_c_uplcrane_" suffix in
  Out_channel.with_open_bin path (fun oc -> output_string oc content);
  path

let uplcrane_config =
  { (C.default_config ()) with
    B.Backend_config.target = B.Backend_config.Uplcrane_v1;
    B.Backend_config.entry_mode = B.Backend_config.Main_zero }

let compile_ffi source =
  let out = C.compile_source_with ~config:uplcrane_config ~filename:"ffi.upc" source in
  match out.B.Compile.artifacts with
  | Some arts -> arts
  | None ->
      assert_failure
        ("uplcrane compilation failed:\n"
         ^ String.concat "\n" (List.map B.Diagnostic.to_string out.B.Compile.diagnostics))

let eval_file path =
  let status, out = run_uplcrane [ "eval"; path; "--engine"; "fast" ] in
  (match status with
   | Unix.WEXITED 0 -> ()
   | _ -> assert_failure (Printf.sprintf "uplcrane eval failed: %s" out));
  match FF.parse_uplcrane_eval_output out with
  | Ok inner -> inner
  | Error e -> assert_failure (Printf.sprintf "cannot parse uplcrane output %S: %s" out e)

let eval_source source =
  let arts = compile_ffi source in
  eval_file (write_temp arts.B.Backend_artifacts.uplc_text ".uplc")

let assert_eval source expected =
  let inner = eval_source source in
  assert_bool
    (Printf.sprintf "expected %s in uplcrane result, got %s" expected inner)
    (contains inner expected)

(* CLI invocation, mirroring test_uplc_c_cli. *)
let exe =
  let path = Filename.concat (Filename.dirname Sys.executable_name)
      "../../src/uplc_c/uplcc_main.exe" in
  if Filename.is_relative path then Filename.concat (Sys.getcwd ()) path else path

let invoke args =
  match P.run_contained ~program:exe ~argv:(Array.of_list (exe :: args))
      ~environment:(Unix.environment ()) ~cwd:(Sys.getcwd ()) ~stdin:P.Dev_null_stdin
      ~wall_seconds:90. ~term_grace_seconds:1. ~kill_grace_seconds:1.
      ~output_bytes:(2 * 1024 * 1024) with
  | Error e -> assert_failure (P.contained_failure_message e)
  | Ok result ->
      let code = match result.status with P.Exited n -> n | P.Signaled n -> 128 + n in
      code, Bytes.to_string result.stdout ^ Bytes.to_string result.stderr

let diagnostics_text out =
  String.concat "\n" (List.map B.Diagnostic.to_string out.B.Compile.diagnostics)

let validator_entry body =
  "[[plutus::validator(spending)]]\n"
  ^ "bool e(const ScriptContext *ctx, data_t d, data_t r) { " ^ body ^ " }"

let test_e4001_library _ =
  let cases = [
    ("extern \"c\" int puts(str_t s);\n" ^ validator_entry "return true;");
    validator_entry "return ffiLoad32(ffiAlloc(8), 0) == 0;";
  ] in
  List.iter (fun source ->
    let out = C.compile_source_with ~filename:"bad.upc" source in
    assert_bool "cardano compile must produce no artifact" (out.B.Compile.artifacts = None);
    assert_bool ("expected FFI-E4001, got: " ^ diagnostics_text out)
      (contains (diagnostics_text out) "FFI-E4001")) cases

let test_e4001_cli _ =
  let file = write_temp
      ("extern \"c\" int puts(str_t s);\n" ^ validator_entry "return true;") ".upc" in
  let code, text = invoke [ "compile"; file ] in
  assert_bool "uplcc must refuse extern on cardano-uplc-v3" (code <> 0);
  assert_bool ("expected FFI-E4001 in CLI output: " ^ text) (contains text "FFI-E4001")

let abs_source = {|
extern "does_not_exist_lib_xyz" int32_t unused(int32_t x);
extern "" int32_t abs(int32_t x);
int main(void) { return abs(-7); }
|}

let test_abs_live _ =
  let arts = compile_ffi abs_source in
  assert_bool "unused extern library must be reachability-filtered from the prologue"
    (not (contains arts.B.Backend_artifacts.uplc_text "does_not_exist_lib_xyz"));
  let inner = eval_file (write_temp arts.B.Backend_artifacts.uplc_text ".uplc") in
  assert_bool ("expected Integer(7), got " ^ inner) (contains inner "Integer(7)")

let test_sqrt_live _ =
  assert_eval
    {|
extern "" double sqrt(double x);
int main(void) { double r = sqrt(16.0); return (int32_t)r; }
|}
    (Printf.sprintf "Integer(%Ld)" (Int64.bits_of_float 4.0))

let test_alloc_live _ =
  assert_eval
    {|
int main(void) {
  void *p = ffiAlloc(64);
  ffiStore32(p, 0, 7);
  int32_t v = ffiLoad32(p, 0);
  ffiFree(p);
  return v;
}
|}
    "Integer(7)"

let test_ldiv_live _ =
  assert_eval
    {|
typedef struct { int64_t quot; int64_t rem; } lldiv_t;
extern "" lldiv_t ldiv(int64_t a, int64_t b);
int main(void) {
  lldiv_t r = ldiv(32, 10);
  return (int32_t)(r.quot * 10 + r.rem);
}
|}
    "Integer(32)"

let test_flat_live _ =
  let arts = compile_ffi abs_source in
  let prog = arts.B.Backend_artifacts.uplc_program in
  (match Cabol_uplc.Flat_encode.encode_program_gated
           ~allow_uplcrane_ffi:true ~allow_uplcrane_ext:false prog.version prog.term with
   | None -> assert_failure "gated flat encode refused the abs program"
   | Some bytes ->
       let inner = eval_file (write_temp (Bytes.to_string bytes) ".flat") in
       assert_bool ("expected Integer(7) from flat, got " ^ inner)
         (contains inner "Integer(7)"));
  (* CLI route: uplcc --target uplcrane-v1 --flat emits gated bytes. *)
  let src = write_temp abs_source ".upc" in
  let out_path = src ^ ".flat" in
  let code, text = invoke [ "compile"; "--target"; "uplcrane-v1"; "--flat"; src; "-o"; out_path ] in
  assert_equal ~msg:text ~printer:string_of_int 0 code;
  assert_bool "flat artifact written" (Sys.file_exists out_path);
  let inner = eval_file out_path in
  assert_bool ("expected Integer(7) from CLI flat, got " ^ inner)
    (contains inner "Integer(7)")

let test_e4005_variadic _ =
  let source = {|
#pragma target uplcrane-v1
extern "libc" int32_t printf(const char *fmt, ...);
int main(void) { return 0; }
|} in
  let out = C.compile_source_with ~filename:"variadic.upc" source in
  assert_bool "variadic on Uplcrane_v1 must produce no artifact"
    (out.B.Compile.artifacts = None);
  assert_bool ("expected FFI-E4005, got: " ^ diagnostics_text out)
    (contains (diagnostics_text out) "FFI-E4005")

let () = run_test_tt_main ("uplC uplcrane FFI" >::: [
  "FFI-E4001 library" >:: test_e4001_library;
  "FFI-E4001 CLI" >:: test_e4001_cli;
  "abs live (reachability-filtered)" >:: test_abs_live;
  "sqrt live D->D" >:: test_sqrt_live;
  "ffiAlloc/store/load/free live" >:: test_alloc_live;
  "ldiv struct-by-value live" >:: test_ldiv_live;
  "gated FLAT live (library + CLI)" >:: test_flat_live;
  "FFI-E4005 variadic on v1" >:: test_e4005_variadic;
])
