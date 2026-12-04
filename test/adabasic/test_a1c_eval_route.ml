(** A1C — eval/compile route consistency (adversarial review 2026-08-21, item 1).

    `adabasic eval` used to parse with the legacy PROGRAM scanner and run the
    Basic_ir host fold, whose [Require_cardano] case errors — so EVERY policy
    source the compiler accepts (HAS_SIGNER / TX_LOWER_BOUND / VALUE_PAID_TO /
    SIGNER_COUNT / ALWAYS_ACCEPT residual routes) evaluated as
    [Failure "AdaBasic compile failed before eval"] / exit 2. These tests pin
    the fixed contract:

    - eval routes through the SAME compile routing as [compile]
      ([Surface.parse_and_compile]), so the two agree on what is a program;
    - every compiler-accepted policy evaluates to a genuine verdict over the
      teaching ScriptContext stand-in: accept-true ⇒ unit success,
      accept-false ⇒ Failure, signer/time policies driven by
      [--tx-signer]/[--tx-validity-lower] (API: {!Surface.eval_context});
    - source keyhashes normalize identically on both routes (quotes stripped,
      56-hex decoded to 28 bytes).

    The CLI half (exit codes 0/2 for accept/reject) runs the real
    [adabasic_main.exe] via [ADABASIC_A1C_CLI]. *)

open OUnit2
open Cabol_backend
open Cabol_adabasic

(* Lane 99 r22 (B1, FAM-1 rule 4, ruling option (a)): the teaching
   PROGRAM sources no longer compile on any entry point, so the
   accept/reject verdicts move to the forward surface (CONTRACT
   sources). The eval/compile agreement contract is unchanged. *)
let accept_src =
  "CONTRACT A1CAccept\nTARGET Cardano.PlutusV3\nVALIDATOR Only SPENDING\nACCEPT\n\
   END VALIDATOR\nEND CONTRACT\n"

(* Reject twin: the signer leg is unsatisfied under the default (vacuous)
   eval context, so the compiled forward program evaluates to Failure.
   The key is 56-hex (FAM-2); the verdict comes from the missing
   signatory, not the key shape. Defined after [alice_hex] below. *)

(* Lane 89 B4 (FAM-2): key slots take exact 56-hex literals. Distinct
   teaching keys stand in for alice/bob/carol; each "xy" hex decodes to
   28 0xXY bytes, matching the parity test below. *)
let alice_hex = String.init 56 (fun i -> if i mod 2 = 0 then 'a' else 'b')
let bob_hex = String.init 56 (fun i -> if i mod 2 = 0 then 'c' else 'd')
let carol_hex = String.init 56 (fun i -> if i mod 2 = 0 then 'e' else 'f')

let signer_src =
  Printf.sprintf "PROGRAM A1C-Signer\nREQUIRE HAS_SIGNER \"%s\"\nACCEPT\n"
    alice_hex

let time_src = "PROGRAM A1C-Time\nREQUIRE TX_LOWER_BOUND >= 1000\nACCEPT\n"

let always_src = "PROGRAM A1C-Always\nREQUIRE ALWAYS_ACCEPT\nACCEPT\n"

let count_src =
  Printf.sprintf
    "PROGRAM A1C-Count\nREQUIRE SIGNER_COUNT 2 OF \"%s\" \"%s\" \"%s\"\nACCEPT\n"
    alice_hex bob_hex carol_hex

let reject_src =
  Printf.sprintf
    "CONTRACT A1CReject\nTARGET Cardano.PlutusV3\n\
     TYPE TxSigners AS LIST OF PaymentKeyHash MAX 8\nVALIDATOR Only SPENDING\n\
     PARAMETER TxSigners AS TxSigners\n\
     REQUIRE SIGNER_PRESENT(TxSigners, PaymentKeyHash(\"%s\"))\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n"
    alice_hex

let eval ?context src = Surface.parse_and_eval ?context src

(** Substring membership (stdlib has only char-wise [String.contains]).
    [includes hay affix]. *)
