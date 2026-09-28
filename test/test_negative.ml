(** Negative tests — verify the compiler correctly rejects invalid input.
    These tests complement the golden tests (which verify correct output)
    by ensuring error paths are exercised. *)

open OUnit2
open Cabol_parser

(* Helper: assert that parsing fails *)
let assert_parse_fails ?(msg="Expected parse error") code =
  match Parse.parse_string ~filename:"test.cabol" code with
  | Ok _ -> assert_failure msg
  | Error _ -> ()
  | exception Parse.ParseError _ -> ()
  | exception Failure _ -> ()

(* Helper: assert that parsing succeeds *)
let assert_parses code =
  match Parse.parse_string ~filename:"test.cabol" code with
  | Ok _ -> ()
  | Error err ->
      assert_failure (Printf.sprintf "Unexpected parse error: %s" (Parse.format_error err))

let assert_string_contains haystack needle =
  let haystack_len = String.length haystack in
  let needle_len = String.length needle in
  let rec loop i =
    i + needle_len <= haystack_len
    && (String.sub haystack i needle_len = needle || loop (i + 1))
  in
  if not (needle_len = 0 || loop 0) then
    assert_failure (Printf.sprintf "Expected output to contain: %s" needle)

(* Helper: assert that parsing succeeds and full compilation fails *)
let assert_compile_fails ?(msg="Expected compilation error") code =
  match Parse.parse_string ~filename:"test.cabol" code with
  | Ok prog ->
      (try
         let cps = Cabol_cps.Transform.transform_program prog in
         let field_info = Cabol_cps.Field_analysis.collect_field_info prog in
         let _ = Cabol_uplc.Codegen_textual.generate_validator_program_with_field_info
           field_info cps.params cps.body in
         assert_failure msg
       with _ -> ())
  | Error err ->
      assert_failure (Printf.sprintf "Unexpected parse error: %s" (Parse.format_error err))

(* ---- Parse Error Tests ---- *)

let test_missing_identification_division _ =
  assert_parse_fails {|
DATA DIVISION.
WORKING-STORAGE SECTION.
01 X PIC 9.

PROCEDURE DIVISION.
    MAIN.
        GO-BACK.
END CONTRACT test.
|}

let test_missing_end_contract _ =
  assert_parse_fails {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test.

PROCEDURE DIVISION.
    MAIN.
        GO-BACK.
|}

let test_missing_procedure_division _ =
  assert_parse_fails {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 X PIC 9.

END CONTRACT test.
|}

let test_missing_period_after_contract_id _ =
  assert_parse_fails {|
IDENTIFICATION DIVISION.
CONTRACT-ID test

PROCEDURE DIVISION.
    MAIN.
        GO-BACK.
END CONTRACT test.
|}

let test_unterminated_string _ =
  assert_parse_fails {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test.

PROCEDURE DIVISION.
    MAIN.
        DISPLAY "hello world.
        GO-BACK.
END CONTRACT test.
|}

let test_invalid_level_number _ =
  (* Level 99 is not valid *)
  assert_parse_fails {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
99 X PIC 9.

PROCEDURE DIVISION.
    MAIN.
        GO-BACK.
END CONTRACT test.
|}

let test_missing_pic_clause _ =
  (* A bare identifier on a level line without PIC should still parse
     as a group item — this is valid COBOL *)
  assert_parses {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 GROUP-ITEM.
   05 CHILD PIC 9.

PROCEDURE DIVISION.
    MAIN.
        GO-BACK.
END CONTRACT test.
|}

let test_unmatched_end_if _ =
  assert_parse_fails {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 X PIC 9 VALUE 1.

PROCEDURE DIVISION.
    MAIN.
        END-IF.
        GO-BACK.
END CONTRACT test.
|}

let test_end_add_without_on_size_error _ =
  (* END-ADD is only valid when preceded by ON SIZE ERROR clause.
     A bare ADD...END-ADD should fail because the parser expects
     ON SIZE ERROR or NOT ON SIZE ERROR before END-ADD. *)
  assert_parse_fails {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 X PIC 9 VALUE 1.
01 Y PIC 9 VALUE 2.

PROCEDURE DIVISION.
    MAIN.
        ADD X TO Y
        END-ADD.
        GO-BACK.
END CONTRACT test.
|}

let test_duplicate_contract_id _ =
  (* Two CONTRACT-ID paragraphs should fail to parse *)
  assert_parse_fails {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-a.
CONTRACT-ID. test-b.

PROCEDURE DIVISION.
    MAIN.
        GO-BACK.
END CONTRACT test-a.
|}

(* ---- CPS / Compilation Error Tests ---- *)

let test_undefined_perform_target _ =
  (* PERFORM referencing non-existent paragraph should compile but
     produce code that references an undefined variable. The CPS
     transform creates a variable reference for the paragraph. *)
  assert_parses {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.

PROCEDURE DIVISION.
    MAIN.
        PERFORM NONEXISTENT-PARA.
        GO-BACK.
END CONTRACT test.
|}

let test_compute_with_undefined_var _ =
  (* Computing with undefined variable — parses fine, but CPS transform
     produces code referencing an unbound name. The codegen may crash
     or produce invalid UPLC depending on how the variable is used. *)
  assert_compile_fails ~msg:"Expected compilation failure for undefined variable" {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 RESULT PIC 9(8).

PROCEDURE DIVISION.
    MAIN.
        COMPUTE RESULT = UNDEFINED-X + 1.
        GO-BACK.
END CONTRACT test.
|}

