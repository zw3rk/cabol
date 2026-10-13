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

(* The dune-provided path may be relative to the test's directory; tests
   that run the CLI with a different working directory (DEF-F-01 default
   pattern, watch, cip171) need an absolute path that survives the
   [sh -c 'cd <fixture> && …'] wrapper. *)
let cabol_exe_abs =
  if Filename.is_relative cabol_exe then
    Filename.concat (Sys.getcwd ()) cabol_exe
  else cabol_exe

let good_contract name =
  Printf.sprintf
    {|IDENTIFICATION DIVISION.
CONTRACT-ID. %s.
SCRIPT-PURPOSE. SPENDING.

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

(* A contract that trips validator [STMT001] (Error severity): MOVE to a
   literal. Used to assert the CLI prints located diagnostics. *)
let stmt001_contract =
  Printf.sprintf
    {|IDENTIFICATION DIVISION.
CONTRACT-ID. STMT001-REPRO.
SCRIPT-PURPOSE. SPENDING.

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
    MOVE "A" TO "B".
    ACCEPT.

END CONTRACT STMT001-REPRO.
|}

(* A contract that COPYs a copybook from the -I search path, so a CLI
   test can observe copy resolution end-to-end. *)
let copy_contract =
  Printf.sprintf
    {|IDENTIFICATION DIVISION.
CONTRACT-ID. %s.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
COPY TAGSRC.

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
    "BATCH-WATCH" "BATCH-WATCH"

let tagsrc_copybook = "01 WATCH-TAG PIC X(1).\n"

(** Run [cabol <argv>] with [cwd] as the child's working directory and
    [env] as its environment (default: inherit ours), returning exit
    code plus merged stdout/stderr text. *)
let run_cli ?(env = Unix.environment ()) ?(cwd = Sys.getcwd ()) argv =
  let inner = Filename.quote_command cabol_exe_abs argv in
  let cmd =
    if cwd = Sys.getcwd () then inner ^ " 2>&1"
    else
      Filename.quote_command "sh"
        [ "-c"; "cd " ^ Filename.quote cwd ^ " && " ^ inner ]
      ^ " 2>&1"
  in
  let ic, oc, ec = Unix.open_process_full cmd env in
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

(** Run [cabol batch pattern --output-dir dir], returning exit code plus
    merged stdout/stderr text. The child inherits our environment so the
    spawned compiler behaves exactly like a manual [cabol batch] run. *)
let run_batch pattern dir =
  run_cli [ "batch"; pattern; "--output-dir"; dir ]

(** [PATH] with [dir] prepended (for stub executables like a fake
    [entr] or a broken [pluc]). [Unix.environment] entries are
    "KEY=VALUE" strings. *)
let env_with_path dir =
  let path = match Sys.getenv_opt "PATH" with Some p -> p | None -> "" in
  let base =
    List.filter
      (fun entry -> not (String.starts_with ~prefix:"PATH=" entry))
      (Array.to_list (Unix.environment ()))
  in
  Array.of_list (("PATH=" ^ dir ^ ":" ^ path) :: base)

let write_executable path contents =
  let oc = open_out path in
  output_string oc contents;
  close_out oc;
  Unix.chmod path 0o755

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
    (* Best-effort recursive remove; failures (missing/readonly) ignored.
       Symlinks are unlinked, never descended through: the DEF-F-05
       cycle fixture is a "." symlink to this very tree, and following
       it recursed to PATH_MAX (ENAMETOOLONG, swallowed by the Sys_error
       catch) and left the cycle behind — poisoning dune's workspace
       scan for the next invocation. *)
    (try
       Array.iter (fun e ->
           let p = Filename.concat path e in
           match
             (try Some (Unix.lstat p) with
              | Unix.Unix_error _ | Sys_error _ -> None)
           with
           | Some { Unix.st_kind = Unix.S_LNK; _ } ->
               (try Sys.remove p with Sys_error _ -> ())
           | Some _ ->
               if Sys.is_directory p then remove_tree p
               else (try Sys.remove p with Sys_error _ -> ())
           | None -> ())
         (Sys.readdir path)
     with Sys_error _ -> ());
    try Unix.rmdir path with Unix.Unix_error _ -> ()
  in
  let rec ensure_parent path =
    (* DEF-F-04 fixtures use nested names like sub_a/good.cabol. *)
    let dir = Filename.dirname path in
    if dir <> "." && not (Sys.file_exists dir) then begin
      ensure_parent dir;
      Unix.mkdir dir 0o755
    end
  in
  remove_tree root;
  Unix.mkdir root 0o755;
  List.iter
    (fun (fname, content) ->
      let path = Filename.concat root fname in
      ensure_parent path;
      let oc = open_out path in
      output_string oc content;
      close_out oc)
    files;
  Fun.protect
    ~finally:(fun () -> remove_tree root)
    (fun () -> body root out_dir)

let out_contains_file out_dir name =
  Sys.file_exists (Filename.concat out_dir name)

let out_files out_dir =
  try Array.to_list (Sys.readdir out_dir) with Sys_error _ -> []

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

(* DEF-F-01: `cabol batch --output-dir out` with no positional pattern
   installs the default glob "*.cabol" (Cli_args), and the old resolver
   called [Sys.is_directory "*.cabol"] on it — Sys_error, uncaught:
   "Fatal error: exception Sys_error" (exit 2). The default invocation
   must compile the cwd's contracts instead. *)
let test_batch_default_pattern_compiles_cwd _ =
  with_temp_tree "default-pattern" [ ("good.cabol", good_contract "BATCH-DEF") ]
    (fun root _out_dir ->
      let code, output = run_cli ~cwd:root [ "batch"; "--output-dir"; "out" ] in
      assert_bool
        (Printf.sprintf "default-pattern batch must exit 0, got %d\n%s" code
           output)
        (code = 0);
      assert_bool
        (Printf.sprintf "default-pattern batch must write out/good.uplc\n%s"
           output)
        (out_contains_file (Filename.concat root "out") "good.uplc"))

(* DEF-F-03: a glob's basename was never matched — any glob compiled
   every .cabol file under its directory. `bank*.cabol` must compile
   only the bank* files. *)
let test_batch_glob_matches_basename _ =
  with_temp_tree "glob-basename"
    [ ("bank_one.cabol", good_contract "BATCH-BANK-ONE");
      ("bank_two.cabol", good_contract "BATCH-BANK-TWO");
      ("other.cabol", good_contract "BATCH-OTHER") ]
    (fun root _out_dir ->
      let code, output =
        run_cli ~cwd:root [ "batch"; "bank*.cabol"; "--output-dir"; "out" ]
      in
      assert_bool
        (Printf.sprintf "glob batch must exit 0, got %d\n%s" code output)
        (code = 0);
      let out = Filename.concat root "out" in
      assert_bool "glob must compile bank_one.cabol"
        (out_contains_file out "bank_one.uplc");
      assert_bool "glob must compile bank_two.cabol"
        (out_contains_file out "bank_two.uplc");
      assert_bool
        (Printf.sprintf "glob must NOT compile other.cabol, got: %s\n%s"
           (String.concat ", " (out_files out)) output)
        (not (out_contains_file out "other.uplc")))

(* DEF-F-03: an existing non-directory, non-.cabol path (README.txt)
   silently compiled the whole directory beside it. It is a usage error. *)
let test_batch_non_cabol_path_rejected _ =
  with_temp_tree "non-cabol-path"
    [ ("good.cabol", good_contract "BATCH-GOOD");
      ("README.txt", "not a cabol file\n") ]
    (fun root _out_dir ->
      let code, output =
        run_cli ~cwd:root [ "batch"; "README.txt"; "--output-dir"; "out" ]
      in
      assert_bool
        (Printf.sprintf "non-.cabol path must be a usage error, got %d\n%s"
           code output)
        (code = 1);
      assert_bool "usage error must name BATCH-PATTERN-001"
        (contains_substring output "BATCH-PATTERN-001"))

(* DEF-F-04: a/foo.cabol and b/foo.cabol both used to write out/foo.uplc,
   the second silently overwriting the first while both reported Ok. *)
let test_batch_duplicate_basenames_rejected _ =
  with_temp_tree "dup-basenames"
    [ ("sub_a/good.cabol", good_contract "BATCH-DUP-A");
      ("sub_b/good.cabol", good_contract "BATCH-DUP-B") ]
    (fun root _out_dir ->
      let code, output = run_batch root (Filename.concat root "out") in
      assert_bool
        (Printf.sprintf "colliding outputs must exit 1, got %d\n%s" code
           output)
        (code = 1);
      assert_bool "collision error must name BATCH-COLLISION-001"
        (contains_substring output "BATCH-COLLISION-001");
      assert_bool "collision error must name the colliding input"
        (contains_substring output "good.cabol"))

(* DEF-F-05: find_files tracked no visited directories, so a symlink
   cycle — a subdirectory that is a "." symlink to the tree root —
   re-walked the root once per level, collecting good.cabol at every
   level (fail-before, executed against the pin's find_files: "Found 32
   files to compile" — macOS aborts the walk at its 32-symlink ELOOP
   bound). The walk must visit the tree once: exactly one discovered
   file, one clean compile, and a single output (the DEF-F-04 collision
   guard exits 1 on any rediscovered duplicate). *)
let test_batch_symlink_cycle_terminates _ =
  with_temp_tree "symlink-cycle" [ ("good.cabol", good_contract "BATCH-CYCLE") ]
    (fun root _out_dir ->
      let cycle = Filename.concat root "cycle" in
      (try Unix.symlink "." cycle
       with
       | Unix.Unix_error (Unix.EOPNOTSUPP, _, _)
       | Unix.Unix_error (Unix.ENOSYS, _, _) ->
           skip_if true "symlinks not supported on this platform");
      let code, output =
        run_cli ~cwd:root [ "batch"; "."; "--output-dir"; "out" ]
      in
      assert_bool
        (Printf.sprintf
           "batch with a symlink cycle must terminate cleanly, got %d\n%s"
           code output)
        (code = 0);
      assert_bool
        (Printf.sprintf
           "cycle walk must discover good.cabol exactly once, got:\n%s" output)
        (contains_substring output "Found 1 files to compile");
      let out = Filename.concat root "out" in
      assert_bool "cycle batch must still compile good.cabol"
        (out_contains_file out "good.uplc");
      assert_bool
        (Printf.sprintf "cycle must not duplicate outputs, got: %s\n%s"
           (String.concat ", " (out_files out))
           output)
        (out_files out = [ "good.uplc" ]))

(* DEF-F-05: an unreadable directory used to vanish silently
   ([with Sys_error _ -> []]), hiding files without a trace. The walk
   must emit the [BATCH-DIR-UNREADABLE] warning and still compile the
   readable contracts. Skipped as root (root ignores file modes); the
   mode is restored in a finally so the fixture tree stays removable. *)
let test_batch_unreadable_dir_warns _ =
  if Unix.getuid () = 0 then
    skip_if true "running as root: file modes are not enforced"
  else
    with_temp_tree "unreadable-dir"
      [ ("good.cabol", good_contract "BATCH-LOCK");
        ("locked/keep.cabol", good_contract "BATCH-LOCK-KEEP") ]
      (fun root _out_dir ->
        let locked = Filename.concat root "locked" in
        Unix.chmod locked 0o000;
        Fun.protect
          ~finally:(fun () ->
            try Unix.chmod locked 0o755 with Unix.Unix_error _ -> ())
          (fun () ->
            let code, output =
              run_cli ~cwd:root [ "batch"; "."; "--output-dir"; "out" ]
            in
            assert_bool
              (Printf.sprintf
                 "unreadable dir must not fail the batch, got %d\n%s" code
                 output)
              (code = 0);
            assert_bool
              (Printf.sprintf "batch must warn BATCH-DIR-UNREADABLE, got:\n%s"
                 output)
              (contains_substring output "BATCH-DIR-UNREADABLE");
            assert_bool "unreadable sibling must not block good.cabol"
              (out_contains_file (Filename.concat root "out") "good.uplc")))

(* DEF-F-08: batch --output-dir through two missing levels used to die
   in Unix.mkdir (single level) with an uncaught Sys_error. *)
let test_batch_nested_output_dir _ =
  with_temp_tree "nested-outdir" [ ("good.cabol", good_contract "BATCH-NEST") ]
    (fun root _out_dir ->
      let code, output =
        run_cli ~cwd:root
          [ "batch"; "."; "--output-dir"; "deep/nested/out" ]
      in
      assert_bool
        (Printf.sprintf "nested output-dir batch must exit 0, got %d\n%s"
           code output)
        (code = 0);
      assert_bool "nested output file must exist"
        (out_contains_file (Filename.concat root "deep/nested/out")
           "good.uplc"))

(* DEF-F-08: compile -o into missing nested directories used to crash
   the same way. *)
let test_compile_nested_output_file _ =
  with_temp_tree "nested-compile"
    [ ("good.cabol", good_contract "BATCH-NEST2") ]
    (fun root _out_dir ->
      let code, output =
        run_cli ~cwd:root
          [ "compile"; "good.cabol"; "-o"; "x/y/good.uplc" ]
      in
      assert_bool
        (Printf.sprintf "compile into nested dirs must exit 0, got %d\n%s"
           code output)
        (code = 0);
      assert_bool "nested compile output must exist"
        (out_contains_file (Filename.concat root "x/y") "good.uplc"))

(* DEF-F-02: watch mode used to re-run `cabol batch ... --copy-dir D`,
   a flag the batch parser never registered (its specs are -I /
   --copy-path), so every watch re-run died in Arg.parse with "unknown
   option". Drive the real watch command through a stub `entr` that
   executes its argument, and assert the re-run actually compiles a
   contract whose COPY resolves via -I. *)
let test_watch_forwards_copy_path _ =
  with_temp_tree "watch-copy-path"
    [ ("watch/good.cabol", copy_contract);
      ("inc/TAGSRC.cpy", tagsrc_copybook) ]
    (fun root _out_dir ->
      let fake_bin = Filename.concat root "fake-bin" in
      Unix.mkdir fake_bin 0o755;
      (* Stub `entr`: drain stdin (the find output), drop the -c flag,
         eval the single command argument like entr does. *)
      write_executable (Filename.concat fake_bin "entr")
        "#!/bin/sh\ncat >/dev/null\nshift\neval \"$@\"\n";
      (* `cabol` shim: watch_command re-runs the literal `cabol batch …`,
         so the stub dir must provide the name on PATH. *)
      write_executable (Filename.concat fake_bin "cabol")
        (Printf.sprintf "#!/bin/sh\nexec %s \"$@\"\n"
           (Filename.quote cabol_exe_abs));
      let code, output =
        run_cli
          ~env:(env_with_path fake_bin)
          ~cwd:root
          [ "watch"; "--watch"; "watch"; "--output-dir"; "out"; "-I"; "inc" ]
      in
      assert_bool
        (Printf.sprintf
           "watch re-run must compile via --copy-path, got %d\n%s" code
           output)
        (code = 0);
      assert_bool
        (Printf.sprintf "watch re-run must write out/good.uplc\n%s" output)
        (out_contains_file (Filename.concat root "out") "good.uplc"))

(* DEF-F-06 / D-4: --parallel was accepted but nothing ever read it.
   The flag is removed; passing it must now be an Arg.parse error. *)
let test_parallel_flag_removed _ =
  with_temp_tree "parallel-removed"
    [ ("good.cabol", good_contract "BATCH-PAR") ]
    (fun root _out_dir ->
      let code, output =
        run_cli ~cwd:root
          [ "batch"; "."; "--output-dir"; "out"; "--parallel" ]
      in
      assert_bool
        (Printf.sprintf "removed --parallel must be rejected, got %d\n%s"
           code output)
        (code <> 0);
      assert_bool "rejection must say the option is unknown"
        (contains_substring output "unknown option '--parallel'"))

(* DEF-F-09: the hand-rolled validator printers in compile/run dropped
   the file:line:col that Cli_support.print_validation_errors keeps. *)
let test_compile_validation_error_keeps_location _ =
  with_temp_tree "located-diag"
    [ ("stmt001.cabol", stmt001_contract) ]
    (fun root _out_dir ->
      let code, output =
        run_cli ~cwd:root
          [ "compile"; "stmt001.cabol"; "-o"; "stmt001.uplc" ]
      in
      assert_bool
        (Printf.sprintf "STMT001 must fail compilation, got %d\n%s" code
           output)
        (code = 1);
      let located =
        try
          ignore
            (Str.search_forward
               (Str.regexp
                  "stmt001\\.cabol:[0-9]+:[0-9]+: error: \\[STMT001\\]")
               output 0);
          true
        with Not_found -> false
      in
      assert_bool
        (Printf.sprintf
           "validation error must carry file:line:col, got:\n%s" output)
        located)

(* DEF-F-10: pluc exiting 0 with empty flat output used to be
   CBOR-wrapped into a plausible artifact. Drive `cabol blueprint` with
   a stub pluc that writes nothing: the blueprint must fail. *)
let test_blueprint_rejects_empty_pluc_output _ =
  with_temp_tree "empty-pluc"
    [ ("good.cabol", good_contract "BATCH-BP") ]
    (fun root _out_dir ->
      let fake_bin = Filename.concat root "fake-bin" in
      Unix.mkdir fake_bin 0o755;
      (* Stub pluc: exits 0 but writes nothing to stdout — the shell
         redirection in pluc_flat_encode then produces an empty file. *)
      write_executable (Filename.concat fake_bin "pluc") "#!/bin/sh\nexit 0\n";
      let code, output =
        run_cli ~env:(env_with_path fake_bin) ~cwd:root
          [ "blueprint"; "good.cabol" ]
      in
      assert_bool
        (Printf.sprintf "empty pluc output must fail the blueprint, got %d\n%s"
           code output)
        (code = 1);
      assert_bool "failure must name the empty flat output"
        (contains_substring output "produced no output"))

(* DEF-F-11: normalize_source_url could emit a non-URL into the CIP-171
   manifest. A git@ remote normalizes to https; a plain word must be
   rejected. *)
let test_cip171_source_url_validation _ =
  with_temp_tree "source-url"
    [ ("good.cabol", good_contract "BATCH-CIP") ]
    (fun root _out_dir ->
      let commit = "1234567890abcdef1234567890abcdef12345678" in
      let code, output =
        run_cli ~cwd:root
          [ "cip171"; "good.cabol";
            "--source-url"; "git@github.com:zw3rk/cabol";
            "--commit-hash"; commit;
            "--source-path"; "good.cabol" ]
      in
      assert_bool
        (Printf.sprintf "git@ source-url must normalize, got %d\n%s" code
           output)
        (code = 0);
      assert_bool "manifest must carry the normalized https URL"
        (contains_substring output "https://github.com/zw3rk/cabol");
      let code, output =
        run_cli ~cwd:root
          [ "cip171"; "good.cabol";
            "--source-url"; "not-a-url";
            "--commit-hash"; commit;
            "--source-path"; "good.cabol" ]
      in
      assert_bool
        (Printf.sprintf "non-URL source-url must be rejected, got %d\n%s"
           code output)
        (code = 1);
      assert_bool "rejection must explain the URL shape problem"
        (contains_substring output "not an http(s) URL"))

let suite =
  "batch CLI exit codes" >::: [
    "all good exits 0" >:: test_batch_all_good_exits_zero;
    "any failure exits 1" >:: test_batch_any_failure_exits_one;
    "all failures exits 1" >:: test_batch_all_failures_exits_one;
    "no files exits 1" >:: test_batch_no_files_exits_one;
    "default pattern compiles cwd (DEF-F-01)"
    >:: test_batch_default_pattern_compiles_cwd;
    "glob matches basename (DEF-F-03)" >:: test_batch_glob_matches_basename;
    "non-.cabol path is a usage error (DEF-F-03)"
    >:: test_batch_non_cabol_path_rejected;
    "duplicate basenames rejected (DEF-F-04)"
    >:: test_batch_duplicate_basenames_rejected;
    "symlink cycle terminates (DEF-F-05)"
    >:: test_batch_symlink_cycle_terminates;
    "unreadable directory warns (DEF-F-05)"
    >:: test_batch_unreadable_dir_warns;
    "nested batch output dir (DEF-F-08)" >:: test_batch_nested_output_dir;
    "nested compile output file (DEF-F-08)"
    >:: test_compile_nested_output_file;
    "watch forwards --copy-path (DEF-F-02)"
    >:: test_watch_forwards_copy_path;
    "--parallel removed (DEF-F-06/D-4)" >:: test_parallel_flag_removed;
    "validation error keeps location (DEF-F-09)"
    >:: test_compile_validation_error_keeps_location;
    "blueprint rejects empty pluc output (DEF-F-10)"
    >:: test_blueprint_rejects_empty_pluc_output;
    "cip171 source-url validated (DEF-F-11)"
    >:: test_cip171_source_url_validation;
  ]

let () = run_test_tt_main suite