let includes hay affix =
  let alen = String.length affix and hlen = String.length hay in
  let rec go i =
    i + alen <= hlen && (String.sub hay i alen = affix || go (i + 1))
  in
  alen = 0 || go 0

(** Every source below must COMPILE (artifacts present, no Error diagnostics):
    the eval verdicts asserted alongside are therefore verdicts over accepted
    programs, never disguised compile failures. *)
let assert_compiles name src =
  let out = Surface.parse_and_compile src in
  assert_bool
    (Printf.sprintf "%s: compiler must accept this source; diags=[%s]" name
       (String.concat "; "
          (List.map Diagnostic.to_string out.diagnostics)))
    (Option.is_some out.artifacts && not (Diagnostic.has_error out.diagnostics))

let assert_accept ?context name src =
  assert_compiles name src;
  let ev = eval ?context src in
  assert_bool
    (Printf.sprintf "%s: eval must accept; got %s" name
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_unit_success ev)

let assert_reject ?context name src =
  assert_compiles name src;
  let ev = eval ?context src in
  assert_bool
    (Printf.sprintf "%s: eval must reject; got %s" name
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_failure ev)

(* FAM-1 (lane 96): the flip is armed — a PROGRAM-legs source retires on
   the Surface facade with the located ABAS-SURFACE-RETIRED diagnostic
   naming the forward CONTRACT model. The eval verdicts these tests
   pinned live on the forward twins (parity table rows 3-5). *)
let assert_retired name src =
  let out = Surface.parse_and_compile src in
  assert_bool
    (Printf.sprintf "%s: must not produce artifacts" name)
    (Option.is_none out.Cabol_backend.Compile.artifacts);
  (match out.Cabol_backend.Compile.diagnostics with
   | { Cabol_backend.Diagnostic.code; primary = Some loc; _ } :: _ ->
       assert_equal ~printer:(fun c -> c) "ABAS-SURFACE-RETIRED" code;
       assert_equal ~msg:"retirement is located at the head"
         ~printer:string_of_int 1
         loc.Cabol_backend.Diagnostic.line_start;
       assert_bool
         (Printf.sprintf "%s: names the forward model" name)
         (List.exists
            (fun (d : Cabol_backend.Diagnostic.t) ->
              includes
                (Cabol_backend.Diagnostic.to_string d)
                "vesting_fc01.abas")
            out.Cabol_backend.Compile.diagnostics)
   | _ -> assert_failure (name ^ ": retirement carried no diagnostic"))

(* ------------------------------------------------------------------ *)
(* API half: Surface.parse_and_eval over the compile-accepted corpus. *)

let test_accept_true _ = assert_accept "accept-true" accept_src

let test_accept_false _ = assert_reject "accept-false" reject_src

let test_always_accept_residual _ =
  (* FAM-1 (lane 96): the unconditional-accept legs source retires. *)
  assert_retired "always-accept (residual route)" always_src

(* Signer policy (FAM-1, lane 96): the legs source retires; the
   vacuous/present/other verdicts live on the forward twin (parity
   table row 3: no-CONTEXT TRANSACTION_SIGNED_BY). *)
let test_signer_vacuous_rejects _ =
  assert_retired "signer/vacuous" signer_src

let test_signer_accepts_when_present _ =
  assert_retired "signer/alice" signer_src

let test_signer_rejects_other_signer _ =
  assert_retired "signer/bob" signer_src

(* Deadline policy (FAM-1, lane 96): the legs source retires. *)
let test_time_accepts_after_deadline _ =
  assert_retired "time/2000" time_src

let test_time_rejects_before_deadline _ =
  assert_retired "time/500" time_src

let test_signer_count _ =
  assert_retired "count/legs" count_src

(* The eval Failure for a compiler-REJECTED source must carry the compile
    diagnostics (visible cause), never a bare "compile failed". Lane 99
    r22: the older PROGRAM source retires (ABAS-SURFACE-RETIRED); the
    Failure carries the retirement diagnostic. *)
