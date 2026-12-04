(** reg_C04 — packet DEF-C-04: the [iter_statement] and
    [statement_has_midnight_only] walkers skipped SEARCH bodies and
    size-error handler lists.

    Original repro: [validate_statement] had covered these containers
    since M5, but the two other walkers did not:

    - TARGET004 (Cardano-only statements under CARDANO-UPLC-V3 — inverse
      direction) used [statement_has_midnight_only], which skipped
      SEARCH WHEN/AT END bodies and ADD ON SIZE ERROR handlers, so a
      Midnight-only DISCLOSE there escaped the check;
    - TARGET013 (Cardano-only statements under MIDNIGHT-ZKIR-V1) used
      [iter_statement] via [iter_procedure_statements], which skipped
      SEARCH bodies entirely.

    + a MOVE WITH DISCLOSURE inside a SEARCH WHEN arm raises TARGET004;
    + a MOVE WITH DISCLOSURE inside an ADD ON SIZE ERROR handler raises
      TARGET004;
    + a REJECT inside a SEARCH body under MIDNIGHT-ZKIR-V1 raises
      TARGET013;
    − clean equivalents raise neither. *)

open OUnit2

let contains haystack needle =
  let n = String.length needle in
  let rec loop i =
    i + n <= String.length haystack
    && (String.sub haystack i n = needle || loop (i + 1))
  in
  n = 0 || loop 0

let parse prog =
  match Cabol_parser.Parse.parse_string ~filename:"reg-c04.cabol" prog with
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

let check_has_code prog code =
  let diags = validate_program prog in
  assert_bool
    (Printf.sprintf "expected %s in [%s]" code (String.concat ";" diags))
    (List.exists (fun d -> contains d code) diags)

let check_no_code prog code =
  let diags = validate_program prog in
  assert_bool
    (Printf.sprintf "expected no %s in [%s]" code (String.concat ";" diags))
    (not (List.exists (fun d -> contains d code) diags))

let cardano_header = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. reg-c04-cardano.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-TABLE.
   05 WS-ITEM OCCURS 3 TIMES INDEXED BY WS-IDX.
      15 WS-KEY PIC 9(2).
01 WS-VALUE PIC 9(2).
01 WS-AMT PIC 9 VALUE 1.
01 WS-SECRET PIC X(4).
|}

let cardano_footer = {|
        GO-BACK.

END CONTRACT reg-c04-cardano.
|}

let cardano_program body =
  cardano_header ^ "\nPROCEDURE DIVISION.\n" ^ body ^ cardano_footer

let test_disclose_in_search_when_target004 _ =
  check_has_code
    (cardano_program
       {|
    MAIN.
        SEARCH WS-ITEM VARYING WS-IDX
            AT END
                DISPLAY "NOPE"
            WHEN WS-KEY(WS-IDX) = WS-VALUE
                MOVE WS-AMT TO WS-SECRET WITH DISCLOSURE
        END-SEARCH.
|})
    "TARGET004"

let test_disclose_in_size_error_target004 _ =
  check_has_code
    (cardano_program
       {|
    MAIN.
        ADD 1 TO WS-AMT
            ON SIZE ERROR
                MOVE WS-AMT TO WS-SECRET WITH DISCLOSURE
            NOT ON SIZE ERROR
                DISPLAY WS-AMT
        END-ADD.
|})
    "TARGET004"

let test_clean_cardano_program_no_target004 _ =
  check_no_code
    (cardano_program
       {|
    MAIN.
        SEARCH WS-ITEM VARYING WS-IDX
            AT END
                DISPLAY "NOPE"
            WHEN WS-KEY(WS-IDX) = WS-VALUE
                DISPLAY WS-KEY(WS-IDX)
        END-SEARCH.
        ADD 1 TO WS-AMT
            ON SIZE ERROR
                DISPLAY WS-AMT
            NOT ON SIZE ERROR
                DISPLAY WS-AMT
        END-ADD.
|})
    "TARGET004"

let midnight_program body =
  {|
IDENTIFICATION DIVISION.
CONTRACT-ID. reg-c04-midnight.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-TABLE.
   05 WS-ITEM OCCURS 3 TIMES INDEXED BY WS-IDX.
      15 WS-KEY PIC 9(2).

LINKAGE SECTION.
01 RUN-INPUTS.
   05 WS-IN-KEY PIC 9(2).

PROCEDURE DIVISION.
|}
  ^ body
  ^ {|

END CONTRACT reg-c04-midnight.
|}

let test_reject_in_search_target013 _ =
  check_has_code
    (midnight_program
       {|
ENTRY-POINT LOOKUP USING WS-IN-KEY.
    SEARCH WS-ITEM VARYING WS-IDX
        AT END
            REJECT BECAUSE "NO MATCH"
        WHEN WS-KEY(WS-IDX) = WS-IN-KEY
            DISPLAY "FOUND"
    END-SEARCH.
    EXIT-CIRCUIT.
|})
    "TARGET013"

let test_clean_midnight_search_no_target013 _ =
  check_no_code
    (midnight_program
       {|
ENTRY-POINT LOOKUP USING WS-IN-KEY.
    SEARCH WS-ITEM VARYING WS-IDX
        AT END
            DISPLAY "NO MATCH"
        WHEN WS-KEY(WS-IDX) = WS-IN-KEY
            DISPLAY "FOUND"
    END-SEARCH.
    EXIT-CIRCUIT.
|})
    "TARGET013"

let () =
  run_test_tt_main
    ("reg-c04-target-walkers"
    >::: [
           "DISCLOSE in SEARCH WHEN raises TARGET004"
           >:: test_disclose_in_search_when_target004;
           "DISCLOSE in ADD SIZE ERROR raises TARGET004"
           >:: test_disclose_in_size_error_target004;
           "clean Cardano program has no TARGET004"
           >:: test_clean_cardano_program_no_target004;
           "REJECT in SEARCH raises TARGET013 under Midnight"
           >:: test_reject_in_search_target013;
           "clean Midnight SEARCH has no TARGET013"
           >:: test_clean_midnight_search_no_target013;
         ])
