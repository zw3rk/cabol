(** OX-D03: the seven core type mismatches that produce invalid builtin
    applications must fail closed at every public UPLC-producing boundary.

    The old checker reported these as warnings, so compile/CPS/run/blueprint,
    batch, and the LSP compile helper all emitted or returned artifacts. *)

open OUnit2

module Ast = Cabol_common.Ast
module Type_checker = Cabol_validation.Type_checker

type unsafe_case = {
  name : string;
  statement : string;
  positive : string;
  code : string;
  message : string;
}

let unsafe_cases =
  [
    {
      name = "alpha-arithmetic";
      statement = "ADD WS-ALPHA TO WS-NUM.";
      positive = "ADD WS-NUM TO WS-NUM.";
      code = "TYPE001";
      message = "ADD: operand is alphanumeric, expected numeric";
    };
    {
      name = "group-arithmetic";
      statement = "ADD WS-GROUP TO WS-NUM.";
      positive = "ADD WS-CHILD TO WS-NUM.";
      code = "TYPE002";
      message = "ADD: operand is a group item, expected numeric";
    };
    {
      name = "raw-data-arithmetic";
      statement = "ADD WS-RAW TO WS-NUM.";
      positive = "ADD WS-NUM TO WS-NUM.";
      code = "TYPE003";
      message = "ADD: operand is raw Plutus Data, expected numeric";
    };
    {
      name = "alpha-to-numeric-move";
      statement = "MOVE WS-ALPHA TO WS-NUM.";
      positive = "MOVE WS-ALPHA TO WS-ALPHA.";
      code = "TYPE003";
      message = "MOVE: alphanumeric source to numeric destination";
    };
    {
      name = "numeric-to-alpha-move";
      statement = "MOVE WS-NUM TO WS-ALPHA.";
      positive = "MOVE WS-NUM TO WS-NUM.";
      code = "TYPE004";
      message = "MOVE: numeric source to alphanumeric destination";
    };
    {
      name = "compute-into-alpha";
      statement = "COMPUTE WS-ALPHA = WS-NUM + 1.";
      positive = "COMPUTE WS-NUM = WS-NUM + 1.";
      code = "TYPE005";
      message =
        "COMPUTE: destination WS-ALPHA is alphanumeric, expected numeric";
    };
    {
      name = "set-alpha-index";
      statement = "SET WS-ALPHA TO 1.";
      positive = "SET WS-NUM TO 1.";
      code = "TYPE006";
      message = "SET: index target 'WS-ALPHA' is alphanumeric, expected numeric";
    };
  ]

let source ~contract statement =
  Printf.sprintf
    {|IDENTIFICATION DIVISION.
CONTRACT-ID. %s.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-NUM PIC 9 VALUE 1.
01 WS-ALPHA PIC X(2) VALUE "AB".
01 WS-RAW USAGE DATA.
01 WS-GROUP.
   05 WS-CHILD PIC 9 VALUE 2.

LINKAGE SECTION.
01 SCRIPT-CONTEXT.
   05 FILLER PIC X(1).
   05 FILLER PIC X(1).
   05 SCRIPT-INFO.
      10 TEST-DATUM.
         15 FILLER PIC X(1).

PROCEDURE DIVISION.
MAIN.
    %s
    ACCEPT.

END CONTRACT %s.
|}
    contract statement contract

let parse ~filename text =
  match Cabol_parser.Parse.parse_string ~filename text with
  | Ok program -> program
  | Error error ->
      assert_failure
        (Printf.sprintf "unexpected parse failure: %s"
           (Cabol_parser.Parse.format_error error))

let statement_line text statement =
  let rec loop line = function
    | [] -> assert_failure ("statement missing from fixture: " ^ statement)
    | current :: rest ->
        if String.trim current = statement then line else loop (line + 1) rest
  in
  loop 1 (String.split_on_char '\n' text)

let assert_exact_issue case =
  let filename = case.name ^ ".cabol" in
  let text = source ~contract:(String.uppercase_ascii case.name) case.statement in
  let program = parse ~filename text in
  match Type_checker.check_program program with
  | [ issue ] ->
      assert_equal ~printer:(fun value -> value) case.code issue.w_code;
      assert_equal ~printer:(fun value -> value) case.message issue.w_message;
      assert_equal ~printer:string_of_int
        (statement_line text case.statement) issue.w_loc.line_start;
      assert_equal ~printer:string_of_int 4 issue.w_loc.col_start;
      assert_equal ~printer:(fun value -> value) filename issue.w_loc.filename
  | issues ->
      assert_failure
        (Printf.sprintf "%s: expected one issue, got %d" case.name
           (List.length issues))

