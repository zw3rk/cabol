open OUnit2

module Profiles = Test_profiles
module D1 = Profiles.Driver
module D2 = Driver_d2_core_testable.Make (Profiles.D1)

let process_group () =
  Cabol_common.Secure_os.(or_raise (process_group ()))

let counter = ref 0

let fresh_temp () =
  incr counter;
  let marker = Filename.temp_file (Printf.sprintf "cabol-d2-%d-" !counter) ".tmp" in
  Sys.remove marker;
  Unix.mkdir marker 0o700;
  Unix.realpath marker

let rec remove_tree path =
  try
    match (Unix.lstat path).Unix.st_kind with
    | Unix.S_DIR ->
        let directory = Unix.opendir path in
        let names =
          Fun.protect ~finally:(fun () -> Unix.closedir directory) (fun () ->
              let rec loop names =
                try
                  let name = Unix.readdir directory in
                  if String.equal name "." || String.equal name ".." then loop names
                  else loop (name :: names)
                with End_of_file -> names
              in
              loop [])
        in
        List.iter (fun name -> remove_tree (Filename.concat path name)) names;
        Unix.rmdir path
    | _ -> Unix.unlink path
  with Unix.Unix_error (Unix.ENOENT, _, _) -> ()

let with_temp action =
  let root = fresh_temp () in
  Fun.protect ~finally:(fun () -> remove_tree root) (fun () -> action root)

let mkdir path = Unix.mkdir path 0o700

let write ?(mode=0o600) path value =
  let channel = open_out_bin path in
  Fun.protect ~finally:(fun () -> close_out channel)
    (fun () -> output_string channel value);
  Unix.chmod path mode

let copy_executable source destination =
  let input_channel = open_in_bin source in
  let output_channel = open_out_bin destination in
  Fun.protect
    ~finally:(fun () -> close_in_noerr input_channel; close_out_noerr output_channel)
    (fun () ->
      let buffer = Bytes.create 65536 in
      let rec loop () =
        match input input_channel buffer 0 (Bytes.length buffer) with
        | 0 -> ()
        | count -> output output_channel buffer 0 count; loop ()
      in
      loop ());
  Unix.chmod destination 0o700

let manifest records =
  let tokens = "cabol.family.driver-manifest" :: "1"
               :: string_of_int (List.length records) :: List.concat records in
  String.concat "\000" tokens ^ "\000"

let discover id basis path suffix = ["discover-root"; id; basis; path; suffix]
let case id class_name root path = ["case"; id; class_name; root; path]
let route id case_id profile = ["route"; id; case_id; profile]

type fixture = {
  root : string;
  discover : string;
  artifacts : string;
  bin : string;
  manifest_path : string;
}

let helper_path () =
  let path = Filename.concat (Filename.dirname Sys.executable_name) "d2_helper.exe" in
  Unix.realpath path

let fixture root =
  let make leaf = let path = Filename.concat root leaf in mkdir path; path in
  let discover = make "discover" and artifacts = make "artifacts"
  and bin = make "bin" in
  let tool = Filename.concat bin "tool" in
  let helper = helper_path () in
  copy_executable helper tool;
  { root; discover; artifacts; bin; manifest_path=Filename.concat root "manifest.bin" }

let prepare ?(profile="test.compile") fixture specifications =
  let cases = ref [] and routes = ref [] in
  List.iteri (fun index (name, command) ->
      let case_id = Printf.sprintf "c%03d" index in
      let route_id = Printf.sprintf "r%03d" index in
      write (Filename.concat fixture.discover name) command;
      cases := !cases @ [case case_id "positive" "sources" name];
      routes := !routes @ [route route_id case_id profile])
    specifications;
  let records = discover "sources" "cwd-relative" "discover" ".pascard"
                :: (!cases @ !routes) in
  write fixture.manifest_path (manifest records);
  match D1.prepare_internal ~cwd:fixture.root ~path_value:"bin"
          ~manifest_path:"manifest.bin" ~artifact_parent:"artifacts" () with
  | Ok plan -> plan
  | Error value ->
      assert_failure (D1.error_code value ^ ": " ^ D1.error_message value)

(* Load-robust budgets (lane 66): wall/grace/settle are backstops the fast
   helper children must never hit, not asserted behaviour. wall 1.0s fired
   spuriously under host load (route-timeout instead of the asserted code);
   30s keeps passing runs fast (the driver returns on completion). grace and
   settle only bound TERM->KILL escalation inside driver cleanup; the asserted
   end state (group gone, root removed) is unchanged. descendant stays 0.03:
   the descendant-outlives-child child is infinitely slow so it always fires. *)
let policy ?(wall=30.0) ?(cap=4096) ?(grace=0.5) ?(settle=5.0)
    ?(descendant=0.03) () =
  { Driver_d2_core_testable.wall_seconds=wall;
    output_bytes=cap;
    term_grace_seconds=grace;
    group_settle_seconds=settle;
    descendant_settle_seconds=descendant }

let assert_error_at expected_code expected_location = function
  | Ok _ -> assert_failure ("expected error " ^ expected_code)
  | Error value ->
      assert_equal ~msg:(D2.error_message value) ~printer:Fun.id
        expected_code (D2.error_code value);
      assert_equal ~msg:(D2.error_message value) ~printer:Fun.id
        expected_location (D2.error_location value)

let get_ok = function
  | Ok value -> value
  | Error value -> assert_failure (D2.error_code value ^ ": " ^ D2.error_message value)

let only_observation run = List.hd (D2.Run.observations run)
let only_snapshot_observation snapshot =
  List.hd (D2.Snapshot.observations snapshot)

let assert_group_absent pid =
  try
    Unix.kill (-pid) 0;
    assert_failure (Printf.sprintf "process group %d still exists" pid)
  with Unix.Unix_error (Unix.ESRCH, _, _) -> ()

(* Harness wait (lane 66): the test polls for a file the child writes
   (child.pid, artifact-root markers). A longer wait cannot hide a defect:
   a child that never writes still fails, just later. 30s up / 50ms poll
   stays fast on passing runs and survives load average 10+. *)
let wait_for_file path =
  let deadline = Unix.gettimeofday () +. 30.0 in
  let rec loop () =
    if Sys.file_exists path then ()
    else if Unix.gettimeofday () >= deadline then
      assert_failure ("timed out waiting for " ^ path)
    else begin ignore (Unix.select [] [] [] 0.05); loop () end
  in
  loop ()

(* Harness wait (lane 66): poll until a process group is gone after SIGKILL.
   Slow delivery/reaping under load must not read as an escaped descendant;
   a truly escaped group is still present after 5s and still fails. *)
let wait_for_group_absent pid =
  let deadline = Unix.gettimeofday () +. 5.0 in
  let rec loop () =
    try
      Unix.kill (-pid) 0;
      if Unix.gettimeofday () >= deadline then
        assert_failure "spawned descendant escaped early supervisor cleanup"
      else begin ignore (Unix.select [] [] [] 0.05); loop () end
    with Unix.Unix_error (Unix.ESRCH, _, _) -> ()
  in
  loop ()

let read path =
  let channel = open_in_bin path in
  Fun.protect ~finally:(fun () -> close_in channel)
    (fun () -> really_input_string channel (in_channel_length channel))

let descriptor_count () = Array.length (Sys.readdir "/dev/fd")

