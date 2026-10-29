(* Guard-flags CLI regression (review round 1, F9): a Midnight route
   refusal for a command-line-only class is a located diagnostic — the
   source directive point, or the input file point for a
   command-line-only suppression — keeping the route name and class
   list. *)

open OUnit2

let project_root =
  let rec loop dir =
    if Sys.file_exists (Filename.concat dir "dune-project") then dir
    else
      let parent = Filename.dirname dir in
      if parent = dir then Sys.getcwd () else loop parent
  in
  loop (Filename.dirname Sys.executable_name)

let cabol_exe =
  Filename.concat project_root "_build/default/src/cabol.exe"

let contains hay needle =
  let n = String.length needle in
  let rec go i =
    if i + n > String.length hay then false
    else if String.sub hay i n = needle then true
    else go (i + 1)
  in
  if n = 0 then true else go 0

let read_file path = In_channel.with_open_bin path In_channel.input_all

let write_file path text =
  let oc = open_out_bin path in
  Fun.protect ~finally:(fun () -> close_out_noerr oc) (fun () ->
      output_string oc text)

let run_cli argv =
  skip_if (not (Sys.file_exists cabol_exe)) "cabol.exe not built";
  let err_path = Filename.temp_file "guard-refusal" ".stderr" in
  Fun.protect
    ~finally:(fun () -> (try Sys.remove err_path with Sys_error _ -> ()))
    (fun () ->
      let fd =
        Unix.openfile err_path
          [ Unix.O_WRONLY; Unix.O_TRUNC; Unix.O_CREAT ]
          0o600
      in
      Fun.protect
        ~finally:(fun () -> (try Unix.close fd with Unix.Unix_error _ -> ()))
        (fun () ->
          let pid =
            Unix.create_process cabol_exe argv Unix.stdin Unix.stdout fd
          in
          let _, status = Unix.waitpid [] pid in
          let code =
            match status with
            | Unix.WEXITED code -> code
            | Unix.WSIGNALED s | Unix.WSTOPPED s -> 128 + s
          in
          (code, read_file err_path)))

let midnight_source directive =
  "IDENTIFICATION DIVISION.\n"
  ^ "CONTRACT-ID. REFUSAL-PROBE.\n" ^ "\n" ^ "ENVIRONMENT DIVISION.\n"
  ^ "CONFIGURATION SECTION.\n"
  ^ "       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.\n" ^ directive ^ "\n"
  ^ "DATA DIVISION.\n" ^ "LEDGER-STORAGE SECTION.\n" ^ "01 COUNTER PIC 9.\n"
  ^ "\n" ^ "LINKAGE SECTION.\n" ^ "01 RUN-INPUTS.\n"
  ^ "   05 NEW-VALUE PIC 9.\n" ^ "\n" ^ "PROCEDURE DIVISION.\n"
  ^ "ENTRY-POINT SET-COUNTER USING NEW-VALUE.\n"
  ^ "    MOVE NEW-VALUE TO COUNTER WITH DISCLOSURE.\n" ^ "    EXIT-CIRCUIT.\n"
  ^ "\n" ^ "END CONTRACT REFUSAL-PROBE.\n"

let with_source name text f =
  let path = Filename.temp_file name ".cabol" in
  write_file path text;
  Fun.protect
    ~finally:(fun () -> (try Sys.remove path with Sys_error _ -> ()))
    (fun () -> f path)

let test_source_origin _ =
  with_source "guard-refusal-src"
    (midnight_source "       CHECKING PURPOSE IS OFF.\n")
    (fun path ->
      let code, stderr = run_cli [| cabol_exe; "compile"; path |] in
      assert_bool "refused" (code <> 0);
      (* D4 (lane 36 R3): the directive starts in column 8 (1-based). *)
      assert_bool "location" (contains stderr (path ^ ":7:8"));
      assert_bool "code" (contains stderr "CABOL-CHECK-ROUTE");
      assert_bool "route" (contains stderr "midnight");
      assert_bool "class" (contains stderr "purpose");
      assert_bool "warning" (contains stderr "warning: check class"))

let test_command_line_origin _ =
  with_source "guard-refusal-cli" (midnight_source "") (fun path ->
      let code, stderr =
        run_cli [| cabol_exe; "compile"; path; "--unchecked=purpose" |]
      in
      assert_bool "refused" (code <> 0);
      assert_bool "location" (contains stderr (path ^ ":1:1"));
      assert_bool "code" (contains stderr "CABOL-CHECK-ROUTE");
      assert_bool "route" (contains stderr "midnight");
      assert_bool "class" (contains stderr "purpose (command line)"))

let suite =
  "guard refusal"
  >::: [
         "source origin" >:: test_source_origin;
         "command line origin" >:: test_command_line_origin;
       ]

let () = run_test_tt_main suite
