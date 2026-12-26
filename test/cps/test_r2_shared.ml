(** R2 Shared/CPS pinned triggers: [base_tmp] silent capture,
    [TLetCont] validator scope, REDEFINES sibling-after-nested-group,
    PIC CR/DB + overflow widths, arbitrary-precision decimal text. *)

open OUnit2
open Cabol_cps
open Cps_ast

module Ast = Cabol_common.Ast

let loc =
  { Ast.filename = "r2.cps"; line_start = 1; line_end = 1; col_start = 1; col_end = 2 }

let program_of body =
  { name = "r2"; params = [ "r" ]; body; var_encodings = [] }

let has_free_cont k body =
  let res = Cps_validator.validate_program (program_of body) in
  List.exists (function Cps_validator.FreeCont k' -> k' = k | _ -> false) res.errors

(* --- base_tmp: nested-select base must not invent [base_tmp] --- *)

let nested_chain =
  (* r.a -> b, r.a -> c, r.a -> d : >2 consecutive selects on a
     non-variable base (a [TSelect] chain, as [field_resolver]
     emits). The old merge rewrote the base to free [base_tmp]. *)
  TLet
    ( "r",
      TValue (VInt 0),
      TLet
        ( "x1",
          TSelect (TSelect (TVar "r", "a"), "b"),
          TLet
            ( "x2",
              TSelect (TSelect (TVar "r", "a"), "c"),
              TLet
                ( "x3",
                  TSelect (TSelect (TVar "r", "a"), "d"),
                  THalt (TVar "x1") ) )) )

let test_base_tmp_not_invented _ =
  let out = Optimize.optimize_field_accesses nested_chain in
  let fv = Optimize.free_vars_cps out in
  assert_bool "no invented base_tmp free variable"
    (not (Optimize.SSet.mem "base_tmp" fv));
  (* Base "r" is bound by the outer TLet, so the whole term is closed. *)
  assert_bool "term stays closed" (Optimize.SSet.is_empty fv)

let test_var_base_merge_preserved _ =
  let term =
    TLet
      ( "x1",
        TSelect (TVar "r", "a"),
        TLet
          ( "x2",
            TSelect (TVar "r", "b"),
            TLet ("x3", TSelect (TVar "r", "c"), THalt (TVar "x1")) ) )
  in
  let out = Optimize.optimize_field_accesses term in
  assert_bool "var base still merges (no error)"
    (not (Optimize.SSet.mem "base_tmp" (Optimize.free_vars_cps out)))

let test_shadowing_base_not_captured _ =
  (* A collected binder named like the base var shadows it for later
     selects; merging would capture. Output must keep the selects'
     original bases observable via free vars: "r" (outer) only. *)
  let term =
    TLet
      ( "x1",
        TSelect (TVar "r", "a"),
        TLet
          ( "r",
            TSelect (TVar "r", "b"),
            TLet ("x3", TSelect (TVar "r", "c"), THalt (TVar "x1")) ) )
  in
  let out = Optimize.optimize_field_accesses term in
  assert_bool "no base_tmp" 
    (not (Optimize.SSet.mem "base_tmp" (Optimize.free_vars_cps out)))

(* --- TLetCont validator scope (nonrecursive) --- *)

let test_letcont_valid _ =
  let body =
    TLetCont ("k", [ "x" ], THalt (TVar "x"), TContApp ("k", [ TVar "r" ]))
  in
  assert_bool "valid TLetCont has no free cont"
    (not (has_free_cont "k" body))

let test_letcont_self_reference_invalid _ =
  (* Continuation definition referencing its own name with no outer
     binding: nonrecursive scope => free. *)
  let body =
    TLetCont
      ( "k",
        [ "x" ],
        TContApp ("k", [ TVar "x" ]),
        TContApp ("k", [ TVar "r" ]) )
  in
  assert_bool "self-reference in definition is free"
    (has_free_cont "k" body)

let test_letcont_outer_binding_visible _ =
  (* Inner definition referencing the OUTER [k] is valid. *)
  let body =
    TLetCont
      ( "k",
        [ "x" ],
        THalt (TVar "x"),
        TLetCont ("k", [ "y" ], TContApp ("k", [ TVar "y" ]), THalt (TVar "r")) )
  in
  assert_bool "outer k visible in inner definition" (not (has_free_cont "k" body))