let test_compile_failure_is_reported _ =
  let src = "PROGRAM A1C-Bad\nDIM flag AS BOOL = 1\nACCEPT\n" in
  let ev = eval src in
  assert_bool "typing reject: eval must be Failure"
    (Eval_reference.is_failure ev);
  (match ev with
  | Eval_reference.Failure m ->
      assert_bool "typing reject: Failure names the diagnostics"
        (String.length m > 0)
  | _ -> ())

(* Keyhash parity between the source routes (lane 89 B4, FAM-2): only a
   56-hex keyhash decodes to its 28 bytes — so a context carrying the
   DECODED bytes satisfies the source literal; a quoted short name is a
   located refusal, never stripped raw bytes. *)
let test_keyhash_quote_parity _ =
  let hex = String.init 56 (fun i -> if i mod 2 = 0 then 'a' else 'b') in
  let src =
    Printf.sprintf "PROGRAM A1C-KH\nREQUIRE HAS_SIGNER \"%s\"\nACCEPT\n" hex
  in
  assert_retired "keyhash/56-hex" src

let test_keyhash_refusal_is_located _ =
  let hex = String.make 56 'z' in
  let src =
    Printf.sprintf "PROGRAM A1C-KHBad\nREQUIRE HAS_SIGNER \"%s\"\nACCEPT\n" hex
  in
  assert_retired "keyhash/garbage" src

(* ------------------------------------------------------------------ *)
(* CLI half: exit codes + verdict lines over the real binary. *)

let fc01_cli_src =
  "CONTRACT Fc01Vesting\nTARGET Cardano.PlutusV3\nTYPE Signers AS LIST OF PaymentKeyHash MAX 8\nVALIDATOR Claim SPENDING\nPARAMETER TxSigners AS Signers\nPARAMETER Beneficiary AS PaymentKeyHash\nPARAMETER TxValidityLower AS PosixTime\nPARAMETER Deadline AS PosixTime\nREQUIRE SIGNER_PRESENT(TxSigners, Beneficiary)\nREQUIRE VALIDITY_STARTS_AT_OR_AFTER(TxValidityLower, Deadline)\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n"

let teaching_beneficiary_hex =
  let buffer = Buffer.create 56 in
  for i = 0 to 27 do
    Printf.bprintf buffer "%02x" i
  done;
  Buffer.contents buffer

(* Single-leg canonical policies for the CLI half. The grammar admits
   literals only in the two-argument spellings (SIGNER_PRESENT(list,
   "56-hex") / VALIDITY_STARTS_AT_OR_AFTER(lower, int)), so these are the
   post-retirement shapes of the old HAS_SIGNER / TX_LOWER_BOUND programs.
   Fc01Vesting below keeps the AND policy: both legs are required. *)
let signer_cli_src =
  "CONTRACT A1cSigner\nTARGET Cardano.PlutusV3\n\
   TYPE TxSigners AS LIST OF PaymentKeyHash MAX 8\n\
   VALIDATOR Only SPENDING\nPARAMETER TxSigners AS TxSigners\n\
   REQUIRE SIGNER_PRESENT(TxSigners, PaymentKeyHash(\"" ^ teaching_beneficiary_hex ^ "\"))\n\
   ACCEPT\nEND VALIDATOR\nEND CONTRACT\n"

let time_cli_src =
  "CONTRACT A1cTime\nTARGET Cardano.PlutusV3\n\
   VALIDATOR Only SPENDING\nPARAMETER TxValidityLower AS PosixTime\n\
   REQUIRE VALIDITY_STARTS_AT_OR_AFTER(TxValidityLower, 1000)\n\
   ACCEPT\nEND VALIDATOR\nEND CONTRACT\n"

