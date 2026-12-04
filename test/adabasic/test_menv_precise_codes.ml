(* MENV — precise ABAS-E* codes win on EVERY route.

   Runtime-verified defect A15: the compatibility_check_envelope rewrote
   precise ABAS-E* codes to the generic ABAS-CHECK on the ordinary
   compile/eval routes (the outer code, with the precise code surviving
   only inside the message text), while `contract compile`/`check` kept
   exact codes — the same source reported different codes depending on the
   route. The envelope is retired.

   {ul
   {- {b +} a known-failing source reports its ABAS-E2101-class code on the
      compile, check AND eval routes;}
   {- {b −} the generic ABAS-CHECK no longer appears anywhere a precise code
      exists (asserted on the A15 repro across all three routes);}
   {- {b R} [reg_MENV_a15_precise_code_on_every_route] pins the archived
      verification-log refusal shape (located ABAS-E2101 refusal) with the
      precise outer code.}) *)

open OUnit2

let cli =
  match Sys.getenv_opt "ADABASIC_MENV_CLI" with
  | Some path -> path
  | None -> assert_failure "ADABASIC_MENV_CLI not set by dune"

let status_code = function Unix.WEXITED code -> code | _ -> 127

let run_cli args =
  assert_bool ("AdaBasic CLI missing at " ^ cli) (Sys.file_exists cli);
  let stdout_path = Filename.temp_file "adabasic-menv" ".stdout" in
  let stderr_path = Filename.temp_file "adabasic-menv" ".stderr" in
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

(* The A15 shape: a canonical source whose IF is not terminated — the
   parser refuses with the mandatory-termination ABAS-E2101 class. *)
let a15_source =
  {|CONTRACT Demo
TARGET Cardano.PlutusV3
VALIDATOR Main SPENDING
ACCEPT
IF TRANSACTION_SIGNED_BY(PaymentKeyHash("aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa")) THEN ACCEPT
ACCEPT
END VALIDATOR
END CONTRACT
|}

let expected_line = 6

(** +: the ABAS-E2101-class code surfaces on compile, check AND eval. *)
let test_precise_code_on_every_route _ =
  with_source "adabasic-menv" a15_source (fun path ->
      let compile_code, _, compile_stderr = run_cli [ "compile"; path ] in
      assert_equal ~msg:"compile exit" 1 compile_code;
      assert_bool
        ("compile route: expected ABAS-E2101, got: " ^ compile_stderr)
        (contains compile_stderr "ABAS-E2101");
      let check_code, _, check_stderr = run_cli [ "check"; path ] in
      assert_equal ~msg:"check exit" 1 check_code;
      assert_bool
        ("check route: expected ABAS-E2101, got: " ^ check_stderr)
        (contains check_stderr "ABAS-E2101");
      let eval_code, _, eval_stderr = run_cli [ "eval"; path ] in
      assert_equal ~msg:"eval exit" 1 eval_code;
      assert_bool
        ("eval route: expected ABAS-E2101, got: " ^ eval_stderr)
        (contains eval_stderr "ABAS-E2101"))

(** −: the generic ABAS-CHECK no longer appears where a precise code exists
    (asserted on the A15 repro on every route). *)
let test_generic_envelope_code_is_gone _ =
  with_source "adabasic-menv" a15_source (fun path ->
      List.iter
        (fun command ->
          let _, _, stderr = run_cli [ command; path ] in
          assert_bool
            (Printf.sprintf
               "%s route: generic ABAS-CHECK must not appear, got: %s"
               command stderr)
            (not (contains stderr "ABAS-CHECK")))
        [ "compile"; "check"; "eval" ])

(** R: reg_MENV_a15_precise_code_on_every_route — the archived
    verification-log refusal shape (A15): a located mandatory-IF refusal
    whose outer code is the precise ABAS-E2101, never the old generic
    ABAS-CHECK envelope.
    Lane 50 (A2, DEBT-DEFECTS-3): the location/code prefix renders once —
    the old doubled [file:line:col [CODE]] tail is gone. *)
let reg_MENV_a15_precise_code_on_every_route _ =
  with_source "adabasic-menv" a15_source (fun path ->
      let _, _, stderr = run_cli [ "compile"; path ] in
      assert_equal ~msg:"reg MENV (A15): exact refusal line"
        (Printf.sprintf "%s:%d:1: error: [ABAS-E2101] IF requires END IF\n"
           path expected_line)
        stderr)

let suite =
  "adabasic-menv-precise-codes"
  >::: [
         "precise ABAS-E2101 code on compile, check and eval"
         >:: test_precise_code_on_every_route;
         "generic ABAS-CHECK is gone where a precise code exists"
         >:: test_generic_envelope_code_is_gone;
         "reg_MENV_a15_precise_code_on_every_route"
         >:: reg_MENV_a15_precise_code_on_every_route;
       ]

let () = run_test_tt_main suite
