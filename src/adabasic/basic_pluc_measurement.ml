(** THE AdaBasic pluc subprocess + cost-parsing harness adapter.

    2026-08-22 adversarial review item 5/S5, second wave (DEBT-SURF2): the
    2026-08-22 first wave already de-duplicated the two AdaBasic-internal
    forks into this module; this wave moves the machinery itself into the
    shared backend harness [Cabol_backend.Pluc_process] (one copy for
    AdaBasic, PasCard, and both flagship envelopes). This module keeps the
    AdaBasic-facing types and error taxonomy — [Basic_signer_envelope] and
    the FC01/FC03/FC05 measurement routes pattern-match on them — and
    delegates: the timeout-wrapper argv spelling and spawn, the
    EINTR-safe/terminal waitpid handling, the byte-capped reads, the
    [({cpu: N | mem: N})] cost-line parser and output scan, and the pluc
    Data-constant spelling all live in the backend now. *)

module Pluc = Cabol_backend.Pluc_process

type measured_cost = { cpu : int; memory : int }

type execution_cost =
  | Measured of measured_cost
  | Cost_unavailable of string

type process_status =
  | WEXITED of int
  | WINTERRUPTED of int
  | WSTOPPED of int

type process_capture = {
  status : process_status;
  stdout : bytes;
  stderr : string;
}

let max_input_bytes = Pluc.max_input_bytes
let max_output_bytes = Pluc.max_output_bytes

(* Outer wall-clock: 20s with a 2s kill grace; inner pluc budget 15s. The
   unified spelling — the two pre-dedup forks disagreed on whether the kill
   grace was present — now lives in
   [Pluc_process.default_timeout_policy] / [Pluc.timeout_wrapper_argv]. *)

let process_failure ~operation capture =
  match capture.status with
  | WEXITED 127 ->
      operation ^ ": WEXITED(127): pluc is missing or is not executable"
  | WEXITED 124 -> operation ^ ": WEXITED(124): outer timeout expired"
  | WEXITED code ->
      Printf.sprintf "%s: WEXITED(%d): pluc failed" operation code
  | WINTERRUPTED signal ->
      Printf.sprintf "%s: WINTERRUPTED(%d): pluc was interrupted" operation
        signal
  | WSTOPPED signal ->
      Printf.sprintf "%s: WSTOPPED(%d): pluc was stopped" operation signal

let status_is_nonzero = function
  | WEXITED 0 -> false
  | WEXITED _ | WINTERRUPTED _ | WSTOPPED _ -> true

let unix_status = function
  | Unix.WEXITED code -> WEXITED code
  | Unix.WSIGNALED signal -> WINTERRUPTED signal
  | Unix.WSTOPPED signal -> WSTOPPED signal

let close_fd fd = Unix.close fd

let close_fd_ref fd_ref =
  match !fd_ref with
  | None -> ()
  | Some fd ->
      fd_ref := None;
      close_fd fd

let reap_child child_pid =
  match !child_pid with
  | None -> ()
  | Some pid ->
      (try
         ignore (Pluc.waitpid_terminal_nointr pid);
         child_pid := None
       with
       | Unix.Unix_error (Unix.ECHILD, _, _) ->
         (* This PID was created by us; ECHILD here means another wait has
            already consumed its disposition. *)
         child_pid := None)

