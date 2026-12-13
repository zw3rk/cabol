open OUnit2
open Cabol_cps
module A = Cabol_common.Ast
module C = Cps_ast

let filename = "ast-origin.cabol"

let parse source =
  match Cabol_parser.Parse.parse_string ~filename source with
  | Ok ast -> ast
  | Error err -> assert_failure (Cabol_parser.Parse.format_error err)

(* The real production route: CABOL AST -> Cabol_cir (Cardano_ir) ->
   CPS. [policy] merges the empty CLI selection with the source
   check directives, exactly as the CLI does. *)
let lower (ast : A.program) =
  let policy =
    Cabol_common.Check_policy.merge ~cli:Cabol_common.Check_policy.empty_cli
      ~source:ast.environment.node.check_directives
  in
  match Cabol_cir.lower_cps ~source_path:filename ~policy ast with
  | Ok cps -> cps
  | Error diags ->
      assert_failure
        (Printf.sprintf "Cabol_cir.lower_cps rejected the program: \
                         %d diagnostic(s)" (List.length diags))

let lower_source source = lower (parse source)

let rec located_terms term =
  let children =
    match term with
    | C.TLocated (_, body) -> located_terms body
    | C.TValue _ | C.TVar _ | C.TError _ -> []
    | C.TLet (_, a, b) | C.TLetCont (_, _, a, b) ->
        located_terms a @ located_terms b
    | C.TApp (f, args) -> located_terms f @ List.concat_map located_terms args
    | C.TContApp (_, args) | C.TPrimApp (_, args, _) ->
        List.concat_map located_terms args
    | C.TIf (a, b, c) -> located_terms a @ located_terms b @ located_terms c
    | C.TConstr (_, fields) -> List.concat_map located_terms fields
    | C.TCase (s, branches) ->
        located_terms s @ List.concat_map located_terms branches
    | C.TSelect (a, _) | C.THalt a -> located_terms a
  in
  let here = match term with C.TLocated (span, body) -> [(span, body)] | _ -> [] in
  here @ children

let locations term = List.map fst (located_terms term)

let has_located_value loc value term =
  List.exists (fun (l, t) -> l = loc && t = C.TValue value) (located_terms term)

let has_located_prim loc prim term =
  List.exists
    (fun (l, t) -> l = loc && (match t with C.TPrimApp (op, _, _) -> op = prim | _ -> false))
    (located_terms term)

(* A one-paragraph SPENDING program with the given WORKING-STORAGE
   declarations and procedure statements before a final ACCEPT. *)
let program ws body =
  "IDENTIFICATION DIVISION.\n"
  ^ "CONTRACT-ID. ORIGIN.\n"
  ^ "SCRIPT-PURPOSE. SPENDING.\n"
  ^ "ENVIRONMENT DIVISION.\n"
  ^ "CONFIGURATION SECTION.\n"
  ^ "COMPILER-TARGET. CARDANO-UPLC-V3.\n"
  ^ "DATA DIVISION.\n"
  ^ "WORKING-STORAGE SECTION.\n"
  ^ ws
  ^ "PROCEDURE DIVISION.\n"
  ^ "MAIN.\n"
  ^ body
  ^ "    ACCEPT.\n"
  ^ "END CONTRACT ORIGIN.\n"

let ws_ints =
  "01 WS-RESULT PIC 9(4) VALUE 0.\n01 WS-FLAG PIC 9(4) VALUE 0.\n"

let statements (ast : A.program) =
  let paragraph = List.hd ast.procedure.node.paragraphs in
  List.concat paragraph.node.sentences

let test_arithmetic _ =
  let ast =
    parse (program ws_ints "    COMPUTE WS-RESULT = 7 + 9.\n")
  in
  let expr =
    match (List.hd (statements ast)).node with
    | A.ComputeStmt r -> r.expr
    | _ -> assert_failure "expected a COMPUTE statement"
  in
  let left, right =
    match expr.node with
    | A.AEBinary (left, A.Add, right) -> (left, right)
    | _ -> assert_failure "expected a binary ADD expression"
  in
  let cps = lower ast in
  assert_bool "expression origin reaches the CPS"
    (List.mem expr.loc (locations cps.body));
  assert_bool "the ADD primop carries the exact expression location"
    (has_located_prim expr.loc C.PAdd cps.body);
  assert_bool "left operand retains its exact AST location"
    (List.mem left.loc (locations cps.body));
  assert_bool "right operand retains its distinct exact AST location"
    (List.mem right.loc (locations cps.body));
  assert_bool "left and right operand locations are distinct"
    (left.loc <> right.loc);
  assert_bool "left operand is the located integer 7"
    (has_located_value left.loc (C.VInteger (Z.of_int 7)) cps.body);
  assert_bool "right operand is the located integer 9"
    (has_located_value right.loc (C.VInteger (Z.of_int 9)) cps.body)

