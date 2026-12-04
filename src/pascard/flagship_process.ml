(* PasCard's pluc process runner: the FE-facing status vocabulary and
   result taxonomy stay here; the machinery (timeout normalizer with the
   adv0821 clamp-wave semantics, EINTR-safe WNOHANG polling, SIGTERM/SIGKILL
   terminate-and-reap, live output policing, bounded reads) is the shared
   backend harness [Cabol_backend.Pluc_process] since the DEBT-SURF2
   de-duplication (adversarial review S5). *)

module Pluc = Cabol_backend.Pluc_process

type process_status =
  | Process_exited of int
  | Process_signaled of int
  | Process_unavailable of string
  | Process_output_limit of string

type process_result = {
  status : process_status;
  stdout : (bytes, string) result;
  stderr : (bytes, string) result;
  timed_out : bool;
}

let max_output_bytes = 1024 * 1024

(* Terminate grace (seconds) for our own kills; output is policed live
   against [max_output_bytes] while the child runs. *)
let terminate_grace_seconds = 0.25

let exception_message exn =
  match exn with
  | Unix.Unix_error (error, function_name, argument) ->
      Printf.sprintf "%s(%s): %s" function_name argument
        (Unix.error_message error)
  | Sys_error message -> message
  | exn -> Printexc.to_string exn

let close_fd fd =
  try Unix.close fd with Unix.Unix_error _ -> ()

let remove_file path =
  try Sys.remove path with Sys_error _ -> ()

let process_status_of_unix = function
  | Unix.WEXITED code -> Process_exited code
  | Unix.WSIGNALED signal -> Process_signaled signal
  | Unix.WSTOPPED signal -> Process_signaled signal

let output_policer ~stdout_path ~stderr_path () =
  match Pluc.file_size_over ~cap:max_output_bytes stdout_path with
  | Some reason -> Some ("stdout: " ^ reason)
  | None -> (
      match Pluc.file_size_over ~cap:max_output_bytes stderr_path with
      | Some reason -> Some ("stderr: " ^ reason)
      | None -> None)

let result_of_poll = function
  | Pluc.Poll_reaped status -> (process_status_of_unix status, false)
  | Pluc.Poll_timed_out (Some status) -> (process_status_of_unix status, true)
  | Pluc.Poll_timed_out None ->
      (Process_unavailable "timed-out child could not be reaped", true)
  | Pluc.Poll_output_limit reason -> (Process_output_limit reason, false)
  | Pluc.Poll_wait_failed reason ->
      (Process_unavailable ("waitpid failed: " ^ reason), false)

let read_result path stream =
  Pluc.read_bounded ~stream ~cap:max_output_bytes path

let result_with_reads ~status ~timed_out ~stdout_path ~stderr_path =
  let stdout = read_result stdout_path "stdout" in
  let stderr = read_result stderr_path "stderr" in
  let status =
    match status with
    | Process_output_limit _ -> status
    | _ -> (
        match (stdout, stderr) with
        | Error reason, _ | _, Error reason -> Process_unavailable reason
        | Ok _, Ok _ -> status)
  in
  { status; stdout; stderr; timed_out }

let run ?(timeout_seconds = 5.0) ~command argv =
  let timeout_seconds = Pluc.normalize_timeout_seconds timeout_seconds in
  let stdout_path = ref None in
  let stderr_path = ref None in
  let stdout_fd = ref None in
  let stderr_fd = ref None in
  let stdin_fd = ref None in
  let child_pid = ref None in
  let cleanup () =
    Option.iter close_fd !stdout_fd;
    Option.iter close_fd !stderr_fd;
    Option.iter close_fd !stdin_fd;
    Option.iter remove_file !stdout_path;
    Option.iter remove_file !stderr_path
  in
  let unavailable reason =
    {
      status = Process_unavailable reason;
      stdout = Error ("stdout unavailable: " ^ reason);
      stderr = Error ("stderr unavailable: " ^ reason);
      timed_out = false;
    }
  in
  Fun.protect ~finally:cleanup (fun () ->
      try
        stdout_path := Some (Filename.temp_file "pascard_flagship_stdout_" ".tmp");
        stderr_path := Some (Filename.temp_file "pascard_flagship_stderr_" ".tmp");
        (* M25 follow-up: Filename.temp_file creates with 0600 & ~umask; a
           restrictive inherited umask (e.g. 0300) masks owner-write, and
           the O_WRONLY reopen below would fail with EACCES. chmod is not
           umask-masked, so force the mode explicitly. *)
        Option.iter
          (fun path -> try Unix.chmod path 0o600 with Unix.Unix_error _ -> ())
          !stdout_path;
        Option.iter
          (fun path -> try Unix.chmod path 0o600 with Unix.Unix_error _ -> ())
          !stderr_path;
        match (!stdout_path, !stderr_path) with
        | None, _ | _, None -> unavailable "process output paths unavailable"
        | Some stdout_path, Some stderr_path ->
            stdout_fd :=
              Some (Unix.openfile stdout_path [ Unix.O_WRONLY; Unix.O_TRUNC ] 0o600);
            stderr_fd :=
              Some (Unix.openfile stderr_path [ Unix.O_WRONLY; Unix.O_TRUNC ] 0o600);
            stdin_fd := Some (Unix.openfile "/dev/null" [ Unix.O_RDONLY ] 0);
            let pid =
              match (!stdin_fd, !stdout_fd, !stderr_fd) with
              | Some input, Some output, Some error ->
                  Unix.create_process command argv input output error
              | _ -> 0
            in
            if pid = 0 then unavailable "process file descriptors unavailable"
            else (
              child_pid := Some pid;
              Option.iter close_fd !stdout_fd;
              stdout_fd := None;
              Option.iter close_fd !stderr_fd;
              stderr_fd := None;
              Option.iter close_fd !stdin_fd;
              stdin_fd := None;
              let status, timed_out =
                result_of_poll
                  (Pluc.poll ~grace:terminate_grace_seconds
                     ~policer:(output_policer ~stdout_path ~stderr_path)
                     ~pid
                     ~deadline:(Unix.gettimeofday () +. timeout_seconds))
              in
              child_pid := None;
              result_with_reads ~status
                ~timed_out ~stdout_path ~stderr_path)
      with exn ->
        Option.iter
          (fun pid ->
            ignore (Pluc.terminate_and_reap ~grace:terminate_grace_seconds pid);
            child_pid := None)
          !child_pid;
        unavailable (exception_message exn))

let status_description = function
  | Process_exited code -> Printf.sprintf "exit %d" code
  | Process_signaled signal -> Printf.sprintf "signal %d" signal
  | Process_unavailable reason -> reason
  | Process_output_limit reason -> "output limit exceeded (" ^ reason ^ ")"
