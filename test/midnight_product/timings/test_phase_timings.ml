let check condition message = if not condition then failwith message

let read path =
  let ic = open_in_bin path in
  Fun.protect ~finally:(fun () -> close_in_noerr ic)
    (fun () -> really_input_string ic (in_channel_length ic))

let rec remove path =
  if Sys.is_directory path then (
    Array.iter (fun name -> remove (Filename.concat path name)) (Sys.readdir path);
    Unix.rmdir path)
  else Sys.remove path

let with_directory body =
  let path = Filename.temp_file "midnight-phase-test-" "" in
  Sys.remove path;
  Unix.mkdir path 0o700;
  Fun.protect ~finally:(fun () -> remove path) (fun () -> body path)

(* Capture only this process's test-owned stdout/stderr, never compiler logs. *)
let capture body =
  with_directory (fun dir ->
    let out_path = Filename.concat dir "stdout" in
    let err_path = Filename.concat dir "stderr" in
    let out = open_out_bin out_path and err = open_out_bin err_path in
    flush stdout; flush stderr;
    let saved_out = Unix.dup Unix.stdout and saved_err = Unix.dup Unix.stderr in
    let result =
      Fun.protect
        ~finally:(fun () ->
          flush stdout; flush stderr;
          Unix.dup2 saved_out Unix.stdout; Unix.dup2 saved_err Unix.stderr;
          Unix.close saved_out; Unix.close saved_err;
          close_out out; close_out err)
        (fun () ->
          Unix.dup2 (Unix.descr_of_out_channel out) Unix.stdout;
          Unix.dup2 (Unix.descr_of_out_channel err) Unix.stderr;
          try Ok (body ()) with exn -> Error exn)
    in
    (result, read out_path, read err_path))

let labels text =
  String.split_on_char '\n' text
  |> List.filter (fun line -> line <> "")
  |> List.map (fun line ->
         match String.split_on_char ' ' line with
         | ["midnight-phase"; label; elapsed] ->
             let seconds = float_of_string elapsed in
             check (Float.is_finite seconds && seconds >= 0.) "invalid elapsed time";
             label
         | _ -> failwith "timing output is not fixed-label/numeric-only")

let set value = Unix.putenv "CABOL_MIDNIGHT_PHASE_TIMINGS" value
let scope phase body = Phase_timings.with_phase (Phase_timings.from_env ()) phase body

let test_disabled () =
  check (Sys.getenv_opt "CABOL_MIDNIGHT_PHASE_TIMINGS" = None)
    "test must start with the switch unset";
  let verify () =
    let expected = ref 17 in
    let result, out, err = capture (fun () -> scope Package (fun () -> expected)) in
    check (match result with Ok value -> value == expected | _ -> false)
      "disabled scope changed return identity";
    check (out = "" && err = "") "disabled scope emitted output";
    let exn = Failure "private-test-sentinel" in
    let result, out, err = capture (fun () -> scope Package (fun () -> raise exn)) in
    check (match result with Error actual -> actual == exn | _ -> false)
      "disabled scope changed exception identity";
    check (out = "" && err = "") "disabled failed scope emitted output"
  in
  verify ();
  List.iter (fun value -> set value; verify ()) [""; "0"; "true"; "01"; "1 "]

let test_enabled () =
  set "1";
  let expected = ref 23 in
  let result, out, err = capture (fun () ->
    scope Package (fun () -> scope Package_assemble (fun () -> expected))) in
  check (match result with Ok value -> value == expected | _ -> false)
    "enabled scope changed return identity";
  check (out = "") "timing leaked to stdout";
  check (labels err = ["package-assemble.ok"; "package.ok"])
    "missing nested success phases";
  let exn = Failure "private-test-sentinel" in
  let result, out, err = capture (fun () ->
    scope Package (fun () -> scope Package_assemble (fun () -> raise exn))) in
  check (match result with Error actual -> actual == exn | _ -> false)
    "enabled scope changed exception identity";
  check (out = "") "failure timing leaked to stdout";
  check (labels err = ["package-assemble.error"; "package.error"])
    "missing nested failed phases"

let emit output_dir =
  Midnight_js_package.emit_package ~output_dir ~contract_name:"public-test"
    ~backend_mode:"official-direct-zkir" ~ir_minor:0 ~ir_major:2
    ~exec_ir_text:"{\"circuits\":[],\"descriptors\":[],\"ledger\":[]}"
    ~circuits:[]

let package_labels =
  ["package-exec-sha256.ok"; "package-executor-sha256.ok";
   "package-assemble.ok"; "package-index-write.ok"; "package-index-sha256.ok";
   "package-executor-sha256.ok"; "package-assets.ok";
   "package-metadata-write.ok"; "package.ok"]

let test_package_identity () =
  with_directory (fun dir ->
    let off = Filename.concat dir "off" and on = Filename.concat dir "on" in
    set "0";
    let result, out, err = capture (fun () -> emit off) in
    check (result = Ok () && out = "" && err = "") "disabled package output changed";
    set "1";
    let result, out, err = capture (fun () -> emit on) in
    check (result = Ok () && out = "") "enabled package failed or changed stdout";
    check (labels err = package_labels) "package boundaries missing or reordered";
    List.iter (fun rel ->
      check (read (Filename.concat off rel) = read (Filename.concat on rel))
        ("package bytes differ: " ^ rel))
      ["contract/index.js"; "compiler/contract-info.json"];
    let index_bytes = read (Filename.concat on "contract/index.js") in
    let info = Yojson.Safe.from_string (read (Filename.concat on "compiler/contract-info.json")) in
    let open Yojson.Safe.Util in
    check (info |> member "entrypointDigestSha256" |> to_string
           = Cabol_common.Sha256.hex_string index_bytes) "package index digest changed")

let test_package_failure () =
  with_directory (fun dir ->
    (* A directory at the index path makes the existing write fail, after
       assembly and before the index digest. Reuse the path for exact errors. *)
    Unix.mkdir (Filename.concat dir "contract") 0o700;
    Unix.mkdir (Filename.concat dir "contract/index.js") 0o700;
    set "0";
    let off, out_off, err_off = capture (fun () -> emit dir) in
    set "1";
    let on, out_on, err_on = capture (fun () -> emit dir) in
    check (match off, on with
      | Error (Sys_error a), Error (Sys_error b) -> a = b
      | _ -> false) "package failure changed";
    check (out_off = "" && out_on = "" && err_off = "")
      "package failure output changed";
    check (labels err_on =
      ["package-exec-sha256.ok"; "package-executor-sha256.ok";
       "package-assemble.ok"; "package-index-write.error"; "package.error"])
      "failed package has missing or false success phases")

let () =
  test_disabled ();
  test_enabled ();
  test_package_identity ();
  test_package_failure ();
  print_endline "phase timings: 4 checks passed"
