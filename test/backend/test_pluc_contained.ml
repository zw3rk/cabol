open OUnit2

module P = Cabol_backend.Pluc_process

let counter = ref 0

let fresh_directory () =
  incr counter;
  let marker = Filename.temp_file (Printf.sprintf "cabol-contained-%d-" !counter) ".tmp" in
  Sys.remove marker;
  Unix.mkdir marker 0o700;
  marker

let rec remove_tree path =
  match (Unix.lstat path).Unix.st_kind with
  | Unix.S_DIR ->
      Array.iter (fun name ->
          if name <> "." && name <> ".." then
            remove_tree (Filename.concat path name)) (Sys.readdir path);
      Unix.rmdir path
  | _ -> Unix.unlink path

let with_directory action =
  let path = fresh_directory () in
  Fun.protect ~finally:(fun () -> remove_tree path) (fun () -> action path)

let run ?(environment=[||]) ?(wall_seconds=2.0) ?(output_bytes=4096)
    ~program ~argv ~cwd () =
  P.run_contained ~program ~argv ~environment ~cwd ~stdin:P.Dev_null_stdin
    ~wall_seconds ~term_grace_seconds:0.1 ~kill_grace_seconds:0.2
    ~output_bytes

let completed = function
  | Ok value -> value
  | Error error -> assert_failure (P.contained_failure_message error)

let executable () = Unix.realpath Sys.executable_name

let helper_mode () =
  match Sys.getenv_opt "CABOL_CONTAINED_HELPER" with
  | None -> false
  | Some "exact" ->
      Printf.printf "%s\000%s\000%s\000%d" Sys.argv.(0)
        (Sys.getenv "CABOL_EXACT_ENV") (Sys.getcwd ())
        (Array.length (Unix.environment ()));
      output_string stderr "err\000bytes";
      flush stdout; flush stderr; true
  | Some "flood" ->
      let writer = Domain.spawn (fun () ->
          output_string stdout (String.make 3000 'o'); flush stdout) in
      output_string stderr (String.make 3000 'e'); flush stderr;
      Domain.join writer; true
  | Some "cap" ->
      let stdout_bytes = int_of_string (Sys.getenv "CABOL_STDOUT_BYTES") in
      let stderr_bytes = int_of_string (Sys.getenv "CABOL_STDERR_BYTES") in
      output_string stdout (String.make stdout_bytes 'o');
      output_string stderr (String.make stderr_bytes 'e');
      flush stdout; flush stderr; true
  | Some "identity" ->
      let group = Cabol_common.Secure_os.(or_raise (process_group ())) in
      let session = Cabol_common.Secure_os.(or_raise (session_id ())) in
      let blocked = Unix.sigprocmask Unix.SIG_BLOCK [] |> List.mem Sys.sigterm in
      Printf.printf "%d:%d:%d:%b" (Unix.getpid ()) group session blocked;
      flush stdout; true
  | Some "timeout" ->
      Sys.set_signal Sys.sigterm Sys.Signal_ignore;
      Printf.printf "%d" (Unix.getpid ()); flush stdout;
      while true do ignore (Unix.select [] [] [] 10.0) done
  | Some "descendant" ->
      Sys.set_signal Sys.sigterm Sys.Signal_ignore;
      while true do ignore (Unix.select [] [] [] 10.0) done
  | Some "short-descendant" ->
      ignore (Unix.select [] [] [] 0.05); true
  | Some ("pipe-root" | "short-root" as mode) ->
      let child_mode = if mode = "pipe-root" then "descendant" else "short-descendant" in
      let pid =
        Unix.create_process_env (executable ()) [|"descendant"|]
          [|"CABOL_CONTAINED_HELPER=" ^ child_mode|]
          Unix.stdin Unix.stdout Unix.stderr
      in
      Printf.printf "%d" pid; flush stdout; true
  | Some _ -> true

let failure_kind_name = function
  | P.Invalid_request -> "invalid-request"
  | P.Program_missing -> "program-missing"
  | P.Program_not_executable -> "program-not-executable"
  | P.Program_format -> "program-format"
  | P.Spawn_failed -> "spawn-failed"
  | P.Timed_out -> "timed-out"
  | P.Output_limit -> "output-limit"
  | P.Supervision_failed -> "supervision-failed"
  | P.Cleanup_failed -> "cleanup-failed"

