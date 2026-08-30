(** OX generic artifact-publication P0 — durable contract for
    [adabasic compile -o OUT --source-map]:

    - Publication of UPLC and the requested map is one transaction via
      [Adabasic_contract_install]; a map-path directory failure leaves any
      pre-existing OUT sentinel (or absent OUT) unchanged and prints no
      success stdout.
    - [-o] that aliases the source path (same path or symlink-to-source) is
      refused before any write.
    - Hostile [REJECT] sources leave pre-existing OUT / OUT.map sentinels
      byte-identical and print no success summary.
    - Successful [ACCEPT] publishes nonempty UPLC together with a
      [Cabol_backend.Source_map_v3_reader]-validated map, then prints the
      success summary.
    - No [.adabasic-contract-*.stage] / [.backup] debris remains.

    Companion gate: [test_a4g_fc05_contract_install] (injected second-rename
    rollback). This suite drives the real [adabasic_main] executable and does
    not re-implement install rollback internals. *)

open OUnit2

(** Prefer the dune-generated realpath build dep so [dune exec] from a clean
    archive builds and locates [adabasic_main.exe]; env remains an override. *)
let cli_path =
  match Sys.getenv_opt "ADABASIC_GENERIC_ATOMIC_CLI" with
  | Some path -> path
  | None ->
      let path = Ox_cli_path_generic_atomic.path in
      if not (Sys.file_exists path) then
        failwith ("generic-atomic: missing CLI build dep: " ^ path);
      path

let accept_source =
  {|CONTRACT AtomicAccept
TARGET Cardano.PlutusV3
VALIDATOR Main SPENDING
ACCEPT
END VALIDATOR
END CONTRACT
|}

let reject_source =
  {|CONTRACT AtomicReject
TARGET Cardano.PlutusV3
VALIDATOR Main SPENDING
REJECT "no"
END VALIDATOR
END CONTRACT
|}

let remove_noerr path = try Sys.remove path with Sys_error _ -> ()

let write_bytes path contents =
  let channel = open_out_bin path in
  Fun.protect
    ~finally:(fun () -> close_out_noerr channel)
    (fun () -> output_string channel contents; flush channel)

let read_bytes path = In_channel.with_open_bin path In_channel.input_all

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
  let directory =
    let path = Filename.temp_file "adabasic-generic-atomic-" ".directory" in
    remove_noerr path;
    Unix.mkdir path 0o700;
    path
  in
  Fun.protect ~finally:(fun () -> remove_tree directory) (fun () -> f directory)

let path directory name = Filename.concat directory name

let includes text part =
  let n = String.length part in
  if n = 0 then true
  else
    let rec loop i =
      i + n <= String.length text
      && (String.sub text i n = part || loop (i + 1))
    in
    loop 0

let close_fd_noerr fd = try Unix.close fd with Unix.Unix_error _ -> ()

let waitpid_nointr pid =
  let rec loop () =
    try Unix.waitpid [] pid with
    | Unix.Unix_error (Unix.EINTR, _, _) -> loop ()
  in
  loop ()

let status_code = function
  | Unix.WEXITED code -> code
  | Unix.WSIGNALED signal -> 128 + signal
  | Unix.WSTOPPED signal -> 128 + signal

let run_cli args =
  assert_bool ("adabasic CLI missing at " ^ cli_path) (Sys.file_exists cli_path);
  let stdout_path = Filename.temp_file "adabasic-generic-atomic-" ".stdout" in
  let stderr_path = Filename.temp_file "adabasic-generic-atomic-" ".stderr" in
  let stdout_fd =
    Unix.openfile stdout_path [ Unix.O_WRONLY; Unix.O_TRUNC ] 0o600
  in
  let stderr_fd =
    Unix.openfile stderr_path [ Unix.O_WRONLY; Unix.O_TRUNC ] 0o600
  in
  let stdout_open = ref true in
  let stderr_open = ref true in
  let child = ref None in
  let cleanup () =
    if !stdout_open then (
      close_fd_noerr stdout_fd;
      stdout_open := false);
    if !stderr_open then (
      close_fd_noerr stderr_fd;
      stderr_open := false);
    remove_noerr stdout_path;
    remove_noerr stderr_path
  in
  try
    let argv = Array.of_list (cli_path :: args) in
    let pid = Unix.create_process cli_path argv Unix.stdin stdout_fd stderr_fd in
    child := Some pid;
    close_fd_noerr stdout_fd;
    stdout_open := false;
    close_fd_noerr stderr_fd;
    stderr_open := false;
    let _, status = waitpid_nointr pid in
    child := None;
    let result = (status_code status, read_bytes stdout_path, read_bytes stderr_path) in
    cleanup ();
    result
  with exn ->
    (match !child with
     | None -> ()
     | Some pid ->
         (try ignore (waitpid_nointr pid) with Unix.Unix_error _ -> ());
         child := None);
    cleanup ();
    raise exn

