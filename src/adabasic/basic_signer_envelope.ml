(** Deterministic A4c/A4d artifact and teaching-cost envelopes.

    The compiler path remains ordinary located source → checked Core →
    [Basic_signer_residual.compile_source] → shared backend.  This module is
    deliberately only an effect boundary around the already compiled
    artifact: no signer membership, threshold, or ScriptContext value is
    computed here. *)

module Signer_residual = Basic_signer_residual
module Backend_artifacts = Cabol_backend.Backend_artifacts
module Compile = Cabol_backend.Compile
module Eval_reference = Cabol_backend.Eval_reference
module Uplc_ast = Cabol_uplc.Uplc_ast
module Uplc_pp = Cabol_uplc.Uplc_pp

type flagship =
  | A4c_signer_present
  | A4d_fc03

let flagship_label = function
  | A4c_signer_present -> "AdaBasic A4c SIGNER_PRESENT"
  | A4d_fc03 -> "AdaBasic A4d FC03 pairwise 2-of-3"

type availability =
  | Available of int
  | Unavailable of string

type runtime_verdict =
  | Unit_success
  | Real_failure of string
  | Unsupported of string

type measured_cost = {
  cpu : int;
  memory : int;
}

type execution_cost =
  | Measured of measured_cost
  | Cost_unavailable of string

type measurement_error =
  | Missing_backend_artifacts
  | Unexpected_residual_mode of Backend_artifacts.residual_mode option

type error =
  | Compilation_error of Signer_residual.error
  | Measurement_error of measurement_error

let measurement_error_to_string = function
  | Missing_backend_artifacts ->
      "measurement: compiled result has no backend artifacts"
  | Unexpected_residual_mode mode ->
      Printf.sprintf "measurement: expected Fixture_residual, got %s"
        (match mode with
         | None -> "no residual mode"
         | Some mode -> Backend_artifacts.string_of_residual_mode mode)

let error_to_string = function
  | Compilation_error error -> Syntax.error_to_string error
  | Measurement_error error -> measurement_error_to_string error

type honesty = {
  actual_script_context_data_supplied : bool;
  fixture_signer_values_embedded : bool;
  live_context_signer_decode : bool;
  general_n_of_m : bool;
  deployment_cost_model_pin : bool;
  deployment_cost_model_label : string;
  residual_context_limitation : string;
  limitations : string list;
}

type t = {
  flagship : flagship;
  flagship_label : string;
  residual_mode : Backend_artifacts.residual_mode;
  build_fingerprint : string;
  uplc_pretty_text_bytes : int;
  uplc_compact_text_bytes : availability;
  flat_uplc_bytes : availability;
  double_cbor_bytes : availability;
  source_map_json_bytes : availability;
  runtime_verdict : runtime_verdict;
  execution_cost : execution_cost;
  honesty : honesty;
}

type process_status =
  | WEXITED of int
  | WINTERRUPTED of int
  | WSTOPPED of int

type process_capture = {
  status : process_status;
  stdout : bytes;
  stderr : string;
}

let max_input_bytes = 2 * 1024 * 1024
let max_output_bytes = 4 * 1024 * 1024

let read_bytes_bounded ~operation path : (bytes, string) result =
  let ic = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in ic)
    (fun () ->
      let length = in_channel_length ic in
      if length > max_output_bytes then
        Error
          (Printf.sprintf "%s: stdout exceeds %d-byte cap" operation
             max_output_bytes)
      else
        let contents = Bytes.create length in
        really_input ic contents 0 length;
        Ok contents)

let read_string_bounded ~operation path : (string, string) result =
  let ic = open_in path in
  Fun.protect
    ~finally:(fun () -> close_in ic)
    (fun () ->
      let length = in_channel_length ic in
      if length > max_output_bytes then
        Error
          (Printf.sprintf "%s: stderr exceeds %d-byte cap" operation
             max_output_bytes)
      else Ok (really_input_string ic length))

let write_string path contents =
  let oc = open_out_bin path in
  Fun.protect
    ~finally:(fun () -> close_out oc)
    (fun () -> output_string oc contents)

let remove_file path =
  try Unix.unlink path with
  | Unix.Unix_error (Unix.ENOENT, _, _) -> ()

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

let unix_status = function
  | Unix.WEXITED code -> WEXITED code
  | Unix.WSIGNALED signal -> WINTERRUPTED signal
  | Unix.WSTOPPED signal -> WSTOPPED signal

let close_fd fd =
  Unix.close fd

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
         ignore (waitpid_terminal_nointr pid);
         child_pid := None
       with Unix.Unix_error (Unix.ECHILD, _, _) ->
         (* This PID was created by us; ECHILD here means another wait has
            already consumed its disposition. *)
         child_pid := None)

let create_process_with_timeout argv stdin_fd stdout_fd stderr_fd =
  try Unix.create_process "timeout" argv stdin_fd stdout_fd stderr_fd
  with Unix.Unix_error ((Unix.ENOENT | Unix.ENOTDIR), _, _) ->
    Unix.create_process "gtimeout" argv stdin_fd stdout_fd stderr_fd

let status_is_nonzero = function
  | WEXITED 0 -> false
  | WEXITED _ | WINTERRUPTED _ | WSTOPPED _ -> true

