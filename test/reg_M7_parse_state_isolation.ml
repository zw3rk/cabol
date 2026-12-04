(** reg_M7 — 2026-09-12 review M7: lexer/checker module-global state.

    The lexer keeps [pic_mode], [token_queue], [prev_emitted_token] and
    [blaster_mode] in module globals, and [Type_checker.warnings] used to
    be a module-global ref living outside the parse lock. The safe bound
    shipped for the lexer: every public parse resets all globals under
    [Parse.parse_mutex]; the checker accumulator moved into a per-call
    context record.

    + two documents parsed in interleaved order stay isolated (a document
      that aborts inside a theorem body cannot change how a plain
      document lexes [TOTAL-QUANTITY]);
    − two Domains checking/parsing simultaneously each observe only
      their own result (checker arm fails against the pre-M7 global
      warning ref; parser arm pins the [parse_mutex] serialization);
    R the checklist repro shape: parse a plain document immediately
      after an unterminated-theorem parse. *)

open OUnit2

(* A document whose parse FAILS part-way through a BLASTER theorem body,
   leaving [Lexer.blaster_mode] set to true in the ambient globals. *)
let leaky_source =
  {|
IDENTIFICATION DIVISION.
CONTRACT-ID. LEAKY-A.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
COMPILER-TARGET. CARDANO-UPLC-V3.
PROCEDURE DIVISION.
    MAIN.
        GO-BACK.
VERIFICATION DIVISION.
BLASTER SECTION.
THEOREM LEAKY-T.
    IF SCRIPT ACCEPTS THEN TRUE.
END CONTRACT LEAKY-A.
|}
(* Missing END-THEOREM. — parse must fail and leave blaster_mode true. *)

(* A plain document that uses TOTAL-QUANTITY as an ordinary data name.
   Outside a theorem body the lexer must treat it as an IDENTIFIER; if
   [blaster_mode] leaked from [leaky_source] it would lex as the
   reserved TOTAL_QUANTITY token and this parse would fail. *)
let plain_source =
  {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PLAIN-B.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
COMPILER-TARGET. CARDANO-UPLC-V3.
DATA DIVISION.
WORKING-STORAGE SECTION.
01 TOTAL-QUANTITY PIC 9(4).
PROCEDURE DIVISION.
    MAIN.
        MOVE 1 TO TOTAL-QUANTITY.
        GO-BACK.
END CONTRACT PLAIN-B.
|}

let parse source = Cabol_parser.Parse.parse_string source

let expect_ok what result =
  match (result : Cabol_parser.Parse.parse_result) with
  | Ok _ -> ()
  | Error err ->
      assert_failure
        (Printf.sprintf "%s: expected Ok, got error %s:%d:%d: %s" what
           err.filename err.line err.column err.message)

let expect_parse_error what result =
  match (result : Cabol_parser.Parse.parse_result) with
  | Error _ -> ()
  | Ok _ -> assert_failure (Printf.sprintf "%s: expected a parse error" what)

let warning_codes program =
  Cabol_validation.Type_checker.check_program program
  |> List.map (fun (w : Cabol_validation.Type_checker.warning) -> w.w_code)

let program_of source =
  match parse source with
  | Ok program -> program
  | Error err ->
      assert_failure
        (Printf.sprintf "test source must parse: %d:%d %s" err.line err.column
           err.message)

(* A program with one TYPE003 warning: alphanumeric MOVEd to numeric. *)
let warn_source =
  {|
IDENTIFICATION DIVISION.
CONTRACT-ID. WARN-C.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
COMPILER-TARGET. CARDANO-UPLC-V3.
DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-STR PIC X(4).
01 WS-NUM PIC 9(4).
PROCEDURE DIVISION.
    MAIN.
        MOVE WS-STR TO WS-NUM.
        GO-BACK.
END CONTRACT WARN-C.
|}

(* A clean program: numeric to numeric, no type warnings. *)
let clean_source =
  {|
IDENTIFICATION DIVISION.
CONTRACT-ID. CLEAN-D.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
COMPILER-TARGET. CARDANO-UPLC-V3.
DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-NUM-1 PIC 9(4).
01 WS-NUM-2 PIC 9(4).
PROCEDURE DIVISION.
    MAIN.
        MOVE WS-NUM-1 TO WS-NUM-2.
        GO-BACK.
END CONTRACT CLEAN-D.
|}