let is_suffix suffix value =
  let value_length = String.length value in
  let suffix_length = String.length suffix in
  value_length >= suffix_length
  && String.sub value (value_length - suffix_length) suffix_length = suffix

let assert_no_install_debris directory =
  let rec walk dir =
    Array.iter
      (fun name ->
        let full = Filename.concat dir name in
        match (Unix.lstat full).Unix.st_kind with
        | Unix.S_DIR -> walk full
        | _ ->
            assert_bool ("unexpected install stage debris: " ^ full)
              (not (is_suffix ".stage" name && includes name "adabasic-contract"));
            assert_bool ("unexpected install backup debris: " ^ full)
              (not (is_suffix ".backup" name && includes name "adabasic-contract")))
      (Sys.readdir dir)
  in
  walk directory

let compile_to ~source ~output =
  [ "compile"; source; "-o"; output; "--source-map" ]

(* —— 1. OUT sentinel + OUT.map directory —— *)

let test_map_directory_preserves_out_sentinel _ =
  with_directory (fun directory ->
      let source = path directory "accept.abas" in
      let output = path directory "OUT" in
      let map_path = output ^ ".map" in
      write_bytes source accept_source;
      write_bytes output "SENTINEL-OUT\n";
      Unix.mkdir map_path 0o700;
      let code, stdout, _stderr = run_cli (compile_to ~source ~output) in
      assert_equal ~msg:"map-directory failure exits 1" ~printer:string_of_int 1
        code;
      assert_equal ~msg:"stdout exactly empty" ~printer:(fun s -> String.escaped s)
        "" stdout;
      assert_equal ~msg:"OUT sentinel preserved" ~printer:(fun s -> s)
        "SENTINEL-OUT\n" (read_bytes output);
      assert_bool "OUT.map remains a directory"
        (Sys.file_exists map_path
        && (Unix.lstat map_path).Unix.st_kind = Unix.S_DIR);
      assert_no_install_debris directory)

(* —— 2. Same map-directory failure with OUT absent —— *)

let test_map_directory_leaves_absent_out_absent _ =
  with_directory (fun directory ->
      let source = path directory "accept.abas" in
      let output = path directory "OUT" in
      let map_path = output ^ ".map" in
      write_bytes source accept_source;
      Unix.mkdir map_path 0o700;
      assert_bool "OUT starts absent" (not (Sys.file_exists output));
      let code, stdout, _stderr = run_cli (compile_to ~source ~output) in
      assert_equal ~msg:"map-directory (absent OUT) exits 1"
        ~printer:string_of_int 1 code;
      assert_equal ~msg:"stdout exactly empty" ~printer:(fun s -> String.escaped s)
        "" stdout;
      assert_bool "OUT remains absent" (not (Sys.file_exists output));
      assert_bool "OUT.map remains a directory"
        ((Unix.lstat map_path).Unix.st_kind = Unix.S_DIR);
      assert_no_install_debris directory)

(* —— 3. -o SOURCE and symlink alias —— *)

let test_output_aliases_source_refused _ =
  with_directory (fun directory ->
      let source = path directory "accept.abas" in
      write_bytes source accept_source;
      let before = read_bytes source in
      let code, stdout, _stderr =
        run_cli (compile_to ~source ~output:source)
      in
      assert_equal ~msg:"-o SOURCE exits 1" ~printer:string_of_int 1 code;
      assert_equal ~msg:"stdout exactly empty" ~printer:(fun s -> String.escaped s)
        "" stdout;
      assert_equal ~msg:"source byte-identical" ~printer:(fun s -> s) before
        (read_bytes source);
      assert_bool "no SOURCE.map created"
        (not (Sys.file_exists (source ^ ".map")));
      assert_no_install_debris directory)

let test_symlink_output_alias_refused _ =
  with_directory (fun directory ->
      let source = path directory "accept.abas" in
      let alias = path directory "alias.uplc" in
      write_bytes source accept_source;
      let before = read_bytes source in
      (try
         Unix.symlink (Filename.basename source) alias;
         let code, stdout, _stderr =
           run_cli (compile_to ~source ~output:alias)
         in
         assert_equal ~msg:"symlink -o alias exits 1" ~printer:string_of_int 1
           code;
         assert_equal ~msg:"stdout exactly empty"
           ~printer:(fun s -> String.escaped s) "" stdout;
         assert_equal ~msg:"source byte-identical through symlink alias"
           ~printer:(fun s -> s) before (read_bytes source);
         assert_bool "no alias.map created"
           (not (Sys.file_exists (alias ^ ".map")));
         assert_bool "alias remains a symlink"
           ((Unix.lstat alias).Unix.st_kind = Unix.S_LNK);
         assert_no_install_debris directory
       with Unix.Unix_error (Unix.EOPNOTSUPP, _, _) | Unix.Unix_error (Unix.ENOSYS, _, _) ->
         skip_if true "symlink not supported on this platform"))

