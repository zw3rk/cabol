(** Retained For_test coverage for public-profile publication rollback.

    Forced stage 2–5 failures use {!Public_compile_publish.For_test} rename
    injection. The installed [karda] executable never sees this seam and has
    no environment switch. *)

open OUnit2

module P = Public_compile_publish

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

type initial_destination = Absent | Existing of string

let assert_exact_workspace ~label root files =
  let expected_names =
    files
    |> List.filter_map (fun (destination, initial, _contents) ->
           match initial with
           | Absent -> None
           | Existing _ -> Some (Filename.basename destination))
    |> List.sort String.compare
  in
  let actual_names =
    Sys.readdir root |> Array.to_list |> List.sort String.compare
  in
  assert_equal ~msg:(label ^ " exact workspace entries")
    ~printer:(String.concat ",") expected_names actual_names;
  List.iter
    (fun (destination, initial, _contents) ->
      match initial with
      | Absent ->
          assert_bool (label ^ " removed new destination " ^ destination)
            (not (Sys.file_exists destination))
      | Existing original ->
          assert_equal ~msg:(label ^ " restored original " ^ destination)
            original (read destination))
    files

let forced_failure_case ~layout ~initial fail_at =
  Printf.sprintf "%s destinations, stage %d failure" layout fail_at
  >:: fun _ ->
  with_temp_dir
    (Printf.sprintf "%s-stage-%d" layout fail_at)
    (fun root ->
      let files =
        List.mapi
          (fun index initial ->
            let destination =
              Filename.concat root (Printf.sprintf "artifact-%d" (index + 1))
            in
            (match initial with
            | Absent -> ()
            | Existing original -> write destination original);
            (destination, initial, Printf.sprintf "new-%d\n" (index + 1)))
          initial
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
        P.For_test.publish ~rename
          (List.map
             (fun (destination, _initial, contents) -> (destination, contents))
             files)
      in
      (match result with
      | Ok () ->
          assert_failure
            (Printf.sprintf "publish stage %d unexpectedly succeeded" fail_at)
      | Error message ->
          assert_bool "failure retains injected stage"
            (contains
               ~needle:
                 (Printf.sprintf "injected publish stage %d failure" fail_at)
               message));
      assert_exact_workspace
        ~label:(Printf.sprintf "%s stage %d" layout fail_at)
        root files)

let initially_absent = List.init 5 (fun _ -> Absent)

let mixed_initial =
  [ Absent;
    Existing "old-2\000with-binary\n";
    Absent;
    Existing "old-4\r\nbyte-for-byte\255";
    Absent ]

let forced_absent_and_mixed_cases =
  List.concat_map
    (fun fail_at ->
      [ forced_failure_case ~layout:"all-absent" ~initial:initially_absent
          fail_at;
        forced_failure_case ~layout:"mixed" ~initial:mixed_initial fail_at ])
    [ 2; 3; 4; 5 ]

let make_files root initial =
  List.mapi
    (fun index initial ->
      let destination =
        Filename.concat root (Printf.sprintf "artifact-%d" (index + 1))
      in
      (match initial with
      | Absent -> ()
      | Existing original -> write destination original);
      (destination, initial, Printf.sprintf "new-%d\n" (index + 1)))
    initial

let publish_for_test ~label ~rename files =
  match
    P.For_test.publish ~rename
      (List.map
         (fun (destination, _initial, contents) -> (destination, contents))
         files)
  with
  | result -> result
  | exception exn ->
      assert_failure
        (Printf.sprintf "%s leaked %s instead of returning Error" label
           (Printexc.to_string exn))

let assert_publication_error ~label ~needle = function
  | Ok () -> assert_failure (label ^ " unexpectedly succeeded")
  | Error message ->
      assert_bool (label ^ " retains the injected failure")
        (contains ~needle message)

