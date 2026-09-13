(** C1: COPY expansion failures fail closed.

    Missing copybook and circular COPY must not be rewritten as an in-source
    [* COPY expansion failed] comment. [cabol preprocess] exits non-zero and
    prints a located COPY diagnostic. A real copybook still expands. *)

open OUnit2

let cabol_exe =
  match Sys.getenv_opt "CABOL_PREPROCESS_CLI" with
  | Some path -> path
  | None -> assert_failure "CABOL_PREPROCESS_CLI is not set"

let comment_swallow = "* COPY expansion failed"

let contains haystack needle =
  let n = String.length needle in
  let rec loop i =
    i + n <= String.length haystack
    && (String.sub haystack i n = needle || loop (i + 1))
  in
  n = 0 || loop 0

let status_code = function
  | Unix.WEXITED code -> code
  | Unix.WSIGNALED signal | Unix.WSTOPPED signal -> 128 + signal

let run_cli args =
  let argv = Array.of_list (cabol_exe :: args) in
  let stdout_ch, stdin_ch, stderr_ch =
    Unix.open_process_args_full cabol_exe argv (Unix.environment ())
  in
  close_out stdin_ch;
  let read_all channel =
    let buffer = Buffer.create 256 in
    (try
       while true do
         Buffer.add_channel buffer channel 4096
       done
     with End_of_file -> ());
    Buffer.contents buffer
  in
  let stdout = read_all stdout_ch in
  let stderr = read_all stderr_ch in
  let status =
    status_code
      (Unix.close_process_full (stdout_ch, stdin_ch, stderr_ch))
  in
  status, stdout, stderr

let write path text =
  Out_channel.with_open_bin path (fun oc -> output_string oc text)

let with_temp_dir f =
  let dir = Filename.temp_file "cabol-c1-copy-" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o700;
  Fun.protect
    ~finally:(fun () ->
      Array.iter
        (fun name ->
          try Sys.remove (Filename.concat dir name) with Sys_error _ -> ())
        (try Sys.readdir dir with Sys_error _ -> [||]);
      try Unix.rmdir dir with Unix.Unix_error _ | Sys_error _ -> ())
    (fun () -> f dir)

let missing_source = "IDENTIFICATION DIVISION.\nCOPY nosuchcopybook.\n"

let test_library_missing_copybook_raises _ =
  match
    Cabol_preprocessor.Preprocessor.preprocess_file ~copy_dirs:[]
      ~filename:"missing.cabol" ~content:missing_source
  with
  | exception Cabol_preprocessor.Preprocessor.CopyFileNotFound name ->
      assert_equal ~printer:Fun.id "nosuchcopybook" name
  | exception Failure message ->
      assert_bool
        ("library must name the missing copybook, got: " ^ message)
        (contains message "nosuchcopybook");
      assert_bool
        ("library must not swallow as a comment: " ^ message)
        (not (contains message comment_swallow))
  | text ->
      assert_failure
        ("library must fail closed, got: " ^ text)

let test_cli_missing_copybook _ =
  with_temp_dir (fun dir ->
      let src = Filename.concat dir "missing.cabol" in
      write src missing_source;
      let status, stdout, stderr = run_cli [ "preprocess"; src ] in
      let text = stdout ^ stderr in
      assert_bool
        ("cabol preprocess missing copybook must exit nonzero, status="
       ^ string_of_int status ^ " out=" ^ text)
        (status <> 0);
      assert_bool
        ("must not rewrite COPY failure as a comment: " ^ text)
        (not (contains text comment_swallow));
      assert_bool
        ("must name the missing copybook: " ^ text)
        (contains text "nosuchcopybook"
        || contains (String.lowercase_ascii text) "copybook");
      assert_bool "must not emit expanded source on stdout" (not (contains stdout "IDENTIFICATION")))

let test_cli_circular_copy _ =
  with_temp_dir (fun dir ->
      write (Filename.concat dir "a.cpy") "COPY b.\n";
      write (Filename.concat dir "b.cpy") "COPY a.\n";
      let src = Filename.concat dir "cycle.cabol" in
      write src "COPY a.\n";
      let status, stdout, stderr =
        run_cli [ "preprocess"; src; "-I"; dir ]
      in
      let text = stdout ^ stderr in
      assert_bool
        ("circular COPY must exit nonzero, status=" ^ string_of_int status
       ^ " out=" ^ text)
        (status <> 0);
      assert_bool
        ("must not swallow circular COPY as a comment: " ^ text)
        (not (contains text comment_swallow));
      assert_bool
        ("must diagnose circular COPY: " ^ text)
        (contains (String.lowercase_ascii text) "circular"
        || contains text "COPY"))

let test_cli_real_copybook_expands _ =
  let copy_dir = "copybooks/common" in
  with_temp_dir (fun dir ->
      let src = Filename.concat dir "ok.cabol" in
      write src "COPY types.\n";
      let status, stdout, stderr =
        run_cli [ "preprocess"; src; "-I"; copy_dir ]
      in
      let text = stdout ^ stderr in
      assert_equal
        ~msg:("happy-path preprocess must exit 0: " ^ text)
        0 status;
      assert_bool
        ("must expand STANDARD-PKH from types.cpy, got: " ^ stdout)
        (contains stdout "STANDARD-PKH");
      assert_bool
        ("must not contain COPY failure comment: " ^ text)
        (not (contains text comment_swallow)))

let () =
  run_test_tt_main
    ("c1-preprocess-copy-fail"
    >::: [
           "library missing copybook raises" >:: test_library_missing_copybook_raises;
           "CLI missing copybook exits nonzero" >:: test_cli_missing_copybook;
           "CLI circular COPY exits nonzero" >:: test_cli_circular_copy;
           "CLI real copybook still expands" >:: test_cli_real_copybook_expands;
         ])
