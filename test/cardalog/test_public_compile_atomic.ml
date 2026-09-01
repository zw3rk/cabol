(** CardaLog public five-file publication safety.

    Alias rejection happens before source parsing or any write. Publication is
    one transaction, including injected failures at install positions 2--5. *)

open OUnit2
open Public_compile_test_support

let test_source_output_aliases_preserve_source _ =
  with_temp_dir "source-aliases" (fun root ->
      named_artifact_paths (outputs root)
      |> List.iteri (fun index (name, _path) ->
             let case_root = Filename.concat root (Printf.sprintf "%02d" index) in
             Unix.mkdir case_root 0o700;
             let local_source = Filename.concat case_root "input.clog" in
             let original = read source in
             write local_source original;
             let output = with_artifact_path (outputs case_root) name local_source in
             let result = run_compile ~source:local_source output in
             assert_equal ~printer:string_of_int
               ~msg:(name ^ " source alias: " ^ result.stderr) 2 result.status;
             assert_equal ~msg:(name ^ " source alias stdout") "" result.stdout;
             assert_bool (name ^ " source alias is reported before compile")
               (contains ~needle:"alias" (String.lowercase_ascii result.stderr));
             assert_equal ~msg:(name ^ " source bytes") original
               (read local_source);
             artifact_paths output
             |> List.filter (fun path -> not (String.equal path local_source))
             |> List.iter (fun path ->
                    assert_bool (name ^ " alias did not publish " ^ path)
                      (not (Sys.file_exists path)));
             assert_no_publication_residue case_root))

let test_normalized_source_output_aliases_preserve_source _ =
  with_temp_dir "normalized-source-aliases" (fun root ->
      named_artifact_paths (outputs root)
      |> List.iteri (fun index (name, _path) ->
             let case_root = Filename.concat root (Printf.sprintf "%02d" index) in
             Unix.mkdir case_root 0o700;
             let local_source = Filename.concat case_root "input.clog" in
             let original = read source in
             write local_source original;
             let normalized_alias = Filename.concat case_root "./input.clog" in
             let output =
               with_artifact_path (outputs case_root) name normalized_alias
             in
             let result = run_compile ~source:local_source output in
             assert_equal ~printer:string_of_int
               ~msg:(name ^ " normalized source alias: " ^ result.stderr) 2
               result.status;
             assert_equal original (read local_source);
             named_artifact_paths output
             |> List.filter (fun (label, _path) -> not (String.equal label name))
             |> List.iter (fun (_label, path) ->
                    assert_bool ("normalized alias did not publish " ^ path)
                      (not (Sys.file_exists path)));
             assert_no_publication_residue case_root))

let test_inode_source_output_aliases_preserve_source _ =
  with_temp_dir "inode-source-aliases" (fun root ->
      named_artifact_paths (outputs root)
      |> List.iteri (fun index (name, _path) ->
             let case_root = Filename.concat root (Printf.sprintf "%02d" index) in
             Unix.mkdir case_root 0o700;
             let local_source = Filename.concat case_root "input.clog" in
             let inode_alias = Filename.concat case_root "source-hardlink" in
             let original = read source in
             write local_source original;
             Unix.link local_source inode_alias;
             let output = with_artifact_path (outputs case_root) name inode_alias in
             let result = run_compile ~source:local_source output in
             assert_equal ~printer:string_of_int
               ~msg:(name ^ " inode source alias: " ^ result.stderr) 2
               result.status;
             assert_equal original (read local_source);
             assert_equal original (read inode_alias);
             named_artifact_paths output
             |> List.filter (fun (label, _path) -> not (String.equal label name))
             |> List.iter (fun (_label, path) ->
                    assert_bool ("inode alias did not publish " ^ path)
                      (not (Sys.file_exists path)));
             assert_no_publication_residue case_root))

let test_pairwise_output_aliases_publish_nothing _ =
  with_temp_dir "output-aliases" (fun root ->
      let names = named_artifact_paths (outputs root) |> List.map fst in
      unordered_pairs names
      |> List.iteri (fun index (first, second) ->
             let case_root = Filename.concat root (Printf.sprintf "%02d" index) in
             Unix.mkdir case_root 0o700;
             let shared = Filename.concat case_root "shared-output" in
             let output =
               outputs case_root |> fun value ->
               with_artifact_path value first shared |> fun value ->
               with_artifact_path value second shared
             in
             let result = run_compile ~source output in
             assert_equal ~printer:string_of_int
               ~msg:(first ^ "/" ^ second ^ ": " ^ result.stderr) 2
               result.status;
             assert_equal ~msg:(first ^ "/" ^ second ^ " stdout") ""
               result.stdout;
             assert_no_artifacts output;
             assert_no_publication_residue case_root))