let test_public_surface_exists _ =
  ignore Cabol_family_driver.Driver_d2.execute;
  ignore Cabol_family_driver.Driver_d2.Run.snapshot;
  ignore Cabol_family_driver.Driver_d2.Run.consume;
  ignore Cabol_family_driver.Driver_d2.Snapshot.observations;
  ignore Cabol_family_driver.Driver_d2.Snapshot.Output.sha256;
  ignore Cabol_family_driver.Driver_d2.normalized_exit;
  assert_bool "D2 facade is linked" true

let test_snapshot_opener_is_nonblocking_and_nofollow _ = with_temp @@ fun root ->
  let directory = Unix.openfile root [Unix.O_RDONLY] 0 in
  Fun.protect ~finally:(fun () -> Unix.close directory) (fun () ->
      let fifo = Filename.concat root "output.fifo" in
      Unix.mkfifo fifo 0o600;
      let started = Unix.gettimeofday () in
      let fifo_fd =
        Driver_d2_core_testable.open_regular_at_nofollow directory "output.fifo"
      in
      let elapsed = Unix.gettimeofday () -. started in
      Fun.protect ~finally:(fun () -> Unix.close fifo_fd) (fun () ->
          assert_equal Unix.S_FIFO (Unix.fstat fifo_fd).Unix.st_kind;
          assert_bool "FIFO open did not block" (elapsed < 5.0));
      let link = Filename.concat root "output.link" in
      Unix.symlink fifo link;
      match
        try
          let descriptor =
            Driver_d2_core_testable.open_regular_at_nofollow directory
              "output.link"
          in
          Unix.close descriptor;
          `Opened
        with Unix.Unix_error _ -> `Rejected
      with
      | `Rejected -> ()
      | `Opened -> assert_failure "snapshot opener followed a symlink")

let test_success_bytes_outputs_and_release _ = with_temp @@ fun root ->
  let fixture = fixture root in
  let plan = prepare fixture ["space ; $name.pascard", "success"] in
  let artifact_root = D1.artifact_root plan in
  let run = D2.execute_with ~policy:(policy ()) plan |> get_ok in
  let observation = only_observation run in
  assert_equal (D2.Exited 0) (D2.Observation.status observation);
  assert_equal D2.Success (D2.Observation.disposition observation);
  assert_equal (Bytes.of_string "\000\255") (D2.Observation.stdout observation);
  assert_equal (Bytes.create 0) (D2.Observation.stderr observation);
  let outputs = D2.Observation.outputs observation in
  assert_equal 2 (Array.length outputs);
  assert_equal Driver_d1_core_testable.Uplc (D2.Output.kind outputs.(0));
  assert_equal "(program 1.1.0 (con unit))\n" (read (D2.Output.path outputs.(0)));
  let copy = D2.Observation.stdout observation in
  Bytes.set copy 0 'x';
  assert_equal '\000' (Bytes.get (D2.Observation.stdout observation) 0);
  (match D2.Run.release run with Ok () -> () | Error value -> assert_failure (D2.error_message value));
  assert_bool "release removed the private root" (not (Sys.file_exists artifact_root));
  assert_error_at "run-already-released" "artifact-root" (D2.Run.release run)

let test_consume_snapshots_outputs_and_releases _ = with_temp @@ fun root ->
  let fixture = fixture root in
  let plan = prepare fixture ["case.pascard", "success"] in
  let artifact_root = D1.artifact_root plan in
  let run = D2.execute_with ~policy:(policy ()) plan |> get_ok in
  let original_outputs = only_observation run |> D2.Observation.outputs in
  let snapshot = D2.Run.consume run |> get_ok in
  assert_bool "consume removed the private root"
    (not (Sys.file_exists artifact_root));
  let observation = only_snapshot_observation snapshot in
  assert_equal (D2.Exited 0) (D2.Snapshot.Observation.status observation);
  assert_equal D2.Success (D2.Snapshot.Observation.disposition observation);
  assert_equal (Bytes.of_string "\000\255")
    (D2.Snapshot.Observation.stdout observation);
  let copied_stdout = D2.Snapshot.Observation.stdout observation in
  Bytes.set copied_stdout 0 'X';
  assert_equal (Bytes.of_string "\000\255")
    (D2.Snapshot.Observation.stdout observation);
  let outputs = D2.Snapshot.Observation.outputs observation in
  assert_equal 2 (Array.length outputs);
  assert_equal (D2.Output.path original_outputs.(0))
    (D2.Snapshot.Output.path outputs.(0));
  assert_equal (D2.Output.path original_outputs.(1))
    (D2.Snapshot.Output.path outputs.(1));
  assert_equal D2.Snapshot.Present (D2.Snapshot.Output.presence outputs.(0));
  assert_equal (Some "(program 1.1.0 (con unit))\n")
    (Option.map Bytes.to_string (D2.Snapshot.Output.bytes outputs.(0)));
  assert_equal (Some (String.length "(program 1.1.0 (con unit))\n"))
    (D2.Snapshot.Output.length outputs.(0));
  assert_equal
    (Some (Cabol_common.Sha256.hex_string "(program 1.1.0 (con unit))\n"))
    (Option.map Cabol_family_evidence.Sha256_hex.to_string
       (D2.Snapshot.Output.sha256 outputs.(0)));
  assert_equal Driver_d1_core_testable.Source_map
    (D2.Snapshot.Output.kind outputs.(1));
  assert_equal D2.Snapshot.Present (D2.Snapshot.Output.presence outputs.(1));
  assert_equal (Some "{\"version\":1}\n")
    (Option.map Bytes.to_string (D2.Snapshot.Output.bytes outputs.(1)));
  assert_equal (Some (String.length "{\"version\":1}\n"))
    (D2.Snapshot.Output.length outputs.(1));
  assert_equal
    (Some (Cabol_common.Sha256.hex_string "{\"version\":1}\n"))
    (Option.map Cabol_family_evidence.Sha256_hex.to_string
       (D2.Snapshot.Output.sha256 outputs.(1)));
  let copied = Option.get (D2.Snapshot.Output.bytes outputs.(0)) in
  Bytes.set copied 0 'X';
  assert_equal (Some "(program 1.1.0 (con unit))\n")
    (Option.map Bytes.to_string (D2.Snapshot.Output.bytes outputs.(0)));
  let copied_outputs = D2.Snapshot.Observation.outputs observation in
  copied_outputs.(0) <- copied_outputs.(1);
  assert_equal Driver_d1_core_testable.Uplc
    (D2.Snapshot.Output.kind
       (D2.Snapshot.Observation.outputs observation).(0));
  assert_error_at "run-already-released" "artifact-root"
    (D2.Run.release run);
  assert_error_at "run-already-released" "artifact-root"
    (D2.Run.consume run)

let test_snapshot_is_non_consuming_and_defensive _ = with_temp @@ fun root ->
  let fixture = fixture root in
  let plan = prepare fixture ["case.pascard", "success"] in
  let artifact_root = D1.artifact_root plan in
  let run = D2.execute_with ~policy:(policy ()) plan |> get_ok in
  let first = D2.Run.snapshot run |> get_ok in
  assert_bool "snapshot retained the private root" (Sys.file_exists artifact_root);
  let first_output =
    only_snapshot_observation first |> D2.Snapshot.Observation.outputs
    |> fun values -> values.(0)
  in
  let copied = Option.get (D2.Snapshot.Output.bytes first_output) in
  Bytes.set copied 0 'X';
  assert_equal (Some "(program 1.1.0 (con unit))\n")
    (Option.map Bytes.to_string (D2.Snapshot.Output.bytes first_output));
  let second = D2.Run.snapshot run |> get_ok in
  let second_output =
    only_snapshot_observation second |> D2.Snapshot.Observation.outputs
    |> fun values -> values.(0)
  in
  assert_equal (Some "(program 1.1.0 (con unit))\n")
    (Option.map Bytes.to_string (D2.Snapshot.Output.bytes second_output));
  ignore (D2.Run.consume run |> get_ok);
  assert_bool "consume removed the private root"
    (not (Sys.file_exists artifact_root));
  assert_error_at "run-already-released" "artifact-root" (D2.Run.snapshot run)

