module S = Syntax
module T = Typed
module I = Array_ir
module A = Audit_plan
module E = Flagship_envelope
module Arts = Cabol_backend.Backend_artifacts
module Types = Cabol_kernel.Types
module Ast = Cabol_common.Ast

type command = Plan | Audit_normalize

type flagship = F01 | F03 | F05

type configuration =
  | C01 of {
      guard_id : string;
      maximum : Z.t;
      beneficiary : string;
      minimum : Z.t;
      deadline : Z.t;
    }
  | C03 of {
      guard_id : string;
      maximum : Z.t;
      authorized : string list;
      threshold : Z.t;
    }
  | C05 of {
      output_guard_id : string;
      signer_guard_id : string;
      output_maximum : Z.t;
      signer_maximum : Z.t;
      beneficiary : string;
      custodian : string;
      minimum : Z.t;
      deadline : Z.t;
    }

type parsed_configuration =
  | P01 of {
      guard_id : string;
      maximum : Z.t;
      beneficiary : string;
      minimum : Z.t;
      deadline : Z.t;
    }
  | P03 of {
      guard_id : string;
      maximum : Z.t;
    }
  | P05 of {
      output_guard_id : string;
      signer_guard_id : string;
      output_maximum : Z.t;
      signer_maximum : Z.t;
      beneficiary : string;
      custodian : string;
      minimum : Z.t;
      deadline : Z.t;
    }

type size = Available of int | Unavailable of string

type source_site = {
  name : string;
  loc : Ast.loc;
}

type source_map_info = {
  status : E.source_map;
  granularity : string;
  granularity_basis : string;
  mapped_sites : source_site list;
}

type artifact_info = {
  residual_mode : string;
  pretty_bytes : int;
  compact : size;
  map : size;
  flat : size;
  double_cbor : size;
  fingerprint : string;
}

type retained = {
  flagship : flagship;
  file : string;
  configuration : configuration;
  plan : I.plan;
  input : Cabol_backend.Backend_input.t;
  artifact : Arts.t;
}

type t = {
  retained : retained;
  axis_shapes : A.axis_shape list;
  bounds : T.bound list;
  pre_fusion : A.operation_row list;
  post_fusion : source_site list;
  source_map : source_map_info;
  artifact : artifact_info;
  symbolic_counts : (string * int) list;
}

let command_name = function Plan -> "plan" | Audit_normalize -> "audit-normalize"

let fail message = Error message

let cli_error command message =
  Error (Printf.sprintf "karda %s: %s" (command_name command) message)

let string_of_z = Z.to_string

let is_decimal text =
  let length = String.length text in
  if length = 0 then false
  else
    let first = if text.[0] = '+' || text.[0] = '-' then 1 else 0 in
    first < length
    && String.for_all
         (fun character -> character >= '0' && character <= '9')
         (String.sub text first (length - first))

let parse_decimal command option text =
  if not (is_decimal text) then
    cli_error command
      (Printf.sprintf "option %s requires a decimal integer, got %S" option text)
  else
    try Ok (Z.of_string text) with
    | Z.Overflow ->
        cli_error command
          (Printf.sprintf "option %s has an invalid decimal integer %S" option text)

let known_options =
  [ "--flagship"; "--guard-id"; "--maximum"; "--beneficiary"; "--minimum";
    "--deadline"; "--output-guard-id"; "--signer-guard-id";
    "--output-maximum"; "--signer-maximum"; "--custodian" ]

let option_is_known option = List.mem option known_options

let options_for = function
  | F01 -> [ "--guard-id"; "--maximum"; "--beneficiary"; "--minimum"; "--deadline" ]
  | F03 -> [ "--guard-id"; "--maximum" ]
  | F05 ->
      [ "--output-guard-id"; "--signer-guard-id"; "--output-maximum";
        "--signer-maximum"; "--beneficiary"; "--custodian"; "--minimum";
        "--deadline" ]

let flagship_of_string = function
  | "fc01" -> Ok F01
  | "fc03" -> Ok F03
  | "fc05" -> Ok F05
  | value -> Error value

let string_of_flagship = function F01 -> "fc01" | F03 -> "fc03" | F05 -> "fc05"

let parse_flagship command value =
  match flagship_of_string value with
  | Ok value -> Ok value
  | Error _ -> cli_error command
      (Printf.sprintf "unknown flagship %S (expected fc01, fc03, or fc05)" value)

let add_option command option value options =
  if List.mem_assoc option options then
    cli_error command (Printf.sprintf "duplicate option %s" option)
  else Ok ((option, value) :: options)

let rec take_option command option rest options =
  match rest with
  | [] -> cli_error command (Printf.sprintf "option %s requires a value" option)
  | value :: _tail when String.length value >= 2 && String.sub value 0 2 = "--" ->
      cli_error command (Printf.sprintf "option %s requires a value" option)
  | value :: _tail when value = "" ->
      cli_error command (Printf.sprintf "option %s must not be empty" option)
  | value :: tail ->
      (match add_option command option value options with
       | Error _ as error -> error
       | Ok options -> parse_arguments command tail options)

