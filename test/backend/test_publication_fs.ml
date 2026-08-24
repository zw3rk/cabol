open OUnit2

module P = Cabol_backend.Publication_fs

let counter = ref 0

let fresh_directory () =
  incr counter;
  let marker = Filename.temp_file (Printf.sprintf "cabol-publication-%d-" !counter) ".tmp" in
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
              in collect [])
        in
        List.iter (fun name -> remove_tree (Filename.concat path name)) names;
        Unix.rmdir path
    | _ -> Unix.unlink path
  with Unix.Unix_error (Unix.ENOENT, _, _) -> ()

let with_temp action =
  let path = fresh_directory () in
  Fun.protect ~finally:(fun () -> remove_tree path) (fun () -> action path)

let ok = function
  | Ok value -> value
  | Error error -> assert_failure (P.error_message error)

let executable () = Unix.realpath Sys.executable_name

let helper_mode () =
  match Sys.getenv_opt "CABOL_PUBLICATION_HELPER" with
  | Some "hold-lock" ->
      let root = Sys.getenv "CABOL_PUBLICATION_ROOT" in
      let marker = Sys.getenv "CABOL_PUBLICATION_READY" in
      let directory = ok (P.open_directory root) in
      let result =
        P.with_lock directory ~leaf:"lock" ~wait_seconds:1.0 (fun () ->
            let channel = open_out_bin marker in
            close_out channel;
            ignore (Unix.select [] [] [] 0.3);
            Ok ())
      in
      ignore (P.close_directory directory);
      ignore (ok result);
      true
  | Some _ -> true
  | None -> false

let wait_for_path path =
  let deadline = Unix.gettimeofday () +. 1.0 in
  let rec loop () =
    if Sys.file_exists path then ()
    else if Unix.gettimeofday () >= deadline then assert_failure "lock helper did not become ready"
    else begin ignore (Unix.select [] [] [] 0.005); loop () end
  in
  loop ()

let test_pinned_parent_and_replace _ =
  with_temp (fun root ->
      let original = Filename.concat root "parent" in
      let moved = Filename.concat root "moved" in
      Unix.mkdir original 0o700;
      let directory = ok (P.open_directory original) in
      Fun.protect ~finally:(fun () -> ignore (P.close_directory directory)) (fun () ->
          Unix.rename original moved;
          Unix.mkdir original 0o700;
          assert_equal Cabol_common.Secure_os.Directory
            (ok (P.directory_info directory)).kind;
          let staged = ok (P.create_exclusive directory "stage" ~mode:0o600) in
          ok (P.close_file staged);
          ok (P.rename_replace directory ~source:"stage" directory ~destination:"result");
          assert_bool "operation escaped through substituted path"
            (Sys.file_exists (Filename.concat moved "result"));
          assert_bool "operation used replacement parent"
            (not (Sys.file_exists (Filename.concat original "result")))))

let test_nofollow_lock _ =
  with_temp (fun root ->
      Unix.symlink "/dev/null" (Filename.concat root "lock");
      let directory = ok (P.open_directory root) in
      Fun.protect ~finally:(fun () -> ignore (P.close_directory directory)) (fun () ->
          match P.with_lock directory ~leaf:"lock" ~wait_seconds:0.02 (fun () -> Ok ()) with
          | Error _ -> ()
          | Ok () -> assert_failure "followed symlink lock"))

let test_file_identity_mode_io_and_sync _ =
  with_temp (fun root ->
      let directory = ok (P.open_directory root) in
      Fun.protect ~finally:(fun () -> ignore (P.close_directory directory)) (fun () ->
          let file = ok (P.create_exclusive directory "value" ~mode:0o600) in
          Fun.protect ~finally:(fun () -> ignore (P.close_file file)) (fun () ->
              ok (P.write_all file (Bytes.of_string "payload\000bytes"));
              ok (P.fsync_file file);
              ok (P.fsync_directory directory);
              let information = ok (P.descriptor_info file) in
              assert_equal Cabol_common.Secure_os.Regular information.kind;
              assert_equal (Unix.getuid ()) information.uid;
              assert_equal 1 information.nlink;
              assert_equal 0o600 information.mode;
              assert_equal "payload\000bytes"
                (Bytes.to_string (ok (P.read_capped file ~cap:64)));
              (match P.read_capped file ~cap:4 with
               | Error _ -> ()
               | Ok _ -> assert_failure "read cap did not fire");
              ok (P.chmod file 0o640);
              assert_equal 0o640 (ok (P.descriptor_info file)).mode)))

let test_regular_open_rejects_special_files _ =
  with_temp (fun root ->
      Unix.symlink "/dev/null" (Filename.concat root "symlink");
      Unix.mkfifo (Filename.concat root "fifo") 0o600;
      let directory = ok (P.open_directory root) in
      Fun.protect ~finally:(fun () -> ignore (P.close_directory directory)) (fun () ->
          List.iter (fun leaf ->
              match P.open_regular directory leaf with
              | Error _ -> ()
              | Ok file -> ignore (P.close_file file); assert_failure ("opened " ^ leaf))
            ["symlink"; "fifo"]))

