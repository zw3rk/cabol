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

(* Helper: assert that parsing succeeds *)
let assert_parses code =
  match Parse.parse_string ~filename:"test.cabol" code with
  | Ok _ -> ()
  | Error err ->
      assert_failure (Printf.sprintf "Unexpected parse error: %s" (Parse.format_error err))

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

DATA DIVISION.
WORKING-STORAGE SECTION.
01 RESULT PIC 9(8).

PROCEDURE DIVISION.
    MAIN.
        COMPUTE RESULT = UNDEFINED-X + 1.
        GO-BACK.
END CONTRACT test.
|}

(* ---- Valid Edge Cases ---- *)

let test_empty_working_storage _ =
  assert_parses {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test.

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

PROCEDURE DIVISION.
    MAIN.
        ACCEPT.
END CONTRACT minimal.
|}

let test_on_size_error_both_clauses _ =
  assert_parses {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test.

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
    (* Valid edge cases *)
    "empty WORKING-STORAGE" >:: test_empty_working_storage;
    "minimal contract" >:: test_minimal_contract;
    "ON SIZE ERROR both clauses" >:: test_on_size_error_both_clauses;
    "ON SIZE ERROR only" >:: test_on_size_error_only;
    "NOT ON SIZE ERROR only" >:: test_not_on_size_error_only;
    "nested ON SIZE ERROR" >:: test_nested_on_size_error;
    "EVALUATE with THRU" >:: test_evaluate_with_thru;
  ]

let () =
  run_test_tt_main suite
