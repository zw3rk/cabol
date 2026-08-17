(** Deterministic artifact/cost honesty envelope for Karda's flagship
    fixture residuals.  This module does not build fixtures and does not
    infer live ScriptContext values: callers supply an existing artifact and
    the already-observed in-tree evaluator result. *)

module Arts = Cabol_backend.Backend_artifacts
module Eval = Cabol_backend.Eval_reference

type flagship = FC01 | FC03 | FC05
type decision = Accept | Reject
type artifact_size = Available of int | Unavailable of string

type source_map_metrics = {
  byte_size : int;
  source_count : int;
  name_count : int;
  mapping_segment_count : int;
}

type source_map = Present of source_map_metrics | Unavailable of string
type exunits = Measured of { cpu : int; memory : int } | Uncosted of string

type ceiling_metric = Text | Compact | Flat | Double_cbor | Source_map

type ceiling_status =
  | Within of { actual : int; ceiling : int }
  | Exceeded of { actual : int; ceiling : int }
  | Optional_unavailable of string

type ceiling_check = { metric : ceiling_metric; status : ceiling_status }

type ceilings = {
  text_bytes : int;
  compact_bytes : int;
  flat_bytes : int;
  double_cbor_bytes : int;
  source_map_bytes : int;
}

type t = {
  flagship : flagship;
  scenario : string;
  honesty_mode : string;
  observed_decision : decision;
  expected_decision : decision;
  expected_decision_agrees : bool;
  uplc_text_bytes : int;
  uplc_compact_text_bytes : artifact_size;
  flat_serialized : artifact_size;
  double_cbor : artifact_size;
  source_map : source_map;
  build_fingerprint : string;
  exunits : exunits;
  tool : string;
  detected_version : string;
  supported_target : string;
  protocol_target : string;
  cost_model : string;
  execution_input : string;
}

type evidence = {
  report : t;
  uplc_text : string;
  uplc_compact_text : string option;
  source_map_v3 : string option;
  build_fingerprint : string;
  residual_mode : Arts.residual_mode option;
}

let string_of_flagship = function FC01 -> "FC01" | FC03 -> "FC03" | FC05 -> "FC05"

let string_of_decision = function Accept -> "accept" | Reject -> "reject"

let equal_decision left right =
  match left, right with
  | Accept, Accept | Reject, Reject -> true
  | _ -> false

let string_of_ceiling_metric = function
  | Text -> "text"
  | Compact -> "compact"
  | Flat -> "flat"
  | Double_cbor -> "double-cbor"
  | Source_map -> "source-map"

let string_of_artifact_size = function
  | Available n -> string_of_int n
  | Unavailable reason -> "unavailable (" ^ reason ^ ")"

let string_of_source_map = function
  | Unavailable reason -> "unavailable (" ^ reason ^ ")"
  | Present metrics ->
      Printf.sprintf "present (bytes=%d sources=%d names=%d mapping-segments=%d)"
        metrics.byte_size metrics.source_count metrics.name_count
        metrics.mapping_segment_count

let string_of_exunits = function
  | Measured { cpu; memory } ->
      Printf.sprintf "measured (cpu=%d memory=%d)" cpu memory
  | Uncosted reason -> "uncosted (" ^ reason ^ ")"

let result_map f = function Ok value -> Ok (f value) | Error error -> Error error

let exception_message exception_value =
  match exception_value with
  | Sys_error message -> message
  | _ -> Printexc.to_string exception_value

let remove_temp_file path =
  try
    Sys.remove path;
    Ok ()
  with Sys_error _message when not (Sys.file_exists path) -> Ok ()
     | Sys_error message -> Error message

let with_temp_files prefix f =
  let input = ref None in
  let output = ref None in
  let allocation_result =
    try
      input := Some (Filename.temp_file prefix ".input");
      output := Some (Filename.temp_file prefix ".output");
      Ok ()
    with exception_value -> Error (exception_message exception_value)
  in
  let result =
    match allocation_result, !input, !output with
    | Ok (), Some input_path, Some output_path ->
        (try f input_path output_path with exception_value ->
           Error (exception_message exception_value))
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