(* --- REDEFINES sibling after nested group --- *)

let desc name picture redefines subordinates : Ast.data_description =
  { level = Ast.Level05;
    name;
    picture;
    usage = None;
    occurs = None;
    value = None;
    redefines;
    field_index = None;
    map_of = None;
    tag = None;
    optional_item = false;
    declared_type = None;
    occurs_dynamic = false;
    occurs_depending = None;
    subordinates }

let entry d : Ast.data_entry Ast.node = { node = Ast.DataDescription d; loc }

let test_redefines_sibling_after_group _ =
  (* WS (PIC 9(8)); DATE-REC REDEFINES WS:
       05 SUB-GRP.
          05 YEAR  PIC 9(4).
          05 MONTH PIC 9(2).
       05 TRAILER PIC 9(2).   <- sibling AFTER the nested group
     TRAILER must be registered at offset 6, not dropped. *)
  let year = entry (desc "YEAR" (Some "9(4)") None []) in
  let month = entry (desc "MONTH" (Some "9(2)") None []) in
  let subgrp = entry (desc "SUB-GRP" None None [ year; month ]) in
  let trailer = entry (desc "TRAILER" (Some "9(2)") None []) in
  let daterec =
    entry (desc "DATE-REC" None (Some "WS") [ subgrp; trailer ])
  in
  let ws = entry (desc "WS" (Some "9(8)") None []) in
  let m = Redefines_utils.build_full_redefines_map [ ws; daterec ] in
  let lookup n =
    match List.assoc_opt n m with
    | Some (_, info) -> Some info.offset
    | None -> None
  in
  assert_equal ~msg:"YEAR offset" (Some 0) (lookup "YEAR");
  assert_equal ~msg:"MONTH offset" (Some 4) (lookup "MONTH");
  assert_equal ~msg:"TRAILER (sibling after group) offset" (Some 6)
    (lookup "TRAILER")

(* --- PIC widths: CR/DB + overflow guard --- *)

let test_pic_cr_db_widths _ =
  assert_equal ~msg:"999CR" 5 (Redefines_utils.pic_length "999CR");
  assert_equal ~msg:"9(4)DB" 6 (Redefines_utils.pic_length "9(4)DB");
  assert_equal ~msg:"9(4)CR" 6 (Redefines_utils.pic_length "9(4)CR");
  assert_equal ~msg:"99CR (lowercase)" 4
    (Redefines_utils.pic_length "99cr")

let test_pic_huge_repeat_no_overflow _ =
  let huge = "X(" ^ string_of_int max_int ^ ")X" in
  let w = Redefines_utils.pic_length huge in
  assert_bool "huge repeat width positive (no wrap to <=1/negative)"
    (w > 1 && w <= Redefines_utils.pic_repeat_cap + 1)

let test_pic_normal_widths_unchanged _ =
  assert_equal 8 (Redefines_utils.pic_length "9(8)");
  assert_equal 4 (Redefines_utils.pic_length "99(3)")

(* --- Decimal arbitrary precision (Z) --- *)

let test_decimal_z_roundtrip _ =
  let v = Z.of_string "123456789012345678901234567890" in
  let text = Cabol_common.Ast_pp.decimal_literal_text_z v 2 in
  assert_equal "1234567890123456789012345678.90" text;
  (* Reassembled digits round-trip to the same Z value. *)
  let digits = String.split_on_char '.' text in
  let back = Z.of_string (String.concat "" digits) in
  assert_equal v back

let test_decimal_z_negative_and_scale _ =
  assert_equal "-0.05"
    (Cabol_common.Ast_pp.decimal_literal_text_z (Z.of_int (-5)) 2);
  assert_equal "1.5" (Cabol_common.Ast_pp.decimal_literal_text 15 1);
  assert_equal "-1.5" (Cabol_common.Ast_pp.decimal_literal_text (-15) 1)