and parse_arguments command args options =
  match args with
  | [] -> Ok options
  | "--flagship" :: rest ->
      (match rest with
       | [] -> cli_error command "option --flagship requires a value"
       | value :: _tail when String.length value >= 2 && String.sub value 0 2 = "--" ->
           cli_error command "option --flagship requires a value"
       | value :: tail ->
           (match add_option command "--flagship" value options with
            | Error _ as error -> error
            | Ok options -> parse_arguments command tail options))
  | option :: rest when String.length option > 0 && option.[0] = '-' ->
      if not (option_is_known option) then
        cli_error command (Printf.sprintf "unknown option %s" option)
      else
        (* Cross-flag options are diagnosed after the explicit flagship is
           known, so the error names both the option and the configuration. *)
        take_option command option rest options
  | file :: rest ->
      if List.mem_assoc "__file__" options then
        cli_error command "multiple FILE arguments are not allowed"
      else parse_arguments command rest (("__file__", file) :: options)

let parse_args command args =
  match parse_arguments command args [] with
  | Error _ as error -> error
  | Ok options ->
      let file = List.assoc_opt "__file__" options in
      (match file with
       | None -> cli_error command "missing FILE"
       | Some "" -> cli_error command "FILE must not be empty"
       | Some file ->
           (match List.assoc_opt "--flagship" options with
            | None -> cli_error command "missing required option --flagship"
            | Some value ->
                (match parse_flagship command value with
                 | Error _ as error -> error
                 | Ok flagship ->
                     let allowed = options_for flagship in
                     let invalid =
                       List.find_opt
                         (fun (option, _) -> option <> "__file__"
                           && option <> "--flagship"
                           && not (List.mem option allowed)) options
                     in
                     match invalid with
                     | Some (option, _) ->
                         cli_error command
                           (Printf.sprintf "option %s is not valid for flagship %s"
                              option (string_of_flagship flagship))
                     | None -> Ok (flagship, file, options))))

let lookup_required command options option =
  match List.assoc_opt option options with
  | Some value -> Ok value
  | None -> cli_error command (Printf.sprintf "missing required option %s" option)

let nonempty_required command option value =
  if String.trim value = "" then
    cli_error command (Printf.sprintf "option %s must not be empty" option)
  else Ok value

let decimal_required command options option =
  match lookup_required command options option with
  | Error _ as error -> error
  | Ok value -> parse_decimal command option value

let string_required command options option =
  match lookup_required command options option with
  | Error _ as error -> error
  | Ok value -> nonempty_required command option value

let ( let* ) result next =
  match result with Error _ as error -> error | Ok value -> next value

let config_of_options command flagship options _source =
  let get_string option = string_required command options option in
  let get_decimal option = decimal_required command options option in
  match flagship with
  | F01 ->
      let* guard_id = get_string "--guard-id" in
      let* maximum = get_decimal "--maximum" in
      let* beneficiary = get_string "--beneficiary" in
      let* minimum = get_decimal "--minimum" in
      let* deadline = get_decimal "--deadline" in
      Ok (P01 { guard_id; maximum; beneficiary; minimum; deadline })
  | F03 ->
      let* guard_id = get_string "--guard-id" in
      let* maximum = get_decimal "--maximum" in
      Ok (P03 { guard_id; maximum })
  | F05 ->
      let* output_guard_id = get_string "--output-guard-id" in
      let* signer_guard_id = get_string "--signer-guard-id" in
      let* output_maximum = get_decimal "--output-maximum" in
      let* signer_maximum = get_decimal "--signer-maximum" in
      let* beneficiary = get_string "--beneficiary" in
      let* custodian = get_string "--custodian" in
      let* minimum = get_decimal "--minimum" in
      let* deadline = get_decimal "--deadline" in
      Ok (P05 { output_guard_id; signer_guard_id; output_maximum;
                signer_maximum; beneficiary; custodian; minimum; deadline })

let read_file path =
  try
    let channel = open_in_bin path in
    Fun.protect
      ~finally:(fun () -> close_in_noerr channel)
      (fun () ->
        let length = in_channel_length channel in
        let bytes = Bytes.create length in
        really_input channel bytes 0 length;
        Ok (Bytes.to_string bytes))
  with Sys_error message -> Error message

let live_error error =
  Printf.sprintf "%s %s: %s" error.T.code (S.string_of_span error.T.span)
    error.T.message

