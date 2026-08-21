(** S7 exit-code honesty: [cabol batch] must exit 1 when any file in the
    batch fails to compile (previously it printed "Failed files:" and
    exited 0, so CI could not detect an all-failures batch).

    CLI-level test: drives the real [cabol] executable. The executable
    path arrives via [CABOL_BATCH_CLI] (set by the dune stanza) so the
    test never guesses build-layout paths; the child inherits this
    process's environment; fixture trees are created under the test's
    working directory so no TMPDIR assumptions are made. *)

open OUnit2

let cabol_exe =
  match Sys.getenv_opt "CABOL_BATCH_CLI" with
  | Some path -> path
  | None ->
      (* Fallback for ad-hoc runs: test executable lives in
         _build/default/test/, the CLI in _build/default/src/. *)
      Filename.concat (Filename.dirname Sys.executable_name)
        "../src/cabol.exe"

let good_contract name =
  Printf.sprintf
    {|IDENTIFICATION DIVISION.
CONTRACT-ID. %s.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 TEST-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
MAIN.
    ACCEPT.

END CONTRACT %s.
|}
    name name

(* Deliberately unparseable: no divisions, no contract-id. *)
let bad_contract = "THIS IS NOT A CABOL PROGRAM.\n"

(** Run [cabol batch pattern --output-dir dir], returning exit code plus
    merged stdout/stderr text. The child inherits our environment so the
    spawned compiler behaves exactly like a manual [cabol batch] run. *)
let run_batch pattern dir =
  let cmd =
    Filename.quote_command cabol_exe [ "batch"; pattern; "--output-dir"; dir ]
    ^ " 2>&1"
  in
  let ic, oc, ec = Unix.open_process_full cmd (Unix.environment ()) in
  let out = Buffer.create 256 in
  (try
     while true do
       Buffer.add_string out (input_line ic);
       Buffer.add_char out '\n'
     done
   with End_of_file -> ());
  let status = Unix.close_process_full (ic, oc, ec) in
  let code = match status with Unix.WEXITED c -> c | _ -> 256 in
  (code, Buffer.contents out)

let contains_substring haystack needle =
  match String.index_opt haystack needle.[0] with
  | None -> false
  | Some _ -> (
      try
        ignore (Str.search_forward (Str.regexp_string needle) haystack 0);
        true
      with Not_found -> false)

(* Fixture trees live under the test's cwd (a _build directory), never
   in TMPDIR: dune sandboxes may not map the caller's TMPDIR. [body] runs
   inside the protect window, so the tree exists for the whole test. *)
let with_temp_tree name files (body : string -> string -> unit) =
  let root =
    Filename.concat (Sys.getcwd ()) ("batch-cli-test-" ^ name ^ ".d")
  in
  let out_dir = Filename.concat root "out" in
  let rec remove_tree path =
    (* Best-effort recursive remove; failures (missing/readonly) ignored. *)
    (try
       Array.iter (fun e ->
           let p = Filename.concat path e in
           if Sys.is_directory p then remove_tree p
           else try Sys.remove p with Sys_error _ -> ())
         (Sys.readdir path)
     with Sys_error _ -> ());
    try Unix.rmdir path with Unix.Unix_error _ -> ()
  in
  remove_tree root;
  Unix.mkdir root 0o755;
  List.iter
    (fun (fname, content) ->
      let path = Filename.concat root fname in
      let oc = open_out path in
      output_string oc content;
      close_out oc)
    files;
  Fun.protect
    ~finally:(fun () -> remove_tree root)
    (fun () -> body root out_dir)

let test_batch_all_good_exits_zero _ =
  with_temp_tree "ok" [ ("good.cabol", good_contract "BATCH-OK") ]
    (fun root out_dir ->
      let code, output = run_batch root out_dir in
      assert_bool
        (Printf.sprintf "all-good batch must exit 0, got %d\n%s" code output)
        (code = 0))

let test_batch_any_failure_exits_one _ =
  with_temp_tree "mixed"
    [ ("good.cabol", good_contract "BATCH-MIX");
      ("broken.cabol", bad_contract) ]
    (fun root out_dir ->
      let code, output = run_batch root out_dir in
      assert_bool
        (Printf.sprintf "batch with a failed file must exit 1, got %d\n%s" code
           output)
        (code = 1);
      assert_bool "failure report must name the failed file"
        (contains_substring output "broken.cabol"))

let test_batch_all_failures_exits_one _ =
  (* The S7 reproduction: EVERY file fails — the batch used to exit 0. *)
  with_temp_tree "bad"
    [ ("broken_a.cabol", bad_contract); ("broken_b.cabol", bad_contract) ]
    (fun root out_dir ->
      let code, output = run_batch root out_dir in
      assert_bool
        (Printf.sprintf "all-failures batch must exit 1, got %d\n%s" code output)
        (code = 1);
      assert_bool "summary must report 0/2 succeeded"
        (contains_substring output "0/2 succeeded"))

let test_batch_no_files_exits_one _ =
  (* Pre-existing honesty guard: no .cabol found is still a hard error. *)
  with_temp_tree "empty" []
    (fun root out_dir ->
      let code, _ = run_batch root out_dir in
      assert_bool
        (Printf.sprintf "empty batch must exit 1, got %d" code)
        (code = 1))

let suite =
  "batch CLI exit codes" >::: [
    "all good exits 0" >:: test_batch_all_good_exits_zero;
    "any failure exits 1" >:: test_batch_any_failure_exits_one;
    "all failures exits 1" >:: test_batch_all_failures_exits_one;
    "no files exits 1" >:: test_batch_no_files_exits_one;
  ]

let () = run_test_tt_main suite
