(** ADDENDUM 13(5) (lane 86 r27 item C): compiler debug env vars are
    honoured by test/dev builds.

    [CABOL_DEBUG_PERFORM_CALL_BUDGET=0] forces every paragraph reached
    from 2+ sites into a shared function, so a twice-performed paragraph
    compiles to different bytes than the default budget. This pins that
    the dev/test build still reads the variable (the release build
    ignoring it is proven by the release-profile proof in the lane
    report: same binary built with [--profile release] emits identical
    artifacts with and without the variable).

    CLI-level test: drives the real [cabol] executable with a scrubbed
    environment plus/minus the variable. The path arrives via
    [CABOL_REVIEW_CLI] (set by the dune stanza). *)

open OUnit2

let cabol_exe =
  match Sys.getenv_opt "CABOL_REVIEW_CLI" with
  | Some path -> path
  | None -> Filename.concat (Filename.dirname Sys.executable_name) "../src/cabol.exe"

(* Paragraph P is PERFORMed from two sites: the default budget pastes it
   and budget 0 shares it, so the two artifacts differ in bytes. *)
let budget_source =
  {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. BUDGET-PROBE.
       AUTHOR. "CABOL-TEST-SUITE".
       DATE-WRITTEN. "2025-11-10".
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 N PIC 9(5) VALUE 0.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 FILLER PIC X(1).
       05 FILLER PIC X(1).
       05 SCRIPT-INFO.
       10 TEST-DATUM.
          15 FILLER PIC X(1).
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM P.
           PERFORM P.
           ACCEPT.
       P.
           ADD 1 TO N.
       END CONTRACT BUDGET-PROBE.
|}

let starts_with prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let scrub_budget env =
  Array.of_list
    (List.filter
       (fun s -> not (starts_with "CABOL_DEBUG_PERFORM_CALL_BUDGET=" s))
       (Array.to_list env))

let compile_with_env extra_env src =
  let out = Filename.temp_file "cabol-debug-env-" ".uplc" in
  Fun.protect
    ~finally:(fun () -> (try Sys.remove out with Sys_error _ -> ()))
    (fun () ->
      let argv = [| cabol_exe; "compile"; src; "-o"; out |] in
      let stdout_ch, stdin_ch, stderr_ch =
        Unix.open_process_args_full cabol_exe argv extra_env
      in
      close_out stdin_ch;
      let rec drain ch =
        match input_line ch with
        | _ -> drain ch
        | exception End_of_file -> ()
      in
      drain stdout_ch;
      drain stderr_ch;
      let status = Unix.close_process_full (stdout_ch, stdin_ch, stderr_ch) in
      let code =
        match status with Unix.WEXITED n -> n | _ -> 255
      in
      let bytes =
        if Sys.file_exists out then (
          let ic = open_in_bin out in
          let n = in_channel_length ic in
          let buf = Bytes.create n in
          really_input ic buf 0 n;
          close_in ic;
          Bytes.to_string buf)
        else ""
      in
      (code, bytes))

let with_source f =
  let src = Filename.temp_file "cabol-debug-env-" ".cabol" in
  Out_channel.with_open_bin src (fun oc -> output_string oc budget_source);
  Fun.protect
    ~finally:(fun () -> (try Sys.remove src with Sys_error _ -> ()))
    (fun () -> f src)

let test_dev_honours_call_budget _ =
  with_source (fun src ->
      let base_env = scrub_budget (Unix.environment ()) in
      let code_unset, bytes_unset = compile_with_env base_env src in
      assert_equal ~msg:"unset budget exits 0" 0 code_unset;
      let budgeted_env =
        Array.append base_env
          [| "CABOL_DEBUG_PERFORM_CALL_BUDGET=0" |]
      in
      let code_zero, bytes_zero = compile_with_env budgeted_env src in
      assert_equal ~msg:"zero budget exits 0" 0 code_zero;
      assert_bool "budget 0 changes the artifact (dev build honours the var)"
        (bytes_unset <> bytes_zero))

let suite = "debug_env_budget" >::: [ "dev_honours_call_budget" >:: test_dev_honours_call_budget ]

let () = run_test_tt_main suite