let failure expected = function
  | Error value ->
      assert_equal ~printer:failure_kind_name expected
        (P.contained_failure_kind value);
      value
  | Ok _ -> assert_failure "contained execution unexpectedly succeeded"

let write_file path mode contents =
  let channel = open_out_bin path in
  Fun.protect ~finally:(fun () -> close_out channel)
    (fun () -> output_string channel contents);
  Unix.chmod path mode

let test_exact_request_after_domain _ =
  let domain = Domain.spawn (fun () -> 42) in
  assert_equal 42 (Domain.join domain);
  with_directory (fun cwd ->
      let argv0 = "caller-selected-argv-zero" in
      let result =
        run ~program:(executable ())
          ~argv:[|argv0|]
          ~environment:[|"CABOL_CONTAINED_HELPER=exact"; "CABOL_EXACT_ENV=chosen"|]
          ~cwd () |> completed
      in
      assert_equal ~printer:(function P.Exited n -> "exit:" ^ string_of_int n
                                      | P.Signaled n -> "signal:" ^ string_of_int n)
        (P.Exited 0) result.P.status;
      assert_equal ~printer:String.escaped
        (argv0 ^ "\000chosen\000" ^ Unix.realpath cwd ^ "\0002")
        (Bytes.to_string result.P.stdout);
      assert_equal ~printer:String.escaped "err\000bytes" (Bytes.to_string result.P.stderr))

let test_resolution_and_rejections _ =
  with_directory (fun cwd ->
      let target = Filename.concat cwd "tool" in
      Unix.symlink (executable ()) target;
      let bare_result =
        run ~program:"tool" ~argv:[|"bare-tool"|]
          ~environment:[|"PATH="; "CABOL_CONTAINED_HELPER=exact";
                         "CABOL_EXACT_ENV=path"|]
          ~cwd () |> completed
      in
      assert_equal (P.Exited 0) bare_result.P.status;
      let relative_result =
        run ~program:"./tool" ~argv:[|"relative-tool"|]
          ~environment:[|"CABOL_CONTAINED_HELPER=exact";
                         "CABOL_EXACT_ENV=relative"|]
          ~cwd () |> completed
      in
      assert_equal (P.Exited 0) relative_result.P.status;
      Unix.mkdir (Filename.concat cwd "bin") 0o700;
      Unix.symlink (executable ()) (Filename.concat cwd "bin/tool");
      let relative_path_result =
        run ~program:"tool" ~argv:[|"path-tool"|]
          ~environment:[|"PATH=bin"; "CABOL_CONTAINED_HELPER=exact";
                         "CABOL_EXACT_ENV=relative-path"|]
          ~cwd () |> completed
      in
      assert_equal (P.Exited 0) relative_path_result.P.status;
      let nonexec = Filename.concat cwd "nonexec" in
      write_file nonexec 0o600 "not executable";
      let noformat = Filename.concat cwd "noformat" in
      write_file noformat 0o700 "not an executable format";
      Unix.mkdir (Filename.concat cwd "directory-program") 0o700;
      List.iter (fun (program, argv, kind) ->
          match run ~program ~argv ~cwd () with
          | Error failure -> assert_equal
              ~printer:(fun _ -> P.contained_failure_message failure)
              kind (P.contained_failure_kind failure)
          | Ok _ -> assert_failure "invalid request launched")
        ["", [|"x"|], P.Invalid_request;
         "/definitely/missing/cabol-g07s", [|"x"|], P.Program_missing;
         nonexec, [|"x"|], P.Program_not_executable;
         Filename.concat cwd "directory-program", [|"x"|], P.Program_not_executable;
         noformat, [|"x"|], P.Program_format;
         executable (), [||], P.Invalid_request])

let test_private_identity_and_signal_mask _ =
  with_directory (fun cwd ->
      let parent_group = Cabol_common.Secure_os.(or_raise (process_group ())) in
      let previous = Unix.sigprocmask Unix.SIG_BLOCK [Sys.sigterm] in
      let result =
        Fun.protect
          ~finally:(fun () -> ignore (Unix.sigprocmask Unix.SIG_SETMASK previous))
          (fun () ->
            run ~program:(executable ()) ~argv:[|"identity"|]
              ~environment:[|"CABOL_CONTAINED_HELPER=identity"|] ~cwd ()
            |> completed)
      in
      Scanf.sscanf (Bytes.to_string result.P.stdout) "%d:%d:%d:%B"
        (fun pid group session blocked ->
          assert_equal pid group;
          assert_equal pid session;
          assert_bool "child reused parent process group" (group <> parent_group);
          assert_bool "child inherited blocked TERM" (not blocked)))

