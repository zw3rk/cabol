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
let min_timeout_seconds = 0.01
(* adv0821 S7 (DEBT-SURF2, clamp wave): the old hard 5.0s ceiling silently
   overrode the caller's budget — [measurement_tools.ml] has defaulted to
   20.0s since 2026-08-17 and every pluc run was clamped back down to 5.0s.
   The normalizer now only enforces a small floor (zero/negative/NaN) and a
   generous finite ceiling for non-finite or absurd budgets so the poll loop
   can never wait unbounded; every configured timeout in between — including
   the 20.0s default — is respected as given. *)
let max_timeout_seconds = 3600.0

let normalize_timeout_seconds timeout_seconds =
  match classify_float timeout_seconds with
  | FP_nan -> min_timeout_seconds
  | FP_infinite ->
      if timeout_seconds > 0.0 then max_timeout_seconds
      else min_timeout_seconds
  | FP_zero | FP_normal | FP_subnormal ->
      if timeout_seconds <= min_timeout_seconds then min_timeout_seconds
      else if timeout_seconds >= max_timeout_seconds then max_timeout_seconds
      else timeout_seconds

let close_fd fd =
  try Unix.close fd with Unix.Unix_error _ -> ()

let remove_file path =
  try Sys.remove path with Sys_error _ -> ()

let exception_message exn =
  match exn with
  | Unix.Unix_error (error, function_name, argument) ->
      Printf.sprintf "%s(%s): %s" function_name argument
        (Unix.error_message error)
  | Sys_error message -> message
  | exn -> Printexc.to_string exn

let wait_blocking pid =
  let rec loop () =
    try Some (snd (Unix.waitpid [] pid)) with
    | Unix.Unix_error (Unix.EINTR, _, _) -> loop ()
    | Unix.Unix_error (Unix.ECHILD, _, _) -> None
    | _ -> None
  in
  loop ()

let sleep_retry seconds =
  let rec loop () =
    try ignore (Unix.select [] [] [] seconds) with
    | Unix.Unix_error (Unix.EINTR, _, _) -> loop ()
  in
  loop ()

let send_signal pid signal =
  try Unix.kill pid signal with Unix.Unix_error _ -> ()

type wait_outcome =
  | Still_running
  | Reaped of Unix.process_status
  | Wait_failed of string

let wait_once pid =
  try
    match Unix.waitpid [ Unix.WNOHANG ] pid with
    | 0, _ -> Still_running
    | _, status -> Reaped status
  with
  | Unix.Unix_error (Unix.EINTR, _, _) -> Still_running
  | Unix.Unix_error (Unix.ECHILD, _, _) -> Reaped (Unix.WEXITED 0)
  | exn -> Wait_failed (exception_message exn)

let terminate_and_reap pid =
  send_signal pid Sys.sigterm;
  let grace_deadline = Unix.gettimeofday () +. 0.25 in
  let rec grace () =
    match wait_once pid with
    | Reaped status -> Some status
    | Wait_failed _ when Unix.gettimeofday () >= grace_deadline ->
        send_signal pid Sys.sigkill;
        wait_blocking pid
    | Wait_failed _ ->
        send_signal pid Sys.sigkill;
        wait_blocking pid
    | Still_running when Unix.gettimeofday () >= grace_deadline ->
        send_signal pid Sys.sigkill;
        wait_blocking pid
    | Still_running ->
        sleep_retry 0.01;
        grace ()
  in
  grace ()

let size_of path =
  try
    let size = (Unix.stat path).Unix.st_size in
    if size > max_output_bytes then
      Error "output limit exceeded"
    else Ok ()
  with exn -> Error ("output file unavailable: " ^ exception_message exn)

let output_limit paths =
  match (size_of paths) with
  | Ok () -> None
  | Error reason -> Some reason

let process_status_of_unix = function
  | Unix.WEXITED code -> Process_exited code
  | Unix.WSIGNALED signal -> Process_signaled signal
  | Unix.WSTOPPED signal -> Process_signaled signal

let poll_until ~stdout_path ~stderr_path pid deadline =
  let rec loop () =
    match output_limit stdout_path with
    | Some reason ->
        ignore (terminate_and_reap pid);
        Process_output_limit ("stdout: " ^ reason), false
    | None -> (
        match output_limit stderr_path with
        | Some reason ->
            ignore (terminate_and_reap pid);
            Process_output_limit ("stderr: " ^ reason), false
        | None ->
            match wait_once pid with
            | Reaped status ->
                (match output_limit stdout_path with
                | Some reason -> Process_output_limit ("stdout: " ^ reason), false
                | None -> (
                    match output_limit stderr_path with
                    | Some reason -> Process_output_limit ("stderr: " ^ reason), false
                    | None -> process_status_of_unix status, false))
            | Wait_failed reason ->
                ignore (terminate_and_reap pid);
                Process_unavailable ("waitpid failed: " ^ reason), false
            | Still_running when Unix.gettimeofday () >= deadline ->
                let status = terminate_and_reap pid in
                (match status with
                | Some status -> process_status_of_unix status, true
                | None ->
                    Process_unavailable "timed-out child could not be reaped", true)
            | Still_running ->
                sleep_retry 0.01;
                loop ()
        )
  in
  loop ()

let read_bounded path stream =
  match
    try Ok (Unix.openfile path [ Unix.O_RDONLY ] 0)
    with exn -> Error (stream ^ " output read failed: " ^ exception_message exn)
  with
  | Error reason -> Error reason
  | Ok fd ->
      let buffer = Bytes.create (max_output_bytes + 1) in
      let close () = close_fd fd in
      Fun.protect ~finally:close (fun () ->
          let rec read offset =
            if offset = Bytes.length buffer then Error (stream ^ " output limit exceeded")
            else
              try
                match Unix.read fd buffer offset (Bytes.length buffer - offset) with
                | 0 ->
                    if offset > max_output_bytes then
                      Error (stream ^ " output limit exceeded")
                    else Ok (Bytes.sub buffer 0 offset)
                | count -> read (offset + count)
              with Unix.Unix_error (Unix.EINTR, _, _) -> read offset
          in
          read 0)

let read_result path stream =
  read_bounded path stream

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
  let timeout_seconds = normalize_timeout_seconds timeout_seconds in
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
                poll_until ~stdout_path ~stderr_path pid
                  (Unix.gettimeofday () +. timeout_seconds)
              in
              child_pid := None;
              result_with_reads ~status
                ~timed_out ~stdout_path ~stderr_path)
      with exn ->
        Option.iter
          (fun pid ->
            ignore (terminate_and_reap pid);
            child_pid := None)
          !child_pid;
        unavailable (exception_message exn))

let status_description = function
  | Process_exited code -> Printf.sprintf "exit %d" code
  | Process_signaled signal -> Printf.sprintf "signal %d" signal
  | Process_unavailable reason -> reason
  | Process_output_limit reason -> "output limit exceeded (" ^ reason ^ ")"