(* —— 4. Hostile REJECT with pre-existing sentinels —— *)

let test_hostile_reject_preserves_sentinels _ =
  with_directory (fun directory ->
      let source = path directory "reject.abas" in
      let output = path directory "OUT" in
      let map_path = output ^ ".map" in
      write_bytes source reject_source;
      write_bytes output "SENTINEL-OUT\n";
      write_bytes map_path "SENTINEL-MAP\n";
      let code, stdout, _stderr = run_cli (compile_to ~source ~output) in
      assert_equal ~msg:"hostile REJECT exits 1" ~printer:string_of_int 1 code;
      assert_bool "no success summary on stdout"
        (not (includes stdout " ok\n") && not (includes stdout "uplc_text length"));
      assert_equal ~msg:"OUT sentinel preserved" ~printer:(fun s -> s)
        "SENTINEL-OUT\n" (read_bytes output);
      assert_equal ~msg:"OUT.map sentinel preserved" ~printer:(fun s -> s)
        "SENTINEL-MAP\n" (read_bytes map_path);
      assert_no_install_debris directory)

(* —— 5. Successful ACCEPT publishes atomically —— *)

let test_successful_accept_publishes_atomically _ =
  with_directory (fun directory ->
      let source = path directory "accept.abas" in
      let output = path directory "OUT" in
      let map_path = output ^ ".map" in
      write_bytes source accept_source;
      let code, stdout, _stderr = run_cli (compile_to ~source ~output) in
      assert_equal ~msg:"successful ACCEPT exits 0" ~printer:string_of_int 0 code;
      assert_bool "OUT exists" (Sys.file_exists output);
      assert_bool "OUT.map exists" (Sys.file_exists map_path);
      let uplc = read_bytes output in
      let map_json = read_bytes map_path in
      assert_bool "UPLC nonempty" (String.length uplc > 0);
      assert_bool "map nonempty" (String.length map_json > 0);
      (match
         Cabol_backend.Source_map_v3_reader.validate_generated_text
           ~empty_policy:Cabol_backend.Source_map_v3_reader.Require_nonempty
           ~generated_text:uplc map_json
       with
       | Ok _ -> ()
       | Error err ->
           assert_failure
             ("source map must validate against emitted UPLC: "
             ^ Cabol_backend.Source_map_v3_reader.error_to_string err));
      assert_bool "success summary printed"
        (includes stdout "uplc_text length:" && includes stdout " ok\n");
      assert_no_install_debris directory)

(* —— 6. -o SOURCE/child (ENOTDIR via file-as-directory) must not fatal ——
   Probe: compile SRC -o SRC/child --source-map. [Unix.stat] on the child path
   raises ENOTDIR when SRC is a regular file. Preflight must return a Result
   error (exit 1), not an uncaught exception (exit 2). *)

let test_output_under_source_file_refused _ =
  with_directory (fun directory ->
      let source = path directory "accept.abas" in
      let output = Filename.concat source "child" in
      write_bytes source accept_source;
      let before = read_bytes source in
      let code, stdout, stderr = run_cli (compile_to ~source ~output) in
      assert_equal ~msg:"SOURCE/child output exits 1 (not fatal 2)"
        ~printer:string_of_int 1 code;
      assert_equal ~msg:"stdout exactly empty" ~printer:(fun s -> String.escaped s)
        "" stdout;
      assert_bool "stderr is a controlled adabasic compile error"
        (includes stderr "adabasic compile:"
        && (not (includes stderr "Fatal error")));
      assert_bool "stderr names a path/stat failure"
        (includes stderr "stat" || includes stderr "Not a directory"
        || includes stderr "not a directory");
      assert_equal ~msg:"source byte-identical" ~printer:(fun s -> s) before
        (read_bytes source);
      assert_bool "no child artifact created" (not (Sys.file_exists output));
      assert_bool "no child.map created"
        (not (Sys.file_exists (output ^ ".map")));
      assert_no_install_debris directory)

let suite =
  "ox-generic-atomic-publish-p0"
  >::: [
         "map-directory failure preserves OUT sentinel"
         >:: test_map_directory_preserves_out_sentinel;
         "map-directory failure leaves absent OUT absent"
         >:: test_map_directory_leaves_absent_out_absent;
         "-o SOURCE refused without changing source"
         >:: test_output_aliases_source_refused;
         "symlink output alias refused" >:: test_symlink_output_alias_refused;
         "hostile REJECT preserves sentinels"
         >:: test_hostile_reject_preserves_sentinels;
         "successful ACCEPT publishes UPLC+map then summary"
         >:: test_successful_accept_publishes_atomically;
         "-o SOURCE/child (ENOTDIR) refused without fatal or writes"
         >:: test_output_under_source_file_refused;
       ]

let () = run_test_tt_main suite
