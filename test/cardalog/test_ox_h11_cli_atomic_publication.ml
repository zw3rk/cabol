(** OX-H11 public CLI publication boundary.

    This is deliberately a subprocess test. It proves that the real
    [cardalog compile] command does not replace one member of the UPLC/map
    pair, or print a success stamp, when the second destination is invalid. *)

open OUnit2

let project_root =
  let rec loop directory =
    if Sys.file_exists (Filename.concat directory "dune-project") then directory
    else
      let parent = Filename.dirname directory in
      if parent = directory then failwith "could not find project root"
      else loop parent
  in
  loop (Filename.dirname Sys.executable_name)

let cardalog_exe =
  Filename.concat project_root "_build/default/src/cardalog/cardalog_main.exe"

(* Lane 94 r25 (ADDENDUM 12(3)(7)): the bounded-auth fixture is retired
   at the CLI. The atomic-publication boundary is route-agnostic, so both
   cells move to a locked source at the same strength. *)
let source =
  Filename.concat project_root "examples/cardalog/shared_signer.clog"

type command_result = { stdout : string; stderr : string; status : int }

let read_all channel =
  let buffer = Buffer.create 1024 in
  (try
     while true do
       Buffer.add_channel buffer channel 4096
     done
   with End_of_file -> ());
  Buffer.contents buffer

let status_code = function
  | Unix.WEXITED code -> code
  | Unix.WSIGNALED signal | Unix.WSTOPPED signal -> 128 + signal

let run_cli args =
  let argv = Array.of_list (cardalog_exe :: args) in
  let stdout_channel, stdin_channel, stderr_channel =
    Unix.open_process_args_full cardalog_exe argv (Unix.environment ())
  in
  close_out stdin_channel;
  let stdout = read_all stdout_channel in
  let stderr = read_all stderr_channel in
  let status =
    status_code
      (Unix.close_process_full (stdout_channel, stdin_channel, stderr_channel))
  in
  { stdout; stderr; status }

let write path contents =
  let channel = open_out_bin path in
  Fun.protect
    ~finally:(fun () -> close_out_noerr channel)
    (fun () -> output_string channel contents; flush channel)

let read path = In_channel.with_open_bin path In_channel.input_all

let remove_noerr path = try Sys.remove path with _ -> ()

let rec remove_tree path =
  if Sys.file_exists path then
    match (Unix.lstat path).Unix.st_kind with
    | Unix.S_DIR ->
        Array.iter
          (fun name -> remove_tree (Filename.concat path name))
          (Sys.readdir path);
        Unix.rmdir path
    | _ -> Sys.remove path

let with_temp_directory f =
  let path = Filename.temp_file "ox_h11_cli_publish_" ".dir" in
  remove_noerr path;
  Unix.mkdir path 0o700;
  Fun.protect ~finally:(fun () -> remove_tree path) (fun () -> f path)

let contains text needle =
  let text_length = String.length text in
  let needle_length = String.length needle in
  let rec loop index =
    index + needle_length <= text_length
    &&
    (String.sub text index needle_length = needle || loop (index + 1))
  in
  needle_length = 0 || loop 0

let assert_no_transaction_temporaries directory =
  Array.iter
    (fun name ->
      assert_bool ("unexpected publication temporary: " ^ name)
        (not (contains name ".cardalog-stage-")
        && not (contains name ".cardalog-backup-")))
    (Sys.readdir directory)

let test_second_destination_failure_preserves_first _ =
  with_temp_directory (fun directory ->
      let uplc = Filename.concat directory "contract.uplc" in
      let map = uplc ^ ".map" in
      write uplc "old UPLC sentinel\n";
      Unix.mkdir map 0o700;
      let result = run_cli [ "compile"; source; "-o"; uplc; "--source-map" ] in
      assert_bool "compile exits nonzero" (result.status <> 0);
      assert_equal ~msg:"failure stdout is empty" "" result.stdout;
      assert_bool "failure has no success stamp"
        (not (contains result.stdout "stamp="));
      assert_bool "failure identifies atomic publication"
        (contains result.stderr "cannot publish artifacts atomically");
      assert_equal ~msg:"UPLC sentinel is unchanged" "old UPLC sentinel\n"
        (read uplc);
      assert_equal ~msg:"map destination remains a directory" Unix.S_DIR
        (Unix.lstat map).Unix.st_kind;
      assert_no_transaction_temporaries directory)

let test_success_replaces_both_destinations _ =
  with_temp_directory (fun directory ->
      let uplc = Filename.concat directory "contract.uplc" in
      let map = uplc ^ ".map" in
      write uplc "old UPLC sentinel\n";
      write map "old map sentinel\n";
      let result = run_cli [ "compile"; source; "-o"; uplc; "--source-map" ] in
      assert_equal ~msg:("compile stderr: " ^ result.stderr) 0 result.status;
      assert_bool "success stamp is delayed until publication"
        (contains result.stdout "stamp=" && contains result.stdout "ok");
      assert_bool "UPLC sentinel was replaced"
        (read uplc <> "old UPLC sentinel\n");
      assert_bool "map sentinel was replaced" (read map <> "old map sentinel\n");
      assert_no_transaction_temporaries directory)

let suite =
  "ox-h11-cli-atomic-publication"
  >::: [
         "second destination failure preserves first"
         >:: test_second_destination_failure_preserves_first;
         "success replaces both destinations"
         >:: test_success_replaces_both_destinations;
       ]

let () = run_test_tt_main suite
