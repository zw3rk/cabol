module Process = Flagship_process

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
        match !input_path with
        | None -> Error "pluc flat input unavailable: temporary path allocation failed"
        | Some input_path ->
            Out_channel.with_open_bin input_path (fun channel ->
                Out_channel.output_string channel uplc_text);
            let result =
              Process.run ~timeout_seconds ~command
                [| command; "--echo"; "--output-format"; "flat"; input_path |]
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
                    [| command; "--input-format"; "flat"; "--parse-only";
                       input_path |]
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

let cost_line line =
  let length = String.length line in
  let is_ws = function ' ' | '\t' | '\r' -> true | _ -> false in
  let rec trim_start index =
    if index < length && is_ws line.[index] then trim_start (index + 1)
    else index
  in
  let rec trim_end index =
    if index > 0 && is_ws line.[index - 1] then trim_end (index - 1) else index
  in
  let start = trim_start 0 in
  let finish = trim_end length in
  let index = ref start in
  let take literal =
    let literal_length = String.length literal in
    if !index + literal_length <= finish
       && String.sub line !index literal_length = literal
    then (
      index := !index + literal_length;
      true)
    else false
  in
  let skip_ws () =
    while !index < finish && (line.[!index] = ' ' || line.[!index] = '\t') do
      index := !index + 1
    done
  in
  let unsigned_int () =
    let number_start = !index in
    let value = ref 0 in
    let overflow = ref false in
    let rec digits () =
      if !index < finish then
        match line.[!index] with
        | '0' .. '9' as digit ->
            let digit = Char.code digit - Char.code '0' in
            if !value > (max_int - digit) / 10 then overflow := true;
            if not !overflow then value := (!value * 10) + digit;
            index := !index + 1;
            digits ()
        | _ -> ()
    in
    digits ();
    if !index = number_start || !overflow then None else Some !value
  in
  if not (take "({cpu:") then None
  else (
    skip_ws ();
    match unsigned_int () with
    | None -> None
    | Some cpu ->
        skip_ws ();
        if not (take "|") then None
        else (
          skip_ws ();
          if not (take "mem:") then None
          else (
            skip_ws ();
            match unsigned_int () with
            | None -> None
            | Some memory ->
                skip_ws ();
                if take "})" && !index = finish then Some (cpu, memory)
                else None)))

let cost_from_output text =
  let rec find = function
    | [] -> None
    | line :: rest ->
        match cost_line line with Some cost -> Some cost | None -> find rest
  in
  find (String.split_on_char '\n' text)

let parse_cost_line = cost_from_output

let cost_with_data ?(command = "pluc") ?(timeout_seconds = default_timeout_seconds) ~data uplc_text =
  let input_path = ref None in
  let cleanup () =
    Option.iter (fun path -> try Sys.remove path with Sys_error _ -> ()) !input_path
  in
  Fun.protect ~finally:cleanup (fun () ->
      try
        input_path := Some (Filename.temp_file "pascard_measure_cost_" ".uplc");
        match !input_path with
        | None -> Uncosted "pluc cost input unavailable: temporary path allocation failed"
        | Some input_path ->
            Out_channel.with_open_bin input_path (fun channel ->
                Out_channel.output_string channel uplc_text);
            let result =
              Process.run ~timeout_seconds ~command
                [| command; "--costs-stdout"; "--arg"; data; input_path |]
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