let build command flagship file options source =
  match config_of_options command flagship options source with
  | Error _ as error -> error
  | Ok configuration ->
      let path = file in
      let hash value = Types.Pub_key_hash.of_string value in
      (match configuration with
       | P01 { guard_id; maximum; beneficiary; minimum; deadline } ->
           let specialization =
             { Fc01_live.beneficiary = hash beneficiary; minimum; deadline }
           in
           (match Fc01_live.lower_source ~path ~guard_id ~maximum ~specialization source with
            | Error error -> fail (live_error error)
            | Ok plan ->
                (match Fc01_live.compile plan with
                 | Error error -> fail (live_error error)
                 | Ok compiled ->
                     Ok { flagship = F01; file;
                          configuration = C01 { guard_id; maximum; beneficiary; minimum; deadline };
                          plan = Fc01_live.array_plan plan; input = Fc01_live.input compiled;
                          artifact = Fc01_live.artifact compiled }))
       | P03 { guard_id; maximum } ->
           (match Fc03_live.lower_source ~path ~guard_id ~maximum source with
            | Error error -> fail (live_error error)
            | Ok plan ->
                (match Fc03_live.compile plan with
                 | Error error -> fail (live_error error)
                 | Ok compiled ->
                     let configuration =
                       C03 { guard_id; maximum; authorized = Fc03_live.authorized plan;
                             threshold = Fc03_live.threshold plan }
                     in
                     Ok { flagship = F03; file; configuration; plan = Fc03_live.array_plan plan;
                          input = Fc03_live.input compiled;
                          artifact = Fc03_live.artifact compiled }))
       | P05 { output_guard_id; signer_guard_id; output_maximum; signer_maximum;
              beneficiary; custodian; minimum; deadline } ->
           let specialization =
             { Fc05_live.beneficiary = hash beneficiary; custodian = hash custodian;
               minimum; deadline }
           in
           (match Fc05_live.lower_source ~path ~output_guard_id ~signer_guard_id
                    ~output_maximum ~signer_maximum ~specialization source with
            | Error error -> fail (live_error error)
            | Ok plan ->
                (match Fc05_live.compile plan with
                 | Error error -> fail (live_error error)
                 | Ok compiled ->
                     Ok { flagship = F05; file;
                          configuration = C05 { output_guard_id; signer_guard_id;
                            output_maximum; signer_maximum; beneficiary; custodian;
                            minimum; deadline };
                          plan = Fc05_live.array_plan plan; input = Fc05_live.input compiled;
                          artifact = Fc05_live.artifact compiled })))

let rec strip_leading_dot_slash source =
  if String.length source >= 2 && source.[0] = '.' && source.[1] = '/' then
    strip_leading_dot_slash (String.sub source 2 (String.length source - 2))
  else source

let normalized_source source =
  let source = strip_leading_dot_slash source in
  if String.trim source = "" then None else Some source

let valid_source_loc loc =
  Option.is_some (normalized_source loc.Ast.filename)
  && loc.Ast.line_start > 0
  && loc.Ast.line_end >= loc.Ast.line_start
  && loc.Ast.col_start >= 0
  && loc.Ast.col_end >= 0

let mapped_site ~named_mappings (name, loc) =
  if not (valid_source_loc loc) then false
  else
    match normalized_source loc.Ast.filename with
    | None -> false
    | Some source ->
        List.exists
          (fun mapping ->
            String.equal mapping.Cabol_backend.Source_map_v3.name name
            && (match normalized_source mapping.source with
                | Some mapped_source -> String.equal mapped_source source
                | None -> false)
            && mapping.original_line = loc.Ast.line_start - 1
            && mapping.original_column = loc.Ast.col_start)
          named_mappings

let decode_source_map = function
  | None -> Error "source map was not emitted"
  | Some text ->
      (match Cabol_backend.Source_map_v3.decode
               ~empty_policy:Cabol_backend.Source_map_v3.Require_nonempty text with
       | Ok decoded -> Ok decoded
       | Error error -> Error (Cabol_backend.Source_map_v3.error_to_string error))

let join_source_map_sites ~loc_map ~source_map =
  match decode_source_map source_map with
  | Error error -> Error error
  | Ok decoded ->
      Ok
        (List.filter
           (mapped_site ~named_mappings:decoded.named_mappings)
           loc_map)

let source_map_sites input artifact =
  match input.Cabol_backend.Backend_input.source_map_locs with
  | None -> []
  | Some locs ->
      (match join_source_map_sites ~loc_map:locs.loc_map
               ~source_map:artifact.Arts.source_map_v3 with
       | Ok sites -> List.map (fun (name, loc) -> { name; loc }) sites
       | Error _ -> [])

