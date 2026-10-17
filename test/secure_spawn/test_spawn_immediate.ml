open OUnit2

(* Exact production FFI request layout; this binary links the real
   production C source (spawn_immediate_stubs.c includes it with no
   interception), so these are authentic spawns through the fixed helper. *)
type request = {
  program : string; cwd : string; argv : string array; environment : string array;
  close_descriptors : Unix.file_descr array;
  stdout_descriptor : Unix.file_descr; stderr_descriptor : Unix.file_descr;
  dev_null_stdin : bool;
}
external spawn : request -> int = "cabol_secure_os_spawn_session"
external live_ids : int -> int * int = "cabol_test_spawn_live_ids"

let find_program candidates =
  match List.find_opt Sys.file_exists candidates with
  | Some path -> path
  | None -> assert_failure "no suitable spawn program found"

let immediate_program = find_program ["/usr/bin/true"; "/bin/true"]
let sleep_program = find_program ["/bin/sleep"; "/usr/bin/sleep"]

let request_of program argv = {
  program; cwd = "/"; argv; environment = [||]; close_descriptors = [||];
  stdout_descriptor = Unix.stdout; stderr_descriptor = Unix.stderr;
  dev_null_stdin = true;
}

(* A child that exits immediately must still be confirmed: the bounded retry
   covers the ESRCH-then-late-exit window.  Every spawn is reaped here, so a
   leftover zombie fails the final absence check (kill with signal 0 answers
   ESRCH only when no trace of the pid remains). *)
let immediate_exit _ =
  let req =
    request_of immediate_program [|Filename.basename immediate_program|] in
  let confirmed = ref 0 in
  let last = ref 0 in
  for _ = 1 to 2000 do
    let pid = spawn req in
    incr confirmed;
    last := pid;
    let (got, status) = Unix.waitpid [] pid in
    assert_equal ~msg:"reaped pid" pid got;
    assert_equal ~msg:"exit status" (Unix.WEXITED 0) status
  done;
  assert_equal ~msg:"all immediate exits confirmed" 2000 !confirmed;
  (match Unix.kill !last 0 with
   | () -> assert_failure "spawned pid still present after reap"
   | exception Unix.Unix_error (Unix.ESRCH, _, _) -> ())

(* A long-running child is still confirmed through the session proof
   (getsid = pid and getpgid = pid), not the exit observation. *)
let live_session _ =
  let pid = spawn (request_of sleep_program [|"sleep"; "30"|]) in
  let (session, group) = live_ids pid in
  assert_equal ~msg:"live child runs in its own session" pid session;
  assert_equal ~msg:"live child runs in its own group" pid group;
  Unix.kill pid Sys.sigkill;
  let (got, _) = Unix.waitpid [] pid in
  assert_equal ~msg:"reaped pid" pid got

let () = run_test_tt_main ("spawn immediate evidence" >::: [
  "immediate-exit child is confirmed" >:: immediate_exit;
  "long-running child is confirmed by its session" >:: live_session;
])
