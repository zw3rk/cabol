let process_group () =
  Cabol_common.Secure_os.(or_raise (process_group ()))

let session_id () =
  Cabol_common.Secure_os.(or_raise (session_id ()))

let find_after flag =
  let rec loop index =
    if index + 1 >= Array.length Sys.argv then None
    else if String.equal Sys.argv.(index) flag then Some Sys.argv.(index + 1)
    else loop (index + 1)
  in
  loop 1

let read_file path =
  let channel = open_in_bin path in
  Fun.protect ~finally:(fun () -> close_in channel) (fun () ->
      really_input_string channel (in_channel_length channel))

let write_file path contents =
  let channel = open_out_bin path in
  Fun.protect ~finally:(fun () -> close_out channel) (fun () ->
      output_string channel contents)

let write_repeated channel character count =
  let chunk = Bytes.make 4096 character in
  let rec loop remaining =
    if remaining > 0 then begin
      let amount = min remaining (Bytes.length chunk) in
      output channel chunk 0 amount;
      flush channel;
      loop (remaining - amount)
    end
  in
  loop count

let sleep_seconds seconds =
  let rec loop remaining =
    if remaining > 0.0 then
      let started = Unix.gettimeofday () in
      try ignore (Unix.select [] [] [] remaining) with
      | Unix.Unix_error (Unix.EINTR, _, _) ->
          loop (remaining -. (Unix.gettimeofday () -. started))
  in
  loop seconds

(* Harness wait (lane 66): 8-way barrier rendezvous. A longer deadline cannot
   hide a defect: a broken barrier still misses the count and exits 98. *)
let wait_for_count directory expected =
  let deadline = Unix.gettimeofday () +. 30.0 in
  let rec loop () =
    let count = Array.length (Sys.readdir directory) in
    if count >= expected then ()
    else if Unix.gettimeofday () >= deadline then Unix._exit 98
    else begin sleep_seconds 0.05; loop () end
  in
  loop ()

let create_outputs () =
  Option.iter (fun path -> write_file path "(program 1.1.0 (con unit))\n")
    (find_after "--out");
  Option.iter (fun path -> write_file path "{\"version\":1}\n")
    (find_after "--map")

let create_publication_outputs () =
  [ "--pretty", "(program 1.1.0 (con unit ()))";
    "--compact", "(program 1.1.0(con unit()))";
    "--source-map", {|{"version":3,"sources":["valid.pascard"]}|};
    "--fingerprint", "fingerprint-v1";
    "--blueprint", "blueprint-v1" ]
  |> List.iter (fun (flag, contents) ->
         Option.iter (fun path -> write_file path contents) (find_after flag))

let words value =
  value |> String.trim |> String.split_on_char ' '
  |> List.filter (fun word -> not (String.equal word ""))

let int value = try int_of_string value with Failure _ -> Unix._exit 97

let run command =
  match words command with
  | ["success"] ->
      output_char stdout '\000';
      output_char stdout '\255';
      flush stdout;
      create_outputs ();
      0
  | ["one-output"] ->
      Option.iter
        (fun path -> write_file path "(program 1.1.0 (con unit))\n")
        (find_after "--out");
      0
  | ["publish"] -> create_publication_outputs (); 0
  | ["publish-exit"; status] -> create_publication_outputs (); int status
  | ["exit"; status] ->
      output_string stdout "misleading-success\n";
      flush stdout;
      int status
  | ["family-diag"] ->
      (* Empty stdout + one LF-terminated cabol.family.diagnostic/v1 line. *)
      output_string stderr
        {|{"schema":"cabol.family.diagnostic/v1","code":"PASC-E1001","span":{"line_start":1,"column_start":1,"line_end":1,"column_end":7}}|};
      output_char stderr '\n';
      flush stderr;
      2
  | ["family-diag-stdout"] ->
      output_string stdout "noise\n";
      flush stdout;
      output_string stderr
        {|{"schema":"cabol.family.diagnostic/v1","code":"PASC-E1001","span":{"line_start":1,"column_start":1,"line_end":1,"column_end":7}}|};
      output_char stderr '\n';
      flush stderr;
      2
  | ["family-diag-bad-json"] ->
      output_string stderr "{not-json\n";
      flush stderr;
      2
  | ["raw"] ->
      output_char stdout '\000';
      output_char stdout '\255';
      output_char stderr '\254';
      flush stdout;
      flush stderr;
      0
  | ["emit-stdout"; count] -> write_repeated stdout 'o' (int count); 0
  | ["emit-stderr"; count] -> write_repeated stderr 'e' (int count); 0
  | ["emit-both"; left; right] ->
      write_repeated stdout 'o' (int left);
      write_repeated stderr 'e' (int right);
      0
  | ["sleep"; milliseconds] ->
      sleep_seconds (float (int milliseconds) /. 1000.0);
      0
  | ["hold"; pid_path; mode] ->
      write_file pid_path (string_of_int (Unix.getpid ()));
      if String.equal mode "ignore" then
        ignore (Sys.set_signal Sys.sigterm Sys.Signal_ignore)
      else
        ignore (Sys.set_signal Sys.sigterm
                  (Sys.Signal_handle (fun _ -> Unix._exit 0)));
      while true do sleep_seconds 1.0 done
  | ["grandchild"; pid_path] ->
      write_file pid_path (string_of_int (Unix.getpid ()));
      (match Unix.fork () with
       | 0 -> while true do sleep_seconds 1.0 done
       | _ -> 0)
  | ["barrier"; directory; count; name] ->
      write_file (Filename.concat directory name) "ready";
      wait_for_count directory (int count);
      0
  | ["argv"] ->
      Array.iteri (fun index token ->
          if index > 0 then output_char stdout '\000';
          output_string stdout token) Sys.argv;
      flush stdout;
      0
  | ["require-cwd-file"; expected_path] ->
      if String.equal (Unix.getcwd ()) (read_file expected_path) then begin
        create_outputs ();
        output_string stdout "cwd-accepted";
        flush stdout;
        0
      end else begin
        output_string stderr "cwd-rejected";
        flush stderr;
        1
      end
  | ["cwd"] -> output_string stdout (Unix.getcwd ()); flush stdout; 0
  | ["stdin-eof"] ->
      let buffer = Bytes.create 1 in
      let count = Unix.read Unix.stdin buffer 0 1 in
      output_string stdout (string_of_int count);
      flush stdout;
      0
  | ["identity"] ->
      Printf.fprintf stdout "%d %d %d" (Unix.getpid ()) (process_group ()) (session_id ());
      flush stdout;
      0
  | ["self-term"] ->
      Unix.kill (Unix.getpid ()) Sys.sigterm;
      sleep_seconds 1.0;
      94
  | ["unexpected"] ->
      let route = find_after "--out" |> Option.get |> Filename.dirname in
      write_file (Filename.concat route "undeclared.tmp") "residue";
      0
  | ["symlink-output"] ->
      let path = find_after "--out" |> Option.get in
      Unix.symlink "/dev/null" path;
      0
  | _ -> 96

let () =
  match find_after "--source" with
  | None -> Unix._exit 95
  | Some source -> Unix._exit (run (read_file source))