let source_map_info rows input artifact =
  let map_text = artifact.Arts.source_map_v3 in
  let status =
    match decode_source_map map_text with
    | Error reason -> E.Unavailable reason
    | Ok decoded ->
        let metrics = decoded.Cabol_backend.Source_map_v3.stats in
        E.Present
          { E.byte_size = metrics.byte_count;
            source_count = metrics.source_count;
            name_count = metrics.name_count;
            mapping_segment_count = metrics.segment_count }
  in
  let mapped_sites = source_map_sites input artifact in
  let row_names = List.map (fun row -> row.A.name) rows in
  let direct = List.exists (fun site -> List.mem site.name row_names) mapped_sites in
  let granularity, basis =
    if direct then
      ("named-language", "retained source_map_locs.loc_map sites include Array IR language binding sites")
    else
      ("named-residual-sites", "retained source_map_locs.loc_map sites are backend residual sites")
  in
  { status; granularity; granularity_basis = basis; mapped_sites }

(* Raised from 5.0 on 2026-08-17. Five seconds is ample for pluc on an idle
   machine but not under `make test`, where many pluc processes run in
   parallel; three suites flaked on it while passing in isolation. *)
let serializer_default_timeout_seconds = 20.0

(* Hard ceiling for the environment override, so a typo cannot hang a run. *)
let serializer_max_timeout_seconds = 120.0
let serializer_default_output_limit = 4 * 1024 * 1024

let env_nonempty name =
  match Sys.getenv_opt name with
  | Some value when String.trim value <> "" -> Some value
  | _ -> None

let serializer_path () =
  match env_nonempty "KARDA_TOOLING_SERIALIZER" with
  | Some path -> path
  | None -> "pluc"

let serializer_timeout_seconds () =
  match env_nonempty "KARDA_TOOLING_SERIALIZER_TIMEOUT_MS" with
  | Some value ->
      (try
         let milliseconds = int_of_string value in
         if milliseconds > 0 then
           (* The override may raise as well as lower: a loaded machine could
              previously only ever shorten this, which is the wrong direction
              for the problem it has. Bounded above so a typo cannot hang. *)
           Float.min serializer_max_timeout_seconds
             (float_of_int milliseconds /. 1000.0)
         else serializer_default_timeout_seconds
       with Failure _ -> serializer_default_timeout_seconds)
  | None -> serializer_default_timeout_seconds

let serializer_output_limit () =
  match env_nonempty "KARDA_TOOLING_SERIALIZER_OUTPUT_LIMIT" with
  | Some value ->
      (try
         let limit = int_of_string value in
         if limit > 0 then min serializer_default_output_limit limit
         else serializer_default_output_limit
       with Failure _ -> serializer_default_output_limit)
  | None -> serializer_default_output_limit

let exception_message exception_value =
  match exception_value with
  | Sys_error message -> message
  | Unix.Unix_error (error, function_name, argument) ->
      Printf.sprintf "%s(%s, %s)" (Unix.error_message error) function_name argument
  | _ -> Printexc.to_string exception_value

let rec waitpid_nohang pid =
  try Unix.waitpid [ Unix.WNOHANG ] pid with
  | Unix.Unix_error (Unix.EINTR, _, _) -> waitpid_nohang pid

let rec waitpid_blocking pid =
  try Unix.waitpid [] pid with
  | Unix.Unix_error (Unix.EINTR, _, _) -> waitpid_blocking pid

let wait_for seconds =
  if seconds > 0.0 then
    try ignore (Unix.select [] [] [] seconds) with
    | Unix.Unix_error (Unix.EINTR, _, _) -> ()

let terminate_and_reap pid =
  (try Unix.kill pid Sys.sigterm with Unix.Unix_error _ -> ());
  let deadline = Unix.gettimeofday () +. 0.5 in
  let rec reap () =
    match waitpid_nohang pid with
    | 0, _ when Unix.gettimeofday () < deadline ->
        wait_for 0.01;
        reap ()
    | 0, _ ->
        (try Unix.kill pid Sys.sigkill with Unix.Unix_error _ -> ());
        (try snd (waitpid_blocking pid) with Unix.Unix_error _ -> Unix.WEXITED 0)
    | _, status -> status
    | exception Unix.Unix_error (Unix.ECHILD, _, _) -> Unix.WEXITED 0
    | exception Unix.Unix_error _ -> Unix.WEXITED 0
  in
  reap ()

type serializer_process = {
  process_status : Unix.process_status;
  output : bytes;
  timed_out : bool;
  output_limited : bool;
}

let close_fd fd = try Unix.close fd with Unix.Unix_error _ -> ()

