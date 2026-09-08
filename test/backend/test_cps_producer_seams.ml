(** Scalar substitution and EVALUATE desugaring must preserve actual source
    owners. Expected spans come from parsed AST nodes, not fixture coordinates. *)
open OUnit2
module A = Cabol_common.Ast
module C = Cabol_cps.Cps_ast
module B = Cabol_backend
module F = Cabol_uplc.Span_flatten_stack

let read path =
  let ch = open_in_bin path in
  Fun.protect ~finally:(fun () -> close_in ch)
    (fun () -> really_input_string ch (in_channel_length ch))

let fixture name suffix =
  Printf.sprintf "../golden/sourcemaps/%s/%s%s" name name suffix

let parse filename source =
  match Cabol_parser.Parse.parse_string ~filename source with
  | Ok ast -> ast
  | Error e -> assert_failure (Cabol_parser.Parse.format_error e)

let statements ast =
  List.concat_map (fun (p : A.paragraph A.node) -> List.concat p.node.sentences)
    ast.A.procedure.node.paragraphs

let compile ?(pretty=false) filename source =
  let ast = parse filename source in
  let cps, _ = Cabol_cps.Transform.transform_program_with_locations ast in
  let decl_locs, _ = Cabol_cps.Add_locations_enhanced.build_split_loc_map ast in
  let input : B.Backend_input.t = {
    program = cps; source_files = [{path=filename; content=Some source}];
    field_strategy = B.Backend_input.Cabol_fields (Cabol_cps.Field_analysis.analyze_program ast cps);
    language_id="cabol"; language_version="0.0.0"; purpose=None;
    source_map_locs=Some {loc_map=decl_locs; use_locs=[]; use_site_names=[];
                         output_file=filename ^ ".uplc"};
  } in
  let config = {(B.Backend_config.default ()) with pretty; emit_source_map=true} in
  let outcome = B.Compile.compile_from_cps config input in
  match outcome.artifacts with
  | None -> assert_failure (String.concat "\n" (List.map B.Diagnostic.to_string outcome.diagnostics))
  | Some artifact ->
      let derived = Cabol_cps.Add_locations_enhanced.cps_binding_locations
        (Cabol_cps.Optimize.optimize_at_level config.optimization cps).body in
      let loc_map = decl_locs @ List.filter (fun (n, _) -> not (List.mem_assoc n decl_locs)) derived in
      let text, mappings = Cabol_uplc.Span_final_complete.generate_complete ~pretty
        ~loc_map ~synthetic_names:(Hashtbl.create 1) artifact.uplc_program.term in
      assert_equal ~msg:"inspect the exact emitted UPLC" artifact.uplc_text text;
      ast, text, mappings

let at_offset text mappings offset =
  let line = ref 1 and column = ref 0 in
  for i = 0 to offset - 1 do
    if text.[i] = '\n' then (incr line; column := 0) else incr column
  done;
  match List.filter_map (function
    | F.SourceMapping {pos; loc; name; _}
      when pos.line = !line && pos.column = !column -> Some (loc, name)
    | _ -> None) mappings with
  | [x] -> x
  | _ -> assert_failure "exactly one source occurrence at emitted operand"

let assert_owner label expected (actual, name) literal =
  assert_equal ~msg:(label ^ " literal name") (Some literal) name;
  assert_equal ~msg:(label ^ " complete source span")
    ~printer:(fun l -> Printf.sprintf "%s:%d:%d-%d:%d" l.A.filename
      l.line_start l.col_start l.line_end l.col_end) expected actual

let loop_controls source =
  List.iter (fun pretty ->
    let ast, text, mappings = compile ~pretty "scalar-loop.cabol" source in
    let moves = List.filter_map (fun (s : A.statement A.node) -> match s.node with
      | A.MoveStmt ({node=A.OpInteger 0; _}, A.OpIdentifier name) -> Some (name, s.loc)
      | _ -> None) (statements ast) in
    assert_equal 2 (List.length moves);
    (* The actual generated parameter order binds call argument identity. *)
    let params = Str.regexp "(lam self_[0-9]+[ \n]+(lam \\([A-Z_]+\\)_[0-9]+[ \n]+(lam \\([A-Z_]+\\)_[0-9]+" in
    ignore (Str.search_forward params text 0);
    let names = [Str.matched_group 1 text; Str.matched_group 2 text] in
    let call = Str.regexp "\\[loop_[0-9_]+[ \n]+\\((con integer 0)\\)[ \n]+\\((con integer 0)\\)\\]" in
    ignore (Str.search_forward call text 0);
    let offsets = [Str.group_beginning 1; Str.group_beginning 2] in
    List.iter2 (fun name offset ->
      let name = String.map (function '_' -> '-' | c -> c) name in
      let expected = List.assoc name moves in
      let actual = at_offset text mappings offset in
      assert_owner ("loop initial " ^ name) expected actual "0";
      let other = List.find (fun (n, _) -> n <> name) moves |> snd in
      assert_bool "equal-value initializer swap is incorrect" (fst actual <> other)) names offsets)
    [false; true]

