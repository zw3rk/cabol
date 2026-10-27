(** Lane 37 round 7 D3 (controller decision 3): API conformance for
    [operand_runtime_kind] — the ONE kind answer on the
    STRING/UNSTRING/LENGTH OF paths.

    For every operand form below (the parity matrix generator's forms
    plus the reviewer's r4 forms: alias over PIC X, OCCURS PIC 9 /
    PIC X, 88 children, shadowing binders, tainted write chains,
    map-binder copies, qualified SET, LINKAGE leaves), the test calls
    [operand_runtime_kind] on the parsed program — with the same
    declaration inputs the lowering's pre-pass sees (desugared
    program, descriptor tables, the greatest-fixpoint kinds) — then
    compiles [GOBACK RETURNING <operand>] with the HEAD pipeline at
    O1 and evaluates with the fixed pluc. Agreement: [Int] must
    evaluate to an integer constant, [Bytes] to a bytestring,
    [Bool] to a boolean, [List] to a list; [Unknown] is always
    allowed (it is the price of the allow-list). A final case pins
    the counts per answer.

    Context fidelity: every operand is read at the top level of
    MAIN-LOGIC (the GOBACK), where the lowering context carries no
    flow-local overrides, binders, or parameters — exactly what the
    replica builds (empty overrides/binders/vars, matching
    [empty_context] at pre-pass time). LINKAGE leaves resolve from
    declarations alone. So a mismatch here means the API lies about
    runtime truth, not that the harness drifted. *)

open OUnit2

module Parse = Cabol_parser.Parse
module Validator = Cabol_validation.Validator
module Transform = Cabol_cps.Transform
module TExpr = Cabol_cps.Transform_expr
module TCtx = Cabol_cps.Transform_context
module Desugar = Cabol_cps.Desugar
module Redefines_utils = Cabol_cps.Redefines_utils

let require_pluc () =
  if Sys.command "command -v pluc >/dev/null 2>&1" <> 0 then
    failwith
      "reg_CBL37_api_conformance requires pluc on PATH; refusing to \
       pass without the real evaluator"

(* Lower through the real pipeline: parse, validate (must be clean),
   CPS transform, then backend compile to UPLC text at the requested
   level. Mirrors the parity harness exactly. *)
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

let eval_uplc uplc_text arg =
  let uplc_path = Filename.temp_file "reg_cbl37_api_" ".uplc" in
  let stdout_path = Filename.temp_file "reg_cbl37_api_" ".out" in
  let stderr_path = Filename.temp_file "reg_cbl37_api_" ".err" in
  Fun.protect
    ~finally:(fun () ->
      List.iter
        (fun p -> try Sys.remove p with Sys_error _ -> ())
        [ uplc_path; stdout_path; stderr_path ])
    (fun () ->
      let oc = open_out_bin uplc_path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr oc)
        (fun () -> output_string oc uplc_text);
      let status =
        Sys.command
          (Printf.sprintf "pluc --timeout 60 %s --arg '%s' > %s 2> %s"
             (Filename.quote uplc_path) arg (Filename.quote stdout_path)
             (Filename.quote stderr_path))
      in
      let read path =
        let ic = open_in_bin path in
        Fun.protect
          ~finally:(fun () -> close_in_noerr ic)
          (fun () ->
            let n = in_channel_length ic in
            let buf = Bytes.create n in
            really_input ic buf 0 n;
            Bytes.to_string buf)
      in
      (status, read stdout_path))

let count_sub needle haystack =
  let n = String.length needle in
  let h = String.length haystack in
  let rec go i acc =
    if i + n > h then acc
    else if String.sub haystack i n = needle then go (i + 1) (acc + 1)
    else go (i + 1) acc
  in
  go 0 0

let txinfo =
  "Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], \
   Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 \
   [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B #00], Map \
   [], List [], Constr 1 [], I 0]"

let unused_datum_arg =
  Printf.sprintf
    "(con data (Constr 0 [%s, Constr 0 [], Constr 1 [Constr 0 [B #00, I \
     0], Constr 0 [Constr 0 [Constr 0 [I 0]]]]]))"
    txinfo