let read_process_output fd buffer limit =
  let chunk = Bytes.create (min 65536 (max 1 limit)) in
  try
    let length = Unix.read fd chunk 0 (Bytes.length chunk) in
    if length = 0 then `Eof
    else if Buffer.length buffer > limit - length then `Limit
    else begin
      Buffer.add_string buffer (Bytes.sub_string chunk 0 length);
      `Read
    end
  with
  | Unix.Unix_error (Unix.EAGAIN, _, _) -> `Would_block
  | Unix.Unix_error (Unix.EINTR, _, _) -> `Would_block

let run_bounded_process ~path ~args ~timeout_seconds ~output_limit =
  let read_fd = ref None in
  let write_fd = ref None in
  let error_fd = ref None in
  let child = ref None in
  let close_ref descriptor =
    match !descriptor with
    | None -> ()
    | Some fd ->
        close_fd fd;
        descriptor := None
  in
  let close_parent_fds () =
    close_ref read_fd;
    close_ref write_fd;
    close_ref error_fd
  in
  try
    let read_end, write_end = Unix.pipe () in
    read_fd := Some read_end;
    write_fd := Some write_end;
    let errors = Unix.openfile Filename.null [ Unix.O_WRONLY ] 0o600 in
    error_fd := Some errors;
    Unix.set_nonblock read_end;
    let argv = Array.of_list (path :: args) in
    let pid = Unix.create_process path argv Unix.stdin write_end errors in
    child := Some pid;
    close_ref write_fd;
    close_ref error_fd;
    let buffer = Buffer.create 1024 in
    let status = ref None in
    let timed_out = ref false in
    let output_limited = ref false in
    let finished = ref false in
    let read_open = ref true in
    let close_read () =
      if !read_open then begin
        close_ref read_fd;
        read_open := false
      end
    in
    let deadline = Unix.gettimeofday () +. timeout_seconds in
    while not !finished do
      (match !status with
       | None ->
           (match waitpid_nohang pid with
            | 0, _ -> ()
            | _, value -> status := Some value)
       | Some _ -> ());
      if !status = None && Unix.gettimeofday () >= deadline then begin
        ignore (terminate_and_reap pid);
        status := Some (Unix.WSIGNALED Sys.sigterm);
        timed_out := true;
        finished := true
      end else if !status <> None then begin
        (* Drain bytes that are already available, but do not wait for a
           descendant that accidentally inherited the pipe. *)
        if not !read_open then finished := true
        else
          let ready, _, _ = Unix.select [ read_end ] [] [] 0.0 in
          if ready = [] then finished := true
          else
            match read_process_output read_end buffer output_limit with
            | `Eof -> close_read (); finished := true
            | `Limit -> output_limited := true; finished := true
            | `Read | `Would_block -> ()
      end else begin
        let remaining = max 0.0 (deadline -. Unix.gettimeofday ()) in
        let wait_seconds = min 0.05 remaining in
        if not !read_open then wait_for wait_seconds
        else begin
          let ready, _, _ = Unix.select [ read_end ] [] [] wait_seconds in
          if ready <> [] then
            match read_process_output read_end buffer output_limit with
            | `Eof -> close_read ()
            | `Limit ->
                ignore (terminate_and_reap pid);
                status := Some (Unix.WSIGNALED Sys.sigterm);
                output_limited := true;
                finished := true
            | `Read | `Would_block -> ()
        end
      end
    done;
    (match !status with
     | Some _ -> ()
     | None -> status := Some (snd (waitpid_blocking pid)));
    close_ref read_fd;
    child := None;
    Ok { process_status = Option.get !status; output = Buffer.to_bytes buffer;
         timed_out = !timed_out; output_limited = !output_limited }
  with
  | Unix.Unix_error ((Unix.ENOENT | Unix.ENOTDIR), _, _) ->
      close_parent_fds ();
      (match !child with Some pid -> ignore (terminate_and_reap pid) | None -> ());
      Error "flat serializer executable was not found"
  | exception_value ->
    close_parent_fds ();
    (match !child with Some pid -> ignore (terminate_and_reap pid) | None -> ());
    Error (exception_message exception_value)

let write_serializer_input path text =
  try
    let channel = open_out_bin path in
    Fun.protect
      ~finally:(fun () -> close_out_noerr channel)
      (fun () -> output_string channel text; Ok ())
  with exception_value -> Error (exception_message exception_value)

let write_flat_input path bytes =
  try
    let channel = open_out_bin path in
    Fun.protect
      ~finally:(fun () -> close_out_noerr channel)
      (fun () -> output_bytes channel bytes; Ok ())
  with exception_value -> Error (exception_message exception_value)

let serializer_status = function
  | Unix.WEXITED code -> Printf.sprintf "exited with status %d" code
  | Unix.WSIGNALED signal -> Printf.sprintf "terminated by signal %d" signal
  | Unix.WSTOPPED signal -> Printf.sprintf "stopped by signal %d" signal

let validate_flat ~path bytes =
  try
    let input_path = Filename.temp_file "karda_tooling_" ".flat" in
    Fun.protect
      ~finally:(fun () -> try Sys.remove input_path with _ -> ())
      (fun () ->
        match write_flat_input input_path bytes with
        | Error _ -> Error "flat validator input could not be written"
        | Ok () ->
            match
              run_bounded_process ~path
                ~args:[ "--input-format"; "flat"; "--parse-only"; input_path ]
                ~timeout_seconds:(serializer_timeout_seconds ())
                ~output_limit:(serializer_output_limit ())
            with
            | Error _ -> Error "flat validator could not be started"
            | Ok observation when observation.timed_out ->
                Error
                  (Printf.sprintf "flat validator timed out after %.3g seconds"
                     (serializer_timeout_seconds ()))
            | Ok observation when observation.output_limited ->
                Error
                  (Printf.sprintf "flat validator output exceeded %d bytes"
                     (serializer_output_limit ()))
            | Ok observation
              when observation.process_status <> Unix.WEXITED 0 ->
                Error
                  "pluc --output-format flat bytes failed pluc --input-format \
                   flat --parse-only validation"
            | Ok _ -> Ok ())
  with _ -> Error "flat validator could not be started"

let serialize_flat uplc_text =
  try
    let input_path = Filename.temp_file "karda_tooling_" ".uplc" in
    Fun.protect
      ~finally:(fun () -> try Sys.remove input_path with _ -> ())
      (fun () ->
        match write_serializer_input input_path uplc_text with
        | Error _ -> Error "flat serializer input could not be written"
        | Ok () ->
            let path = serializer_path () in
            (match
               run_bounded_process ~path
                 ~args:[ "--echo"; "--output-format"; "flat"; input_path ]
                 ~timeout_seconds:(serializer_timeout_seconds ())
                 ~output_limit:(serializer_output_limit ())
             with
             | Error "flat serializer executable was not found" ->
                 Error "flat serializer executable was not found"
             | Error _ -> Error "flat serializer could not be started"
             | Ok observation when observation.timed_out ->
                 Error (Printf.sprintf "flat serializer timed out after %.3g seconds"
                          (serializer_timeout_seconds ()))
             | Ok observation when observation.output_limited ->
                 Error (Printf.sprintf "flat serializer output exceeded %d bytes"
                          (serializer_output_limit ()))
             | Ok observation when observation.process_status <> Unix.WEXITED 0 ->
                 Error
                   ("flat serializer " ^
                    serializer_status observation.process_status)
             | Ok observation when Bytes.length observation.output = 0 ->
                 Error "flat serializer emitted empty output"
             | Ok observation ->
                 (match validate_flat ~path observation.output with
                  | Error _ as error -> error
                  | Ok () -> Ok observation.output)))
  with _ -> Error "flat serializer could not be started"

let artifact_info artifact =
  let size = function Some text -> Available (String.length text)
                         | None -> Unavailable "backend did not emit compact text" in
  let map = match artifact.Arts.source_map_v3 with
    | Some text -> Available (String.length text)
    | None -> Unavailable "backend did not emit source map"
  in
  let mode = match artifact.Arts.residual_mode with
    | Some value -> Arts.string_of_residual_mode value
    | None -> "unavailable (backend did not stamp residual mode)"
  in
  let flat, double_cbor =
    match serialize_flat artifact.Arts.uplc_text with
    | Error reason -> (Unavailable reason, Unavailable reason)
    | Ok bytes ->
        let double_cbor_hex =
          Cabol_common.Cip57.double_cbor_wrap_hex bytes
        in
        (Available (Bytes.length bytes),
         Available (String.length double_cbor_hex / 2))
  in
  { residual_mode = mode; pretty_bytes = String.length artifact.Arts.uplc_text;
    compact = size artifact.Arts.uplc_compact_text; map;
    flat; double_cbor;
    fingerprint = artifact.Arts.build_fingerprint }

let make_report retained =
  let pre_fusion = A.operation_rows retained.plan in
  let axis_shapes, bounds = A.axis_shapes_and_bounds retained.plan in
  match retained.input.Cabol_backend.Backend_input.source_map_locs with
  | None | Some { Cabol_backend.Backend_input.loc_map = []; _ } ->
      Error "live compile retained no source_map_locs.loc_map sites"
  | Some _ ->
      let source_map = source_map_info pre_fusion retained.input retained.artifact in
      Ok { retained; axis_shapes; bounds; pre_fusion;
           post_fusion = source_map.mapped_sites; source_map;
           artifact = artifact_info retained.artifact;
           symbolic_counts = A.symbolic_operation_counts retained.plan }

let build_report command flagship file options source =
  match build command flagship file options source with
  | Error _ as error -> error
  | Ok retained -> make_report retained

let json_string value = `String value
let json_z value = json_string (string_of_z value)