let test_loop _ = loop_controls (read (fixture "perform_until_test" ".cabol"))

let test_shifted_reordered_loop _ =
  let source = read (fixture "perform_until_test" ".cabol") in
  let replace old replacement s = Str.global_replace (Str.regexp_string old) replacement s in
  let source = source
    |> replace "           MOVE 0 TO COUNTER.\n           MOVE 0 TO TOTAL."
         "           MOVE 0 TO TOTAL.\n\n           MOVE 0 TO COUNTER."
    |> replace "COUNTER" "FIRST-VALUE" |> replace "TOTAL" "SECOND-VALUE" in
  loop_controls ("\n\n" ^ source)

let test_range_fixture _ =
  let filename = fixture "evaluate_range_test" ".cabol" in
  List.iter (fun pretty ->
    let ast, text, mappings = compile ~pretty filename (read filename) in
    if not pretty then assert_equal ~msg:"range fixture executable is unchanged"
      (read (fixture "evaluate_range_test" ".uplc")) text;
    let clauses = List.concat_map (fun (s : A.statement A.node) -> match s.node with
      | A.EvaluateStmt {when_clauses; _} -> List.map fst when_clauses | _ -> []) (statements ast) in
    let bounds = List.concat_map (fun (c : A.value_or_condition A.node) -> match c.node with
      | A.RangeCond (A.OpInteger low, A.OpInteger high) -> [low,c.loc; high,c.loc]
      | _ -> []) clauses in
    let operand = Str.regexp "\\[[(]builtin lessThanInteger[)] \\((con integer \\([0-9]+\\))\\) x_[^] ]+\\]\\|\\[[(]builtin lessThanInteger[)] x_[^] ]+ \\((con integer \\([0-9]+\\))\\)\\]" in
    let rec check start count =
      match (try Some (Str.search_forward operand text start) with Not_found -> None) with
      | None -> assert_equal ~msg:"six emitted authored comparisons" 6 count
      | Some _ ->
          let group = try ignore (Str.matched_group 1 text); 1 with Not_found -> 3 in
          let n = Str.matched_group (group+1) text |> int_of_string in
          let offset = Str.group_beginning group and next = Str.match_end () in
          assert_owner "authored range" (List.assoc n bounds) (at_offset text mappings offset) (string_of_int n);
          check next (count+1)
    in check 0 0) [false; true]

let rec integer_origins origin = function
  | C.TLocated (loc, t) -> integer_origins (Some loc) t
  | C.TValue (C.VInt n) -> [n,origin]
  | C.TValue _ | C.TVar _ | C.TError _ -> []
  | C.TLet (_,a,b) | C.TLetCont (_,_,a,b) -> integer_origins origin a @ integer_origins origin b
  | C.TApp (f,args) -> integer_origins origin f @ List.concat_map (integer_origins origin) args
  | C.TContApp (_,args) | C.TPrimApp (_,args,_) -> List.concat_map (integer_origins origin) args
  | C.TIf (a,b,c) -> List.concat_map (integer_origins origin) [a;b;c]
  | C.TSelect (a,_) | C.THalt a -> integer_origins origin a

let test_value_and_range_desugaring _ =
  let span line : A.loc = {filename="selection.cabol"; line_start=line; line_end=line;
                           col_start=4; col_end=17} in
  let clauses = [A.{node=ValueCond (OpInteger 1); loc=span 11};
                 A.{node=RangeCond (OpInteger 1, OpInteger 9); loc=span 19}] in
  let lower clauses = Cabol_cps.Transform_evaluate.transform_evaluate
    (fun _ _ -> C.TValue C.VUnit) Cabol_cps.Transform_context.empty_context "subject"
    (List.map (fun c -> c,[]) clauses) None in
  let term = lower clauses in
  let expected = [1,Some (span 11); 1,Some (span 19); 9,Some (span 19)] in
  List.iter (fun level ->
    let program : C.program = {name="selections"; params=["subject"]; body=term; var_encodings=[]} in
    let actual = (Cabol_cps.Optimize.optimize_at_level level program).body in
    assert_equal ~msg:"distinct WHEN clauses retain available full spans"
      expected (integer_origins None actual);
    assert_bool "location metadata leaves CPS semantics unchanged"
      (C.semantic_equal actual (Cabol_cps.Optimize.optimize_at_level level
        {program with body=C.strip_locations term}).body))
    Cabol_common.Optimization_level.[O0; O1; O2; O3]

