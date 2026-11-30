(** Atomic two-output publication: [-o] UPLC and [--map-output] must publish
    together or not at all. On failure both pre-existing destinations stay
    byte-identical (including destination symlinks, broken or live) and no
    [.tmp-]/[.stage]/[.backup] debris remains.

    Retained cases exercise post-first-rename rollback for the map-symlink
    topology, broken UPLC destination symlinks, and final UPLC symlinks that
    must restore as the link rather than overwriting the link target. *)

open OUnit2

(** FAM-1: the publication-rollback scenarios compile a locked FC01 vesting
    claim (mirrors examples/family/contracts/FC01-vesting/karda/claim.karda,
    the forward surface) so compilation succeeds and the tests exercise the
    publication path. Lane 90 r39 (review r38 N1): the retired
    --beneficiary/--minimum/--deadline flags refuse with KARD-E2420, so the
    scenarios compile flag-free (the artifact never depended on the flags). *)
let fc01_source =
  "/ FC01 vesting claim — locked Karda module form (FAM-1 forward surface).\n\
   imports:`PlutusV3`VestingDatumV1;\n\
   claimLogic:{[tx;datum]\n\
  \  signed:(datum`beneficiary) in tx`signatories;\n\
  \  unlocked:tx[`validity;`from]>=datum`deadline;\n\
  \  require[\"vesting claim failed\";signed & unlocked];\n\
  \  1b\n\
  \ };\n\
   compiledValidator:PlutusV3.spendingValidator[\n\
  \  VestingDatumV1.VestingDatum;\n\
  \  claimLogic\n\
   ];\n\
   PlutusV3.exportValidator[`compiledValidator;compiledValidator];\n"

let karda_exe =
  let path = Ox_cli_path_review_blockers.path in
  if not (Sys.file_exists path) then
    failwith ("ox-review-blockers: missing CLI build dep: " ^ path);
  path

let write_file path text =
  let oc = open_out_bin path in
  Fun.protect ~finally:(fun () -> close_out_noerr oc) (fun () ->
      output_string oc text)

let read_file path =
  let ic = open_in_bin path in
  Fun.protect ~finally:(fun () -> close_in_noerr ic) (fun () ->
      really_input_string ic (in_channel_length ic))

let remove path = try Sys.remove path with _ -> ()

let includes text part =
  let n = String.length part in
  if n = 0 then true
  else
    let rec loop i =
      i + n <= String.length text
      && (String.sub text i n = part || loop (i + 1))
    in
    loop 0

let list_tmp_debris directory =
  if not (Sys.file_exists directory) then []
  else
    let entries = Array.to_list (Sys.readdir directory) in
    List.filter
      (fun name ->
        includes name ".tmp-" || includes name ".stage"
        || includes name ".backup")
      entries

let close_fd_noerr fd = try Unix.close fd with Unix.Unix_error _ -> ()

let run_karda_cli ~stdout_path ~stderr_path args =
  let stdout_fd =
    Unix.openfile stdout_path [ Unix.O_WRONLY; Unix.O_CREAT; Unix.O_TRUNC ] 0o600
  in
  let stderr_fd =
    Unix.openfile stderr_path [ Unix.O_WRONLY; Unix.O_CREAT; Unix.O_TRUNC ] 0o600
  in
  Fun.protect
    ~finally:(fun () ->
      close_fd_noerr stdout_fd;
      close_fd_noerr stderr_fd)
    (fun () ->
      let argv = Array.of_list (karda_exe :: args) in
      let pid =
        Unix.create_process karda_exe argv Unix.stdin stdout_fd stderr_fd
      in
      let _, status = Unix.waitpid [] pid in
      match status with
      | Unix.WEXITED code -> code
      | Unix.WSIGNALED s | Unix.WSTOPPED s -> 128 + s)

let assert_structured_failure ~stdout ~stderr ~code =
  assert_equal ~msg:"publication failure empty stdout" "" stdout;
  assert_equal ~msg:"publication failure exits 1" ~printer:string_of_int 1 code;
  assert_bool "stderr carries stable karda compile: prefix"
    (includes stderr "karda compile:");
  assert_bool "stderr must not report an uncaught Fatal error"
    (not (includes stderr "Fatal error"));
  assert_bool "successful rollback leaves no rollback incomplete marker"
    (not (includes stderr "rollback incomplete"))

let with_publish_workspace f =
  let marker = Filename.temp_file "karda-ox-publish" ".dir" in
  let directory = marker ^ ".private" in
  Unix.mkdir directory 0o700;
  let real_dir = Filename.concat directory "real_dir" in
  let map_link = Filename.concat directory "map_link" in
  let source_path = Filename.concat directory "source.karda" in
  let uplc_under_link = Filename.concat map_link "artifact.uplc" in
  let uplc_real = Filename.concat real_dir "artifact.uplc" in
  let stdout_path = Filename.concat directory "stdout" in
  let stderr_path = Filename.concat directory "stderr" in
  Fun.protect
    ~finally:(fun () ->
      List.iter remove
        [ source_path; uplc_real; stdout_path; stderr_path; marker; map_link ];
      (try
         Array.iter
           (fun name -> remove (Filename.concat real_dir name))
           (Sys.readdir real_dir)
       with _ -> ());
      (try
         Array.iter
           (fun name -> remove (Filename.concat directory name))
           (Sys.readdir directory)
       with _ -> ());
      (try Unix.rmdir real_dir with _ -> ());
      (try Unix.rmdir directory with _ -> ()))
    (fun () ->
      Unix.mkdir real_dir 0o700;
      f
        ~directory ~real_dir ~map_link ~source_path ~uplc_under_link ~uplc_real
        ~stdout_path ~stderr_path)