let assert_transform_refuses case =
  let filename = case.name ^ ".cabol" in
  let text = source ~contract:(String.uppercase_ascii case.name) case.statement in
  let program = parse ~filename text in
  match Cir_fixture.lower program with
  | _ -> assert_failure (case.name ^ ": CPS transform accepted unsafe source")
  | exception Cabol_cps.Transform_error.Error error ->
      let rendered = Cabol_cps.Transform_error.to_string error in
      (* D4 (user decision 2026-10-27): printed columns are 1-based;
         the loc assertion above stays 0-based. *)
      let expected =
        Printf.sprintf "%s:%d:5: error: [%s] %s" filename
          (statement_line text case.statement) case.code case.message
      in
      assert_equal ~printer:(fun value -> value) expected rendered

let assert_positive case =
  let filename = case.name ^ "-positive.cabol" in
  let text =
    source ~contract:(String.uppercase_ascii case.name ^ "-POS") case.positive
  in
  let program = parse ~filename text in
  assert_equal ~printer:string_of_int 0
    (List.length (Type_checker.check_program program));
  ignore (Cir_fixture.lower program)

let contains text fragment =
  try
    ignore (Str.search_forward (Str.regexp_string fragment) text 0);
    true
  with Not_found -> false

let cabol_exe =
  match Sys.getenv_opt "CABOL_OX_D03_CLI" with
  | Some path -> path
  | None -> (
      match Sys.getenv_opt "CABOL_REVIEW_CLI" with
      | Some path -> path
      | None ->
          Filename.concat (Sys.getcwd ()) "_build/default/src/cabol.exe")

let read_all channel =
  let buffer = Buffer.create 512 in
  (try
     while true do
       Buffer.add_string buffer (input_line channel);
       Buffer.add_char buffer '\n'
     done
   with End_of_file -> ());
  Buffer.contents buffer

let run_cli arguments =
  let command = Filename.quote_command cabol_exe arguments ^ " 2>&1" in
  let stdout, stdin, stderr =
    Unix.open_process_full command (Unix.environment ())
  in
  let output = read_all stdout in
  let status = Unix.close_process_full (stdout, stdin, stderr) in
  let code = match status with Unix.WEXITED code -> code | _ -> 255 in
  (code, output)

let rec remove_tree path =
  if Sys.file_exists path then begin
    if Sys.is_directory path then begin
      Array.iter (fun name -> remove_tree (Filename.concat path name))
        (Sys.readdir path);
      Unix.rmdir path
    end else Sys.remove path
  end

let with_temp_tree label body =
  let root = Filename.concat (Sys.getcwd ()) ("ox-d03-" ^ label ^ ".d") in
  remove_tree root;
  Unix.mkdir root 0o755;
  Fun.protect ~finally:(fun () -> remove_tree root) (fun () -> body root)

let write_file path contents =
  let channel = open_out path in
  Fun.protect ~finally:(fun () -> close_out_noerr channel) (fun () ->
      output_string channel contents)

let assert_no_files root =
  let rec files path =
    if Sys.is_directory path then
      Array.to_list (Sys.readdir path)
      |> List.concat_map (fun name -> files (Filename.concat path name))
    else [ path ]
  in
  let produced =
    if Sys.file_exists root then files root else []
  in
  assert_equal ~printer:(String.concat ", ") [] produced

let assert_failed_with_type_error ~label ~expected_location ~expected_code
    ~expected_message (code, output) =
  assert_equal ~printer:string_of_int ~msg:(label ^ " exit") 1 code;
  assert_bool (label ^ " missing exact location: " ^ output)
    (contains output expected_location);
  assert_bool (label ^ " missing stable code: " ^ output)
    (contains output ("error: [" ^ expected_code ^ "]"));
  assert_bool (label ^ " missing stable message: " ^ output)
    (contains output expected_message)