let write_text path text =
  try
    let channel = open_out_bin path in
    try
      output_string channel text;
      close_out channel;
      Ok ()
    with exception_value ->
      close_out_noerr channel;
      Error (exception_message exception_value)
  with exception_value -> Error (exception_message exception_value)

let read_bytes path =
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
      Error (exception_message exception_value)
  with exception_value -> Error (exception_message exception_value)

let read_text path = result_map Bytes.to_string (read_bytes path)

(* Five seconds is deliberately a process-safety ceiling for these small
   fixture serializations/cost probes.  It is not a performance measurement. *)
(* Raised from 5.0 on 2026-08-17: same parallel-load flakiness as the tooling
   serializer. *)
let pluc_timeout_seconds = 20.0

type process_observation = {
  status : Unix.process_status;
  timed_out : bool;
  output : bytes;
}

let rec waitpid_nohang pid =
  try Unix.waitpid [ Unix.WNOHANG ] pid with
  | Unix.Unix_error (Unix.EINTR, _, _) -> waitpid_nohang pid

let rec waitpid_blocking pid =
  try Unix.waitpid [] pid with
  | Unix.Unix_error (Unix.EINTR, _, _) -> waitpid_blocking pid

let wait_poll_interval seconds =
  try ignore (Unix.select [] [] [] seconds) with
  | Unix.Unix_error (Unix.EINTR, _, _) -> ()

let terminate_and_reap pid =
  (try Unix.kill pid Sys.sigterm with Unix.Unix_error _ -> ());
  let grace_deadline = Unix.gettimeofday () +. 0.5 in
  let rec reap () =
    match waitpid_nohang pid with
    | 0, _ when Unix.gettimeofday () < grace_deadline ->
        wait_poll_interval 0.01;
        reap ()
    | 0, _ ->
        (try Unix.kill pid Sys.sigkill with Unix.Unix_error _ -> ());
        (try snd (waitpid_blocking pid) with Unix.Unix_error _ -> Unix.WEXITED 0)
    | _, status -> status
    | exception Unix.Unix_error (Unix.ECHILD, _, _) -> Unix.WEXITED 0
    | exception Unix.Unix_error _ -> Unix.WEXITED 0
  in
  reap ()

let wait_with_timeout pid =
  let deadline = Unix.gettimeofday () +. pluc_timeout_seconds in
  let rec wait () =
    match waitpid_nohang pid with
    | 0, _ when Unix.gettimeofday () < deadline ->
        wait_poll_interval 0.01;
        wait ()
    | 0, _ -> (terminate_and_reap pid, true)
    | _, status -> (status, false)
  in
  wait ()

let process_status_string = function
  | Unix.WEXITED code -> Printf.sprintf "exit %d" code
  | Unix.WSIGNALED signal -> Printf.sprintf "signal %d" signal
  | Unix.WSTOPPED signal -> Printf.sprintf "stopped by signal %d" signal

let run_process ~pluc_path ~args ~output_path =
  let output_fd = ref None in
  let child_pid = ref None in
  try
    let fd = Unix.openfile output_path [ Unix.O_WRONLY; Unix.O_TRUNC ] 0o600 in
    output_fd := Some fd;
    let argv = Array.of_list (pluc_path :: args) in
    let pid = Unix.create_process pluc_path argv Unix.stdin fd fd in
    child_pid := Some pid;
    Unix.close fd;
    output_fd := None;
    let status, timed_out = wait_with_timeout pid in
    child_pid := None;
    match read_bytes output_path with
    | Error message -> Error message
    | Ok output -> Ok { status; timed_out; output }
  with exception_value ->
    (match !output_fd with Some fd -> Unix.close fd | None -> ());
    (match !child_pid with Some pid -> ignore (terminate_and_reap pid) | None -> ());
    Error (exception_message exception_value)