(* + interleaved sequential parses stay isolated. *)
let test_sequential_interleaved_parses_isolated _ =
  expect_ok "plain (cold)" (parse plain_source);
  expect_parse_error "leaky" (parse leaky_source);
  expect_ok "plain (after aborted theorem)" (parse plain_source);
  expect_parse_error "leaky (repeat)" (parse leaky_source);
  expect_ok "plain (after second aborted theorem)" (parse plain_source);
  (* Also interleave two documents that both succeed. *)
  expect_ok "plain again" (parse plain_source);
  expect_ok "warn parses" (parse warn_source);
  expect_ok "plain once more" (parse plain_source)

(* + interleaved sequential checker calls stay isolated. *)
let test_sequential_interleaved_checks_isolated _ =
  let warn_program = program_of warn_source in
  let clean_program = program_of clean_source in
  assert_equal ["TYPE003"] (warning_codes warn_program)
    ~msg:"warn program must report TYPE003";
  assert_equal [] (warning_codes clean_program)
    ~msg:"clean program must report no warnings";
  assert_equal ["TYPE003"] (warning_codes warn_program)
    ~msg:"warn program repeat must be identical";
  assert_equal [] (warning_codes clean_program)
    ~msg:"clean program after warn must still be empty"

(* − concurrent Domains: each side only ever observes its own result. *)
let test_concurrent_domains_isolated _ =
  let iterations = 64 in
  let warn_program = program_of warn_source in
  let clean_program = program_of clean_source in
  let checker_side () =
    Array.init iterations (fun _ -> warning_codes warn_program)
  in
  let clean_side () =
    Array.init iterations (fun _ -> warning_codes clean_program)
  in
  let parse_leaky_side () =
    Array.init iterations (fun _ -> parse leaky_source)
  in
  let parse_plain_side () =
    Array.init iterations (fun _ -> parse plain_source)
  in
  let d_check = Domain.spawn checker_side in
  let d_clean = Domain.spawn clean_side in
  let d_leaky = Domain.spawn parse_leaky_side in
  let d_plain = Domain.spawn parse_plain_side in
  let check_results = Domain.join d_check in
  let clean_results = Domain.join d_clean in
  let leaky_results = Domain.join d_leaky in
  let plain_results = Domain.join d_plain in
  Array.iteri
    (fun i codes ->
      assert_equal ["TYPE003"] codes
        ~msg:(Printf.sprintf "concurrent warn check %d must be TYPE003" i))
    check_results;
  Array.iteri
    (fun i codes ->
      assert_equal [] codes
        ~msg:(Printf.sprintf "concurrent clean check %d must be empty" i))
    clean_results;
  Array.iteri
    (fun i result ->
      expect_parse_error (Printf.sprintf "concurrent leaky parse %d" i) result)
    leaky_results;
  Array.iteri
    (fun i result ->
      expect_ok (Printf.sprintf "concurrent plain parse %d" i) result)
    plain_results

(* R the checklist repro shape, verbatim: a plain parse immediately
   after an unterminated-theorem parse must succeed. *)
let test_regression_plain_after_aborted_theorem _ =
  ignore (parse leaky_source);
  match parse plain_source with
  | Ok program ->
      let ids = Cabol_parser.Parse.collect_identifiers program in
      assert_bool
        (Printf.sprintf
           "TOTAL-QUANTITY must survive as a data name, got ids: %s"
           (String.concat ", " ids))
        (List.mem "TOTAL-QUANTITY" ids)
  | Error err ->
      assert_failure
        (Printf.sprintf
           "state leaked from aborted theorem parse: %d:%d %s" err.line
           err.column err.message)

let suite =
  "reg-M7-parse-state-isolation"
  >::: [
         "sequential interleaved parses are isolated"
         >:: test_sequential_interleaved_parses_isolated;
         "sequential interleaved checks are isolated"
         >:: test_sequential_interleaved_checks_isolated;
         "concurrent domains see only their own results"
         >:: test_concurrent_domains_isolated;
         "R: plain parse after aborted theorem parse"
         >:: test_regression_plain_after_aborted_theorem;
       ]

let () = run_test_tt_main suite