let test_exact_cap_edge _ =
  with_directory (fun cwd ->
      let environment =
        [|"CABOL_CONTAINED_HELPER=cap"; "CABOL_STDOUT_BYTES=5";
          "CABOL_STDERR_BYTES=7"|]
      in
      let exact =
        run ~program:(executable ()) ~argv:[|"cap"|] ~environment
          ~output_bytes:12 ~cwd () |> completed
      in
      assert_equal 12 (Bytes.length exact.P.stdout + Bytes.length exact.P.stderr);
      ignore (run ~program:(executable ()) ~argv:[|"cap"|] ~environment
                ~output_bytes:11 ~cwd () |> failure P.Output_limit))

let test_combined_cap _ =
  with_directory (fun cwd ->
      match run ~program:(executable ()) ~argv:[|"flood"|]
              ~environment:[|"CABOL_CONTAINED_HELPER=flood"|]
              ~output_bytes:4096 ~cwd () with
      | Error failure ->
          assert_equal ~printer:(fun _ -> P.contained_failure_message failure)
            P.Output_limit (P.contained_failure_kind failure);
          assert_bool "failure capture exceeded cap"
            (Bytes.length (P.contained_failure_stdout failure)
             + Bytes.length (P.contained_failure_stderr failure) <= 4096)
      | Ok _ -> assert_failure "combined output cap did not fire")

let test_core_invalid_limit_does_not_spawn _ =
  let spawned = ref false in
  let operations =
    Pluc_process_contained_core_testable.testing_operations
      ~spawn:(fun _ -> spawned := true; Ok 1) ()
  in
  let module T = Pluc_process_contained_core_testable.Make (struct
      let operations = operations
    end)
  in
  (match T.run ~program:"tool" ~argv:[|"tool"|] ~environment:[||] ~cwd:"/"
           ~stdin:T.Dev_null_stdin ~wall_seconds:nan ~term_grace_seconds:1.0
           ~kill_grace_seconds:1.0 ~output_bytes:1 with
   | Error _ -> ()
   | Ok _ -> assert_failure "accepted NaN wall limit");
  assert_bool "spawn ran before limit validation" (not !spawned)

let test_timeout_and_group_cleanup _ =
  with_directory (fun cwd ->
      let result =
        run ~program:(executable ()) ~argv:[|"timeout"|]
          ~environment:[|"CABOL_CONTAINED_HELPER=timeout"|]
          ~wall_seconds:0.05 ~cwd ()
      in
      let failed = failure P.Timed_out result in
      let pid = int_of_string (Bytes.to_string (P.contained_failure_stdout failed)) in
      assert_equal 0
        Cabol_common.Secure_os.(or_raise (group_other_count pid pid));
      assert_raises (Unix.Unix_error (Unix.ECHILD, "waitpid", "")) (fun () ->
          ignore (Unix.waitpid [Unix.WNOHANG] pid)))

let test_root_exit_before_descendant _ =
  with_directory (fun cwd ->
      let short =
        run ~program:(executable ()) ~argv:[|"short-root"|]
          ~environment:[|"CABOL_CONTAINED_HELPER=short-root"|]
          ~wall_seconds:1.0 ~cwd () |> completed
      in
      assert_equal (P.Exited 0) short.P.status;
      let held =
        run ~program:(executable ()) ~argv:[|"pipe-root"|]
          ~environment:[|"CABOL_CONTAINED_HELPER=pipe-root"|]
          ~wall_seconds:0.05 ~cwd () |> failure P.Timed_out
      in
      assert_bool "pipe-holding descendant pid was not captured"
        (Bytes.length (P.contained_failure_stdout held) > 0))

let test_unrelated_sibling_survives _ =
  with_directory (fun cwd ->
      let sibling = Unix.create_process "/bin/sleep" [|"sleep"; "2"|]
          Unix.stdin Unix.stdout Unix.stderr in
      Fun.protect
        ~finally:(fun () ->
          (try Unix.kill sibling Sys.sigkill with Unix.Unix_error _ -> ());
          (try ignore (Unix.waitpid [] sibling) with Unix.Unix_error _ -> ()))
        (fun () ->
          ignore (run ~program:(executable ()) ~argv:[|"timeout"|]
                    ~environment:[|"CABOL_CONTAINED_HELPER=timeout"|]
                    ~wall_seconds:0.05 ~cwd () |> failure P.Timed_out);
          match Unix.waitpid [Unix.WNOHANG] sibling with
          | 0, _ -> ()
          | _ -> assert_failure "unrelated sibling was terminated"))

