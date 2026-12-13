(** reg_H5_seven_builtins_exposed — 2026-09-12 review H5.

    Original repro: AppendString, EqualsString, EncodeUtf8, DecodeUtf8,
    ChooseData, ChooseUnit and MkNilPairData had no CABOL route — a CALL
    naming them died with [Unknown function]. The fix gives each one a
    CALL surface row; this file pins the exposure:

    + every CALL compiles end-to-end and the emitted UPLC names the
      builtin (semantic where the bytestring surface can observe it:
      choose-unit round-trips an integer through the REJECT guard);
    − wrong usage is refused with a diagnostic naming the op, never
      silently tolerated;
    R one program using ALL SEVEN compiles and validates — the exact
      program shape that failed before the fix. *)

open OUnit2

module Eval = Cabol_backend.Eval_reference

let parse source =
  match Cabol_parser.Parse.parse_string ~filename:"reg-h5.cabol" source with
  | Ok prog -> prog
  | Error err -> assert_failure ("parse: " ^ Cabol_parser.Parse.format_error err)

(** Full pipeline to artifacts, mirroring the backend test harness.
    [compile_at O0] for structural presence pins: at O>=1 the optimizer
    legitimately dead-code-eliminates CALL results that no condition
    observes, which would hide the builtin without saying anything
    about surface reachability. *)
let compile_at opt source =
  let ast = parse source in
  let cps_prog = Cir_fixture.lower ast in
  let field_info = Cabol_cps.Field_analysis.analyze_program ast cps_prog in
  let input : Cabol_backend.Backend_input.t =
    {
      program = cps_prog;
      source_files =
        [ { path = "reg-h5.cabol"; content = Some source } ];
      field_strategy = Cabol_backend.Backend_input.Cabol_fields field_info;
      language_id = "cabol";
      language_version = "0.0.0";
      purpose = None;
      source_map_locs = None;
    }
  in
  let config =
    { (Cabol_backend.Backend_config.default ()) with
      Cabol_backend.Backend_config.optimization = opt }
  in
  let outcome = Cabol_backend.Compile.compile_from_cps config input in
  match outcome.Cabol_backend.Compile.artifacts with
  | None ->
      assert_failure
        ("compile failed: "
        ^ String.concat "; "
            (List.map Cabol_backend.Diagnostic.to_string outcome.diagnostics))
  | Some arts -> arts

let compile source = compile_at Cabol_common.Optimization_level.O0 source

let contains haystack needle =
  let n = String.length needle in
  let rec loop i =
    i + n <= String.length haystack
    && (String.sub haystack i n = needle || loop (i + 1))
  in
  n = 0 || loop 0

(** A program body that exercises [call_line] and then terminates. *)
let program call_line =
  Printf.sprintf
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. reg-h5.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-N PIC 9(2) VALUE 42.
01 WS-M PIC 9 VALUE 0.
01 WS-BYTES PIC X(3) VALUE "abc".
01 WS-STR PIC X(6).
01 WS-JOIN PIC X(6).
01 WS-BACK PIC X(6).
01 WS-EQ PIC X(1) VALUE SPACE.

PROCEDURE DIVISION.
    MAIN.
        %s
        GO-BACK.

END CONTRACT reg-h5.
|}
    call_line

let seven_calls =
  {|
        CALL "decode-utf8" USING WS-BYTES RETURNING WS-STR.
        CALL "append-string" USING WS-STR WS-STR RETURNING WS-JOIN.
        CALL "encode-utf8" USING WS-JOIN RETURNING WS-BACK.
        CALL "equals-string" USING WS-STR WS-STR RETURNING WS-EQ.
        CALL "choose-unit" USING WS-N RETURNING WS-M.
        CALL "mk-nil-pair-data" RETURNING WS-EQ.
        CALL "choose-data" USING WS-STR WS-STR WS-STR WS-STR WS-STR WS-STR WS-STR RETURNING WS-JOIN.
|}

(* ---- + positives: the CALL surface reaches each builtin ---- *)

let exposes_builtin call_line builtin _ =
  let arts = compile (program call_line) in
  assert_bool
    (Printf.sprintf "compiled UPLC must contain (builtin %s): %s" builtin
       arts.Cabol_backend.Backend_artifacts.uplc_text)
    (contains arts.Cabol_backend.Backend_artifacts.uplc_text
       ("builtin " ^ builtin))

let test_string_semantics _ =
  let arts = compile (program {|
        CALL "decode-utf8" USING WS-BYTES RETURNING WS-STR.
        CALL "append-string" USING WS-STR WS-STR RETURNING WS-JOIN.
        CALL "encode-utf8" USING WS-JOIN RETURNING WS-BACK.
        IF WS-BACK IS NOT EQUAL TO "abcabc"
            REJECT BECAUSE "UTF-8 round trip changed the payload"
        END-IF.
        CALL "equals-string" USING WS-STR WS-BYTES RETURNING WS-EQ.
        IF WS-EQ IS NOT EQUAL TO "1"
            REJECT BECAUSE "equal strings differ"
        END-IF.
        CALL "equals-string" USING WS-STR WS-JOIN RETURNING WS-EQ.
        IF WS-EQ IS EQUAL TO "1"
            REJECT BECAUSE "different strings compare equal"
        END-IF.
  |}) in
  let sc = Cabol_kernel.Sc_fixture.to_script_context_data
      (Cabol_kernel.Sc_fixture.c01_accept_fixture ()) in
  match Eval.evaluate_validator_with_data arts sc with
  | Eval.Success _ -> ()
  | other -> assert_failure (Eval.string_of_outcome other)

