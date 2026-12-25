(** R2 PasCard pinned triggers: duplicate integer case labels
    (was: silent exit 0) and [int_of_string] overflow crash
    (was: uncaught [Failure] / [BE-INTERNAL]). *)

open OUnit2
open Pas_test_support

module O = Cabol_common.Optimization_level

let header name =
  Printf.sprintf
    "program %s;\nuses PlutusV3;\nplutus v3;\nparams Ctx: TScriptContext;\n" name

let int_case_program arms =
  header "DupInt"
  ^ {|var
  Spend: TSpendingScript;
  R, Out: Integer;
begin
  Spend := Ctx.ScriptInfo as TSpendingScript;
  R := Ctx.Redeemer as Integer;
  case R of
|}
  ^ arms
  ^ {|  end;
  require(Out >= 0);
  accept
end.
|}

let test_duplicate_int_label_refused _ =
  let src =
    int_case_program
      "    1: Out := 1;\n    1: Out := 2\n"
  in
  let rendered = compile_error src in
  assert_bool
    (Printf.sprintf "duplicate int label refused, got: %s" rendered)
    (includes rendered "duplicate case label")

let test_distinct_int_labels_accepted _ =
  let src =
    int_case_program
      "    1: Out := 1;\n    2: Out := 2\n"
  in
  ignore (compile_text O.O1 src)

let test_duplicate_variant_arm_refused _ =
  let src =
    header "DupVar"
    ^ {|type
  TShape = (
    Circle [constr 0] (R : Integer),
    Rect   [constr 1] (W : Integer; H : Integer),
    Empty  [constr 2]
  );
var
  Spend: TSpendingScript;
  S: TShape;
begin
  Spend := Ctx.ScriptInfo as TSpendingScript;
  S := Ctx.Redeemer as TShape;
  case S of
    Circle(R): accept;
    Circle(R2): accept;
    Rect(W, H): accept;
    Empty: accept
  end
end.
|}
  in
  let rendered = compile_error src in
  assert_bool
    (Printf.sprintf "duplicate variant arm refused, got: %s" rendered)
    (includes rendered "matches no constructor")

let test_constr_tag_overflow_located _ =
  let src =
    header "BigTag"
    ^ {|var
  Spend: TSpendingScript;
begin
  Spend := Ctx.ScriptInfo as TSpendingScript;
  case Ctx.Redeemer of
    constr 99999999999999999999999: accept
  end
end.
|}
  in
  let rendered =
    try compile_error src with
    | Failure msg ->
        assert_failure ("overflow crashed instead of located error: " ^ msg)
  in
  assert_bool
    (Printf.sprintf "overflow is located, got: %s" rendered)
    (includes rendered "out of range");
  assert_bool "no BE-INTERNAL leak"
    (not (includes rendered "BE-INTERNAL"))

let test_huge_int_literal_expr_ok _ =
  (* Negative control: huge integer *expressions* are Z-backed and
     already compile; overflow handling must not reject them. *)
  let src =
    header "BigInt"
    ^ {|var
  Spend: TSpendingScript;
  R: Integer;
begin
  Spend := Ctx.ScriptInfo as TSpendingScript;
  R := 99999999999999999999999;
  require(R > 0);
  accept
end.
|}
  in
  ignore (compile_text O.O1 src)

let tests =
  [
    ("duplicate int case label refused" >:: test_duplicate_int_label_refused);
    ("distinct int labels accepted" >:: test_distinct_int_labels_accepted);
    ("duplicate variant arm refused" >:: test_duplicate_variant_arm_refused);
    ("constr tag overflow located" >:: test_constr_tag_overflow_located);
    ("huge int literal expr compiles" >:: test_huge_int_literal_expr_ok);
  ]

let () = run_test_tt_main ("pascard-r2" >::: tests)
