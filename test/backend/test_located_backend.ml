open OUnit2
open Cabol_backend
module C = Cabol_cps.Cps_ast

let span : Diagnostic.loc =
  { filename = "real-source.cabol"; line_start = 7; line_end = 9;
    col_start = 3; col_end = 17 }

let ast_span : Cabol_common.Ast.loc =
  { filename = span.filename; line_start = span.line_start;
    line_end = span.line_end; col_start = span.col_start; col_end = span.col_end }

let test_builder_locations _ =
  let raw = C.TValue C.VUnit in
  let pairs =
    [ Cps_builder.unit span, raw;
      Cps_builder.int span 42, C.TValue (C.VInt 42);
      Cps_builder.integer span (Z.of_int 42), C.TValue (C.VInteger (Z.of_int 42));
      Cps_builder.bool span true, C.TValue (C.VBool true);
      Cps_builder.string span "text", C.TValue (C.VString "text");
      Cps_builder.var span "x", C.TVar "x";
      Cps_builder.value span C.VUnit, raw;
      Cps_builder.halt span raw, C.THalt raw;
      Cps_builder.error span "bad", C.TError "bad";
      Cps_builder.let_ span "x" raw raw, C.TLet ("x", raw, raw);
      Cps_builder.letcont span "k" ["x"] raw raw, C.TLetCont ("k", ["x"], raw, raw);
      Cps_builder.app span raw [raw], C.TApp (raw, [raw]);
      Cps_builder.cont_app span "k" [raw], C.TContApp ("k", [raw]);
      Cps_builder.prim span C.PAdd [raw; raw] "k", C.TPrimApp (C.PAdd, [raw; raw], "k");
      Cps_builder.if_ span raw raw raw, C.TIf (raw, raw, raw) ]
  in
  List.iteri (fun i (actual, expected) ->
    assert_equal ~msg:("builder " ^ string_of_int i)
      (C.TLocated (ast_span, expected)) actual) pairs

let diagnostics body =
  let program = Cps_builder.program ~name:"located-select" ~params:["record"] ~body () in
  let input : Backend_input.t =
    { program; source_files=[]; field_strategy=Backend_input.No_fields;
      language_id="test"; language_version="1"; purpose=None; source_map_locs=None }
  in
  let result = Compile.compile_from_cps (Backend_config.default ()) input in
  assert_equal None result.artifacts;
  List.filter (fun d -> d.Diagnostic.code = "BE-E010") result.diagnostics

let test_nearest_select_location _ =
  let inner = { ast_span with line_start=8; line_end=8; col_start=6; col_end=10 } in
  let primary : Diagnostic.loc =
    { filename=inner.filename; line_start=8; line_end=8; col_start=6; col_end=10 }
  in
  match diagnostics (C.TLocated (ast_span, C.THalt
      (C.TLocated (inner, C.TSelect (C.TVar "record", "FIELD"))))) with
  | [d] -> assert_equal (Some primary) d.primary
  | _ -> assert_failure "one field diagnostic required"

let test_raw_select_has_no_location _ =
  match diagnostics (C.THalt (C.TSelect (C.TVar "record", "FIELD"))) with
  | [d] -> assert_equal None d.primary
  | _ -> assert_failure "one field diagnostic required"

let test_location_does_not_leak_to_sibling _ =
  let selected = C.TSelect (C.TVar "record", "FIELD") in
  match diagnostics (C.TIf (C.TValue (C.VBool true),
      C.TLocated (ast_span, selected), selected)) with
  | [a; b] ->
      assert_equal (Some span) a.primary;
      assert_equal None b.primary
  | _ -> assert_failure "two field diagnostics required"

let () = run_test_tt_main ("located-backend-phase-b" >::: [
  "builders retain exact spans" >:: test_builder_locations;
  "select nearest span" >:: test_nearest_select_location;
  "raw select stays unlocated" >:: test_raw_select_has_no_location;
  "location stays within subtree" >:: test_location_does_not_leak_to_sibling;
])