let run_pluc ~operation ~arguments input_contents :
    (process_capture, string) result =
  let paths = ref [] in
  let child_pid = ref None in
  let register_path suffix =
    let path = Filename.temp_file "adabasic_pluc_" suffix in
    paths := path :: !paths;
    path
  in
  let rec cleanup_paths = function
    | [] -> ()
    | path :: rest ->
        (* Attempt every unlink while allowing any non-ENOENT failure to
           escape from the finalizer. *)
        Fun.protect ~finally:(fun () -> cleanup_paths rest)
          (fun () -> Pluc.remove_file path)
  in
  try
    Fun.protect
      ~finally:(fun () -> cleanup_paths !paths)
      (fun () ->
        if String.length input_contents > max_input_bytes then
          Error
            (Printf.sprintf "%s: input exceeds %d-byte cap; pluc not invoked"
               operation max_input_bytes)
        else
          let input_path = register_path ".uplc" in
          let stdout_path = register_path ".stdout" in
          let stderr_path = register_path ".stderr" in
          Pluc.write_string input_path input_contents;
          let stdin_fd = ref None in
          let stdout_fd = ref None in
          let stderr_fd = ref None in
          let close_open_fds () =
            (* The nested finalizers attempt every close and surface cleanup
               failure rather than silently discarding it. *)
            Fun.protect
              ~finally:(fun () ->
                Fun.protect
                  ~finally:(fun () -> close_fd_ref stderr_fd)
                  (fun () -> close_fd_ref stdout_fd))
              (fun () -> close_fd_ref stdin_fd)
          in
          Fun.protect
            ~finally:(fun () ->
              Fun.protect
                ~finally:(fun () -> reap_child child_pid)
                close_open_fds)
            (fun () ->
              let input = Unix.openfile input_path [ Unix.O_RDONLY ] 0o600 in
              stdin_fd := Some input;
              let output =
                Unix.openfile stdout_path
                  [ Unix.O_WRONLY; Unix.O_CREAT; Unix.O_TRUNC ] 0o600
              in
              stdout_fd := Some output;
              let errors =
                Unix.openfile stderr_path
                  [ Unix.O_WRONLY; Unix.O_CREAT; Unix.O_TRUNC ] 0o600
              in
              stderr_fd := Some errors;
              let argv =
                Array.of_list
                  (Pluc.timeout_wrapper_argv (arguments @ [ input_path ]))
              in
              let pid = Pluc.create_timeout_process ~argv input output errors in
              child_pid := Some pid;
              close_open_fds ();
              let _, status = Pluc.waitpid_terminal_nointr pid in
              child_pid := None;
              let status = unix_status status in
              match
                Pluc.read_bytes_capped ~operation:(operation ^ " stdout")
                  ~cap:max_output_bytes stdout_path
              with
              | Error reason -> Error reason
              | Ok stdout ->
                  (match
                     Pluc.read_string_capped ~operation:(operation ^ " stderr")
                       ~cap:max_output_bytes stderr_path
                   with
                   | Error reason -> Error reason
                   | Ok stderr -> Ok { status; stdout; stderr })))
  with
  | Unix.Unix_error (error, function_name, argument) ->
      Error
        (Printf.sprintf "%s: direct process %s(%s) failed: %s" operation
           function_name argument (Unix.error_message error))
  | Sys_error message -> Error (operation ^ ": file operation failed: " ^ message)
  | End_of_file ->
      Error (operation ^ ": output ended before its bounded read completed")
  | exn -> Error (operation ^ ": direct process failed: " ^ Printexc.to_string exn)

let parse_cost_line line : measured_cost option =
  Option.map
    (fun (cost : Pluc.cost) -> { cpu = cost.cpu; memory = cost.mem })
    (Pluc.parse_cost_line line)

let cost_line output =
  Option.map
    (fun (cost : Pluc.cost) -> { cpu = cost.cpu; memory = cost.mem })
    (Pluc.cost_line_of_output output)

let data_constant context = Pluc.data_constant context

let flat_encode uplc_text : (bytes, string) result =
  match
    run_pluc ~operation:"flat encoding"
      ~arguments:[ "--echo"; "--output-format"; "flat" ] uplc_text
  with
  | Error reason -> Error reason
  | Ok capture when status_is_nonzero capture.status ->
      Error (process_failure ~operation:"flat encoding" capture)
  | Ok capture when Bytes.length capture.stdout = 0 ->
      Error "flat encoding: pluc produced empty output"
  | Ok capture -> Ok capture.stdout

let measure_cost uplc_text context : execution_cost =
  let argument = data_constant context in
  let arguments = [ "--costs-stdout"; "--arg"; argument ] in
  match run_pluc ~operation:"cost measurement" ~arguments uplc_text with
  | Error reason -> Cost_unavailable reason
  | Ok capture when status_is_nonzero capture.status ->
      Cost_unavailable (process_failure ~operation:"cost measurement" capture)
  | Ok capture ->
      let output = Bytes.to_string capture.stdout in
      (match cost_line output with
       | Some measured -> Measured measured
       | None ->
           if String.trim output = "" then
             Cost_unavailable "cost measurement: pluc emitted no cost output"
           else
             Cost_unavailable
               "cost measurement: pluc emitted malformed or non-positive costs")

(* Legacy entry names kept for the FC01/FC03/FC05 measurement routes. *)
let flat_measure = flat_encode

let cost_measure = measure_cost
