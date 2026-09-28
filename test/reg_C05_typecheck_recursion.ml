(** reg_C05 — packet DEF-C-05: the core type checker skipped
    PERFORM VARYING (map) bodies, EVALUATE MATCHING arms, and SEARCH
    clauses.

    Original repro: [Type_checker.check_statement] recursed into plain
    EVALUATE and PERFORM VARYING/UNTIL bodies but had no case for
    [PerformVaryingMap], [EvaluateMatchingStmt], or [SearchStmt], so a
    type mismatch inside those containers never surfaced — and the
    require_type_safe CLI routes (cabol.ml) exit 1 on any TYPE warning,
    making the skip compile-fatal for those programs.

    + a COMPUTE into an alphanumeric destination inside a
      PERFORM VARYING IN MAP body raises TYPE005;
    + the same inside an EVALUATE MATCHING arm raises TYPE005;
    + the same inside a SEARCH WHEN arm raises TYPE005;
    − the clean equivalents raise no TYPE005. *)

open OUnit2

let contains haystack needle =
  let n = String.length needle in
  let rec loop i =
    i + n <= String.length haystack
    && (String.sub haystack i n = needle || loop (i + 1))
  in
  n = 0 || loop 0

let parse prog =
  match Cabol_parser.Parse.parse_string ~filename:"reg-c05.cabol" prog with
  | Ok p -> p
  | Error e -> assert_failure ("parse: " ^ Cabol_parser.Parse.format_error e)

let type_warnings prog =
  Cabol_validation.Type_checker.check_program (parse prog)
  |> List.map (fun (w : Cabol_validation.Type_checker.warning) ->
         w.w_code ^ ":" ^ w.w_message)

let header = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. reg-c05.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-NUM MAP-OF BYTESTRING TO INTEGER.
01 WS-K PIC X(4).
01 WS-V PIC 9 VALUE 1.
01 WS-DATUM PIC X(8).
01 WS-TXT PIC X(3).
01 WS-TABLE.
   05 WS-ITEM OCCURS 3 TIMES INDEXED BY WS-IDX.
      15 WS-KEY PIC 9(2).
01 WS-LOOKUP PIC 9(2).
|}

let footer = {|
        GO-BACK.

END CONTRACT reg-c05.
|}

let program body = header ^ "\nPROCEDURE DIVISION.\n" ^ body ^ footer

let check_has_warning body code =
  let warnings = type_warnings (program body) in
  assert_bool
    (Printf.sprintf "expected %s in [%s]" code (String.concat ";" warnings))
    (List.exists (fun w -> contains w code) warnings)

let check_no_warning body code =
  let warnings = type_warnings (program body) in
  assert_bool
    (Printf.sprintf "expected no %s in [%s]" code
       (String.concat ";" warnings))
    (not (List.exists (fun w -> contains w code) warnings))

(* A COMPUTE into WS-TXT (PIC X(3), alphanumeric) is the TYPE005 shape. *)
let bad_compute = "COMPUTE WS-TXT = 1"
let good_move = "MOVE 1 TO WS-V"

let test_perform_map_body_checked _ =
  check_has_warning
    (Printf.sprintf
          {|
    MAIN.
        PERFORM VARYING WS-K, WS-V IN WS-NUM
            %s
        END-PERFORM.
|}
          bad_compute)
    "TYPE005"

let test_evaluate_matching_arm_checked _ =
  check_has_warning
    (Printf.sprintf
          {|
    MAIN.
        EVALUATE MATCHING WS-DATUM
            WHEN CONSTR 0 (WS-K)
                %s
            WHEN OTHER
                %s
        END-EVALUATE.
|}
          bad_compute good_move)
    "TYPE005"

let test_search_when_checked _ =
  check_has_warning
    (Printf.sprintf
          {|
    MAIN.
        SEARCH WS-ITEM VARYING WS-IDX
            AT END
                %s
            WHEN WS-KEY(WS-IDX) = WS-LOOKUP
                %s
        END-SEARCH.
|}
          good_move bad_compute)
    "TYPE005"

let test_clean_bodies_no_type005 _ =
  check_no_warning
    {|
    MAIN.
        PERFORM VARYING WS-K, WS-V IN WS-NUM
            MOVE 1 TO WS-V
        END-PERFORM.
        EVALUATE MATCHING WS-DATUM
            WHEN CONSTR 0 (WS-K)
                MOVE 1 TO WS-V
            WHEN OTHER
                MOVE 2 TO WS-V
        END-EVALUATE.
        SEARCH WS-ITEM VARYING WS-IDX
            AT END
                DISPLAY "NOPE"
            WHEN WS-KEY(WS-IDX) = WS-LOOKUP
                DISPLAY WS-KEY(WS-IDX)
        END-SEARCH.
|}
    "TYPE005"

let () =
  run_test_tt_main
    ("reg-c05-typecheck-recursion"
    >::: [
           "PERFORM VARYING IN MAP body checked"
           >:: test_perform_map_body_checked;
           "EVALUATE MATCHING arm checked"
           >:: test_evaluate_matching_arm_checked;
           "SEARCH WHEN body checked" >:: test_search_when_checked;
           "clean bodies carry no TYPE005" >:: test_clean_bodies_no_type005;
         ])