let test_read_input_datum_field_data_requires_literal_index _ =
  assert_compile_fails
    ~msg:"Expected read-input-datum-field-data to reject non-literal index"
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. bad-read-input-datum-field-data.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-SCRIPT-CONTROL.
    SELECT PARTNER-SCRIPT ASSIGN TO
        SCRIPT-HASH "babababababababababababababababababababababababababababa".

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-IDX PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-DATA USAGE DATA.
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
    CALL "read-input-datum-field-data"
       USING PARTNER-SCRIPT WS-IDX
       RETURNING WS-DATA.
    ACCEPT.

END CONTRACT bad-read-input-datum-field-data.
|}

let test_read_output_datum_field_data_requires_literal_index _ =
  assert_compile_fails
    ~msg:"Expected read-output-datum-field-data to reject non-literal index"
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. bad-read-output-datum-field-data.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-SCRIPT-CONTROL.
    SELECT PARTNER-SCRIPT ASSIGN TO
        SCRIPT-HASH "cacacacacacacacacacacacacacacacacacacacacacacacacacacaca".

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-IDX PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-DATA USAGE DATA.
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
    CALL "read-output-datum-field-data"
       USING PARTNER-SCRIPT WS-IDX
       RETURNING WS-DATA.
    ACCEPT.

END CONTRACT bad-read-output-datum-field-data.
|}

let test_read_reference_input_datum_field_data_requires_literal_index _ =
  assert_compile_fails
    ~msg:"Expected read-reference-input-datum-field-data to reject non-literal index"
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. bad-read-reference-input-datum-field-data.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-SCRIPT-CONTROL.
    SELECT ORACLE-SCRIPT ASSIGN TO
        SCRIPT-HASH "dededededededededededededededededededededededededededede".

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-IDX PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-DATA USAGE DATA.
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
    CALL "read-reference-input-datum-field-data"
       USING ORACLE-SCRIPT WS-IDX
       RETURNING WS-DATA.
    ACCEPT.

END CONTRACT bad-read-reference-input-datum-field-data.
|}

let test_data_equals_requires_two_operands _ =
  assert_compile_fails
    ~msg:"Expected data-equals to reject missing operand"
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. bad-data-equals.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-DATA USAGE DATA.
77 WS-SAME PIC S9(18) USAGE COMP-5 VALUE 0.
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
    CALL "data-equals"
       USING WS-DATA
       RETURNING WS-SAME.
    ACCEPT.

END CONTRACT bad-data-equals.
|}

(* ---- Valid Edge Cases ---- *)

let test_empty_working_storage _ =
  assert_parses {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.

PROCEDURE DIVISION.
    MAIN.
        ACCEPT.
END CONTRACT test.
|}

let test_minimal_contract _ =
  assert_parses {|
IDENTIFICATION DIVISION.
CONTRACT-ID. minimal.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

PROCEDURE DIVISION.
    MAIN.
        ACCEPT.
END CONTRACT minimal.
|}

let test_on_size_error_both_clauses _ =
  assert_parses {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 X PIC 9(4) VALUE 100.
01 Y PIC 9(4) VALUE 200.
01 FLAG PIC 9 VALUE 0.

PROCEDURE DIVISION.
    MAIN.
        ADD X TO Y
          ON SIZE ERROR
            MOVE 1 TO FLAG
          NOT ON SIZE ERROR
            MOVE 0 TO FLAG
        END-ADD.
        GO-BACK.
END CONTRACT test.
|}

let test_on_size_error_only _ =
  assert_parses {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 X PIC 9(4) VALUE 100.
01 Y PIC 9(4) VALUE 200.
01 FLAG PIC 9 VALUE 0.

PROCEDURE DIVISION.
    MAIN.
        SUBTRACT X FROM Y
          ON SIZE ERROR
            MOVE 1 TO FLAG
        END-SUBTRACT.
        GO-BACK.
END CONTRACT test.
|}

let test_not_on_size_error_only _ =
  assert_parses {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 X PIC 9(4) VALUE 100.
01 RESULT PIC 9(8) VALUE 0.

PROCEDURE DIVISION.
    MAIN.
        COMPUTE RESULT = X + 1
          NOT ON SIZE ERROR
            DISPLAY RESULT
        END-COMPUTE.
        GO-BACK.
END CONTRACT test.
|}

let test_nested_on_size_error _ =
  assert_parses {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 X PIC 9(4) VALUE 10.
01 Y PIC 9(4) VALUE 20.
01 Z PIC 9(4) VALUE 0.

PROCEDURE DIVISION.
    MAIN.
        ADD X TO Y
          ON SIZE ERROR
            COMPUTE Z = X + 1
              ON SIZE ERROR
                REJECT BECAUSE "Double overflow"
            END-COMPUTE
          NOT ON SIZE ERROR
            DISPLAY Y
        END-ADD.
        GO-BACK.
END CONTRACT test.
|}

let test_evaluate_with_thru _ =
  assert_parses {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 X PIC 9(4) VALUE 50.
01 CATEGORY PIC 9 VALUE 0.

PROCEDURE DIVISION.
    MAIN.
        EVALUATE X
          WHEN 1 THRU 10
            MOVE 1 TO CATEGORY
          WHEN 11 THROUGH 100
            MOVE 2 TO CATEGORY
          WHEN OTHER
            MOVE 0 TO CATEGORY
        END-EVALUATE.
        GO-BACK.
END CONTRACT test.
|}

(* ---------------------------------------------------------------- *)
(*                                                                  *)
(*  Lexer-level signed integer literal disambiguation               *)
(*                                                                  *)
(*  Guards against regressions in the `-` rule in lexer.mll: the   *)
(*  lexer must produce INTEGER_LITERAL(-n) in value positions and  *)
(*  MINUS + INTEGER_LITERAL(n) (binary subtraction) elsewhere.     *)
(* ---------------------------------------------------------------- *)

