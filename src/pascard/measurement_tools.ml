module Process = Flagship_process
module Pluc = Cabol_backend.Pluc_process

type pluc_cost =
  | Measured_cost of { cpu : int; memory : int }
  | Uncosted of string

(* Raised from 5.0 on 2026-08-17: same parallel-load flakiness as the Karda
   pluc timeouts. *)
let default_timeout_seconds = 20.0

let flat_encode ?(command = "pluc") ?(timeout_seconds = default_timeout_seconds) uplc_text =
  let input_path = ref None in
  let cleanup () =
    Option.iter (fun path -> try Sys.remove path with Sys_error _ -> ()) !input_path
  in
  Fun.protect ~finally:cleanup (fun () ->
      try
        input_path := Some (Filename.temp_file "pascard_measure_uplc_" ".uplc");
        Option.iter
          (fun path -> try Unix.chmod path 0o600 with Unix.Unix_error _ -> ())
          !input_path;
        match !input_path with
        | None -> Error "pluc flat input unavailable: temporary path allocation failed"
        | Some input_path ->
            Out_channel.with_open_bin input_path (fun channel ->
                Out_channel.output_string channel uplc_text);
            let result =
              Process.run ~timeout_seconds ~command
                (Array.of_list
                   (command :: Pluc.argv_echo_flat ~input:input_path))
            in
            match result.status with
            | Process.Process_output_limit reason ->
                Error ("pluc flat encode output limit exceeded (" ^ reason ^ ")")
            | _ -> (
                match result.stdout with
                | Error reason -> Error ("pluc flat output read failed: " ^ reason)
                | Ok stdout when Bytes.length stdout = 0 ->
                    Error
                      (if result.timed_out then
                         Printf.sprintf "pluc flat encode timed out (%s)"
                           (Process.status_description result.status)
                       else
                         Printf.sprintf "pluc flat encode unavailable (%s)"
                           (Process.status_description result.status))
                | Ok stdout -> (
                    match result.status with
                    | Process.Process_exited 0 -> Ok stdout
                    | _ ->
                        Error
                          (Printf.sprintf "pluc flat encode failed (%s)"
                             (Process.status_description result.status))))
      with Sys_error message -> Error ("pluc flat input unavailable: " ^ message))

let trimmed_excerpt bytes =
  let text = String.trim (Bytes.to_string bytes) in
  let limit = 512 in
  if String.length text <= limit then text
  else String.sub text 0 limit ^ "..."

let flat_validation_error ~timeout_seconds (result : Process.process_result) =
  let is_output_read_error reason prefix =
    String.length reason >= String.length prefix
    && String.sub reason 0 (String.length prefix) = prefix
  in
  match result.timed_out with
  | true ->
      Printf.sprintf "pluc flat validation timed out after %.3g seconds"
        timeout_seconds
  | false -> (
      match result.status with
      | Process.Process_output_limit reason ->
          "pluc flat validation output limit exceeded (" ^ reason ^ ")"
      | Process.Process_unavailable reason ->
          let output_error =
            match (result.stdout, result.stderr) with
            | Error reason, _ | _, Error reason -> Some reason
            | Ok _, Ok _ -> None
          in
          (match output_error with
          | Some reason when is_output_read_error reason "stdout output read" ->
              "pluc flat validation output-read error: " ^ reason
          | Some reason when is_output_read_error reason "stderr output read" ->
              "pluc flat validation output-read error: " ^ reason
          | Some reason -> "pluc flat validation command unavailable: " ^ reason
          | None -> "pluc flat validation command unavailable: " ^ reason)
      | Process.Process_exited 0 -> ""
      | status ->
          let excerpt =
            match result.stderr with Ok bytes -> trimmed_excerpt bytes | Error _ -> ""
          in
          let status = Process.status_description status in
          if String.length excerpt = 0 then
            "pluc flat validation failed (" ^ status ^ ")"
          else "pluc flat validation failed (" ^ status ^ "): " ^ excerpt)

