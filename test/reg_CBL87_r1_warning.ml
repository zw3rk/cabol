(** CBL-W87 R1 always-accept warning (lane 86 r27 item A, ADDENDUM 13(6)).

    A script whose artifact accepts every transaction (the USAGE R1 form:
    no SCRIPT-PURPOSE, no LINKAGE, no USING, PROCEDURE DIVISION with
    ACCEPT) compiles unchanged (exit 0, byte-identical artifact) with ONE
    located warning [CBL-W87] "this script accepts every transaction (no
    purpose declared)" on every compiling path (compile at every -O
    level, blueprint, run, batch). The verdict is artifact semantics, not
    syntax: REJECT-everything and purposeful ACCEPT stay silent.
    Lane 86 r32 (review r30 B6; controller ruling under ADDENDUM 15):
    the ANY-purpose ACCEPT WARNS — its envelope reads the context but
    its artifact accepts every well-formed V3 transaction, so the R1
    warning text fires; the old stay-silent pin is re-pinned below
    with this reason.

    CLI-level test: drives the real [cabol] executable. The path arrives
    via [CABOL_REVIEW_CLI] (set by the dune stanza); fixtures are inline. *)

open OUnit2

let cabol_exe =
  match Sys.getenv_opt "CABOL_REVIEW_CLI" with
  | Some path -> path
  | None -> Filename.concat (Filename.dirname Sys.executable_name) "../src/cabol.exe"

let warning_sentence =
  "this script accepts every transaction (no purpose declared)"

(* PROCEDURE DIVISION is line 12, column 8 in this layout (pinned below). *)
let r1_source =
  {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. R1-WARN-PROBE.
       AUTHOR. "CABOL-TEST-SUITE".
       DATE-WRITTEN. "2025-11-10".
      *
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
      *
       DATA DIVISION.
      *
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           ACCEPT.
      *
       END CONTRACT R1-WARN-PROBE.
|}

let reject_source =
  {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. R1-REJECT-PROBE.
       AUTHOR. "CABOL-TEST-SUITE".
       DATE-WRITTEN. "2025-11-10".
      *
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
      *
       DATA DIVISION.
      *
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           REJECT.
      *
       END CONTRACT R1-REJECT-PROBE.
|}

let spending_accept_source =
  {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. R1-SPENDING-PROBE.
       AUTHOR. "CABOL-TEST-SUITE".
       DATE-WRITTEN. "2025-11-10".
       SCRIPT-PURPOSE. SPENDING.
      *
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
      *
       DATA DIVISION.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 FILLER PIC X(1).
       05 FILLER PIC X(1).
       05 SCRIPT-INFO.
       10 TEST-DATUM.
          15 FILLER PIC X(1).
      *
       PROCEDURE DIVISION.
       MAIN.
           ACCEPT.
      *
       END CONTRACT R1-SPENDING-PROBE.
|}

let any_accept_source =
  {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. R1-ANY-PROBE.
       AUTHOR. "CABOL-TEST-SUITE".
       DATE-WRITTEN. "2025-11-10".
       SCRIPT-PURPOSE. ANY.
      *
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
      *
       DATA DIVISION.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 FILLER PIC X(1).
      *
       PROCEDURE DIVISION USING SCRIPT-CONTEXT.
       MAIN-LOGIC.
           ACCEPT.
      *
       END CONTRACT R1-ANY-PROBE.
|}

let contains_sub haystack needle =
  let n = String.length needle and h = String.length haystack in
  let rec loop i =
    if i + n > h then false
    else if String.sub haystack i n = needle then true
    else loop (i + 1)
  in
  loop 0

let ends_with haystack suffix =
  let h = String.length haystack and s = String.length suffix in
  h >= s && String.sub haystack (h - s) s = suffix

(* Run [cabol args...], capturing stdout/stderr lines and the exit code. *)
let run_cabol args =
  let argv = Array.of_list (cabol_exe :: args) in
  let stdout_ch, stdin_ch, stderr_ch =
    Unix.open_process_args_full cabol_exe argv (Unix.environment ())
  in
  close_out stdin_ch;
  let rec drain ch acc =
    match input_line ch with
    | line -> drain ch (line :: acc)
    | exception End_of_file -> List.rev acc
  in
  let out_lines = drain stdout_ch [] in
  let err_lines = drain stderr_ch [] in
  let status = Unix.close_process_full (stdout_ch, stdin_ch, stderr_ch) in
  let code =
    match status with Unix.WEXITED n -> n | _ -> 255
  in
  (code, out_lines, err_lines)