let operands_of_compare (condition : A.condition A.node) expected_op =
  match condition.node with
  | A.CondCompare (left, op, right) when op = expected_op -> (left, right)
  | _ -> assert_failure "expected a comparison condition"

let test_condition _ =
  let ast =
    parse (program ws_ints
             "    IF 7 < 9\n        MOVE 1 TO WS-FLAG\n    END-IF.\n")
  in
  let condition =
    match (List.hd (statements ast)).node with
    | A.IfStmt r -> r.condition
    | _ -> assert_failure "expected an IF statement"
  in
  let left, right = operands_of_compare condition A.LessThan in
  let cps = lower ast in
  assert_bool "condition origin reaches the CPS"
    (List.mem condition.loc (locations cps.body));
  assert_bool "the LT primop carries the exact condition location"
    (has_located_prim condition.loc C.PLt cps.body);
  assert_bool "comparison left operand retains its exact AST location"
    (List.mem left.loc (locations cps.body));
  assert_bool "comparison right operand retains its distinct AST location"
    (List.mem right.loc (locations cps.body));
  assert_bool "left operand is the located integer 7"
    (has_located_value left.loc (C.VInteger (Z.of_int 7)) cps.body);
  assert_bool "right operand is the located integer 9"
    (has_located_value right.loc (C.VInteger (Z.of_int 9)) cps.body)

let test_bytes_condition _ =
  let ast =
    parse (program ws_ints
             "    IF \"abc\" = \"abd\"\n        MOVE 1 TO WS-FLAG\n    END-IF.\n")
  in
  let condition =
    match (List.hd (statements ast)).node with
    | A.IfStmt r -> r.condition
    | _ -> assert_failure "expected an IF statement"
  in
  let left, right = operands_of_compare condition A.Equal in
  let cps = lower ast in
  assert_bool "bytes condition origin reaches the CPS"
    (List.mem condition.loc (locations cps.body));
  assert_bool "bytes comparison left operand retains its exact AST location"
    (List.mem left.loc (locations cps.body));
  assert_bool "bytes comparison right operand retains its distinct AST location"
    (List.mem right.loc (locations cps.body));
  assert_bool "left bytes operand is the located literal"
    (has_located_value left.loc (C.VByteString (Bytes.of_string "abc")) cps.body);
  assert_bool "right bytes operand is the located literal"
    (has_located_value right.loc (C.VByteString (Bytes.of_string "abd")) cps.body)

(* The source states its purpose: with no SCRIPT-PURPOSE paragraph a program
   has no context and no preamble (explicit-purpose lane). *)
let source = "IDENTIFICATION DIVISION.\nCONTRACT-ID. ORIGIN.\nSCRIPT-PURPOSE. SPENDING.\nENVIRONMENT DIVISION.\nCONFIGURATION SECTION.\nCOMPILER-TARGET. CARDANO-UPLC-V3.\nDATA DIVISION.\nPROCEDURE DIVISION.\nMAIN.\n    ACCEPT.\nEND CONTRACT ORIGIN.\n"

let loc line col : A.loc =
  {filename="ast-origin.cabol"; line_start=line; line_end=line; col_start=col; col_end=col+3}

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

let first_statement_loc source =
  let ast = parse source in
  (List.hd (statements ast)).loc

let test_public_statement _ =
  let before = first_statement_loc source
  and after = first_statement_loc ("\n\n" ^ source) in
  assert_equal (before.line_start+2) after.line_start;
  assert_equal before.col_start after.col_start;
  let cps = lower_source source in
  assert_bool "public lowering retains exact statement location"
    (List.mem before (locations cps.body));
  let shifted = lower_source ("\n\n" ^ source) in
  assert_bool "shifted public lowering retains the shifted statement location"
    (List.mem after (locations shifted.body))

let test_public_snapshot _ =
  let cps = lower_source source in
  let snapshot = Add_locations_enhanced.cps_binding_locations cps.body in
  assert_bool "generated preamble has binding origins" (snapshot <> []);
  assert_equal (Add_locations_enhanced.cps_binding_locations cps.body) snapshot

let () = run_test_tt_main ("CABOL AST CPS origins" >::: [
  "arithmetic origins through Cabol_cir.lower_cps" >:: test_arithmetic;
  "condition origins through Cabol_cir.lower_cps" >:: test_condition;
  "bytes condition operand origins through Cabol_cir.lower_cps" >:: test_bytes_condition;
  "public statement origin and shifted control" >:: test_public_statement;
  "binding snapshot has exact nearest origins" >:: test_binding_snapshot;
  "snapshot observes optimized terms" >:: test_optimized_snapshot;
  "public snapshot derives from returned CPS" >:: test_public_snapshot;
])
