(** Wave 0 — CardaLog paradigm-guardrail regression tests.

    Pins every row of the CardaLog column of the guardrail matrix
    (OPEN-WORLD-GOLDEN-SPEC.md §3) on the locked product route
    ([Locked_surface.check_program] plus the real [cardalog check] CLI):

    - hard-refused legacy / operational drift: uppercase line-DSL
      keywords [FACT], [RULE], [THRESHOLD] refuse with located
      [CLOG-LC2-E-PARSE] ("expected a lower_snake_case predicate name");
      Prolog cut ([!]) refuses with located [CLOG-LC2-E-PARSE] ("Prolog
      cut (!) is not CardaLog"); dynamic-database [assertz]/[retract] and
      unbounded [while] goals refuse with located [CLOG-E3008]
      (unknown relation);
    - positive authentic Edinburgh/ISO Prolog: facts, a Horn clause with
      conjunction ([,]/2), user-declared functors ([pkh/1]), and
      statically stratified negation ([not/1], the locked spelling of
      [\+]) check clean on the locked route.

    Sibling coverage: test_ox_h11_prolog_nongoals.ml pins cut/dynamic/
    meta-call on the checked route ([CLOG-E281x]); this suite pins the
    locked-route behavior and the legacy-keyword rows H11 does not
    cover. Positives mirror examples/cardalog/bounded_auth.clog. *)

open OUnit2

module LS = Cabol_cardalog.Locked_surface
module LC = Cabol_cardalog.Locked_core
module S = Cabol_cardalog.Syntax

let contains ~sub s =
  let n = String.length s and m = String.length sub in
  let rec scan i = i + m <= n && (String.sub s i m = sub || scan (i + 1)) in
  m = 0 || scan 0

let project_root =
  let rec loop directory =
    if Sys.file_exists (Filename.concat directory "dune-project") then directory
    else
      let parent = Filename.dirname directory in
      if parent = directory then Sys.getcwd () else loop parent
  in
  loop (Filename.dirname Sys.executable_name)

let cardalog_exe =
  Filename.concat project_root "_build/default/src/cardalog/cardalog_main.exe"

(** Full locked skeleton: the probe clause sits on line 8. *)
let wrap_clause clause =
  String.concat "\n"
    [
      ":- module(probe, [spend/1]).";
      ":- use_module(cardano_plutus_v3).";
      ":- plutus(v3).";
      ":- export_validator(spend/1).";
      ":- predicate(spend/1).";
      ":- argument(spend/1, 1, string, in).";
      ":- determinism(spend/1, semidet).";
      clause;
      "";
    ]

let check_ok ~label source =
  match LS.check_program ~filename:(label ^ ".clog") source with
  | Ok summary -> summary
  | Error error ->
      assert_failure
        (label ^ ": expected acceptance, got " ^ LS.format_error error)

let expect_refusal ~label ~code ~line ~column source =
  match LS.check_program ~filename:(label ^ ".clog") source with
  | Ok _summary ->
      assert_failure (label ^ ": expected " ^ code ^ " refusal, got acceptance")
  | Error error ->
      assert_equal ~msg:(label ^ " refusal code") ~printer:(fun s -> s) code
        error.LC.code;
      assert_equal ~msg:(label ^ " refusal line") ~printer:string_of_int line
        error.LC.span.S.start_pos.S.line;
      assert_equal ~msg:(label ^ " refusal column") ~printer:string_of_int
        column error.LC.span.S.start_pos.S.column;
      assert_equal ~msg:(label ^ " refusal filename") ~printer:(fun s -> s)
        (label ^ ".clog") error.LC.span.S.start_pos.S.filename

let run_cli_check ~label:_ source =
  let path = Filename.temp_file "w0_clog_" ".clog" in
  let oc = open_out_bin path in
  output_string oc source;
  close_out oc;
  let err_path = Filename.temp_file "w0_clog_err_" ".txt" in
  let out_path = Filename.temp_file "w0_clog_out_" ".txt" in
  let status =
    Sys.command
      (Printf.sprintf "%s check %s >%s 2>%s" (Filename.quote cardalog_exe)
         (Filename.quote path) (Filename.quote out_path)
         (Filename.quote err_path))
  in
  let read p =
    let ic = open_in_bin p in
    Fun.protect
      ~finally:(fun () -> close_in_noerr ic)
      (fun () -> really_input_string ic (in_channel_length ic))
  in
  let stdout, stderr = (read out_path, read err_path) in
  List.iter (fun p -> try Sys.remove p with _ -> ()) [ path; out_path; err_path ];
  (status, stdout, stderr)

let assert_cli_refusal ~label ~code ~line ~column source =
  skip_if (not (Sys.file_exists cardalog_exe)) "cardalog_main.exe not built";
  let status, _stdout, stderr = run_cli_check ~label source in
  assert_bool (label ^ ": nonzero exit") (status <> 0);
  assert_bool (label ^ ": carries " ^ code) (contains ~sub:code stderr);
  assert_bool
    (label ^ ": located line:column")
    (contains ~sub:(Printf.sprintf ":%d:%d" line column) stderr)

(* ------------------------------------------------------------------ *)
(* Negatives: legacy-DSL / operational drift refuses located          *)
(* ------------------------------------------------------------------ *)

let test_fact _ =
  expect_refusal ~label:"fact" ~code:"CLOG-LC2-E-PARSE" ~line:8 ~column:1
    (wrap_clause "FACT foo.")

let test_rule _ =
  expect_refusal ~label:"rule" ~code:"CLOG-LC2-E-PARSE" ~line:8 ~column:1
    (wrap_clause "RULE bar.")

let test_threshold _ =
  expect_refusal ~label:"threshold" ~code:"CLOG-LC2-E-PARSE" ~line:8 ~column:1
    (wrap_clause "THRESHOLD 25.")

let test_cut _ =
  expect_refusal ~label:"cut" ~code:"CLOG-LC2-E-PARSE" ~line:8 ~column:13
    (wrap_clause "spend(X) :- !.")

let test_assertz _ =
  expect_refusal ~label:"assertz" ~code:"CLOG-E3008" ~line:8 ~column:13
    (wrap_clause "spend(X) :- assertz(foo).")

let test_retract _ =
  expect_refusal ~label:"retract" ~code:"CLOG-E3008" ~line:8 ~column:13
    (wrap_clause "spend(X) :- retract(foo).")

let test_while _ =
  expect_refusal ~label:"while" ~code:"CLOG-E3008" ~line:8 ~column:13
    (wrap_clause "spend(X) :- while(X).")

let test_cli_fact _ =
  assert_cli_refusal ~label:"cli-fact" ~code:"CLOG-LC2-E-PARSE" ~line:8
    ~column:1 (wrap_clause "FACT foo.")

let test_cli_cut _ =
  assert_cli_refusal ~label:"cli-cut" ~code:"CLOG-LC2-E-PARSE" ~line:8
    ~column:13 (wrap_clause "spend(X) :- !.")

(* ------------------------------------------------------------------ *)
(* Positives: authentic Horn programs stay green                       *)
(* ------------------------------------------------------------------ *)

(** Facts + a Horn clause with conjunction, user functors, and
    stratified negation ([not/1], the locked spelling of [\+]). *)
let horn_src =
  String.concat "\n"
    [
      ":- module(probe, [authorized_now/1]).";
      ":- use_module(cardano_plutus_v3).";
      ":- plutus(v3).";
      ":- export_validator(authorized_now/1).";
      ":- traversal_bound(tx_signer/2, signatories_of(1)).";
      ":- predicate(allow_member/1).";
      ":- argument(allow_member/1, 1, payment_key_hash, out).";
      ":- determinism(allow_member/1, semidet).";
      ":- predicate(blocked_member/1).";
      ":- argument(blocked_member/1, 1, payment_key_hash, out).";
      ":- determinism(blocked_member/1, semidet).";
      "allow_member(pkh('616c6963655f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f')).";
      "blocked_member(pkh('626f625f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f')).";
      "authorized_now(script_context(TxInfo, _Redeemer, spending_script(_, _))) :-";
      "    tx_signer(TxInfo, Key),";
      "    allow_member(Key),";
      "    not(blocked_member(Key)).";
      "";
    ]

let r1_fact_src =
  String.concat "\n"
    [
      ":- module(probe, [spend/1]).";
      ":- use_module(cardano_plutus_v3).";
      ":- plutus(v3).";
      ":- export_validator(spend/1).";
      "spend(_).";
      "";
    ]

let test_positive_horn _ =
  ignore (check_ok ~label:"horn" horn_src)

let test_positive_r1_fact _ =
  ignore (check_ok ~label:"r1-fact" r1_fact_src)

let test_cli_positive_horn _ =
  skip_if (not (Sys.file_exists cardalog_exe)) "cardalog_main.exe not built";
  let status, _, _ = run_cli_check ~label:"cli-horn" horn_src in
  assert_equal ~msg:"cli horn exit 0" ~printer:string_of_int 0 status

let suite =
  "w0_cardalog_guardrails"
  >::: [
         "fact" >:: test_fact;
         "rule" >:: test_rule;
         "threshold" >:: test_threshold;
         "cut" >:: test_cut;
         "assertz" >:: test_assertz;
         "retract" >:: test_retract;
         "while" >:: test_while;
         "cli_fact" >:: test_cli_fact;
         "cli_cut" >:: test_cli_cut;
         "positive_horn" >:: test_positive_horn;
         "positive_r1_fact" >:: test_positive_r1_fact;
         "cli_positive_horn" >:: test_cli_positive_horn;
       ]

let () = run_test_tt_main suite