let public_cli_boundaries _ =
  with_temp_tree "public-boundaries" (fun root ->
      List.iter
        (fun case ->
          let input = Filename.concat root (case.name ^ ".cabol") in
          let compile_out = Filename.concat root (case.name ^ ".uplc") in
          let source_text =
            source ~contract:(String.uppercase_ascii case.name) case.statement
          in
          write_file input source_text;
          (* D4: the CLI prints 1-based columns. *)
          assert_failed_with_type_error ~label:("compile/" ^ case.name)
            ~expected_location:
              (Printf.sprintf "%s:%d:5" input
                 (statement_line source_text case.statement))
            ~expected_code:case.code ~expected_message:case.message
            (run_cli [ "compile"; input; "-o"; compile_out ]);
          assert_bool (case.name ^ ": compile must not publish UPLC")
            (not (Sys.file_exists compile_out)))
        unsafe_cases;
      let case = List.hd unsafe_cases in
      let input = Filename.concat root "other-public-boundaries.cabol" in
      let blueprint_out = Filename.concat root "contract.json" in
      let batch_out = Filename.concat root "batch" in
      let source_text = source ~contract:"OX-D03-BOUNDARY" case.statement in
      write_file input source_text;
      (* D4: CLI/CPS/run/blueprint/batch all print 1-based columns. *)
      let expected_location =
        Printf.sprintf "%s:%d:5" input
          (statement_line source_text case.statement)
      in
      let expected code =
        assert_failed_with_type_error ~expected_location
          ~expected_code:case.code
          ~expected_message:case.message code
      in
      expected ~label:"cps" (run_cli [ "cps"; input ]);
      expected ~label:"run" (run_cli [ "run"; input ]);
      expected ~label:"blueprint"
        (run_cli [ "blueprint"; input; "-o"; blueprint_out ]);
      expected ~label:"batch"
        (run_cli [ "batch"; input; "--output-dir"; batch_out ]);
      assert_bool "blueprint must not publish JSON"
        (not (Sys.file_exists blueprint_out));
      assert_no_files batch_out)

