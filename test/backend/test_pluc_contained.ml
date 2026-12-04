open OUnit2

module P = Cabol_backend.Pluc_process

let default_stats =
  { Unix.st_dev=0; st_ino=0; st_kind=Unix.S_REG; st_perm=0o700; st_nlink=1;
    st_uid=0; st_gid=0; st_rdev=0; st_size=0; st_atime=0.; st_mtime=0.; st_ctime=0. }

let fake_operations ?(spawn=(fun _ -> Ok 1)) () :
    Pluc_process_contained_core_testable.operations =
  { monotonic_seconds=(fun () -> Ok 0.0);
    realpath=(fun value -> Ok value);
    stat=(fun _ -> Ok default_stats);
    executable=(fun _ -> Ok true);
    pipe=(fun () -> Ok (Unix.stdin, Unix.stdout));
    set_close_on_exec=(fun _ -> Ok ());
    set_nonblock=(fun _ -> Ok ());
    close=(fun _ -> Ok ());
    spawn;
    select=(fun _ _ -> Ok []);
    read=(fun _ _ _ _ -> Error `Again);
    wait_nohang_no_reap=(fun _ -> Ok Pluc_process_contained_core_testable.Wait_running);
    group_other_count=(fun _ _ -> Ok 0);
    signal_group=(fun _ _ -> Ok ());
    reap=(fun pid -> Ok (pid, Unix.WEXITED 0)) }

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
    ?(term_grace_seconds=0.1) ?(kill_grace_seconds=0.2)
    ~program ~argv ~cwd () =
  P.run_contained ~program ~argv ~environment ~cwd ~stdin:P.Dev_null_stdin
    ~wall_seconds ~term_grace_seconds ~kill_grace_seconds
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
  | Some "pipe-root" ->
      (* Fork, don't re-exec: the descendant exists microseconds after
         our own exec, so the supervisor's wall clock cannot expire
         before the pid is written, however loaded the host is. The
         child holds the inherited stdout/stderr pipes past our exit
         (it ignores TERM; the supervisor's group KILL reaps it). *)
      (match Unix.fork () with
       | 0 ->
           Sys.set_signal Sys.sigterm Sys.Signal_ignore;
           (try while true do ignore (Unix.select [] [] [] 10.0) done
            with _ -> ());
           true
       | descendant ->
           let group =
             Cabol_common.Secure_os.(or_raise (process_group ()))
           in
           Printf.printf "%d:%d" descendant group; flush stdout; true)
  | Some "short-root" ->
      let pid =
        Unix.create_process_env (executable ()) [|"descendant"|]
          [|"CABOL_CONTAINED_HELPER=short-descendant"|]
          Unix.stdin Unix.stdout Unix.stderr
      in
      let group =
        Cabol_common.Secure_os.(or_raise (process_group ()))
      in
      Printf.printf "%d:%d" pid group; flush stdout; true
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
      assert_equal ~msg:(P.contained_failure_message value)
        ~printer:failure_kind_name expected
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
    fake_operations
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

(* The timeout helper prints its pid immediately after the root starts,
   then loops forever, so the run always lasts the full wall: the wall only
   needs to cover spawn-to-pid-written latency with margin. The 0.5 s wall
   is ~35x the worst observed latency (14 ms over 60 pipe-root runs under a
   10-CPU burner — same binary startup path); the run always lasts the full
   wall, so the test takes ~0.5 s plus cleanup. kill_grace 1.0 s is a cap,
   not a wait: cleanup ends as soon as the group is empty, covering the
   reap tail (worst 158 ms over the same 60 runs). *)
let test_timeout_and_group_cleanup _ =
  with_directory (fun cwd ->
      let result =
        run ~program:(executable ()) ~argv:[|"timeout"|]
          ~environment:[|"CABOL_CONTAINED_HELPER=timeout"|]
          ~wall_seconds:0.5 ~kill_grace_seconds:1.0 ~cwd ()
      in
      let failed = failure P.Timed_out result in
      let pid = int_of_string (Bytes.to_string (P.contained_failure_stdout failed)) in
      assert_equal 0
        Cabol_common.Secure_os.(or_raise (group_other_count pid pid));
      assert_raises (Unix.Unix_error (Unix.ECHILD, "waitpid", "")) (fun () ->
          ignore (Unix.waitpid [Unix.WNOHANG] pid)))

(* Bounded readiness wait for a reparented descendant's reap: init's
   reaping can lag under host load. The bound only waits — reaching an
   empty group is still mandatory. *)
let await_group_empty ~what group excluded =
  let rec loop remaining =
    if Cabol_common.Secure_os.(or_raise (group_other_count group excluded)) = 0
    then ()
    else if remaining = 0 then assert_failure what
    else begin
      ignore (Unix.select [] [] [] 0.05);
      loop (remaining - 1)
    end
  in
  loop 200

let parse_holder ~what bytes =
  let descendant, group =
    try Scanf.sscanf (Bytes.to_string bytes) "%d:%d"
          (fun descendant group -> (descendant, group))
    with _ -> assert_failure what
  in
  assert_bool what (descendant > 0 && group > 0);
  (descendant, group)

let test_root_exit_before_descendant _ =
  with_directory (fun cwd ->
      (* Capture and reaping without timeout pressure: the short-lived
         descendant holds the pipes past the root's exit, then exits,
         so the run completes at EOF however slowly the host schedules
         the helpers. The 60 s wall is a cap a healthy run never
         reaches; the Exited status is the root's, and the parsed pid
         proves the supervisor captured the descendant's output across
         the root's early exit. *)
      let short =
        run ~program:(executable ()) ~argv:[|"short-root"|]
          ~environment:[|"CABOL_CONTAINED_HELPER=short-root"|]
          ~wall_seconds:60.0 ~cwd () |> completed
      in
      assert_equal (P.Exited 0) short.P.status;
      let descendant, group =
        parse_holder ~what:"short-lived descendant pid was not captured"
          short.P.stdout
      in
      await_group_empty ~what:"short-lived descendant was not reaped"
        group descendant;
      (* Timeout kind with a measured wall, proving the full conjunction
         on the timed-out run: the failure kind is Timed_out, its captured
         stdout still holds the descendant pid written before the root
         exited, and the group is empty afterwards. The verdict is
         scheduling-independent: the supervisor's pipes are open from
         spawn, the forked descendant writes the pid immediately after
         the root starts, and since the descendant never closes the pipes
         the run always lasts the full wall. The 0.5 s wall is ~35x the
         worst observed spawn-to-pid-written latency (14 ms over 60 runs
         under a 10-CPU burner); the run always lasts the full wall, so
         the test takes ~0.5 s plus cleanup. The group check excludes the
         test runner's own pid — provably outside the child's group, so
         every remaining member counts (excluding the descendant would
         hide exactly the leak this proves absent). kill_grace 1.0 s is a
         cap, not a wait: cleanup ends as soon as the group is empty, and
         the cap covers the reap tail (worst 158 ms over the same 60
         runs, ~6x margin). Timed_out itself certifies the cleanup — the
         core reports Cleanup_failed otherwise. *)
      let timed_out =
        run ~program:(executable ()) ~argv:[|"pipe-root"|]
          ~environment:[|"CABOL_CONTAINED_HELPER=pipe-root"|]
          ~wall_seconds:0.5 ~kill_grace_seconds:1.0 ~cwd ()
        |> failure P.Timed_out
      in
      let _descendant, group =
        parse_holder
          ~what:"timed-out pipe-root descendant pid was not captured"
          (P.contained_failure_stdout timed_out)
      in
      await_group_empty ~what:"timed-out pipe-root group was not reaped"
        group (Unix.getpid ()))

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
  let base = fake_operations () in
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

let test_cleanup_fault_classification _ =
  let run_with operations =
    let module T = Pluc_process_contained_core_testable.Make (struct
        let operations = operations
      end)
    in
    T.run ~program:"tool" ~argv:[|"tool"|] ~environment:[|"PATH=/"|]
      ~cwd:"/" ~stdin:T.Dev_null_stdin ~wall_seconds:1.0
      ~term_grace_seconds:0.01 ~kill_grace_seconds:0.01 ~output_bytes:8
  in
  let assert_cleanup label marker = function
    | Error failure ->
        assert_equal ~msg:label Pluc_process_contained_core_testable.Cleanup_failed
          failure.Pluc_process_contained_core_testable.failure_kind;
        assert_bool (label ^ " detail")
          (let message = failure.failure_message in
           let length = String.length marker in
           let rec contains offset =
             offset + length <= String.length message
             && (String.sub message offset length = marker || contains (offset + 1))
           in contains 0)
    | Ok _ -> assert_failure (label ^ " unexpectedly succeeded")
  in
  let base = fake_operations () in

  let pipe_calls = ref 0 in
  let setup_close = { base with
    pipe=(fun () -> incr pipe_calls;
        if !pipe_calls = 1 then Ok (Unix.stdin, Unix.stdout)
        else Error "setup fault");
    close=(fun _ -> Error "setup cleanup close") }
  in
  assert_cleanup "setup cleanup" "setup cleanup close" (run_with setup_close);

  let spawn_close = { base with
    spawn=(fun _ -> Error (`Other "spawn fault"));
    close=(fun _ -> Error "spawn cleanup close") }
  in
  assert_cleanup "spawn cleanup" "spawn cleanup close" (run_with spawn_close);

  let clock_calls = ref 0 in
  let close_calls = ref 0 in
  let initial_clock = { base with
    monotonic_seconds=(fun () -> incr clock_calls;
        if !clock_calls = 1 then Error "initial clock fault" else Ok 2.0);
    close=(fun _ -> incr close_calls;
        if !close_calls <= 2 then Ok () else Error "clock cleanup close");
    wait_nohang_no_reap=(fun _ ->
        Ok (Pluc_process_contained_core_testable.Wait_exited 0)) }
  in
  assert_cleanup "initial-clock cleanup" "clock cleanup close" (run_with initial_clock);

  let write_close_calls = ref 0 in
  let write_close = { base with
    close=(fun _ -> incr write_close_calls;
        if !write_close_calls = 1 then Error "write close fault" else Ok ());
    wait_nohang_no_reap=(fun _ ->
        Ok (Pluc_process_contained_core_testable.Wait_exited 0)) }
  in
  assert_cleanup "post-spawn write close" "write close fault" (run_with write_close);

  let wait_calls = ref 0 in
  let ticks = ref 0 in
  let signal_cleanup = { base with
    monotonic_seconds=(fun () -> incr ticks; Ok (float !ticks));
    wait_nohang_no_reap=(fun _ -> incr wait_calls;
        if !wait_calls < 3 then Ok Pluc_process_contained_core_testable.Wait_running
        else Ok (Pluc_process_contained_core_testable.Wait_exited 0));
    signal_group=(fun _ _ -> Error "signal cleanup fault") }
  in
  assert_cleanup "signal cleanup" "signal cleanup fault" (run_with signal_cleanup);

  let wait_calls = ref 0 in
  let clock_calls = ref 0 in
  let settle_cleanup = { base with
    monotonic_seconds=(fun () -> incr clock_calls;
        Ok (if !clock_calls = 1 then 0.0 else 2.0));
    select=(fun descriptors _ ->
        if descriptors = [] then Error "settle sleep fault" else Ok []);
    wait_nohang_no_reap=(fun _ -> incr wait_calls;
        if !wait_calls < 4 then Ok Pluc_process_contained_core_testable.Wait_running
        else Ok (Pluc_process_contained_core_testable.Wait_exited 0)) }
  in
  assert_cleanup "settle cleanup" "settle sleep fault" (run_with settle_cleanup);

  let close_calls = ref 0 in
  let stream_close = { base with
    select=(fun descriptors _ -> Ok descriptors);
    read=(fun _ _ _ _ -> Ok 0);
    close=(fun _ -> incr close_calls;
        if !close_calls = 3 then Error "stream close fault" else Ok ());
    wait_nohang_no_reap=(fun _ ->
        Ok (Pluc_process_contained_core_testable.Wait_exited 0)) }
  in
  assert_cleanup "stream close" "stream close fault" (run_with stream_close);

  let reap_failure = { base with
    select=(fun descriptors _ -> Ok descriptors);
    read=(fun _ _ _ _ -> Ok 0);
    wait_nohang_no_reap=(fun _ ->
        Ok (Pluc_process_contained_core_testable.Wait_exited 0));
    reap=(fun _ -> Error "reap cleanup fault") }
  in
  assert_cleanup "reap cleanup" "reap cleanup fault" (run_with reap_failure)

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
    "cleanup-fault-classification" >:: test_cleanup_fault_classification;
  ]

let () = if helper_mode () then exit 0 else run_test_tt_main suite