let warning_lines err_lines =
  List.filter (fun line -> contains_sub line "CBL-W87") err_lines

let write_temp_source source =
  let path = Filename.temp_file "cabol-cbl-w87-" ".cabol" in
  Out_channel.with_open_bin path (fun oc -> output_string oc source);
  path

let compile_to_file extra_args src =
  let out = Filename.temp_file "cabol-cbl-w87-" ".uplc" in
  let code, _, err =
    run_cabol ([ "compile" ] @ extra_args @ [ src; "-o"; out ])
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
  (try Sys.remove out with Sys_error _ -> ());
  (code, bytes, err)

let test_r1_warns_default _ =
  let src = write_temp_source r1_source in
  Fun.protect
    ~finally:(fun () -> (try Sys.remove src with Sys_error _ -> ()))
    (fun () ->
      let code, bytes, err = compile_to_file [] src in
      assert_equal ~msg:"exit 0" 0 code;
      let warns = warning_lines err in
      assert_equal ~msg:"exactly one CBL-W87 line" 1 (List.length warns);
      assert_bool "exact located sentence"
        (ends_with (List.hd warns)
           (":12:8: warning: [CBL-W87] " ^ warning_sentence));
      assert_equal ~msg:"artifact is the constant R1 form"
        "(program 1.1.0 (lam cir_ctx_0\n  (con unit ())))" (String.trim bytes))

let test_r1_warns_all_levels _ =
  let src = write_temp_source r1_source in
  Fun.protect
    ~finally:(fun () -> (try Sys.remove src with Sys_error _ -> ()))
    (fun () ->
      let _, base_bytes, _ = compile_to_file [] src in
      List.iter
        (fun args ->
          let code, bytes, err = compile_to_file args src in
          let label = String.concat " " args in
          assert_equal ~msg:("exit 0: " ^ label) 0 code;
          assert_equal ~msg:("one warning: " ^ label) 1
            (List.length (warning_lines err));
          (* The unoptimized IR retains the strict unit binding. *)
          if args = ["-O"; "0"] then
            assert_equal ~msg:"unoptimized unit binding"
              "(program 1.1.0 (lam cir_ctx_0\n  [(lam cir_u_2_1\n    (con unit ()))\n    (con unit ())]))"
              (String.trim bytes)
          else assert_equal ~msg:("artifact unchanged: " ^ label) base_bytes bytes)
        [ [ "-O"; "0" ]; [ "-O"; "1" ]; [ "-O"; "2" ]; [ "-O"; "3" ]; [ "-O1" ] ])

let test_reject_stays_silent _ =
  let src = write_temp_source reject_source in
  Fun.protect
    ~finally:(fun () -> (try Sys.remove src with Sys_error _ -> ()))
    (fun () ->
      let code, _, err = compile_to_file [] src in
      assert_equal ~msg:"exit 0" 0 code;
      assert_equal ~msg:"no CBL-W87 for REJECT-all" [] (warning_lines err))

let test_spending_accept_stays_silent _ =
  let src = write_temp_source spending_accept_source in
  Fun.protect
    ~finally:(fun () -> (try Sys.remove src with Sys_error _ -> ()))
    (fun () ->
      let code, _, err = compile_to_file [] src in
      assert_equal ~msg:"exit 0" 0 code;
      assert_equal ~msg:"no CBL-W87 for purposeful ACCEPT" []
        (warning_lines err))

(* Lane 86 r32 (review r30 B6; controller ruling under ADDENDUM 15):
   ANY-purpose ACCEPT warns: the artifact accepts every well-formed V3
   transaction (verified on spending with/without datum, minting,
   rewarding, certifying, voting, proposing), so the R1 warning text
   fires at the PROCEDURE DIVISION header. Re-pinned from stay-silent
   (the r27 pin predates the ruling) with this reason. *)