let run_pluc ~operation ~arguments input_contents :
    (process_capture, string) result =
  let paths = ref [] in
  let child_pid = ref None in
  let register_path suffix =
    let path = Filename.temp_file "adabasic_a4e_" suffix in
    paths := path :: !paths;
    path
  in
  let rec cleanup_paths = function
    | [] -> ()
    | path :: rest ->
        (* Attempt every unlink while allowing any non-ENOENT failure to
           escape from the finalizer. *)
        Fun.protect ~finally:(fun () -> cleanup_paths rest)
          (fun () -> remove_file path)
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
          write_string input_path input_contents;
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
                  ("timeout" :: "20s" :: "pluc" :: "--timeout" :: "15"
                   :: arguments @ [ input_path ])
              in
              let pid = create_process_with_timeout argv input output errors in
              child_pid := Some pid;
              close_open_fds ();
              let _, status = waitpid_terminal_nointr pid in
              child_pid := None;
              let status = unix_status status in
              match
                read_bytes_bounded ~operation:(operation ^ " stdout") stdout_path
              with
              | Error reason -> Error reason
              | Ok stdout ->
                  (match
                     read_string_bounded ~operation:(operation ^ " stderr")
                       stderr_path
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

let availability_of_option ~missing = function
  | Some value -> Available value
  | None -> Unavailable missing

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

let parse_cost_line line : measured_cost option =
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
    let memory = positive_decimal () in
    expect_char '}';
    expect_char ')';
    skip_horizontal_space ();
    if !index <> line_length then fail ();
    Some { cpu; memory }
  with Exit -> None

let cost_line output =
  let rec find = function
    | [] -> None
    | line :: rest ->
        (match parse_cost_line line with
         | Some cost -> Some cost
         | None -> find rest)
  in
  find (List.rev (String.split_on_char '\n' output))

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

let pluc_data_constant context =
  (* [Uplc_pp.pp_constant] is the canonical CABOL rendering.  pluc 0.2.0
     spells the five Data constructors with initial capitals, so normalize
     only those Data grammar tokens at the subprocess boundary. *)
  let rendered =
    Format.asprintf "%a" Uplc_pp.pp_constant (Uplc_ast.Data context)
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

let measure_cost uplc_text context : execution_cost =
  let data_constant = pluc_data_constant context in
  let arguments = [ "--costs-stdout"; "--arg"; data_constant ] in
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

let runtime_verdict artifacts context : runtime_verdict =
  match Eval_reference.evaluate_validator_with_data artifacts context with
  | Eval_reference.Success value ->
      (match value with
       | Eval_reference.VConst Uplc_ast.Unit -> Unit_success
       | _ -> Unsupported "reference evaluator returned non-unit success")
  | Eval_reference.Failure message -> Real_failure message
  | Eval_reference.Unsupported message -> Unsupported message

let honesty =
  {
    actual_script_context_data_supplied = true;
    fixture_signer_values_embedded = true;
    live_context_signer_decode = false;
    general_n_of_m = false;
    deployment_cost_model_pin = false;
    deployment_cost_model_label =
      "absent: pluc 0.2.0 teaching measure, not a deployment/cost-model pin";
    residual_context_limitation =
      "the current Fixture_residual ignores ctx; signer values are fixture-injected";
    limitations =
      [ "actual ScriptContext Data argument supplied";
        "fixture signer values embedded";
        "live context signer decode: false";
        "general N-of-M: false";
        "deployment/cost-model pin: absent (pluc 0.2.0 teaching measure)" ];
  }

let measure_compiled flagship ~context
    (compiled : Signer_residual.compiled) : (t, measurement_error) result =
  match compiled.outcome.Compile.artifacts with
  | None -> Error Missing_backend_artifacts
  | Some artifacts ->
      (match artifacts.residual_mode with
       | Some Backend_artifacts.Fixture_residual ->
      let flat_result = flat_encode artifacts.Backend_artifacts.uplc_text in
      let flat_uplc_bytes, double_cbor_bytes =
        match flat_result with
        | Error reason -> (Unavailable reason, Unavailable reason)
        | Ok flat_bytes ->
            let double_cbor_hex =
              Cabol_common.Cip57.double_cbor_wrap_hex flat_bytes
            in
            if String.length double_cbor_hex mod 2 <> 0 then
              ( Available (Bytes.length flat_bytes),
                Unavailable "double-CBOR wrapper produced odd hex length" )
            else
              ( Available (Bytes.length flat_bytes),
                Available (String.length double_cbor_hex / 2) )
      in
      let runtime_verdict = runtime_verdict artifacts context in
      let execution_cost =
        match runtime_verdict with
        | Unit_success -> measure_cost artifacts.uplc_text context
        | Real_failure _ ->
            Cost_unavailable
              "not measured: compiled UPLC returned a real Failure"
        | Unsupported _ ->
            Cost_unavailable
              "not measured: compiled UPLC evaluation was unsupported"
      in
      Ok
        {
          flagship;
          flagship_label = flagship_label flagship;
          residual_mode = Backend_artifacts.Fixture_residual;
          build_fingerprint = artifacts.build_fingerprint;
          uplc_pretty_text_bytes = String.length artifacts.uplc_text;
          uplc_compact_text_bytes =
            availability_of_option ~missing:"backend emitted no compact UPLC text"
              (Option.map String.length artifacts.uplc_compact_text);
          flat_uplc_bytes;
          double_cbor_bytes;
          source_map_json_bytes =
            availability_of_option ~missing:"backend emitted no source-map JSON"
              (Option.map String.length artifacts.source_map_v3);
          runtime_verdict;
          execution_cost;
          honesty;
        }
       | mode -> Error (Unexpected_residual_mode mode))

let measure_source ?validator ~flagship ~filename ~source ~arguments ~context () =
  match Signer_residual.compile_source ?validator ~filename ~source arguments with
  | Error error -> Error (Compilation_error error)
  | Ok compiled ->
      (match measure_compiled flagship ~context compiled with
       | Ok envelope -> Ok envelope
       | Error error -> Error (Measurement_error error))
