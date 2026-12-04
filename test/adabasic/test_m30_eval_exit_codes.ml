(* M30 — [adabasic eval] legacy-refusal exit code.

   Runtime-verified defect A6: [adabasic eval] on a legacy PROGRAM source
   exited 2 — the documented REJECT verdict — instead of 1 like every other
   command's refusal, conflating "this is not even a verdict" with "the
   validator rejected". Exit 2 is reserved for the documented reject
   verdict; a legacy refusal is a compile-route refusal and must exit 1.
   {ul
   {- {b +} the reject verdict still exits 2 (runtime-verified A8 shape:
      shared_signer.abas under the vacuous context);}
   {- {b −} a legacy-[PROGRAM] refusal exits 1 with the
      [ABAS-CLI-LEGACY-RETIRE] diagnostic;}
   {- {b R} [reg_M30_eval_legacy_refusal_exit_1] carries the runtime-verified
      A6 repro ([eval examples/adabasic/legacy/hello_gate.abas]).}) *)

open OUnit2

let cli =
  match Sys.getenv_opt "ADABASIC_M30_CLI" with
  | Some path -> path
  | None -> assert_failure "ADABASIC_M30_CLI not set by dune"

let shared_signer =
  match Sys.getenv_opt "ADABASIC_M30_SHARED_SIGNER" with
  | Some path -> path
  | None -> assert_failure "ADABASIC_M30_SHARED_SIGNER not set by dune"

let hello_gate =
  match Sys.getenv_opt "ADABASIC_M30_HELLO_GATE" with
  | Some path -> path
  | None -> assert_failure "ADABASIC_M30_HELLO_GATE not set by dune"

let status_code = function Unix.WEXITED code -> code | _ -> 127

let run_cli args =
  assert_bool ("AdaBasic CLI missing at " ^ cli) (Sys.file_exists cli);
  let stdout_path = Filename.temp_file "adabasic-m30" ".stdout" in
  let stderr_path = Filename.temp_file "adabasic-m30" ".stderr" in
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

(** +: the documented reject verdict keeps exit 2. shared_signer.abas under
    the vacuous context demands a signer that is not there, so the verdict
    is a real on-chain-style reject — not a route refusal. *)
let test_eval_reject_verdict_still_exits_2 _ =
  let code, stdout, _ = run_cli [ "eval"; shared_signer ] in
  assert_equal ~msg:"reject verdict: eval exit" 2 code;
  assert_bool
    ("reject verdict: expected an 'eval: reject' line, got: " ^ stdout)
    (contains stdout "eval: reject")

(** −: a legacy PROGRAM refusal exits 1 with the legacy-retire diagnostic —
    the same exit code every other command uses for a refusal — and never
    prints an eval verdict line. *)
let test_eval_legacy_refusal_exits_1 _ =
  let code, stdout, stderr = run_cli [ "eval"; hello_gate ] in
  assert_equal ~msg:"legacy refusal: eval exit" 1 code;
  assert_bool "legacy refusal: no fabricated verdict line"
    (not (contains stdout "eval: "));
  assert_bool
    ("legacy refusal: expected ABAS-CLI-LEGACY-RETIRE on stderr, got: " ^ stderr)
    (contains stderr "ABAS-CLI-LEGACY-RETIRE")

(** R: reg_M30_eval_legacy_refusal_exit_1 — the runtime-verified A6 shape:
    [adabasic eval examples/adabasic/legacy/hello_gate.abas] used to exit 2
    (= the documented reject verdict); it must exit 1 with the
    legacy-retire diagnostic. *)
let reg_M30_eval_legacy_refusal_exit_1 _ =
  let code, stdout, stderr = run_cli [ "eval"; hello_gate ] in
  assert_equal ~msg:"reg M30 (A6): eval exit" 1 code;
  assert_equal ~msg:"reg M30 (A6): stdout empty" "" stdout;
  assert_bool "reg M30 (A6): legacy-retire diagnostic present"
    (contains stderr "ABAS-CLI-LEGACY-RETIRE")

let suite =
  "adabasic-m30-eval-exit-codes"
  >::: [
         "eval reject verdict still exits 2"
         >:: test_eval_reject_verdict_still_exits_2;
         "eval legacy refusal exits 1 with the legacy-retire diagnostic"
         >:: test_eval_legacy_refusal_exits_1;
         "reg_M30_eval_legacy_refusal_exit_1"
         >:: reg_M30_eval_legacy_refusal_exit_1;
       ]

let () = run_test_tt_main suite
