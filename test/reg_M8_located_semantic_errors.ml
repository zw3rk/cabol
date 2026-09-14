(** reg_M8 — 2026-09-12 review M8: grammar failwiths produced uncoded
    diagnostics at the raw lookahead position.

    The grammar actions now raise [Parser.Semantic_error (code, message,
    startpos, endpos)] and [Parse] maps that to a located [parse_error]
    carrying the stable code. Established CABOL-* codes are preserved
    (CABOL-TARGET-MISSING / CABOL-TARGET-UNSUPPORTED /
    CABOL-TARGET-UNKNOWN / CABOL-DISCLOSURE-DIRECTION); the remaining
    sites carry fresh PARSE-0NN codes.

    + well-formed variants of the same constructs still parse Ok;
    − malformed inputs that previously crashed with a raw failwith now
      report a located error: the line/column point AT the offending
      construct (the old code pointed at the lookahead token after it)
      and the diagnostic carries a code;
    R the original repro shapes, verbatim. *)

open OUnit2

let parse source = Cabol_parser.Parse.parse_string source

(* Return the 1-based line and 0-based column of the first occurrence of
   [needle] in [source] — the location the lexer reports for a token
   starting there. *)
let location_of source needle =
  let n = String.length needle in
  let rec find i =
    if i + n > String.length source then invalid_arg ("not found: " ^ needle)
    else if String.sub source i n = needle then i
    else find (i + 1)
  in
  let idx = find 0 in
  let before = String.sub source 0 idx in
  let line =
    1 + (List.length (String.split_on_char '\n' before) - 1)
  in
  let bol =
    match String.rindex_opt before '\n' with Some i -> i + 1 | None -> 0
  in
  (line, idx - bol)

(** Assert the parse fails with [code] located exactly at [needle]. *)
let assert_located_error source needle code =
  let expected_line, expected_col = location_of source needle in
  match parse source with
  | Error err ->
      assert_equal ~printer:string_of_int expected_line err.line
        ~msg:(Printf.sprintf "%s: error line must point at the construct" code);
      assert_equal ~printer:string_of_int expected_col err.column
        ~msg:(Printf.sprintf "%s: error column must point at the construct" code);
      assert_equal ~printer:(function Some c -> c | None -> "<none>")
        (Some code) err.diagnostic_code
        ~msg:(Printf.sprintf "%s: diagnostic code" code);
      assert_bool "error message must not be a raw Unexpected-error wrapper"
        (not (Str.string_match (Str.regexp ".*Unexpected error:.*") err.message 0))
  | Ok _ ->
      assert_failure
        (Printf.sprintf "%s: expected a located parse error" code)

let preamble target =
  Printf.sprintf
    "IDENTIFICATION DIVISION.\nCONTRACT-ID. REGM8.\nENVIRONMENT DIVISION.\nCONFIGURATION SECTION.\n%s"
    target

let cardano_preamble = preamble "COMPILER-TARGET. CARDANO-UPLC-V3.\n"

(* + : the well-formed DISCLOSE form still parses. *)
let test_valid_disclose_parses _ =
  let source =
    cardano_preamble
      ^ "PROCEDURE DIVISION.\n    MAIN.\n        DISCLOSE WS-A TO WS-B.\n        GO-BACK.\nEND CONTRACT REGM8.\n"
  in
  (match parse source with
  | Ok _ -> ()
  | Error err ->
      assert_failure
        (Printf.sprintf "DISCLOSE x TO y must parse: %d:%d %s" err.line
           err.column err.message))

(* − / R : the checklist repro — DISCLOSE target FROM source. *)
let test_disclose_from_located _ =
  let source =
    cardano_preamble
      ^ "PROCEDURE DIVISION.\n    MAIN.\n        DISCLOSE WS-B FROM WS-A.\n        GO-BACK.\nEND CONTRACT REGM8.\n"
  in
  assert_located_error source "DISCLOSE" "CABOL-DISCLOSURE-DIRECTION"

(* − : unsupported COMPILER-TARGET, located at the paragraph. *)
let test_unsupported_target_located _ =
  let source = preamble "COMPILER-TARGET. PLUTUS-UPLC-V3.\n" in
  assert_located_error source "COMPILER-TARGET" "CABOL-TARGET-UNSUPPORTED"

(* − : CONFIGURATION SECTION without COMPILER-TARGET. *)
let test_missing_target_located _ =
  let source =
    "IDENTIFICATION DIVISION.\nCONTRACT-ID. REGM8.\nENVIRONMENT DIVISION.\nCONFIGURATION SECTION.\nDATA DIVISION.\nPROCEDURE DIVISION.\n    MAIN.\n        GO-BACK.\nEND CONTRACT REGM8.\n"
  in
  assert_located_error source "CONFIGURATION" "CABOL-TARGET-MISSING"

(* − : a Blaster-side PARSE-0NN code — bad SELECT literal kind, located
   at the bogus identifier. *)
let test_select_bad_kind_located _ =
  let source =
    cardano_preamble
      ^ "ON-CHAIN-IO SECTION.\nREFERENCE-SCRIPT-CONTROL.\nSELECT WS-POLICY ASSIGN TO NOT-A-KIND \"abcd\".\nPROCEDURE DIVISION.\n    MAIN.\n        GO-BACK.\nEND CONTRACT REGM8.\n"
  in
  assert_located_error source "NOT-A-KIND" "PARSE-002"

(* − : expect_keyword path — the SELECT ... AT address keyword must be
   spelled ADDRESS; wrong spelling reports PARSE-001 located at the
   statement. *)
let test_expected_keyword_located _ =
  let source =
    cardano_preamble
      ^ "ON-CHAIN-IO SECTION.\nREFERENCE-SCRIPT-CONTROL.\nSELECT WS-OUT ASSIGN TO BOGUS AT SCRIPT-HASH \"abcd\".\nPROCEDURE DIVISION.\n    MAIN.\n        GO-BACK.\nEND CONTRACT REGM8.\n"
  in
  assert_located_error source "SELECT" "PARSE-001"

(* R : same repro shapes still report the SAME human messages. *)
let test_messages_unchanged _ =
  let disclose_source =
    cardano_preamble
      ^ "PROCEDURE DIVISION.\n    MAIN.\n        DISCLOSE WS-B FROM WS-A.\n        GO-BACK.\nEND CONTRACT REGM8.\n"
  in
  (match parse disclose_source with
  | Error err ->
      assert_bool
        (Printf.sprintf "DISCLOSE message must be preserved, got: %s" err.message)
        (String.length err.message > 0
        && Str.string_match
             (Str.regexp ".*DISCLOSE target FROM source is invalid.*")
             err.message 0)
  | Ok _ -> assert_failure "expected a parse error")

let suite =
  "reg-M8-located-semantic-errors"
  >::: [
         "+ valid DISCLOSE x TO y parses" >:: test_valid_disclose_parses;
         "-/R DISCLOSE x FROM y is located + coded"
         >:: test_disclose_from_located;
         "- unsupported COMPILER-TARGET is located + coded"
         >:: test_unsupported_target_located;
         "- missing COMPILER-TARGET is located + coded"
         >:: test_missing_target_located;
         "- bad SELECT literal kind is located + coded"
         >:: test_select_bad_kind_located;
         "- expected-keyword mismatch is located + coded"
         >:: test_expected_keyword_located;
         "R human messages preserved" >:: test_messages_unchanged;
       ]

let () = run_test_tt_main suite