(* Lex [code] as a standalone token stream. The 20-column COBOL
   comment rule (`*` at col < 20 starts a comment) means we must
   indent past column 20 if the input contains a literal `*`.
   The helper prepends a sentinel-indent so [code] starts at
   column 21 — past the comment threshold but still followed by
   our raw input. Returns the lexed tokens in order (EOF stripped). *)
let lex_tokens code =
  let lexbuf = Lexer.from_string "neg.cabol" (String.make 21 ' ' ^ code) in
  let rec loop acc =
    let t = Lexer.next_token lexbuf in
    if t = Parser.EOF then List.rev acc
    else loop (t :: acc)
  in
  loop []

(* Render a token to a short, readable tag so failing asserts are
   debuggable. Only the variants this test needs. *)
let tag_of_token = function
  | Parser.MINUS -> "MINUS"
  | Parser.PLUS -> "PLUS"
  | Parser.MULTIPLY -> "MUL"
  | Parser.EQUAL -> "EQ"
  | Parser.LPAREN -> "LP"
  | Parser.RPAREN -> "RP"
  | Parser.IDENTIFIER s -> Printf.sprintf "ID(%s)" s
  | Parser.INTEGER_LITERAL n -> Printf.sprintf "INT(%d)" n
  | Parser.MOVE -> "MOVE"
  | Parser.TO -> "TO"
  | Parser.COMPUTE -> "COMPUTE"
  | Parser.IF -> "IF"
  | Parser.IS -> "IS"
  | Parser.NOT -> "NOT"
  | Parser.DOT -> "."
  | _ -> "OTHER"

let assert_tokens ~msg expected code =
  let actual = List.map tag_of_token (lex_tokens code) in
  if actual <> expected then
    assert_failure
      (Printf.sprintf "%s\n  input:    %s\n  expected: [%s]\n  got:      [%s]"
         msg code
         (String.concat "; " expected)
         (String.concat "; " actual))

let test_lex_neg_literal_after_compute_eq _ =
  (* COMPUTE X = -5 . — `-5` lex'd as a single INT(-5). *)
  assert_tokens
    ~msg:"COMPUTE X = -5 lex'd as INT(-5), not MINUS INT(5)"
    ["COMPUTE"; "ID(X)"; "EQ"; "INT(-5)"; "."]
    "COMPUTE X = -5."

let test_lex_integer_separators _ =
  assert_tokens
    ~msg:"integer separators are removed before INTEGER_LITERAL emission"
    ["COMPUTE"; "ID(X)"; "EQ"; "INT(1000000)"; "."]
    "COMPUTE X = 1_000_000."

let test_lex_negative_integer_separators _ =
  assert_tokens
    ~msg:"negative integer separators are removed before INTEGER_LITERAL emission"
    ["COMPUTE"; "ID(X)"; "EQ"; "INT(-1000000)"; "."]
    "COMPUTE X = -1_000_000."

let test_bad_numeric_separator_rejected _ =
  assert_parse_fails {|
IDENTIFICATION DIVISION.
CONTRACT-ID. BAD-SEPARATOR.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS.
   05 X PIC S9(18) USAGE COMP-5 VALUE 1__000.
PROCEDURE DIVISION.
MAIN.
   ACCEPT.
END CONTRACT BAD-SEPARATOR.
|}

let test_unknown_unit_usage_rejected _ =
  assert_parse_fails {|
IDENTIFICATION DIVISION.
CONTRACT-ID. BAD-UNIT.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS.
   05 X USAGE BASIS-POINTS VALUE 10_000.
PROCEDURE DIVISION.
MAIN.
   ACCEPT.
END CONTRACT BAD-UNIT.
|}

let test_assert_because_requires_string _ =
  assert_parse_fails {|
IDENTIFICATION DIVISION.
CONTRACT-ID. BAD-ASSERT-REASON.
SCRIPT-PURPOSE. SPENDING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-SCRIPT-CONTROL.
    SELECT POOL-SCRIPT ASSIGN TO
        SCRIPT-HASH "abababababababababababababababababababababababababababab".
DATA DIVISION.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 R.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 D.
   15 FILLER PIC X(1).
PROCEDURE DIVISION.
MAIN.
    ASSERT OUTPUT 0 AT SCRIPT-HASH POOL-SCRIPT BECAUSE.
    ACCEPT.
END CONTRACT BAD-ASSERT-REASON.
|}

let test_function_helper_arity_rejected _ =
  assert_compile_fails
    ~msg:"Expected helper FUNCTION arity failure"
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. BAD-FUNCTION-ARITY.
SCRIPT-PURPOSE. SPENDING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS.
   05 X PIC S9(18) USAGE COMP-5 VALUE 0.
   05 PKH PIC X(28) VALUE
      x"abababababababababababababababababababababababababababab".
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 R.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 D.
   15 FILLER PIC X(1).
PROCEDURE DIVISION.
MAIN.
    MOVE FUNCTION VALUE-PAID-TO-PUBKEY(PKH) TO X.
    ACCEPT.
END CONTRACT BAD-FUNCTION-ARITY.
|}

let test_serialise_data_function_arity_rejected _ =
  assert_compile_fails
    ~msg:"Expected SERIALISE-DATA arity failure"
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. BAD-SERIALISE-DATA-ARITY.
SCRIPT-PURPOSE. SPENDING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-MESSAGE PIC X(64).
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
    MOVE FUNCTION SERIALISE-DATA() TO WS-MESSAGE.
    ACCEPT.
END CONTRACT BAD-SERIALISE-DATA-ARITY.
|}

