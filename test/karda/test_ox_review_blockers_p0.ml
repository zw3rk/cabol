(** Atomic two-output publication: [-o] UPLC and [--map-output] must publish
    together or not at all. On failure both pre-existing destinations stay
    byte-identical and no [.tmp-]/[.stage]/[.backup] debris remains.

    Retained case: [--map-output] is a symlink to a directory and [-o] is a
    path below that symlink. Preflight accepts the layout; a partial publish
    must not replace the symlink or leave mixed generations. *)

open OUnit2

let fc01_source =
  "credentials: credential' tx`outputs`address\n\
   matches: credentials = datum`beneficiary\n\
   selected: tx`outputs`value where matches\n\
   paid: +/ selected\n\
   paid_lovelace: lovelace' paid\n\
   paid_enough: paid_lovelace >= datum`amount\n\
   unlocked: tx`validity`from >= datum`deadline\n\
   claim_ok: paid_enough & unlocked\n\
   require[\"vesting claim failed\"] claim_ok"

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

let test_publication_map_symlink_dir_uplc_below _ =
  let marker = Filename.temp_file "karda-ox-publish-symlink" ".dir" in
  let directory = marker ^ ".private" in
  Unix.mkdir directory 0o700;
  let real_dir = Filename.concat directory "real_dir" in
  let map_link = Filename.concat directory "map_link" in
  let source_path = Filename.concat directory "source.karda" in
  let uplc_under_link = Filename.concat map_link "artifact.uplc" in
  let uplc_real = Filename.concat real_dir "artifact.uplc" in
  let stdout_path = Filename.concat directory "stdout" in
  let stderr_path = Filename.concat directory "stderr" in
  let uplc_sentinel = "existing-uplc-sentinel\n" in
  Fun.protect
    ~finally:(fun () ->
      List.iter remove
        [ source_path; uplc_real; stdout_path; stderr_path; marker; map_link ];
      (try
         Array.iter
           (fun name -> remove (Filename.concat real_dir name))
           (Sys.readdir real_dir)
       with _ -> ());
      (try Unix.rmdir real_dir with _ -> ());
      (try Unix.rmdir directory with _ -> ()))
    (fun () ->
      Unix.mkdir real_dir 0o700;
      write_file uplc_real uplc_sentinel;
      Unix.symlink real_dir map_link;
      write_file source_path fc01_source;
      let code =
        run_karda_cli ~stdout_path ~stderr_path
          [ "compile"; source_path; "-o"; uplc_under_link; "--map-output";
            map_link; "--beneficiary"; "ox-publish-ben"; "--minimum"; "5";
            "--deadline"; "10" ]
      in
      let stdout = read_file stdout_path in
      let stderr = read_file stderr_path in
      (* State preservation first: partial publish is the primary RED. *)
      assert_equal ~msg:"UPLC sentinel byte-identical" uplc_sentinel
        (read_file uplc_real);
      assert_bool "map destination remains symlink to directory"
        (let st = Unix.lstat map_link in
         st.Unix.st_kind = Unix.S_LNK
         && (Unix.stat map_link).Unix.st_kind = Unix.S_DIR);
      assert_equal ~msg:"no stage/backup/tmp debris in workspace" []
        (list_tmp_debris directory @ list_tmp_debris real_dir);
      assert_equal ~msg:"publication failure empty stdout" "" stdout;
      assert_equal ~msg:"publication failure exits 1" ~printer:string_of_int 1
        code;
      assert_bool "stderr carries stable karda compile: prefix"
        (includes stderr "karda compile:");
      assert_bool "stderr must not report an uncaught Fatal error"
        (not (includes stderr "Fatal error")))

let suite =
  "ox-review-blockers-p0"
  >::: [ "publication rollback map-symlink-dir with UPLC below"
         >:: test_publication_map_symlink_dir_uplc_below ]

let () = run_test_tt_main suite