let flat_encode_validated ?(command = "pluc") ?(timeout_seconds = default_timeout_seconds)
    uplc_text =
  match flat_encode ~command ~timeout_seconds uplc_text with
  | Error reason -> Error reason
  | Ok exact_bytes ->
      let input_path = ref None in
      let cleanup () =
        Option.iter
          (fun path -> try Sys.remove path with Sys_error _ -> ())
          !input_path
      in
      Fun.protect ~finally:cleanup (fun () ->
          try
            input_path := Some (Filename.temp_file "pascard_validate_" ".flat");
            match !input_path with
            | None -> Error "pluc flat validation input unavailable: temporary path allocation failed"
            | Some input_path ->
                Out_channel.with_open_bin input_path (fun channel ->
                    Out_channel.output_bytes channel exact_bytes);
                let result =
                  Process.run ~timeout_seconds ~command
                    (Array.of_list
                       (command :: Pluc.argv_parse_only_flat ~input:input_path))
                in
                (match result.status with
                | Process.Process_exited 0 when not result.timed_out -> Ok exact_bytes
                | _ -> Error (flat_validation_error ~timeout_seconds result))
          with
          | Sys_error message ->
              Error ("pluc flat validation input write failed: " ^ message)
          | exception_value ->
              Error ("pluc flat validation unavailable: "
                     ^ Printexc.to_string exception_value))

(* Cost-line parsing is the shared backend implementation since the
   DEBT-SURF2 de-duplication: one strict [({cpu: N | mem: N})] grammar
   (positive N — the AdaBasic-pinned form) and one canonical last-match scan
   of the captured output. The former PasCard-private grammar additionally
   accepted zero-valued axes, which pluc never emits and no PasCard pin
   exercises; the scan-order change (forward → last-match) is observationally
   identical because pluc emits exactly one cost line. *)
let cost_from_output text =
  Option.map (fun (cost : Pluc.cost) -> (cost.cpu, cost.mem))
    (Pluc.cost_line_of_output text)

let parse_cost_line = cost_from_output

let cost_with_data ?(command = "pluc") ?(timeout_seconds = default_timeout_seconds) ~data uplc_text =
  let input_path = ref None in
  let cleanup () =
    Option.iter (fun path -> try Sys.remove path with Sys_error _ -> ()) !input_path
  in
  Fun.protect ~finally:cleanup (fun () ->
      try
        input_path := Some (Filename.temp_file "pascard_measure_cost_" ".uplc");
        Option.iter
          (fun path -> try Unix.chmod path 0o600 with Unix.Unix_error _ -> ())
          !input_path;
        match !input_path with
        | None -> Uncosted "pluc cost input unavailable: temporary path allocation failed"
        | Some input_path ->
            Out_channel.with_open_bin input_path (fun channel ->
                Out_channel.output_string channel uplc_text);
            let result =
              Process.run ~timeout_seconds ~command
                (Array.of_list
                   (command :: Pluc.argv_costs_stdout ~arg:data ~input:input_path))
            in
            if result.timed_out then Uncosted "pluc cost evaluation timed out"
            else
              match result.status with
              | Process.Process_output_limit reason ->
                  Uncosted ("pluc cost output limit exceeded (" ^ reason ^ ")")
              | _ -> (
                  match result.stdout with
                  | Error reason -> Uncosted ("pluc cost stdout read failed: " ^ reason)
                  | Ok stdout -> (
                      match cost_from_output (Bytes.to_string stdout) with
                      | Some (cpu, memory) -> Measured_cost { cpu; memory }
                      | None ->
                          Uncosted
                            (Printf.sprintf "pluc emitted no complete cost line (%s)"
                               (Process.status_description result.status))))
      with Sys_error message -> Uncosted ("pluc cost input unavailable: " ^ message))
