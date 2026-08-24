(** THE shared pluc subprocess + cost-parsing harness (DEBT-SURF2, one copy).

    The implementations below were lifted verbatim from the last private
    copies ([Basic_pluc_measurement] for the timeout-wrapper spawn, the
    terminal waitpid handling, the channel-based capped reads, and the cost
    grammar; [Flagship_process] for the WNOHANG poll machinery, the timeout
    normalizer, and the fd-based bounded reads; Karda's [Flagship_envelope]
    for the error-collecting temp-file pairs) so routing the callers through
    this module is behavior-preserving by construction. See the .mli for the
    policy surface. *)

type cost = { cpu : int; mem : int }

(* ------------------------------------------------------------------ *)
(* Cost lines — one implementation (the AdaBasic-pinned strict grammar). *)

let parse_cost_line line : cost option =
  let line_length = String.length line in
  let index = ref 0 in
  let fail () = raise Exit in
  let is_horizontal_space = function
    | ' ' | '\t' | '\r' -> true
    | _ -> false
  in
  let skip_horizontal_space () =
    while
      !index < line_length && is_horizontal_space line.[!index]
    do
      incr index
    done
  in
  let expect_char expected =
    skip_horizontal_space ();
    if !index >= line_length || line.[!index] <> expected then fail ();
    incr index
  in
  let expect_literal expected =
    skip_horizontal_space ();
    let expected_length = String.length expected in
    if
      !index + expected_length > line_length
      || String.sub line !index expected_length <> expected
    then fail ();
    index := !index + expected_length
  in
  let positive_decimal () =
    skip_horizontal_space ();
    let value = ref 0 in
    let saw_digit = ref false in
    let overflow = ref false in
    while
      !index < line_length
      && line.[!index] >= '0'
      && line.[!index] <= '9'
    do
      saw_digit := true;
      let digit = Char.code line.[!index] - Char.code '0' in
      if !value > (max_int - digit) / 10 then overflow := true
      else if not !overflow then value := (!value * 10) + digit;
      incr index
    done;
    if not !saw_digit || !overflow || !value <= 0 then fail ();
    !value
  in
  try
    expect_char '(';
    expect_char '{';
    expect_literal "cpu";
    expect_char ':';
    let cpu = positive_decimal () in
    expect_char '|';
    expect_literal "mem";
    expect_char ':';
    let mem = positive_decimal () in
    expect_char '}';
    expect_char ')';
    skip_horizontal_space ();
    if !index <> line_length then fail ();
    Some { cpu; mem }
  with Exit -> None

let cost_line_of_output output =
  (* Canonical scan order: the LAST parseable line wins. pluc emits exactly
     one cost line, so this is observationally identical to the former
     per-FE forward (PasCard) and reverse (AdaBasic) scans. *)
  let rec find = function
    | [] -> None
    | line :: rest ->
        (match parse_cost_line line with
         | Some cost -> Some cost
         | None -> find rest)
  in
  find (List.rev (String.split_on_char '\n' output))

(* ------------------------------------------------------------------ *)
(* Timeout policy — adv0821 clamp-wave semantics (0.01s floor, 3600s
   ceiling; configured budgets in between respected as given). *)

let min_timeout_seconds = 0.01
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

(* ------------------------------------------------------------------ *)
(* Outer-timeout argv spelling (as policy data). *)

type timeout_policy = { wall : string; kill : string; inner : string }

let default_timeout_policy = { wall = "20s"; kill = "2s"; inner = "15" }

let timeout_wrapper_argv ?(policy = default_timeout_policy) ?(command = "pluc") arguments =
  [ "timeout"; "-k"; policy.kill; policy.wall; command; "--timeout"; policy.inner ]
  @ arguments

let create_timeout_process ~argv stdin_fd stdout_fd stderr_fd =
  try Unix.create_process "timeout" argv stdin_fd stdout_fd stderr_fd with
  | Unix.Unix_error ((Unix.ENOENT | Unix.ENOTDIR), _, _) ->
      Unix.create_process "gtimeout" argv stdin_fd stdout_fd stderr_fd