let descriptor_count () = Array.length (Sys.readdir "/dev/fd")

let test_descriptor_parity _ =
  with_directory (fun cwd ->
      let before = descriptor_count () in
      for _ = 1 to 8 do
        ignore (run ~program:(executable ()) ~argv:[|"flood"|]
                  ~environment:[|"CABOL_CONTAINED_HELPER=flood"|]
                  ~output_bytes:32 ~cwd () |> failure P.Output_limit)
      done;
      Gc.full_major ();
      assert_equal before (descriptor_count ()))

let test_core_faults _ =
  let run_with operations =
    let module T = Pluc_process_contained_core_testable.Make (struct
        let operations = operations
      end)
    in
    T.run ~program:"tool" ~argv:[|"tool"|] ~environment:[|"PATH=/"|]
      ~cwd:"/" ~stdin:T.Dev_null_stdin ~wall_seconds:1.0
      ~term_grace_seconds:0.01 ~kill_grace_seconds:0.01 ~output_bytes:8
  in
  let base = Pluc_process_contained_core_testable.testing_operations () in
  let spawn_failure = { base with spawn=(fun _ -> Error (`Other "spawn fault")) } in
  let read_failure =
    { base with
      monotonic_seconds=(let count = ref 0 in fun () -> incr count; Ok (float !count));
      select=(fun descriptors _ -> Ok descriptors);
      read=(fun _ _ _ _ -> Error (`Error "read fault"));
      wait_nohang_no_reap=(fun _ ->
          Ok (Pluc_process_contained_core_testable.Wait_exited 0)) }
  in
  let fault_clock () =
    let count = ref 0 in
    fun () -> incr count; Ok (float !count)
  in
  let wait_called = ref false in
  let wait_failure =
    { base with
      monotonic_seconds=fault_clock ();
      wait_nohang_no_reap=(fun _ -> wait_called := true; Error "wait fault") }
  in
  let close_called = ref false in
  let close_failure =
    { base with
      monotonic_seconds=fault_clock ();
      close=(fun _ -> close_called := true; Error "close fault");
      wait_nohang_no_reap=(fun _ ->
          Ok (Pluc_process_contained_core_testable.Wait_exited 0)) }
  in
  let group_called = ref false in
  let group_failure =
    { base with
      monotonic_seconds=fault_clock ();
      wait_nohang_no_reap=(fun _ ->
          Ok (Pluc_process_contained_core_testable.Wait_exited 0));
      group_other_count=(fun _ _ -> group_called := true; Error "group fault") }
  in
  let value = function
    | Error value -> value
    | Ok _ -> assert_failure "faulted core succeeded"
  in
  let kind result = (value result).Pluc_process_contained_core_testable.failure_kind in
  assert_equal Pluc_process_contained_core_testable.Spawn_failed
    (kind (run_with spawn_failure));
  assert_equal Pluc_process_contained_core_testable.Supervision_failed
    (kind (run_with read_failure));
  let wait = value (run_with wait_failure) in
  assert_bool "wait fault point did not run" !wait_called;
  assert_bool "wait fault detail was lost"
    (String.contains wait.failure_message 'w');
  ignore (value (run_with close_failure));
  assert_bool "close fault point did not run" !close_called;
  ignore (value (run_with group_failure));
  assert_bool "group fault point did not run" !group_called

let suite =
  "pluc-contained" >::: [
    "domain-exact-request" >:: test_exact_request_after_domain;
    "resolution-rejections" >:: test_resolution_and_rejections;
    "private-identity-mask" >:: test_private_identity_and_signal_mask;
    "exact-cap-edge" >:: test_exact_cap_edge;
    "combined-cap" >:: test_combined_cap;
    "core-limit" >:: test_core_invalid_limit_does_not_spawn;
    "timeout-cleanup" >:: test_timeout_and_group_cleanup;
    "root-before-descendant" >:: test_root_exit_before_descendant;
    "sibling-survival" >:: test_unrelated_sibling_survives;
    "descriptor-parity" >:: test_descriptor_parity;
    "core-faults" >:: test_core_faults;
  ]

let () = if helper_mode () then exit 0 else run_test_tt_main suite
