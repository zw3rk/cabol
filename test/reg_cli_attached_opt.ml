(** Attached -O0..-O3 CLI spelling (lane 86 r27 item B).

    USAGE spells `-O1` throughout and the four other compilers accept the
    attached form; `cabol` rejected it with exit 2 ("unknown option '-O1'").
    The attached spellings must behave exactly like their split twins
    (`-O 0` .. `-O 3`): exit 0, byte-identical artifacts, last -O wins, and
    `-O4` still fails closed with exit 2.

    CLI-level test: drives the real [cabol] executable. The path arrives
    via [CABOL_REVIEW_CLI] (set by the dune stanza); fixtures are inline. *)

open OUnit2

let cabol_exe =
  match Sys.getenv_opt "CABOL_REVIEW_CLI" with
  | Some path -> path
  | None -> Filename.concat (Filename.dirname Sys.executable_name) "../src/cabol.exe"

(* A purposeful program (SCRIPT-PURPOSE declared), so no always-accept
   warning can pollute stderr; the contract under test is exit codes and
   artifact bytes only. *)
let purpose_source =
  {|IDENTIFICATION DIVISION.
CONTRACT-ID. ATTACHED-OPT.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 TEST-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
MAIN.
    ACCEPT.

END CONTRACT ATTACHED-OPT.
|}

let run_compile extra_args src =
  let out = Filename.temp_file "cabol-attached-opt-" ".uplc" in
  Fun.protect
    ~finally:(fun () -> (try Sys.remove out with Sys_error _ -> ()))
    (fun () ->
      let argv =
        Array.of_list ([ cabol_exe; "compile" ] @ extra_args @ [ src; "-o"; out ])
      in
      let pid =
        Unix.create_process cabol_exe argv Unix.stdin
          (Unix.openfile "/dev/null" [ Unix.O_WRONLY ] 0)
          (Unix.openfile "/dev/null" [ Unix.O_WRONLY ] 0)
      in
      let _, status = Unix.waitpid [] pid in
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
  let src = Filename.temp_file "cabol-attached-opt-" ".cabol" in
  Out_channel.with_open_bin src (fun oc -> output_string oc purpose_source);
  Fun.protect
    ~finally:(fun () -> (try Sys.remove src with Sys_error _ -> ()))
    (fun () -> f src)

let test_attached_matches_split _ =
  with_source (fun src ->
      List.iter
        (fun level ->
          let attached = run_compile [ "-O" ^ level ] src in
          let split = run_compile [ "-O"; level ] src in
          assert_equal ~msg:("exit -O" ^ level) 0 (fst attached);
          assert_equal ~msg:("exit -O " ^ level) 0 (fst split);
          assert_equal ~msg:("artifact -O" ^ level ^ " = -O " ^ level)
            (snd split) (snd attached))
        [ "0"; "1"; "2"; "3" ])

let test_last_wins _ =
  with_source (fun src ->
      let twin = run_compile [ "-O"; "1" ] src in
      let last = run_compile [ "-O0"; "-O1" ] src in
      assert_equal 0 (fst last) ~msg:"exit -O0 -O1";
      assert_equal (snd twin) (snd last) ~msg:"-O0 -O1 = -O 1";
      let twin0 = run_compile [ "-O"; "0" ] src in
      let last0 = run_compile [ "-O1"; "-O0" ] src in
      assert_equal 0 (fst last0) ~msg:"exit -O1 -O0";
      assert_equal (snd twin0) (snd last0) ~msg:"-O1 -O0 = -O 0")

let test_explicit_beats_no_optimize _ =
  with_source (fun src ->
      let twin = run_compile [ "-O"; "1" ] src in
      let got = run_compile [ "-O1"; "--no-optimize" ] src in
      assert_equal 0 (fst got) ~msg:"exit -O1 --no-optimize";
      assert_equal (snd twin) (snd got) ~msg:"-O1 beats --no-optimize")

let test_o4_fails_closed _ =
  with_source (fun src ->
      let code, _ = run_compile [ "-O4" ] src in
      assert_equal 2 code ~msg:"-O4 exits 2")

let suite =
  "attached_opt"
  >::: [
         "attached_matches_split" >:: test_attached_matches_split;
         "last_wins" >:: test_last_wins;
         "explicit_beats_no_optimize" >:: test_explicit_beats_no_optimize;
         "o4_fails_closed" >:: test_o4_fails_closed;
       ]

let () = run_test_tt_main suite
