(* RT-K1 / RT-K2 / LD-K4 / L40 — CLI runtime fidelity slice.

   LD-K4: [karda eval] substitutes the teaching fixture from the source's
   own printed literals (the authorized keys, validity bound, and paid-to
   leg the program states) — stamp [FIXTURE-FROM-SOURCE] — so the original
   K19 repro decides truthfully instead of failing opaque.

   RT-K1 (Lane47): shared_signer — the K20 repro — now decides truthfully
   under FIXTURE-FROM-SOURCE (the fixture decodes the source's hex keys),
   so eval accepts with exit 0 and never prints a bare Failure("error term").
   The exit-3 refusal machinery itself stays pinned by test_params_spelling
   ("CLI: eval refuses a parameter-declaring source (exit 3)").

   RT-K2: [karda compile FILE --flagship X] refuses (E2400 wording, as
   [plan] does) when the source does not itself classify as flagship X,
   and the honored flagship route keeps working.

   L40: the parse-error arm of the route classifier is its own verdict
   ([Unsupported]) instead of collapsing into [Teaching_vector]. *)

open OUnit2
open Cabol_karda

module Diag = Cabol_backend.Diagnostic

let contains_sub ~sub value =
  let length = String.length sub in
  let limit = String.length value - length in
  let rec loop index =
    index <= limit && (String.sub value index length = sub || loop (index + 1))
  in
  length = 0 || loop 0

let karda_exe =
  let executable =
    if Filename.is_relative Sys.executable_name then
      Filename.concat (Sys.getcwd ()) Sys.executable_name
    else Sys.executable_name
  in
  let rec find directory =
    let candidate = Filename.concat directory "src/karda/karda_main.exe" in
    if Sys.file_exists candidate then candidate
    else
      let parent = Filename.dirname directory in
      if parent = directory then failwith "karda_main.exe not found"
      else find parent
  in
  find (Filename.dirname executable)

let run_cli args =
  let stdout_path =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "karta-rt-%d.out" (Unix.getpid ()))
  in
  let command =
    String.concat " "
      ([ Filename.quote karda_exe ] @ args
      @ [ ">"; Filename.quote stdout_path; "2>"; Filename.quote (stdout_path ^ ".err") ])
  in
  let status = Sys.command command in
  let read path =
    try
      let ic = open_in_bin path in
      let n = in_channel_length ic in
      let s = really_input_string ic n in
      close_in ic;
      s
    with _ -> ""
  in
  let stdout = read stdout_path in
  let stderr = read (stdout_path ^ ".err") in
  (try Sys.remove stdout_path with _ -> ());
  (try Sys.remove (stdout_path ^ ".err") with _ -> ());
  (status, stdout, stderr)

let example name = Filename.concat (Sys.getcwd ()) ("examples/karda/" ^ name)

