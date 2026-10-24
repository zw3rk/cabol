(** reg_H1_redefines_base_offset — 2026-09-12 review H1.

    Original repro: a REDEFINES entry was stamped at relative offset = base
    length instead of the base field's offset, so a full-width REDEFINES
    extracted [n / 10^8] — silently wrong digits. Redefining fields must
    overlay at the base offset (relative 0). *)

open OUnit2

let parse source =
  match Cabol_parser.Parse.parse_string ~filename:"reg-h1.cabol" source with
  | Ok prog -> prog
  | Error err ->
      assert_failure ("parse: " ^ Cabol_parser.Parse.format_error err)

let redefines_source =
  {|
IDENTIFICATION DIVISION.
CONTRACT-ID. review-redefines.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 DATE-FULL PIC 9(8) VALUE 20241231.
01 YEAR REDEFINES DATE-FULL PIC 9(4).
01 DATE-COPY REDEFINES DATE-FULL PIC 9(8).

PROCEDURE DIVISION.
    MAIN.
        DISPLAY YEAR.
        DISPLAY DATE-COPY.
        GO-BACK.

END CONTRACT review-redefines.
|}

let test_h1_redefines_at_base_offset _ =
  let prog = parse redefines_source in
  let field_map =
    Cabol_common.Redefines_utils.build_field_map prog.data.node.working_storage
  in
  let redef_map = Cabol_common.Redefines_utils.build_redefines_map field_map in
  let year_off =
    match List.assoc_opt "YEAR" redef_map with
    | Some (_, info) -> info.Cabol_common.Redefines_types.offset
    | None -> assert_failure "YEAR missing from redefines map"
  in
  let copy_off =
    match List.assoc_opt "DATE-COPY" redef_map with
    | Some (_, info) -> info.Cabol_common.Redefines_types.offset
    | None -> assert_failure "DATE-COPY missing from redefines map"
  in
  assert_equal ~msg:"YEAR overlays DATE-FULL at relative offset 0, not 8"
    0 year_off;
  assert_equal ~msg:"full-width DATE-COPY overlays at relative offset 0"
    0 copy_off

let () =
  run_test_tt_main
    ("reg-h1-redefines-base-offset"
    >::: [ "H1 REDEFINES at base offset" >:: test_h1_redefines_at_base_offset ])
