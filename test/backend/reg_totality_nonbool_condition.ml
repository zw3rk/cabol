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
    Skipped when pluc is not on PATH. *)

open OUnit2

module Parse = Cabol_parser.Parse
module Validator = Cabol_validation.Validator
module Transform = Cabol_cps.Transform
module O = Cabol_common.Optimization_level

let pluc_on_path () = Sys.command "command -v pluc >/dev/null 2>&1" = 0

(* Lower through the real pipeline: parse, validate, CPS transform,
   then backend compile to UPLC text at the requested level. *)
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
  let outcome = Cabol_backend.Compile.compile_from_cps config input in
  match outcome.artifacts with
  | Some arts -> arts.Cabol_backend.Backend_artifacts.uplc_text
  | None ->
      assert_failure
        (Printf.sprintf "%s: compile failed: %s" label
           (String.concat "; "
              (List.map Cabol_backend.Diagnostic.to_string
                 outcome.diagnostics)))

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
       ]

let () = run_test_tt_main suite