(* ------------------------------------------------------------------ *)
(* Waitpid machinery — EINTR-safe throughout. *)

let rec waitpid_nointr pid =
  try Unix.waitpid [] pid with
  | Unix.Unix_error (Unix.EINTR, _, _) -> waitpid_nointr pid

let rec waitpid_terminal_nointr pid =
  let waited_pid, status = waitpid_nointr pid in
  match status with
  | Unix.WSTOPPED _ ->
      (* A stopped child is not reaped.  SIGKILL also handles a child stopped
         by SIGSTOP; unlike SIGTERM it does not need the child to run again
         before it can reach a reapable disposition. *)
      Unix.kill pid Sys.sigkill;
      let terminal_pid, terminal_status = waitpid_nointr pid in
      (match terminal_status with
       | Unix.WSTOPPED _ -> waitpid_terminal_nointr pid
       | _ -> (terminal_pid, terminal_status))
  | _ -> (waited_pid, status)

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

let terminate_and_reap ~grace pid =
  send_signal pid Sys.sigterm;
  let grace_deadline = Unix.gettimeofday () +. grace in
  let rec grace_loop () =
    match wait_once pid with
    | Reaped status -> Some status
    | Wait_failed _ ->
        send_signal pid Sys.sigkill;
        wait_blocking pid
    | Still_running when Unix.gettimeofday () >= grace_deadline ->
        send_signal pid Sys.sigkill;
        wait_blocking pid
    | Still_running ->
        sleep_retry 0.01;
        grace_loop ()
  in
  grace_loop ()

(* ------------------------------------------------------------------ *)
(* Poll loop — the shared deadline-driven WNOHANG loop. *)

type poll_outcome =
  | Poll_reaped of Unix.process_status
  | Poll_timed_out of Unix.process_status option
  | Poll_output_limit of string
  | Poll_wait_failed of string

let poll ~grace ~policer ~pid ~deadline =
  let rec loop () =
    match policer () with
    | Some reason ->
        ignore (terminate_and_reap ~grace pid);
        Poll_output_limit reason
    | None -> (
        match wait_once pid with
        | Reaped status -> (
            match policer () with
            | Some reason ->
                ignore (terminate_and_reap ~grace pid);
                Poll_output_limit reason
            | None -> Poll_reaped status)
        | Wait_failed reason ->
            ignore (terminate_and_reap ~grace pid);
            Poll_wait_failed reason
        | Still_running when Unix.gettimeofday () >= deadline ->
            Poll_timed_out (terminate_and_reap ~grace pid)
        | Still_running ->
            sleep_retry 0.01;
            loop ())
  in
  loop ()

(* ------------------------------------------------------------------ *)
(* Process spawn. *)

let create_process ~command ~argv ?(stdin = Unix.stdin) ~stdout ~stderr () =
  Unix.create_process command argv stdin stdout stderr

