(** reg_M6 — 2026-09-12 review M6 + L3.

    M6 repro: `cabol compile contract` (no extension) crashed with
    Invalid_argument from Filename.chop_extension while deriving the
    default output name. The default must fall back to the input path
    as-is.

    L3 repro: `cabol batch` on a missing directory reported "No .cabol
    files found in pattern" — blaming the pattern when the path does
    not exist. The message must distinguish the two.

    + extension-less compiles and batch on an existing empty directory
      work/report correctly;
    − the Invalid_argument crash is gone and the missing-path message
      names the path;
    R the original repros, verbatim. *)

open OUnit2

let status_code = function
  | Unix.WEXITED code -> code
  | Unix.WSIGNALED signal | Unix.WSTOPPED signal -> 128 + signal

let cabol_exe =
  match Sys.getenv_opt "CABOL_REVIEW_CLI" with
  | Some path -> path
  | None -> assert_failure "CABOL_REVIEW_CLI is not set"

let contains haystack needle =
  let n = String.length needle in
  let rec loop i =
    i + n <= String.length haystack
    && (String.sub haystack i n = needle || loop (i + 1))
  in
  n = 0 || loop 0

let run args =
  let argv = Array.of_list (cabol_exe :: args) in
  let out_r, w_out = Unix.pipe () in
  let err_r, w_err = Unix.pipe () in
  let pid =
    Unix.create_process cabol_exe argv Unix.stdin w_out w_err
  in
  Unix.close w_out;
  Unix.close w_err;
  let drain fd =
    (* really_input_string would discard a partial final chunk on EOF. *)
    let chan = Unix.in_channel_of_descr fd in
    let buf = Buffer.create 256 in
    (try
       while true do
         Buffer.add_char buf (input_char chan)
       done
     with End_of_file -> ());
    Buffer.contents buf
  in
  let out = drain out_r in
  let err = drain err_r in
  Unix.close out_r;
  Unix.close err_r;
  let status = status_code (snd (Unix.waitpid [] pid)) in
  (status, out, err)

let extensionless_source =
  {|
IDENTIFICATION DIVISION.
CONTRACT-ID. reg-m6.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-N PIC 9 VALUE 1.

PROCEDURE DIVISION.
    MAIN.
        DISPLAY WS-N.
        GO-BACK.

END CONTRACT reg-m6.
|}

let test_compile_extensionless_input _ =
  let dir = Filename.temp_file "cabol-m6-" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o700;
  let src = Filename.concat dir "contract" in
  let oc = Out_channel.open_text src in
  output_string oc extensionless_source;
  close_out oc;
  let status, out, err = run [ "compile"; src ] in
  Fun.protect
    ~finally:(fun () ->
      List.iter
        (fun p -> try Sys.remove p with Sys_error _ -> ())
        [ src; src ^ ".uplc" ];
      try Unix.rmdir dir with Unix.Unix_error _ -> ())
    (fun () ->
      assert_bool
        (Printf.sprintf
           "extension-less compile must exit 0 (M6 crash regression), \
            status=%d out=%s err=%s"
           status out err)
        (status = 0);
      assert_bool "default output must be <input>.uplc"
        (Sys.file_exists (src ^ ".uplc")))

let test_batch_missing_path_message _ =
  let missing = Filename.concat (Filename.get_temp_dir_name ()) "cabol-l3-no-such-dir" in
  let status, _, err = run [ "batch"; missing ] in
  assert_bool "batch on missing path must exit nonzero" (status <> 0);
  assert_bool
    (Printf.sprintf
       "missing path must be named as nonexistent, got: %s" err)
    (contains err "Input path does not exist")

let test_batch_empty_dir_keeps_pattern_message _ =
  let dir = Filename.temp_file "cabol-l3-empty-" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o700;
  Fun.protect
    ~finally:(fun () -> try Unix.rmdir dir with Unix.Unix_error _ -> ())
    (fun () ->
      let status, _, err = run [ "batch"; dir ] in
      assert_bool "batch on empty dir must exit nonzero" (status <> 0);
      assert_bool
        (Printf.sprintf "existing dir keeps the pattern message, got: %s" err)
        (contains err "No .cabol files found"))

let () =
  run_test_tt_main
    ("reg-m6-l3-cli-edges"
    >::: [
           "M6: extension-less compile does not crash"
           >:: test_compile_extensionless_input;
           "L3: batch missing path is named" >:: test_batch_missing_path_message;
           "L3: batch empty dir keeps pattern message"
           >:: test_batch_empty_dir_keeps_pattern_message;
         ])
