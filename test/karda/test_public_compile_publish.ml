(** Retained For_test coverage for public-profile publication rollback.

    Forced stage 2–5 failures use {!Public_compile_publish.For_test} rename
    injection. The installed [karda] executable never sees this seam and has
    no environment switch. *)

open OUnit2

module P = Cabol_karda.Public_compile_publish

let read path = In_channel.with_open_bin path In_channel.input_all

let write path contents =
  Out_channel.with_open_bin path (fun channel -> output_string channel contents)


let rec remove_tree path =
  if Sys.file_exists path then
    match (Unix.lstat path).Unix.st_kind with
    | Unix.S_DIR ->
        Array.iter
          (fun name -> remove_tree (Filename.concat path name))
          (Sys.readdir path);
        Unix.rmdir path
    | _ -> Sys.remove path

let with_temp_dir label f =
  let root = Filename.temp_file ("karda-public-publish-" ^ label ^ "-") "" in
  Sys.remove root;
  Unix.mkdir root 0o700;
  Fun.protect ~finally:(fun () -> remove_tree root) (fun () -> f root)

let contains ~needle text =
  let needle_length = String.length needle in
  let rec loop index =
    index + needle_length <= String.length text
    &&
    (String.sub text index needle_length = needle || loop (index + 1))
  in
  needle_length = 0 || loop 0

let is_suffix suffix value =
  let value_length = String.length value in
  let suffix_length = String.length suffix in
  value_length >= suffix_length
  && String.sub value (value_length - suffix_length) suffix_length = suffix

let assert_no_publication_residue root =
  Sys.readdir root
  |> Array.iter (fun name ->
         assert_bool ("unexpected publication residue: " ^ name)
           (not (String.starts_with ~prefix:".karda-public-" name)))

let test_success_replaces_files_and_cleans_temporaries _ =
  with_temp_dir "success" (fun root ->
      let existing = Filename.concat root "existing" in
      let created = Filename.concat root "created" in
      write existing "old\n";
      match
        P.publish
          [ (existing, "replacement\n"); (created, "created\n") ]
      with
      | Error message -> assert_failure ("publish failed: " ^ message)
      | Ok () ->
          assert_equal "replacement\n" (read existing);
          assert_equal "created\n" (read created);
          assert_no_publication_residue root)

let test_forced_stages_two_through_five_restore_sentinels _ =
  List.iter
    (fun fail_at ->
      with_temp_dir (Printf.sprintf "stage-%d" fail_at) (fun root ->
          let files =
            List.init 5 (fun index ->
                let destination =
                  Filename.concat root
                    (Printf.sprintf "artifact-%d" (index + 1))
                in
                let sentinel = Printf.sprintf "old-%d\n" (index + 1) in
                write destination sentinel;
                (destination, sentinel, Printf.sprintf "new-%d\n" (index + 1)))
          in
          let publish_step = ref 0 in
          let rename source destination =
            if is_suffix ".stage" source then (
              incr publish_step;
              if !publish_step = fail_at then
                raise
                  (Sys_error
                     (Printf.sprintf "injected publish stage %d failure"
                        fail_at)));
            Unix.rename source destination
          in
          let result =
            P.For_test.publish ~rename
              (List.map
                 (fun (destination, _sentinel, contents) ->
                   (destination, contents))
                 files)
          in
          (match result with
          | Ok () ->
              assert_failure
                (Printf.sprintf "publish stage %d unexpectedly succeeded"
                   fail_at)
          | Error message ->
              assert_bool "failure retains injected stage"
                (contains ~needle:
                   (Printf.sprintf "injected publish stage %d failure" fail_at)
                   message));
          List.iter
            (fun (destination, sentinel, _contents) ->
              assert_equal
                ~msg:(Printf.sprintf "stage %d restored %s" fail_at destination)
                sentinel (read destination))
            files;
          assert_no_publication_residue root))
    [ 2; 3; 4; 5 ]

let suite =
  "karda-public-compile-publish"
  >::: [
         "successful publish replaces files and cleans temporaries"
         >:: test_success_replaces_files_and_cleans_temporaries;
         "publish failures at stages two through five restore all destinations"
         >:: test_forced_stages_two_through_five_restore_sentinels;
       ]

let () = run_test_tt_main suite