let json_loc loc =
  `Assoc [ "filename", json_string loc.Ast.filename;
           "line_start", `Int loc.Ast.line_start;
           "line_end", `Int loc.Ast.line_end;
           "col_start", `Int loc.Ast.col_start;
           "col_end", `Int loc.Ast.col_end ]

let loc_text loc =
  Printf.sprintf "%s:%d:%d-%d:%d" loc.Ast.filename loc.Ast.line_start
    loc.Ast.col_start loc.Ast.line_end loc.Ast.col_end

let json_site site =
  `Assoc [ "name", json_string site.name; "loc", json_loc site.loc ]

let json_size = function
  | Available bytes -> `Assoc [ "status", `String "available"; "bytes", `Int bytes ]
  | Unavailable reason ->
      `Assoc [ "status", `String "unavailable"; "reason", `String reason ]

let json_bound = function
  | T.Unbounded -> `Assoc [ "kind", `String "unbounded" ]
  | T.Static value -> `Assoc [ "kind", `String "static"; "value", json_z value ]
  | T.Dynamic { guard_id; source; maximum } ->
      `Assoc [ "kind", `String "dynamic"; "guard_id", json_string guard_id;
               "source", json_string source; "maximum", json_z maximum ]

let json_config = function
  | C01 { guard_id; maximum; beneficiary; minimum; deadline } ->
      `Assoc [ "guard_id", json_string guard_id; "maximum", json_z maximum;
               "beneficiary", json_string beneficiary; "minimum", json_z minimum;
               "deadline", json_z deadline ]
  | C03 { guard_id; maximum; authorized; threshold } ->
      `Assoc [ "guard_id", json_string guard_id; "maximum", json_z maximum;
               "authorized", `List (List.map json_string authorized);
               "threshold", json_z threshold ]
  | C05 { output_guard_id; signer_guard_id; output_maximum; signer_maximum;
         beneficiary; custodian; minimum; deadline } ->
      `Assoc [ "output_guard_id", json_string output_guard_id;
               "signer_guard_id", json_string signer_guard_id;
               "output_maximum", json_z output_maximum;
               "signer_maximum", json_z signer_maximum;
               "beneficiary", json_string beneficiary; "custodian", json_string custodian;
               "minimum", json_z minimum; "deadline", json_z deadline ]

let json_source_map info =
  let status = match info.status with
    | E.Unavailable reason -> `Assoc [ "status", `String "unavailable"; "reason", json_string reason ]
    | E.Present metrics ->
        `Assoc [ "status", `String "present"; "byte_size", `Int metrics.E.byte_size;
                 "source_count", `Int metrics.E.source_count;
                 "name_count", `Int metrics.E.name_count;
                 "mapping_segment_count", `Int metrics.E.mapping_segment_count ]
  in
  `Assoc [ "status", status; "granularity", json_string info.granularity;
           "granularity_basis", json_string info.granularity_basis;
           "mapped_sites", `List (List.map json_site info.mapped_sites) ]