let test_normalized_pairwise_output_aliases_publish_nothing _ =
  with_temp_dir "normalized-output-aliases" (fun root ->
      let names = named_artifact_paths (outputs root) |> List.map fst in
      unordered_pairs names
      |> List.iteri (fun index (first, second) ->
             let case_root = Filename.concat root (Printf.sprintf "%02d" index) in
             Unix.mkdir case_root 0o700;
             let shared = Filename.concat case_root "shared-output" in
             let normalized = Filename.concat case_root "./shared-output" in
             let output =
               outputs case_root |> fun value ->
               with_artifact_path value first shared |> fun value ->
               with_artifact_path value second normalized
             in
             let result = run_compile ~source output in
             assert_equal ~printer:string_of_int
               ~msg:(first ^ "/" ^ second ^ ": " ^ result.stderr) 2
               result.status;
             assert_no_artifacts output;
             assert_no_publication_residue case_root))

let test_inode_pairwise_output_aliases_preserve_sentinel _ =
  with_temp_dir "inode-output-aliases" (fun root ->
      let names = named_artifact_paths (outputs root) |> List.map fst in
      unordered_pairs names
      |> List.iteri (fun index (first, second) ->
             let case_root = Filename.concat root (Printf.sprintf "%02d" index) in
             Unix.mkdir case_root 0o700;
             let first_path = Filename.concat case_root "first-hardlink" in
             let second_path = Filename.concat case_root "second-hardlink" in
             let sentinel = "existing-output\n" in
             write first_path sentinel;
             Unix.link first_path second_path;
             let output =
               outputs case_root |> fun value ->
               with_artifact_path value first first_path |> fun value ->
               with_artifact_path value second second_path
             in
             let result = run_compile ~source output in
             assert_equal ~printer:string_of_int
               ~msg:(first ^ "/" ^ second ^ ": " ^ result.stderr) 2
               result.status;
             assert_equal sentinel (read first_path);
             assert_equal sentinel (read second_path);
             named_artifact_paths output
             |> List.filter (fun (label, _path) ->
                    not (String.equal label first || String.equal label second))
             |> List.iter (fun (_label, path) ->
                    assert_bool ("inode pair did not publish " ^ path)
                      (not (Sys.file_exists path)));
             assert_no_publication_residue case_root))

let test_symlink_pairwise_output_aliases_preserve_target _ =
  with_temp_dir "symlink-output-aliases" (fun root ->
      let names = named_artifact_paths (outputs root) |> List.map fst in
      unordered_pairs names
      |> List.iteri (fun index (first, second) ->
             let case_root = Filename.concat root (Printf.sprintf "%02d" index) in
             Unix.mkdir case_root 0o700;
             let target = Filename.concat case_root "target" in
             let link = Filename.concat case_root "link" in
             let sentinel = "symlink-target\n" in
             write target sentinel;
             Unix.symlink target link;
             let output =
               outputs case_root |> fun value ->
               with_artifact_path value first target |> fun value ->
               with_artifact_path value second link
             in
             let result = run_compile ~source output in
             assert_equal ~printer:string_of_int
               ~msg:(first ^ "/" ^ second ^ ": " ^ result.stderr) 2
               result.status;
             assert_equal sentinel (read target);
             assert_equal Unix.S_LNK (Unix.lstat link).Unix.st_kind;
             named_artifact_paths output
             |> List.filter (fun (label, _path) ->
                    not (String.equal label first || String.equal label second))
             |> List.iter (fun (_label, path) ->
                    assert_bool ("symlink pair did not publish " ^ path)
                      (not (Sys.file_exists path)));
             assert_no_publication_residue case_root))

let test_future_paths_through_symlinked_parent_are_aliases _ =
  with_temp_dir "future-symlink-parent" (fun root ->
      let names = named_artifact_paths (outputs root) |> List.map fst in
      unordered_pairs names
      |> List.iteri (fun index (first, second) ->
             let case_root = Filename.concat root (Printf.sprintf "%02d" index) in
             Unix.mkdir case_root 0o700;
             let real_parent = Filename.concat case_root "real" in
             let linked_parent = Filename.concat case_root "linked" in
             Unix.mkdir real_parent 0o700;
             Unix.symlink real_parent linked_parent;
             let shared = Filename.concat real_parent "future-output" in
             let linked_shared = Filename.concat linked_parent "future-output" in
             let output =
               outputs case_root |> fun value ->
               with_artifact_path value first shared |> fun value ->
               with_artifact_path value second linked_shared
             in
             let result = run_compile ~source output in
             assert_equal ~printer:string_of_int
               ~msg:(first ^ "/" ^ second ^ ": " ^ result.stderr) 2
               result.status;
             assert_equal "" result.stdout;
             assert_no_artifacts output;
             assert_equal Unix.S_LNK (Unix.lstat linked_parent).Unix.st_kind;
             assert_no_publication_residue case_root))