let test_any_accept_warns _ =
  let src = write_temp_source any_accept_source in
  Fun.protect
    ~finally:(fun () -> (try Sys.remove src with Sys_error _ -> ()))
    (fun () ->
      let code, _, err = compile_to_file [] src in
      assert_equal ~msg:"exit 0" 0 code;
      let warns = warning_lines err in
      assert_equal ~msg:"exactly one CBL-W87 line" 1 (List.length warns);
      assert_bool "exact located sentence"
        (ends_with (List.hd warns)
           (":16:8: warning: [CBL-W87] " ^ warning_sentence)))

let test_blueprint_warns _ =
  let src = write_temp_source r1_source in
  Fun.protect
    ~finally:(fun () -> (try Sys.remove src with Sys_error _ -> ()))
    (fun () ->
      let out = Filename.temp_file "cabol-cbl-w87-" ".json" in
      Fun.protect
        ~finally:(fun () -> (try Sys.remove out with Sys_error _ -> ()))
        (fun () ->
          let code, _, err = run_cabol [ "blueprint"; src; "-o"; out ] in
          assert_equal ~msg:"exit 0" 0 code;
          assert_equal ~msg:"one blueprint warning" 1
            (List.length (warning_lines err))))

let test_run_warns _ =
  let src = write_temp_source r1_source in
  Fun.protect
    ~finally:(fun () -> (try Sys.remove src with Sys_error _ -> ()))
    (fun () ->
      let code, _, err = run_cabol [ "run"; src; "--" ] in
      assert_equal ~msg:"exit 0" 0 code;
      assert_equal ~msg:"one run warning" 1
        (List.length (warning_lines err)))

let test_batch_warns _ =
  let dir = Filename.concat (Filename.get_temp_dir_name ())
    ("cabol-cbl-w87-batch-" ^ string_of_int (Unix.getpid ())) in
  (try Unix.mkdir dir 0o700 with Unix.Unix_error (Unix.EEXIST, _, _) -> ());
  let src = Filename.concat dir "r1.cabol" in
  Out_channel.with_open_bin src (fun oc -> output_string oc r1_source);
  let outdir = Filename.concat dir "out" in
  Fun.protect
    ~finally:(fun () ->
      (try Sys.remove src with Sys_error _ -> ());
      (try Sys.remove (Filename.concat outdir "r1.uplc") with Sys_error _ -> ());
      (try Unix.rmdir outdir with Unix.Unix_error _ -> ());
      (try Unix.rmdir dir with Unix.Unix_error _ -> ()))
    (fun () ->
      let code, _, err =
        run_cabol [ "batch"; "--output-dir"; outdir; Filename.concat dir "*.cabol" ]
      in
      assert_equal ~msg:"exit 0" 0 code;
      assert_equal ~msg:"one batch warning" 1
        (List.length (warning_lines err)))

(** Lane 86 r34 (review r33 B4): real rejecting validators stay
    silent. A deadline guard (rejects valid-from > 1000), a signer
    blacklist (rejects txs signed by K), and a no-mint guard
    (rejects txs minting under POL) each reject one hostile
    representative context (late validity, present signer,
    non-empty mint), so no [CBL-W87] fires — at default and -O1. *)

let deadline_guard_source =
  {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. R1-DEADLINE-PROBE.
       SCRIPT-PURPOSE. ANY.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WS-NOW PIC 9(12) VALUE 0.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
          05 FILLER PIC X(1).
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           CALL "tx-valid-from" RETURNING WS-NOW.
           IF WS-NOW > 1000 REJECT BECAUSE "too late" END-IF.
           ACCEPT.
       END CONTRACT R1-DEADLINE-PROBE.
|}

let blacklist_guard_source =
  {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. R1-BLACKLIST-PROBE.
       SCRIPT-PURPOSE. ANY.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 K PIC X(28) VALUE X"aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
          05 TXN.
             10 TX-SIG FIELD-INDEX SIGNATORIES PIC X(28) OCCURS 10 TIMES.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           IF TX-SIG CONTAINS K REJECT BECAUSE "blacklisted" END-IF.
           ACCEPT.
       END CONTRACT R1-BLACKLIST-PROBE.
|}