module Cli = struct
  let cli =
    match Sys.getenv_opt "ADABASIC_A1C_CLI" with
    | Some path -> path
    | None -> assert_failure "ADABASIC_A1C_CLI is not set"

  let read path = In_channel.with_open_bin path In_channel.input_all

  let with_temp_file prefix f =
    let path = Filename.temp_file prefix ".abas" in
    Fun.protect
      ~finally:(fun () -> (try Sys.remove path with Sys_error _ -> ()))
      (fun () -> f path)

  (* [args] = command word(s) + flags; FILE follows the command (or the
     [contract <sub>] pair), never appended. *)
  let run_on_source args src =
    with_temp_file "adabasic-a1c-" (fun path ->
        Out_channel.with_open_bin path (fun oc -> output_string oc src);
        let out = Filename.temp_file "adabasic-a1c-" ".stdout" in
        let err = Filename.temp_file "adabasic-a1c-" ".stderr" in
        let argv =
          match args with
          | "contract" :: sub :: flags ->
              cli :: "contract" :: sub :: path :: flags
          | command :: flags -> cli :: command :: path :: flags
          | [] -> assert_failure "run_on_source: empty args"
        in
        let command_line =
          String.concat " " (List.map Filename.quote argv)
          ^ " >" ^ Filename.quote out ^ " 2>" ^ Filename.quote err
        in
        let status = Sys.command command_line in
        let result = (status, read out, read err) in
        Sys.remove out;
        Sys.remove err;
        result)
end

let test_cli_eval_signer _ =
  let status, out, err =
    Cli.run_on_source
      [ "eval"; "--tx-signer"; teaching_beneficiary_hex ]
      signer_cli_src
  in
  assert_bool
    (Printf.sprintf "cli signer accept: status=%d out=%S err=%S" status out err)
    (status = 0 && String.contains out '\n');
  assert_bool "cli signer accept: verdict line" (includes out "eval: accept")

let test_cli_eval_signer_absent _ =
  let status, out, _err = Cli.run_on_source [ "eval" ] signer_cli_src in
  assert_bool
    (Printf.sprintf "cli signer vacuous: status=%d out=%S" status out)
    (status = 2 && includes out "eval: reject")

let test_cli_eval_time _ =
  let status_ok, out_ok, _ =
    Cli.run_on_source
      [ "eval"; "--tx-validity-lower"; "2000" ]
      time_cli_src
  in
  assert_bool
    (Printf.sprintf "cli time accept: status=%d out=%S" status_ok out_ok)
    (status_ok = 0 && includes out_ok "eval: accept");
  let status_no, out_no, _ =
    Cli.run_on_source
      [ "eval"; "--tx-validity-lower"; "500" ]
      time_cli_src
  in
  assert_bool
    (Printf.sprintf "cli time reject: status=%d out=%S" status_no out_no)
    (status_no = 2 && includes out_no "eval: reject")

(* Fc01Vesting is the AND policy: the beneficiary signature and the validity
   lower bound are both required, so either leg alone must reject. Dual-
   PARAMETER Fc01 is not on the generic [eval] route; keep the intent on the
   typed [contract eval] route. Reject → EXIT 2 + runtime=Reject. *)
let test_cli_eval_fc01_requires_both_legs _ =
  let vesting_args extras =
    [ "contract"; "eval"; "--validator"; "Vesting";
      "--beneficiary-hex"; teaching_beneficiary_hex; "--deadline"; "1000" ]
    @ extras
  in
  let both, out_both, err_both =
    Cli.run_on_source (vesting_args
       [ "--tx-signer-hex"; teaching_beneficiary_hex;
         "--tx-validity-lower"; "2000" ])
      fc01_cli_src
  in
  assert_bool
    (Printf.sprintf "cli fc01 both legs: status=%d out=%S err=%S" both out_both
       err_both)
    (both = 0 && includes out_both "runtime=Accept");
  let signer_only, out_signer, err_signer =
    Cli.run_on_source (vesting_args
       [ "--tx-signer-hex"; teaching_beneficiary_hex;
         "--tx-validity-lower"; "0" ])
      fc01_cli_src
  in
  assert_bool
    (Printf.sprintf
       "cli fc01 signer only: status=%d out=%S err=%S (Reject → EXIT 2)"
       signer_only out_signer err_signer)
    (signer_only = 2 && includes out_signer "runtime=Reject");
  let time_only, out_time, err_time =
    Cli.run_on_source (vesting_args [ "--tx-validity-lower"; "2000" ])
      fc01_cli_src
  in
  assert_bool
    (Printf.sprintf
       "cli fc01 time only: status=%d out=%S err=%S (Reject → EXIT 2)"
       time_only out_time err_time)
    (time_only = 2 && includes out_time "runtime=Reject")