let test_consume_detects_mutation_after_public_snapshot _ =
  with_temp @@ fun root ->
  let fixture = fixture root in
  let plan = prepare fixture ["case.pascard", "success"] in
  let run = D2.execute_with ~policy:(policy ()) plan |> get_ok in
  ignore (D2.Run.snapshot run |> get_ok);
  let output =
    only_observation run |> D2.Observation.outputs |> fun values -> values.(0)
  in
  ignore (Unix.select [] [] [] 0.01);
  write (D2.Output.path output)
    (String.make (String.length "(program 1.1.0 (con unit))\n") 'z');
  assert_error_at "output-changed-before-release" "artifact-root"
    (D2.Run.consume run);
  assert_bool "changed output remains for inspection"
    (Sys.file_exists (D1.artifact_root plan))

let test_consume_preserves_missing_output_state _ = with_temp @@ fun root ->
  let fixture = fixture root in
  let plan = prepare fixture ["case.pascard", "exit 0"] in
  let run = D2.execute_with ~policy:(policy ()) plan |> get_ok in
  let snapshot = D2.Run.consume run |> get_ok in
  let outputs =
    only_snapshot_observation snapshot |> D2.Snapshot.Observation.outputs
  in
  assert_equal 2 (Array.length outputs);
  Array.iter
    (fun output ->
      assert_equal D2.Snapshot.Missing (D2.Snapshot.Output.presence output);
      assert_equal None (D2.Snapshot.Output.bytes output);
      assert_equal None (D2.Snapshot.Output.length output);
      assert_equal None (D2.Snapshot.Output.sha256 output))
    outputs

let test_consume_preserves_mixed_present_missing_state _ = with_temp @@ fun root ->
  let fixture = fixture root in
  let plan = prepare fixture ["case.pascard", "one-output"] in
  let run = D2.execute_with ~policy:(policy ()) plan |> get_ok in
  let outputs =
    D2.Run.consume run |> get_ok |> only_snapshot_observation
    |> D2.Snapshot.Observation.outputs
  in
  assert_equal 2 (Array.length outputs);
  assert_equal D2.Snapshot.Present (D2.Snapshot.Output.presence outputs.(0));
  assert_equal (Some "(program 1.1.0 (con unit))\n")
    (Option.map Bytes.to_string (D2.Snapshot.Output.bytes outputs.(0)));
  assert_equal D2.Snapshot.Missing (D2.Snapshot.Output.presence outputs.(1));
  assert_equal None (D2.Snapshot.Output.bytes outputs.(1));
  assert_equal None (D2.Snapshot.Output.length outputs.(1));
  assert_equal None (D2.Snapshot.Output.sha256 outputs.(1))

let consume_cap_case ~file_bytes ~total_bytes expected = with_temp @@ fun root ->
  let fixture = fixture root in
  let plan = prepare fixture ["case.pascard", "success"] in
  let artifact_root = D1.artifact_root plan in
  let run = D2.execute_with ~policy:(policy ()) plan |> get_ok in
  let outputs = only_observation run |> D2.Observation.outputs in
  (match expected,
         D2.Run.consume_with ~file_bytes ~total_bytes run with
  | `Pass, Ok _ ->
      assert_bool "successful consume removed root"
        (not (Sys.file_exists artifact_root))
  | `Pass, Error value -> assert_failure (D2.error_message value)
  | `File_limit, (Error _ as result) ->
      assert_error_at "snapshot-file-limit" (D2.Output.path outputs.(0)) result;
      assert_bool "file-cap failure released root"
        (not (Sys.file_exists artifact_root))
  | `Total_limit, (Error _ as result) ->
      assert_error_at "snapshot-total-limit" "artifact-root" result;
      assert_bool "total-cap failure released root"
        (not (Sys.file_exists artifact_root))
  | (`File_limit | `Total_limit), Ok _ ->
      assert_failure "snapshot cap unexpectedly passed");
  assert_error_at "run-already-released" "artifact-root"
    (D2.Run.consume run)

