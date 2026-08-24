type stdin_policy = Inherit_stdin | Dev_null_stdin
type contained_status = Exited of int | Signaled of int

type contained_result = {
  status : contained_status;
  stdout : bytes;
  stderr : bytes;
}

type contained_failure_kind =
  | Invalid_request
  | Program_missing
  | Program_not_executable
  | Program_format
  | Spawn_failed
  | Timed_out
  | Output_limit
  | Supervision_failed
  | Cleanup_failed

type contained_failure = {
  failure_kind : contained_failure_kind;
  failure_message : string;
  failure_stdout : bytes;
  failure_stderr : bytes;
}

type spawn_request = {
  resolved_program : string;
  cwd : string;
  argv : string array;
  environment : string array;
  close_descriptors : Unix.file_descr array;
  stdout_descriptor : Unix.file_descr;
  stderr_descriptor : Unix.file_descr;
  stdin_policy : stdin_policy;
}

type wait_observation = Wait_running | Wait_exited of int | Wait_signaled of int

type operations = {
  monotonic_seconds : unit -> (float, string) result;
  realpath : string -> (string, Unix.error) result;
  stat : string -> (Unix.stats, Unix.error) result;
  executable : string -> (bool, Unix.error) result;
  pipe : unit -> (Unix.file_descr * Unix.file_descr, string) result;
  set_close_on_exec : Unix.file_descr -> (unit, string) result;
  set_nonblock : Unix.file_descr -> (unit, string) result;
  close : Unix.file_descr -> (unit, string) result;
  spawn : spawn_request -> (int, [ `Missing | `Permission | `Format | `Other of string ]) result;
  select : Unix.file_descr list -> float -> (Unix.file_descr list, string) result;
  read : Unix.file_descr -> bytes -> int -> int -> (int, [ `Again | `Error of string ]) result;
  wait_nohang_no_reap : int -> (wait_observation, string) result;
  group_other_count : int -> int -> (int, string) result;
  signal_group : int -> int -> (unit, string) result;
  reap : int -> (int * Unix.process_status, string) result;
}

let finite_positive value =
  match classify_float value with
  | FP_normal | FP_subnormal -> value > 0.0
  | FP_zero | FP_infinite | FP_nan -> false

let has_nul value = String.contains value '\000'

let bytes_of_buffer buffer = Bytes.of_string (Buffer.contents buffer)

let failure kind message stdout stderr =
  Error { failure_kind=kind; failure_message=message;
          failure_stdout=bytes_of_buffer stdout;
          failure_stderr=bytes_of_buffer stderr }

let failure_empty kind message =
  Error { failure_kind=kind; failure_message=message;
          failure_stdout=Bytes.empty; failure_stderr=Bytes.empty }

let environment_path environment =
  Array.fold_left (fun found item ->
      match found with
      | Some _ -> found
      | None when String.length item >= 5 && String.sub item 0 5 = "PATH=" ->
          Some (String.sub item 5 (String.length item - 5))
      | None -> None) None environment

let path_in_cwd cwd value =
  if Filename.is_relative value then Filename.concat cwd value else value