let run_output ~pluc_path args =
  with_temp_files "karda_envelope_" (fun _input output ->
      match run_process ~pluc_path ~args ~output_path:output with
      | Error message -> Error message
      | Ok observation -> Ok (observation, Bytes.to_string observation.output))

let unavailable_process observation =
  if observation.timed_out then
    Printf.sprintf "pluc timed out after %.0f seconds" pluc_timeout_seconds
  else "pluc " ^ process_status_string observation.status

let detected_version ~pluc_path =
  match run_output ~pluc_path [ "--version" ] with
  | Ok (observation, text)
    when observation.status = Unix.WEXITED 0 && String.trim text <> "" ->
      String.trim text
  | Ok (observation, _) -> "unavailable (" ^ unavailable_process observation ^ ")"
  | Error message -> "unavailable (version probe: " ^ message ^ ")"

let flat_encode ~pluc_path uplc_text =
  with_temp_files "karda_envelope_flat_" (fun input output ->
      match write_text input uplc_text with
      | Error message -> Error message
      | Ok () ->
          match run_process ~pluc_path
                  ~args:[ "--echo"; "--output-format"; "flat"; input ]
                  ~output_path:output with
          | Error message -> Error message
          | Ok observation ->
              match read_bytes output with
              | Error message -> Error message
              | Ok bytes when observation.status = Unix.WEXITED 0
                            && not observation.timed_out
                            && Bytes.length bytes > 0 -> Ok bytes
              | Ok _ when observation.timed_out ->
                  Error (unavailable_process observation)
              | Ok _ when observation.status = Unix.WEXITED 0 ->
                  Error "pluc flat serialization was empty"
              | Ok _ -> Error ("pluc flat serialization " ^
                               process_status_string observation.status))

let parsed_cost text =
  let lines = List.filter (fun line -> String.trim line <> "")
      (String.split_on_char '\n' text) in
  let rec search = function
    | [] -> None
    | line :: rest ->
        (try
           let cost = Array_core.parse_pluc_cost line in
           if cost.cpu <> None || cost.mem <> None then Some cost
           else search rest
         with Failure _ -> search rest)
  in
  search (List.rev lines)

let cost_of ~pluc_path uplc_text =
  let result =
    with_temp_files "karda_envelope_cost_" (fun input output ->
        match write_text input uplc_text with
        | Error message -> Error message
        | Ok () ->
            match run_process ~pluc_path
                    ~args:[ "--costs-stdout"; "--arg"; "(con unit ())"; input ]
                    ~output_path:output with
            | Error message -> Error message
            | Ok observation ->
                match read_text output with
                | Error message -> Error message
                | Ok text -> Ok (observation, text))
  in
  match result with
  | Error message -> Uncosted ("pluc cost command: " ^ message)
  | Ok (observation, _output) when observation.timed_out ->
      Uncosted (unavailable_process observation)
  | Ok (observation, output) ->
      (match parsed_cost output with
       | Some { cpu = Some cpu; mem = Some memory } -> Measured { cpu; memory }
       | Some { cpu = Some _; mem = None } ->
           Uncosted ("pluc " ^ process_status_string observation.status ^
                     " emitted CPU without memory")
       | Some { cpu = None; mem = Some _ } ->
           Uncosted ("pluc " ^ process_status_string observation.status ^
                     " emitted memory without CPU")
       | Some { cpu = None; mem = None } | None ->
           (match observation.status with
            | Unix.WEXITED 0 -> Uncosted "pluc emitted no parseable cost line"
            | _ ->
                Uncosted
                  ("pluc " ^ process_status_string observation.status ^
                   " without a parseable cost line (reject may terminate at TError)")))

let base64_value character =
  if character >= 'A' && character <= 'Z' then Some (Char.code character - Char.code 'A')
  else if character >= 'a' && character <= 'z' then
    Some (Char.code character - Char.code 'a' + 26)
  else if character >= '0' && character <= '9' then
    Some (Char.code character - Char.code '0' + 52)
  else if character = '+' then Some 62
  else if character = '/' then Some 63
  else None