let json_operation row =
  `Assoc [ "name", json_string row.A.name; "constructor", json_string row.A.constructor;
           "text", json_string row.A.text; "type", json_string row.A.type_text;
           "span", json_string row.A.span ]

let report_json report =
  let retained = report.retained in
  let counts = List.map (fun (name, count) ->
    `Assoc [ "constructor", json_string name; "count", `Int count ])
      report.symbolic_counts
  in
  let artifact = report.artifact in
  Yojson.Safe.to_string (`Assoc
    [ "flagship", json_string (string_of_flagship retained.flagship);
      "file", json_string retained.file;
      "configuration", json_config retained.configuration;
      "typed", `Assoc [ "axis_shapes", `List (List.map (fun row ->
        `Assoc [ "names", `List (List.map json_string row.A.names);
                 "element", json_string (T.string_of_element_type row.A.element);
                 "axis", json_string (T.string_of_axis row.A.axis);
                 "bound", json_bound row.A.bound; "type", json_string row.A.type_text ])
        report.axis_shapes); "bounds", `List (List.map json_bound report.bounds) ];
      "pre_fusion", `List (List.map json_operation report.pre_fusion);
      "post_fusion", `Assoc [ "status", `String "compiled-residual-sites";
        "sites", `List (List.map json_site report.post_fusion) ];
      "materialization", `Assoc [ "status", `String "retained-and-compiled";
        "source", `String "ordinary Karda source retained";
        "array_ir", `String "pre-fusion Array_ir retained";
        "residual", `String "live module compiled residual retained" ];
      "fusion", `Assoc [ "status", `String "performed-by-live-module";
        "evidence", json_string
          "post_fusion sites are retained live input source_map_locs.loc_map records" ];
      "source_map", json_source_map report.source_map;
      "artifact", `Assoc [ "residual_mode", json_string artifact.residual_mode;
        "pretty_bytes", `Int artifact.pretty_bytes;
        "compact", json_size artifact.compact; "map", json_size artifact.map;
        "flat", json_size artifact.flat; "double_cbor", json_size artifact.double_cbor;
        "fingerprint", json_string artifact.fingerprint ];
      "cost", `Assoc [ "status", `String "uncosted";
        "reason", `String "no ScriptContext execution input supplied";
        "tool", `String "not run"; "detected_version", `String "not probed";
        "supported_target", `String "Cardano UPLC V3";
        "protocol_target", `String "not supplied";
        "cost_model", `String "not supplied";
        "execution_input", `String "no ScriptContext supplied; no evaluation performed" ];
      "decision", `Assoc [ "status", `String "unavailable";
                         "reason", `String "no ScriptContext execution input supplied" ];
      "symbolic_cost", `Assoc [ "label", `String "non-exunit/non-budget";
                                  "operation_counts", `List counts ] ])

let text_value value = Yojson.Safe.to_string (`String value)