(* ------------------------------------------------------------------ *)
(* Output policing (PasCard's live cap semantics). *)

let file_size_over ~cap path =
  try
    let size = (Unix.stat path).Unix.st_size in
    if size > cap then Some "output limit exceeded" else None
  with exn -> Some ("output file unavailable: " ^ exception_message exn)

(* ------------------------------------------------------------------ *)
(* Temp files + bounded IO. *)

let max_input_bytes = 2 * 1024 * 1024
let max_output_bytes = 4 * 1024 * 1024

let remove_file path =
  try Unix.unlink path with
  | Unix.Unix_error (Unix.ENOENT, _, _) -> ()

let write_string path contents =
  let oc = open_out_bin path in
  Fun.protect
    ~finally:(fun () -> close_out oc)
    (fun () -> output_string oc contents)

let read_bytes_capped ~operation ~cap path : (bytes, string) result =
  let ic = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in ic)
    (fun () ->
      let length = in_channel_length ic in
      if length > cap then
        Error (Printf.sprintf "%s exceeds %d-byte cap" operation cap)
      else
        let contents = Bytes.create length in
        really_input ic contents 0 length;
        Ok contents)

let read_string_capped ~operation ~cap path : (string, string) result =
  let ic = open_in path in
  Fun.protect
    ~finally:(fun () -> close_in ic)
    (fun () ->
      let length = in_channel_length ic in
      if length > cap then
        Error (Printf.sprintf "%s exceeds %d-byte cap" operation cap)
      else Ok (really_input_string ic length))

let close_fd fd =
  try Unix.close fd with Unix.Unix_error _ -> ()

let read_bounded ~stream ~cap path =
  match
    try Ok (Unix.openfile path [ Unix.O_RDONLY ] 0)
    with exn -> Error (stream ^ " output read failed: " ^ exception_message exn)
  with
  | Error reason -> Error reason
  | Ok fd ->
      let buffer = Bytes.create (cap + 1) in
      let close () = close_fd fd in
      Fun.protect ~finally:close (fun () ->
          let rec read offset =
            if offset = Bytes.length buffer then Error (stream ^ " output limit exceeded")
            else
              try
                match Unix.read fd buffer offset (Bytes.length buffer - offset) with
                | 0 ->
                    if offset > cap then
                      Error (stream ^ " output limit exceeded")
                    else Ok (Bytes.sub buffer 0 offset)
                | count -> read (offset + count)
              with Unix.Unix_error (Unix.EINTR, _, _) -> read offset
          in
          read 0)

(* Result-typed IO with the exception-catching semantics Karda's envelope
   used for its temp-file pairs. *)
let exception_message_plain exception_value =
  match exception_value with
  | Sys_error message -> message
  | _ -> Printexc.to_string exception_value

let try_write_text path text =
  try
    let channel = open_out_bin path in
    try
      output_string channel text;
      close_out channel;
      Ok ()
    with exception_value ->
      close_out_noerr channel;
      Error (exception_message_plain exception_value)
  with exception_value -> Error (exception_message_plain exception_value)

let try_read_bytes path =
  try
    let channel = open_in_bin path in
    try
      let length = in_channel_length channel in
      let bytes = Bytes.create length in
      really_input channel bytes 0 length;
      close_in channel;
      Ok bytes
    with exception_value ->
      close_in_noerr channel;
      Error (exception_message_plain exception_value)
  with exception_value -> Error (exception_message_plain exception_value)

let remove_temp_file path =
  try
    Sys.remove path;
    Ok ()
  with Sys_error _message when not (Sys.file_exists path) -> Ok ()
     | Sys_error message -> Error message

let with_temp_files ~prefix f =
  let input = ref None in
  let output = ref None in
  let allocation_result =
    try
      input := Some (Filename.temp_file prefix ".input");
      output := Some (Filename.temp_file prefix ".output");
      Ok ()
    with exception_value -> Error (exception_message_plain exception_value)
  in
  let result =
    match allocation_result, !input, !output with
    | Ok (), Some input_path, Some output_path ->
        (try f input_path output_path with exception_value ->
           Error (exception_message_plain exception_value))
    | Error message, _, _ -> Error ("temporary allocation failed: " ^ message)
    | _ -> Error "temporary allocation failed"
  in
  let cleanup_result path =
    match path with
    | None -> Ok ()
    | Some path -> remove_temp_file path
  in
  let input_cleanup = cleanup_result !input in
  let output_cleanup = cleanup_result !output in
  match input_cleanup, output_cleanup with
  | Ok (), Ok () -> result
  | Error input_error, Ok () -> Error ("temporary input cleanup failed: " ^ input_error)
  | Ok (), Error output_error ->
      Error ("temporary output cleanup failed: " ^ output_error)
  | Error input_error, Error output_error ->
      Error (Printf.sprintf "temporary cleanup failed (input: %s; output: %s)"
               input_error output_error)

(* ------------------------------------------------------------------ *)
(* pluc argv construction (flag spellings; prepend the pluc command). *)

let argv_echo_flat ~input = [ "--echo"; "--output-format"; "flat"; input ]

let argv_costs_stdout ~arg ~input = [ "--costs-stdout"; "--arg"; arg; input ]

let argv_parse_only_flat ~input = [ "--input-format"; "flat"; "--parse-only"; input ]

(* ------------------------------------------------------------------ *)
(* Size metrics — the text/compact/flat/double-CBOR core. *)

type size = Available of int | Unavailable of string

let optional_text_size ~missing = function
  | Some text -> Available (String.length text)
  | None -> Unavailable missing

let double_cbor_byte_size flat =
  let wrapped_hex = Cabol_common.Cip57.double_cbor_wrap_hex flat in
  if String.length wrapped_hex mod 2 = 0 then
    Ok (String.length wrapped_hex / 2)
  else Error "double-CBOR wrapper returned odd-length hex"

let flat_and_double_cbor (flat : (bytes, string) result) : size * size =
  match flat with
  | Error reason -> (Unavailable reason, Unavailable reason)
  | Ok flat ->
      let double_cbor =
        match double_cbor_byte_size flat with
        | Ok bytes -> Available bytes
        | Error reason -> Unavailable reason
      in
      (Available (Bytes.length flat), double_cbor)

let replace_all ~needle ~replacement text =
  let needle_length = String.length needle in
  let text_length = String.length text in
  if needle_length = 0 then text
  else
    let buffer = Buffer.create text_length in
    let rec scan index =
      if index >= text_length then ()
      else if index + needle_length <= text_length
              && String.sub text index needle_length = needle then (
        Buffer.add_string buffer replacement;
        scan (index + needle_length))
      else (
        Buffer.add_char buffer text.[index];
        scan (index + 1))
    in
    scan 0;
    Buffer.contents buffer

(* ------------------------------------------------------------------ *)
(* Contained argv runner.  Its functional core is injected by dune and the
   operation record below is the only installed production instantiation. *)

module Contained_operations = struct
  let message = function
    | Cabol_common.Secure_os.Invalid_input { operation; detail }
    | Cabol_common.Secure_os.Unexpected_error { operation; detail } ->
        operation ^ ": " ^ detail
    | Cabol_common.Secure_os.System_error { operation; path; cause } ->
        Printf.sprintf "%s(%s): %s" operation path (Unix.error_message cause)

  let monotonic_seconds () =
    Result.map_error message (Cabol_common.Secure_os.monotonic_seconds ())

  let realpath path =
    try Ok (Unix.realpath path) with Unix.Unix_error (error, _, _) -> Error error

  let stat path =
    try Ok (Unix.stat path) with Unix.Unix_error (error, _, _) -> Error error

  let executable path =
    try Unix.access path [Unix.X_OK]; Ok true with
    | Unix.Unix_error (error, _, _) -> Error error

  let pipe () =
    try Ok (Unix.pipe ()) with exn -> Error (exception_message exn)

  let set_close_on_exec descriptor =
    try Unix.set_close_on_exec descriptor; Ok ()
    with exn -> Error (exception_message exn)

  let set_nonblock descriptor =
    try Unix.set_nonblock descriptor; Ok ()
    with exn -> Error (exception_message exn)

  let close descriptor =
    try Unix.close descriptor; Ok () with exn -> Error (exception_message exn)

  let spawn (request : Pluc_process_contained_core.spawn_request) =
    let secure_request : Cabol_common.Secure_os.spawn_request =
      { program=request.resolved_program; cwd=request.cwd;
        argv=request.argv; environment=request.environment;
        close_descriptors=request.close_descriptors;
        stdout_descriptor=request.stdout_descriptor;
        stderr_descriptor=request.stderr_descriptor;
        dev_null_stdin=(request.stdin_policy = Pluc_process_contained_core.Dev_null_stdin) }
    in
    match Cabol_common.Secure_os.spawn_session secure_request with
    | Ok pid -> Ok pid
    | Error (Cabol_common.Secure_os.System_error { cause=Unix.ENOENT; _ }) -> Error `Missing
    | Error (Cabol_common.Secure_os.System_error { cause=(Unix.EACCES | Unix.EPERM); _ }) ->
        Error `Permission
    | Error (Cabol_common.Secure_os.System_error { cause=Unix.ENOEXEC; _ }) -> Error `Format
    | Error error -> Error (`Other (message error))

  let select descriptors timeout =
    try let ready, _, _ = Unix.select descriptors [] [] timeout in Ok ready with
    | Unix.Unix_error (Unix.EINTR, _, _) -> Ok []
    | exn -> Error (exception_message exn)

  let read descriptor buffer offset length =
    try Ok (Unix.read descriptor buffer offset length) with
    | Unix.Unix_error ((Unix.EAGAIN | Unix.EWOULDBLOCK), _, _) -> Error `Again
    | Unix.Unix_error (Unix.EINTR, _, _) -> Error `Again
    | exn -> Error (`Error (exception_message exn))

  let wait_nohang_no_reap pid =
    match Cabol_common.Secure_os.wait_nohang_no_reap pid with
    | Ok Cabol_common.Secure_os.Running -> Ok Pluc_process_contained_core.Wait_running
    | Ok (Cabol_common.Secure_os.Exited code) ->
        Ok (Pluc_process_contained_core.Wait_exited code)
    | Ok (Cabol_common.Secure_os.Signaled signal) ->
        Ok (Pluc_process_contained_core.Wait_signaled signal)
    | Error error -> Error (message error)

  let group_other_count group excluded =
    Result.map_error message
      (Cabol_common.Secure_os.group_other_count group excluded)

  let signal_group group signal =
    try Unix.kill (-group) signal; Ok () with
    | Unix.Unix_error (Unix.ESRCH, _, _) -> Ok ()
    | Unix.Unix_error (Unix.EPERM, _, _) as exn ->
        (* Darwin can return EPERM instead of ESRCH for a process group whose
           leader is becoming a zombie and which has no other member.  Give
           that observation a short bound in which to become stable, then
           accept EPERM only after both facts are proved.  A live or populated
           group still reports the signal failure to the cleanup core. *)
        let rec prove_gone remaining =
          match Cabol_common.Secure_os.wait_nohang_no_reap group,
                Cabol_common.Secure_os.group_other_count group group with
          | Ok (Cabol_common.Secure_os.Exited _
               | Cabol_common.Secure_os.Signaled _), Ok 0 -> true
          | _ when remaining > 0 ->
              (try ignore (Unix.select [] [] [] 0.001) with
               | Unix.Unix_error (Unix.EINTR, _, _) -> ());
              prove_gone (remaining - 1)
          | _ -> false
        in
        if prove_gone 10 then Ok () else Error (exception_message exn)
    | exn -> Error (exception_message exn)

  let reap pid =
    let rec wait () =
      try Ok (Unix.waitpid [] pid) with
      | Unix.Unix_error (Unix.EINTR, _, _) -> wait ()
      | exn -> Error (exception_message exn)
    in
    wait ()

  let operations : Pluc_process_contained_core.operations =
    { monotonic_seconds; realpath; stat; executable; pipe; set_close_on_exec;
      set_nonblock; close; spawn; select; read; wait_nohang_no_reap;
      group_other_count; signal_group; reap }
end

module Contained = Pluc_process_contained_core.Make (Contained_operations)
include Contained

let data_constant context =
  (* [Uplc_pp.pp_constant] is the canonical CABOL rendering.  pluc 0.2.0
     spells the five Data constructors with initial capitals, so normalize
     only those Data grammar tokens at the subprocess boundary. *)
  let rendered =
    Format.asprintf "%a" Cabol_uplc.Uplc_pp.pp_constant
      (Cabol_uplc.Uplc_ast.Data context)
  in
  List.fold_left
    (fun text (lower, upper) ->
      replace_all ~needle:lower ~replacement:upper text)
    rendered
    [ ("(constr ", "(Constr ");
      ("(map [", "(Map [");
      ("(list [", "(List [");
      ("(i ", "(I ");
      ("(b #", "(B #") ]
