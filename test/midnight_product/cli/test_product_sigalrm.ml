(* R2 (0.9.3 Lane C) + R1-D3 fold-in: SIGALRM/toolchain diagnostic
   forwarding through the uniform frontend.

   Three parts:
   1. Success forwarding: [Frontend_cli.run] compile passes
      [~on_diagnostic] to [Product_service.compile], so the toolchain
      progress diagnostic reaches BOTH stderr and the JSON report's
      [warnings] field.
   2. Actual SIGALRM deadline (negative): with [--timeout 1] and a
      fake zkir tool that writes valid prover/verifier keys then
      sleeps, the compile deadline fires pre-commit. Frontend_cli
      must preserve the real failure ([compile-timeout] /
      "Native compilation deadline exceeded") instead of collapsing
      it to a bare generic ENVIRONMENT error, and must still report
      the collected diagnostics in JSON [warnings] (and stderr).
   3. Post-commit SIGALRM (mirrors the lifecycle seam test in
      test/midnight_product/lifecycle/test_lifecycle.ml): a deadline
      delivered only when the publication mask is restored, after
      the atomic rename committed, succeeds with the exact
      success-with-diagnostic text. The public compile route cannot
      land a signal deterministically inside the rename window, so
      this part drives [Direct_lifecycle.with_publication_signals_
      blocked] directly, wiring [~on_diagnostic] exactly as
      Frontend_cli does (stderr + collected warnings), and asserts
      the real diagnostic text in both. *)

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

