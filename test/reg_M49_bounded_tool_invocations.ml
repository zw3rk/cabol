(** reg_M49 — 2026-09-12 review M49.

    Original repro: user-configured official-tool invocations (validator,
    compact, compactc, version probes) ran through unbounded [Sys.command]
    / [open_process_in] — a hung tool wedged the compile forever.

    + a normal command runs bounded and captures stdout/stderr;
    − a hung command is SIGKILLed at the deadline and reported as exit
      124 (the conventional timeout status), instead of wedging;
    R the bounded runner's contract (fast commands finish, hung ones are
      killed well before an unbounded run would return). *)

open OUnit2

let contains haystack needle =
  let n = String.length needle in
  let rec loop i =
    i + n <= String.length haystack
    && (String.sub haystack i n = needle || loop (i + 1))
  in
  n = 0 || loop 0

let test_fast_command_captures_output _ =
  let code, out_path, err_path =
    Cabol_midnight.Backend.run_shell_command_bounded
      ~timeout_seconds:30 "echo hello-m49"
  in
  Fun.protect
    ~finally:(fun () ->
      List.iter (fun p -> try Sys.remove p with _ -> ()) [ out_path; err_path ])
    (fun () ->
      assert_equal ~msg:"fast command exits 0" 0 code;
      let out =
        try In_channel.with_open_bin out_path In_channel.input_all with _ -> ""
      in
      assert_bool
        (Printf.sprintf "stdout captured, got %S" out)
        (contains out "hello-m49"))

let test_hung_command_is_killed_at_deadline _ =
  let start = Unix.gettimeofday () in
  let code, out_path, err_path =
    Cabol_midnight.Backend.run_shell_command_bounded
      ~timeout_seconds:2 "sleep 600"
  in
  let elapsed = Unix.gettimeofday () -. start in
  Fun.protect
    ~finally:(fun () ->
      List.iter (fun p -> try Sys.remove p with _ -> ()) [ out_path; err_path ])
    (fun () ->
      assert_bool
        (Printf.sprintf
           "M49: the hung tool must be killed at the deadline, took %.1fs"
           elapsed)
        (elapsed < 30.0);
      assert_equal ~msg:"killed tool reports the timeout status" 124 code)

let test_failing_command_exit_code_preserved _ =
  let code, out_path, err_path =
    Cabol_midnight.Backend.run_shell_command_bounded
      ~timeout_seconds:30 "exit 3"
  in
  Fun.protect
    ~finally:(fun () ->
      List.iter (fun p -> try Sys.remove p with _ -> ()) [ out_path; err_path ])
    (fun () ->
      assert_equal ~msg:"genuine failure exit code preserved" 3 code)

let () =
  run_test_tt_main
    ("reg-m49-bounded-tool-invocations"
    >::: [
           "fast command captures output" >:: test_fast_command_captures_output;
           "hung command killed at deadline" >:: test_hung_command_is_killed_at_deadline;
           "failure exit code preserved" >:: test_failing_command_exit_code_preserved;
         ])
