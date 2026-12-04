(** Direct gate: WO-named [test_l4_public_compile.exe] exists and passes. *)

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

let l4_exe =
  Filename.concat project_root
    "_build/default/test/karda/test_l4_public_compile.exe"

let run_capture cmd =
  let stdout_path = Filename.temp_file "karda_l4_gate_out_" ".txt" in
  let stderr_path = Filename.temp_file "karda_l4_gate_err_" ".txt" in
  Fun.protect
    ~finally:(fun () ->
      List.iter
        (fun p -> try Sys.remove p with _ -> ())
        [ stdout_path; stderr_path ])
    (fun () ->
      let status =
        Sys.command
          (Printf.sprintf "%s >%s 2>%s" cmd (Filename.quote stdout_path)
             (Filename.quote stderr_path))
      in
      let read path =
        let ic = open_in_bin path in
        let data = really_input_string ic (in_channel_length ic) in
        close_in ic;
        data
      in
      (status, read stdout_path, read stderr_path))

let test_l4_public_compile_exe_exists_and_passes _ =
  assert_bool
    ("WO executable missing: " ^ l4_exe)
    (Sys.file_exists l4_exe && not (Sys.is_directory l4_exe));
  let cmd =
    Printf.sprintf "%s -runner sequential" (Filename.quote l4_exe)
  in
  let status, stdout, stderr = run_capture cmd in
  assert_equal ~printer:string_of_int ~msg:("stdout:\n" ^ stdout ^ "\nstderr:\n" ^ stderr)
    0 status

let suite =
  "karda-l4-public-compile-gate"
  >::: [ "test_l4_public_compile.exe exists and passes"
         >:: test_l4_public_compile_exe_exists_and_passes ]

let () = run_test_tt_main suite
