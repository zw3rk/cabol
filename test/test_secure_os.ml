open OUnit2

module S = Cabol_common.Secure_os

let counter = ref 0

let fresh_directory () =
  incr counter;
  let marker = Filename.temp_file (Printf.sprintf "cabol-secure-os-%d-" !counter) ".tmp" in
  Sys.remove marker;
  Unix.mkdir marker 0o700;
  marker

let rec remove_tree path =
  try
    match (Unix.lstat path).Unix.st_kind with
    | Unix.S_DIR ->
        let handle = Unix.opendir path in
        let names =
          Fun.protect ~finally:(fun () -> Unix.closedir handle) (fun () ->
              let rec collect values =
                match Unix.readdir handle with
                | name when name = "." || name = ".." -> collect values
                | name -> collect (name :: values)
                | exception End_of_file -> values
              in
              collect [])
        in
        List.iter (fun name -> remove_tree (Filename.concat path name)) names;
        Unix.rmdir path
    | _ -> Unix.unlink path
  with Unix.Unix_error (Unix.ENOENT, _, _) -> ()

let with_directory action =
  let path = fresh_directory () in
  Fun.protect ~finally:(fun () -> remove_tree path) (fun () -> action path)

let ok = function
  | Ok value -> value
  | Error error -> assert_failure (S.error_message error)

let close descriptor = ignore (S.close descriptor)

let test_monotonic _ =
  let first = ok (S.monotonic_seconds ()) in
  ignore (Unix.select [] [] [] 0.002);
  let second = ok (S.monotonic_seconds ()) in
  assert_bool "monotonic clock did not advance" (second >= first)

let test_nofollow_and_identity _ =
  with_directory (fun path ->
      let directory = ok (S.open_directory_nofollow path) in
      Fun.protect ~finally:(fun () -> close directory) (fun () ->
          let created = ok (S.open_exclusive_regular_at directory "value" 0o600) in
          Fun.protect ~finally:(fun () -> close created) (fun () ->
              assert_bool "entry identity" (ok (S.entry_matches_descriptor directory "value" created));
              assert_equal S.Regular (ok (S.descriptor_info created)).S.kind);
          Unix.symlink "value" (Filename.concat path "link");
          (match S.open_regular_at_nofollow directory "link" with
           | Error _ -> ()
           | Ok descriptor -> close descriptor; assert_failure "followed final symlink");
          (match S.open_exclusive_regular_at directory "value" 0o600 with
           | Error _ -> ()
           | Ok descriptor -> close descriptor; assert_failure "exclusive create replaced a file")))

let test_rename_modes _ =
  with_directory (fun path ->
      let directory = ok (S.open_directory_nofollow path) in
      Fun.protect ~finally:(fun () -> close directory) (fun () ->
          close (ok (S.open_exclusive_regular_at directory "source" 0o600));
          close (ok (S.open_exclusive_regular_at directory "target" 0o600));
          (match S.rename_noreplace_at directory "source" directory "target" with
           | Error _ -> ()
           | Ok () -> assert_failure "no-replace rename replaced target");
          ok (S.rename_replace_at directory "source" directory "target");
          assert_bool "source survived replace rename"
            (not (ok (S.entry_exists_at directory "source")));
          assert_bool "target missing after replace rename"
            (ok (S.entry_exists_at directory "target"))))

let test_directory_file_operations _ =
  with_directory (fun path ->
      let root = ok (S.open_directory_nofollow path) in
      Fun.protect ~finally:(fun () -> close root) (fun () ->
          ok (S.mkdirat root "nested" 0o700);
          let nested = ok (S.open_directory_at_nofollow root "nested") in
          Fun.protect ~finally:(fun () -> close nested) (fun () ->
              let file = ok (S.open_exclusive_regular_at nested "value" 0o600) in
              let information = ok (S.descriptor_info file) in
              assert_equal S.Regular information.kind;
              assert_equal (Unix.getuid ()) information.uid;
              assert_equal 1 information.nlink;
              ok (S.chmod file 0o640);
              ok (S.fsync file);
              assert_equal 0o640 (ok (S.descriptor_info file)).mode;
              close file;
              assert_equal [|"value"|] (ok (S.list_directory nested));
              ok (S.unlinkat nested "value" ~directory:false));
          ok (S.unlinkat root "nested" ~directory:true)))

let test_special_files_and_symlink_info _ =
  with_directory (fun path ->
      Unix.mkfifo (Filename.concat path "fifo") 0o600;
      Unix.symlink "fifo" (Filename.concat path "link");
      let directory = ok (S.open_directory_nofollow path) in
      Fun.protect ~finally:(fun () -> close directory) (fun () ->
          List.iter (fun leaf ->
              match S.open_regular_at_nofollow directory leaf with
              | Error _ -> ()
              | Ok descriptor -> close descriptor; assert_failure ("opened " ^ leaf))
            ["fifo"; "link"];
          assert_equal S.Other (ok (S.entry_info_at directory "link")).kind))

let test_wait_observation_does_not_reap _ =
  let pid = Unix.create_process "/usr/bin/true" [|"true"|]
      Unix.stdin Unix.stdout Unix.stderr in
  let deadline = Unix.gettimeofday () +. 1.0 in
  let rec observe () =
    match ok (S.wait_nohang_no_reap pid) with
    | S.Running when Unix.gettimeofday () < deadline ->
        ignore (Unix.select [] [] [] 0.001); observe ()
    | S.Running -> assert_failure "waitid did not observe exit"
    | S.Signaled signal -> assert_failure ("true was signaled: " ^ string_of_int signal)
    | S.Exited code -> assert_equal 0 code
  in
  observe ();
  let reaped_pid, status = Unix.waitpid [] pid in
  assert_equal pid reaped_pid;
  assert_equal (Unix.WEXITED 0) status

let test_core_rejects_nul_before_raw_call _ =
  let called = ref false in
  let raw = Secure_os_core_testable.testing_operations ~on_call:(fun () -> called := true) () in
  let module T = Secure_os_core_testable.Make (struct let operations = raw end) in
  (match T.open_directory_nofollow "bad\000path" with
   | Error _ -> ()
   | Ok descriptor -> close descriptor; assert_failure "accepted NUL path");
  assert_bool "raw operation ran for rejected NUL" (not !called)

let test_core_close_fault _ =
  let base = Secure_os_core_testable.testing_operations () in
  let operations = { base with close=(fun _ -> raise (Unix.Unix_error (Unix.EIO, "close", ""))) } in
  let module T = Secure_os_core_testable.Make (struct let operations = operations end) in
  match T.close Unix.stdin with
  | Error (T.System_error { cause=Unix.EIO; _ }) -> ()
  | Error error -> assert_failure (T.error_message error)
  | Ok () -> assert_failure "close fault was lost"

let suite =
  "secure-os" >::: [
    "monotonic" >:: test_monotonic;
    "nofollow-identity" >:: test_nofollow_and_identity;
    "rename-modes" >:: test_rename_modes;
    "directory-file-ops" >:: test_directory_file_operations;
    "special-files" >:: test_special_files_and_symlink_info;
    "wait-nonreaping" >:: test_wait_observation_does_not_reap;
    "core-nul" >:: test_core_rejects_nul_before_raw_call;
    "core-close" >:: test_core_close_fault;
  ]

let () = run_test_tt_main suite