let test_less_than_equals_bytestring_function_arity_rejected _ =
  assert_compile_fails
    ~msg:"Expected LESS-THAN-EQUALS-BYTESTRING arity failure"
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. BAD-LE-BYTESTRING-ARITY.
SCRIPT-PURPOSE. SPENDING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-LEFT PIC X(8).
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
    IF FUNCTION LESS-THAN-EQUALS-BYTESTRING(WS-LEFT) = TRUE
       ACCEPT
    ELSE
       REJECT
    END-IF.
END CONTRACT BAD-LE-BYTESTRING-ARITY.
|}

let test_append_bytes_function_alias_arity_rejected _ =
  assert_compile_fails
    ~msg:"Expected APPEND-BYTES arity failure"
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. BAD-APPEND-BYTES-ARITY.
SCRIPT-PURPOSE. SPENDING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-LEFT PIC X(8).
77 WS-OUT PIC X(16).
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
    MOVE FUNCTION APPEND-BYTES(WS-LEFT) TO WS-OUT.
    ACCEPT.
END CONTRACT BAD-APPEND-BYTES-ARITY.
|}

let test_integer_arithmetic_function_arity_rejected _ =
  assert_compile_fails
    ~msg:"Expected ADD-INTEGER arity failure"
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. BAD-INTEGER-FUNCTION-ARITY.
SCRIPT-PURPOSE. SPENDING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-N PIC S9(18) USAGE COMP-5 VALUE 17.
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
    COMPUTE WS-N = FUNCTION ADD-INTEGER(WS-N).
    ACCEPT.
END CONTRACT BAD-INTEGER-FUNCTION-ARITY.
|}

let test_integer_comparison_function_arity_rejected _ =
  assert_compile_fails
    ~msg:"Expected EQ-INTEGER arity failure"
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. BAD-INTEGER-COMPARISON-FUNCTION-ARITY.
SCRIPT-PURPOSE. SPENDING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-N PIC S9(18) USAGE COMP-5 VALUE 17.
77 WS-OK PIC 9(1) VALUE 0.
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
    COMPUTE WS-OK = FUNCTION EQ-INTEGER(WS-N).
    ACCEPT.
END CONTRACT BAD-INTEGER-COMPARISON-FUNCTION-ARITY.
|}

let test_tx_valid_endpoint_function_arity_rejected _ =
  assert_compile_fails
    ~msg:"Expected TX-VALID-FROM arity failure"
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. BAD-TX-VALID-ENDPOINT-FUNCTION-ARITY.
SCRIPT-PURPOSE. SPENDING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-FROM PIC S9(18) USAGE COMP-5 VALUE 0.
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
    MOVE FUNCTION TX-VALID-FROM(1) TO WS-FROM.
    ACCEPT.
END CONTRACT BAD-TX-VALID-ENDPOINT-FUNCTION-ARITY.
|}

let test_data_wrapper_function_arity_rejected _ =
  assert_compile_fails
    ~msg:"Expected I-DATA arity failure"
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. BAD-DATA-WRAPPER-FUNCTION-ARITY.
SCRIPT-PURPOSE. SPENDING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-N PIC S9(18) USAGE COMP-5 VALUE 17.
77 WS-DATA USAGE DATA.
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
    MOVE FUNCTION I-DATA() TO WS-DATA.
    ACCEPT.
END CONTRACT BAD-DATA-WRAPPER-FUNCTION-ARITY.
|}

let test_data_equality_function_arity_rejected _ =
  assert_compile_fails
    ~msg:"Expected EQUALS-DATA arity failure"
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. BAD-DATA-EQUALITY-FUNCTION-ARITY.
SCRIPT-PURPOSE. SPENDING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-DATA USAGE DATA.
77 WS-OK PIC 9(1) VALUE 0.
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
    COMPUTE WS-OK = FUNCTION EQUALS-DATA(WS-DATA).
    ACCEPT.
END CONTRACT BAD-DATA-EQUALITY-FUNCTION-ARITY.
|}

let test_count_signatures_in_function_arity_rejected _ =
  assert_compile_fails
    ~msg:"Expected COUNT-SIGNATURES-IN arity failure"
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. BAD-COUNT-SIGNATURES-IN-FUNCTION-ARITY.
SCRIPT-PURPOSE. SPENDING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-COUNT PIC S9(18) USAGE COMP-5.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 C.
   10 FILLER PIC X(1).
05 R.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 D.
   15 PRESENT-0 PIC S9(18) USAGE COMP-5.
   15 SIGNER-0 PIC X(56).
PROCEDURE DIVISION.
MAIN.
    MOVE FUNCTION COUNT-SIGNATURES-IN(
       PRESENT-0 OF D,
       SIGNER-0 OF D,
       PRESENT-0 OF D)
       TO WS-COUNT.
    ACCEPT.
END CONTRACT BAD-COUNT-SIGNATURES-IN-FUNCTION-ARITY.
|}

let test_threshold_where_length_rejected _ =
  assert_compile_fails
    ~msg:"Expected threshold signature WHERE length failure"
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. BAD-THRESHOLD-WHERE.
SCRIPT-PURPOSE. SPENDING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS.
   05 S0 PIC X(28) VALUE
      x"aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa".
   05 S1 PIC X(28) VALUE
      x"bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb".
   05 P0 PIC 9 VALUE 1.
   05 N  PIC 9 VALUE 1.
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
    VALIDATE SIGNATURES OF S0, S1 WHERE P0 AT LEAST N.
    ACCEPT.
END CONTRACT BAD-THRESHOLD-WHERE.
|}

let test_continuing_count_requires_operand _ =
  assert_parse_fails {|
IDENTIFICATION DIVISION.
CONTRACT-ID. BAD-CONTINUING-COUNT.
SCRIPT-PURPOSE. SPENDING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-SCRIPT-CONTROL.
    SELECT POOL-SCRIPT ASSIGN TO
        SCRIPT-HASH "abababababababababababababababababababababababababababab".
DATA DIVISION.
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
    ASSERT CONTINUING OUTPUT 0 AT SCRIPT-HASH POOL-SCRIPT COUNT.
    ACCEPT.
END CONTRACT BAD-CONTINUING-COUNT.
|}