let report_text report =
  let retained = report.retained in
  let config = Yojson.Safe.to_string (json_config retained.configuration) in
  let axis_shape (row : A.axis_shape) =
    Printf.sprintf "axis_shape names=%s element=%s axis=%s bound=%s type=%s"
      (text_value (String.concat "," row.A.names))
      (text_value (T.string_of_element_type row.A.element))
      (text_value (T.string_of_axis row.A.axis))
      (text_value (Yojson.Safe.to_string (json_bound row.A.bound)))
      (text_value row.A.type_text)
  in
  let bound bound = "bound=" ^ text_value (Yojson.Safe.to_string (json_bound bound)) in
  let row row = Printf.sprintf "pre_fusion name=%s constructor=%s text=%s type=%s span=%s"
      (text_value row.A.name) (text_value row.A.constructor) (text_value row.A.text)
      (text_value row.A.type_text) (text_value row.A.span) in
  let site site =
    "post_fusion site=" ^ text_value site.name ^ " loc=" ^ text_value (loc_text site.loc)
  in
  let counts = List.map (fun (name, count) ->
    Printf.sprintf "symbolic_count name=%s count=%d" (text_value name) count)
      report.symbolic_counts
  in
  String.concat "\n"
    ([ "flagship=" ^ text_value (string_of_flagship retained.flagship);
       "file=" ^ text_value retained.file; "configuration=" ^ config;
       "materialization=status:retained-and-compiled";
       "fusion=status:performed-by-live-module evidence=retained-live-input-source_map_locs-loc_map-sites";
       "source_map=" ^ text_value (Yojson.Safe.to_string (json_source_map report.source_map));
       "artifact=residual_mode:" ^ text_value report.artifact.residual_mode;
       "artifact=pretty_bytes:" ^ string_of_int report.artifact.pretty_bytes;
       "artifact=compact:" ^ text_value (Yojson.Safe.to_string (json_size report.artifact.compact));
       "artifact=map:" ^ text_value (Yojson.Safe.to_string (json_size report.artifact.map));
       "artifact=flat:" ^ text_value (Yojson.Safe.to_string (json_size report.artifact.flat));
       "artifact=double_cbor:" ^ text_value (Yojson.Safe.to_string (json_size report.artifact.double_cbor));
       "artifact=fingerprint:" ^ text_value report.artifact.fingerprint;
       "cost=status:uncosted reason:" ^ text_value "no ScriptContext execution input supplied";
       "cost=tool:not-run detected_version:not-probed target:Cardano UPLC V3 protocol_target:not-supplied cost_model:not-supplied input:none";
       "decision=status:unavailable reason:" ^ text_value "no ScriptContext execution input supplied";
       "typed=axis_shapes:" ^ string_of_int (List.length report.axis_shapes) ]
     @ List.map axis_shape report.axis_shapes
     @ List.map bound report.bounds
     @ List.map row report.pre_fusion
     @ [ "post_fusion=count:" ^ string_of_int (List.length report.post_fusion) ]
     @ List.map site report.post_fusion @ counts)
    ^ "\n"

let run command args =
  match parse_args command args with
  | Error message -> prerr_endline message; 1
  | Ok (flagship, file, options) ->
      (match read_file file with
       | Error message ->
           prerr_endline (Printf.sprintf "karda %s: cannot read FILE %S: %s"
                            (command_name command) file message); 1
       | Ok source when Migration.detect source <> None ->
           (* The retired tabular dialect is refused on EVERY source-consuming
              route, not only `compile`/`eval`/`cost`. Without this, `plan` and
              `audit-normalize` lowered a tabular file and reported whatever
              canonical-parse error came out first (KARD-E2000 at the colon),
              which is not the located boundary diagnostic and does not say
              the dialect is retired. Found by independent review 2026-08-18. *)
           (match Migration.detect source with
            | Some hit ->
                prerr_endline
                  (Printf.sprintf "karda %s: %s" (command_name command)
                     (Migration.located ~path:file hit));
                1
            | None -> 1)
       | Ok source ->
           (match build_report command flagship file options source with
            | Error message -> prerr_endline
                (Printf.sprintf "karda %s: %s" (command_name command) message); 1
            | Ok report ->
                print_string (match command with Plan -> report_json report | Audit_normalize -> report_text report);
                if command = Plan then print_newline (); 0))
