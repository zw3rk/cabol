(** reg_C2_redefines_free_var — 2026-09-12 review C2.

    Original repro, verbatim: a numeric REDEFINES with offset 0 and length < 8
    made [fresh_var "mod_result"] fire twice (binder <> use), so BE-CPS-WF
    hard-failed the program. The fix binds once and reuses; this file must
    keep passing if the defect ever returns. *)

open OUnit2

let parse source =
  match Cabol_parser.Parse.parse_string ~filename:"reg-c2.cabol" source with
  | Ok prog -> prog
  | Error err ->
      assert_failure ("parse: " ^ Cabol_parser.Parse.format_error err)

let transform source = Cabol_cps.Transform.transform_program (parse source)

let redefines_source =
  {|
IDENTIFICATION DIVISION.
CONTRACT-ID. review-redefines.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 DATE-FULL PIC 9(8) VALUE 20241231.
01 YEAR REDEFINES DATE-FULL PIC 9(4).
01 DATE-COPY REDEFINES DATE-FULL PIC 9(8).

PROCEDURE DIVISION.
    MAIN.
        DISPLAY YEAR.
        DISPLAY DATE-COPY.
        GO-BACK.

END CONTRACT review-redefines.
|}

let test_c2_no_free_mod_result _ =
  let cps = transform redefines_source in
  let check = Cabol_cps.Cps_validator.validate_program cps in
  match check.errors with
  | [] -> ()
  | issues ->
      assert_failure
        ("C2: numeric REDEFINES must not leave a free CPS variable: "
        ^ String.concat "; "
            (List.map Cabol_cps.Cps_validator.string_of_issue issues))

let cabol_exe = Sys.getenv_opt "CABOL_REVIEW_CLI"

let test_c2_cli_compile_redefines _ =
  match cabol_exe with
  | None -> skip_if true "CABOL_REVIEW_CLI not set"
  | Some exe ->
      let src = Filename.temp_file "cabol-c2-redefines-" ".cabol" in
      let out = Filename.chop_extension src ^ ".uplc" in
      Out_channel.with_open_bin src (fun oc -> output_string oc redefines_source);
      Fun.protect
        ~finally:(fun () ->
          List.iter
            (fun p -> try Sys.remove p with Sys_error _ -> ())
            [ src; out ])
        (fun () ->
          let argv = Array.of_list [ exe; "compile"; src; "-o"; out ] in
          let stdout_ch, stdin_ch, stderr_ch =
            Unix.open_process_args_full exe argv (Unix.environment ())
          in
          close_out stdin_ch;
          let rec drain ch =
            try
              ignore (input_line ch);
              drain ch
            with End_of_file -> ()
          in
          drain stdout_ch;
          drain stderr_ch;
          let status = Unix.close_process_full (stdout_ch, stdin_ch, stderr_ch) in
          let code =
            match status with Unix.WEXITED c -> c | _ -> 256
          in
          assert_equal ~msg:"cabol compile REDEFINES must exit 0" 0 code;
          assert_bool "compiled UPLC exists" (Sys.file_exists out);
          let uplc = In_channel.with_open_bin out In_channel.input_all in
          assert_bool "UPLC nonempty" (String.length (String.trim uplc) > 0))

let () =
  run_test_tt_main
    ("reg-c2-redefines-free-var"
    >::: [
           "C2 no free mod_result" >:: test_c2_no_free_mod_result;
           "C2 CLI compile REDEFINES" >:: test_c2_cli_compile_redefines;
         ])