let test_consume_file_and_total_caps _ =
  let uplc = String.length "(program 1.1.0 (con unit))\n" in
  let map = String.length "{\"version\":1}\n" in
  consume_cap_case ~file_bytes:(max uplc map) ~total_bytes:(uplc + map) `Pass;
  consume_cap_case ~file_bytes:(uplc - 1) ~total_bytes:(uplc + map)
    `File_limit;
  consume_cap_case ~file_bytes:uplc ~total_bytes:(uplc + map - 1)
    `Total_limit

let test_consume_invalid_limits_do_not_consume_run _ = with_temp @@ fun root ->
  let fixture = fixture root in
  let plan = prepare fixture ["case.pascard", "success"] in
  let run = D2.execute_with ~policy:(policy ()) plan |> get_ok in
  assert_error_at "snapshot-invalid-limit" "snapshot"
    (D2.Run.consume_with ~file_bytes:(-1) ~total_bytes:64 run);
  ignore (D2.Run.consume run |> get_ok)

let test_consume_multi_route_order_and_combined_cap _ =
  let uplc = String.length "(program 1.1.0 (con unit))\n" in
  let map = String.length "{\"version\":1}\n" in
  let total = 2 * (uplc + map) in
  with_temp (fun root ->
      let fixture = fixture root in
      let plan = prepare fixture
          ["a.pascard", "success"; "b.pascard", "one-output"] in
      let run = D2.execute_with ~jobs:2 ~policy:(policy ()) plan |> get_ok in
      let original =
        D2.Run.observations run
        |> List.map (fun observation -> D2.Observation.outputs observation)
      in
      let observations =
        D2.Run.consume_with ~file_bytes:uplc
          ~total_bytes:(total - map) run
        |> get_ok |> D2.Snapshot.observations
      in
      let route_ids =
        List.map (fun observation ->
            D2.Snapshot.Observation.entry observation
            |> Profiles.D1.Entry.route_id) observations
      in
      assert_equal ["r000"; "r001"] route_ids;
      List.iter2
        (fun expected observation ->
          let outputs = D2.Snapshot.Observation.outputs observation in
          Array.iteri (fun index output ->
              assert_equal (D2.Output.path expected.(index))
                (D2.Snapshot.Output.path output)) outputs)
        original observations;
      let first =
        List.nth observations 0 |> D2.Snapshot.Observation.outputs
      and second =
        List.nth observations 1 |> D2.Snapshot.Observation.outputs
      in
      assert_equal [D2.Snapshot.Present; D2.Snapshot.Present]
        (Array.to_list first |> List.map D2.Snapshot.Output.presence);
      assert_equal [D2.Snapshot.Present; D2.Snapshot.Missing]
        (Array.to_list second |> List.map D2.Snapshot.Output.presence));
  let run_case total_bytes expected = with_temp @@ fun root ->
    let fixture = fixture root in
    let plan = prepare fixture
        ["a.pascard", "success"; "b.pascard", "success"] in
    let run = D2.execute_with ~jobs:2 ~policy:(policy ()) plan |> get_ok in
    match expected,
          D2.Run.consume_with ~file_bytes:uplc ~total_bytes run with
    | `Pass, Ok _ -> ()
    | `Pass, Error value -> assert_failure (D2.error_message value)
    | `Fail, (Error _ as result) ->
        assert_error_at "snapshot-total-limit" "artifact-root" result;
        assert_error_at "run-already-released" "artifact-root"
          (D2.Run.consume run)
    | `Fail, Ok _ -> assert_failure "multi-route cap unexpectedly passed"
  in
  run_case total `Pass;
  run_case (total - 1) `Fail

type snapshot_fault = Open | Stat | Read | Close

let test_snapshot_fault fault expected_code _ = with_temp @@ fun root ->
  let target = ref "" in
  let matches path = String.equal path !target in
  let hooks =
    { Driver_d2_core_testable.no_hooks with
      snapshot_open_failure=(fun path -> fault = Open && matches path);
      snapshot_stat_failure=(fun path -> fault = Stat && matches path);
      snapshot_read_failure=(fun path -> fault = Read && matches path);
      snapshot_close_failure=(fun path -> fault = Close && matches path) }
  in
  let fixture = fixture root in
  let plan = prepare fixture ["case.pascard", "success"] in
  let artifact_root = D1.artifact_root plan in
  let run = D2.execute_with ~hooks ~policy:(policy ()) plan |> get_ok in
  let output =
    only_observation run |> D2.Observation.outputs |> fun values -> values.(0)
  in
  target := D2.Output.path output;
  let before = descriptor_count () in
  assert_error_at expected_code !target (D2.Run.consume run);
  assert_equal ~msg:"snapshot fault leaked a descriptor" before
    (descriptor_count ());
  assert_bool "snapshot fault cleanup removed root"
    (not (Sys.file_exists artifact_root));
  assert_error_at "run-already-released" "artifact-root"
    (D2.Run.consume run)

let test_snapshot_open_stat_read_close_faults _ =
  test_snapshot_fault Open "snapshot-open-failed" ();
  test_snapshot_fault Stat "snapshot-stat-failed" ();
  test_snapshot_fault Read "snapshot-read-failed" ();
  test_snapshot_fault Close "snapshot-close-failed" ()

type snapshot_mutation = Short | Grow | Rewrite

let test_snapshot_mutation mutation _ = with_temp @@ fun root ->
  let target = ref "" in
  let fired = ref false in
  let original = "(program 1.1.0 (con unit))\n" in
  let hooks =
    { Driver_d2_core_testable.no_hooks with
      before_snapshot_read=(fun path ->
          if not !fired && String.equal path !target then begin
            fired := true;
            ignore (Unix.select [] [] [] 0.01);
            match mutation with
            | Short -> write path ""
            | Grow -> write path (original ^ "x")
            | Rewrite -> write path (String.make (String.length original) 'x')
          end) }
  in
  let fixture = fixture root in
  let plan = prepare fixture ["case.pascard", "success"] in
  let run = D2.execute_with ~hooks ~policy:(policy ()) plan |> get_ok in
  let output =
    only_observation run |> D2.Observation.outputs |> fun values -> values.(0)
  in
  target := D2.Output.path output;
  let before = descriptor_count () in
  assert_error_at "output-changed-during-snapshot" !target
    (D2.Run.snapshot_with ~file_bytes:4096 ~total_bytes:8192 run);
  assert_equal ~msg:"during-snapshot mutation leaked a descriptor" before
    (descriptor_count ())

let test_snapshot_detects_short_grow_and_rewrite _ =
  test_snapshot_mutation Short ();
  test_snapshot_mutation Grow ();
  test_snapshot_mutation Rewrite ()

let test_snapshot_fifo_race_does_not_block _ = with_temp @@ fun root ->
  let target = ref "" in
  let replaced = ref false in
  let hooks =
    { Driver_d2_core_testable.no_hooks with
      before_snapshot_open=(fun path ->
          if not !replaced && String.equal path !target then begin
            replaced := true;
            Unix.unlink path;
            Unix.mkfifo path 0o600
          end) }
  in
  let fixture = fixture root in
  let plan = prepare fixture ["case.pascard", "success"] in
  let run = D2.execute_with ~hooks ~policy:(policy ()) plan |> get_ok in
  let output =
    only_observation run |> D2.Observation.outputs |> fun values -> values.(0)
  in
  target := D2.Output.path output;
  let started = Unix.gettimeofday () in
  assert_error_at "output-changed-before-snapshot" !target
    (D2.Run.snapshot_with ~file_bytes:4096 ~total_bytes:8192 run);
  assert_bool "raced FIFO snapshot open did not block"
    (Unix.gettimeofday () -. started < 5.0)

let test_consume_detects_in_place_output_mutation _ = with_temp @@ fun root ->
  let fixture = fixture root in
  let plan = prepare fixture ["case.pascard", "success"] in
  let run = D2.execute_with ~policy:(policy ()) plan |> get_ok in
  let output =
    only_observation run |> D2.Observation.outputs |> fun values -> values.(0)
  in
  ignore (Unix.select [] [] [] 0.01);
  write (D2.Output.path output)
    (String.make (String.length "(program 1.1.0 (con unit))\n") 'x');
  assert_error_at "output-changed-before-release" "artifact-root"
    (D2.Run.consume run);
  assert_bool "changed output remains for inspection"
    (Sys.file_exists (D1.artifact_root plan))

let test_consume_detects_change_after_snapshot _ = with_temp @@ fun root ->
  let fixture = fixture root in
  let output_path = ref None in
  let hooks =
    { Driver_d2_core_testable.no_hooks with
      before_release=(fun () ->
          let path = Option.get !output_path in
          write path
            (String.make (String.length "(program 1.1.0 (con unit))\n") 'y')) }
  in
  let plan = prepare fixture ["case.pascard", "success"] in
  let run = D2.execute_with ~hooks ~policy:(policy ()) plan |> get_ok in
  let output =
    only_observation run |> D2.Observation.outputs |> fun values -> values.(0)
  in
  output_path := Some (D2.Output.path output);
  assert_error_at "output-changed-before-release" "artifact-root"
    (D2.Run.consume run);
  assert_bool "post-snapshot mutation remains for inspection"
    (Sys.file_exists (D1.artifact_root plan))

let test_exit_policy_dominates_output _ =
  List.iter (fun (status, expected) ->
      with_temp @@ fun root ->
      let fixture = fixture root in
      let plan = prepare fixture ["case.pascard", "exit " ^ string_of_int status] in
      let run = D2.execute_with ~policy:(policy ()) plan |> get_ok in
      let observation = only_observation run in
      assert_equal (D2.Exited status) (D2.Observation.status observation);
      assert_equal expected (D2.Observation.disposition observation);
      assert_equal (Bytes.of_string "misleading-success\n")
        (D2.Observation.stdout observation);
      ignore (D2.Run.release run))
    [0, D2.Success; 1, D2.Controlled_reject;
     2, D2.Evidence_error; 7, D2.Evidence_error]

let test_raw_non_utf8_capture _ = with_temp @@ fun root ->
  let fixture = fixture root in
  let plan = prepare fixture ["case.pascard", "raw"] in
  let run = D2.execute_with ~policy:(policy ()) plan |> get_ok in
  let observation = only_observation run in
  assert_equal (Bytes.of_string "\000\255") (D2.Observation.stdout observation);
  assert_equal (Bytes.of_string "\254") (D2.Observation.stderr observation);
  ignore (D2.Run.release run)

let cap_case command cap expected = with_temp @@ fun root ->
  let fixture = fixture root in
  let plan = prepare fixture ["case.pascard", command] in
  let artifact_root = D1.artifact_root plan in
  match expected, D2.execute_with ~policy:(policy ~cap ()) plan with
  | `Pass, Ok run -> ignore (D2.Run.release run)
  | `Pass, Error value -> assert_failure (D2.error_message value)
  | `Fail, (Error _ as result) ->
      assert_error_at "output-limit" "r000" result;
      assert_bool "overflow cleanup removed root" (not (Sys.file_exists artifact_root))
  | `Fail, Ok _ -> assert_failure "cap+1 unexpectedly passed"

let test_output_caps _ =
  cap_case "emit-stdout 8" 8 `Pass;
  cap_case "emit-stdout 9" 8 `Fail;
  cap_case "emit-stderr 8" 8 `Pass;
  cap_case "emit-stderr 9" 8 `Fail;
  cap_case "emit-both 4 4" 8 `Pass;
  cap_case "emit-both 4 5" 8 `Fail

(* Lane 75 (ITEM C): the `hold` child never finishes, so the route wall
   only needs to exceed route-start spawn latency — including the
   child's first scheduling under host load, before it writes child.pid
   — while still pinning the asserted end state (route-timeout fires,
   the process group is gone, the artifact root is removed). A 2.0s
   wall expired before the pid file appeared at load average 10 (gate
   r79: "timeout TERM ignoring KILL": timed out waiting for child.pid);
   10s keeps the failure mode (the child holds forever) while letting
   the child start and record its pid first. *)
let timeout_case mode _ = with_temp @@ fun root ->
  let fixture = fixture root in
  let pid_path = Filename.concat root "child.pid" in
  let plan = prepare fixture ["case.pascard", "hold " ^ pid_path ^ " " ^ mode] in
  let artifact_root = D1.artifact_root plan in
  let result = D2.execute_with ~policy:(policy ~wall:10.0 ()) plan in
  assert_error_at "route-timeout" "r000" result;
  wait_for_file pid_path;
  assert_group_absent (int_of_string (read pid_path));
  assert_bool "timeout cleanup removed root" (not (Sys.file_exists artifact_root))

let test_descendant_outlives_child _ = with_temp @@ fun root ->
  let fixture = fixture root in
  let pid_path = Filename.concat root "child.pid" in
  let plan = prepare fixture ["case.pascard", "grandchild " ^ pid_path] in
  let artifact_root = D1.artifact_root plan in
  let result = D2.execute_with ~policy:(policy ()) plan in
  assert_error_at "descendant-outlived-child" "r000" result;
  wait_for_file pid_path;
  assert_group_absent (int_of_string (read pid_path));
  assert_bool "descendant cleanup removed root" (not (Sys.file_exists artifact_root))

let test_parallel_jobs_preserve_order _ = with_temp @@ fun root ->
  let fixture = fixture root in
  let barrier = Filename.concat root "barrier" in
  mkdir barrier;
  let specifications =
    List.init 8 (fun index ->
        let name = Printf.sprintf "case-%d.pascard" index in
        let command = Printf.sprintf "barrier %s 8 ready-%d" barrier index in
        name, command)
  in
  let plan = prepare fixture specifications in
  let run = D2.execute_with ~jobs:8 ~policy:(policy ~wall:30.0 ()) plan |> get_ok in
  let route_ids =
    D2.Run.observations run
    |> List.map (fun observation ->
        D2.Observation.entry observation |> D1.entry_route_id)
  in
  assert_equal (List.init 8 (Printf.sprintf "r%03d")) route_ids;
  ignore (D2.Run.release run)

let test_jobs_bounds _ = with_temp @@ fun root ->
  let fixture = fixture root in
  let plan = prepare fixture ["case.pascard", "exit 0"] in
  assert_error_at "invalid-jobs" "jobs" (D2.execute_with ~jobs:0 plan);
  assert_error_at "invalid-jobs" "jobs" (D2.execute_with ~jobs:9 plan);
  ignore (D1.release_unstarted plan)

let test_exact_argv_no_shell _ = with_temp @@ fun root ->
  let fixture = fixture root in
  let name = "space ; $(touch PWNED) $name.pascard" in
  let plan = prepare fixture [name, "argv"] in
  let run = D2.execute_with ~policy:(policy ()) plan |> get_ok in
  let argv = D2.Observation.stdout (only_observation run)
             |> Bytes.to_string |> String.split_on_char '\000' in
  assert_equal (D1.entries plan |> List.hd |> D1.entry_argv |> Array.to_list) argv;
  assert_bool "shell metacharacters were not interpreted"
    (not (Sys.file_exists (Filename.concat fixture.root "PWNED")));
  ignore (D2.Run.release run)

let observation_for root command =
  let fixture = fixture root in
  let plan = prepare fixture ["case.pascard", command] in
  let run = D2.execute_with ~policy:(policy ()) plan |> get_ok in
  (plan, run, only_observation run)

let test_cwd_stdin_and_session_identity _ =
  with_temp (fun root ->
      let plan, run, observation = observation_for root "cwd" in
      let entry = D1.entries plan |> List.hd in
      assert_equal (D1.entry_artifact_directory entry) (D1.entry_cwd entry);
      assert_equal (D1.entry_cwd entry)
        (D2.Observation.stdout observation |> Bytes.to_string);
      ignore (D2.Run.release run);
      ignore plan);
  with_temp (fun root ->
      let _, run, observation = observation_for root "stdin-eof" in
      assert_equal "0" (D2.Observation.stdout observation |> Bytes.to_string);
      ignore (D2.Run.release run));
  with_temp (fun root ->
      let _, run, observation = observation_for root "identity" in
      let values = D2.Observation.stdout observation |> Bytes.to_string
                   |> String.split_on_char ' ' |> List.map int_of_string in
      (match values with
       | [pid; group; session] ->
           assert_equal pid group;
           assert_equal pid session;
           assert_bool "child group differs from supervisor group"
             (group <> process_group ())
       | _ -> assert_failure "malformed helper identity");
      ignore (D2.Run.release run))

(* This deliberately faulty adapter proves that the child checks the accepted
   directory independently of D2's successful spawn and exit capture. *)
module Wrong_cwd_d2 = Driver_d2_core_testable.Make (struct
  include Profiles.D1
  module Entry = struct
    include Profiles.D1.Entry
    let cwd entry = Filename.dirname (source_path entry)
  end
end)

let test_route_cwd_child_accepts _ = with_temp @@ fun root ->
  let fixture = fixture root in
  let expected = Filename.concat root "expected-cwd" in
  let plan = prepare fixture ["case.pascard", "require-cwd-file " ^ expected] in
  let entry = D1.entries plan |> List.hd in
  write expected (D1.entry_artifact_directory entry);
  let caller_cwd = Unix.getcwd () in
  let run = D2.execute_with ~policy:(policy ()) plan |> get_ok in
  let observation = only_observation run in
  assert_equal (D2.Exited 0) (D2.Observation.status observation);
  assert_equal D2.Success (D2.Observation.disposition observation);
  assert_equal "cwd-accepted" (D2.Observation.stdout observation |> Bytes.to_string);
  assert_equal caller_cwd (Unix.getcwd ());
  let snapshot = D2.Run.consume run |> get_ok in
  only_snapshot_observation snapshot |> D2.Snapshot.Observation.outputs
  |> Array.iter (fun output ->
         assert_equal D2.Snapshot.Present (D2.Snapshot.Output.presence output))

let test_route_cwd_child_rejects_wrong_directory _ = with_temp @@ fun root ->
  let fixture = fixture root in
  let expected = Filename.concat root "expected-cwd" in
  let plan = prepare fixture ["case.pascard", "require-cwd-file " ^ expected] in
  write expected (D1.entries plan |> List.hd |> D1.entry_artifact_directory);
  let run =
    match Wrong_cwd_d2.execute_with ~policy:(policy ()) plan with
    | Ok value -> value
    | Error value -> assert_failure (Wrong_cwd_d2.error_message value)
  in
  let observation = Wrong_cwd_d2.Run.observations run |> List.hd in
  assert_equal (Wrong_cwd_d2.Exited 1) (Wrong_cwd_d2.Observation.status observation);
  assert_equal Wrong_cwd_d2.Controlled_reject
    (Wrong_cwd_d2.Observation.disposition observation);
  assert_equal "cwd-rejected"
    (Wrong_cwd_d2.Observation.stderr observation |> Bytes.to_string);
  Wrong_cwd_d2.Observation.outputs observation
  |> Array.iter (fun output ->
         assert_bool "wrong cwd must not create outputs"
           (not (Sys.file_exists (Wrong_cwd_d2.Output.path output))));
  match Wrong_cwd_d2.Run.release run with
  | Ok () -> ()
  | Error value -> assert_failure (Wrong_cwd_d2.error_message value)

let test_no_output_preserves_caller_cwd _ = with_temp @@ fun root ->
  let fixture = fixture root in
  let expected = Filename.concat root "expected-cwd" in
  write expected root;
  let plan = prepare ~profile:"test.no-output" fixture
      ["case.pascard", "require-cwd-file " ^ expected] in
  let entry = D1.entries plan |> List.hd in
  assert_equal root (D1.entry_cwd entry);
  assert_equal root (D1.invocation_directory plan);
  assert_equal 0 (Array.length (D1.entry_outputs entry));
  let run = D2.execute_with ~policy:(policy ()) plan |> get_ok in
  let observation = only_observation run in
  assert_equal (D2.Exited 0) (D2.Observation.status observation);
  assert_equal D2.Success (D2.Observation.disposition observation);
  assert_equal "cwd-accepted" (D2.Observation.stdout observation |> Bytes.to_string);
  assert_equal 0 (Array.length (D2.Observation.outputs observation));
  ignore (D2.Run.consume run |> get_ok)

let test_child_signal_is_evidence_error _ = with_temp @@ fun root ->
  let _, run, observation = observation_for root "self-term" in
  assert_equal (D2.Signaled Sys.sigterm) (D2.Observation.status observation);
  assert_equal D2.Evidence_error (D2.Observation.disposition observation);
  ignore (D2.Run.release run)

let test_empty_plan_and_policy_bounds _ =
  with_temp (fun root ->
      let fixture = fixture root in
      let plan = prepare fixture [] in
      assert_error_at "empty-plan" "plan" (D2.execute_with plan);
      ignore (D1.release_unstarted plan));
  with_temp (fun root ->
      let fixture = fixture root in
      let plan = prepare fixture ["case.pascard", "exit 0"] in
      let bad = { (policy ()) with wall_seconds=Float.nan } in
      assert_error_at "invalid-policy" "policy" (D2.execute_with ~policy:bad plan);
      ignore (D1.release_unstarted plan))

let fault_case hooks expected_code expected_location = with_temp @@ fun root ->
  let fixture = fixture root in
  let plan = prepare fixture ["case.pascard", "exit 0"] in
  let artifact_root = D1.artifact_root plan in
  assert_error_at expected_code expected_location
    (D2.execute_with ~hooks ~policy:(policy ()) plan);
  assert_bool "fault cleanup removed root" (not (Sys.file_exists artifact_root))

let test_spawn_and_child_setup_faults _ =
  fault_case { Driver_d2_core_testable.no_hooks with spawn_pipe_failure=(fun _ -> true) }
    "spawn-pipe-failed" "r000";
  fault_case { Driver_d2_core_testable.no_hooks with spawn_fork_failure=(fun _ -> true) }
    "spawn-fork-failed" "r000";
  let spawned = ref None in
  fault_case
    { Driver_d2_core_testable.no_hooks with
      after_spawn=(fun _ pid -> spawned := Some pid; failwith "injected after-spawn failure") }
    "after-spawn-hook-failed" "r000";
  (match !spawned with
   | None -> assert_failure "after-spawn hook did not observe the gated child"
   | Some pid -> assert_group_absent pid);
  List.iter (fun fault ->
      fault_case { Driver_d2_core_testable.no_hooks with child_fault=(fun _ -> fault) }
        "child-setup-failed" "r000")
    [Driver_d2_core_testable.Child_setsid_failure;
     Driver_d2_core_testable.Child_chdir_failure;
     Driver_d2_core_testable.Child_redirect_failure;
     Driver_d2_core_testable.Child_exec_failure]

let one_shot predicate =
  let fired = ref false in
  fun args ->
    if not !fired && predicate args then begin fired := true; true end else false

let test_poll_faults _ =
  fault_case { Driver_d2_core_testable.no_hooks with select_failure=one_shot (fun () -> true) }
    "select-failed" "supervisor";
  let read_once = ref false in
  fault_case { Driver_d2_core_testable.no_hooks with
               read_failure=(fun _ stream ->
                   if not !read_once && stream = `Stdout then begin read_once := true; true end
                   else false) }
    "output-read-failed" "r000";
  fault_case { Driver_d2_core_testable.no_hooks with wait_failure=one_shot (fun _ -> true) }
    "wait-failed" "r000"