let test_matching_ignore_binder_no_trailing_comma _ =
  assert_parse_fails {|
IDENTIFICATION DIVISION.
CONTRACT-ID. BAD-MATCHING-BINDS.
SCRIPT-PURPOSE. SPENDING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS.
   05 RAW-DATUM USAGE DATA.
PROCEDURE DIVISION.
MAIN.
    EVALUATE MATCHING RAW-DATUM
      WHEN CONSTR 0 (_,)
        ACCEPT
      WHEN OTHER
        ACCEPT
    END-EVALUATE.
    ACCEPT.
END CONTRACT BAD-MATCHING-BINDS.
|}

let test_datum_replacing_identity_shorthand _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. DATUM-REPLACING-SHORTHAND.
SCRIPT-PURPOSE. SPENDING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS.
   05 X PIC S9(18) USAGE COMP-5 VALUE 1.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 R.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 D.
   15 A PIC S9(18) USAGE COMP-5.
PROCEDURE DIVISION.
MAIN.
    ASSERT OUTPUT 0 HAS-DATUM FROM D REPLACING A X.
    ACCEPT.
END CONTRACT DATUM-REPLACING-SHORTHAND.
|} in
  match Parse.parse_string ~filename:"test.cabol" code with
  | Ok program ->
      let rendered = Cabol_common.Ast_pp.show_contract program in
      assert_string_contains rendered
        "OUTPUT 0 HAS-DATUM FROM D REPLACING A BY A X BY X"
  | Error err ->
      assert_failure
        (Printf.sprintf "Unexpected parse error: %s" (Parse.format_error err))

let test_datum_constr_surface_removed _ =
  assert_parse_fails {|
IDENTIFICATION DIVISION.
CONTRACT-ID. BAD-DATUM-CONSTR.
SCRIPT-PURPOSE. SPENDING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 R.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 D.
   15 A PIC S9(18) USAGE COMP-5.
PROCEDURE DIVISION.
MAIN.
    ASSERT OUTPUT 0 HAS-DATUM-CONSTR 0 WITH A.
    ACCEPT.
END CONTRACT BAD-DATUM-CONSTR.
|}

let test_continuing_datum_constr_surface_removed _ =
  assert_parse_fails {|
IDENTIFICATION DIVISION.
CONTRACT-ID. BAD-CONTINUING-DATUM-CONSTR.
SCRIPT-PURPOSE. SPENDING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-SCRIPT-CONTROL.
    SELECT POOL-SCRIPT ASSIGN TO
       SCRIPT-HASH "abababababababababababababababababababababababababababab".
DATA DIVISION.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 R.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 D.
   15 A PIC S9(18) USAGE COMP-5.
PROCEDURE DIVISION.
MAIN.
    ASSERT CONTINUING OUTPUT 0 AT SCRIPT-HASH POOL-SCRIPT
       HAS-DATUM-CONSTR 0 WITH A.
    ACCEPT.
END CONTRACT BAD-CONTINUING-DATUM-CONSTR.
|}

let test_datum_replacing_unknown_field_rejected _ =
  assert_compile_fails
    ~msg:"Expected unknown replacement field failure"
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. BAD-DATUM-FIELD.
SCRIPT-PURPOSE. SPENDING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS.
   05 X PIC S9(18) USAGE COMP-5 VALUE 1.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 R.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 D.
   15 A PIC S9(18) USAGE COMP-5.
PROCEDURE DIVISION.
MAIN.
    ASSERT OUTPUT 0 HAS-DATUM FROM D REPLACING MISSING BY X.
    ACCEPT.
END CONTRACT BAD-DATUM-FIELD.
|}

let test_reference_input_datum_filter_requires_equal_to _ =
  assert_parse_fails {|
IDENTIFICATION DIVISION.
CONTRACT-ID. BAD-REF-FILTER.
SCRIPT-PURPOSE. SPENDING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-INPUT-CONTROL.
    SELECT PRICE-FEED ASSIGN TO REFERENCE-INPUT
       AT SCRIPT-HASH "abababababababababababababababababababababababababababab"
       WITH DATUM-FIELD 0 ROUND-ID.
DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS.
   05 ROUND-ID PIC S9(18) USAGE COMP-5 VALUE 1.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 C.
   10 FILLER PIC X(1).
05 R.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 D.
   15 FILLER PIC X(1).
01 PRICE-FEED.
   05 ROUND PIC S9(18) USAGE COMP-5.
PROCEDURE DIVISION.
MAIN.
    ACCEPT.
END CONTRACT BAD-REF-FILTER.
|}

let test_reference_input_unknown_script_hash_binding_rejected _ =
  assert_compile_fails
    ~msg:"Expected unknown reference-input SCRIPT-HASH binding to be rejected"
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. BAD-REF-HASH-BINDING.
SCRIPT-PURPOSE. SPENDING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-INPUT-CONTROL.
    SELECT PRICE-FEED ASSIGN TO REFERENCE-INPUT
       AT SCRIPT-HASH ORACLE-SCRIPT
       WITH DATUM-FIELD 0 EQUAL TO ROUND-ID.
DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS.
   05 ROUND-ID PIC S9(18) USAGE COMP-5 VALUE 1.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 C.
   10 FILLER PIC X(1).
05 R.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 D.
   15 FILLER PIC X(1).
01 PRICE-FEED.
   05 FEED-ROUND PIC S9(18) USAGE COMP-5.
PROCEDURE DIVISION.
MAIN.
    ACCEPT.