let test_symlinked_source_alias_preserves_source _ =
  with_temp_dir "symlink-source" (fun root ->
      named_artifact_paths (outputs root)
      |> List.iteri (fun index (name, _path) ->
             let case_root = Filename.concat root (Printf.sprintf "%02d" index) in
             Unix.mkdir case_root 0o700;
             let real_source = Filename.concat case_root "real-input.clog" in
             let linked_source = Filename.concat case_root "linked-input.clog" in
             let original = read source in
             write real_source original;
             Unix.symlink real_source linked_source;
             let output =
               with_artifact_path (outputs case_root) name real_source
             in
             let result = run_compile ~source:linked_source output in
             assert_equal ~printer:string_of_int
               ~msg:(name ^ ": " ^ result.stderr) 2 result.status;
             assert_equal original (read real_source);
             assert_equal Unix.S_LNK (Unix.lstat linked_source).Unix.st_kind;
             named_artifact_paths output
             |> List.filter (fun (label, _path) -> not (String.equal label name))
             |> List.iter (fun (_label, path) ->
                    assert_bool path (not (Sys.file_exists path)));
             assert_no_publication_residue case_root))

let test_unwritable_parent_publishes_nothing _ =
  with_temp_dir "unwritable-parent" (fun root ->
      let locked = Filename.concat root "locked" in
      Unix.mkdir locked 0o700;
      let output =
        { (outputs root) with pretty = Filename.concat locked "out.uplc" }
      in
      Unix.chmod locked 0o500;
      Fun.protect
        ~finally:(fun () -> Unix.chmod locked 0o700)
        (fun () ->
          let result = run_compile ~source output in
          assert_equal ~printer:string_of_int ~msg:result.stderr 2 result.status;
          assert_equal "" result.stdout;
          assert_bool "unwritable parent is reported"
            (contains ~needle:"Permission denied" result.stderr
            || contains ~needle:"permission denied" result.stderr);
          assert_no_artifacts output;
          assert_no_publication_residue root))

let test_forced_validation_failures_publish_nothing _ =
  with_temp_dir "forced-validation" (fun root ->
      List.iteri
        (fun index failure_kind ->
          let case_root = Filename.concat root (string_of_int index) in
          Unix.mkdir case_root 0o700;
          let output = outputs case_root in
          let environment =
            environment_with
              [ ("CABOL_CARDALOG_PUBLIC_PROFILE_TESTING", "1");
                ("CABOL_CARDALOG_TEST_FAIL_VALIDATION", failure_kind) ]
          in
          let result = run_compile ~environment ~source output in
          assert_equal ~printer:string_of_int ~msg:result.stderr 2 result.status;
          assert_equal "" result.stdout;
          assert_bool (failure_kind ^ " validation cause")
            (contains ~needle:"validation" (String.lowercase_ascii result.stderr));
          assert_no_artifacts output;
          assert_no_publication_residue case_root)
        [ "source-map"; "artifact" ])

let test_alias_preflight_precedes_invalid_source _ =
  with_temp_dir "alias-before-parse" (fun root ->
      let invalid = Filename.concat root "invalid.clog" in
      let original = "@@@\n" in
      write invalid original;
      let output = { (outputs root) with pretty = invalid } in
      let result = run_compile ~source:invalid output in
      assert_equal ~printer:string_of_int ~msg:result.stderr 2 result.status;
      assert_equal original (read invalid);
      assert_bool "alias preflight owns failure before parser"
        (contains ~needle:"alias" (String.lowercase_ascii result.stderr));
      artifact_paths output
      |> List.filter (fun path -> not (String.equal path invalid))
      |> List.iter (fun path -> assert_bool path (not (Sys.file_exists path)));
      assert_no_publication_residue root)

let test_forced_install_failures_rollback_positions_two_to_five _ =
  with_temp_dir "forced-rollback" (fun root ->
      List.iter
        (fun position ->
          let case_root = Filename.concat root (string_of_int position) in
          Unix.mkdir case_root 0o700;
          let output = outputs case_root in
          let sentinels =
            named_artifact_paths output
            |> List.mapi (fun index (name, path) ->
                   let sentinel = Printf.sprintf "old-%s-%d\n" name index in
                   write path sentinel;
                   (path, sentinel))
          in
          let environment =
            environment_with
              [ ("CABOL_CARDALOG_PUBLIC_PROFILE_TESTING", "1");
                ("CABOL_CARDALOG_TEST_FAIL_RENAME_AT", string_of_int position) ]
          in
          let result = run_compile ~environment ~source output in
          assert_equal ~printer:string_of_int ~msg:result.stderr 2 result.status;
          assert_equal ~msg:"forced failure stdout" "" result.stdout;
          assert_bool "forced failure cause is retained"
            (contains ~needle:"injected" (String.lowercase_ascii result.stderr));
          List.iter
            (fun (path, sentinel) -> assert_equal sentinel (read path))
            sentinels;
          assert_no_publication_residue case_root)
        [ 2; 3; 4; 5 ])