let test_early_supervisor_failure_cleans_spawned_descendants _ = with_temp @@ fun root ->
  let fixture = fixture root in
  let pid_path = Filename.concat root "child.pid" in
  let plan = prepare fixture ["case.pascard", "grandchild " ^ pid_path] in
  let artifact_root = D1.artifact_root plan in
  let first = ref true in
  let hooks =
    { Driver_d2_core_testable.no_hooks with
      select_failure=(fun () ->
          if !first then begin
            first := false;
            (* Pre-failure grace (lane 66): let the spawned child reach its
               pid-file write before the injected abort+cleanup, even when
               the host is too loaded to schedule it within 0.5s. *)
            ignore (Unix.select [] [] [] 5.0);
            true
          end else false) }
  in
  assert_error_at "select-failed" "supervisor"
    (D2.execute_with ~hooks ~policy:(policy ()) plan);
  wait_for_file pid_path;
  let leader = int_of_string (read pid_path) in
  (try Unix.kill (-leader) Sys.sigkill
   with Unix.Unix_error (Unix.ESRCH, _, _) -> ());
  wait_for_group_absent leader;
  assert_bool "early failure cleanup removed root" (not (Sys.file_exists artifact_root))

let test_plan_double_claim _ = with_temp @@ fun root ->
  let fixture = fixture root in
  let plan = prepare fixture ["case.pascard", "exit 0"] in
  let run = D2.execute_with ~policy:(policy ()) plan |> get_ok in
  assert_error_at "plan-already-claimed" "artifact-root"
    (D2.execute_with ~policy:(policy ()) plan);
  ignore (D2.Run.release run)