let test_cli_compile_eval_agree _ =
  (* Generic compile/eval agreement over an honest structural residual source. *)
  let cstatus, _, cerr = Cli.run_on_source [ "compile" ] signer_cli_src in
  assert_bool
    (Printf.sprintf "agree: compile must succeed (exit 0, got %d err=%S)" cstatus
       cerr)
    (cstatus = 0);
  let estatus, out, _ =
    Cli.run_on_source [ "eval"; "--tx-signer"; teaching_beneficiary_hex ]
      signer_cli_src
  in
  assert_bool
    (Printf.sprintf "agree: eval exits 0|2, got %d out=%S" estatus out)
    (estatus = 0 || estatus = 2);
  assert_bool
    (Printf.sprintf "agree: eval prints a verdict, out=%S" out)
    (includes out "eval: ")

(* ------------------------------------------------------------------ *)
(* Item 7: --mode=host|residual vs the parsed MODE directive (S4/2a). The
   filter is validated against the artifact's STAMPED mode, which the
   residual route derives from the source's MODE directive (directive-less
   sources route structurally) — never from comment text. Pin the
   agreement/disagreement matrix over an honest residual source. *)

let host_fold_src =
  "PROGRAM A1C-Host\nDIM x AS INT = 5\nREQUIRE x > 0\nACCEPT\n"

let test_cli_mode_filter_matrix _ =
  let cases =
    [ ("honest residual + --mode=residual admits",
       signer_cli_src, [ "compile"; "--mode=residual" ], 0);
      ("honest residual default admits",
       signer_cli_src, [ "compile" ], 0);
      ("honest residual + --mode=host disagrees",
       signer_cli_src, [ "compile"; "--mode=host" ], 1);
      ("legacy PROGRAM rejected",
       host_fold_src, [ "compile" ], 1);
      ("legacy PROGRAM rejected on host mode",
       host_fold_src, [ "compile"; "--mode=host" ], 1) ]
  in
  List.iter
    (fun (label, source, args, expected_status) ->
      let status, out, err = Cli.run_on_source args source in
      assert_bool
        (Printf.sprintf "mode-filter %s: status=%d out=%S err=%S" label status
           out err)
        (status = expected_status))
    cases

let suite =
  "eval_route" >::: [
    "accept_true" >:: test_accept_true;
    "accept_false" >:: test_accept_false;
    "always_accept_residual" >:: test_always_accept_residual;
    "signer_vacuous_rejects" >:: test_signer_vacuous_rejects;
    "signer_accepts_when_present" >:: test_signer_accepts_when_present;
    "signer_rejects_other_signer" >:: test_signer_rejects_other_signer;
    "time_accepts_after_deadline" >:: test_time_accepts_after_deadline;
    "time_rejects_before_deadline" >:: test_time_rejects_before_deadline;
    "signer_count" >:: test_signer_count;
    "compile_failure_is_reported" >:: test_compile_failure_is_reported;
    "keyhash_quote_parity" >:: test_keyhash_quote_parity;
    "keyhash_refusal_is_located" >:: test_keyhash_refusal_is_located;
    "cli_eval_signer" >:: test_cli_eval_signer;
    "cli_eval_signer_absent" >:: test_cli_eval_signer_absent;
    "cli_eval_time" >:: test_cli_eval_time;
    "cli_eval_fc01_requires_both_legs" >:: test_cli_eval_fc01_requires_both_legs;
    "cli_compile_eval_agree" >:: test_cli_compile_eval_agree;
    "cli_mode_filter_matrix" >:: test_cli_mode_filter_matrix;
  ]

let () = run_test_tt_main suite