let decode_vlq_segment segment =
  let length = String.length segment in
  let rec field index shift value acc =
    if index = length then Error "unterminated VLQ value"
    else
      match base64_value segment.[index] with
      | None -> Error "invalid Base64 VLQ character"
      | Some digit ->
          let payload = digit land 31 in
          if payload > (max_int - value) / shift then Error "VLQ integer overflow"
          else
            let value = value + (payload * shift) in
            if digit land 32 <> 0 then
              if shift > max_int / 32 then Error "VLQ integer overflow"
              else field (index + 1) (shift * 32) value acc
            else
              let signed = if value land 1 = 0 then value lsr 1 else -(value lsr 1) in
              if index + 1 = length then Ok (List.rev (signed :: acc))
              else field (index + 1) 1 0 (signed :: acc)
  in
  if segment = "" then Error "empty source map segment"
  else field 0 1 0 []

let mapping_segment_count mappings =
  let segments =
    List.concat_map
      (fun line -> String.split_on_char ',' line)
      (String.split_on_char ';' mappings)
  in
  let rec count acc = function
    | [] -> if acc = 0 then Error "source map mappings has no VLQ segments" else Ok acc
    | "" :: rest -> count acc rest
    | segment :: rest ->
        (match decode_vlq_segment segment with
         | Error reason -> Error ("segment " ^ segment ^ ": " ^ reason)
         | Ok fields ->
             (match List.length fields with
              | 1 | 4 | 5 -> count (acc + 1) rest
              | arity ->
                  Error (Printf.sprintf
                           "segment %s has invalid field arity %d" segment arity)))
  in
  count 0 segments

let json_field name fields =
  match List.find_opt (fun (key, _) -> key = name) fields with
  | Some (_, value) -> Some value
  | None -> None

let strings_field name fields =
  match json_field name fields with
  | Some (`List values) ->
      let rec collect acc = function
        | [] -> Ok (List.rev acc)
        | `String value :: rest -> collect (value :: acc) rest
        | _ -> Error (name ^ " must contain only strings")
      in
      collect [] values
  | Some _ -> Error (name ^ " must be an array")
  | None -> Error ("source map is missing " ^ name)

let source_map_metrics text =
  try
    match Yojson.Safe.from_string text with
    | `Assoc fields ->
        let version_ok = json_field "version" fields = Some (`Int 3) in
        let file_ok =
          match json_field "file" fields with Some (`String _) -> true | _ -> false
        in
        if not version_ok then Error "source map version is not 3"
        else if not file_ok then Error "source map file is missing or not a string"
        else
          (match strings_field "sources" fields, strings_field "names" fields,
                 json_field "mappings" fields with
           | Ok sources, Ok names, Some (`String mappings) ->
               (match mapping_segment_count mappings with
                | Error reason -> Error reason
                | Ok mapping_segment_count ->
                    Ok (Present { byte_size = String.length text;
                                  source_count = List.length sources;
                                  name_count = List.length names;
                                  mapping_segment_count }))
           | Error reason, _, _ | _, Error reason, _ -> Error reason
           | _, _, Some _ -> Error "source map mappings is not a string"
           | _, _, None -> Error "source map is missing mappings")
    | _ -> Error "source map root is not an object"
  with Yojson.Json_error message -> Error ("source map JSON: " ^ message)

let source_map_of_text text =
  match source_map_metrics text with
  | Ok metrics -> metrics
  | Error reason -> Unavailable ("malformed source map: " ^ reason)

let source_map_of = function
  | None -> Unavailable "source map was not emitted"
  | Some text -> source_map_of_text text

let observed_decision = function
  | Eval.Success _ -> Ok Accept
  | Eval.Failure _ -> Ok Reject
  | Eval.Unsupported reason ->
      Error ("Eval_reference outcome is unsupported: " ^ reason)