let test_release_detects_output_replacement _ = with_temp @@ fun root ->
  let fixture = fixture root in
  let plan = prepare fixture ["case.pascard", "success"] in
  let run = D2.execute_with ~policy:(policy ()) plan |> get_ok in
  let output = only_observation run |> D2.Observation.outputs |> fun values -> values.(0) in
  Unix.unlink (D2.Output.path output);
  write (D2.Output.path output) "replacement";
  assert_error_at "output-changed-before-release" "artifact-root" (D2.Run.release run)

let test_release_identity_and_residue_guards _ =
  let mutation expected_code expected_location mutate = with_temp @@ fun root ->
    let fixture = fixture root in
    let plan = prepare fixture ["case.pascard", "success"] in
    let run = D2.execute_with ~policy:(policy ()) plan |> get_ok in
    mutate plan run;
    assert_error_at expected_code (expected_location plan run) (D2.Run.release run)
  in
  mutation "artifact-route-unexpected-content" (fun _ _ -> "r000")
    (fun plan _ ->
       let route = D1.entries plan |> List.hd |> D1.entry_artifact_directory in
       write (Filename.concat route "late.tmp") "residue");
  mutation "claim-changed" (fun _ _ -> "artifact-root")
    (fun plan _ ->
       let marker = Filename.concat (D1.artifact_root plan) ".cabol-driver-d2-claim" in
       Unix.unlink marker;
       write marker "replacement");
  mutation "route-directory-changed" (fun _ _ -> "r000")
    (fun plan _ ->
       let route = D1.entries plan |> List.hd |> D1.entry_artifact_directory in
       Unix.rename route (route ^ ".saved");
       Unix.mkdir route 0o700);
  mutation "artifact-root-changed" (fun _ _ -> "artifact-root")
    (fun plan _ ->
       let artifact_root = D1.artifact_root plan in
       Unix.rename artifact_root (artifact_root ^ ".saved");
       Unix.mkdir artifact_root 0o700)