(* DATUM with INPUT-N = 42 (the r7 linkage-cache datum): a LINKAGE
   PIC 9(3) leaf reads the integer 42. *)
let datum_input_n_42 =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map \
   [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 \
   []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], \
   Constr 0 [B #00], Map [], List [], Constr 1 [], I 0], Constr 0 [], \
   Constr 1 [Constr 0 [B #00, I 0], Constr 0 [Constr 0 [I 42]]]]))"

(* DATUM with M = {#"A,BXY" -> #"V"} (the r4 census map datum): the
   map-key copy loop binds K to the byte string "A,BXY". *)
let datum_map_key =
  Printf.sprintf
    "(con data (Constr 0 [%s, Constr 0 [], Constr 1 [Constr 0 [B #00, I \
     0], Constr 0 [Constr 0 [Map [(B #412c425859, B #56)]]]]]))"
    txinfo

let prog ~id ~ws ~linkage body =
  Printf.sprintf
    {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. %s.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
%s
%s
       PROCEDURE DIVISION.
       MAIN-LOGIC.
%s
       END CONTRACT %s.
|}
    id ws linkage body id

let no_linkage = ""

type answer = Int | Bytes | Bool | List | Unknown

let string_of_answer = function
  | Int -> "Int"
  | Bytes -> "Bytes"
  | Bool -> "Bool"
  | List -> "List"
  | Unknown -> "Unknown"

let answer_of_api = function
  | `Int -> Int
  | `Bytes -> Bytes
  | `Bool -> Bool
  | `List -> List
  | `Unknown -> Unknown

(* The classifier context for a top-level operand read: the
   desugared program's declarations, the REDEFINES map built exactly
   as the lowering builds it, and the greatest-fixpoint kinds over
   the program's paragraphs and entry points (mirroring the
   pre-pass). Overrides, binders, vars, and caches are empty both
   here and at a top-level GOBACK in the lowering, so the answers
   coincide. *)
let api_context program =
  let program = Desugar.desugar_program program in
  let data = program.Cabol_common.Ast.data.node in
  let ws_entries = data.working_storage in
  let linkage = data.linkage_records in
  let redefines =
    Redefines_utils.build_full_redefines_map ws_entries
    @ List.fold_left
        (fun acc (_, _, entries) ->
          Redefines_utils.build_full_redefines_map entries @ acc)
        [] linkage
  in
  let ctx =
    {
      TCtx.empty_context with
      TCtx.working_storage_entries = ws_entries;
      linkage_records = linkage;
      linkage_param_names =
        List.map (fun (name, _, _) -> name) linkage;
      redefines;
    }
  in
  let kinds =
    TExpr.collect_lane37_storage_kinds ctx
      program.Cabol_common.Ast.procedure.node.paragraphs
      (List.map
         (fun
           (e : Cabol_common.Ast.entry_point Cabol_common.Ast.node) ->
           e.node.entry_sentences)
         program.Cabol_common.Ast.procedure.node.entry_points)
  in
  { ctx with TCtx.lane37_kinds = kinds }

type api_case = {
  name : string;
  ws : string;
  linkage : string;
  setup : string;
  operand_src : string;
  operand : Cabol_common.Ast.operand;
  datum : string;
  expect : answer;
}

let n_int = ref 0
let n_bytes = ref 0
let n_bool = ref 0
let n_list = ref 0
let n_unknown = ref 0

(* One conformance cell: the API answer on the parsed program must
   both equal the pinned expectation and agree with the evaluated
   GOBACK value (Unknown agrees with anything, including faults). *)
let run_case (c : api_case) _ =
  require_pluc ();
  let source =
    prog ~id:"API37" ~ws:c.ws ~linkage:c.linkage
      (c.setup ^ "           GOBACK RETURNING " ^ c.operand_src ^ ".\n")
  in
  let label = "api-" ^ c.name in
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
  let answer = answer_of_api (TExpr.operand_runtime_kind (api_context program) c.operand) in
  assert_equal ~msg:(label ^ ": API answer") ~printer:string_of_answer
    c.expect answer;
  (match answer with
  | Int -> incr n_int
  | Bytes -> incr n_bytes
  | Bool -> incr n_bool
  | List -> incr n_list
  | Unknown -> incr n_unknown);
  let uplc =
    compile_source ~label ~source Cabol_common.Optimization_level.O1
  in
  let status, out = eval_uplc uplc c.datum in
  let has prefix = count_sub prefix out > 0 in
  let detail =
    Printf.sprintf "%s: answer %s evaluated to status %d: %s" label
      (string_of_answer answer) status
      (String.sub out 0 (min 200 (String.length out)))
  in
  (* Direct LINKAGE reads evaluate Data-wrapped (the lane's own
     PUnIData unwrap consumes exactly this), so a LINKAGE Int may
     render as (con data (I ...)) instead of (con integer ...). *)
  (match answer with
  | Unknown -> ()
  | Int ->
      assert_bool (detail ^ " (want an integer constant)")
        (status = 0
        && (has "(con integer"
           || (c.linkage <> no_linkage && has "(con data (I ")))
  | Bytes ->
      assert_bool (detail ^ " (want a bytestring constant)")
        (status = 0 && has "(con bytestring")
  | Bool ->
      assert_bool (detail ^ " (want a boolean constant)")
        (status = 0 && has "(con bool")
  | List ->
      assert_bool (detail ^ " (want a list constant)")
        (status = 0 && has "(con (list"))

(* Shared declaration snippets. *)
let ws_dummy = "       01 DUMMY PIC X(1) VALUE \"-\".\n"
let ws_n42 = "       01 N PIC 9(3) VALUE 42.\n"

let var s = Cabol_common.Ast.OpIdentifier s

(* Proven-integer sources: literals, arithmetic, counters, and
   MOVE/COMPUTE-bare/SET from Int operands. *)
let int_cases =
  [
    {
      name = "int-lit";
      ws = ws_dummy;
      linkage = no_linkage;
      setup = "";
      operand_src = "42";
      operand = Cabol_common.Ast.OpInteger 42;
      datum = unused_datum_arg;
      expect = Int;
    };
    {
      name = "int-value";
      ws = ws_n42;
      linkage = no_linkage;
      setup = "";
      operand_src = "N";
      operand = var "N";
      datum = unused_datum_arg;
      expect = Int;
    };
    {
      name = "int-noval";
      ws = "       01 N PIC 9(3).\n";
      linkage = no_linkage;
      setup = "";
      operand_src = "N";
      operand = var "N";
      datum = unused_datum_arg;
      expect = Int;
    };
    {
      name = "int-move";
      ws = "       01 N PIC 9(3).\n";
      linkage = no_linkage;
      setup = "           MOVE 7 TO N.\n";
      operand_src = "N";
      operand = var "N";
      datum = unused_datum_arg;
      expect = Int;
    };
    {
      name = "int-compute-op";
      ws = "       01 N PIC 9(3) VALUE 0.\n";
      linkage = no_linkage;
      setup = "           COMPUTE N = 1 + 2.\n";
      operand_src = "N";
      operand = var "N";
      datum = unused_datum_arg;
      expect = Int;
    };
    {
      name = "int-compute-bare";
      ws = "       01 N PIC 9(3) VALUE 10.\n       01 M PIC 9(3) VALUE 3.\n";
      linkage = no_linkage;
      setup = "           COMPUTE N = M.\n";
      operand_src = "N";
      operand = var "N";
      datum = unused_datum_arg;
      expect = Int;
    };
    {
      name = "int-add";
      ws = "       01 N PIC 9(3) VALUE 0.\n";
      linkage = no_linkage;
      setup = "           ADD 1 TO N.\n";
      operand_src = "N";
      operand = var "N";
      datum = unused_datum_arg;
      expect = Int;
    };
    {
      name = "int-varying";
      ws = "       01 J PIC 9.\n";
      linkage = no_linkage;
      setup = "           PERFORM VARYING J FROM 1 BY 1 UNTIL J > 2\n               CONTINUE\n           END-PERFORM.\n";
      operand_src = "J";
      operand = var "J";
      datum = unused_datum_arg;
      expect = Int;
    };
    (* INSPECT TALLYING over a scalar cannot run (the counter
       walker needs a list), so the counter rule is pinned through
       UNSTRING TALLYING, which counts receivers acted upon. *)
    {
      name = "int-tally";
      ws =
        "       01 X PIC X(9).\n       01 Y PIC X(9).\n       01 T PIC 9(2) VALUE 0.\n";
      linkage = no_linkage;
      setup =
        "           UNSTRING \"A,B,C\" DELIMITED BY \",\" INTO X Y TALLYING IN T\n           END-UNSTRING.\n";
      operand_src = "T";
      operand = var "T";
      datum = unused_datum_arg;
      expect = Int;
    };
    {
      name = "int-pointer";
      ws =
        "       01 P PIC 9(2) VALUE 3.\n       01 X PIC X(9) VALUE \"---------\".\n";
      linkage = no_linkage;
      setup =
        "           STRING \"AB\" DELIMITED BY SIZE INTO X WITH POINTER P\n           END-STRING.\n";
      operand_src = "P";
      operand = var "P";
      datum = unused_datum_arg;
      expect = Int;
    };
    {
      name = "int-88child";
      ws = "       01 N PIC 9(3) VALUE 42.\n          88 M VALUE 42.\n";
      linkage = no_linkage;
      setup = "";
      operand_src = "N";
      operand = var "N";
      datum = unused_datum_arg;
      expect = Int;
    };
    {
      name = "int-88set";
      ws = "       01 N PIC 9 VALUE 1.\n          88 M VALUE 1.\n";
      linkage = no_linkage;
      setup = "           SET M TO TRUE.\n";
      operand_src = "N";
      operand = var "N";
      datum = unused_datum_arg;
      expect = Int;
    };
    {
      name = "int-corresponding";
      ws =
        "       01 SRCG.\n          05 N PIC 9(3) VALUE 42.\n       01 DSTG.\n          05 N PIC 9(3) VALUE 0.\n";
      linkage = no_linkage;
      setup = "           MOVE CORRESPONDING SRCG TO DSTG.\n";
      operand_src = "N OF DSTG";
      operand = Cabol_common.Ast.OpQualified ("N", "DSTG");
      datum = unused_datum_arg;
      expect = Int;
    };
    {
      name = "int-qualified-set";
      ws =
        "       01 G1.\n          05 SRC PIC 9(3) VALUE 42.\n       01 N PIC 9(3).\n";
      linkage = no_linkage;
      setup = "           SET N TO SRC OF G1.\n";
      operand_src = "N";
      operand = var "N";
      datum = unused_datum_arg;
      expect = Int;
    };
    {
      name = "int-linkage";
      ws = "       01 UNUSED PIC 9(3).\n";
      linkage =
        "       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 TX.\n          10 FILLER PIC X(1).\n       05 RDM.\n          10 FILLER PIC X(1).\n       05 SCRIPT-INFO.\n          10 DATUM.\n             15 INPUT-N PIC 9(3).\n";
      setup =
        "           CALL \"sum-output-value-at-script\" USING INPUT-N \"\" \
         \"\" RETURNING UNUSED.\n           IF UNUSED < 0 REJECT END-IF.\n";
      operand_src = "INPUT-N";
      operand = var "INPUT-N";
      datum = datum_input_n_42;
      expect = Int;
    };
    (* The SEARCH index is an integer counter (the unrolled
       lowering binds VInt literals), so copies of it prove Int —
       unlike MAP key/value copies. Pins the r4 census-search shape
       (digits "001", never the exit-6 the map-key shape gave). *)
    {
      name = "int-search-index";
      ws =
        "       01 T PIC 9(3) OCCURS 1 TIMES VALUE 42.\n       01 K PIC 9(3).\n       01 N PIC 9(3).\n";
      linkage = no_linkage;
      setup =
        "           SEARCH T VARYING K\n               AT END CONTINUE\n               WHEN K = 1\n                   MOVE K TO N\n           END-SEARCH.\n";
      operand_src = "N";
      operand = var "N";
      datum = unused_datum_arg;
      expect = Int;
    };
    {
      name = "int-override-shadow";
      ws = ws_n42;
      linkage = no_linkage;
      setup = "           PERFORM VARYING N FROM 1 BY 1 UNTIL N > 2\n               CONTINUE\n           END-PERFORM.\n";
      operand_src = "N";
      operand = var "N";
      datum = unused_datum_arg;
      expect = Int;
    };
  ]

(* Proven-bytes sources: text literals, STRING INTO targets, and
   PIC X aliases over byte storage. *)
let bytes_cases =
  [
    {
      name = "bytes-lit";
      ws = ws_dummy;
      linkage = no_linkage;
      setup = "";
      operand_src = "\"A\"";
      operand = Cabol_common.Ast.OpLiteral "A";
      datum = unused_datum_arg;
      expect = Bytes;
    };
    {
      name = "bytes-value";
      ws = "       01 X PIC X(5) VALUE \"A,BXY\".\n";
      linkage = no_linkage;
      setup = "";
      operand_src = "X";
      operand = var "X";
      datum = unused_datum_arg;
      expect = Bytes;
    };
    {
      name = "bytes-string-into";
      ws = "       01 X PIC X(9) VALUE \"---------\".\n";
      linkage = no_linkage;
      setup = "           STRING \"ab\" DELIMITED BY SIZE INTO X END-STRING.\n";
      operand_src = "X";
      operand = var "X";
      datum = unused_datum_arg;
      expect = Bytes;
    };
    {
      name = "bytes-move";
      ws = "       01 X PIC X(5).\n";
      linkage = no_linkage;
      setup = "           MOVE \"B\" TO X.\n";
      operand_src = "X";
      operand = var "X";
      datum = unused_datum_arg;
      expect = Bytes;
    };
    {
      name = "bytes-alias";
      ws =
        "       01 RAW PIC X(5) VALUE \"A,BXY\".\n       01 SRC REDEFINES RAW PIC X(5).\n";
      linkage = no_linkage;
      setup = "";
      operand_src = "SRC";
      operand = var "SRC";
      datum = unused_datum_arg;
      expect = Bytes;
    };
    {
      name = "bytes-qualified";
      ws = "       01 GRP.\n          05 X PIC X(3) VALUE \"A,B\".\n";
      linkage = no_linkage;
      setup = "";
      operand_src = "X OF GRP";
      operand = Cabol_common.Ast.OpQualified ("X", "GRP");
      datum = unused_datum_arg;
      expect = Bytes;
    };
    {
      name = "bytes-qualified-src";
      ws =
        "       01 G1.\n          05 SRC PIC 9(3) VALUE 42.\n       01 G2.\n          05 SRC PIC X(5) VALUE \"A,BXY\".\n";
      linkage = no_linkage;
      setup = "";
      operand_src = "SRC OF G2";
      operand = Cabol_common.Ast.OpQualified ("SRC", "G2");
      datum = unused_datum_arg;
      expect = Bytes;
    };
    {
      name = "bytes-88child";
      ws = "       01 X PIC X(3) VALUE \"ABC\".\n          88 C VALUE \"ABC\".\n";
      linkage = no_linkage;
      setup = "";
      operand_src = "X";
      operand = var "X";
      datum = unused_datum_arg;
      expect = Bytes;
    };
  ]

(* Proven-bool sources: boolean literals and allow-listed builtins. *)
let bool_cases =
  [
    {
      name = "bool-lit";
      ws = ws_dummy;
      linkage = no_linkage;
      setup = "";
      operand_src = "TRUE";
      operand = Cabol_common.Ast.OpBool true;
      datum = unused_datum_arg;
      expect = Bool;
    };
    {
      name = "bool-function";
      ws = ws_dummy;
      linkage = no_linkage;
      setup = "";
      operand_src = "FUNCTION EQ-BYTESTRING(\"A\", \"A\")";
      operand =
        Cabol_common.Ast.OpFunctionCall
          ("EQ-BYTESTRING", [ Cabol_common.Ast.OpLiteral "A"; Cabol_common.Ast.OpLiteral "A" ]);
      datum = unused_datum_arg;
      expect = Bool;
    };
  ]

(* Tables answer List, never Int/Bytes. *)
let list_cases =
  [
    {
      name = "list-table9";
      ws = "       01 N PIC 9(3) OCCURS 2 TIMES VALUE 42.\n";
      linkage = no_linkage;
      setup = "";
      operand_src = "N";
      operand = var "N";
      datum = unused_datum_arg;
      expect = List;
    };
    {
      name = "list-tablex";
      ws = "       01 N PIC X(3) OCCURS 2 TIMES.\n";
      linkage = no_linkage;
      setup = "";
      operand_src = "N";
      operand = var "N";
      datum = unused_datum_arg;
      expect = List;
    };
  ]

(* The price of the allow-list: every other shape is Unknown, which
   the agreement check always accepts (even when evaluation faults).
   Each still pins the Unknown answer, so precision regressions —
   a case flipping to Int/Bytes — fail loudly. *)
let unknown_cases =
  [
    {
      name = "unknown-alias-x";
      ws =
        "       01 RAW PIC X(5) VALUE \"A,BXY\".\n       01 SRC REDEFINES RAW PIC 9(5).\n";
      linkage = no_linkage;
      setup = "";
      operand_src = "SRC";
      operand = var "SRC";
      datum = unused_datum_arg;
      expect = Unknown;
    };
    {
      name = "unknown-tainted-move";
      ws =
        "       01 RAW PIC X(5) VALUE \"A,BXY\".\n       01 SRC REDEFINES RAW PIC 9(5).\n       01 N PIC 9(3) VALUE 42.\n";
      linkage = no_linkage;
      setup = "           MOVE SRC TO N.\n";
      operand_src = "N";
      operand = var "N";
      datum = unused_datum_arg;
      expect = Unknown;
    };
    (* Bare COMPUTE from a non-integer never compiles (TYPE001),
       so the taint-through-COMPUTE shape is pinned through UNSTRING
       INTO an alphanumeric: the target records W_never (Unknown)
       while holding bytes at run time. *)
    {
      name = "unknown-unstring-x";
      ws =
        "       01 S PIC X(3) VALUE \"a,b\".\n       01 X PIC X(3) VALUE \"---\".\n";
      linkage = no_linkage;
      setup = "           UNSTRING S DELIMITED BY \",\" INTO X END-UNSTRING.\n";
      operand_src = "X";
      operand = var "X";
      datum = unused_datum_arg;
      expect = Unknown;
    };
    {
      name = "unknown-perform-thru";
      ws =
        "       01 RAW PIC X(5) VALUE \"A,BXY\".\n       01 SRC REDEFINES RAW PIC 9(5).\n       01 N PIC 9(3) VALUE 7.\n";
      linkage = no_linkage;
      setup =
        "           PERFORM P1 THRU P2.\n           GOBACK RETURNING N.\n       P1.\n           MOVE SRC TO N.\n       P2.\n           CONTINUE.\n";
      operand_src = "N";
      operand = var "N";
      datum = unused_datum_arg;
      expect = Unknown;
    };
    {
      name = "unknown-mapkey";
      ws =
        "       01 K PIC 9(3).\n       01 V PIC 9(3).\n       01 N PIC 9(3) VALUE 42.\n";
      linkage =
        "       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 TX.\n          10 FILLER PIC X(1).\n       05 RDM.\n          10 FILLER PIC X(1).\n       05 SCRIPT-INFO.\n          10 DATUM.\n             15 M MAP-OF BYTESTRING TO BYTESTRING.\n";
      setup =
        "           PERFORM VARYING K, V IN M\n               MOVE K TO N\n           END-PERFORM.\n";
      operand_src = "N";
      operand = var "N";
      datum = datum_map_key;
      expect = Unknown;
    };
    {
      name = "unknown-call";
      ws =
        "       01 RAW PIC X(2) VALUE \"AB\".\n       01 N PIC 9(3).\n";
      linkage = no_linkage;
      setup = "           CALL \"sha256\" USING RAW RETURNING N.\n";
      operand_src = "N";
      operand = var "N";
      datum = unused_datum_arg;
      expect = Unknown;
    };
    {
      name = "unknown-function";
      ws =
        "       01 RAW PIC X(2) VALUE \"AB\".\n       01 N PIC 9(3).\n";
      linkage = no_linkage;
      setup = "           MOVE FUNCTION SHA-256(RAW) TO N.\n";
      operand_src = "N";
      operand = var "N";
      datum = unused_datum_arg;
      expect = Unknown;
    };
    (* The REPLACING target proves nothing (decision-1 Unknown);
       UNSTRING INTO a numeric is refused outright, so it cannot
       taint through this lane. *)
    {
      name = "unknown-replacing";
      ws = "       01 S PIC X(9) VALUE \"a,b,c    \".\n";
      linkage = no_linkage;
      setup = "           INSPECT S REPLACING ALL \"a\" BY \"b\".\n";
      operand_src = "S";
      operand = var "S";
      datum = unused_datum_arg;
      expect = Unknown;
    };
    {
      name = "unknown-element";
      ws = "       01 N PIC 9(3) OCCURS 2 TIMES VALUE 42.\n";
      linkage = no_linkage;
      setup = "";
      operand_src = "N(1)";
      operand =
        Cabol_common.Ast.OpArrayAccess ("N", [ Cabol_common.Ast.OpInteger 1 ]);
      datum = unused_datum_arg;
      expect = Unknown;
    };
    {
      name = "unknown-corresponding-bytes";
      ws =
        "       01 SRCG.\n          05 N PIC X(3) VALUE \"A,B\".\n       01 DSTG.\n          05 N PIC 9(3) VALUE 0.\n";
      linkage = no_linkage;
      setup = "           MOVE CORRESPONDING SRCG TO DSTG.\n";
      operand_src = "N OF DSTG";
      operand = Cabol_common.Ast.OpQualified ("N", "DSTG");
      datum = unused_datum_arg;
      expect = Unknown;
    };
    {
      name = "unknown-qualified-set-bytes";
      ws =
        "       01 G1.\n          05 SRC PIC 9(3) VALUE 42.\n       01 G2.\n          05 SRC PIC X(5) VALUE \"A,BXY\".\n       01 N PIC 9(3).\n";
      linkage = no_linkage;
      setup = "           SET N TO SRC OF G2.\n";
      operand_src = "N";
      operand = var "N";
      datum = unused_datum_arg;
      expect = Unknown;
    };
  ]

let all_cases = int_cases @ bytes_cases @ bool_cases @ list_cases @ unknown_cases

(* The price of the allow-list, pinned: counts per answer. Any
   precision change (a case flipping answers) fails here. *)
let test_counts _ =
  assert_equal ~msg:"Int count" ~printer:string_of_int 17 !n_int;
  assert_equal ~msg:"Bytes count" ~printer:string_of_int 8 !n_bytes;
  assert_equal ~msg:"Bool count" ~printer:string_of_int 2 !n_bool;
  assert_equal ~msg:"List count" ~printer:string_of_int 2 !n_list;
  assert_equal ~msg:"Unknown count" ~printer:string_of_int 11 !n_unknown

let suite =
  "api_conformance"
  >::: (List.map
          (fun c -> c.name >:: run_case c)
          all_cases
       @ [ "counts" >:: test_counts ])

let () = run_test_tt_main suite