let compile_fc01_publish ~source_path ~uplc_path ~map_path ~stdout_path
    ~stderr_path =
  write_file source_path fc01_source;
  run_karda_cli ~stdout_path ~stderr_path
    [ "compile"; source_path; "-o"; uplc_path; "--map-output"; map_path ]

let test_publication_map_symlink_dir_uplc_below _ =
  with_publish_workspace
    (fun ~directory ~real_dir ~map_link ~source_path ~uplc_under_link ~uplc_real
         ~stdout_path ~stderr_path ->
      let uplc_sentinel = "existing-uplc-sentinel\n" in
      write_file uplc_real uplc_sentinel;
      Unix.symlink real_dir map_link;
      let code =
        compile_fc01_publish ~source_path ~uplc_path:uplc_under_link
          ~map_path:map_link ~stdout_path ~stderr_path
      in
      let stdout = read_file stdout_path in
      let stderr = read_file stderr_path in
      assert_equal ~msg:"UPLC sentinel byte-identical" uplc_sentinel
        (read_file uplc_real);
      assert_bool "map destination remains symlink to directory"
        (let st = Unix.lstat map_link in
         st.Unix.st_kind = Unix.S_LNK
         && (Unix.stat map_link).Unix.st_kind = Unix.S_DIR);
      assert_equal ~msg:"no stage/backup/tmp debris in workspace" []
        (list_tmp_debris directory @ list_tmp_debris real_dir);
      assert_structured_failure ~stdout ~stderr ~code)

let test_publication_preserves_broken_uplc_symlink _ =
  with_publish_workspace
    (fun ~directory ~real_dir ~map_link ~source_path ~uplc_under_link ~uplc_real
         ~stdout_path ~stderr_path ->
      let missing = Filename.concat real_dir "missing-target" in
      Unix.symlink missing uplc_real;
      Unix.symlink real_dir map_link;
      assert_bool "fixture broken symlink is invisible to Sys.file_exists"
        (not (Sys.file_exists uplc_real));
      assert_equal ~msg:"fixture broken symlink lstat"
        Unix.S_LNK (Unix.lstat uplc_real).Unix.st_kind;
      let code =
        compile_fc01_publish ~source_path ~uplc_path:uplc_under_link
          ~map_path:map_link ~stdout_path ~stderr_path
      in
      let stdout = read_file stdout_path in
      let stderr = read_file stderr_path in
      assert_equal ~msg:"broken UPLC symlink restored"
        Unix.S_LNK (Unix.lstat uplc_real).Unix.st_kind;
      assert_equal ~msg:"broken UPLC symlink target restored" missing
        (Unix.readlink uplc_real);
      assert_bool "map destination remains symlink to directory"
        ((Unix.lstat map_link).Unix.st_kind = Unix.S_LNK);
      assert_equal ~msg:"no stage/backup/tmp debris in workspace" []
        (list_tmp_debris directory @ list_tmp_debris real_dir);
      assert_structured_failure ~stdout ~stderr ~code)

let test_publication_restores_uplc_symlink_not_target _ =
  with_publish_workspace
    (fun ~directory ~real_dir ~map_link ~source_path ~uplc_under_link ~uplc_real
         ~stdout_path ~stderr_path ->
      let target = Filename.concat real_dir "uplc-target" in
      let target_sentinel = "link-target-sentinel\n" in
      write_file target target_sentinel;
      Unix.symlink target uplc_real;
      Unix.symlink real_dir map_link;
      let code =
        compile_fc01_publish ~source_path ~uplc_path:uplc_under_link
          ~map_path:map_link ~stdout_path ~stderr_path
      in
      let stdout = read_file stdout_path in
      let stderr = read_file stderr_path in
      assert_equal ~msg:"UPLC destination restored as symlink"
        Unix.S_LNK (Unix.lstat uplc_real).Unix.st_kind;
      assert_equal ~msg:"UPLC symlink target path restored" target
        (Unix.readlink uplc_real);
      assert_equal ~msg:"UPLC symlink target bytes untouched" target_sentinel
        (read_file target);
      assert_bool "map destination remains symlink to directory"
        ((Unix.lstat map_link).Unix.st_kind = Unix.S_LNK);
      assert_equal ~msg:"no stage/backup/tmp debris in workspace" []
        (list_tmp_debris directory @ list_tmp_debris real_dir);
      assert_structured_failure ~stdout ~stderr ~code)

let suite =
  "ox-review-blockers-p0"
  >::: [ "publication rollback map-symlink-dir with UPLC below"
         >:: test_publication_map_symlink_dir_uplc_below;
         "publication preserves broken UPLC destination symlink"
         >:: test_publication_preserves_broken_uplc_symlink;
         "publication restores UPLC symlink not its target"
         >:: test_publication_restores_uplc_symlink_not_target ]

let () = run_test_tt_main suite
