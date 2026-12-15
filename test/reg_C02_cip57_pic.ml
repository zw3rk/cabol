(** reg_C02 — packet DEF-C-02: the CIP-57 blueprint classified
    [PIC X(29)] as "integer".

    Original repro: [Cip57.primitive_schema] checked [pic_is_digit]
    (contains '9') before [pic_is_alpha] (contains 'X'), so the
    repeat-count digit of a parenthesised size — the "29" in "X(29)" —
    won and the datum field was emitted as {"dataType":"integer"}.
    The sibling [Type_checker.classify_pic] checks X/A first and was
    already correct.

    + X-pictures (including X(29)) map to "bytes" at both
      [primitive_schema] and [entry_schema] (blueprint) level;
    + numeric pictures 9(29) / S9(4) / 999 stay "integer";
    + A-pictures map to "bytes". *)

open OUnit2
open Cabol_common
open Cabol_common.Ast

let data_type_of_json json =
  let rec find fields =
    match fields with
    | [] -> None
    | ("dataType", Cip57.J_str dt) :: _ -> Some dt
    | _ :: rest -> find rest
  in
  match json with
  | Cip57.J_obj fields -> find fields
  | _ -> None

let assert_data_type ~context pic expected =
  match data_type_of_json (Cip57.primitive_schema pic) with
  | Some dt when dt = expected -> ()
  | other ->
      assert_failure
        (Printf.sprintf "%s: PIC %s expected dataType %s, got %s" context pic
           expected
           (match other with Some s -> s | None -> "<none>"))

let pic_entry pic name =
  {
    node =
      DataDescription
        {
          level = Level05;
          name;
          picture = Some pic;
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
        };
    loc =
      {
        filename = "reg-c02.cabol";
        line_start = 1;
        line_end = 1;
        col_start = 0;
        col_end = 0;
      };
  }

let test_x29_is_bytes _ = assert_data_type ~context:"primitive" "X(29)" "bytes"

let test_numeric_stays_integer _ =
  assert_data_type ~context:"primitive" "9(29)" "integer";
  assert_data_type ~context:"primitive" "S9(4)" "integer";
  assert_data_type ~context:"primitive" "999" "integer"

let test_a_picture_is_bytes _ =
  assert_data_type ~context:"primitive" "A(10)" "bytes";
  assert_data_type ~context:"primitive" "X" "bytes"

let test_entry_schema_x29_is_bytes _ =
  let json = Cip57.entry_schema (pic_entry "X(29)" "PAYEE") in
  match data_type_of_json json with
  | Some "bytes" -> ()
  | other ->
      assert_failure
        (Printf.sprintf "entry_schema X(29) expected bytes, got %s"
           (match other with Some s -> s | None -> "<none>"))

let test_entry_schema_9_stays_integer _ =
  let json = Cip57.entry_schema (pic_entry "9(29)" "AMOUNT") in
  match data_type_of_json json with
  | Some "integer" -> ()
  | other ->
      assert_failure
        (Printf.sprintf "entry_schema 9(29) expected integer, got %s"
           (match other with Some s -> s | None -> "<none>"))

let () =
  run_test_tt_main
    ("reg-c02-cip57-pic-category"
    >::: [
           "X(29) is bytes" >:: test_x29_is_bytes;
           "numeric pictures stay integer" >:: test_numeric_stays_integer;
           "A/X pictures are bytes" >:: test_a_picture_is_bytes;
           "entry_schema X(29) is bytes" >:: test_entry_schema_x29_is_bytes;
           "entry_schema 9(29) stays integer"
           >:: test_entry_schema_9_stays_integer;
         ])
