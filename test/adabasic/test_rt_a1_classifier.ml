(* RT-A1 — the classifier gives non-AdaBasic garbage its own verdict.

   Runtime-verified defect A16: [%%% nope] fell through route_source's
   probe to [Legacy_program], so [adabasic compile] answered non-AdaBasic
   garbage with the legacy-retire migration narrative. The classifier now
   issues an explicit [Not_adabasic] verdict BEFORE any legacy check, with
   its own [ABAS-CLI-NOT-ADABASIC] diagnostic.

   {ul
   {- {b +} valid AdaBasic still classifies as AdaBasic (canonical,
      narrowing and legacy PROGRAM shapes classify as before; canonical
      still compiles, narrowing is retired with ABAS-SURFACE-RETIRED);}
   {- {b −} garbage gets the not-AdaBasic verdict — never the legacy
      narrative — on compile, check, eval and cost;}
   {- {b R} [reg_RT_A1_garbage_gets_not_adabasic_verdict] carries the
      archived A16 repro ([%%% nope]).}) *)

open OUnit2
open Cabol_adabasic

let cli =
  match Sys.getenv_opt "ADABASIC_RT_A1_CLI" with
  | Some path -> path
  | None -> assert_failure "ADABASIC_RT_A1_CLI not set by dune"

let status_code = function Unix.WEXITED code -> code | _ -> 127

let run_cli args =
  assert_bool ("AdaBasic CLI missing at " ^ cli) (Sys.file_exists cli);
  let stdout_path = Filename.temp_file "adabasic-rt-a1" ".stdout" in
  let stderr_path = Filename.temp_file "adabasic-rt-a1" ".stderr" in
  let stdout_fd =
    Unix.openfile stdout_path [ Unix.O_WRONLY; Unix.O_TRUNC ] 0o600
  in
  let stderr_fd =
    Unix.openfile stderr_path [ Unix.O_WRONLY; Unix.O_TRUNC ] 0o600
  in
  Fun.protect
    ~finally:(fun () ->
      Unix.close stdout_fd;
      Unix.close stderr_fd;
      (try Sys.remove stdout_path with Sys_error _ -> ());
      (try Sys.remove stderr_path with Sys_error _ -> ()))
    (fun () ->
      let argv = Array.of_list (cli :: args) in
      let pid = Unix.create_process cli argv Unix.stdin stdout_fd stderr_fd in
      let _, status = Unix.waitpid [] pid in
      let read path = In_channel.with_open_text path In_channel.input_all in
      (status_code status, read stdout_path, read stderr_path))

let contains text needle =
  let n = String.length needle in
  let rec loop index = index + n <= String.length text && (String.sub text index n = needle || loop (index + 1)) in
  n = 0 || loop 0

let with_source prefix source f =
  let path = Filename.temp_file prefix ".abas" in
  Fun.protect
    ~finally:(fun () -> try Sys.remove path with Sys_error _ -> ())
    (fun () ->
      Out_channel.with_open_text path (fun channel ->
          output_string channel source);
      f path)

let canonical_source =
  "CONTRACT AlwaysAccept\nTARGET Cardano.PlutusV3\nVALIDATOR Main SPENDING\n\
   ACCEPT\nEND VALIDATOR\nEND CONTRACT\n"

let narrowing_source =
  "PLUTUS V3\nTYPE D x AS INT\nCONTEXT C AS SCRIPTCONTEXT\n\
   WITH C.SCRIPT AS SPENDING\n\032 WITH DATUM AS D\n\
   \032   REQUIRE x >= 0\n\032   ACCEPT\n\032 END WITH\nEND WITH\n"

let compiling_narrowing_source =
  "PLUTUS V3\nCONTEXT CTX AS SCRIPTCONTEXT\n\
   WITH CTX.SCRIPT AS SPENDING\n\032 ACCEPT\nEND WITH\n"

let legacy_source =
  "PROGRAM Hello\nDIM amount AS INT = 5\nREQUIRE amount > 0\nACCEPT\n"

(** +: valid AdaBasic classifies as AdaBasic — every shape, and the
    canonical shape still compiles end to end without any refusal.
    PARITY GAP (lane 89 r2): narrowing still classifies as Narrowing
    (so the reader can route it) and compiles as on main. *)