let test_choose_unit_semantics _ =
  let src =
    Printf.sprintf
      {|
IDENTIFICATION DIVISION.
CONTRACT-ID. reg-h5-unit.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-N PIC 9(2) VALUE 42.
01 WS-M PIC 9 VALUE 0.

PROCEDURE DIVISION.
    MAIN.
        CALL "choose-unit" USING 42 RETURNING WS-M.
        IF WS-M IS NOT EQUAL TO 42
            REJECT BECAUSE "choose-unit lost the value"
        END-IF.
        GO-BACK.

END CONTRACT reg-h5-unit.
|}
  in
  let arts = compile src in
  let sc =
    Cabol_kernel.Sc_fixture.to_script_context_data
      (Cabol_kernel.Sc_fixture.c01_accept_fixture ())
  in
  match Eval.evaluate_validator_with_data arts sc with
  | Eval.Success _ -> ()
  | other ->
      assert_failure
        ("choose-unit must preserve the value (accept), got: "
        ^ Eval.string_of_outcome other)

(* ---- − negatives: usage errors are refused, naming the op ---- *)

let refuses message source _ =
  assert_raises
    (Cabol_cps.Transform_error.Error (Cabol_cps.Transform_error.InvalidCallUsage message))
    (fun () -> ignore (Cir_fixture.lower (parse source)))

let refuses_usage message call_line =
  Printf.sprintf "refuses: %s" message >:: refuses message (program call_line)

(* ---- R regression: all seven in one program ---- *)

(* Default optimization level: the original defect was a compile-time
   [Unknown function] failure, so plain compile success is the repro. *)
let test_all_seven_together _ =
  ignore (compile_at (Cabol_common.Optimization_level.O2) (program seven_calls));
  let arts = compile (program seven_calls) in
  List.iter
    (fun b ->
      assert_bool
        (Printf.sprintf "all-seven repro must contain (builtin %s)" b)
        (contains arts.Cabol_backend.Backend_artifacts.uplc_text
           ("builtin " ^ b)))
    [
      "appendString";
      "equalsString";
      "encodeUtf8";
      "decodeUtf8";
      "chooseData";
      "chooseUnit";
      "mkNilPairData";
    ]

let () =
  run_test_tt_main
    ("reg-h5-seven-builtins-exposed"
    >::: [
           "strings round trip through UTF-8" >:: test_string_semantics;
           "append-string lowers to appendString"
           >:: exposes_builtin
                 {|
        CALL "append-string" USING WS-BYTES WS-BYTES RETURNING WS-JOIN.
|}
                 "appendString";
           "equals-string lowers to equalsString"
           >:: exposes_builtin
                 {|
        CALL "equals-string" USING WS-BYTES WS-BYTES RETURNING WS-EQ.
|}
                 "equalsString";
           "encode-utf8 lowers to encodeUtf8"
           >:: exposes_builtin
                 {|
        CALL "encode-utf8" USING WS-BYTES RETURNING WS-STR.
|}
                 "encodeUtf8";
           "decode-utf8 lowers to decodeUtf8"
           >:: exposes_builtin
                 {|
        CALL "decode-utf8" USING WS-BYTES RETURNING WS-STR.
|}
                 "decodeUtf8";
           "choose-data lowers to chooseData"
           >:: exposes_builtin
                 {|
        CALL "choose-data" USING WS-BYTES WS-BYTES WS-BYTES WS-BYTES WS-BYTES WS-BYTES WS-BYTES RETURNING WS-STR.
|}
                 "chooseData";
           "choose-unit lowers to chooseUnit"
           >:: exposes_builtin
                 {|
        CALL "choose-unit" USING WS-N RETURNING WS-M.
|}
                 "chooseUnit";
           "mk-nil-pair-data lowers to mkNilPairData"
           >:: exposes_builtin
                 {|
        CALL "mk-nil-pair-data" RETURNING WS-EQ.
|}
                 "mkNilPairData";
           "choose-unit preserves the value (REJECT-guarded)"
           >:: test_choose_unit_semantics;
           refuses_usage
             "append-string requires 2 input(s) and a return variable"
             {|
        CALL "append-string" USING WS-BYTES RETURNING WS-JOIN.
|};
           refuses_usage
             "equals-string requires 2 input(s) and a return variable"
             {|
        CALL "equals-string" USING WS-BYTES WS-BYTES WS-BYTES RETURNING WS-EQ.
|};
           refuses_usage
             "encode-utf8 requires 1 input(s) and a return variable"
             {|
        CALL "encode-utf8" USING WS-BYTES WS-BYTES RETURNING WS-STR.
|};
           refuses_usage
             "decode-utf8 requires 1 input(s) and a return variable"
             {|
        CALL "decode-utf8" RETURNING WS-STR.
|};
           "refuses: choose-data wrong branch count"
           >:: refuses
                 "choose-data requires (data, constr, map, list, int, bytestring, string) branches and a RETURNING variable"
                 (program
                    {|
        CALL "choose-data" USING WS-BYTES WS-BYTES RETURNING WS-STR.
|});
           "refuses: choose-unit wrong operand count"
           >:: refuses
                 "choose-unit requires one operand and a RETURNING variable"
                 (program
                    {|
        CALL "choose-unit" USING WS-N WS-N RETURNING WS-M.
|});
           "refuses: mk-nil-pair-data takes no parameters"
           >:: refuses
                 "mk-nil-pair-data takes no parameters and requires a RETURNING variable"
                 (program {|
        CALL "mk-nil-pair-data" USING WS-N RETURNING WS-M.
|});
           "R: all seven CALLs in one program"
           >:: test_all_seven_together;
         ])