let rec value_origins origin = function
  | C.TLocated (loc, t) -> value_origins (Some loc) t
  | C.TValue value -> [value,origin]
  | C.TVar _ | C.TError _ -> []
  | C.TLet (_,a,b) | C.TLetCont (_,_,a,b) -> value_origins origin a @ value_origins origin b
  | C.TApp (f,args) -> value_origins origin f @ List.concat_map (value_origins origin) args
  | C.TContApp (_,args) | C.TPrimApp (_,args,_) -> List.concat_map (value_origins origin) args
  | C.TIf (a,b,c) -> List.concat_map (value_origins origin) [a;b;c]
  | C.TSelect (a,_) | C.THalt a -> value_origins origin a

let test_scalar_scope_and_explicit_use _ =
  let span line : A.loc = {filename="scalar-scope.cabol"; line_start=line; line_end=line;
                           col_start=3; col_end=24} in
  let first = span 7 and second = span 12 and use = span 18 in
  List.iter (fun value ->
    let term = C.TLocated (first, C.TLet ("left", C.TValue value,
      C.TLocated (second, C.TLet ("right", C.TValue value,
        C.TContApp ("consume", [C.TVar "left"; C.TVar "right";
                               C.TLocated (use, C.TVar "left")]))))) in
    let program : C.program = {name="scalar-scope"; params=[]; body=term; var_encodings=[]} in
    List.iter (fun level ->
      let actual = (Cabol_cps.Optimize.optimize_at_level level program).body in
      assert_equal ~msg:"fallback producers remain separate; explicit use wins"
        [value,Some first; value,Some second; value,Some use] (value_origins None actual);
      assert_bool "provenance does not change substitution semantics"
        (C.semantic_equal actual (Cabol_cps.Optimize.optimize_at_level level
          {program with body=C.strip_locations term}).body))
      Cabol_common.Optimization_level.[O1; O2; O3])
    C.[VInt 0; VInteger (Z.of_string "123456789012345678901"); VString "same";
       VByteString (Bytes.of_string "same"); VBool true; VUnit]

let test_explicit_replacement_and_shadowing _ =
  let span line : A.loc = {filename="scalar-shadow.cabol"; line_start=line; line_end=line;
                           col_start=1; col_end=9} in
  let outer = span 2 and producer = span 6 and use = span 11 in
  let explicit = C.TLocated (outer, C.TLet ("x", C.TLocated (producer, C.TValue (C.VInt 7)),
    C.TLocated (use, C.THalt (C.TVar "x")))) in
  assert_equal ~msg:"already located replacement keeps its producer"
    [C.VInt 7,Some producer] (value_origins None (Cabol_cps.Optimize.optimize_term explicit));
  let shadowed = C.TLocated (outer, C.TLet ("x", C.TValue (C.VInt 1),
    C.TLocated (producer, C.TLet ("x", C.TValue (C.VInt 2), C.THalt (C.TVar "x"))))) in
  assert_equal ~msg:"shadowing does not acquire an outer scalar's origin"
    [C.VInt 2,Some producer] (value_origins None (Cabol_cps.Optimize.optimize_term shadowed))

let test_explicit_when_condition _ =
  let span line column : A.loc = {filename="condition.cabol"; line_start=line; line_end=line;
                                  col_start=column; col_end=column+2} in
  let left = A.{node=AEOperand (OpInteger 3); loc=span 5 2}
  and right = A.{node=AEOperand (OpInteger 8); loc=span 5 10} in
  let condition = A.{node=CondCompare (left,LessThan,right); loc=span 5 2} in
  let clause = A.{node=Condition condition; loc=span 4 1} in
  let term = Cabol_cps.Transform_evaluate.transform_evaluate
    (fun _ _ -> C.TValue C.VUnit) Cabol_cps.Transform_context.empty_context "subject"
    [clause,[]] None in
  assert_equal ~msg:"explicit WHEN condition keeps its operand spans"
    [3,Some left.loc; 8,Some right.loc] (integer_origins None term)

let () = run_test_tt_main ("CPS producer seams" >::: [
  "independent loop scalar producers" >:: test_loop;
  "shifted renamed reordered scalar producers" >:: test_shifted_reordered_loop;
  "authored range bounds" >:: test_range_fixture;
  "value and range desugaring across levels" >:: test_value_and_range_desugaring;
  "scalar fallback and explicit use across value types" >:: test_scalar_scope_and_explicit_use;
  "located replacements and shadowing" >:: test_explicit_replacement_and_shadowing;
  "explicit WHEN condition remains precise" >:: test_explicit_when_condition;
])
