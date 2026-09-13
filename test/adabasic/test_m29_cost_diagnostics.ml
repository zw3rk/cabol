(* M29 — [adabasic cost] must keep diagnostics and compile the source once.

   Before the fix, [cmd_cost] discarded [cost_source]'s compile outcome
   (printing only "adabasic cost: adabasic cost: compile failed" — note the
   doubled prefix — with zero diagnostics on a failing source) and then ran
   a second [compile_source] just to recover the artifacts for the mode
   label. The trio below pins the corrected end-to-end behavior:
   {ul
   {- {b +} a good source measures real ledger units through the single kept
      compile outcome (pluc-gated, mirroring the W11 honesty convention);}
   {- {b −} a failing source surfaces its located compile diagnostic on the
      [cost] route instead of silence, with exactly one
      ["adabasic cost: "] prefix;}
   {- {b R} [reg_M29_cost_surfaces_compile_diagnostics] carries the original
      repro (a source with a malformed line) and asserts the diagnostics
      that used to be discarded now reach stderr.}) *)

open OUnit2
open Cabol_adabasic

let cli =
  match Sys.getenv_opt "ADABASIC_M29_CLI" with
  | Some path -> path
  | None -> assert_failure "ADABASIC_M29_CLI not set by dune"

let status_code = function Unix.WEXITED code -> code | _ -> 127

let run_cli args =
  assert_bool ("AdaBasic CLI missing at " ^ cli) (Sys.file_exists cli);
  let stdout_path = Filename.temp_file "adabasic-m29" ".stdout" in
  let stderr_path = Filename.temp_file "adabasic-m29" ".stderr" in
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

let with_source prefix source f =
  let path = Filename.temp_file prefix ".abas" in
  Fun.protect
    ~finally:(fun () -> try Sys.remove path with Sys_error _ -> ())
    (fun () ->
      Out_channel.with_open_text path (fun channel ->
          output_string channel source);
      f path)

let good_source =
  {|CONTRACT AlwaysAccept
TARGET Cardano.PlutusV3
VALIDATOR Main SPENDING
ACCEPT
END VALIDATOR
END CONTRACT
|}

let bad_source =
  {|CONTRACT Bad
TARGET Cardano.PlutusV3
VALIDATOR Main SPENDING
BOGUS
ACCEPT
END VALIDATOR
END CONTRACT
|}

let pluc_required () =
  match Sys.getenv_opt "CABOL_REQUIRE_PLUC" with
  | Some ("1" | "true" | "yes") -> true
  | _ -> false

let skip_if_no_pluc () =
  if not (Residual.pluc_on_path ()) then begin
    if pluc_required () then
      assert_failure
        "CABOL_REQUIRE_PLUC=1 is set but pluc is not on PATH — cost evidence must not self-disable";
    OUnit.skip_if true "pluc not on PATH"
  end

let contains text needle =
  let n = String.length needle in
  let rec loop index = index + n <= String.length text && (String.sub text index n = needle || loop (index + 1)) in
  n = 0 || loop 0

(** +: a good source measures real ledger units. The library-level half
    proves [cost_source] keeps its single compile outcome (artifacts + no
    error diagnostics), which is what the CLI now reports instead of
    recompiling; the CLI half proves the end-to-end cost line. *)
let test_cost_measures_units_and_keeps_outcome _ =
  skip_if_no_pluc ();
  (match
     Adabasic_canonical_cli.cost_source ~filename:"m29-good.abas" good_source
       { Adabasic_canonical_cli.eval_signatories = [];
         eval_validity_lower = 0 }
   with
  | Error (message, _) ->
      assert_failure ("cost_source refused a good source: " ^ message)
  | Ok cost -> (
      assert_bool
        "cost_source keeps its compile outcome (no second compile)"
        (match cost.Adabasic_canonical_cli.cost_outcome.artifacts with
         | Some _ -> true
         | None -> false);
      assert_bool "cost outcome has no error diagnostics"
        (not
           (Cabol_backend.Diagnostic.has_error
              cost.Adabasic_canonical_cli.cost_outcome.diagnostics));
      match
        (cost.Adabasic_canonical_cli.cost_cpu,
         cost.Adabasic_canonical_cli.cost_mem)
      with
      | Some cpu, Some _mem -> assert_bool "cpu units positive" (cpu > 0)
      | _ -> assert_failure "cost_source measured no cpu/mem units"));
  with_source "adabasic-m29-good" good_source (fun path ->
      let code, stdout, stderr = run_cli [ "cost"; path ] in
      assert_equal ~msg:"good source: cost exit" 0 code;
      assert_equal ~msg:"good source: cost stderr empty" "" stderr;
      assert_bool
        ("good source: expected a measured cost line, got: " ^ stdout)
        (contains stdout "cost: cpu=" && contains stdout "mem="))

(** −: a failing source refuses with the right located diagnostic — the
    same [ABAS-E2101] diagnostic [compile] reports — instead of silence,
    and with exactly one "adabasic cost: " prefix. *)
let test_cost_failure_surfaces_located_diagnostic _ =
  with_source "adabasic-m29-bad" bad_source (fun path ->
      let code, stdout, stderr = run_cli [ "cost"; path ] in
      assert_equal ~msg:"failing source: cost exit" 1 code;
      assert_equal ~msg:"failing source: cost stdout empty" "" stdout;
      let located = Printf.sprintf "%s:4:1: error: [" path in
      assert_bool
        ("failing source: expected the located compile diagnostic in stderr, got: "
       ^ stderr)
        (contains stderr located && contains stderr "ABAS-E2101");
      assert_bool "failing source: exactly one 'adabasic cost:' prefix"
        (not (contains stderr "adabasic cost: adabasic cost:")))

(** R: reg_M29_cost_surfaces_compile_diagnostics — the original repro.
    Before the fix this source printed only
    "adabasic cost: adabasic cost: compile failed" and nothing else; the
    discarded diagnostics must now appear, and no cost line may be printed
    for a failed compile. *)
let reg_M29_cost_surfaces_compile_diagnostics _ =
  with_source "adabasic-m29-reg" bad_source (fun path ->
      let cost_code, cost_stdout, cost_stderr = run_cli [ "cost"; path ] in
      assert_equal ~msg:"reg M29: cost exit" 1 cost_code;
      assert_bool "reg M29: no cost line on a failed compile"
        (not (contains cost_stdout "cost: cpu="));
      assert_bool "reg M29: refusal line present"
        (contains cost_stderr "adabasic cost: compile failed");
      (* The diagnostics [cost] used to discard, verbatim from [compile]: *)
      let compile_code, _, compile_stderr = run_cli [ "compile"; path ] in
      assert_equal ~msg:"reg M29: compile exit" 1 compile_code;
      let diagnostic_lines =
        List.filter
          (fun line -> contains line "error: [")
          (String.split_on_char '\n' compile_stderr)
      in
      assert_bool "reg M29: compile produced a located error line"
        (diagnostic_lines <> []);
      List.iter
        (fun line ->
          assert_bool
            ("reg M29: cost must surface the compile diagnostic: " ^ line)
            (contains cost_stderr line))
        diagnostic_lines)

let suite =
  "adabasic-m29-cost-diagnostics"
  >::: [
         "cost measures units and keeps its single compile outcome"
         >:: test_cost_measures_units_and_keeps_outcome;
         "cost failure surfaces the located compile diagnostic"
         >:: test_cost_failure_surfaces_located_diagnostic;
         "reg_M29_cost_surfaces_compile_diagnostics"
         >:: reg_M29_cost_surfaces_compile_diagnostics;
       ]

let () = run_test_tt_main suite