let test_valid_adabasic_classifies_as_adabasic _ =
  assert_equal ~msg:"canonical classifies as Canonical"
    Adabasic_canonical_cli.Canonical
    (Adabasic_canonical_cli.route_source ~filename:"plus.abas"
       canonical_source);
  assert_equal ~msg:"narrowing classifies as Narrowing"
    Adabasic_canonical_cli.Narrowing
    (Adabasic_canonical_cli.route_source ~filename:"plus.abas"
       narrowing_source);
  assert_equal ~msg:"legacy PROGRAM classifies as Legacy_program"
    Adabasic_canonical_cli.Legacy_program
    (Adabasic_canonical_cli.route_source ~filename:"plus.abas"
       legacy_source);
  with_source "adabasic-rt-a1" canonical_source (fun path ->
      let code, _, stderr = run_cli [ "compile"; path ] in
      assert_equal ~msg:"canonical compile exit" 0 code;
      assert_bool "canonical compile: no refusal narrative"
        (not (contains stderr "ABAS-CLI-NOT-ADABASIC")
        && not (contains stderr "ABAS-CLI-LEGACY-RETIRE")));
  (* FAM-1 (lane 96): the flip is armed — a narrowing shape retires with
     the located ABAS-SURFACE-RETIRED diagnostic naming the forward
     CONTRACT model on every command. *)
  with_source "adabasic-rt-a1" compiling_narrowing_source (fun path ->
      List.iter
        (fun command ->
          let code, _, stderr = run_cli [ command; path ] in
          assert_equal ~msg:(command ^ ": exit") 1 code;
          assert_bool
            (Printf.sprintf "%s: retirement diagnostic, got: %s" command
               stderr)
            (contains stderr "ABAS-SURFACE-RETIRED");
          assert_bool
            (Printf.sprintf "%s: diagnostic located at 1:1, got: %s" command
               stderr)
            (contains stderr ":1:1");
          assert_bool
            (Printf.sprintf "%s: names the forward model, got: %s" command
               stderr)
            (contains stderr "vesting_fc01.abas"))
        [ "compile"; "check" ])

(** −: garbage gets the not-AdaBasic verdict, never the legacy narrative,
    on every command that reads a source. *)
let test_garbage_gets_not_adabasic_verdict _ =
  with_source "adabasic-rt-a1" "%%% nope\n" (fun path ->
      List.iter
        (fun command ->
          let code, stdout, stderr = run_cli [ command; path ] in
          assert_equal ~msg:(command ^ ": exit") 1 code;
          assert_equal ~msg:(command ^ ": stdout empty") "" stdout;
          assert_bool
            (Printf.sprintf "%s: expected ABAS-CLI-NOT-ADABASIC, got: %s"
               command stderr)
            (contains stderr "ABAS-CLI-NOT-ADABASIC");
          assert_bool
            (Printf.sprintf
               "%s: legacy-retire narrative must not appear, got: %s"
               command stderr)
            (not (contains stderr "ABAS-CLI-LEGACY-RETIRE")))
        [ "compile"; "check"; "eval"; "cost" ])

(** R: reg_RT_A1_garbage_gets_not_adabasic_verdict — the archived A16
    repro: [adabasic compile] on [%%% nope] used to print the legacy-retire
    narrative; it now prints the not-AdaBasic verdict. *)
let reg_RT_A1_garbage_gets_not_adabasic_verdict _ =
  with_source "adabasic-rt-a1" "%%% nope\n" (fun path ->
      let code, _, stderr = run_cli [ "compile"; path ] in
      assert_equal ~msg:"reg RT-A1 (A16): exit" 1 code;
      assert_bool "reg RT-A1 (A16): not-AdaBasic verdict present"
        (contains stderr "ABAS-CLI-NOT-ADABASIC"
        && contains stderr "source is not AdaBasic");
      assert_bool "reg RT-A1 (A16): legacy narrative absent"
        (not (contains stderr "ABAS-CLI-LEGACY-RETIRE")))

let suite =
  "adabasic-rt-a1-classifier"
  >::: [
         "valid AdaBasic classifies as AdaBasic"
         >:: test_valid_adabasic_classifies_as_adabasic;
         "garbage gets the not-AdaBasic verdict on every command"
         >:: test_garbage_gets_not_adabasic_verdict;
         "reg_RT_A1_garbage_gets_not_adabasic_verdict"
         >:: reg_RT_A1_garbage_gets_not_adabasic_verdict;
       ]

let () = run_test_tt_main suite