let test_unexpected_and_symlink_outputs_fail_closed _ =
  List.iter (fun (command, expected, location) ->
      with_temp @@ fun root ->
      let fixture = fixture root in
      let plan = prepare fixture ["case.pascard", command] in
      let artifact_root = D1.artifact_root plan in
      let expected_location = location plan in
      assert_error_at expected expected_location
        (D2.execute_with ~policy:(policy ()) plan);
      assert_bool "unsafe residue is preserved for inspection" (Sys.file_exists artifact_root))
    ["unexpected", "artifact-route-unexpected-content", (fun _ -> "r000");
     "symlink-output", "output-not-regular",
       (fun plan -> D1.entries plan |> List.hd |> D1.entry_outputs |> fun values -> snd values.(0))]

let run_signal_probe root _signal =
  let fixture = fixture root in
  let pid_path = Filename.concat root "child.pid" in
  let plan = prepare fixture ["case.pascard", "hold " ^ pid_path ^ " ignore"] in
  write (Filename.concat root "artifact-root") (D1.artifact_root plan);
  match D2.execute_with ~policy:(policy ~wall:30.0 ()) plan with
  | Error value ->
      (match D2.normalized_exit value with
       | Some status -> Unix._exit status
       | None -> Unix._exit 89)
  | Ok _ -> Unix._exit 88

let signal_probe_test signal expected _ = with_temp @@ fun root ->
  match Unix.fork () with
  | 0 -> run_signal_probe root signal
  | supervisor ->
      let pid_path = Filename.concat root "child.pid" in
      wait_for_file pid_path;
      Unix.kill supervisor signal;
      let _, status = Unix.waitpid [] supervisor in
      let printer = function
        | Unix.WEXITED value -> Printf.sprintf "WEXITED %d" value
        | Unix.WSIGNALED value -> Printf.sprintf "WSIGNALED %d" value
        | Unix.WSTOPPED value -> Printf.sprintf "WSTOPPED %d" value
      in
      assert_equal ~printer (Unix.WEXITED expected) status;
      assert_group_absent (int_of_string (read pid_path));
      let artifact_root = read (Filename.concat root "artifact-root") in
      assert_bool "signal cleanup removed root" (not (Sys.file_exists artifact_root))

type signal_phase =
  | Before_claim
  | After_claim
  | Before_spawn
  | After_spawn
  | Before_layout

let run_hook_signal_probe root phase =
  let fixture = fixture root in
  let command = if phase = Before_layout then "exit 0" else "sleep 5000" in
  let plan = prepare fixture ["case.pascard", command] in
  write (Filename.concat root "artifact-root") (D1.artifact_root plan);
  let send () = Unix.kill (Unix.getpid ()) Sys.sigterm in
  let hooks = match phase with
    | Before_claim -> { Driver_d2_core_testable.no_hooks with before_claim=send }
    | After_claim -> { Driver_d2_core_testable.no_hooks with after_claim=(fun _ -> send ()) }
    | Before_spawn -> { Driver_d2_core_testable.no_hooks with before_spawn=(fun _ -> send ()) }
    | After_spawn ->
        { Driver_d2_core_testable.no_hooks with
          after_spawn=(fun _ pid ->
              write (Filename.concat root "child.pid") (string_of_int pid);
              send ()) }
    | Before_layout ->
        { Driver_d2_core_testable.no_hooks with before_layout_capture=send }
  in
  match D2.execute_with ~hooks ~policy:(policy ~wall:30.0 ()) plan with
  | Error value ->
      (match D2.normalized_exit value with Some status -> Unix._exit status | None -> Unix._exit 86)
  | Ok _ -> Unix._exit 85

let hook_signal_test phase _ = with_temp @@ fun root ->
  match Unix.fork () with
  | 0 -> run_hook_signal_probe root phase
  | child ->
      let _, status = Unix.waitpid [] child in
      assert_equal (Unix.WEXITED 143) status;
      let artifact_path = Filename.concat root "artifact-root" in
      wait_for_file artifact_path;
      let artifact_root = read artifact_path in
      assert_bool "boundary signal cleanup removed root" (not (Sys.file_exists artifact_root));
      let pid_path = Filename.concat root "child.pid" in
      if Sys.file_exists pid_path then assert_group_absent (int_of_string (read pid_path))

let run_parallel_signal_probe root =
  let fixture = fixture root in
  let specifications =
    List.init 8 (fun index ->
        let pid_path = Filename.concat root (Printf.sprintf "child-%d.pid" index) in
        Printf.sprintf "case-%d.pascard" index, "hold " ^ pid_path ^ " ignore")
  in
  let plan = prepare fixture specifications in
  write (Filename.concat root "artifact-root") (D1.artifact_root plan);
  match D2.execute_with ~jobs:8 ~policy:(policy ~wall:30.0 ()) plan with
  | Error value ->
      (match D2.normalized_exit value with Some status -> Unix._exit status | None -> Unix._exit 84)
  | Ok _ -> Unix._exit 83

let test_parallel_signal_cleanup _ = with_temp @@ fun root ->
  match Unix.fork () with
  | 0 -> run_parallel_signal_probe root
  | supervisor ->
      let pid_paths = List.init 8 (fun index ->
          Filename.concat root (Printf.sprintf "child-%d.pid" index)) in
      List.iter wait_for_file pid_paths;
      Unix.kill supervisor Sys.sigterm;
      let _, status = Unix.waitpid [] supervisor in
      assert_equal (Unix.WEXITED 143) status;
      List.iter (fun path -> assert_group_absent (int_of_string (read path))) pid_paths;
      let artifact_root = read (Filename.concat root "artifact-root") in
      assert_bool "parallel signal cleanup removed root" (not (Sys.file_exists artifact_root))

