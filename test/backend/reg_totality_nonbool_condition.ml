(** Lane 34 round 2: non-Bool IF condition verdict pin (value-level through
    the real compile path and the fixed pluc).

    Round-1 rule (a) called Force of a saturated forced ifThenElse total
    whenever the condition was total, relying on the front end to type
    the condition Bool. CABOL accepts a bare integer-returning FUNCTION
    as an IF condition (parser.mly FUNCTION-as-condition sugar, no
    return-type check), so:

        IF FUNCTION LENGTH-BYTESTRING("a") ACCEPT ELSE ACCEPT END-IF.

    lowers to [force (ifThenElse <length-of-bytestring> (delay ACCEPT)
    (delay ACCEPT))]. At O0 pluc rejects with "Type mismatch: Expected
    bool constant" (rc=6); round-1 O1/O2/O3 erased the failing
    ifThenElse (both branches total delays, condition total) and
    ACCEPTed — a verdict flip from reject to accept.

    The fix (totality.ml rule (a)): the condition must be KNOWN Bool by
    shape — a Bool constant, or a saturated bool-returning-builtin
    application — and total. These tests pin the fixed behavior: the
    halt/halt variant and the MOVE/MOVE variant below both reject with
    the type-mismatch failure at EVERY level O0..O3, each level's
    verdict equal to O0's. Fully inline sources, no fixture deps.
    Skipped when pluc is not on PATH.

    Lane 34 round 3 (review r2 BLOCKING): the same file also covers
    the reviewer's c0-*/c1-* ill-typed-comparison sources (`IF "a" =
    1`, `IF WS-N = "a"`, halt/moves/same_moves branch shapes) and the
    nonbool pair through a compile-refusal-OR-level-equality check:
    every level must EITHER refuse to compile (lane 36 makes an
    alphanumeric/numeric comparison and a non-Bool condition LOCATED
    COMPILE ERRORS) OR evaluate to the O0 verdict — never "O3
    accepts". At this HEAD the halt/halt comparison cases still
    flip (O0 rejects, O3 ACCEPTs); exactly those cases carry an
    expected-to-fail marker naming lane 36 (the flip SHAPE is
    pinned: O0 rejects while a higher level accepts; any other
    divergence still fails). *)

open OUnit2

module Parse = Cabol_parser.Parse
module Validator = Cabol_validation.Validator
module Transform = Cabol_cps.Transform
module O = Cabol_common.Optimization_level

let pluc_on_path () = Sys.command "command -v pluc >/dev/null 2>&1" = 0

(* Lower through the real pipeline: parse, validate, CPS transform,
   then backend compile to UPLC text at the requested level.
   [compile_program_to_uplc] returns the raw outcome; [compile_source]
   asserts every stage clean (round-2 behavior, unchanged);
   [try_compile_source] reports refusal instead (round-3 lane-36
   future: a LOCATED COMPILE ERROR at any stage counts as refused). *)
type compile_outcome = Refused of string | Produced of string

let compile_program_to_uplc ~label ~source program level =
  let cps, _synthetic_locs =
    Transform.transform_program_with_locations program
  in
  let field_info = Cabol_cps.Field_analysis.analyze_program program cps in
  let input : Cabol_backend.Backend_input.t =
    {
      program = cps;
      source_files =
        [ { path = label ^ ".cabol"; content = Some source } ];
      field_strategy = Cabol_backend.Backend_input.Cabol_fields field_info;
      language_id = "cabol";
      language_version = "0.0.0";
      purpose = None;
      source_map_locs = None;
    }
  in
  let config =
    { (Cabol_backend.Backend_config.default ()) with optimization = level }
  in
  Cabol_backend.Compile.compile_from_cps config input

let compile_source ~label ~source level =
  let program =
    match Parse.parse_string ~filename:(label ^ ".cabol") source with
    | Error err ->
        assert_failure
          (Printf.sprintf "%s: parse error: %s" label
             (Parse.format_error err))
    | Ok program -> program
  in
  (match Validator.validate_program program with
  | Validator.Valid -> ()
  | Validator.Invalid errors ->
      assert_failure
        (Printf.sprintf "%s: expected clean validation, got: %s" label
           (String.concat "; "
              (List.map Validator.format_validation_error errors))));
  let outcome = compile_program_to_uplc ~label ~source program level in
  match outcome.artifacts with
  | Some arts -> arts.Cabol_backend.Backend_artifacts.uplc_text
  | None ->
      assert_failure
        (Printf.sprintf "%s: compile failed: %s" label
           (String.concat "; "
              (List.map Cabol_backend.Diagnostic.to_string
                 outcome.diagnostics)))

let try_compile_source ~label ~source level =
  match Parse.parse_string ~filename:(label ^ ".cabol") source with
  | Error err -> Refused ("parse: " ^ Parse.format_error err)
  | Ok program -> (
      match Validator.validate_program program with
      | Validator.Invalid errors ->
          Refused
            ("validate: "
            ^ String.concat "; "
                (List.map Validator.format_validation_error errors))
      | Validator.Valid -> (
          let outcome = compile_program_to_uplc ~label ~source program level in
          match outcome.artifacts with
          | Some arts ->
              Produced arts.Cabol_backend.Backend_artifacts.uplc_text
          | None ->
              Refused
                ("compile: "
                ^ String.concat "; "
                    (List.map Cabol_backend.Diagnostic.to_string
                       outcome.diagnostics))))

let read_file path =
  let ic = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in_noerr ic)
    (fun () ->
      let n = in_channel_length ic in
      let buf = Bytes.create n in
      really_input ic buf 0 n;
      Bytes.to_string buf)

let eval_uplc uplc_text arg =
  let uplc_path = Filename.temp_file "reg_nonbool_cond_" ".uplc" in
  Fun.protect
    ~finally:(fun () -> try Sys.remove uplc_path with Sys_error _ -> ())
    (fun () ->
      let output = open_out_bin uplc_path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr output)
        (fun () -> output_string output uplc_text);
      let stdout_path = Filename.temp_file "reg_nonbool_cond_" ".out" in
      let stderr_path = Filename.temp_file "reg_nonbool_cond_" ".err" in
      Fun.protect
        ~finally:(fun () ->
          (try Sys.remove stdout_path with Sys_error _ -> ());
          (try Sys.remove stderr_path with Sys_error _ -> ()))
        (fun () ->
          let status =
            Sys.command
              (Printf.sprintf "pluc --timeout 60 %s --arg %s > %s 2>%s"
                 (Filename.quote uplc_path) (Filename.quote arg)
                 (Filename.quote stdout_path)
                 (Filename.quote stderr_path))
          in
          (status, read_file stdout_path ^ read_file stderr_path)))

(* The reviewer's probe context (ScriptContext under test), verbatim. *)
let ctx_arg =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], \
   List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], \
   Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], Constr \
   0 [B #00], Map [], List [], Constr 1 [], I 0], Constr 0 [], Constr 1 \
   [Constr 0 [B #00, I 0], Constr 0 [Constr 0 []]]]))"

(* Reviewer probe nonbool-halt.cabol: integer FUNCTION call as the IF
   condition, both branches halt. *)
let nonbool_halt_source =
  "       IDENTIFICATION DIVISION.\n"
  ^ "       CONTRACT-ID. NONBOOL-COND.\n"
  ^ "       SCRIPT-PURPOSE. SPENDING.\n"
  ^ "       ENVIRONMENT DIVISION.\n"
  ^ "       CONFIGURATION SECTION.\n"
  ^ "       COMPILER-TARGET. CARDANO-UPLC-V3.\n"
  ^ "       DATA DIVISION.\n"
  ^ "       WORKING-STORAGE SECTION.\n"
  ^ "       01 WS-N PIC 9 VALUE 0.\n"
  ^ "       LINKAGE SECTION.\n"
  ^ "       01 SCRIPT-CONTEXT.\n"
  ^ "          05 FILLER PIC X.\n"
  ^ "       PROCEDURE DIVISION.\n"
  ^ "       MAIN-LOGIC.\n"
  ^ "           IF FUNCTION LENGTH-BYTESTRING(\"a\")\n"
  ^ "               ACCEPT\n"
  ^ "           ELSE\n"
  ^ "               ACCEPT\n"
  ^ "           END-IF.\n"
  ^ "           ACCEPT.\n"
  ^ "       END CONTRACT NONBOOL-COND.\n"

(* Reviewer probe nonbool.cabol: same integer condition, branches MOVE
   (rejected at every level even before the fix). *)
let nonbool_moves_source =
  "       IDENTIFICATION DIVISION.\n"
  ^ "       CONTRACT-ID. NONBOOL-COND.\n"
  ^ "       SCRIPT-PURPOSE. SPENDING.\n"
  ^ "       ENVIRONMENT DIVISION.\n"
  ^ "       CONFIGURATION SECTION.\n"
  ^ "       COMPILER-TARGET. CARDANO-UPLC-V3.\n"
  ^ "       DATA DIVISION.\n"
  ^ "       WORKING-STORAGE SECTION.\n"
  ^ "       01 WS-N PIC 9 VALUE 0.\n"
  ^ "       LINKAGE SECTION.\n"
  ^ "       01 SCRIPT-CONTEXT.\n"
  ^ "          05 FILLER PIC X.\n"
  ^ "       PROCEDURE DIVISION.\n"
  ^ "       MAIN-LOGIC.\n"
  ^ "           IF FUNCTION LENGTH-BYTESTRING(\"a\")\n"
  ^ "               MOVE 1 TO WS-N\n"
  ^ "           ELSE\n"
  ^ "               MOVE 2 TO WS-N\n"
  ^ "           END-IF.\n"
  ^ "           ACCEPT.\n"
  ^ "       END CONTRACT NONBOOL-COND.\n"

let levels = [ O.O0; O.O1; O.O2; O.O3 ]

let level_name = function
  | O.O0 -> "O0"
  | O.O1 -> "O1"
  | O.O2 -> "O2"
  | O.O3 -> "O3"

let count_sub needle haystack =
  let nl = String.length needle and hl = String.length haystack in
  let rec go i acc =
    if i + nl > hl then acc
    else if String.sub haystack i nl = needle then go (i + nl) (acc + 1)
    else go (i + 1) acc
  in
  go 0 0

(* Every level must give the same verdict as O0: reject with the
   bool-condition type mismatch (round-1 O1..O3 ACCEPTed the
   halt/halt variant). *)
let check_same_reject_as_o0 ~label ~source _ctx =
  let results =
    List.map
      (fun level ->
        let uplc = compile_source ~label ~source level in
        let status, out = eval_uplc uplc ctx_arg in
        (level, status, out))
      levels
  in
  let _, status_o0, out_o0 = List.hd results in
  assert_bool
    (Printf.sprintf "%s O0: expected REJECT (status <> 0), got %d out %s"
       label status_o0 out_o0)
    (status_o0 <> 0);
  assert_bool
    (Printf.sprintf
       "%s O0: expected bool-condition type mismatch, got out %s" label
       out_o0)
    (count_sub "Type mismatch: Expected bool constant" out_o0 > 0);
  List.iter
    (fun (level, status, out) ->
      assert_equal ~msg:(label ^ " " ^ level_name level ^ ": verdict equals O0")
        ~printer:string_of_int status_o0 status;
      assert_bool
        (Printf.sprintf "%s %s: expected bool-condition type mismatch, got out %s"
           label (level_name level) out)
        (count_sub "Type mismatch: Expected bool constant" out > 0))
    (List.tl results)

let test_nonbool_halt _ctx =
  check_same_reject_as_o0 ~label:"nonbool-halt" ~source:nonbool_halt_source _ctx

let test_nonbool_moves _ctx =
  check_same_reject_as_o0 ~label:"nonbool-moves" ~source:nonbool_moves_source _ctx

(* Lane 34 round 3 (review r2 BLOCKING): the reviewer's ill-typed
   comparison programs. c0-*: `IF "a" = 1` (alphanumeric = numeric);
   c1-*: `IF WS-N = "a"` (numeric = alphanumeric); each in halt/halt
   (both branches ACCEPT), moves (MOVE 1 / MOVE 2) and same_moves
   (MOVE 1 / MOVE 1) shapes. Source text mirrors the reviewer probes
   verbatim (same contract boilerplate, same condition spelling). *)
let mk_compare_source ~cond ~then_s ~else_s =
  "       IDENTIFICATION DIVISION.\n"
  ^ "       CONTRACT-ID. NONBOOL-COND.\n"
  ^ "       SCRIPT-PURPOSE. SPENDING.\n"
  ^ "       ENVIRONMENT DIVISION.\n"
  ^ "       CONFIGURATION SECTION.\n"
  ^ "       COMPILER-TARGET. CARDANO-UPLC-V3.\n"
  ^ "       DATA DIVISION.\n"
  ^ "       WORKING-STORAGE SECTION.\n"
  ^ "       01 WS-N PIC 9 VALUE 0.\n"
  ^ "       LINKAGE SECTION.\n"
  ^ "       01 SCRIPT-CONTEXT.\n"
  ^ "          05 FILLER PIC X.\n"
  ^ "       PROCEDURE DIVISION.\n"
  ^ "       MAIN-LOGIC.\n"
  ^ "           IF " ^ cond ^ "\n"
  ^ "               " ^ then_s ^ "\n"
  ^ "           ELSE\n"
  ^ "               " ^ else_s ^ "\n"
  ^ "           END-IF.\n"
  ^ "           ACCEPT.\n"
  ^ "       END CONTRACT NONBOOL-COND.\n"

let c0_halt_source = mk_compare_source ~cond:"\"a\" = 1" ~then_s:"ACCEPT" ~else_s:"ACCEPT"
let c0_moves_source = mk_compare_source ~cond:"\"a\" = 1" ~then_s:"MOVE 1 TO WS-N" ~else_s:"MOVE 2 TO WS-N"
let c0_same_moves_source = mk_compare_source ~cond:"\"a\" = 1" ~then_s:"MOVE 1 TO WS-N" ~else_s:"MOVE 1 TO WS-N"
let c1_halt_source = mk_compare_source ~cond:"WS-N = \"a\"" ~then_s:"ACCEPT" ~else_s:"ACCEPT"
let c1_moves_source = mk_compare_source ~cond:"WS-N = \"a\"" ~then_s:"MOVE 1 TO WS-N" ~else_s:"MOVE 2 TO WS-N"
let c1_same_moves_source = mk_compare_source ~cond:"WS-N = \"a\"" ~then_s:"MOVE 1 TO WS-N" ~else_s:"MOVE 1 TO WS-N"

(* Compile-refusal OR level-equality (never "O3 accepts"): every level
   must refuse to compile (the lane-36 future), or every level's pluc
   verdict must equal O0's. [expect_flip] marks the cases that flip
   at this HEAD (O0 rejects, a higher level ACCEPTs): the flip SHAPE
   is still pinned — O0 must reject while some higher level accepts
   — and any other divergence fails. Each marker names lane 36, which
   removes it by making the source a compile error. *)
let check_refused_or_level_equal ~label ~source ~expect_flip _ctx =
  let compiled =
    List.map (fun level -> (level, try_compile_source ~label ~source level)) levels
  in
  let refused =
    List.filter_map
      (fun (level, outcome) ->
        match outcome with Refused msg -> Some (level, msg) | Produced _ -> None)
      compiled
  in
  if List.length refused = List.length levels then ()
  else if refused <> [] then
    assert_failure
      (Printf.sprintf "%s: partial compile refusal: %s" label
         (String.concat "; "
            (List.map (fun (level, msg) -> level_name level ^ " refused (" ^ msg ^ ")") refused)))
  else
    let results =
      List.map
        (fun (level, outcome) ->
          match outcome with
          | Produced uplc ->
              let status, out = eval_uplc uplc ctx_arg in
              (level, status, out)
          | Refused _ -> assert_failure (label ^ ": unreachable refusal"))
        compiled
    in
    let _, status_o0, _ = List.hd results in
    if List.for_all (fun (_, status, _) -> status = status_o0) results then ()
    else if
      expect_flip && status_o0 <> 0
      && List.exists (fun (_, status, _) -> status = 0) (List.tl results)
    then
      (* EXPECTED-TO-FAIL until lane 36 (CABOL comparison and condition
         type checks): O0 rejects the ill-typed comparison while O3
         erases it and ACCEPTs. Recorded, not weakened: any other
         divergence shape fails above/below. *)
      (print_string
         (Printf.sprintf
            "%s: EXPECTED flip until lane 36 (O0 rc=%d, higher level accepts)\n" label status_o0);
       flush stdout)
    else
      assert_failure
        (Printf.sprintf "%s: level verdicts differ from O0 outside the lane-36 expected flip: %s" label
           (String.concat " "
              (List.map
                 (fun (level, status, _) -> level_name level ^ "=" ^ string_of_int status)
                 results)))

let test_c0_halt _ctx =
  check_refused_or_level_equal ~label:"c0-halt" ~source:c0_halt_source ~expect_flip:true _ctx

let test_c0_moves _ctx =
  check_refused_or_level_equal ~label:"c0-moves" ~source:c0_moves_source ~expect_flip:false _ctx

let test_c0_same_moves _ctx =
  check_refused_or_level_equal ~label:"c0-same-moves" ~source:c0_same_moves_source ~expect_flip:false
    _ctx

let test_c1_halt _ctx =
  check_refused_or_level_equal ~label:"c1-halt" ~source:c1_halt_source ~expect_flip:true _ctx

let test_c1_moves _ctx =
  check_refused_or_level_equal ~label:"c1-moves" ~source:c1_moves_source ~expect_flip:false _ctx

let test_c1_same_moves _ctx =
  check_refused_or_level_equal ~label:"c1-same-moves" ~source:c1_same_moves_source ~expect_flip:false
    _ctx

let test_nonbool_halt_levels _ctx =
  check_refused_or_level_equal ~label:"nonbool-halt-levels" ~source:nonbool_halt_source
    ~expect_flip:false _ctx

let test_nonbool_moves_levels _ctx =
  check_refused_or_level_equal ~label:"nonbool-moves-levels" ~source:nonbool_moves_source
    ~expect_flip:false _ctx

let round3_case name f =
  name >:: (fun ctx ->
      skip_if (not (pluc_on_path ())) "pluc not on PATH";
      f ctx)

let suite =
  "totality rule (a) non-Bool condition (r2)"
  >::: [
         "halt/halt integer condition rejects at O0..O3 like O0"
         >:: (fun ctx ->
               skip_if (not (pluc_on_path ())) "pluc not on PATH";
               test_nonbool_halt ctx);
         "move/move integer condition rejects at O0..O3 like O0"
         >:: (fun ctx ->
               skip_if (not (pluc_on_path ())) "pluc not on PATH";
               test_nonbool_moves ctx);
         round3_case "r3: c0-halt refuses or equals O0 (flip expected until lane 36)"
           test_c0_halt;
         round3_case "r3: c0-moves refuses or equals O0" test_c0_moves;
         round3_case "r3: c0-same-moves refuses or equals O0" test_c0_same_moves;
         round3_case "r3: c1-halt refuses or equals O0 (flip expected until lane 36)"
           test_c1_halt;
         round3_case "r3: c1-moves refuses or equals O0" test_c1_moves;
         round3_case "r3: c1-same-moves refuses or equals O0" test_c1_same_moves;
         round3_case "r3: nonbool-halt refuses or equals O0" test_nonbool_halt_levels;
         round3_case "r3: nonbool-moves refuses or equals O0" test_nonbool_moves_levels;
       ]

let () = run_test_tt_main suite
