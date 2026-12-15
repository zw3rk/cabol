(* v0.4.0 Wave A2 — CABOL FUNCTION forms for COUNT-SET-BITS,
   FIND-FIRST-SET-BIT, EXP-MOD-INTEGER and RIPEMD-160.

   Authentic differential tests: real .cabol contracts compile through
   the full pipeline (parse -> CIR -> CPS -> compile_from_cps) and the
   emitted validator is evaluated both under the pinned external
   [pluc] and under the in-tree reference evaluator
   ([Eval_reference]), asserting the same accept/reject verdicts.

   [eval_reference] implements countSetBits / findFirstSetBit /
   expModInteger but refuses ripemd_160 by design (located
   [Unsupported], no fake crypto), so the RIPEMD-160 cells run under
   [pluc] only and pin the reference evaluator's refusal. *)

open OUnit2
open Cabol_parser

module Backend = Cabol_backend
module Pluc = Cabol_backend.Pluc_process
module Eval = Cabol_backend.Eval_reference

(* ------------------------------------------------------------------ *)
(* Compile helper (same shape as test_gb_bitwise's [gb_compile], but   *)
(* returning the artifacts so both evaluators can consume them).      *)

let compile_cabol ~label code =
  match Parse.parse_string ~filename:(label ^ ".cabol") code with
  | Error err ->
      assert_failure
        (Printf.sprintf "%s: parse error: %s" label (Parse.format_error err))
  | Ok program ->
      let cps, _locs = Cir_fixture.lower_with_locations program in
      let field_info = Cabol_cps.Field_analysis.analyze_program program cps in
      let input : Backend.Backend_input.t =
        { program = cps;
          source_files = [ { path = label ^ ".cabol"; content = Some code } ];
          field_strategy = Backend.Backend_input.Cabol_fields field_info;
          language_id = "cabol";
          language_version = "0.0.0";
          purpose = None;
          source_map_locs = None }
      in
      let outcome =
        Backend.Compile.compile_from_cps
          (Backend.Backend_config.default ())
          input
      in
      (match outcome.artifacts with
       | Some artifacts -> artifacts
       | None ->
           assert_failure
             (Printf.sprintf "%s: compile failed: %s" label
                (String.concat "; "
                   (List.map Backend.Diagnostic.to_string
                      outcome.diagnostics))))

(* ------------------------------------------------------------------ *)
(* Evaluators                                                          *)

let script_context_data () =
  Cabol_kernel.Sc_fixture.to_script_context_data
    (Cabol_kernel.Sc_fixture.c01_accept_fixture ())

let eval_reference_verdict arts =
  match Eval.evaluate_validator_with_data arts (script_context_data ()) with
  | Eval.Success _ -> `Accepted
  | Eval.Failure msg -> `Rejected msg
  | Eval.Unsupported msg -> `Unsupported msg

let pluc_run ~label text =
  assert_bool
    (label ^ ": pluc is required")
    (Sys.command "command -v pluc >/dev/null 2>&1" = 0);
  match
    Pluc.with_temp_files ~prefix:"v04_crypto_" (fun input _output ->
        match Pluc.try_write_text input text with
        | Error message -> Error message
        | Ok () ->
            let argv =
              [| "pluc"; "--arg";
                 Pluc.data_constant (script_context_data ()); input |]
            in
            (match
               Pluc.run_contained ~program:"pluc" ~argv
                 ~environment:(Unix.environment ()) ~cwd:(Sys.getcwd ())
                 ~stdin:Pluc.Dev_null_stdin ~wall_seconds:30.0
                 ~term_grace_seconds:0.25 ~kill_grace_seconds:0.5
                 ~output_bytes:Pluc.max_output_bytes
             with
             | Error failure ->
                 Error (Pluc.contained_failure_message failure)
             | Ok result -> Ok result))
  with
  | Error message -> assert_failure (label ^ ": " ^ message)
  | Ok result -> result

let pluc_blob result =
  Bytes.to_string result.Pluc.stdout ^ Bytes.to_string result.Pluc.stderr

let includes hay needle =
  let n = String.length needle and h = String.length hay in
  let rec go i =
    if i + n > h then false
    else if String.sub hay i n = needle then true
    else go (i + 1)
  in
  n = 0 || go 0

let assert_pluc_accept ~label arts =
  let result =
    pluc_run ~label arts.Backend.Backend_artifacts.uplc_text
  in
  let out = pluc_blob result in
  assert_bool
    (Printf.sprintf "%s: expected pluc unit accept, output %s" label
       (String.escaped out))
    (result.Pluc.status = Pluc.Exited 0 && includes out "(con unit ())")

let assert_pluc_reject ~label arts =
  let result =
    pluc_run ~label arts.Backend.Backend_artifacts.uplc_text
  in
  let out = pluc_blob result in
  assert_bool
    (Printf.sprintf "%s: expected pluc fail-closed reject, output %s" label
       (String.escaped out))
    (result.Pluc.status <> Pluc.Exited 0
     && (includes out "Encountered error term"
         || includes out "Evaluation error")
     && not (includes out "Type mismatch:"))

let assert_eval_accept ~label arts =
  match eval_reference_verdict arts with
  | `Accepted -> ()
  | `Rejected msg ->
      assert_failure
        (Printf.sprintf "%s: eval_reference rejected: %s" label msg)
  | `Unsupported msg ->
      assert_failure
        (Printf.sprintf "%s: eval_reference unsupported: %s" label msg)

let assert_eval_reject ~label arts =
  match eval_reference_verdict arts with
  | `Rejected _ -> ()
  | `Accepted -> assert_failure (label ^ ": eval_reference accepted")
  | `Unsupported msg ->
      assert_failure
        (Printf.sprintf "%s: eval_reference unsupported: %s" label msg)

(* ------------------------------------------------------------------ *)
(* Contract skeleton (test_gb_bitwise shape)                           *)

let contract ~contract_id ~main_body =
  Printf.sprintf
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. %s.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-DIGEST PIC X(20).
77 WS-N PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-E PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 C.
   10 FILLER PIC X(1).
05 R.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 D.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
%s
        ACCEPT.

END CONTRACT %s.
|}
    contract_id main_body contract_id

(* One accept cell evaluated under BOTH evaluators. *)
let both_accept label code =
  let arts = compile_cabol ~label code in
  assert_pluc_accept ~label arts;
  assert_eval_accept ~label arts

(* One trap cell evaluated under BOTH evaluators. *)
let both_reject label code =
  let arts = compile_cabol ~label code in
  assert_pluc_reject ~label arts;
  assert_eval_reject ~label arts

(* ------------------------------------------------------------------ *)
(* COUNT-SET-BITS                                                      *)

let test_count_set_bits _ =
  both_accept "v04-count-bits"
    (contract ~contract_id:"v04-count-bits" ~main_body:{|
        MOVE FUNCTION COUNT-SET-BITS("") TO WS-N.
        IF WS-N IS NOT EQUAL TO 0
            REJECT BECAUSE "count of empty is 0"
        END-IF.
        MOVE FUNCTION COUNT-SET-BITS(x"00ff") TO WS-N.
        IF WS-N IS NOT EQUAL TO 8
            REJECT BECAUSE "count of 00ff is 8"
        END-IF.
        MOVE FUNCTION COUNT-SET-BITS(x"ff01") TO WS-N.
        IF WS-N IS NOT EQUAL TO 9
            REJECT BECAUSE "count of ff01 is 9"
        END-IF.
        MOVE FUNCTION COUNT-SET-BITS(x"00") TO WS-N.
        IF WS-N IS NOT EQUAL TO 0
            REJECT BECAUSE "count of 00 is 0"
        END-IF.|})

(* ------------------------------------------------------------------ *)
(* FIND-FIRST-SET-BIT (CIP-123: LSB-first; all-zero -> -1)             *)

let test_find_first_set_bit _ =
  both_accept "v04-find-first"
    (contract ~contract_id:"v04-find-first" ~main_body:{|
        MOVE FUNCTION FIND-FIRST-SET-BIT(x"01") TO WS-N.
        IF WS-N IS NOT EQUAL TO 0
            REJECT BECAUSE "bit0 of 01"
        END-IF.
        MOVE FUNCTION FIND-FIRST-SET-BIT(x"08") TO WS-N.
        IF WS-N IS NOT EQUAL TO 3
            REJECT BECAUSE "bit3 of 08"
        END-IF.
        MOVE FUNCTION FIND-FIRST-SET-BIT(x"80") TO WS-N.
        IF WS-N IS NOT EQUAL TO 7
            REJECT BECAUSE "bit7 of 80"
        END-IF.
        MOVE FUNCTION FIND-FIRST-SET-BIT(x"0100") TO WS-N.
        IF WS-N IS NOT EQUAL TO 8
            REJECT BECAUSE "bit8 of 0100"
        END-IF.
        MOVE FUNCTION FIND-FIRST-SET-BIT(x"0000") TO WS-N.
        IF WS-N IS NOT EQUAL TO -1
            REJECT BECAUSE "all-zero gives -1"
        END-IF.
        MOVE FUNCTION FIND-FIRST-SET-BIT("") TO WS-N.
        IF WS-N IS NOT EQUAL TO -1
            REJECT BECAUSE "empty gives -1"
        END-IF.|})

(* ------------------------------------------------------------------ *)
(* EXP-MOD-INTEGER (UPLC argument order: base, exponent, modulus)      *)

let test_exp_mod_integer _ =
  both_accept "v04-exp-mod"
    (contract ~contract_id:"v04-exp-mod" ~main_body:{|
        MOVE FUNCTION EXP-MOD-INTEGER(2, 10, 1000) TO WS-N.
        IF WS-N IS NOT EQUAL TO 24
            REJECT BECAUSE "2^10 mod 1000 is 24"
        END-IF.
        MOVE FUNCTION EXP-MOD-INTEGER(3, 4, 5) TO WS-N.
        IF WS-N IS NOT EQUAL TO 1
            REJECT BECAUSE "3^4 mod 5 is 1"
        END-IF.
        MOVE FUNCTION EXP-MOD-INTEGER(7, 0, 13) TO WS-N.
        IF WS-N IS NOT EQUAL TO 1
            REJECT BECAUSE "x^0 mod m is 1"
        END-IF.
        MOVE FUNCTION EXP-MOD-INTEGER(7, 3, 1) TO WS-N.
        IF WS-N IS NOT EQUAL TO 0
            REJECT BECAUSE "x^e mod 1 is 0"
        END-IF.
        COMPUTE WS-E = 0 - 1.
        MOVE FUNCTION EXP-MOD-INTEGER(3, WS-E, 7) TO WS-N.
        IF WS-N IS NOT EQUAL TO 5
            REJECT BECAUSE "3^-1 mod 7 is 5 (inverse of 3)"
        END-IF.|})

let test_exp_mod_integer_traps _ =
  both_reject "v04-expmod-zero-mod"
    (contract ~contract_id:"v04-expmod-zero-mod" ~main_body:{|
        MOVE FUNCTION EXP-MOD-INTEGER(2, 3, 0) TO WS-N.
        IF WS-N IS NOT EQUAL TO 0
            REJECT BECAUSE "unreachable"
        END-IF.|});
  both_reject "v04-expmod-neg-mod"
    (contract ~contract_id:"v04-expmod-neg-mod" ~main_body:{|
        COMPUTE WS-E = 0 - 5.
        MOVE FUNCTION EXP-MOD-INTEGER(2, 3, WS-E) TO WS-N.
        IF WS-N IS NOT EQUAL TO 0
            REJECT BECAUSE "unreachable"
        END-IF.|});
  both_reject "v04-expmod-no-inverse"
    (contract ~contract_id:"v04-expmod-no-inverse" ~main_body:{|
        COMPUTE WS-E = 0 - 1.
        MOVE FUNCTION EXP-MOD-INTEGER(2, WS-E, 4) TO WS-N.
        IF WS-N IS NOT EQUAL TO 0
            REJECT BECAUSE "unreachable"
        END-IF.|})

(* ------------------------------------------------------------------ *)
(* RIPEMD-160 (pluc only: eval_reference refuses ripemd_160)           *)

let test_ripemd160 _ =
  let arts =
    compile_cabol ~label:"v04-ripemd160"
      (contract ~contract_id:"v04-ripemd160" ~main_body:{|
        MOVE FUNCTION RIPEMD-160("") TO WS-DIGEST.
        IF WS-DIGEST IS NOT EQUAL TO x"9c1185a5c5e9fc54612808977ee8f548b2258d31"
            REJECT BECAUSE "ripemd160 of empty"
        END-IF.
        MOVE FUNCTION RIPEMD-160("abc") TO WS-DIGEST.
        IF WS-DIGEST IS NOT EQUAL TO x"8eb208f7e05d987a9b044a8e98c6b087f15a0bfc"
            REJECT BECAUSE "ripemd160 of abc"
        END-IF.|})
  in
  assert_pluc_accept ~label:"v04-ripemd160" arts;
  (* The reference evaluator refuses ripemd_160 by design: pin the
     located refusal instead of pretending agreement. *)
  (match eval_reference_verdict arts with
   | `Unsupported _ -> ()
   | `Accepted -> assert_failure "ripemd160: eval_reference must refuse"
   | `Rejected _ ->
       assert_failure "ripemd160: eval_reference must refuse, not reject")

(* ------------------------------------------------------------------ *)
(* Checker validation: arity/kind diagnostics stay located             *)

let test_checker_arity _ =
  let code =
    contract ~contract_id:"v04-arity" ~main_body:{|
        MOVE FUNCTION COUNT-SET-BITS("a", "b") TO WS-N.|}
  in
  match Parse.parse_string ~filename:"v04_arity.cabol" code with
  | Ok prog ->
      (try
         ignore (Cir_fixture.lower prog);
         assert_failure "expected TYPE007 arity refusal"
       with
       | Cabol_cps.Transform_error.Error
           (Cabol_cps.Transform_error.Located (_, msg)) ->
           assert_bool
             (Printf.sprintf "expected TYPE007 in: %s" msg)
             (includes msg "TYPE007"))
  | Error err ->
      assert_failure
        (Printf.sprintf "parse error: %s" (Parse.format_error err))

let () =
  run_test_tt_main
    ("v04-crypto-bitwise"
     >::: [ "count-set-bits" >:: test_count_set_bits;
            "find-first-set-bit" >:: test_find_first_set_bit;
            "exp-mod-integer" >:: test_exp_mod_integer;
            "exp-mod-integer traps" >:: test_exp_mod_integer_traps;
            "ripemd-160" >:: test_ripemd160;
            "checker arity" >:: test_checker_arity ])