let test_leaf_identity_and_rename_modes _ =
  with_temp (fun root ->
      let directory = ok (P.open_directory root) in
      Fun.protect ~finally:(fun () -> ignore (P.close_directory directory)) (fun () ->
          ok (P.mkdir directory "nested" ~mode:0o700);
          let nested = ok (P.open_directory_at directory "nested") in
          assert_bool "nested directory identity mismatch"
            (ok (P.entry_matches_directory directory "nested" nested));
          ok (P.close_directory nested);
          ok (P.unlink directory "nested" ~directory:true);
          let original = ok (P.create_exclusive directory "source" ~mode:0o600) in
          assert_bool "created entry identity mismatch"
            (ok (P.entry_matches_file directory "source" original));
          Unix.rename (Filename.concat root "source") (Filename.concat root "old");
          let replacement = ok (P.create_exclusive directory "source" ~mode:0o600) in
          assert_bool "replacement preserved old identity"
            (not (ok (P.entry_matches_file directory "source" original)));
          ok (P.close_file replacement);
          ok (P.close_file original);
          let target = ok (P.create_exclusive directory "target" ~mode:0o600) in
          ok (P.close_file target);
          (match P.rename_noreplace directory ~source:"source"
                   directory ~destination:"target" with
           | Error _ -> ()
           | Ok () -> assert_failure "no-replace overwrote target");
          ok (P.rename_replace directory ~source:"source"
                directory ~destination:"target");
          assert_bool "source survived rename"
            (not (ok (P.entry_exists directory "source")))))

let test_lock_timeout_and_inode_policy _ =
  with_temp (fun root ->
      let ready = Filename.concat root "ready" in
      let pid =
        Unix.create_process_env (executable ()) [|"publication-lock-helper"|]
          [|"CABOL_PUBLICATION_HELPER=hold-lock";
            "CABOL_PUBLICATION_ROOT=" ^ root;
            "CABOL_PUBLICATION_READY=" ^ ready|]
          Unix.stdin Unix.stdout Unix.stderr
      in
      Fun.protect
        ~finally:(fun () ->
          (try Unix.kill pid Sys.sigkill with Unix.Unix_error _ -> ());
          (try ignore (Unix.waitpid [] pid) with Unix.Unix_error _ -> ()))
        (fun () ->
          wait_for_path ready;
          let directory = ok (P.open_directory root) in
          Fun.protect ~finally:(fun () -> ignore (P.close_directory directory)) (fun () ->
              match P.with_lock directory ~leaf:"lock" ~wait_seconds:0.03
                      (fun () -> Ok ()) with
              | Error error -> assert_equal P.Lock_timeout (P.error_kind error)
              | Ok () -> assert_failure "lock wait ignored held lock"));
      let lock_path = Filename.concat root "lock" in
      Unix.link lock_path (Filename.concat root "lock-link");
      let directory = ok (P.open_directory root) in
      Fun.protect ~finally:(fun () -> ignore (P.close_directory directory)) (fun () ->
          match P.with_lock directory ~leaf:"lock" ~wait_seconds:0.03
                  (fun () -> Ok ()) with
          | Error error -> assert_equal P.Identity_error (P.error_kind error)
          | Ok () -> assert_failure "accepted multiply-linked lock"))

let test_core_close_fault _ =
  let operations =
    Publication_fs_core_testable.testing_operations
      ~close:(fun _ -> Error "injected close") ()
  in
  let module T = Publication_fs_core_testable.Make (struct
      let operations = operations
    end)
  in
  match T.close_directory (T.testing_directory Unix.stdin) with
  | Error _ -> ()
  | Ok () -> assert_failure "close fault was lost"

let test_core_lock_bound_and_fsync_fault _ =
  let base = Publication_fs_core_testable.testing_operations () in
  let ticks = ref 0 in
  let operations =
    { base with
      lock_try=(fun _ -> Ok false);
      monotonic_seconds=(fun () -> incr ticks; Ok (float !ticks));
      fsync=(fun _ -> Error "injected fsync") }
  in
  let module T = Publication_fs_core_testable.Make (struct
      let operations = operations
    end)
  in
  let directory = T.testing_directory Unix.stdin in
  (match T.with_lock directory ~leaf:"lock" ~wait_seconds:0.5 (fun () -> Ok ()) with
   | Error error -> assert_equal T.Lock_timeout (T.error_kind error)
   | Ok () -> assert_failure "fake lock exceeded monotonic bound");
  match T.fsync_file (T.testing_file Unix.stdin) with
  | Error error -> assert_equal T.Filesystem_error (T.error_kind error)
  | Ok () -> assert_failure "fsync fault was lost"

let suite =
  "publication-fs" >::: [
    "pinned-parent" >:: test_pinned_parent_and_replace;
    "nofollow-lock" >:: test_nofollow_lock;
    "file-mode-io-sync" >:: test_file_identity_mode_io_and_sync;
    "regular-open-special" >:: test_regular_open_rejects_special_files;
    "leaf-identity-rename" >:: test_leaf_identity_and_rename_modes;
    "lock-bound-inode" >:: test_lock_timeout_and_inode_policy;
    "core-close-fault" >:: test_core_close_fault;
    "core-lock-fsync" >:: test_core_lock_bound_and_fsync_fault;
  ]

let () = if helper_mode () then exit 0 else run_test_tt_main suite
