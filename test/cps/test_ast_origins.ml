open OUnit2
open Cabol_cps
module A = Cabol_common.Ast
module C = Cps_ast

let loc line col : A.loc =
  {filename="ast-origin.cabol"; line_start=line; line_end=line; col_start=col; col_end=col+3}
let left : A.arithmetic_expr A.node = {node=A.AEOperand (A.OpInteger 7); loc=loc 5 12}
let right : A.arithmetic_expr A.node = {node=A.AEOperand (A.OpInteger 9); loc=loc 5 20}
let expression : A.arithmetic_expr A.node =
  {node=A.AEBinary (left, A.Add, right); loc=loc 5 12}
let context = Transform_context.empty_context

let rec locations term =
  let children = match term with
    | C.TLocated (span, body) -> span :: locations body
    | C.TValue _ | C.TVar _ | C.TError _ -> []
    | C.TLet (_, a,b) | C.TLetCont (_,_,a,b) -> locations a @ locations b
    | C.TApp (f,args) -> locations f @ List.concat_map locations args
    | C.TContApp (_,args) | C.TPrimApp (_,args,_) -> List.concat_map locations args
    | C.TIf (a,b,c) -> locations a @ locations b @ locations c
    | C.TConstr (_, fields) -> List.concat_map locations fields
    | C.TCase (s, branches) -> locations s @ List.concat_map locations branches
    | C.TSelect (a,_) | C.THalt a -> locations a
  in children

let test_arithmetic _ =
  let term = Transform_expr.transform_arith_expr context expression in
  assert_equal (Some expression.loc) (C.nearest_loc term);
  assert_bool "left operand retains its exact AST location" (List.mem left.loc (locations term));
  assert_bool "right operand retains its distinct exact AST location" (List.mem right.loc (locations term));
  assert_equal (C.TLocated (left.loc, C.TValue (C.VInt 7)))
    (Transform_expr.transform_arith_expr context left)

let test_condition _ =
  let condition : A.condition A.node =
    {node=A.CondCompare (left,A.LessThan,right); loc=loc 8 2} in
  let term = Transform_expr.transform_condition context condition in
  assert_equal (Some condition.loc) (C.nearest_loc term);
  assert_bool "comparison left origin" (List.mem left.loc (locations term));
  assert_bool "comparison right origin" (List.mem right.loc (locations term))

(* The source states its purpose: with no SCRIPT-PURPOSE paragraph a program
   has no context and no preamble (explicit-purpose lane). *)
let source = "IDENTIFICATION DIVISION.\nCONTRACT-ID. ORIGIN.\nSCRIPT-PURPOSE. SPENDING.\nENVIRONMENT DIVISION.\nCONFIGURATION SECTION.\nCOMPILER-TARGET. CARDANO-UPLC-V3.\nDATA DIVISION.\nPROCEDURE DIVISION.\nMAIN.\n    ACCEPT.\nEND CONTRACT ORIGIN.\n"

let test_binding_snapshot _ =
  let inner = loc 12 8 and outer = loc 11 2 in
  let term = C.TLet ("unlocated", C.TValue C.VUnit,
      C.TLocated (outer, C.TLet ("value", C.TValue (C.VInt 7),
        C.TLocated (inner, C.TLetCont ("finish", ["result"],
          C.THalt (C.TVar "result"), C.TContApp ("finish", [C.TVar "value"])))))) in
  let locations = Add_locations_enhanced.cps_binding_locations term in
  assert_equal ["value",outer; "finish",inner; "result",inner] locations;
  assert_equal [] (Add_locations_enhanced.cps_binding_locations (C.strip_locations term))

let test_optimized_snapshot _ =
  let term = C.TLocated (loc 2 1, C.TLet ("discarded", C.TValue (C.VInt 7),
      C.TLocated (loc 8 3, C.TLet ("retained", C.TVar "ctx", C.THalt (C.TVar "retained"))))) in
  let program : C.program = {name="snapshot"; params=["ctx"]; body=term; var_encodings=[]} in
  let optimized = Optimize.optimize_at_level Cabol_common.Optimization_level.O1 program in
  let snapshot = Add_locations_enhanced.cps_binding_locations optimized.body in
  assert_bool "an optimized-away binding has no compatibility fact"
    (not (List.mem_assoc "discarded" snapshot))

let test_public_statement _ =
  let check source =
    let ast = match Cabol_parser.Parse.parse_string ~filename:"ast-origin.cabol" source with
      | Ok ast -> ast | Error err -> assert_failure (Cabol_parser.Parse.format_error err) in
    let paragraph = List.hd ast.procedure.node.paragraphs in
    let statement = List.hd (List.hd paragraph.node.sentences) in
    let cps = Transform.transform_program ast in
    assert_bool "public transform retains exact statement location"
      (List.mem statement.loc (locations cps.body));
    statement.loc
  in
  let before = check source and after = check ("\n\n" ^ source) in
  assert_equal (before.line_start+2) after.line_start;
  assert_equal before.col_start after.col_start

let test_public_snapshot _ =
  let ast = match Cabol_parser.Parse.parse_string ~filename:"ast-origin.cabol" source with
    | Ok ast -> ast | Error err -> assert_failure (Cabol_parser.Parse.format_error err) in
  let program, snapshot = Transform.transform_program_with_locations ast in
  assert_bool "generated preamble has binding origins" (snapshot <> []);
  assert_equal (Add_locations_enhanced.cps_binding_locations program.body) snapshot;
  let retained = snapshot in
  ignore (Transform.transform_program ast);
  assert_equal retained snapshot

let () = run_test_tt_main ("CABOL AST CPS origins" >::: [
  "arithmetic origins" >:: test_arithmetic;
  "condition origins" >:: test_condition;
  "public statement origin and shifted control" >:: test_public_statement;
  "binding snapshot has exact nearest origins" >:: test_binding_snapshot;
  "snapshot observes optimized terms" >:: test_optimized_snapshot;
  "public snapshot derives from returned CPS" >:: test_public_snapshot;
])
