open OUnit2

module I = Cabol_adabasic.Adabasic_contract_install

let remove_noerr path =
  try Sys.remove path with Sys_error _ -> ()

let read path = In_channel.with_open_bin path In_channel.input_all

let write path contents =
  let channel = open_out_bin path in
  Fun.protect
    ~finally:(fun () -> close_out_noerr channel)
    (fun () -> output_string channel contents; flush channel)

let temp_directory () =
  let path = Filename.temp_file "adabasic-contract-install-" ".directory" in
  remove_noerr path;
  Unix.mkdir path 0o700;
  path

let rec remove_tree path =
  if Sys.file_exists path then
    match (Unix.lstat path).Unix.st_kind with
    | Unix.S_DIR ->
        Array.iter
          (fun name -> remove_tree (Filename.concat path name))
          (Sys.readdir path);
        Unix.rmdir path
    | _ -> Sys.remove path

let with_directory f =
  let directory = temp_directory () in
  Fun.protect ~finally:(fun () -> remove_tree directory) (fun () -> f directory)

let path directory name = Filename.concat directory name

let pending path contents =
  { I.path = path; contents = Bytes.of_string contents }

let is_suffix suffix value =
  let value_length = String.length value in
  let suffix_length = String.length suffix in
  value_length >= suffix_length
  && String.sub value (value_length - suffix_length) suffix_length = suffix

let contains text needle =
  let text_length = String.length text in
  let needle_length = String.length needle in
  let rec loop index =
    if index + needle_length > text_length then false
    else if String.sub text index needle_length = needle then true
    else loop (index + 1)
  in
  loop 0

let assert_no_temporaries directory =
  Array.iter
    (fun name ->
      assert_bool ("unexpected transaction temporary: " ^ name)
        (not (is_suffix ".stage" name || is_suffix ".backup" name)))
    (Sys.readdir directory)

let test_install_failure_restores_everything _ =
  with_directory (fun directory ->
      let first = path directory "first.uplc" in
      let second = path directory "second.uplc" in
      let new_file = path directory "new.uplc" in
      write first "first sentinel";
      write second "second sentinel";
      let rename source destination =
        if is_suffix ".stage" source && destination = second then
          raise (Sys_error "injected install rename failure")
        else Unix.rename source destination
      in
      let files =
        [ pending second "new second"; pending first "new first";
          pending new_file "new file" ]
      in
      let message =
        match I.For_test.install ~rename files with
        | Ok () -> assert_failure "injected install failure unexpectedly succeeded"
        | Error message -> message
      in
      assert_equal "injected install rename failure" message;
      assert_equal "first sentinel" (read first);
      assert_equal "second sentinel" (read second);
      assert_bool "new destination remains absent" (not (Sys.file_exists new_file));
      assert_no_temporaries directory)

let test_restore_failure_retains_backup_and_reports_recovery _ =
  with_directory (fun directory ->
      let install_failure = path directory "install-failure.uplc" in
      let restore_failure = path directory "restore-failure.uplc" in
      let new_file = path directory "new.uplc" in
      write install_failure "install sentinel";
      write restore_failure "restore sentinel";
      let retained_backup = ref None in
      let rename source destination =
        if is_suffix ".stage" source && destination = install_failure then
          raise (Sys_error "injected install rename failure")
        else if is_suffix ".backup" source && destination = restore_failure then
          (retained_backup := Some source;
           raise (Sys_error "injected restore rename failure"))
        else Unix.rename source destination
      in
      let files =
        [ pending install_failure "new install failure";
          pending restore_failure "new restore failure";
          pending new_file "new file" ]
      in
      let message =
        match I.For_test.install ~rename files with
        | Ok () -> assert_failure "injected install failure unexpectedly succeeded"
        | Error message -> message
      in
      let backup =
        match !retained_backup with
        | Some path -> path
        | None -> assert_failure "restore failure did not identify a backup"
      in
      assert_bool "install cause is present"
        (contains message "injected install rename failure");
      assert_bool "restore cause is present"
        (contains message "injected restore rename failure");
      assert_bool "affected destination is named" (contains message restore_failure);
      assert_bool "exact retained backup path is named" (contains message backup);
      assert_bool "retained backup exists" (Sys.file_exists backup);
      assert_equal "restore sentinel" (read backup);
      assert_bool "unrelated destination was restored"
        (Sys.file_exists install_failure && read install_failure = "install sentinel");
      assert_bool "failed restore destination is absent"
        (not (Sys.file_exists restore_failure));
      assert_bool "new destination remains absent" (not (Sys.file_exists new_file));
      let entries = Sys.readdir directory in
      assert_equal 2 (Array.length entries);
      Array.iter
        (fun name ->
          assert_bool "unrelated transaction temporary remains"
            (not (is_suffix ".stage" name));
          assert_bool "unexpected backup remains"
            (not (is_suffix ".backup" name)
             || name = Filename.basename backup))
        entries;
      assert_bool "retained backup is the only non-destination temporary"
        (Array.exists (( = ) (Filename.basename backup)) entries))

let test_success_replaces_files_and_cleans_temporaries _ =
  with_directory (fun directory ->
      let existing = path directory "existing.uplc" in
      let new_file = path directory "new.uplc" in
      write existing "old bytes";
      match I.install [pending existing "replacement"; pending new_file "created"] with
      | Error message -> assert_failure ("successful install failed: " ^ message)
      | Ok () ->
          assert_equal "replacement" (read existing);
          assert_equal "created" (read new_file);
          assert_no_temporaries directory)

let test_every_late_publish_failure_restores_five_destinations _ =
  List.iter
    (fun fail_at ->
      with_directory (fun directory ->
          let files =
            List.init 5 (fun index ->
                let destination =
                  path directory (Printf.sprintf "artifact-%d" (index + 1))
                in
                let sentinel = Printf.sprintf "old-%d\n" (index + 1) in
                write destination sentinel;
                ( destination,
                  sentinel,
                  pending destination (Printf.sprintf "new-%d\n" (index + 1)) ))
          in
          let publish_step = ref 0 in
          let rename source destination =
            if is_suffix ".stage" source then (
              incr publish_step;
              if !publish_step = fail_at then
                raise
                  (Sys_error
                     (Printf.sprintf "injected publish stage %d failure" fail_at)));
            Unix.rename source destination
          in
          let result =
            I.For_test.install ~rename
              (List.map (fun (_path, _sentinel, file) -> file) files)
          in
          (match result with
          | Ok () ->
              assert_failure
                (Printf.sprintf "publish stage %d unexpectedly succeeded" fail_at)
          | Error message ->
              assert_bool "failure retains injected stage"
                (contains message
                   (Printf.sprintf "injected publish stage %d failure" fail_at)));
          List.iter
            (fun (destination, sentinel, _file) ->
              assert_equal
                ~msg:(Printf.sprintf "stage %d restored %s" fail_at destination)
                sentinel (read destination))
            files;
          assert_no_temporaries directory))
    [ 2; 3; 4; 5 ]

let suite = "a4g-fc05-contract-install" >::: [
  "install failure restores all files" >:: test_install_failure_restores_everything;
  "restore failure retains backup and reports recovery" >::
    test_restore_failure_retains_backup_and_reports_recovery;
  "successful install replaces files and cleans temporaries" >::
    test_success_replaces_files_and_cleans_temporaries;
  "publish failures at stages two through five restore all destinations" >::
    test_every_late_publish_failure_restores_five_destinations;
]

let () = run_test_tt_main suite