let no_mint_guard_source =
  {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. R1-NOMINT-PROBE.
       SCRIPT-PURPOSE. ANY.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WS-COUNT PIC 9(5) VALUE 0.
       01 POL PIC X(28) VALUE X"bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
          05 TXN.
             10 SCR-MINTED FIELD-INDEX MINT OCCURS 5 TIMES.
                15 SCR-POLICY PIC X(28).
                15 SCR-NAME PIC X(32).
                15 SCR-QTY PIC S9(18) USAGE COMP-5.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           INSPECT SCR-MINTED TALLYING WS-COUNT FOR ANY ASSET OF POL.
           IF WS-COUNT > 0 REJECT BECAUSE "no mint" END-IF.
           ACCEPT.
       END CONTRACT R1-NOMINT-PROBE.
|}

(** Lane 86 r35 (review r34 B4'): hostile guards over fresh
    constants stay silent. The r34 oracle only knew the r33 probe
    constants, so an input-count limit, a deadline at 3 000 000, and
    a blacklist on a different signer all warned. The
    artifact-constant-driven synthesis reads each guard's own
    constants out of the optimized artifact — counts 4/5/6 reject the
    input-count guard, validity bounds 2999999/3000000/3000001 reject
    the deadline guard, and a signatory list carrying the harvested
    0xcc signer rejects the blacklist guard — so all three stay
    silent, at default and -O1. Shapes mirror the review probes. *)

let input_count_guard_source =
  {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. R1-COUNT-PROBE.
       SCRIPT-PURPOSE. ANY.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 N PIC 9(4) VALUE 0.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
          05 FILLER PIC X(1).
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           CALL "count-tx-inputs" RETURNING N.
           IF N > 5 REJECT BECAUSE "too many inputs" END-IF.
           ACCEPT.
       END CONTRACT R1-COUNT-PROBE.
|}

let late_deadline_guard_source =
  {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. R1-LATE-PROBE.
       SCRIPT-PURPOSE. ANY.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WS-NOW PIC 9(12) VALUE 0.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
          05 FILLER PIC X(1).
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           CALL "tx-valid-from" RETURNING WS-NOW.
           IF WS-NOW > 3000000 REJECT BECAUSE "too late" END-IF.
           ACCEPT.
       END CONTRACT R1-LATE-PROBE.
|}

let other_signer_guard_source =
  {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. R1-OTHERSIGNER-PROBE.
       SCRIPT-PURPOSE. ANY.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 K PIC X(28) VALUE X"cccccccccccccccccccccccccccccccccccccccccccccccccccccccc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
          05 TXN.
             10 TX-SIG FIELD-INDEX SIGNATORIES PIC X(28) OCCURS 10 TIMES.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           IF TX-SIG CONTAINS K REJECT BECAUSE "blacklisted" END-IF.
           ACCEPT.
       END CONTRACT R1-OTHERSIGNER-PROBE.
|}

(** Controls: guards that accept every probed well-formed
    transaction still warn — a count limit above every synthesized
    count (list sizes are capped at 64 members per probe) and a
    context-independent dead guard. The synthesis only adds contexts;
    it can never turn an accept-everywhere guard into a
    reject-somewhere one. *)

let huge_count_source =
  {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. R1-HUGECOUNT-PROBE.
       SCRIPT-PURPOSE. ANY.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 N PIC 9(4) VALUE 0.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
          05 FILLER PIC X(1).
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           CALL "count-tx-inputs" RETURNING N.
           IF N > 500 REJECT BECAUSE "too many inputs" END-IF.
           ACCEPT.
       END CONTRACT R1-HUGECOUNT-PROBE.
|}

(** Lane 86 r36 (review r35 B4''): a count threshold above the old
    64-entry probe cap but within the ledger-feasible 256-entry
    variant bound stays silent — the synthesis reaches c+1 = 101
    inputs, which the [> 100] guard rejects. The [> 500]
    huge-count control above still warns: 501 exceeds the variant
    bound (documented residual). *)
let large_count_source =
  {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. R1-LARGECOUNT-PROBE.
       SCRIPT-PURPOSE. ANY.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 N PIC 9(4) VALUE 0.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
          05 FILLER PIC X(1).
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           CALL "count-tx-inputs" RETURNING N.
           IF N > 100 REJECT BECAUSE "too many inputs" END-IF.
           ACCEPT.
       END CONTRACT R1-LARGECOUNT-PROBE.
|}

(** A finite deadline rejects some well-formed transaction no matter
    how far out it is: the synthesis always probes validity [maxC+1]
    past the largest harvested constant, so even a 999999999999999
    deadline rejects its extreme member and stays silent. This pins
    the sound direction — only guards no well-formed transaction can
    violate may warn. *)
let huge_deadline_source =
  {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. R1-HUGEDEADLINE-PROBE.
       SCRIPT-PURPOSE. ANY.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WS-NOW PIC 9(18) VALUE 0.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
          05 FILLER PIC X(1).
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           CALL "tx-valid-from" RETURNING WS-NOW.
           IF WS-NOW > 999999999999999 REJECT BECAUSE "too late" END-IF.
           ACCEPT.
       END CONTRACT R1-HUGEDEADLINE-PROBE.
|}

let dead_guard_source =
  {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. R1-DEADGUARD-PROBE.
       SCRIPT-PURPOSE. ANY.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WS-FLAG PIC 9 VALUE 0.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
          05 FILLER PIC X(1).
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           IF 1 > 2 REJECT BECAUSE "dead" END-IF.
           ACCEPT.
       END CONTRACT R1-DEADGUARD-PROBE.
|}

let test_guard_warns name source _ =
  let src = write_temp_source source in
  Fun.protect
    ~finally:(fun () -> (try Sys.remove src with Sys_error _ -> ()))
    (fun () ->
      List.iter
        (fun args ->
          let label = name ^ " " ^ String.concat " " args in
          let code, _, err = compile_to_file args src in
          assert_equal ~msg:("exit 0: " ^ label) 0 code;
          assert_equal ~msg:("one CBL-W87 for " ^ label) 1
            (List.length (warning_lines err)))
        [ []; [ "-O"; "1" ] ])

let test_guard_stays_silent name source _ =
  let src = write_temp_source source in
  Fun.protect
    ~finally:(fun () -> (try Sys.remove src with Sys_error _ -> ()))
    (fun () ->
      List.iter
        (fun args ->
          let label = name ^ " " ^ String.concat " " args in
          let code, _, err = compile_to_file args src in
          assert_equal ~msg:("exit 0: " ^ label) 0 code;
          assert_equal ~msg:("no CBL-W87 for " ^ label) []
            (warning_lines err))
        [ []; [ "-O"; "1" ] ])

let suite =
  "cbl_w87_r1_warning"
  >::: [
         "r1_warns_default" >:: test_r1_warns_default;
         "r1_warns_all_levels" >:: test_r1_warns_all_levels;
         "reject_stays_silent" >:: test_reject_stays_silent;
         "spending_accept_stays_silent" >:: test_spending_accept_stays_silent;
         "any_accept_warns" >:: test_any_accept_warns;
         "blueprint_warns" >:: test_blueprint_warns;
         "run_warns" >:: test_run_warns;
         "batch_warns" >:: test_batch_warns;
         "deadline_guard_stays_silent"
         >:: test_guard_stays_silent "deadline" deadline_guard_source;
         "blacklist_guard_stays_silent"
         >:: test_guard_stays_silent "blacklist" blacklist_guard_source;
         "no_mint_guard_stays_silent"
         >:: test_guard_stays_silent "no-mint" no_mint_guard_source;
         "input_count_guard_stays_silent"
         >:: test_guard_stays_silent "input-count" input_count_guard_source;
         "late_deadline_guard_stays_silent"
         >:: test_guard_stays_silent "late-deadline" late_deadline_guard_source;
         "other_signer_guard_stays_silent"
         >:: test_guard_stays_silent "other-signer" other_signer_guard_source;
         "huge_count_guard_warns"
         >:: test_guard_warns "huge-count" huge_count_source;
         "large_count_guard_stays_silent"
         >:: test_guard_stays_silent "large-count" large_count_source;
         "huge_deadline_guard_stays_silent"
         >:: test_guard_stays_silent "huge-deadline" huge_deadline_source;
         "dead_guard_warns" >:: test_guard_warns "dead-guard" dead_guard_source;
       ]

let () = run_test_tt_main suite
