(** reg_M5 — 2026-09-12 review M5.

    Original repro: [validate_statement]'s catch-all skipped every
    statement nested inside EVALUATE / EVALUATE MATCHING / PERFORM
    VARYING MAP / SEARCH and the ADD/SUBTRACT size-error handlers, so
    STMT-level violations (e.g. STMT001 MOVE to a literal) inside those
    containers were never reported.

    + a MOVE-to-literal inside EVALUATE and inside an ADD size-error
      handler is reported with its code;
    − well-formed equivalents stay clean;
    R the original repro shapes. *)

open OUnit2

let contains haystack needle =
  let n = String.length needle in
  let rec loop i =
    i + n <= String.length haystack
    && (String.sub haystack i n = needle || loop (i + 1))
  in
  n = 0 || loop 0

let parse prog =
  match Cabol_parser.Parse.parse_string ~filename:"reg-m5.cabol" prog with
  | Ok p -> p
  | Error e -> assert_failure ("parse: " ^ Cabol_parser.Parse.format_error e)

let validate_program prog =
  match Cabol_validation.Validator.validate_program (parse prog) with
  | Cabol_validation.Validator.Valid -> []
  | Cabol_validation.Validator.Invalid errors ->
      List.map
        (fun (e : Cabol_validation.Validator.validation_error) ->
          e.code ^ ":" ^ e.message)
        errors

let header = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. reg-m5.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-N PIC 9 VALUE 1.
01 WS-M PIC 9 VALUE 2.
01 WS-MAP MAP-OF BYTESTRING TO INTEGER.
88 WS-FLAG VALUE "Y".
|}

let footer = {|
        GO-BACK.

END CONTRACT reg-m5.
|}

let program body = header ^ "\nPROCEDURE DIVISION.\n" ^ body ^ footer

let evaluate_body =
  {|
    MAIN.
        EVALUATE WS-N
            WHEN 1
                MOVE 3 TO "X"
            WHEN OTHER
                DISPLAY WS-N
        END-EVALUATE.
|}

let add_size_error_body =
  {|
    MAIN.
        ADD 1 TO WS-N
            ON SIZE ERROR
                MOVE 3 TO "Y"
            NOT ON SIZE ERROR
                DISPLAY WS-N
        END-ADD.
|}

let perform_map_body =
  {|
    MAIN.
        PERFORM VARYING WS-K, WS-V IN WS-MAP
            MOVE "A" TO "W"
        END-PERFORM.
|}

let clean_body =
  {|
    MAIN.
        EVALUATE WS-N
            WHEN 1
                MOVE 3 TO WS-M
            WHEN OTHER
                DISPLAY WS-N
        END-EVALUATE.
        ADD 1 TO WS-N
            ON SIZE ERROR
                MOVE 3 TO WS-M
            NOT ON SIZE ERROR
                DISPLAY WS-N
        END-ADD.
|}

let check body needle =
  let diags = validate_program (program body) in
  assert_bool
    (Printf.sprintf "expected %s in [%s]" needle
       (String.concat ";" diags))
    (List.exists (fun d -> contains d needle) diags)

let test_evaluate_move_to_literal_reported _ =
  check evaluate_body "STMT001"

let test_add_size_error_move_to_literal_reported _ =
  check add_size_error_body "STMT001"

let test_perform_map_move_to_literal_reported _ =
  check perform_map_body "STMT001"

let test_clean_program_has_no_stmt001 _ =
  let diags = validate_program (program clean_body) in
  assert_bool
    (Printf.sprintf "clean program must not carry STMT001, got [%s]"
       (String.concat ";" diags))
    (not (List.exists (fun d -> contains d "STMT001") diags))

let () =
  run_test_tt_main
    ("reg-m5-statement-recursion"
    >::: [
           "EVALUATE body checked" >:: test_evaluate_move_to_literal_reported;
           "ADD size-error body checked"
           >:: test_add_size_error_move_to_literal_reported;
           "PERFORM VARYING IN map body checked"
           >:: test_perform_map_move_to_literal_reported;
           "clean program stays clean" >:: test_clean_program_has_no_stmt001;
         ])
