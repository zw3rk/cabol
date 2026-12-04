open Direct_toolchain
let ok = function Ok x -> x | Error e -> failwith (e.code ^ ": " ^ e.detail)
let bad code = function Error e when e.code = code -> () | Error e -> failwith ("wrong error: " ^ e.code) | Ok _ -> failwith ("expected " ^ code)
let profile_json = Yojson.Safe.from_file "../fixtures/protocol-v1.json" |> Yojson.Safe.Util.member "profile"
let set k v = function `Assoc xs -> `Assoc ((k,v)::List.remove_assoc k xs) | _ -> assert false
let write path content = let ch = open_out_bin path in output_string ch content; close_out ch
let () =
  let p = ok (profile_of_json profile_json) in
  bad "profile-invalid" (profile_of_json (set "version" (`Int 2) profile_json));
  bad "profile-incompatible" (profile_of_json (set "irMinor" (`Int 1) profile_json));
  let runtime = Yojson.Safe.Util.member "runtime" profile_json |> set "proofServer" (`String "9.9.9") in
  bad "profile-incompatible" (profile_of_json (set "runtime" runtime profile_json));
  let dir = Filename.temp_file "toolchain ; " "" in Sys.remove dir; Unix.mkdir dir 0o700;
  Fun.protect ~finally:(fun () -> Array.iter (fun n -> Sys.remove (Filename.concat dir n)) (Sys.readdir dir); Unix.rmdir dir) (fun () ->
      let tool = Filename.concat dir "zkir $(literal)" in
      write tool "#!/bin/sh\nprintf 'midnight-zkir 2.1.0\\n'\n"; Unix.chmod tool 0o700;
      let digest = ok (file_sha256 tool) in
      let installed = {zkir_path=tool; zkir_sha256=digest} in
      let r = ok (resolve ~installed p) in ignore(ok (validate_tool r));
      let profile_tool = Yojson.Safe.Util.member "zkir" profile_json |> set "path" (`String tool) |> set "sha256" (`String digest) in
      let pinned = ok (profile_of_json (set "zkir" profile_tool profile_json)) in
      let bad_env = {empty_overrides with tool_path=Some "/missing-env";tool_sha256=Some (String.make 64 '0')} in
      ignore(ok(resolve ~environment:bad_env pinned |> fun r -> Result.bind r validate_tool));
      let missing = {empty_overrides with tool_path=Some "/missing-cli"} in
      bad "tool-unavailable" (resolve ~cli:missing ~installed pinned |> fun r -> Result.bind r validate_tool);
      bad "configuration-invalid" (resolve ~cli:{empty_overrides with tool_sha256=Some "bad"} ~installed pinned);
      let metadata = `Assoc ["format",`String "cabol-midnight-installed-tools";"version",`Int 1;"path",`String tool;"sha256",`String digest] in
      ignore(ok(installed_tools_of_json metadata));
      bad "profile-invalid" (installed_tools_of_json(set "version" (`Int 2) metadata));
      let env = {empty_overrides with tool_path=Some "/missing-environment"} in
      bad "tool-unavailable" (resolve ~environment:env ~installed p |> fun r -> Result.bind r validate_tool);
      let cli = {empty_overrides with tool_path=Some tool} in
      ignore(ok (resolve ~cli ~environment:env ~installed p |> fun r -> Result.bind r validate_tool));
      let cli = {empty_overrides with tool_path=Some ""} in bad "configuration-invalid" (resolve ~cli ~installed p);
      let cli = {empty_overrides with tool_sha256=Some (String.make 64 '0')} in
      bad "tool-digest-mismatch" (resolve ~cli ~installed p |> fun r -> Result.bind r validate_tool);
      bad "tool-pin-missing" (resolve p);
      let cli = {empty_overrides with serializer_revision=Some "bad"} in bad "serializer-pin-invalid" (resolve ~cli ~installed p);
      write tool "#!/bin/sh\nprintf 'midnight-zkir 2.2.0\\n'\n";
      let installed = {zkir_path=tool; zkir_sha256=ok(file_sha256 tool)} in
      bad "tool-version-mismatch" (resolve ~installed p |> fun r -> Result.bind r validate_tool);
      let bad_revision = Yojson.Safe.Util.member "serializer" profile_json |> set "revision" (`String "bad") in
      bad "serializer-pin-invalid" (profile_of_json(set "serializer" bad_revision profile_json));
      let marker = Filename.concat dir "late-child" in
      write tool ("#!/bin/sh\n(sleep 1; touch '" ^ marker ^ "') &\nsleep 10\n");
      let result = ok (run ~timeout_seconds:0.1 ~executable:tool ~args:[] ()) in
      assert(result.status = Timed_out);
      ignore(Unix.select [] [] [] 1.2); assert(not (Sys.file_exists marker));
      (* Parent interruption must also terminate owned descendants. *)
      let parent = Unix.getpid () in
      let sender = Unix.fork () in
      if sender=0 then (ignore(Unix.select [] [] [] 0.1); Unix.kill parent Sys.sigterm; Unix._exit 0);
      let interrupted = ok(run ~timeout_seconds:3. ~executable:tool ~args:[] ()) in
      ignore(Unix.waitpid [] sender);
      assert(interrupted.status=Interrupted Sys.sigterm);
      ignore(Unix.select [] [] [] 1.2); assert(not(Sys.file_exists marker));
      (* A successful parent may not abandon background jobs either. *)
      write tool ("#!/bin/sh\n(sleep 1; touch '" ^ marker ^ "') &\nexit 0\n");
      let completed = ok(run ~timeout_seconds:3. ~executable:tool ~args:[] ()) in
      assert(completed.status=Exited 0);
      ignore(Unix.select [] [] [] 1.2); assert(not(Sys.file_exists marker));
      let result = ok (run ~timeout_seconds:2. ~executable:"/bin/echo" ~args:["$(touch forbidden); secret=sentinel"] ()) in
      assert(result.status = Exited 0); assert(result.stdout.bytes > 0);
      let failure = ok(run ~timeout_seconds:2. ~executable:"/bin/sh" ~args:["-c";"echo sentinel >&2; exit 7"] ()) in
      assert(failure.status=Exited 7); assert(failure.stderr.bytes=9);
      let flood = ok(run ~timeout_seconds:2. ~executable:"/bin/sh" ~args:["-c";"while :; do printf 'sentinel-secret-sentinel-secret-sentinel-secret-sentinel-secret\\n'; done"] ()) in
      assert(flood.status=Output_limit);
      let payload = "{\"value\":\"" ^ String.make 200000 'x' ^ "\"}" in
      let events = ref [] in
      let transport,output = ok(run_capture ~on_diagnostic:(fun e -> events:=e::!events)
                                  ~stdin:payload ~environment:[|"CABOL_TRANSPORT_TEST=present";"PATH=/usr/bin:/bin"|]
                                  ~timeout_seconds:3. ~executable:"/bin/sh"
                                  ~args:["-c";"test \"$CABOL_TRANSPORT_TEST\" = present || exit 1; head -c 100000 /dev/zero >&2; cat"] ()) in
      assert(transport.status=Exited 0); assert(output=payload); assert(transport.stderr.bytes=100000);
      assert(List.mem "Tool started" !events && List.mem "Tool completed" !events);
      (* Missing executable and invalid arguments never reach a shell. *)
      bad "tool-unavailable" (run ~timeout_seconds:2. ~executable:"/missing-tool" ~args:[] ());
      bad "configuration-invalid" (run ~timeout_seconds:2. ~executable:"/bin/echo" ~args:["bad\000argument"] ());
      assert(not (String.contains result.diagnostic '='));
      bad "configuration-invalid" (run ~timeout_seconds:0. ~executable:tool ~args:[] ());
      print_endline "toolchain positive/negative tests passed");
  (* Optional real-tool gate: the caller supplies an installed tools manifest. *)
  match Sys.getenv_opt "CABOL_TEST_INSTALLED_TOOLS" with
  | None -> ()
  | Some path ->
    let installed = ok(installed_tools_of_json(Yojson.Safe.from_file path)) in
    let p = ok(profile_of_json profile_json) in
    let r = ok(resolve ~installed p) in
    let identity = ok(validate_tool r) in
    let result = ok(run_zkir r ~args:["--help"] ()) in
    assert(result.status=Exited 0);
    Printf.printf "real ZKIR identity passed: %s %s\n" identity.version identity.sha256