module Make (O : sig val operations : operations end) = struct
  type nonrec stdin_policy = stdin_policy = Inherit_stdin | Dev_null_stdin
  type nonrec contained_status = contained_status = Exited of int | Signaled of int
  type nonrec contained_result = contained_result = {
    status : contained_status;
    stdout : bytes;
    stderr : bytes;
  }
  type nonrec contained_failure_kind = contained_failure_kind =
    | Invalid_request | Program_missing | Program_not_executable
    | Program_format | Spawn_failed | Timed_out | Output_limit
    | Supervision_failed | Cleanup_failed
  type nonrec contained_failure = contained_failure

  let contained_failure_kind value = value.failure_kind
  let contained_failure_message value = value.failure_message
  let contained_failure_stdout value = Bytes.copy value.failure_stdout
  let contained_failure_stderr value = Bytes.copy value.failure_stderr

  let candidate candidate =
    match O.operations.stat candidate with
    | Error (Unix.ENOENT | Unix.ENOTDIR) -> `Missing
    | Error (Unix.EACCES | Unix.EPERM) -> `Permission
    | Error error -> `Failure (Unix.error_message error)
    | Ok information when information.Unix.st_kind <> Unix.S_REG -> `Not_executable
    | Ok _ ->
        (match O.operations.executable candidate with
         | Ok true -> `Found candidate
         | Ok false | Error (Unix.EACCES | Unix.EPERM) -> `Permission
         | Error (Unix.ENOENT | Unix.ENOTDIR) -> `Missing
         | Error error -> `Failure (Unix.error_message error))

  let resolve ~program ~environment ~cwd =
    let direct values =
      match candidate values with
      | `Found path -> Ok path
      | `Missing -> Error (Program_missing, "program does not exist: " ^ values)
      | `Permission | `Not_executable ->
          Error (Program_not_executable, "program is not executable: " ^ values)
      | `Failure detail -> Error (Spawn_failed, "program lookup failed: " ^ detail)
    in
    if not (Filename.is_relative program) then direct program
    else if String.contains program '/' then direct (path_in_cwd cwd program)
    else
      let components =
        match environment_path environment with
        | None -> []
        | Some value -> String.split_on_char ':' value
      in
      let rec search permission = function
        | [] ->
            if permission then
              Error (Program_not_executable, "program was found but is not executable: " ^ program)
            else Error (Program_missing, "program was not found in supplied PATH: " ^ program)
        | component :: rest ->
            let directory = if String.equal component "" then cwd else path_in_cwd cwd component in
            let path = Filename.concat directory program in
            match candidate path with
            | `Found path -> Ok path
            | `Missing -> search permission rest
            | `Permission | `Not_executable -> search true rest
            | `Failure detail -> Error (Spawn_failed, "program lookup failed: " ^ detail)
      in
      search false components

  let close_all descriptors =
    List.fold_left (fun first descriptor ->
        match O.operations.close descriptor, first with
        | Ok (), first -> first
        | Error message, None -> Some message
        | Error _, Some _ -> first) None descriptors

  let sleep duration =
    match O.operations.select [] duration with Ok _ -> Ok () | Error message -> Error message

  type child = {
    pid : int;
    stdout_fd : Unix.file_descr;
    stderr_fd : Unix.file_descr;
    stdout_buffer : Buffer.t;
    stderr_buffer : Buffer.t;
    mutable stdout_open : bool;
    mutable stderr_open : bool;
    mutable exit : contained_status option;
    mutable group_gone : bool;
    mutable reaped : bool;
  }

  let close_stream child stdout =
    let open_flag, descriptor =
      if stdout then child.stdout_open, child.stdout_fd
      else child.stderr_open, child.stderr_fd
    in
    if not open_flag then Ok ()
    else
      match O.operations.close descriptor with
      | Error _ as failure -> failure
      | Ok () ->
          if stdout then child.stdout_open <- false else child.stderr_open <- false;
          Ok ()

  let drain ~cap child stdout =
    let descriptor, buffer =
      if stdout then child.stdout_fd, child.stdout_buffer
      else child.stderr_fd, child.stderr_buffer
    in
    let scratch = Bytes.create 16384 in
    let rec loop () =
      let used = Buffer.length child.stdout_buffer + Buffer.length child.stderr_buffer in
      let remaining = cap - used in
      let requested =
        if remaining >= Bytes.length scratch then Bytes.length scratch
        else remaining + 1
      in
      match O.operations.read descriptor scratch 0 requested with
      | Error `Again -> Ok `Open
      | Error (`Error message) -> Error (`Read message)
      | Ok 0 ->
          (match close_stream child stdout with
           | Ok () -> Ok `Closed
           | Error message -> Error (`Close message))
      | Ok count when count > remaining -> Error `Limit
      | Ok count -> Buffer.add_subbytes buffer scratch 0 count; loop ()
    in
    loop ()

  let poll_exit child =
    match child.exit with
    | Some _ -> Ok ()
    | None ->
        match O.operations.wait_nohang_no_reap child.pid with
        | Error _ as failure -> failure
        | Ok Wait_running -> Ok ()
        | Ok (Wait_exited code) -> child.exit <- Some (Exited code); Ok ()
        | Ok (Wait_signaled signal) -> child.exit <- Some (Signaled signal); Ok ()

  let poll_group child =
    if child.group_gone then Ok false
    else
      match child.exit with
      | None -> Ok true
      | Some _ ->
          (match O.operations.group_other_count child.pid child.pid with
           | Error _ as failure -> failure
           | Ok 0 -> child.group_gone <- true; Ok false
           | Ok _ -> Ok true)

  let reap child =
    if child.reaped then Error "direct child was already reaped"
    else if child.exit = None || not child.group_gone then
      Error "reap requested before root exit and final group absence"
    else
      match O.operations.reap child.pid with
      | Error _ as failure -> failure
      | Ok (pid, _) when pid <> child.pid -> Error "waitpid returned another pid"
      | Ok _ -> child.reaped <- true; Ok ()

  let cleanup ~term_grace_seconds ~kill_grace_seconds child =
    let first = ref None in
    let signal_failure = ref None in
    let note message = if !first = None then first := Some message in
    let signal value =
      if not child.group_gone && not child.reaped then
        match O.operations.signal_group child.pid value with
        | Ok () -> ()
        | Error message -> if !signal_failure = None then signal_failure := Some message
    in
    let rec settle deadline =
      (match poll_exit child with Ok () -> () | Error message -> note message);
      (match poll_group child with Ok _ -> () | Error message -> note message);
      if (child.exit = None || not child.group_gone) then
        match O.operations.monotonic_seconds () with
        | Error message -> note message
        | Ok now when now < deadline ->
            (match sleep 0.01 with Ok () -> settle deadline | Error message -> note message)
        | Ok _ -> ()
    in
    (* Observe before signalling.  A fast root can already be a zombie with no
       remaining group; probing that dead group is both unnecessary and, on
       Darwin, can report EPERM instead of ESRCH. *)
    (match poll_exit child with Ok () -> () | Error message -> note message);
    (match poll_group child with Ok _ -> () | Error message -> note message);
    signal Sys.sigterm;
    (match O.operations.monotonic_seconds () with
     | Error message -> note message
     | Ok now -> settle (now +. term_grace_seconds));
    if child.exit = None || not child.group_gone then signal Sys.sigkill;
    (match O.operations.monotonic_seconds () with
     | Error message -> note message
     | Ok now -> settle (now +. kill_grace_seconds));
    if child.exit <> None && child.group_gone then
      (match reap child with Ok () -> () | Error message -> note message);
    let descriptors =
      (if child.stdout_open then [child.stdout_fd] else [])
      @ (if child.stderr_open then [child.stderr_fd] else [])
    in
    (match close_all descriptors with None -> () | Some message -> note message);
    child.stdout_open <- false;
    child.stderr_open <- false;
    if not child.reaped || not child.group_gone then
      Error (Option.value !first
               ~default:(Option.value !signal_failure
                           ~default:"process group did not disappear before cleanup bound"))
    else match !first with None -> Ok () | Some message -> Error message

  let supervise ~deadline ~output_bytes child =
    let rec loop () =
      let read_fds =
        (if child.stdout_open then [child.stdout_fd] else [])
        @ (if child.stderr_open then [child.stderr_fd] else [])
      in
      match O.operations.select read_fds 0.01 with
      | Error message -> Error (`Supervision message)
      | Ok ready ->
          let ready descriptor = List.exists ((=) descriptor) ready in
          let drain_one stdout =
            let descriptor = if stdout then child.stdout_fd else child.stderr_fd in
            let opened = if stdout then child.stdout_open else child.stderr_open in
            if opened && ready descriptor then drain ~cap:output_bytes child stdout
            else Ok `Open
          in
          (match drain_one true with
           | Error `Limit -> Error `Limit
           | Error (`Read message | `Close message) -> Error (`Supervision message)
           | Ok _ ->
               match drain_one false with
               | Error `Limit -> Error `Limit
               | Error (`Read message | `Close message) -> Error (`Supervision message)
               | Ok _ ->
                   match poll_exit child with
                   | Error message -> Error (`Supervision message)
                   | Ok () ->
                       match poll_group child with
                       | Error message -> Error (`Supervision message)
                       | Ok group_exists ->
                           if child.exit <> None && not group_exists
                              && not child.stdout_open && not child.stderr_open then Ok ()
                           else
                             match O.operations.monotonic_seconds () with
                             | Error message -> Error (`Supervision message)
                             | Ok now when now >= deadline -> Error `Timeout
                             | Ok _ -> loop ())
    in loop ()

  let validate ~program ~argv ~environment ~cwd ~wall_seconds
      ~term_grace_seconds ~kill_grace_seconds ~output_bytes =
    if String.equal program "" then Some "program is empty"
    else if Array.length argv = 0 || String.equal argv.(0) "" then Some "argv or argv[0] is empty"
    else if String.equal cwd "" then Some "cwd is empty"
    else if has_nul program || has_nul cwd || Array.exists has_nul argv
            || Array.exists has_nul environment then Some "request contains NUL"
    else if not (finite_positive wall_seconds) then Some "wall limit is not positive and finite"
    else if not (finite_positive term_grace_seconds) then Some "TERM grace is not positive and finite"
    else if not (finite_positive kill_grace_seconds) then Some "KILL grace is not positive and finite"
    else if output_bytes <= 0 then Some "output cap is not positive"
    else if wall_seconds > max_float -. term_grace_seconds
            || wall_seconds +. term_grace_seconds > max_float -. kill_grace_seconds then
      Some "time limit arithmetic overflows"
    else None

  let run ~program ~argv ~environment ~cwd ~stdin ~wall_seconds
      ~term_grace_seconds ~kill_grace_seconds ~output_bytes =
    match validate ~program ~argv ~environment ~cwd ~wall_seconds
            ~term_grace_seconds ~kill_grace_seconds ~output_bytes with
    | Some message -> failure_empty Invalid_request message
    | None ->
        let canonical_cwd =
          match O.operations.realpath cwd with
          | Ok path -> Ok path
          | Error error -> Error (Spawn_failed,
              "cwd resolution failed: " ^ Unix.error_message error)
        in
        match canonical_cwd with
        | Error (kind, message) -> failure_empty kind message
        | Ok cwd -> match resolve ~program ~environment ~cwd with
        | Error (kind, message) -> failure_empty kind message
        | Ok resolved_program ->
            let descriptors = ref [] in
            let remember (read_fd, write_fd) =
              descriptors := read_fd :: write_fd :: !descriptors;
              read_fd, write_fd
            in
            let setup_result =
              match O.operations.pipe () with
              | Error _ as failure -> failure
              | Ok pair ->
                  let stdout_read, stdout_write = remember pair in
                  match O.operations.pipe () with
                  | Error _ as failure -> failure
                  | Ok pair ->
                      let stderr_read, stderr_write = remember pair in
                      let configure descriptor =
                        match O.operations.set_close_on_exec descriptor with
                        | Error _ as failure -> failure
                        | Ok () -> O.operations.set_nonblock descriptor
                      in
                      match configure stdout_read with
                      | Error _ as failure -> failure
                      | Ok () ->
                          match configure stderr_read with
                          | Error _ as failure -> failure
                          | Ok () -> Ok (stdout_read, stdout_write, stderr_read, stderr_write)
            in
            match setup_result with
            | Error message ->
                ignore (close_all !descriptors);
                failure_empty Supervision_failed ("pipe setup failed: " ^ message)
            | Ok (stdout_read, stdout_write, stderr_read, stderr_write) ->
                let request =
                  { resolved_program; cwd; argv=Array.copy argv;
                    environment=Array.copy environment;
                    close_descriptors=Array.of_list !descriptors;
                    stdout_descriptor=stdout_write; stderr_descriptor=stderr_write;
                    stdin_policy=stdin }
                in
                match O.operations.spawn request with
                | Error cause ->
                    ignore (close_all !descriptors);
                    let kind, message = match cause with
                      | `Missing -> Program_missing, "program disappeared before spawn"
                      | `Permission -> Program_not_executable, "program is not executable at spawn"
                      | `Format -> Program_format, "program has no executable format"
                      | `Other message -> Spawn_failed, message
                    in
                    failure_empty kind message
                | Ok pid ->
                    let write_close = close_all [stdout_write; stderr_write] in
                    descriptors := [stdout_read; stderr_read];
                    let child =
                      { pid; stdout_fd=stdout_read; stderr_fd=stderr_read;
                        stdout_buffer=Buffer.create 256; stderr_buffer=Buffer.create 256;
                        stdout_open=true; stderr_open=true; exit=None;
                        group_gone=false; reaped=false }
                    in
                    match write_close with
                    | Some message ->
                        let cleanup_result = cleanup ~term_grace_seconds ~kill_grace_seconds child in
                        (match cleanup_result with
                         | Ok () -> failure Supervision_failed message child.stdout_buffer child.stderr_buffer
                         | Error cleanup -> failure Cleanup_failed cleanup child.stdout_buffer child.stderr_buffer)
                    | None ->
                        match O.operations.monotonic_seconds () with
                        | Error message ->
                            ignore (cleanup ~term_grace_seconds ~kill_grace_seconds child);
                            failure Supervision_failed message child.stdout_buffer child.stderr_buffer
                        | Ok start ->
                            match supervise ~deadline:(start +. wall_seconds) ~output_bytes child with
                            | Ok () ->
                                (match reap child with
                                 | Ok () ->
                                     Ok { status=Option.get child.exit;
                                          stdout=bytes_of_buffer child.stdout_buffer;
                                          stderr=bytes_of_buffer child.stderr_buffer }
                                 | Error message ->
                                     failure Cleanup_failed message child.stdout_buffer child.stderr_buffer)
                            | Error reason ->
                                let original_kind, original_message = match reason with
                                  | `Timeout -> Timed_out, "wall-clock limit exceeded"
                                  | `Limit -> Output_limit, "combined output limit exceeded"
                                  | `Supervision message -> Supervision_failed, message
                                in
                                match cleanup ~term_grace_seconds ~kill_grace_seconds child with
                                | Ok () -> failure original_kind original_message
                                    child.stdout_buffer child.stderr_buffer
                                | Error message -> failure Cleanup_failed
                                    (original_message ^ "; cleanup failed: " ^ message)
                                    child.stdout_buffer child.stderr_buffer

  let run_contained = run
end

let default_stats =
  { Unix.st_dev=0; st_ino=0; st_kind=Unix.S_REG; st_perm=0o700; st_nlink=1;
    st_uid=0; st_gid=0; st_rdev=0; st_size=0; st_atime=0.; st_mtime=0.; st_ctime=0. }

(* Immutable uninstalled fake operations for deterministic core tests. *)
let testing_operations ?(spawn=(fun _ -> Ok 1)) () =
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
    wait_nohang_no_reap=(fun _ -> Ok Wait_running);
    group_other_count=(fun _ _ -> Ok 0);
    signal_group=(fun _ _ -> Ok ());
    reap=(fun pid -> Ok (pid, Unix.WEXITED 0)) }
[@@warning "-32"]
