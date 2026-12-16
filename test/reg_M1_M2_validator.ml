(** reg_M1_M2 — 2026-09-12 review M1 + M2.

    M1 repro: a PIC-less elementary item (no special usage, no
    subordinates) was classified [Group] because both arms of the
    conditional were [Group]; the classifier must return
    [Alphanumeric] so MOVE/arith checking sees a scalar.

    M2 repro: DATA001-008 checked only the level-01 entries — nested
    05/10 subordinates were never validated, so e.g. a self-REDEFINES
    at level 10 or an empty 88 value inside a group sailed through.
    The validator now walks subordinates.

    + PIC-less elementary classifies Alphanumeric; nested violations
      are reported;
    − nested GROUP items (legitimately PIC-less) do NOT produce
      DATA005 false positives;
    R the original repros. *)

open OUnit2

let contains haystack needle =
  let n = String.length needle in
  let rec loop i =
    i + n <= String.length haystack
    && (String.sub haystack i n = needle || loop (i + 1))
  in
  n = 0 || loop 0

let test_m1_picless_elementary_is_alphanumeric _ =
  let desc : Cabol_common.Ast.data_description =
    {
      level = Cabol_common.Ast.Level05;
      name = "WS-ITEM";
      picture = None;
      usage = None;
      occurs = None;
      value = None;
      redefines = None;
      field_index = None;
      map_of = None;
      tag = None;
      optional_item = false;
      declared_type = None;
      occurs_dynamic = false;
      occurs_depending = None;
      subordinates = [];
    }
  in
  match Cabol_validation.Type_checker.classify_data_desc desc with
  | Cabol_validation.Type_checker.Alphanumeric -> ()
  | (other : Cabol_validation.Type_checker.field_type) ->
      assert_failure
        (Printf.sprintf
           "M1: PIC-less elementary must classify Alphanumeric, got %s"
           (match other with
            | Cabol_validation.Type_checker.Numeric -> "Numeric"
            | Cabol_validation.Type_checker.RawData -> "RawData"
            | Cabol_validation.Type_checker.Condition -> "Condition"
            | Cabol_validation.Type_checker.Alphanumeric -> "Alphanumeric"
            | Cabol_validation.Type_checker.Group -> "Group"))

let parse prog =
  match Cabol_parser.Parse.parse_string ~filename:"reg-m1m2.cabol" prog with
  | Ok p -> p
  | Error e -> assert_failure ("parse: " ^ Cabol_parser.Parse.format_error e)

let validate_program prog =
  match Cabol_validation.Validator.validate_program (parse prog) with
  | Cabol_validation.Validator.Valid -> []
  | Cabol_validation.Validator.Invalid errors ->
      List.map
        (fun (e : Cabol_validation.Validator.validation_error) ->
          e.code ^ "@" ^ string_of_int e.location.Cabol_common.Ast.line_start
          ^ ":" ^ e.message)
        errors

let m2_nested_violation_source =
  {|
IDENTIFICATION DIVISION.
CONTRACT-ID. reg-m2.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-OUTER.
   05 WS-INNER.
      10 WS-SELF REDEFINES WS-SELF PIC X(2).
   05 WS-COND-88 PIC X VALUE "N".
   88 WS-EMPTY-88 VALUE "".

PROCEDURE DIVISION.
    MAIN.
        GO-BACK.

END CONTRACT reg-m2.
|}

let m1_source =
  {|
IDENTIFICATION DIVISION.
CONTRACT-ID. reg-m1.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-GROUP.
   05 WS-SCALAR PIC 9(4) VALUE 7.

PROCEDURE DIVISION.
    MAIN.
        MOVE 3 TO WS-SCALAR.
        GO-BACK.

END CONTRACT reg-m1.
|}

let test_m2_nested_self_redefines_reported _ =
  let diags = validate_program m2_nested_violation_source in
  assert_bool
    (Printf.sprintf
       "M2: nested DATA006 (self-REDEFINES at level 10) must be reported, got [%s]"
       (String.concat ";" diags))
    (List.exists (fun d -> contains d "DATA006") diags)

let test_m2_nested_condition_violations_reported _ =
  let diags = validate_program m2_nested_violation_source in
  assert_bool
    (Printf.sprintf
       "M2: nested DATA007 (empty 88 value inside a group) must be reported, got [%s]"
       (String.concat ";" diags))
    (List.exists (fun d -> contains d "DATA007") diags)

let test_m2_no_data005_false_positive_on_nested_group _ =
  let diags = validate_program m1_source in
  assert_bool
    (Printf.sprintf
       "M2: nested group shapes must not trigger DATA005, got [%s]"
       (String.concat ";" diags))
    (not (List.exists (fun d -> contains d "DATA005") diags))

let () =
  run_test_tt_main
    ("reg-m1-m2-validator-recursion"
    >::: [
           "M1: PIC-less elementary is Alphanumeric"
           >:: test_m1_picless_elementary_is_alphanumeric;
           "M2: nested self-REDEFINES reported"
           >:: test_m2_nested_self_redefines_reported;
           "M2: nested empty-88 reported"
           >:: test_m2_nested_condition_violations_reported;
           "M2: no DATA005 false positive on nested groups"
           >:: test_m2_no_data005_false_positive_on_nested_group;
         ])