let make_evidence ?(pluc_path = "pluc") ~flagship ~scenario ~expected
    (artifacts : Arts.t) (evaluation : Eval.t) =
  match artifacts.residual_mode with
  | Some Arts.Fixture_residual ->
      (match observed_decision evaluation with
       | Error _ as error -> error
       | Ok observed ->
           let (flat_serialized, double_cbor : artifact_size * artifact_size) =
             match flat_encode ~pluc_path artifacts.uplc_text with
             | Error reason -> (Unavailable reason, Unavailable reason)
             | Ok bytes ->
                 let double_cbor_hex =
                   Cabol_common.Cip57.double_cbor_wrap_hex bytes
                 in
                 (Available (Bytes.length bytes),
                  Available (String.length double_cbor_hex / 2))
           in
           let report =
             { flagship; scenario; honesty_mode = "fixture-residual";
               observed_decision = observed; expected_decision = expected;
               expected_decision_agrees = equal_decision observed expected;
               uplc_text_bytes = String.length artifacts.uplc_text;
               uplc_compact_text_bytes =
                (match artifacts.uplc_compact_text with
                  | Some text -> Available (String.length text)
                  | None -> Unavailable "compact UPLC was not emitted");
               flat_serialized; double_cbor;
               source_map = source_map_of artifacts.source_map_v3;
               build_fingerprint = artifacts.build_fingerprint;
               exunits = cost_of ~pluc_path artifacts.uplc_text;
               tool = "pluc"; detected_version = detected_version ~pluc_path;
               supported_target = "Plutus Core 1.1.0";
               protocol_target = "Plutus V3 spending fixture";
               cost_model = "provisional pluc units";
               execution_input = "dummy unit context" }
           in
           Ok { report; uplc_text = artifacts.uplc_text;
                uplc_compact_text = artifacts.uplc_compact_text;
                source_map_v3 = artifacts.source_map_v3;
                build_fingerprint = artifacts.build_fingerprint;
                residual_mode = artifacts.residual_mode })
  | Some mode ->
      Error ("artifact honesty mode is " ^ Arts.string_of_residual_mode mode
             ^ ", expected fixture-residual")
  | None -> Error "artifact honesty mode is unavailable, expected fixture-residual"

let report evidence = evidence.report

let option_string_equal left right =
  match left, right with
  | None, None -> true
  | Some left, Some right -> String.equal left right
  | None, Some _ | Some _, None -> false

let residual_mode_equal left right =
  match left, right with
  | None, None -> true
  | Some left, Some right ->
      String.equal (Arts.string_of_residual_mode left)
        (Arts.string_of_residual_mode right)
  | None, Some _ | Some _, None -> false

let validate_evidence evidence (artifacts : Arts.t) =
  if not (String.equal evidence.uplc_text artifacts.uplc_text) then
    Error "evidence UPLC text does not match artifact"
  else if not (option_string_equal evidence.uplc_compact_text
                 artifacts.uplc_compact_text) then
    Error "evidence compact UPLC text does not match artifact"
  else if not (option_string_equal evidence.source_map_v3
                 artifacts.source_map_v3) then
    Error "evidence source-map bytes do not match artifact"
  else if not (String.equal evidence.build_fingerprint
                 artifacts.build_fingerprint) then
    Error "evidence build fingerprint does not match artifact"
  else if not (residual_mode_equal evidence.residual_mode artifacts.residual_mode) then
    Error "evidence residual mode does not match artifact"
  else Ok evidence.report

let make ?pluc_path ~flagship ~scenario ~expected artifacts evaluation =
  match make_evidence ?pluc_path ~flagship ~scenario ~expected artifacts evaluation with
  | Ok evidence -> Ok (report evidence)
  | Error _ as error -> error

(* Baselines measured by test_flagship_envelope in this implementation are:
   FC01 2671/1785/162/166/2040, FC03 1863/1025/117/121/1597, and FC05
   19355/10729/882/888/8758 for text/compact/flat/double-CBOR/source-map.
   Ceilings below provide rounded-up 25% headroom. Serialization ceilings are
   checked only when pluc makes the optional byte artifact available. *)
