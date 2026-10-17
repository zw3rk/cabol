open OUnit2

(* Exact production FFI request layout; no Cabol_common linkage, so this
   executable uses the OS-intercepted copy of the production C source only. *)
type request = {
  program : string; cwd : string; argv : string array; environment : string array;
  close_descriptors : Unix.file_descr array;
  stdout_descriptor : Unix.file_descr; stderr_descriptor : Unix.file_descr;
  dev_null_stdin : bool;
}
external spawn : request -> int = "cabol_secure_os_spawn_session"
external scenario : int -> unit = "cabol_test_spawn_scenario"
external counts : unit -> int * int * int = "cabol_test_spawn_counts"
external sleep_eintrs : int -> unit = "cabol_test_spawn_sleep_eintrs"
external sleep_count : unit -> int = "cabol_test_spawn_sleep_count"

let request = {
  program = "/test/owned-child"; cwd = "/"; argv = [|"owned-child"|];
  environment = [||]; close_descriptors = [||];
  stdout_descriptor = Unix.stdout; stderr_descriptor = Unix.stderr;
  dev_null_stdin = true;
}

let contains text part =
  let rec loop i = i + String.length part <= String.length text &&
    (String.sub text i (String.length part) = part || loop (i + 1)) in
  loop 0

let failure mode cause parts expected_counts _ =
  scenario mode;
  (match spawn request with
   | _ -> assert_failure "ownership failure was accepted"
   | exception Unix.Unix_error (actual, operation, path) ->
       assert_equal cause actual;
       assert_equal request.program path;
       List.iter (fun part -> assert_bool
         (Printf.sprintf "expected %S in operation %S" part operation)
         (contains operation part)) parts);
  assert_equal ~msg:"single non-reaping observation and exact owned-child cleanup"
    expected_counts (counts ())

let success mode expected_counts _ =
  scenario mode;
  assert_equal 424242 (spawn request);
  assert_equal expected_counts (counts ())

(* A failure with scripted spacing-sleep EINTRs: the production remainder
   handling must still reach the verdict, with the exact sleep call count. *)
let failure_with_sleeps mode eintr_budget cause parts expected_counts
    expected_sleeps _ =
  scenario mode;
  sleep_eintrs eintr_budget;
  (match spawn request with
   | _ -> assert_failure "ownership failure was accepted"
   | exception Unix.Unix_error (actual, operation, path) ->
       assert_equal cause actual;
       assert_equal request.program path;
       List.iter (fun part -> assert_bool
         (Printf.sprintf "expected %S in operation %S" part operation)
         (contains operation part)) parts);
  assert_equal ~msg:"single non-reaping observation and exact owned-child cleanup"
    expected_counts (counts ());
  assert_equal ~msg:"exact spacing-sleep calls" expected_sleeps (sleep_count ())

(* A success with scripted spacing-sleep EINTRs: the remainder handling must
   complete the spacing and still confirm the child. *)
let success_with_sleeps mode eintr_budget expected_counts expected_sleeps _ =
  scenario mode;
  sleep_eintrs eintr_budget;
  assert_equal 424242 (spawn request);
  assert_equal expected_counts (counts ());
  assert_equal ~msg:"exact spacing-sleep calls" expected_sleeps (sleep_count ())

let () = run_test_tt_main ("spawn stage evidence" >::: [
  "live private session" >:: success 0 (0,0,0);
  "initial spawn ESRCH" >:: failure 1 Unix.ESRCH ["posix_spawn"] (0,0,0);
  "ESRCH before exit observation" >:: failure 2 Unix.ESRCH
    ["confirm_spawned_session"; "waitid=0"; "wait_pid=0"; "attempts=100"]
    (100,1,1);
  "observed exited child preserves later reap" >:: success 3 (1,0,0);
  "late exit inside the bound is confirmed" >:: success 8 (4,0,0);
  "wrong session stays rejected" >:: failure 4 Unix.EPERM
    ["confirm_spawned_session"; "wait_checked=0"] (0,1,1);
  "interrupted exit observation stays rejected" >:: failure 5 Unix.ESRCH
    ["confirm_spawned_session"; "waitid=-1"; "attempts=100"] (100,1,1);
  "session-query transition stays rejected" >:: failure 6 Unix.ESRCH
    ["confirm_spawned_session"; "sid=424242"; "pgid=-1"; "wait_pid=0";
     "attempts=100"] (100,1,1);
  "non-ESRCH query error stays rejected" >:: failure 7 Unix.EPERM
    ["confirm_spawned_session"; "wait_checked=0"] (0,1,1);
  "session EPERM with group ESRCH fails fast" >:: failure 9 Unix.EPERM
    ["confirm_spawned_session"; "wait_checked=0"; "attempts=1"] (0,1,1);
  "session ESRCH with group EPERM fails fast" >:: failure 10 Unix.EPERM
    ["confirm_spawned_session"; "wait_checked=0"; "attempts=1"] (0,1,1);
  "permanent wait error fails fast with that error" >:: failure 11 Unix.ECHILD
    ["confirm_spawned_session"; "wait_checked=1"; "waitid=-1"; "attempts=1"]
    (1,1,1);
  "interrupted spacing sleep is completed" >:: success_with_sleeps 12 2
    (3,0,0) 4;
  "spacing-sleep EINTR storm stays bounded" >:: failure_with_sleeps 13 100000
    Unix.ESRCH
    ["confirm_spawned_session"; "waitid=0"; "wait_pid=0"; "attempts=100"]
    (100,1,1) 891;
])