END CONTRACT BAD-REF-HASH-BINDING.
|}

let test_lex_neg_literal_after_move _ =
  assert_tokens
    ~msg:"MOVE -3 TO X lex'd as MOVE INT(-3) TO ID(X)"
    ["MOVE"; "INT(-3)"; "TO"; "ID(X)"; "."]
    "MOVE -3 TO X."

let test_lex_neg_literal_after_comparison _ =
  (* IF X IS NOT EQUAL TO -1 . *)
  assert_tokens
    ~msg:"IF X = -1 — `-1` after TO lex'd as INT(-1)"
    ["IF"; "ID(X)"; "IS"; "NOT"; "EQ"; "TO"; "INT(-1)"; "."]
    "IF X IS NOT EQUAL TO -1."

let test_lex_binary_minus_int_int _ =
  (* 7-3 — INT(7) MINUS INT(3) thanks to push-back. *)
  assert_tokens
    ~msg:"7-3 lex'd as INT(7) MINUS INT(3) (binary), not INT(7) INT(-3)"
    ["INT(7)"; "MINUS"; "INT(3)"]
    "7-3"

let test_lex_binary_minus_rparen_int _ =
  (* (Y)-5 — RPAREN MINUS INT(5) via push-back. *)
  assert_tokens
    ~msg:"(Y)-5 lex'd as LP ID(Y) RP MINUS INT(5)"
    ["LP"; "ID(Y)"; "RP"; "MINUS"; "INT(5)"]
    "(Y)-5"

let test_lex_binary_minus_with_neg_literal _ =
  (* (Y) - -3 — RPAREN MINUS INT(-3). The first `-` is binary
     (after RPAREN); the second `-` is unary-literal (after MINUS,
     which is NOT in is_value_producing_token). *)
  assert_tokens
    ~msg:"(Y) - -3 lex'd as LP ID(Y) RP MINUS INT(-3)"
    ["LP"; "ID(Y)"; "RP"; "MINUS"; "INT(-3)"]
    "(Y) - -3"

let test_lex_neg_literal_in_arith _ =
  (* -2 * 5 — INT(-2) MUL INT(5). *)
  assert_tokens
    ~msg:"-2 * 5 lex'd as INT(-2) MUL INT(5)"
    ["INT(-2)"; "MUL"; "INT(5)"]
    "-2 * 5"

let test_lex_minus_with_space_after _ =
  (* `- 1` — the digit doesn't immediately follow `-`, so the rule
     emits MINUS without consuming anything, then INT(1). *)
  assert_tokens
    ~msg:"- 1 (with space) lex'd as MINUS INT(1)"
    ["MINUS"; "INT(1)"]
    "- 1"

let test_lex_minus_letter _ =
  (* `-X` — `-` not followed by digit. Bare MINUS then IDENT. *)
  assert_tokens
    ~msg:"-X lex'd as MINUS ID(X)"
    ["MINUS"; "ID(X)"]
    "-X"

(* Old assert_parses-based tests preserved below for grammar-level
   coverage; the token-stream tests above pin down EXACTLY what the
   lexer emits, which is the strongest regression guard. *)

let neg_lit_contract body = Printf.sprintf {|
       IDENTIFICATION DIVISION.
       CONTRACT-ID. NLT.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WS.
          05 WS-A   PIC S9(18) USAGE COMP-5 VALUE 0.
          05 WS-B   PIC S9(18) USAGE COMP-5 VALUE 10.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 D-TRANSACTION.
          10 FILLER PIC X(1).
       05 D-REDEEMER.
          10 R-VAL  PIC S9(18) USAGE COMP-5.
       05 SCRIPT-INFO.
       10 D-DATUM.
          15 FILLER PIC X(1).
       PROCEDURE DIVISION.
       MAIN.
%s
           ACCEPT.
       END CONTRACT NLT.
|} body

let test_neg_lit_in_move _ =
  (* MOVE -3 TO X — the canonical failing case before c8edb71. *)
  assert_parses (neg_lit_contract "           MOVE -3 TO WS-A.")

let test_neg_lit_in_compute_rhs _ =
  (* COMPUTE = -5 *)
  assert_parses (neg_lit_contract "           COMPUTE WS-A = -5.")

let test_neg_lit_in_comparison _ =
  (* IF X = -1 — neg literal on the RHS of a comparison. *)
  assert_parses (neg_lit_contract
    "           IF R-VAL IS NOT EQUAL TO -1\n\
    \              REJECT BECAUSE \"x\"\n\
    \           END-IF.")

let test_binary_minus_adjacent_digits _ =
  (* (WS-B)-5 — push-back path: after RPAREN the `-` must be binary,
     not consumed as part of a negative literal. *)
  assert_parses (neg_lit_contract
    "           COMPUTE WS-A = (WS-B)-5.")

let test_binary_minus_with_neg_literal _ =
  (* (WS-B) - -3 — both forms in one expression. *)
  assert_parses (neg_lit_contract
    "           COMPUTE WS-A = (WS-B)- -3.")

let test_binary_minus_int_literals _ =
  (* 7-3 — INTEGER push-back. The `-3` would be consumed as a
     negative literal if prev_emitted_token tracking were wrong,
     turning the expression into "7 -3" (two adjacent operands)
     and failing to parse. *)
  assert_parses (neg_lit_contract
    "           COMPUTE WS-A = 7-3.")

let test_neg_lit_in_arith_expression _ =
  (* -2 * 5 — neg literal at the start of an arithmetic expression. *)
  assert_parses (neg_lit_contract
    "           COMPUTE WS-A = -2 * 5.")

let test_neg_lit_then_binary_subtraction _ =
  (* -2 -3 (space separating) — neg lit consumed first, then bare
     MINUS, then another INT. Parses as `-2 - 3`. *)
  assert_parses (neg_lit_contract
    "           COMPUTE WS-A = -2 -3.")