let ceilings = function
  | FC01 -> { text_bytes = 3400; compact_bytes = 2300; flat_bytes = 210;
              double_cbor_bytes = 210; source_map_bytes = 2550 }
  | FC03 -> { text_bytes = 2400; compact_bytes = 1300; flat_bytes = 150;
              double_cbor_bytes = 160; source_map_bytes = 2000 }
  | FC05 -> { text_bytes = 24200; compact_bytes = 13500; flat_bytes = 1110;
              double_cbor_bytes = 1110; source_map_bytes = 11000 }

let check metric actual ceiling =
  { metric; status = if actual <= ceiling then Within { actual; ceiling }
                     else Exceeded { actual; ceiling } }

let optional_check metric ceiling = function
  | Available actual -> check metric actual ceiling
  | Unavailable reason -> { metric; status = Optional_unavailable reason }

let ceiling_checks report =
  let limits = ceilings report.flagship in
  [ check Text report.uplc_text_bytes limits.text_bytes;
    optional_check Compact limits.compact_bytes report.uplc_compact_text_bytes;
    optional_check Flat limits.flat_bytes report.flat_serialized;
    optional_check Double_cbor limits.double_cbor_bytes report.double_cbor;
    (match report.source_map with
     | Present metrics -> check Source_map metrics.byte_size limits.source_map_bytes
     | Unavailable reason -> { metric = Source_map;
                               status = Optional_unavailable reason }) ]

let string_of_ceiling_check check =
  let metric = string_of_ceiling_metric check.metric in
  match check.status with
  | Within { actual; ceiling } ->
      Printf.sprintf "%s=within(actual=%d ceiling=%d)" metric actual ceiling
  | Exceeded { actual; ceiling } ->
      Printf.sprintf "%s=exceeded(actual=%d ceiling=%d)" metric actual ceiling
  | Optional_unavailable reason ->
      Printf.sprintf "%s=unavailable(%s)" metric reason

let json_size = function
  | Available n -> `Assoc [ "status", `String "available"; "bytes", `Int n ]
  | Unavailable reason ->
      `Assoc [ "status", `String "unavailable"; "reason", `String reason ]

let json_source_map = function
  | Unavailable reason ->
      `Assoc [ "status", `String "unavailable"; "reason", `String reason ]
  | Present metrics ->
      `Assoc [ "status", `String "present";
               "byte_size", `Int metrics.byte_size;
               "source_count", `Int metrics.source_count;
               "name_count", `Int metrics.name_count;
               "mapping_segment_count", `Int metrics.mapping_segment_count ]

let json_exunits = function
  | Measured { cpu; memory } ->
      `Assoc [ "status", `String "measured"; "cpu", `Int cpu;
               "memory", `Int memory ]
  | Uncosted reason ->
      `Assoc [ "status", `String "uncosted"; "reason", `String reason ]

let json_decision value = `String (string_of_decision value)

let json_ceiling_check check =
  let metric = `String (string_of_ceiling_metric check.metric) in
  let status =
    match check.status with
    | Within { actual; ceiling } ->
        `Assoc [ "status", `String "within"; "actual", `Int actual;
                 "ceiling", `Int ceiling ]
    | Exceeded { actual; ceiling } ->
        `Assoc [ "status", `String "exceeded"; "actual", `Int actual;
                 "ceiling", `Int ceiling ]
    | Optional_unavailable reason ->
        `Assoc [ "status", `String "unavailable"; "reason", `String reason ]
  in
  `Assoc [ "metric", metric; "status", status ]