let test_lexer_huge_decimal_located_error _ =
  (* >63-bit scaled decimal: located LexError, never int overflow
     crash / silent wrap. (Payload stays on the 63-bit path; see
     lane report — midnight ownership blocks a payload migration.) *)
  let src = "99999999999999999999.5" in
  let lexbuf = Cabol_parser.Lexer.from_string "r2.cabol" src in
  let raised =
    try
      ignore (Cabol_parser.Lexer.next_token lexbuf);
      false
    with Cabol_parser.Lexer.LexError _ -> true
  in
  assert_bool "huge decimal raises located LexError" raised

(* --- CIP-57 ZZZ + CIR parse_pic (XBX, huge repeats) --- *)

let cip57_data_type pic =
  match Cabol_common.Cip57.primitive_schema pic with
  | Cabol_common.Cip57.J_obj fields ->
      (match List.assoc_opt "dataType" fields with
       | Some (Cabol_common.Cip57.J_str dt) -> dt
       | _ -> "<none>")
  | _ -> "<none>"

let test_cip57_zzz_integer _ =
  assert_equal ~msg:"ZZZ blueprint integer" "integer" (cip57_data_type "ZZZ");
  assert_equal ~msg:"ZZ9 blueprint integer" "integer" (cip57_data_type "ZZ9");
  assert_equal ~msg:"X(29) stays bytes" "bytes" (cip57_data_type "X(29)");
  (* R2 lowercase normalization: lowercase pictures classify exactly
     like uppercase instead of falling through to bytes. *)
  assert_equal ~msg:"zzz blueprint integer" "integer" (cip57_data_type "zzz");
  assert_equal ~msg:"x(29) stays bytes" "bytes" (cip57_data_type "x(29)");
  assert_equal ~msg:"s9(20) blueprint integer" "integer"
    (cip57_data_type "s9(20)")

let test_parse_pic_xbx _ =
  assert_equal ~msg:"XBX alpha width" (Some 3) (Cabol_cir.parse_pic "XBX").pic_alpha;
  assert_equal ~msg:"X0X alpha width" (Some 3) (Cabol_cir.parse_pic "X0X").pic_alpha;
  assert_equal ~msg:"X/X alpha width" (Some 3) (Cabol_cir.parse_pic "X/X").pic_alpha;
  assert_equal ~msg:"plain XX width" (Some 2) (Cabol_cir.parse_pic "XX").pic_alpha

let test_parse_pic_huge_repeat _ =
  let huge = "X(" ^ string_of_int max_int ^ ")X" in
  let w = (Cabol_cir.parse_pic huge).pic_alpha in
  (match w with
  | Some n ->
      assert_bool "huge repeat alpha width positive, not wrapped"
        (n > 1 && n <= 1_000_001)
  | None -> assert_failure "huge X picture has alpha width")

let tests =
  [
    ("base_tmp nested-select base not invented" >:: test_base_tmp_not_invented);
    ("var-base merge preserved" >:: test_var_base_merge_preserved);
    ("shadowing base not captured" >:: test_shadowing_base_not_captured);
    ("TLetCont valid scope" >:: test_letcont_valid);
    ("TLetCont self-reference invalid" >:: test_letcont_self_reference_invalid);
    ("TLetCont outer visible" >:: test_letcont_outer_binding_visible);
    ("REDEFINES sibling after group" >:: test_redefines_sibling_after_group);
    ("PIC CR/DB widths" >:: test_pic_cr_db_widths);
    ("PIC huge repeat overflow guard" >:: test_pic_huge_repeat_no_overflow);
    ("PIC normal widths unchanged" >:: test_pic_normal_widths_unchanged);
    ("decimal Z round-trip >63-bit" >:: test_decimal_z_roundtrip);
    ("decimal Z negative/scale" >:: test_decimal_z_negative_and_scale);
    ("lexer huge decimal located error" >:: test_lexer_huge_decimal_located_error);
    ("CIP-57 ZZZ integer" >:: test_cip57_zzz_integer);
    ("parse_pic XBX insertion width" >:: test_parse_pic_xbx);
    ("parse_pic huge repeat guard" >:: test_parse_pic_huge_repeat);
  ]

let () = run_test_tt_main ("r2-shared" >::: tests)