let test_current_policy_data_field_unsupported _ =
  assert_parse_fails {|
IDENTIFICATION DIVISION.
CONTRACT-ID. blaster-current-policy-data-field-negative.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 FILLER PIC X(1).
05 SPEND-REDEEMER.
   10 EXPECTED-DATA USAGE DATA.
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

VERIFICATION DIVISION.
BLASTER SECTION.
THEOREM BAD-CURRENT-REDEEMER-FIELD.
   FOR SPENDING.
   IF SCRIPT ACCEPTS
      THEN CURRENT-POLICY-ID DATA-FIELD 0 EQUAL TO EXPECTED-DATA OF SPEND-REDEEMER.
END-THEOREM.

PROCEDURE DIVISION.
    MAIN.
        ACCEPT.
END CONTRACT blaster-current-policy-data-field-negative.
|}

let test_inputs_at_script_asset_metric_rejected _ =
  assert_parse_fails
    ~msg:"Expected input asset theorem predicate to reject ASSET-COUNT"
{|
IDENTIFICATION DIVISION.
CONTRACT-ID. bad-input-script-asset-metric.
SCRIPT-PURPOSE. SPENDING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-SCRIPT-CONTROL.
    SELECT ACCOUNT-SCRIPT ASSIGN TO
        SCRIPT-HASH "abcdefabcdefabcdefabcdefabcdefabcdefabcdefabcdefabcdef34".
DATA DIVISION.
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
    ACCEPT.
VERIFICATION DIVISION.
BLASTER SECTION.
THEOREM BAD-INPUT-ASSET-METRIC.
   FOR SPENDING.
   ASSUME VALID LEDGER CONTEXT.
   IF SCRIPT ACCEPTS
      THEN INPUTS AT SCRIPT-HASH ACCOUNT-SCRIPT
           CONTAINING ASSET "" "" ASSET-COUNT 1.
END-THEOREM.
END CONTRACT bad-input-script-asset-metric.
|}

let test_current_spending_utxo_ordering_rejected _ =
  assert_compile_fails
    ~msg:"Expected CURRENT-SPENDING-UTXO ordering comparison to fail"
{|
IDENTIFICATION DIVISION.
CONTRACT-ID. bad-current-spending-utxo-order.
SCRIPT-PURPOSE. SPENDING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-INPUT-CONTROL.
    SELECT EXPECTED-UTXO ASSIGN TO
        UTXO-REFERENCE
        "111122223333444455556666777788889999aaaabbbbccccddddeeeeffff0000#1".
DATA DIVISION.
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
    IF CURRENT-SPENDING-UTXO IS LESS THAN EXPECTED-UTXO
       ACCEPT
    ELSE
       REJECT BECAUSE "wrong spending utxo"
    END-IF.
END CONTRACT bad-current-spending-utxo-order.
|}

(* DEF-F-07: `cabol blueprint` now gates on the structural UPLC
   validator (pre- and post-optimization), mirroring run_command. The
   gate's validation path is
   [Cabol_uplc.Structural_validator.validate_program_structure]; this
   test drives it on a hand-built structurally-invalid UPLC program and
   pins the exact decision blueprint_command and run_command exit 1 on
   ([errors <> []], i.e. SevError — warnings never fail the gate).
   There is deliberately no CLI-level fail-before test here: see the
   recorded justification at blueprint_command's DEF-F-07 comment in
   src/cabol.ml (a legal source cannot reach the gate without a live
   codegen/optimizer bug, and the CLI wrapper is not linkable from test
   stanzas). *)
let test_blueprint_validation_path_rejects_invalid_uplc _ =
  let open Cabol_uplc.Uplc_ast in
  let open Cabol_uplc.Structural_validator in
  (* Λk. ghost_42 — the body references an unbound name; FreeVariable
     is classified SevError, the class the blueprint/run gates exit on. *)
  let invalid =
    mk_program (Lambda (Name ("k_1", 1), Var (Name ("ghost_42", 42))))
  in
  let result = validate_program_structure invalid in
  assert_bool
    "free-variable program must yield SevError issues, not pass"
    (result.errors <> []);
  assert_bool
    "the reported error must be the unbound ghost_42"
    (List.exists
       (function
         | FreeVariable name -> name = Name ("ghost_42", 42)
         | _ -> false)
       result.errors);
  (* A term with no SevError issue must pass the gate: Λk. Error has no
     free variables (its unused binder is a Warning — warnings do not
     fail blueprint/run). *)
  let clean = mk_program (Lambda (Name ("k_1", 1), Error)) in
  let result = validate_program_structure clean in
  assert_bool "warning-only term must carry no SevError issues"
    (result.errors = [])