let json_escaped_scalar value = Yojson.Safe.to_string (`String value)

let string_of_artifact_size_escaped = function
  | Available n -> string_of_int n
  | Unavailable reason -> "unavailable (" ^ json_escaped_scalar reason ^ ")"

let string_of_source_map_escaped = function
  | Unavailable reason -> "unavailable (" ^ json_escaped_scalar reason ^ ")"
  | Present metrics ->
      Printf.sprintf "present (bytes=%d sources=%d names=%d mapping-segments=%d)"
        metrics.byte_size metrics.source_count metrics.name_count
        metrics.mapping_segment_count

let string_of_exunits_escaped = function
  | Measured { cpu; memory } ->
      Printf.sprintf "measured (cpu=%d memory=%d)" cpu memory
  | Uncosted reason -> "uncosted (" ^ json_escaped_scalar reason ^ ")"

let to_compact_json report =
  Yojson.Safe.to_string
    (`Assoc [ "flagship_id", `String (string_of_flagship report.flagship);
              "scenario", `String report.scenario;
              "honesty_mode", `String report.honesty_mode;
              "observed_decision", json_decision report.observed_decision;
              "expected_decision", json_decision report.expected_decision;
              "expected_decision_agrees", `Bool report.expected_decision_agrees;
              "uplc_text_bytes", `Int report.uplc_text_bytes;
              "uplc_compact_text_bytes", json_size report.uplc_compact_text_bytes;
              "flat_serialized", json_size report.flat_serialized;
              "double_cbor", json_size report.double_cbor;
              "source_map", json_source_map report.source_map;
              "build_fingerprint", `String report.build_fingerprint;
              "exunits", json_exunits report.exunits;
              "tool", `String report.tool;
              "detected_version", `String report.detected_version;
              "supported_target", `String report.supported_target;
              "protocol_target", `String report.protocol_target;
              "cost_model", `String report.cost_model;
              "execution_input", `String report.execution_input;
              "ceiling_checks", `List
                (List.map json_ceiling_check (ceiling_checks report)) ])

let to_text report =
  let scalar value = json_escaped_scalar value in
  let fixed_lines =
    [ "flagship_id=" ^ scalar (string_of_flagship report.flagship);
      "scenario=" ^ scalar report.scenario;
      "honesty_mode=" ^ scalar report.honesty_mode;
      "observed_decision=" ^ scalar (string_of_decision report.observed_decision);
      "expected_decision=" ^ scalar (string_of_decision report.expected_decision);
      "expected_decision_agrees=" ^ scalar (string_of_bool report.expected_decision_agrees);
      Printf.sprintf "uplc_text_bytes=%s" (scalar (string_of_int report.uplc_text_bytes));
      "uplc_compact_text_bytes=" ^ scalar
        (string_of_artifact_size_escaped report.uplc_compact_text_bytes);
      "flat_serialized=" ^ scalar (string_of_artifact_size_escaped report.flat_serialized);
      "double_cbor=" ^ scalar (string_of_artifact_size_escaped report.double_cbor);
      "source_map=" ^ scalar (string_of_source_map_escaped report.source_map);
      "build_fingerprint=" ^ scalar report.build_fingerprint;
      "exunits=" ^ scalar (string_of_exunits_escaped report.exunits);
      "tool=" ^ scalar report.tool;
      "detected_version=" ^ scalar report.detected_version;
      "supported_target=" ^ scalar report.supported_target;
      "protocol_target=" ^ scalar report.protocol_target;
      "cost_model=" ^ scalar report.cost_model;
      "execution_input=" ^ scalar report.execution_input ]
  in
  let ceiling_lines =
    match ceiling_checks report with
    | text :: compact :: flat :: double_cbor :: source_map :: _ ->
        [ "ceiling_text=" ^ scalar (string_of_ceiling_check text);
          "ceiling_compact=" ^ scalar (string_of_ceiling_check compact);
          "ceiling_flat=" ^ scalar (string_of_ceiling_check flat);
          "ceiling_double_cbor=" ^ scalar (string_of_ceiling_check double_cbor);
          "ceiling_source_map=" ^ scalar (string_of_ceiling_check source_map) ]
    | _ -> []
  in
  let lines = fixed_lines @ ceiling_lines in
  String.concat "\n" lines ^ "\n"