let test_every_directory_destination_preserves_other_files _ =
  with_temp_dir "directory-destinations" (fun root ->
      named_artifact_paths (outputs root)
      |> List.iteri (fun index (directory_label, _path) ->
             let case_root = Filename.concat root (Printf.sprintf "%02d" index) in
             Unix.mkdir case_root 0o700;
             let output = outputs case_root in
             let sentinels =
               named_artifact_paths output
               |> List.filter_map (fun (label, path) ->
                      if String.equal label directory_label then (
                        Unix.mkdir path 0o700;
                        None)
                      else
                        let sentinel = "old-" ^ label ^ "\n" in
                        write path sentinel;
                        Some (path, sentinel))
             in
             let result = run_compile ~source output in
             assert_equal ~printer:string_of_int
               ~msg:(directory_label ^ ": " ^ result.stderr) 2 result.status;
             assert_equal ~msg:(directory_label ^ " stdout") "" result.stdout;
             List.iter
               (fun (path, sentinel) -> assert_equal sentinel (read path))
               sentinels;
             let directory_path =
               named_artifact_paths output |> List.assoc directory_label
             in
             assert_equal Unix.S_DIR (Unix.lstat directory_path).Unix.st_kind;
             assert_equal [] (Sys.readdir directory_path |> Array.to_list);
             assert_no_publication_residue case_root))

let test_blueprint_pluc_output_is_contained _ =
  with_temp_dir "contained-pluc" (fun root ->
      let bin = Filename.concat root "bin" in
      Unix.mkdir bin 0o700;
      let fake_pluc = Filename.concat bin "pluc" in
      write fake_pluc
        "#!/bin/sh\nexec /bin/dd if=/dev/zero bs=1048576 count=5 2>/dev/null\n";
      Unix.chmod fake_pluc 0o700;
      let local_source = Filename.concat root "input.clog" in
      let original = read source in
      write local_source original;
      let output = outputs root in
      let result =
        run_compile ~environment:(environment_with [ ("PATH", bin) ])
          ~source:local_source output
      in
      assert_equal ~printer:string_of_int ~msg:result.stderr 2 result.status;
      assert_equal ~msg:"contained pluc stdout" "" result.stdout;
      assert_bool "contained pluc diagnostic stays bounded"
        (String.length result.stderr < 4096);
      assert_bool "contained pluc failure retains the output-limit cause"
        (contains ~needle:"output limit" result.stderr);
      assert_equal ~msg:"contained pluc preserves source" original
        (read local_source);
      assert_no_artifacts output;
      assert_no_publication_residue root)

let suite =
  "cardalog-public-compile-atomic"
  >::: [
         "source-output aliases preserve source"
         >:: test_source_output_aliases_preserve_source;
         "normalized source-output aliases preserve source"
         >:: test_normalized_source_output_aliases_preserve_source;
         "inode source-output aliases preserve source"
         >:: test_inode_source_output_aliases_preserve_source;
         "all pairwise output aliases publish nothing"
         >:: test_pairwise_output_aliases_publish_nothing;
         "normalized pairwise output aliases publish nothing"
         >:: test_normalized_pairwise_output_aliases_publish_nothing;
         "inode pairwise aliases preserve sentinels"
         >:: test_inode_pairwise_output_aliases_preserve_sentinel;
         "symlink pairwise aliases preserve target"
         >:: test_symlink_pairwise_output_aliases_preserve_target;
         "future paths through a symlinked parent alias"
         >:: test_future_paths_through_symlinked_parent_are_aliases;
         "symlinked source aliases preserve source"
         >:: test_symlinked_source_alias_preserves_source;
         "unwritable destination parent publishes nothing"
         >:: test_unwritable_parent_publishes_nothing;
         "forced source-map and artifact validation failures publish nothing"
         >:: test_forced_validation_failures_publish_nothing;
         "alias preflight precedes invalid-source parsing"
         >:: test_alias_preflight_precedes_invalid_source;
         "forced install failures 2--5 roll back"
         >:: test_forced_install_failures_rollback_positions_two_to_five;
         "directory destinations preserve other files"
         >:: test_every_directory_destination_preserves_other_files;
         "blueprint pluc output is contained"
         >:: test_blueprint_pluc_output_is_contained;
       ]

let () = run_test_tt_main suite
