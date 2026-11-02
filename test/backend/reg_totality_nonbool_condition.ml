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

    Lane 34 round 3 (review r2 BLOCKING) added the reviewer's c0-*/c1-*
    ill-typed-comparison sources (`IF "a" = 1`, `IF WS-N = "a"`,
    halt/moves/same_moves branch shapes) and the nonbool pair through
    a compile-refusal-OR-level-equality check with an expected-to-fail
    marker on the two halt/halt comparison cases (naming lane 36).

    Lane 34 round 5 (lane-36 landing, staging 57761f850, REVIEW-R6
    ACCEPT): lane 36 makes an alphanumeric/numeric comparison and a
    non-Bool condition LOCATED COMPILE ERRORS (CBL-67, CBL-66), so
    both markers are gone. Every case below is now a compile refusal
    at EVERY level O0..O3 with the code asserted: c0-*/c1-* refuse
    with CBL-67, the nonbool pair with CBL-66. No pluc verdict is
    evaluated — nothing compiles, at any level. *)

open OUnit2

module Parse = Cabol_parser.Parse
module Validator = Cabol_validation.Validator
module Transform = Cabol_cps.Transform
module O = Cabol_common.Optimization_level

(* Lower through the real pipeline: parse, validate, CPS transform,
   then backend compile to UPLC text at the requested level.
   [compile_program_to_uplc] returns the raw outcome;
   [try_compile_source] reports refusal instead: a LOCATED COMPILE
   ERROR at any stage counts as refused. *)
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
          (* The lane-36 front-end checks raise [Transform_error.Error]
             out of the CPS transform (the CLI prints them as located
             [CBL-66]/[CBL-67] errors): catching the raise here keeps
             the refusal observable through this library path too. *)
          match compile_program_to_uplc ~label ~source program level with
          | outcome -> (
              match outcome.artifacts with
              | Some arts ->
                  Produced arts.Cabol_backend.Backend_artifacts.uplc_text
              | None ->
                  Refused
                    ("compile: "
                    ^ String.concat "; "
                        (List.map Cabol_backend.Diagnostic.to_string
                           outcome.diagnostics)))
          | exception Cabol_cps.Transform_error.Error err ->
              Refused
                ("transform: " ^ Cabol_cps.Transform_error.to_string err)))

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

(* Lane 34 round 5 (lane-36 landing): every case below must REFUSE to
   compile at EVERY level O0..O3, and the refusal diagnostic must carry
   the expected lane-36 code ([CBL-67] for mixed-kind comparisons,
   [CBL-66] for non-Bool conditions). A produced UPLC at any level, or
   a refusal without the code, fails. Pure compile checks: no pluc. *)
let check_refused_with_code ~label ~source ~code =
  let needle = "[" ^ code ^ "]" in
  let has_code msg =
    let nl = String.length needle and hl = String.length msg in
    let rec go i =
      if i + nl > hl then false
      else if String.sub msg i nl = needle then true
      else go (i + 1)
    in
    go 0
  in
  List.iter
    (fun level ->
      match try_compile_source ~label ~source level with
      | Produced _ ->
          assert_failure
            (Printf.sprintf "%s %s: expected compile refusal [%s], produced UPLC"
               label (level_name level) code)
      | Refused msg ->
          assert_bool
            (Printf.sprintf "%s %s: expected refusal code [%s], got: %s"
               label (level_name level) code msg)
            (has_code msg))
    levels

let test_nonbool_halt _ctx =
  check_refused_with_code ~label:"nonbool-halt" ~source:nonbool_halt_source
    ~code:"CBL-66"

let test_nonbool_moves _ctx =
  check_refused_with_code ~label:"nonbool-moves" ~source:nonbool_moves_source
    ~code:"CBL-66"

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

(* Lane 34 round 5: [check_refused_with_code] (above) covers every case.
   c0-*/c1-* refuse with CBL-67; the nonbool pair refuses with CBL-66. *)
let test_c0_halt _ctx =
  check_refused_with_code ~label:"c0-halt" ~source:c0_halt_source ~code:"CBL-67"

let test_c0_moves _ctx =
  check_refused_with_code ~label:"c0-moves" ~source:c0_moves_source ~code:"CBL-67"

let test_c0_same_moves _ctx =
  check_refused_with_code ~label:"c0-same-moves" ~source:c0_same_moves_source
    ~code:"CBL-67"

let test_c1_halt _ctx =
  check_refused_with_code ~label:"c1-halt" ~source:c1_halt_source ~code:"CBL-67"

let test_c1_moves _ctx =
  check_refused_with_code ~label:"c1-moves" ~source:c1_moves_source ~code:"CBL-67"

let test_c1_same_moves _ctx =
  check_refused_with_code ~label:"c1-same-moves" ~source:c1_same_moves_source
    ~code:"CBL-67"

let test_nonbool_halt_levels _ctx =
  check_refused_with_code ~label:"nonbool-halt-levels" ~source:nonbool_halt_source
    ~code:"CBL-66"

let test_nonbool_moves_levels _ctx =
  check_refused_with_code ~label:"nonbool-moves-levels" ~source:nonbool_moves_source
    ~code:"CBL-66"

let suite =
  "totality rule (a) non-Bool condition (r2; lane-36 refusals r5)"
  >::: [
         "halt/halt integer condition refused with CBL-66 at O0..O3"
         >:: test_nonbool_halt;
         "move/move integer condition refused with CBL-66 at O0..O3"
         >:: test_nonbool_moves;
         "r3: c0-halt refused with CBL-67 at O0..O3" >:: test_c0_halt;
         "r3: c0-moves refused with CBL-67 at O0..O3" >:: test_c0_moves;
         "r3: c0-same-moves refused with CBL-67 at O0..O3" >:: test_c0_same_moves;
         "r3: c1-halt refused with CBL-67 at O0..O3" >:: test_c1_halt;
         "r3: c1-moves refused with CBL-67 at O0..O3" >:: test_c1_moves;
         "r3: c1-same-moves refused with CBL-67 at O0..O3" >:: test_c1_same_moves;
         "r3: nonbool-halt refused with CBL-66 at O0..O3" >:: test_nonbool_halt_levels;
         "r3: nonbool-moves refused with CBL-66 at O0..O3" >:: test_nonbool_moves_levels;
       ]

let () = run_test_tt_main suite