let post_effect_publish_case fail_at =
  Printf.sprintf "post-effect publish stage %d is fully rolled back" fail_at
  >:: fun _ ->
  with_temp_dir (Printf.sprintf "post-effect-stage-%d" fail_at) (fun root ->
      let initial =
        List.init 5 (fun index ->
            if index + 1 = fail_at then Absent
            else if index mod 2 = 0 then
              Existing
                (Printf.sprintf "old-%d\000binary\r\n\255" (index + 1))
            else Absent)
      in
      let files = make_files root initial in
      let publish_step = ref 0 in
      let injected =
        Printf.sprintf "injected post-effect publish stage %d failure" fail_at
      in
      let rename source destination =
        if is_suffix ".stage" source then (
          incr publish_step;
          Unix.rename source destination;
          if !publish_step = fail_at then raise (Sys_error injected))
        else Unix.rename source destination
      in
      publish_for_test
        ~label:(Printf.sprintf "post-effect publish stage %d" fail_at)
        ~rename files
      |> assert_publication_error
           ~label:(Printf.sprintf "post-effect publish stage %d" fail_at)
           ~needle:injected;
      assert_exact_workspace
        ~label:(Printf.sprintf "post-effect publish stage %d" fail_at)
        root files)

let test_post_effect_first_backup_is_fully_rolled_back _ =
  with_temp_dir "post-effect-first-backup" (fun root ->
      let initial =
        [ Existing "first-original\000binary\r\n\255";
          Absent;
          Existing "third-original\n";
          Absent;
          Existing "fifth-original\000" ]
      in
      let files = make_files root initial in
      let backup_step = ref 0 in
      let injected = "injected post-effect first backup failure" in
      let rename source destination =
        if is_suffix ".backup" destination then (
          incr backup_step;
          Unix.rename source destination;
          if !backup_step = 1 then raise (Sys_error injected))
        else Unix.rename source destination
      in
      publish_for_test ~label:"post-effect first backup" ~rename files
      |> assert_publication_error ~label:"post-effect first backup"
           ~needle:injected;
      assert_exact_workspace ~label:"post-effect first backup" root files)

type restore_failure_timing = Before_effect | After_effect

let restore_exception_case timing =
  let timing_label =
    match timing with
    | Before_effect -> "pre-effect"
    | After_effect -> "post-effect"
  in
  Printf.sprintf "%s restore exception is contained" timing_label >:: fun _ ->
  with_temp_dir (timing_label ^ "-restore") (fun root ->
      let initial =
        List.init 5 (fun index ->
            Existing
              (Printf.sprintf "old-%d\000restore\r\n\255" (index + 1)))
      in
      let files = make_files root initial in
      let publish_step = ref 0 in
      let restore_step = ref 0 in
      let publish_injected = "injected publish failure requiring restore" in
      let restore_injected =
        Printf.sprintf "injected %s restore failure" timing_label
      in
      let rename source destination =
        if is_suffix ".stage" source then (
          incr publish_step;
          if !publish_step = 2 then raise (Sys_error publish_injected)
          else Unix.rename source destination)
        else if is_suffix ".backup" source then (
          incr restore_step;
          if !restore_step = 1 then (
            (match timing with
            | Before_effect -> ()
            | After_effect -> Unix.rename source destination);
            raise (Sys_error restore_injected))
          else Unix.rename source destination)
        else Unix.rename source destination
      in
      publish_for_test ~label:(timing_label ^ " restore") ~rename files
      |> assert_publication_error ~label:(timing_label ^ " restore")
           ~needle:publish_injected;
      assert_exact_workspace ~label:(timing_label ^ " restore") root files)

let post_effect_publish_cases = List.init 5 (fun index -> post_effect_publish_case (index + 1))

let suite =
  "karda-public-compile-publish"
  >::: ([
          "successful publish replaces files and cleans temporaries"
          >:: test_success_replaces_files_and_cleans_temporaries;
          "publish failures at stages two through five restore all destinations"
          >:: test_forced_stages_two_through_five_restore_sentinels;
          "post-effect first backup is fully rolled back"
          >:: test_post_effect_first_backup_is_fully_rolled_back;
          restore_exception_case Before_effect;
          restore_exception_case After_effect;
        ]
       @ forced_absent_and_mixed_cases
       @ post_effect_publish_cases)

let () = run_test_tt_main suite