(** LD-K4 + : the K19 repro (vault_s3_cancel) decides truthfully under the
    source's own fixture and exits 0. *)
let test_LD_K4_k19_source_fixture_accepts _ =
  let status, stdout, _stderr = run_cli [ "eval"; example "vault_s3_cancel.karda" ] in
  assert_equal ~printer:string_of_int ~msg:"K19 eval exit" 0 status;
  assert_bool "stamp is FIXTURE-FROM-SOURCE"
    (contains_sub ~sub:"[FIXTURE-FROM-SOURCE]" stdout);
  assert_bool "outcome is a truthful accept"
    (contains_sub ~sub:"Success(unit)" stdout)

(** LD-K4 - / L40: a source that cannot parse at all gets the distinct
    unsupported verdict instead of a teaching fixture. *)
let test_LD_K4_L40_unparsable_is_unsupported _ =
  match Karda_cli_honesty.classify_route "!!! not karda" with
  | Karda_cli_honesty.Unsupported reason ->
      assert_bool "the unsupported reason names the parse failure"
        (contains_sub ~sub:"does not parse" reason)
  | _ -> assert_failure "unparsable source must get the Unsupported verdict"

(** RT-K1 - (Lane47): the K20 repro (shared_signer) decides truthfully under
    the source's own fixture — the hex keys the source declares decode to
    the credentials the policy checks — so eval accepts with exit 0 and the
    opaque Failure("error term") print stays gone. *)
let test_RT_K1_shared_signer_accepts _ =
  let status, stdout, _stderr =
    run_cli [ "eval"; example "shared_signer.karda" ]
  in
  assert_bool "no opaque constructor print"
    (not (contains_sub ~sub:"Failure(\"error term\")" stdout));
  assert_bool "stamp is FIXTURE-FROM-SOURCE"
    (contains_sub ~sub:"[FIXTURE-FROM-SOURCE]" stdout);
  assert_bool "outcome is a truthful accept"
    (contains_sub ~sub:"Success(unit)" stdout);
  assert_equal ~printer:string_of_int ~msg:"exit 0" 0 status

(** RT-K2: compile --flagship never ignores silently. GEN-8 pins that a
    non-FC05 source still compiles under the overlay (probe-only), so the
    K22 fix is the WO's documented-loudly option: the acceptance prints a
    stderr warning naming the ignored flag and the KARD-E2400 check. *)
let test_RT_K2_flagship_not_ignored _ =
  let status, _stdout, stderr =
    run_cli
      [ "compile"; example "shared_signer.karda"; "--flagship"; "fc05" ]
  in
  assert_equal ~printer:string_of_int ~msg:"K22 compile still succeeds" 0
    status;
  assert_bool "warning names the ignored flag"
    (contains_sub ~sub:"--flagship fc05 is not honored" stderr);
  assert_bool "warning names the canonical plan check (KARD-E2400)"
    (contains_sub ~sub:"KARD-E2400" stderr);
  assert_bool "warning names the flagship program check"
    (contains_sub ~sub:"this source is not an FC05 program" stderr)

(** R reg_RT_K2_flagship_honored — FAM-1 item 5: the canonical FC05 source the
    honored flagship route used to compile is retired; the test now pins
    the KARD-SURFACE-RETIRED refusal with no artifact. *)
let reg_RT_K2_flagship_honored _ =
  if !Surface.retirement_enabled then (

    let fc05_source =
      "credentials: credential' tx`outputs`address\n\
       matches: credentials = datum`beneficiary\n\
       selected: tx`outputs`value where matches\n\
       paid: +/ selected\n\
       paid_lovelace: lovelace' paid\n\
       beneficiary_signed: datum`beneficiary in tx`signatories\n\
       custodian_signed: datum`custodian in tx`signatories\n\
       paid_enough: paid_lovelace >= datum`amount\n\
       unlocked: tx`validity`from >= datum`deadline\n\
       claim_ok: beneficiary_signed & unlocked & paid_enough\n\
       claim_action: redeemer`action = \"CLAIM\"\n\
       cancel_action: redeemer`action = \"CANCEL\"\n\
       claim_selected: claim_action & claim_ok\n\
       cancel_selected: cancel_action & custodian_signed\n\
       authorized: claim_selected | cancel_selected\n\
       require[\"vault action unauthorized\"] authorized"
    in
    let source_path =
      Filename.concat (Filename.get_temp_dir_name ())
        (Printf.sprintf "karta-rt-k2-src-%d.karda" (Unix.getpid ()))
    in
    let oc = open_out_bin source_path in
    output_string oc fc05_source;
    close_out oc;
    let out_path = source_path ^ ".uplc" in
    let status, _stdout, stderr =
      run_cli
        [ "compile"; source_path; "--flagship"; "fc05"; "--beneficiary";
          "k1f-beneficiary"; "--custodian"; "k1f-custodian"; "--minimum"; "5";
          "--deadline"; "10"; "-o"; out_path ]
    in
    let exists = Sys.file_exists out_path in
    (try Sys.remove source_path with _ -> ());
    (try Sys.remove out_path with _ -> ());
    (* FAM-1 item 5: the canonical FC05 source is retired before flagship
       specialization runs: non-zero exit, located KARD-SURFACE-RETIRED naming
       the canonical array route, no artifact published. *)
    assert_bool "retired canonical route refuses" (status <> 0);
    assert_bool "refusal is KARD-SURFACE-RETIRED"
      (contains_sub ~sub:"KARD-SURFACE-RETIRED" stderr);
    assert_bool "refusal names the canonical array route"
      (contains_sub ~sub:"canonical array route" stderr);
    assert_bool "no artifact published" (not exists)
  ) else (

    (* Retirement OFF: the honored flagship route compiles the canonical
       FC05 source as on main, with no ignored-flag warning. *)
    let fc05_source =
      "credentials: credential' tx`outputs`address\n\
       matches: credentials = datum`beneficiary\n\
       selected: tx`outputs`value where matches\n\
       paid: +/ selected\n\
       paid_lovelace: lovelace' paid\n\
       beneficiary_signed: datum`beneficiary in tx`signatories\n\
       custodian_signed: datum`custodian in tx`signatories\n\
       paid_enough: paid_lovelace >= datum`amount\n\
       unlocked: tx`validity`from >= datum`deadline\n\
       claim_ok: beneficiary_signed & unlocked & paid_enough\n\
       claim_action: redeemer`action = \"CLAIM\"\n\
       cancel_action: redeemer`action = \"CANCEL\"\n\
       claim_selected: claim_action & claim_ok\n\
       cancel_selected: cancel_action & custodian_signed\n\
       authorized: claim_selected | cancel_selected\n\
       require[\"vault action unauthorized\"] authorized"
    in
    let source_path =
      Filename.concat (Filename.get_temp_dir_name ())
        (Printf.sprintf "karta-rt-k2-src-%d.karda" (Unix.getpid ()))
    in
    let oc = open_out_bin source_path in
    output_string oc fc05_source;
    close_out oc;
    let out_path = source_path ^ ".uplc" in
    let status, _stdout, stderr =
      run_cli
        [ "compile"; source_path; "--flagship"; "fc05"; "--beneficiary";
          "k1f-beneficiary"; "--custodian"; "k1f-custodian"; "--minimum"; "5";
          "--deadline"; "10"; "-o"; out_path ]
    in
    let exists = Sys.file_exists out_path in
    (try Sys.remove source_path with _ -> ());
    (try Sys.remove out_path with _ -> ());
    assert_equal ~printer:string_of_int ~msg:"honored flagship compiles" 0
      status;
    assert_bool "honored flagship prints no ignored-flag warning"
      (not (contains_sub ~sub:"is not honored" stderr));
    assert_bool "artifact published" exists
  )

(** R reg_RT_K1/LD-K4: the source-literal fixture verdict is selected for a
    family-shaped source whose authorized keys are the source's own. *)
let reg_RT_K1_LD_K4_fixture_literals _ =
  let src =
    "authorized: [\"cust\"]\n\
     signed: authorized in tx`signatories\n\
     flags: int' signed\n\
     count: +/ flags\n\
     enough: count >= 1\n\
     require[\"the custodian must sign\"] enough"
  in
  match Karda_cli_honesty.classify_route src with
  | Karda_cli_honesty.Teaching_vector_source _ -> ()
  | _ -> assert_failure "expected the source-fixture verdict"

(** D2 (r2): a locked source stating its own [0x] keys classifies to the
    source-derived fixture (stamp [FIXTURE-FROM-SOURCE]); a locked source
    with no key literal keeps the generic fixture ([FIXTURE-LOCKED]). *)
let test_LD_K4_locked_source_fixture _ =
  let read path =
    let ic = open_in_bin path in
    let n = in_channel_length ic in
    let s = really_input_string ic n in
    close_in ic;
    s
  in
  let keyed = read (example "shared_signer.karda") in
  (match Karda_cli_honesty.classify_route keyed with
   | Karda_cli_honesty.Teaching_locked_source data ->
       assert_equal ~msg:"keyed locked source stamps from-source"
         "[FIXTURE-FROM-SOURCE]"
         (Karda_cli_honesty.honesty_stamp
            (Karda_cli_honesty.Teaching_locked_source data))
   | _ -> assert_failure "keyed locked source must use the source fixture");
  let keyless =
    "imports:`PlutusV3;\n\
     p:{[ctx]\n\
    \  1b\n\
     };\n\
     compiledValidator:PlutusV3.anyValidator[p];\n\
     PlutusV3.exportValidator[`compiledValidator;compiledValidator];\n"
  in
  (match Karda_cli_honesty.classify_route keyless with
   | Karda_cli_honesty.Teaching_locked _ -> ()
   | _ -> assert_failure "keyless locked source must keep the generic fixture")

let suite =
  "karda RT-K1 RT-K2 LD-K4 L40" >::: [
    "LD-K4 locked source fixture derivation" >:: test_LD_K4_locked_source_fixture;
    "LD-K4 K19 source fixture accepts" >:: test_LD_K4_k19_source_fixture_accepts;
    "LD-K4 L40 unparsable unsupported" >:: test_LD_K4_L40_unparsable_is_unsupported;
    "RT-K1 shared signer source fixture accepts" >:: test_RT_K1_shared_signer_accepts;
    "RT-K2 flagship not ignored" >:: test_RT_K2_flagship_not_ignored;
    "reg_RT_K2_flagship_honored" >:: reg_RT_K2_flagship_honored;
    "reg_RT_K1_LD_K4_fixture_literals" >:: reg_RT_K1_LD_K4_fixture_literals;
  ]

let () = run_test_tt_main suite