let test_handler_restoration _ = with_temp @@ fun root ->
  match Unix.fork () with
  | 0 ->
      let seen = ref false in
      let prior = Sys.signal Sys.sighup (Sys.Signal_handle (fun _ -> seen := true)) in
      let fixture = fixture root in
      let plan = prepare fixture ["case.pascard", "exit 0"] in
      let run = D2.execute_with ~policy:(policy ()) plan |> get_ok in
      ignore (D2.Run.release run);
      Unix.kill (Unix.getpid ()) Sys.sighup;
      (* Handler settle (lane 66): delivery can be delayed under load. *)
      ignore (Unix.select [] [] [] 0.5);
      ignore (Sys.set_signal Sys.sighup prior);
      Unix._exit (if !seen then 0 else 87)
  | child ->
      let _, status = Unix.waitpid [] child in
      assert_equal (Unix.WEXITED 0) status

let run_preblocked_signal_probe root =
  ignore (Unix.sigprocmask Unix.SIG_BLOCK [Sys.sigterm]);
  let fixture = fixture root in
  let pid_path = Filename.concat root "child.pid" in
  let plan = prepare fixture ["case.pascard", "hold " ^ pid_path ^ " ignore"] in
  write (Filename.concat root "artifact-root") (D1.artifact_root plan);
  (* Backstop (lane 66): the parent kills the supervisor once child.pid
     appears; under load that can take longer than 2s, which must not read
     as a route timeout. *)
  let result = D2.execute_with ~policy:(policy ~wall:30.0 ()) plan in
  let mask = Unix.sigprocmask Unix.SIG_BLOCK [] in
  write (Filename.concat root "restored-mask")
    (if List.mem Sys.sigterm mask then "blocked" else "unblocked");
  match result with
  | Error value ->
      (match D2.normalized_exit value with Some status -> Unix._exit status | None -> Unix._exit 89)
  | Ok _ -> Unix._exit 88

let test_preblocked_signal_is_normalized_and_mask_restored _ = with_temp @@ fun root ->
  match Unix.fork () with
  | 0 -> run_preblocked_signal_probe root
  | supervisor ->
      let pid_path = Filename.concat root "child.pid" in
      wait_for_file pid_path;
      Unix.kill supervisor Sys.sigterm;
      let _, status = Unix.waitpid [] supervisor in
      assert_equal (Unix.WEXITED 143) status;
      assert_equal "blocked" (read (Filename.concat root "restored-mask"));
      assert_group_absent (int_of_string (read pid_path));
      let artifact_root = read (Filename.concat root "artifact-root") in
      assert_bool "preblocked signal cleanup removed root"
        (not (Sys.file_exists artifact_root))

let test_execute_after_domain_spawn _ =
  let domain = Domain.spawn (fun () -> 42) in
  assert_equal 42 (Domain.join domain);
  with_temp @@ fun root ->
  let _, run, observation = observation_for root "exit 0" in
  assert_equal (D2.Exited 0) (D2.Observation.status observation);
  ignore (D2.Run.release run)

let suite =
  "driver-d2" >::: [
    "public surface exists" >:: test_public_surface_exists;
    "snapshot opener is nonblocking and nofollow"
    >:: test_snapshot_opener_is_nonblocking_and_nofollow;
    "success bytes outputs and release" >:: test_success_bytes_outputs_and_release;
    "consume snapshots and releases"
    >:: test_consume_snapshots_outputs_and_releases;
    "snapshot is non-consuming and defensive"
    >:: test_snapshot_is_non_consuming_and_defensive;
    "consume detects mutation after public snapshot"
    >:: test_consume_detects_mutation_after_public_snapshot;
    "consume missing output state"
    >:: test_consume_preserves_missing_output_state;
    "consume mixed present missing state"
    >:: test_consume_preserves_mixed_present_missing_state;
    "consume file and total caps" >:: test_consume_file_and_total_caps;
    "consume multi-route order and cap"
    >:: test_consume_multi_route_order_and_combined_cap;
    "consume invalid limits are non-consuming"
    >:: test_consume_invalid_limits_do_not_consume_run;
    "snapshot open stat read close faults"
    >:: test_snapshot_open_stat_read_close_faults;
    "snapshot detects short grow and rewrite"
    >:: test_snapshot_detects_short_grow_and_rewrite;
    "snapshot FIFO race does not block"
    >:: test_snapshot_fifo_race_does_not_block;
    "consume detects in-place mutation"
    >:: test_consume_detects_in_place_output_mutation;
    "consume detects post-snapshot mutation"
    >:: test_consume_detects_change_after_snapshot;
    "exit policy dominates output" >:: test_exit_policy_dominates_output;
    "raw non-UTF8 capture" >:: test_raw_non_utf8_capture;
    "output caps" >:: test_output_caps;
    "timeout cooperative TERM" >:: timeout_case "cooperate";
    "timeout TERM ignoring KILL" >:: timeout_case "ignore";
    "descendant outlives child" >:: test_descendant_outlives_child;
    "parallel jobs preserve order" >:: test_parallel_jobs_preserve_order;
    "jobs bounds" >:: test_jobs_bounds;
    "exact argv no shell" >:: test_exact_argv_no_shell;
    "cwd stdin and session identity" >:: test_cwd_stdin_and_session_identity;
    "route cwd child accepts" >:: test_route_cwd_child_accepts;
    "route cwd child rejects wrong directory" >:: test_route_cwd_child_rejects_wrong_directory;
    "no output preserves caller cwd" >:: test_no_output_preserves_caller_cwd;
    "child signal is evidence error" >:: test_child_signal_is_evidence_error;
    "empty plan and policy bounds" >:: test_empty_plan_and_policy_bounds;
    "spawn and setup faults" >:: test_spawn_and_child_setup_faults;
    "poll faults" >:: test_poll_faults;
    "early failure kills descendants" >::
      test_early_supervisor_failure_cleans_spawned_descendants;
    "plan double claim" >:: test_plan_double_claim;
    "release detects output replacement" >:: test_release_detects_output_replacement;
    "release identity and residue guards" >:: test_release_identity_and_residue_guards;
    "unsafe outputs fail closed" >:: test_unexpected_and_symlink_outputs_fail_closed;
    "SIGHUP normalization" >:: signal_probe_test Sys.sighup 129;
    "SIGINT normalization" >:: signal_probe_test Sys.sigint 130;
    "SIGTERM normalization" >:: signal_probe_test Sys.sigterm 143;
    "signal before claim" >:: hook_signal_test Before_claim;
    "signal after claim" >:: hook_signal_test After_claim;
    "signal before spawn" >:: hook_signal_test Before_spawn;
    "signal after spawn" >:: hook_signal_test After_spawn;
    "signal before layout capture" >:: hook_signal_test Before_layout;
    "parallel signal cleanup" >:: test_parallel_signal_cleanup;
    "handler restoration" >:: test_handler_restoration;
    "preblocked signal normalization and restore" >::
      test_preblocked_signal_is_normalized_and_mask_restored;
    "execute after Domain.spawn" >:: test_execute_after_domain_spawn;
  ]

let () = run_test_tt_main suite
