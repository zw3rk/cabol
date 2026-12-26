(* R2 (0.9.3 Lane C): uniform-frontend SIGALRM/toolchain diagnostic
   forwarding. [Frontend_cli.run] compile must pass [~on_diagnostic]
   through to [Product_service.compile] so post-commit diagnostics
   (here the toolchain progress diagnostic every tool run emits, on
   the same channel as the post-commit SIGALRM success-with-diagnostic
   message) reach BOTH stderr and the JSON report's [warnings] field.
   Before the fix this frontend dropped [~on_diagnostic] entirely. *)

let check condition message = if not condition then failwith message

let read_file path =
  let channel = open_in_bin path in
  Fun.protect ~finally:(fun () -> close_in_noerr channel)
    (fun () -> really_input_string channel (in_channel_length channel))

let write_file path text =
  let channel = open_out_bin path in
  Fun.protect ~finally:(fun () -> close_out_noerr channel)
    (fun () -> output_string channel text)

let valid_checked () =
  let module C = Cabol_midnight.Checked_input in
  let span = {
    C.filename = "callback.cbl";
    line_start = 1; col_start = 0; line_end = 1; col_end = 10;
  } in
  let id ordinal = { C.frontend = "test"; ordinal } in
  let ledger_id = id 0 and argument_id = id 1 in
  let contract = {
    C.frontend = "test";
    name = "BOOLEAN-TRANSITION";
    target = C.Midnight_zkir_v1;
    declarations = [
      { C.id = ledger_id; name = "CURRENT"; value_type = C.Boolean;
        storage = C.Public_ledger; initial_value = Some false; span };
      { C.id = argument_id; name = "PROPOSED"; value_type = C.Boolean;
        storage = C.Public_argument; initial_value = None; span };
    ];
    entries = [{
      C.id = id 2; name = "TRANSITION"; arguments = [argument_id];
      effects = [
        C.Write_public { target = ledger_id;
          value = C.Reference (argument_id, span); span };
        C.Return_unit span;
      ];
      result_type = C.Unit; span;
    }];
    span;
  } in
  match C.check contract with
  | Ok checked -> checked
  | Error _ -> failwith "test typed contract did not satisfy shared admission"

let get_field key json =
  match json with
  | `Assoc fields -> List.assoc key fields
  | _ -> failwith "expected JSON object"

let set_field key value json =
  match json with
  | `Assoc fields -> `Assoc ((key, value) :: List.remove_assoc key fields)
  | _ -> failwith "expected JSON object"

let contains_sub haystack needle =
  let lh = String.length haystack and ln = String.length needle in
  let rec go i =
    if i + ln > lh then false
    else if String.sub haystack i ln = needle then true
    else go (i + 1)
  in
  go 0

let () =
  let protocol =
    match Sys.getenv_opt "CABOL_PROTOCOL_FIXTURE" with
    | Some path -> path
    | None -> failwith "CABOL_PROTOCOL_FIXTURE not set by dune action"
  in
  let dir = Filename.temp_file "cabol-sigalrm-frontend-" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o700;
  Fun.protect
    ~finally:(fun () ->
      let rec remove path =
        if (Unix.lstat path).Unix.st_kind = Unix.S_DIR then (
          Array.iter (fun name -> remove (Filename.concat path name))
            (Sys.readdir path);
          Unix.rmdir path)
        else Unix.unlink path
      in
      remove dir)
    (fun () ->
      (* Fake installed zkir 2.1.0 tool (keygen writes prover/verifier
         keys to $3/$4), mirroring the lifecycle support fixture. *)
      let tool_path = Filename.concat dir "zkir-fake" in
      write_file tool_path
        "#!/bin/sh\n\
         if [ \"$1\" = --version ]; then printf 'midnight-zkir 2.1.0\\n'; exit 0; fi\n\
         printf 'midnight:prover-key[v7](ir-source[v2]):fake-test-payload' > \"$3\"\n\
         printf 'midnight:verifier-key[v6]:fake-test-payload' > \"$4\"\n";
      Unix.chmod tool_path 0o700;
      let profile_json =
        Yojson.Safe.from_string (read_file protocol) |> get_field "profile"
      in
      let zkir_json =
        get_field "zkir" profile_json
        |> set_field "path" (`String tool_path)
        |> set_field "sha256"
             (`String (Cabol_common.Sha256.hex_string (read_file tool_path)))
      in
      let profile_path = Filename.concat dir "profile.json" in
      write_file profile_path
        (Yojson.Safe.to_string (set_field "zkir" zkir_json profile_json));
      let source_path = Filename.concat dir "source.cbl" in
      write_file source_path "source";
      let bundle_dir = Filename.concat dir "bundle" in
      let stdout_path = Filename.concat dir "stdout.txt" in
      let stderr_path = Filename.concat dir "stderr.txt" in
      let status =
        let out_channel = open_out_bin stdout_path in
        let err_channel = open_out_bin stderr_path in
        let saved_stdout = Unix.dup Unix.stdout in
        let saved_stderr = Unix.dup Unix.stderr in
        Fun.protect
          ~finally:(fun () ->
            flush stdout;
            flush stderr;
            Unix.dup2 saved_stdout Unix.stdout;
            Unix.dup2 saved_stderr Unix.stderr;
            Unix.close saved_stdout;
            Unix.close saved_stderr;
            close_out_noerr out_channel;
            close_out_noerr err_channel)
          (fun () ->
            Unix.dup2 (Unix.descr_of_out_channel out_channel) Unix.stdout;
            Unix.dup2 (Unix.descr_of_out_channel err_channel) Unix.stderr;
            Cabol_midnight_frontend.Frontend_cli.run
              ~check_source:(fun ~filename:_ ~source:_ -> Ok (valid_checked ()))
              [ "compile"; source_path; "-o"; bundle_dir;
                "--profile"; profile_path; "--state-dir";
                Filename.concat dir "state"; "--json" ])
      in
      let stdout_text = read_file stdout_path in
      let stderr_text = read_file stderr_path in
      check (status = 0)
        (Printf.sprintf
           "frontend compile with fake tool did not succeed (status=%d)\n            stdout=%s\nstderr=%s"
           status stdout_text stderr_text);
      check (contains_sub stderr_text "Tool started")
        "compile diagnostic was not forwarded to stderr";
      let report = Yojson.Safe.from_string stdout_text in
      (match get_field "warnings" report with
       | `List warnings ->
           check
             (List.exists
                (function
                  | `String text -> contains_sub text "Tool started"
                  | _ -> false)
                warnings)
             "compile diagnostic was not collected into JSON warnings"
       | _ -> failwith "JSON report warnings field is not a list");
      print_endline
        "frontend compile forwards diagnostics to stderr and JSON warnings")
