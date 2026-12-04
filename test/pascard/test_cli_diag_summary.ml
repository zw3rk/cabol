(* Lane 49 P4/P5 — CLI presentation cells through the built executable.

   P4: `pascard compile` folds BE-UPLC-STRUCT-W warnings into one summary
   line per kind with a count; the full list prints only under --verbose.
   Errors and all other diagnostics always print in full.
   P5: `pascard check --help` (and -h/help) prints check help text instead
   of being parsed as a filename. *)

open OUnit2

let project_root =
  let rec loop directory =
    if Sys.file_exists (Filename.concat directory "dune-project") then directory
    else
      let parent = Filename.dirname directory in
      if parent = directory then failwith "could not find project root"
      else loop parent
  in
  loop (Filename.dirname Sys.executable_name)

let pascard_exe =
  Filename.concat project_root "_build/default/src/pascard/pascard_main.exe"

let write_file path contents =
  let oc = open_out_bin path in
  output_string oc contents;
  close_out oc

let read_file path =
  let ic = open_in_bin path in
  let len = in_channel_length ic in
  let data = really_input_string ic len in
  close_in ic;
  data

let run_cli args =
  let stdout_path = Filename.temp_file "pascard_stdout_" ".txt" in
  let stderr_path = Filename.temp_file "pascard_stderr_" ".txt" in
  Fun.protect
    ~finally:(fun () ->
      List.iter
        (fun p -> try Sys.remove p with _ -> ())
        [ stdout_path; stderr_path ])
    (fun () ->
      let stdout_fd = Unix.openfile stdout_path [ Unix.O_WRONLY ] 0o600 in
      let stderr_fd = Unix.openfile stderr_path [ Unix.O_WRONLY ] 0o600 in
      Fun.protect
        ~finally:(fun () ->
          Unix.close stdout_fd;
          Unix.close stderr_fd)
        (fun () ->
          let pid =
            Unix.create_process pascard_exe
              (Array.of_list (pascard_exe :: args))
              Unix.stdin stdout_fd stderr_fd
          in
          let _, status = Unix.waitpid [] pid in
          let code =
            match status with
            | Unix.WEXITED n -> n
            | Unix.WSIGNALED n -> 128 + n
            | Unix.WSTOPPED n -> 128 + n
          in
          (code, read_file stdout_path, read_file stderr_path)))

let require_exe label =
  if not (Sys.file_exists pascard_exe) then
    assert_failure
      (label
     ^ ": pascard_main.exe not built — the lane suite builds this dependency")

let lines_containing needle text =
  let lines = String.split_on_char '\n' text in
  let n = String.length needle in
  List.filter
    (fun line ->
      let m = String.length line in
      let rec loop i =
        i + n <= m && (String.sub line i n = needle || loop (i + 1))
      in
      loop 0)
    lines

(* A compiling locked program that emits backend structural warnings. *)
let warning_source =
  {|program StructWarningProbe;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;

var
  SpendScript: PlutusV3.SpendingScript;

begin
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;

  accept
end.|}

let with_source_file f =
  require_exe "cli-diag-summary";
  let dir = Filename.temp_file "structw_" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o700;
  let path = Filename.concat dir "probe.pascard" in
  let uplc = Filename.concat dir "probe.uplc" in
  Fun.protect
    ~finally:(fun () ->
      List.iter
        (fun p -> try Sys.remove p with _ -> ())
        [ path; uplc ];
      try Unix.rmdir dir with _ -> ())
    (fun () ->
      write_file path warning_source;
      f path uplc)

let test_compile_summarizes_struct_warnings _ =
  with_source_file (fun path uplc ->
      let code, _, stderr = run_cli [ "compile"; path; "-o"; uplc ] in
      assert_equal ~msg:"compile exit" 0 code;
      let summaries = lines_containing "BE-UPLC-STRUCT-W] summary:" stderr in
      assert_bool "at least one summary line" (summaries <> []);
      let full =
        lines_containing "BE-UPLC-STRUCT-W] [" stderr
      in
      assert_equal ~msg:"no full-form STRUCT-W lines without --verbose" []
        full;
      assert_bool "summary names a kind"
        (lines_containing "DeepNesting" stderr <> []
        || lines_containing "UnusedBinding" stderr <> []
        || lines_containing "ExcessiveBuiltinApplications" stderr <> []))

let test_compile_verbose_lists_struct_warnings _ =
  with_source_file (fun path uplc ->
      let code, _, stderr =
        run_cli [ "compile"; path; "-o"; uplc; "--verbose" ]
      in
      assert_equal ~msg:"compile exit" 0 code;
      let full = lines_containing "BE-UPLC-STRUCT-W] [" stderr in
      assert_bool "full-form STRUCT-W lines under --verbose" (full <> []))

let test_check_help _ =
  require_exe "check-help";
  List.iter
    (fun flag ->
      let code, stdout, stderr = run_cli [ "check"; flag ] in
      let combined = stdout ^ "\n" ^ stderr in
      assert_equal ~msg:("check " ^ flag ^ " exit") 0 code;
      assert_bool
        ("check " ^ flag ^ " prints check usage")
        (lines_containing "pascard check FILE.pascard" combined <> []))
    [ "--help"; "-h"; "help" ]

let () =
  run_test_tt_main
    ("test-cli-diag-summary"
    >::: [
           "compile folds STRUCT-W into per-kind summary lines"
           >:: test_compile_summarizes_struct_warnings;
           "--verbose prints the full STRUCT-W list"
           >:: test_compile_verbose_lists_struct_warnings;
           "check --help/-h/help prints check usage"
           >:: test_check_help;
         ])
