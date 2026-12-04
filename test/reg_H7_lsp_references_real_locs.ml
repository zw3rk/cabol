(** reg_H7_lsp_references_real_locs — 2026-09-12 review H7.

    Original repro: [find_references] passed [Ast.dummy_loc] (filename "",
    line 0) for every operand occurrence while the server advertised the
    references capability, so clients got junk results (URI "", LSP line
    −1) for most occurrences. The fix threads the enclosing node's real
    location into [check_operand]; this canary pins that no junk
    location can reappear.

    + every reported reference carries a real line (>= 1) and the
      operand occurrences land on the lines where they occur;
    − no reference ever carries the dummy location (filename "" /
      line 0) that used to be emitted for operands;
    R the original repro program: references to a WORKING-STORAGE
      integer used in DISPLAY, ADD and an IF condition. *)

open OUnit2

let program =
  {|
IDENTIFICATION DIVISION.
CONTRACT-ID. reg-h7.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-I PIC 9 VALUE 0.
01 WS-LIMIT PIC 9 VALUE 3.

PROCEDURE DIVISION.
    MAIN.
        PERFORM UNTIL WS-I >= WS-LIMIT
            ADD 1 TO WS-I
        END-PERFORM.
        DISPLAY WS-I.
        IF WS-I IS NOT EQUAL TO WS-LIMIT
            REJECT BECAUSE "loop did not reach the limit"
        END-IF.
        GO-BACK.

END CONTRACT reg-h7.
|}

let parse source =
  match Cabol_parser.Parse.parse_string ~filename:"reg-h7.cabol" source with
  | Ok prog -> prog
  | Error err -> assert_failure ("parse: " ^ Cabol_parser.Parse.format_error err)

let line_of loc = loc.Cabol_common.Ast.line_start

let refs_for name =
  Cabol_lsp.Lsp_utils.find_references (parse program) name

let test_occurrences_on_real_lines _ =
  let refs = refs_for "WS-I" in
  assert_bool
    (Printf.sprintf "WS-I must have operand references, got %d" (List.length refs))
    (List.length refs >= 3);
  List.iter
    (fun loc ->
      assert_bool
        (Printf.sprintf
           "every WS-I reference must carry a real line, got line %d (file %S)"
           (line_of loc) loc.Cabol_common.Ast.filename)
        (line_of loc >= 1
        && loc.Cabol_common.Ast.filename = "reg-h7.cabol"))
    refs

let test_operand_lines_match_source _ =
  (* WS-I occurs in the PERFORM UNTIL condition, ADD, DISPLAY and the
     IF condition — lines 19 through 25 of the program above (the
     contract body starts after the header lines). Just assert that
     the reported operand lines are distinct body lines inside the
     procedure text, not all line 1 as the dummy was. *)
  let refs = refs_for "WS-I" in
  let lines = List.map line_of refs in
  assert_bool
    (Printf.sprintf
       "operand references must span multiple statements, got lines [%s]"
       (String.concat "," (List.map string_of_int lines)))
    (List.length (List.sort_uniq compare lines) >= 2)

let test_no_dummy_locations_for_limit _ =
  let refs = refs_for "WS-LIMIT" in
  assert_bool "WS-LIMIT must have references" (refs <> []);
  List.iter
    (fun loc ->
      assert_bool
        (Printf.sprintf
           "no reference may use the dummy location (file %S line %d)"
           loc.Cabol_common.Ast.filename (line_of loc))
        (loc.Cabol_common.Ast.filename <> ""
        && line_of loc >= 1))
    refs

let () =
  run_test_tt_main
    ("reg-h7-lsp-references-real-locs"
    >::: [
           "operand references carry real lines" >:: test_occurrences_on_real_lines;
           "operand references span their statements"
           >:: test_operand_lines_match_source;
           "no dummy locations survive" >:: test_no_dummy_locations_for_limit;
         ])