let lsp_boundaries _ =
  List.iter
    (fun case ->
      let filename = "lsp-" ^ case.name ^ ".cabol" in
      let text =
        source ~contract:("LSP-" ^ String.uppercase_ascii case.name)
          case.statement
      in
      let line = statement_line text case.statement in
      let _, diagnostics =
        Cabol_lsp.Diagnostics.analyze_document ~filename text
      in
      (match diagnostics with
      | [ diagnostic ] ->
          assert_equal ~printer:(fun value -> value) case.message
            diagnostic.message;
          assert_equal (Some Lsp.Types.DiagnosticSeverity.Error)
            diagnostic.severity;
          assert_equal (Some (`String case.code)) diagnostic.code;
          assert_equal ~printer:string_of_int (line - 1)
            diagnostic.range.start.line;
          assert_equal ~printer:string_of_int 4
            diagnostic.range.start.character
      | _ ->
          assert_failure
            (Printf.sprintf "%s: expected one LSP type error, got %d" case.name
               (List.length diagnostics)));
      match Cabol_lsp.Compile_helper.compile_to_uplc ~filename text with
      | Error (Cabol_lsp.Compile_helper.Cps_error message) ->
          (* D4: Transform_error.to_string prints 1-based columns; the
             LSP range assert above stays 0-based. *)
          assert_bool ("LSP compile missing exact location: " ^ message)
            (contains message (Printf.sprintf "%s:%d:5" filename line));
          assert_bool ("LSP compile missing stable code: " ^ message)
            (contains message ("error: [" ^ case.code ^ "]"));
          assert_bool ("LSP compile missing stable message: " ^ message)
            (contains message case.message)
      | Error _ -> assert_failure "LSP compile returned the wrong error stage"
      | Ok _ ->
          assert_failure "LSP compile returned artifacts for unsafe source")
    unsafe_cases

let compatibility_source =
  {|IDENTIFICATION DIVISION.
CONTRACT-ID. COMPATIBILITY-WARNINGS.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS_COUNTER PIC 9 VALUE 0.
01 DISPLAY-VALUE PIC ZZZ VALUE 0.

LINKAGE SECTION.
01 SCRIPT-CONTEXT.
   05 FILLER PIC X(1).
   05 FILLER PIC X(1).
   05 SCRIPT-INFO.
      10 TEST-DATUM.
         15 FILLER PIC X(1).

PROCEDURE DIVISION.
EMPTY-PARAGRAPH.
MAIN.
    ADD 1 TO WS_COUNTER.
    ACCEPT.

END CONTRACT COMPATIBILITY-WARNINGS.
|}

(* [validate_program] deliberately returns [Valid] when it sees only
   compatibility diagnostics. Add one unrelated hard error here so its public
   result also carries the warning records and we can pin their severities. *)
let classified_compatibility_diagnostics_source =
  {|IDENTIFICATION DIVISION.
CONTRACT-ID. COMPAT_WARNINGS.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS_COUNTER PIC 9 VALUE 0.
* DEF-C-12: the DATA004 sanity class is aligned with the lexer's
* pic_string, so edit pictures like ZZZ are lexer-legal and no longer
* warn. Q(3) -- via the IDENTIFIER ( n ) picture form -- is genuinely
* outside the picture character class and keeps this compatibility
* fixture carrying its deliberate DATA004 warning.
01 DISPLAY-VALUE PIC Q(3) VALUE 0.

LINKAGE SECTION.
01 ARG-A.
01 ARG-B.
01 ARG-C.
01 ARG-D.

PROCEDURE DIVISION.
ENTRY-POINT EMPTY-ENTRY.
ENTRY-POINT RUN.
    EXIT-CIRCUIT.

END CONTRACT DIFFERENT-NAME.
|}

let compatibility_warnings_stay_nonblocking _ =
  let program = parse ~filename:"compatibility.cabol" compatibility_source in
  assert_equal Cabol_validation.Validator.Valid
    (Cabol_validation.Validator.validate_program program);
  assert_equal ~printer:string_of_int 0
    (List.length (Type_checker.check_program program));
  ignore (Cir_fixture.lower program);
  let classified =
    parse ~filename:"classified-compatibility.cabol"
      classified_compatibility_diagnostics_source
  in
  match Cabol_validation.Validator.validate_program classified with
  | Cabol_validation.Validator.Valid ->
      assert_failure "the deliberate END CONTRACT mismatch must be an error"
  | Cabol_validation.Validator.Invalid diagnostics ->
      let assert_warning code =
        match
          List.find_opt
            (fun (diagnostic : Cabol_validation.Validator.validation_error) ->
              diagnostic.code = code)
            diagnostics
        with
        | None -> assert_failure ("missing compatibility diagnostic " ^ code)
        | Some diagnostic ->
            assert_equal Cabol_validation.Validator.Warning diagnostic.severity
      in
      List.iter assert_warning [ "NAMING001"; "DATA004"; "PROC003"; "LINK002" ]

(* FIX1 (GAPS 2026-10-03 pincer): MAP-OF destinations classify by
   declared value type. Checker-level only — CPS/UPLC lowering of maps
   is out of scope for this fix (CLI evidence lives in the dossier). *)
let map_source ~contract statement =
  Printf.sprintf
    {|IDENTIFICATION DIVISION.
CONTRACT-ID. %s.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-NUM PIC 9 VALUE 1.
01 WS-ALPHA PIC X(2) VALUE "AB".
01 WS-RAW USAGE DATA.
01 KEY1 PIC 9 VALUE 1.
01 INT-MAP MAP-OF BYTESTRING TO INTEGER.
01 DATA-MAP MAP-OF BYTESTRING TO DATA.
01 BYTE-MAP MAP-OF BYTESTRING TO BYTESTRING.

PROCEDURE DIVISION.
MAIN.
    %s
    ACCEPT.

END CONTRACT %s.
|}
    contract statement contract

let map_clean_cases =
  [
    ("map-integer-move-literal", "MOVE 1 TO INT-MAP(KEY1).");
    ("map-integer-move-variable", "MOVE WS-NUM TO INT-MAP(KEY1).");
    ("map-integer-add", "ADD 1 TO INT-MAP(KEY1).");
    ("map-data-move-rawdata", "MOVE WS-RAW TO DATA-MAP(KEY1).");
    ("map-bytestring-move-alpha", "MOVE WS-ALPHA TO BYTE-MAP(KEY1).");
  ]

let map_exact_cases =
  [
    (* DATA-map ADD is not TYPE001 (the pincer misclassification);
       arithmetic on raw Data still refuses, precisely, as TYPE003 —
       the backend agrees (MIDNIGHT-MAP-002 requires INTEGER maps
       for arithmetic updates). *)
    ( "map-data-add",
      "ADD 1 TO DATA-MAP(KEY1).",
      "TYPE003",
      "ADD: operand is raw Plutus Data, expected numeric" );
    (* The fix classifies, not silences: alpha into an INTEGER map
       is still a mismatch, now with the correct polarity. *)
    ( "map-integer-alpha-move",
      "MOVE WS-ALPHA TO INT-MAP(KEY1).",
      "TYPE003",
      "MOVE: alphanumeric source to numeric destination" );
  ]

let assert_map_clean (name, statement) =
  let filename = name ^ ".cabol" in
  let text = map_source ~contract:(String.uppercase_ascii name) statement in
  let program = parse ~filename text in
  assert_equal ~printer:string_of_int
    ~msg:(name ^ ": expected zero checker issues")
    0
    (List.length (Type_checker.check_program program))

let assert_map_exact (name, statement, code, message) =
  let filename = name ^ ".cabol" in
  let text = map_source ~contract:(String.uppercase_ascii name) statement in
  let program = parse ~filename text in
  match Type_checker.check_program program with
  | [ issue ] ->
      assert_equal ~printer:(fun value -> value) code issue.w_code;
      assert_equal ~printer:(fun value -> value) message issue.w_message;
      assert_equal ~printer:string_of_int
        (statement_line text statement)
        issue.w_loc.line_start
  | issues ->
      assert_failure
        (Printf.sprintf "%s: expected one issue, got %d" name
           (List.length issues))

(* FIX2 Track A: compact emission must refuse loudly when a
   working-storage OCCURS table survives lowering as a scalar use
   (DEMO v4b: SLOT(n) pre-assignments vanished, `slot[idx]` indexed a
   scalar), while fully scalarized tables (static content folded out
   of every statement) keep compiling byte-identically. CLI-level:
   this module has no midnight library dependency and dune is frozen,
   so both cases go through cabol.exe managed-mode compiles. *)
let midnight_occurs_refusal_source =
  {|IDENTIFICATION DIVISION.
CONTRACT-ID. R7-LEDGER-MAP-LOOP-V4B.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.
DATA DIVISION.
WORKING-STORAGE SECTION.
01 IDX PIC 9 VALUE 0.
01 TOTAL PIC 9 VALUE 0.
01 KEY-TABLE.
   05 SLOT PIC X(32) OCCURS 4 TIMES.
LEDGER-STORAGE SECTION.
01 COUNTER PIC 9.
01 DATA-MAP MAP-OF BYTESTRING TO DATA.
LINKAGE SECTION.
01 RUN-INPUTS.
   05 PAYLOAD USAGE DATA.
PROCEDURE DIVISION.
ENTRY-POINT RUN USING PAYLOAD.
    MOVE "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa" TO SLOT(1).
    MOVE "bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb" TO SLOT(2).
    MOVE "cccccccccccccccccccccccccccccccc" TO SLOT(3).
    MOVE "dddddddddddddddddddddddddddddddd" TO SLOT(4).
    PERFORM VARYING IDX FROM 1 BY 1 UNTIL IDX > 4
        ADD IDX TO TOTAL
        MOVE PAYLOAD TO DATA-MAP(SLOT(IDX)) WITH DISCLOSURE
    END-PERFORM.
    MOVE TOTAL TO COUNTER WITH DISCLOSURE.
    GOBACK RETURNING TOTAL.
END CONTRACT R7-LEDGER-MAP-LOOP-V4B.
|}

let midnight_occurs_scalarized_source =
  {|IDENTIFICATION DIVISION.
CONTRACT-ID. PURE-DYNAMIC-OCCURS-RETURN-OFFICIAL.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 NUMS PIC 9 OCCURS 3 TIMES.

LINKAGE SECTION.
01 RUN-INPUTS.
   05 INPUT-IDX PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING INPUT-IDX.
    MOVE 5 TO NUMS(1).
    MOVE 8 TO NUMS(2).
    MOVE 13 TO NUMS(3).
    GOBACK RETURNING NUMS(INPUT-IDX).

END CONTRACT PURE-DYNAMIC-OCCURS-RETURN-OFFICIAL.
|}

let midnight_occurs_refuses _ =
  with_temp_tree "midnight-occurs-refusal" (fun root ->
      let input = Filename.concat root "tracka-occurs-refusal.cabol" in
      let outdir = Filename.concat root "refused" in
      write_file input midnight_occurs_refusal_source;
      let code, output =
        run_cli
          [
            "compile";
            "--midnight-backend";
            "compact-managed-zkir";
            input;
            "-o";
            outdir;
          ]
      in
      assert_equal ~printer:string_of_int ~msg:("refusal exit: " ^ output) 1
        code;
      assert_bool ("refusal missing code: " ^ output)
        (contains output "MIDNIGHT-WORKING-OCCURS-UNSUPPORTED");
      assert_bool ("refusal missing item name: " ^ output)
        (contains output "SLOT");
      assert_bool ("refusal missing exact location: " ^ output)
        (contains output (Printf.sprintf "%s:11:6" input));
      assert_bool "refusal must not emit contract.compact"
        (not (Sys.file_exists (Filename.concat outdir "contract.compact"))))

let midnight_occurs_scalarized_still_compiles _ =
  with_temp_tree "midnight-occurs-scalarized" (fun root ->
      let input = Filename.concat root "tracka-occurs-scalarized.cabol" in
      let outdir = Filename.concat root "accepted" in
      write_file input midnight_occurs_scalarized_source;
      let code, output =
        run_cli
          [
            "compile";
            "--midnight-backend";
            "compact-managed-zkir";
            input;
            "-o";
            outdir;
          ]
      in
      assert_equal ~printer:string_of_int ~msg:("scalarized exit: " ^ output) 0
        code;
      let compact_file = Filename.concat outdir "contract.compact" in
      assert_bool "scalarized compile must emit contract.compact"
        (Sys.file_exists compact_file);
      let channel = open_in compact_file in
      let compact =
        Fun.protect ~finally:(fun () -> close_in_noerr channel) (fun () ->
            read_all channel)
      in
      (* Static table content folds to a conditional over the literals;
         the table name itself must not leak as a scalar. *)
      assert_bool ("scalarized compact lost conditional: " ^ compact)
        (contains compact "(input_idx == 1 ? 5 : (input_idx == 2 ? 8 : 13))");
      assert_bool ("scalarized compact leaks table name: " ^ compact)
        (not (contains compact "nums")))

(* Wave-5A 2e: PERFORM TIMES / WITH TEST AFTER bodies are type-checked
   (they previously fell through the wildcard arm silently). *)
let test_perform_times_test_after _ =
  let check statement =
    let text =
      source ~contract:"PERFORM-BODIES" statement
    in
    let program = parse ~filename:"perform-bodies.cabol" text in
    Type_checker.check_program program
  in
  let has_type005 issues =
    List.exists (fun (i : Type_checker.warning) -> i.w_code = "TYPE005") issues
  in
  (* -: unsafe COMPUTE inside TIMES / TEST AFTER is reported. *)
  assert_bool
    "PERFORM TIMES body unchecked"
    (has_type005
       (check
          "PERFORM 2 TIMES\n        COMPUTE WS-ALPHA = WS-NUM + 1\n        END-PERFORM."));
  assert_bool
    "PERFORM TEST AFTER body unchecked"
    (has_type005
       (check
          "PERFORM WITH TEST AFTER UNTIL WS-NUM > 3\n        COMPUTE WS-ALPHA = WS-NUM + 1\n        END-PERFORM."));
  (* +: safe bodies stay clean (reg). *)
  assert_equal ~printer:string_of_int 0
    (List.length
       (check
          "PERFORM 2 TIMES\n        COMPUTE WS-NUM = WS-NUM + 1\n        END-PERFORM."))
let suite =
  "OX-D03 fail-closed type boundary"
  >::: [
         ( "seven exact unsafe issues"
         >:: fun _ -> List.iter assert_exact_issue unsafe_cases );
         ( "seven correct positives"
         >:: fun _ -> List.iter assert_positive unsafe_cases );
         ( "seven unsafe CPS boundaries"
         >:: fun _ -> List.iter assert_transform_refuses unsafe_cases );
         "compile/run/CPS/blueprint/batch" >:: public_cli_boundaries;
         "LSP diagnostics and compile" >:: lsp_boundaries;
         "compatibility warnings stay nonblocking"
         >:: compatibility_warnings_stay_nonblocking;
         ( "map-of destinations classify by value type"
         >:: fun _ -> List.iter assert_map_clean map_clean_cases );
         ( "map-of mismatches refuse precisely"
         >:: fun _ -> List.iter assert_map_exact map_exact_cases );
         "midnight working-occurs refuses loudly" >:: midnight_occurs_refuses;
         "midnight scalarized occurs still compiles"
         >:: midnight_occurs_scalarized_still_compiles;
         "PERFORM TIMES/TEST AFTER bodies checked"
         >:: test_perform_times_test_after;
       ]

let () = run_test_tt_main suite