let string_field key json =
  match get_field key json with
  | `String text -> text
  | _ -> failwith ("expected string field " ^ key)

let contains_sub haystack needle =
  let lh = String.length haystack and ln = String.length needle in
  let rec go i =
    if i + ln > lh then false
    else if String.sub haystack i ln = needle then true
    else go (i + 1)
  in
  go 0

let warnings_contain report needle =
  match get_field "warnings" report with
  | `List warnings ->
      List.exists
        (function `String text -> contains_sub text needle | _ -> false)
        warnings
  | _ -> false

let captured dir label thunk =
  let stdout_path = Filename.concat dir (label ^ "-stdout.txt") in
  let stderr_path = Filename.concat dir (label ^ "-stderr.txt") in
  let out_channel = open_out_bin stdout_path in
  let err_channel = open_out_bin stderr_path in
  let saved_stdout = Unix.dup Unix.stdout in
  let saved_stderr = Unix.dup Unix.stderr in
  let result =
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
        thunk ())
  in
  (result, read_file stdout_path, read_file stderr_path)

exception Test_deadline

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
      let source_path = Filename.concat dir "source.cbl" in
      write_file source_path "source";
      (* Run one fake-tool compile through the public frontend route. *)
      let compile_with_tool label tool_text extra_args =
        let tool_path = Filename.concat dir (label ^ "-zkir-fake") in
        write_file tool_path tool_text;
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
        let profile_path = Filename.concat dir (label ^ "-profile.json") in
        write_file profile_path
          (Yojson.Safe.to_string (set_field "zkir" zkir_json profile_json));
        captured dir label (fun () ->
          Cabol_midnight_frontend.Frontend_cli.run
            ~check_source:(fun ~filename:_ ~source:_ -> Ok (valid_checked ()))
            ([ "compile"; source_path; "-o";
               Filename.concat dir (label ^ "-bundle");
               "--profile"; profile_path; "--state-dir";
               Filename.concat dir (label ^ "-state") ]
             @ extra_args @ [ "--json" ]))
      in
      (* Part 1: success forwarding. *)
      let instant_tool =
        "#!/bin/sh\n\
         if [ \"$1\" = --version ]; then printf 'midnight-zkir 2.1.0\\n'; exit 0; fi\n\
         printf 'midnight:prover-key[v7](ir-source[v2]):fake-test-payload' > \"$3\"\n\
         printf 'midnight:verifier-key[v6]:fake-test-payload' > \"$4\"\n"
      in
      let status, stdout_text, stderr_text =
        compile_with_tool "ok" instant_tool []
      in
      check (status = 0)
        (Printf.sprintf
           "frontend compile with fake tool did not succeed (status=%d)\nstdout=%s\nstderr=%s"
           status stdout_text stderr_text);
      check (contains_sub stderr_text "Tool started")
        "compile diagnostic was not forwarded to stderr";
      let report = Yojson.Safe.from_string stdout_text in
      check (warnings_contain report "Tool started")
        "compile diagnostic was not collected into JSON warnings";
      print_endline
        "frontend compile forwards diagnostics to stderr and JSON warnings";
      (* Part 2: actual pre-commit SIGALRM deadline via --timeout 1.
         The tool commits valid key outputs, then sleeps past the
         1-second compile deadline. *)
      let sleeping_tool =
        "#!/bin/sh\n\
         if [ \"$1\" = --version ]; then printf 'midnight-zkir 2.1.0\\n'; exit 0; fi\n\
         printf 'midnight:prover-key[v7](ir-source[v2]):fake-test-payload' > \"$3\"\n\
         printf 'midnight:verifier-key[v6]:fake-test-payload' > \"$4\"\n\
         sleep 3\n"
      in
      let status, stdout_text, stderr_text =
        compile_with_tool "sigalrm" sleeping_tool [ "--timeout"; "1" ]
      in
      check (status <> 0)
        (Printf.sprintf
           "sleeping-tool compile unexpectedly succeeded (status=%d)\nstdout=%s\nstderr=%s"
           status stdout_text stderr_text);
      check (contains_sub stderr_text "Tool started")
        "deadline compile diagnostic was not forwarded to stderr";
      let report = Yojson.Safe.from_string stdout_text in
      let error_code = string_field "code" (get_field "error" report) in
      let error_message =
        string_field "message" (get_field "error" report)
      in
      check (error_code = "compile-timeout")
        (Printf.sprintf
           "compile deadline code was not preserved (got %s)\nstdout=%s"
           error_code stdout_text);
      check (contains_sub error_message "Native compilation deadline exceeded")
        (Printf.sprintf
           "compile deadline detail was not preserved (got %s)\nstdout=%s"
           error_message stdout_text);
      check (error_message <> "Runtime environment unavailable")
        "compile failure collapsed to generic ENVIRONMENT message";
      check (warnings_contain report "Tool started")
        "deadline compile diagnostics were dropped from JSON warnings";
      check
        (not (Sys.file_exists (Filename.concat dir "sigalrm-bundle")))
        "pre-commit deadline published a bundle";
      print_endline
        "frontend compile preserves SIGALRM deadline detail and reports warnings on error";
      (* Part 3: post-commit SIGALRM at the publication seam,
         mirroring test_lifecycle. The on_diagnostic wiring below is
         Frontend_cli's: forward to stderr AND collect as warnings. *)
      let sub = Filename.concat dir "postcommit" in
      Unix.mkdir sub 0o700;
      let old = Filename.concat sub "old"
      and fresh = Filename.concat sub "fresh" in
      let destination = Filename.concat sub "bundle"
      and link = Filename.concat sub "publish" in
      Unix.mkdir old 0o700;
      write_file (Filename.concat old "marker") "old";
      Unix.mkdir fresh 0o700;
      write_file (Filename.concat fresh "marker") "new";
      Unix.symlink "old" destination;
      Unix.symlink "fresh" link;
      let published = ref false and delivered = ref false in
      let diagnostics : string list ref = ref [] in
      let expected =
        "compile deadline fired after atomic publication; bundle already \
         committed, reporting success with diagnostic"
      in
      let previous_mask = Unix.sigprocmask Unix.SIG_UNBLOCK [ Sys.sigalrm ] in
      let before = Unix.sigprocmask Unix.SIG_BLOCK [] in
      let handler =
        Sys.signal Sys.sigalrm
          (Sys.Signal_handle (fun _ ->
               delivered := true;
               raise Test_deadline))
      in
      let value, stdout_text, stderr_text =
        captured dir "postcommit" (fun () ->
          Fun.protect
            ~finally:(fun () ->
              ignore (Sys.signal Sys.sigalrm handler);
              ignore (Unix.sigprocmask Unix.SIG_SETMASK previous_mask))
            (fun () ->
              Cabol_midnight.Direct_lifecycle.with_publication_signals_blocked
                ~on_diagnostic:(fun text ->
                  Printf.eprintf "%s\n%!" text;
                  diagnostics := text :: !diagnostics)
                ~is_committed:(fun () -> !published)
                (fun () ->
                  Unix.rename link destination;
                  Unix.kill (Unix.getpid ()) Sys.sigalrm;
                  Gc.minor ();
                  check (not !delivered)
                    "post-commit: deadline delivered inside publication section";
                  published := true;
                  "committed-value")))
      in
      check (value = "committed-value")
        "post-commit deadline did not propagate the committed value";
      check !delivered "post-commit: deadline signal was lost";
      check (read_file (Filename.concat destination "marker") = "new")
        "post-commit deadline changed the published generation";
      check (contains_sub stderr_text expected)
        (Printf.sprintf
           "post-commit SIGALRM diagnostic missing from stderr\nstdout=%s\nstderr=%s"
           stdout_text stderr_text);
      check
        (List.exists (fun text -> contains_sub text expected) !diagnostics)
        "post-commit SIGALRM diagnostic missing from collected warnings";
      check (Unix.sigprocmask Unix.SIG_BLOCK [] = before)
        "post-commit deadline changed caller signal mask";
      print_endline
        "post-commit SIGALRM succeeds with diagnostic in stderr and warnings")