let suite =
  "Negative Tests" >::: [
    (* Parse error tests *)
    "missing IDENTIFICATION DIVISION" >:: test_missing_identification_division;
    "missing END CONTRACT" >:: test_missing_end_contract;
    "missing PROCEDURE DIVISION" >:: test_missing_procedure_division;
    "missing period after CONTRACT-ID" >:: test_missing_period_after_contract_id;
    "unterminated string literal" >:: test_unterminated_string;
    "invalid level number" >:: test_invalid_level_number;
    "group item without PIC is valid" >:: test_missing_pic_clause;
    "unmatched END-IF" >:: test_unmatched_end_if;
    "END-ADD without ON SIZE ERROR" >:: test_end_add_without_on_size_error;
    "duplicate CONTRACT-ID" >:: test_duplicate_contract_id;
    (* CPS/compilation tests *)
    "PERFORM undefined paragraph" >:: test_undefined_perform_target;
    "COMPUTE with undefined var" >:: test_compute_with_undefined_var;
    "read-input-datum-field-data literal index required" >::
      test_read_input_datum_field_data_requires_literal_index;
    "read-output-datum-field-data literal index required" >::
      test_read_output_datum_field_data_requires_literal_index;
    "read-reference-input-datum-field-data literal index required" >::
      test_read_reference_input_datum_field_data_requires_literal_index;
    "data-equals requires two operands" >::
      test_data_equals_requires_two_operands;
    (* Valid edge cases *)
    "empty WORKING-STORAGE" >:: test_empty_working_storage;
    "minimal contract" >:: test_minimal_contract;
    "ON SIZE ERROR both clauses" >:: test_on_size_error_both_clauses;
    "ON SIZE ERROR only" >:: test_on_size_error_only;
    "NOT ON SIZE ERROR only" >:: test_not_on_size_error_only;
    "nested ON SIZE ERROR" >:: test_nested_on_size_error;
    "EVALUATE with THRU" >:: test_evaluate_with_thru;
    (* Token-stream verification — strongest guard against
       regressions in the `-` lex rule. *)
    "lex: COMPUTE X = -5 → INT(-5)"          >:: test_lex_neg_literal_after_compute_eq;
    "lex: MOVE -3 TO X → INT(-3)"            >:: test_lex_neg_literal_after_move;
    "lex: IF ... TO -1 → INT(-1)"            >:: test_lex_neg_literal_after_comparison;
    "lex: 1_000_000 → INT(1000000)"          >:: test_lex_integer_separators;
    "lex: -1_000_000 → INT(-1000000)"        >:: test_lex_negative_integer_separators;
    "lex: 7-3 → INT MINUS INT (push-back)"   >:: test_lex_binary_minus_int_int;
    "lex: (Y)-5 → RP MINUS INT (push-back)"  >:: test_lex_binary_minus_rparen_int;
    "lex: (Y) - -3 → RP MINUS INT(-3)"       >:: test_lex_binary_minus_with_neg_literal;
    "lex: -2 * 5 → INT(-2) MUL INT"          >:: test_lex_neg_literal_in_arith;
    "lex: - 1 (space) → MINUS INT"           >:: test_lex_minus_with_space_after;
    "lex: -X (no digit) → MINUS ID"          >:: test_lex_minus_letter;
    (* Grammar-level signed-literal acceptance tests *)
    "neg literal: MOVE -3 TO X"             >:: test_neg_lit_in_move;
    "neg literal: COMPUTE = -5"             >:: test_neg_lit_in_compute_rhs;
    "neg literal: IF X = -1"                >:: test_neg_lit_in_comparison;
    "binary minus: (WS-B)-5"                >:: test_binary_minus_adjacent_digits;
    "binary minus + neg: (WS-B)- -3"        >:: test_binary_minus_with_neg_literal;
    "binary minus int literals: 7-3"        >:: test_binary_minus_int_literals;
    "neg literal in arith: -2 * 5"          >:: test_neg_lit_in_arith_expression;
    "neg literal then binary minus: -2 -3"  >:: test_neg_lit_then_binary_subtraction;
    "bad numeric separator rejected"        >:: test_bad_numeric_separator_rejected;
    "unknown unit usage rejected"           >:: test_unknown_unit_usage_rejected;
    "ASSERT BECAUSE requires string"        >:: test_assert_because_requires_string;
    "helper FUNCTION arity rejected"        >:: test_function_helper_arity_rejected;
    "SERIALISE-DATA arity rejected"         >:: test_serialise_data_function_arity_rejected;
    "LESS-THAN-EQUALS-BYTESTRING arity rejected" >::
      test_less_than_equals_bytestring_function_arity_rejected;
    "APPEND-BYTES alias arity rejected" >::
      test_append_bytes_function_alias_arity_rejected;
    "integer arithmetic FUNCTION arity rejected" >::
      test_integer_arithmetic_function_arity_rejected;
    "integer comparison FUNCTION arity rejected" >::
      test_integer_comparison_function_arity_rejected;
    "tx-valid endpoint FUNCTION arity rejected" >::
      test_tx_valid_endpoint_function_arity_rejected;
    "data wrapper FUNCTION arity rejected" >::
      test_data_wrapper_function_arity_rejected;
    "data equality FUNCTION arity rejected" >::
      test_data_equality_function_arity_rejected;
    "count signatures FUNCTION arity rejected" >::
      test_count_signatures_in_function_arity_rejected;
    "threshold WHERE length rejected"       >:: test_threshold_where_length_rejected;
    "continuing COUNT requires operand"     >:: test_continuing_count_requires_operand;
    "matching ignored binder syntax"        >:: test_matching_ignore_binder_no_trailing_comma;
    "datum REPLACING identity shorthand"   >:: test_datum_replacing_identity_shorthand;
    "datum constr surface removed"          >:: test_datum_constr_surface_removed;
    "continuing datum constr surface removed" >:: test_continuing_datum_constr_surface_removed;
    "datum REPLACING unknown field"         >:: test_datum_replacing_unknown_field_rejected;
    "reference input datum filter syntax"   >:: test_reference_input_datum_filter_requires_equal_to;
    "reference input unknown script hash binding" >:: test_reference_input_unknown_script_hash_binding_rejected;
    "current policy data-field unsupported" >:: test_current_policy_data_field_unsupported;
    "input script asset metric rejected" >::
      test_inputs_at_script_asset_metric_rejected;
    "current spending utxo ordering rejected" >::
      test_current_spending_utxo_ordering_rejected;
    "blueprint validation path rejects invalid UPLC (DEF-F-07)" >::
      test_blueprint_validation_path_rejects_invalid_uplc;
  ]

let () =
  run_test_tt_main suite
