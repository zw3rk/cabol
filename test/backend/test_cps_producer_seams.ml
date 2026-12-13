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

(* The source map of the most recent [compile], for the on-disk map check. *)
let last_source_map : string option ref = ref None

(* A V3 map's JSON text without its "file" member (the output path differs
   between the checked-in fixture and an in-memory compile). *)
let map_without_file text =
  let key = "\"file\":" in
  match Str.search_forward (Str.regexp_string key) text 0 with
  | exception Not_found -> text
  | start ->
      let value_start = start + String.length key in
      let quote = String.index_from text value_start '"' in
      let close = String.index_from text (quote + 1) '"' in
      let stop = if close + 1 < String.length text && text.[close + 1] = ',' then close + 2 else close + 1 in
      String.sub text 0 start ^ String.sub text stop (String.length text - stop)

let compile ?(pretty=false) filename source =
  let ast = parse filename source in
  let cps, _ = Cir_fixture.lower_with_locations
      ~optimization:(Some Cabol_common.Optimization_level.O1) ast in
  let decl_locs, _ = Cabol_cps.Add_locations_enhanced.build_split_loc_map ast in
  let config = {(B.Backend_config.default ()) with pretty; emit_source_map=true;
    optimization=Cabol_common.Optimization_level.O1} in
  (* Use the production IR backend configuration, including its
     Data round trips and name-to-location bindings. *)
  let policy = Cabol_common.Check_policy.merge
      ~cli:Cabol_common.Check_policy.empty_cli
      ~source:ast.A.environment.node.check_directives in
  let outcome =
    match Cabol_cir.compile ~source_path:filename ~policy config ast with
    | Ok result -> result
    | Error ds ->
        assert_failure (String.concat "\n" (List.map B.Diagnostic.to_string ds))
  in
  match outcome.artifacts with
  | None -> assert_failure (String.concat "\n" (List.map B.Diagnostic.to_string outcome.diagnostics))
  | Some artifact ->
      let derived = Cabol_cps.Add_locations_enhanced.cps_binding_locations
        (Cabol_cps.Optimize.optimize_at_level config.optimization cps).body in
      let loc_map = decl_locs @ List.filter (fun (n, _) -> not (List.mem_assoc n decl_locs)) derived in
      let text, mappings = Cabol_uplc.Span_final_complete.generate_complete ~pretty
        ~loc_map ~synthetic_names:(Hashtbl.create 1) artifact.uplc_program.term in
      assert_equal ~msg:"inspect the exact emitted UPLC" artifact.uplc_text text;
      last_source_map := artifact.source_map_v3;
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

let rec loop_statements stmts =
  List.concat_map (fun (s : A.statement A.node) ->
    s :: match s.node with
    | A.IfStmt {then_stmts; else_stmts; _} ->
        loop_statements then_stmts @ loop_statements (Option.value ~default:[] else_stmts)
    | _ -> []) stmts

let loop_controls source =
  List.iter (fun pretty ->
    let ast, text, mappings = compile ~pretty "scalar-loop.cabol" source in
    let moves = List.filter_map (fun (s : A.statement A.node) -> match s.node with
      | A.MoveStmt ({node=A.OpInteger 0; _}, A.OpIdentifier name) -> Some (name, s.loc)
      | _ -> None) (loop_statements (statements ast)) in
    assert_equal 2 (List.length moves);
    (* The actual generated parameter order binds call argument identity.
       Binder spellings carry the UPLC unique after the CPS name
       (DEF-B-09 freshened the fix-combinator [self], so the loop spine
       prints [self_2_9047]/[COUNTER_9048]/[loop_1_9060]-shaped): match
       the trailing unique and strip exactly one [_digits] group to
       recover the source spelling. *)
    let params = Str.regexp "(lam self_[0-9_]+[ \n]+(lam \\([A-Za-z_0-9]+_[0-9_]+\\)[ \n]+(lam \\([A-Za-z_0-9]+_[0-9_]+\\)" in
    ignore (Str.search_forward params text 0);
    let strip_unique name =
      match String.rindex_opt name '_' with
      | Some i when i + 1 < String.length name
          && String.for_all (fun c -> c >= '0' && c <= '9')
               (String.sub name (i + 1) (String.length name - i - 1)) ->
          String.sub name 0 i
      | _ -> name in
    let names = [Str.matched_group 1 text; Str.matched_group 2 text] in
    let call = Str.regexp "\\[loop_[0-9_]+[ \n]+\\((con integer 0)\\)[ \n]+\\((con integer 0)\\)\\]" in
    ignore (Str.search_forward call text 0);
    let offsets = [Str.group_beginning 1; Str.group_beginning 2] in
    List.iter2 (fun name offset ->
      let name = String.map (function '_' -> '-' | c -> c) (strip_unique name) in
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

let terminal_loop source =
  Str.global_replace (Str.regexp_string "           ACCEPT.\n") "" source

let nested_loop source =
  let start = Str.search_forward (Str.regexp_string "           MOVE 0 TO COUNTER.") source 0 in
  let stop = Str.search_forward (Str.regexp_string "           ACCEPT.") source start
    + String.length "           ACCEPT." in
  let block = String.sub source start (stop - start)
    |> String.split_on_char '\n'
    |> List.map (fun line -> if String.ends_with ~suffix:"." line then
         String.sub line 0 (String.length line - 1) else line)
    |> String.concat "\n" in
  String.sub source 0 start ^ "           IF LIMIT-VALUE > 0\n" ^ block
    ^ "\n           END-IF." ^ String.sub source stop (String.length source - stop)

let test_terminal_loop _ =
  let source = read (fixture "perform_until_test" ".cabol") in
  loop_controls (terminal_loop source)

let test_nested_loop _ =
  let source = read (fixture "perform_until_test" ".cabol") in
  loop_controls (nested_loop source)

let test_range_fixture _ =
  let filename = fixture "evaluate_range_test" ".cabol" in
  List.iter (fun pretty ->
    let ast, text, mappings = compile ~pretty filename (read filename) in
    (* The pinned executable is the O1 lowering (ruling 25), not the CLI
       default: regenerating via update_all_sourcemaps.sh (now O3) breaks
       this pin — re-pin this one fixture at O1 instead. *)
    if not pretty then begin
      assert_equal ~msg:"range fixture executable is unchanged"
        (read (fixture "evaluate_range_test" ".uplc")) text;
      (* The working map must describe this O1 executable: the base had
         paired it with the O3 default map (pv11-case-pair-list review
         round 3, R3-F1), which a bounds check alone accepts. *)
      match !last_source_map with
      | None -> assert_failure "the O1 compile emitted no source map"
      | Some fresh ->
          (* The in-memory compile names the source relative to the dune
             test directory; the fixture names it from the repository root. *)
          let fresh =
            Str.global_replace (Str.regexp_string "\"../golden/sourcemaps/")
              "\"test/golden/sourcemaps/" fresh in
          assert_equal ~printer:(fun s -> s)
            ~msg:"range fixture working map equals the fresh O1 map"
            (map_without_file (String.trim fresh))
            (map_without_file (String.trim (read (fixture "evaluate_range_test" ".uplc.map"))))
    end;
    let clauses = List.concat_map (fun (s : A.statement A.node) -> match s.node with
      | A.EvaluateStmt {when_clauses; _} -> List.map fst when_clauses | _ -> []) (statements ast) in
    let bounds = List.concat_map (fun (c : A.value_or_condition A.node) -> match c.node with
      | A.RangeCond (A.OpInteger low, A.OpInteger high) -> [low,c.loc; high,c.loc]
      | _ -> []) clauses in
    (* The two inclusive comparisons bind each range endpoint as a
       lambda argument. Inspect the literal at that application. *)
    let operand = Str.regexp
      "[(]builtin lessThanEqualsInteger[)][ \n]+cir_v_[0-9_]+[ \n]+cir_v_[0-9_]+[] \n)]*[ \n]+\\((con integer \\([0-9]+\\))\\)" in
    let rec check start count =
      match (try Some (Str.search_forward operand text start) with Not_found -> None) with
      | None -> assert_equal ~msg:"six emitted authored comparisons" 6 count
      | Some _ ->
          let group = 1 in
          let n = Str.matched_group (group+1) text |> int_of_string in
          let offset = Str.group_beginning group and next = Str.match_end () in
          assert_owner "authored range" (List.assoc n bounds) (at_offset text mappings offset) (string_of_int n);
          check next (count+1)
    in check 0 0) [false; true]

module U = Cabol_uplc.Uplc_ast

(* The EVALUATE seams below used to call the legacy CPS producer directly.
   They now parse a real program, lower it through the CIR route, compile
   the resulting CPS, and check the branch each subject selects on the
   compiled artifact — pinning clause behavior, not legacy encodings. *)
let lower_cps filename source level =
  let ast = parse filename source in
  let policy =
    Cabol_common.Check_policy.with_d2_for_level level
      (Cabol_common.Check_policy.merge
         ~cli:Cabol_common.Check_policy.empty_cli
         ~source:ast.A.environment.node.check_directives)
  in
  match Cabol_cir.lower_cps ~source_path:filename ~policy ast with
  | Ok cps -> (ast, cps)
  | Error ds ->
      assert_failure (String.concat "\n" (List.map B.Diagnostic.to_string ds))

let compile_cps filename source level _ast cps =
  let input : B.Backend_input.t = {
    program = cps; source_files = [{path=filename; content=Some source}];
    field_strategy = B.Backend_input.No_fields;
    language_id="cardano-ir"; language_version="1"; purpose=None;
    source_map_locs=None;
  } in
  let config = {(B.Backend_config.default ()) with optimization=level} in
  let outcome = B.Compile.compile_from_cps config input in
  match outcome.artifacts with
  | None ->
      assert_failure (String.concat "\n"
        (List.map B.Diagnostic.to_string outcome.diagnostics))
  | Some artifact -> artifact

let evaluate_context subject =
  let i n = U.I (Z.of_int n) in
  let b text = U.B (Bytes.of_string text) in
  let constr tag fields = (U.Constr (Z.of_int tag, fields) : U.data) in
  let txinfo = constr 0 (List.init 16 (fun index -> i index)) in
  let script_info = constr 1 [constr 0 [b "txid"; i 0]; constr 0 [constr 0 []]] in
  constr 0 [txinfo; i subject; script_info]

let assert_evaluate_outcome expect_accept level filename source subject =
  let ast, cps = lower_cps filename source level in
  let artifact = compile_cps filename source level ast cps in
  let outcome =
    B.Eval_reference.evaluate_validator_with_data artifact
      (evaluate_context subject) in
  let label = Printf.sprintf "subject %d at %s" subject
    (Cabol_common.Optimization_level.to_string level) in
  if expect_accept then
    assert_bool (label ^ " must accept")
      (B.Eval_reference.is_unit_success outcome)
  else
    match outcome with
    | B.Eval_reference.Failure _ -> ()
    | _ -> assert_failure (label ^ " must reject, got "
        ^ B.Eval_reference.string_of_outcome outcome)

let evaluate_source ~subject_clause expected =
  Printf.sprintf {|
IDENTIFICATION DIVISION.
CONTRACT-ID. SEAM-EVALUATE.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-RESULT PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 TEST-TRANSACTION.
   10 FILLER PIC X(1).
05 TEST-SUBJECT PIC S9(18) USAGE COMP-5.
05 SCRIPT-INFO.
10 TEST-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
MAIN.
%s
    IF WS-RESULT = %d
        ACCEPT
    ELSE
        REJECT BECAUSE "EVALUATE branch mismatch"
    END-IF.

END CONTRACT SEAM-EVALUATE.
|}
    subject_clause expected

let test_value_and_range_desugaring _ =
  let source expected =
    evaluate_source expected
      ~subject_clause:{|
    EVALUATE TEST-SUBJECT
        WHEN 1
            MOVE 10 TO WS-RESULT
        WHEN 1 THRU 9
            MOVE 20 TO WS-RESULT
        WHEN OTHER
            MOVE 30 TO WS-RESULT
    END-EVALUATE.|}
  in
  List.iter (fun level ->
    (* The value clause wins over the overlapping range at subject 1;
       the range interior and both inclusive bounds select the range
       branch; subjects outside either select OTHER. A wrong expected
       result rejects, so acceptance pins the branch actually taken. *)
    List.iter (fun (subject, expected) ->
      assert_evaluate_outcome true level "selection.cabol"
        (source expected) subject)
      [(1, 10); (2, 20); (9, 20); (0, 30); (10, 30)];
    assert_evaluate_outcome false level "selection.cabol" (source 20) 1;
    assert_evaluate_outcome false level "selection.cabol" (source 10) 5)
    Cabol_common.Optimization_level.[O0; O1; O2; O3]

let rec value_origins origin = function
  | C.TLocated (loc, t) -> value_origins (Some loc) t
  | C.TValue value -> [value,origin]
  | C.TVar _ | C.TError _ -> []
  | C.TLet (_,a,b) | C.TLetCont (_,_,a,b) -> value_origins origin a @ value_origins origin b
  | C.TApp (f,args) -> value_origins origin f @ List.concat_map (value_origins origin) args
  | C.TContApp (_,args) | C.TPrimApp (_,args,_) -> List.concat_map (value_origins origin) args
  | C.TIf (a,b,c) -> List.concat_map (value_origins origin) [a;b;c]
    | C.TConstr (_, fields) -> List.concat_map (value_origins origin) fields
    | C.TCase (s, branches) ->
        value_origins origin s
        @ List.concat_map (value_origins origin) branches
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
  let source ~condition expected =
    evaluate_source expected
      ~subject_clause:(Printf.sprintf {|
    EVALUATE TRUE
        WHEN %s
            MOVE 10 TO WS-RESULT
        WHEN OTHER
            MOVE 20 TO WS-RESULT
    END-EVALUATE.|} condition)
  in
  (* The authored operands keep their roles: 3 < 8 selects the WHEN
     branch and the swapped 8 < 3 falls through to OTHER, at every
     level; expecting the opposite branch rejects. *)
  List.iter (fun level ->
    assert_evaluate_outcome true level "condition.cabol"
      (source ~condition:"3 IS LESS THAN 8" 10) 0;
    assert_evaluate_outcome false level "condition.cabol"
      (source ~condition:"3 IS LESS THAN 8" 20) 0;
    assert_evaluate_outcome true level "condition.cabol"
      (source ~condition:"8 IS LESS THAN 3" 20) 0;
    assert_evaluate_outcome false level "condition.cabol"
      (source ~condition:"8 IS LESS THAN 3" 10) 0)
    Cabol_common.Optimization_level.[O0; O1; O2; O3]

let scope_span line : A.loc =
  {filename="continuation-scope.cabol"; line_start=line; line_end=line;
   col_start=2; col_end=19}

let assert_scalar_scope term expected =
  let program : C.program = {name="continuation-scope"; params=[];
                            body=term; var_encodings=[]} in
  List.iter (fun level ->
    let actual = (Cabol_cps.Optimize.optimize_at_level level program).body in
    assert_equal ~msg:"each scalar retains its own producer or authored use"
      ~printer:(fun values -> String.concat "," (List.map (fun (_,loc) ->
        match loc with None -> "none" | Some l -> string_of_int l.A.line_start) values))
      expected (value_origins None actual);
    assert_bool "location changes preserve erased CPS semantics"
      (C.semantic_equal actual (Cabol_cps.Optimize.optimize_at_level level
        {program with body=C.strip_locations term}).body))
    Cabol_common.Optimization_level.[O1; O2; O3]

let test_wrapper_chain_scope _ =
  let first = scope_span 10 and second = scope_span 20 and use = scope_span 30 in
  let located l t = C.TLocated (l,t) in
  let wrappers = [located second;
    (fun t -> located second (located second t));
    (fun t -> located (scope_span 15) (located second t));
    (fun t -> located second (located A.dummy_loc t));
    (fun t -> located A.dummy_loc (located second t))] in
  List.iter (fun wrap ->
    List.iter (fun value ->
      let term = located first (C.TLet ("left", C.TValue value,
        wrap (C.TLet ("right", C.TValue value,
          C.TContApp ("consume", [C.TVar "left"; C.TVar "right";
            located use (C.TVar "left")]))))) in
      assert_scalar_scope term
        [value,Some first; value,Some second; value,Some use])
      C.[VInt 0; VInteger (Z.of_string "123456789012345678901");
         VString "same"; VByteString (Bytes.of_string "same"); VBool true; VUnit])
    wrappers

let test_continuation_scope _ =
  let producer = scope_span 10 and statement = scope_span 20 and use = scope_span 30 in
  let value = C.VInt 7 in
  List.iter (fun wrap ->
    let term = C.TLocated (producer, C.TLet ("left", C.TValue value,
      wrap (C.TLetCont ("display", ["trace_result"],
        C.TContApp ("consume", [C.TVar "left"; C.TLocated (use,C.TVar "left")]),
        C.TPrimApp (C.PTrace, [C.TVar "left"], "display"))))) in
    (* The DISPLAY operand is a use of that statement. Its appended
       continuation has a separate producer fallback and an explicit use. *)
    assert_scalar_scope term
      [value,Some producer; value,Some use; value,Some statement])
    [(fun t -> C.TLocated (statement,t));
     (fun t -> C.TLocated (statement,C.TLocated (statement,t)));
     (fun t -> C.TLocated (statement,C.TLocated (A.dummy_loc,t)))]

let test_wrapped_rhs_and_binders _ =
  let first = scope_span 10 and second = scope_span 20 in
  let wrapped t = C.TLocated (second,C.TLocated (second,t)) in
  let outer body = C.TLocated (first,C.TLet ("left",C.TValue (C.VInt 0),body)) in
  let alias = outer (wrapped (C.TLet ("right",C.TVar "left",
    C.TContApp ("consume",[C.TVar "left"; C.TVar "right"])))) in
  assert_scalar_scope alias [C.VInt 0,Some first; C.VInt 0,Some second];
  let cont = outer (wrapped (C.TLetCont ("k",["left"],C.THalt (C.TVar "left"),
    C.TContApp ("k",[C.TVar "left"])))) in
  assert_scalar_scope cont [C.VInt 0,Some second];
  let lambda param body = C.TApp (C.TValue (C.VBuiltin "lambda"),
    [wrapped (C.TVar param); body]) in
  let shadow = outer (lambda "left" (C.THalt (C.TVar "left"))) in
  assert_bool "wrapped lambda binder shadows scalar producer"
    (C.semantic_equal (Cabol_cps.Optimize.optimize_term shadow)
      (lambda "left" (C.THalt (C.TVar "left"))));
  let body = lambda "y" (C.THalt (C.TVar "x")) in
  let alias = C.TLet ("x",C.TVar "y",body) in
  assert_bool "alias capture remains unsafe"
    (not (Cabol_cps.Optimize.substitution_is_safe "x" (C.TVar "y") body));
  assert_bool "unsafe alias remains un-substituted"
    (C.semantic_equal alias (Cabol_cps.Optimize.optimize_term alias))

let loop_with_intervening statement =
  let source = read (fixture "perform_until_test" ".cabol") in
  Str.global_replace (Str.regexp_string "           MOVE 0 TO TOTAL.")
    (statement ^ "\n           MOVE 0 TO TOTAL.") source

let test_continue_loop _ = loop_controls (loop_with_intervening "           CONTINUE.")

let test_display_loop _ =
  loop_controls (loop_with_intervening "           DISPLAY 42.");
  let source = loop_with_intervening "           DISPLAY COUNTER." in
  loop_controls source;
  let ast = parse "scalar-loop.cabol" source in
  let use = List.find_map (fun (s : A.statement A.node) -> match s.node with
    | A.DisplayStmt (A.OpIdentifier _) -> Some s.loc | _ -> None) (statements ast)
    |> Option.get in
  let cps,_ = Cir_fixture.lower_with_locations ast in
  (* Inspect the actual DISPLAY operand at this CPS seam. The existing
     later UPLC optimizer removes this trace when its result is unused. *)
  let rec trace_arguments origin = function
    | C.TLocated (loc,t) -> trace_arguments (Some loc) t
    | C.TPrimApp (C.PTrace,args,_) -> List.concat_map (value_origins origin) args
    | C.TValue _ | C.TVar _ | C.TError _ -> []
    | C.TLet (_,a,b) | C.TLetCont (_,_,a,b) -> trace_arguments origin a @ trace_arguments origin b
    | C.TApp (f,args) -> trace_arguments origin f @ List.concat_map (trace_arguments origin) args
    | C.TContApp (_,args) | C.TPrimApp (_,args,_) -> List.concat_map (trace_arguments origin) args
    | C.TIf (a,b,c) -> List.concat_map (trace_arguments origin) [a;b;c]
    | C.TConstr (_, fields) ->
        List.concat_map (trace_arguments origin) fields
    | C.TCase (s, branches) ->
        trace_arguments origin s
        @ List.concat_map (trace_arguments origin) branches
    | C.TSelect (a,_) | C.THalt a -> trace_arguments origin a
  in
  assert_equal ~msg:"actual DISPLAY operand keeps its parsed statement use"
    [C.VInt 0,Some use]
    (trace_arguments None (Cabol_cps.Optimize.optimize_term cps.body))

let test_dynamic_index_authored_use _ =
  let filename = fixture "array_assign_dynamic_test" ".cabol" in
  List.iter (fun pretty ->
    let ast,text,mappings = compile ~pretty filename (read filename) in
    let use = List.find_map (fun (s : A.statement A.node) -> match s.node with
      | A.MoveStmt (_,A.OpArrayAccess (_, [A.OpIdentifier _])) -> Some s.loc
      | _ -> None) (statements ast) |> Option.get in
    let operand = Str.regexp "(builtin subtractInteger)[ \n]+\\((con integer 2)\\)[ \n]+(con integer 1)" in
    (* The fixture has a read and a write conversion. The generated write
       initializer follows the read initializer in this emitted term. Check
       both occurrences exist before selecting the write's operand. *)
    ignore (Str.search_forward operand text 0);
    let next = Str.match_end () in
    ignore (Str.search_forward operand text next);
    assert_owner "dynamic MOVE index is an authored use" use
      (at_offset text mappings (Str.group_beginning 1)) "2") [false;true]

let test_datum_replacement_authored_use _ =
  let filename = "../../examples/complex/hydra_channel.cabol" in
  List.iter (fun pretty ->
    let ast,text,mappings = compile ~pretty filename (read filename) in
    let use = List.find_map (fun (s : A.statement A.node) -> match s.node with
      | A.AssertStmt (A.AssertOutputDatumFrom _) -> Some s.loc
      | _ -> None) (statements ast) |> Option.get in
    let operand = Str.regexp "(builtin iData)[ \n]+\\((con integer 1)\\)" in
    let rec check start count =
      match (try Some (Str.search_forward operand text start) with Not_found -> None) with
      | None -> assert_equal ~msg:"two inlined PHASE replacement arguments" 2 count
      | Some _ ->
          let offset = Str.group_beginning 1 and next = Str.match_end () in
          assert_owner "datum replacement is an ASSERT use" use
            (at_offset text mappings offset) "1";
          check next (count+1)
    in check 0 0;
    let alias = Str.regexp "(builtin \\(bData\\|iData\\))[ \n]+\\(WS_NEW_[A-Za-z0-9_]+\\)" in
    let rec check_alias start count =
      match (try Some (Str.search_forward alias text start) with Not_found -> None) with
      | None -> assert_equal ~msg:"six inlined variable replacement operands" 6 count
      | Some _ ->
          let offset = Str.group_beginning 2 and next = Str.match_end () in
          assert_equal ~msg:"variable aliases keep their ASSERT use"
            use (fst (at_offset text mappings offset));
          check_alias next (count+1)
    in check_alias 0 0) [false;true]

let test_equivalent_array_updates _ =
  let original = read (fixture "array_assign_dynamic_test" ".cabol") in
  List.iter (fun update ->
    let source = Str.global_replace (Str.regexp_string "MOVE 99 TO NUMS(WS-IDX)") update original in
    List.iter (fun pretty ->
      let ast,text,mappings = compile ~pretty "array-operation.cabol" source in
      let use = List.find_map (fun (s : A.statement A.node) -> match s.node with
        | A.AddStmt {dest=A.OpArrayAccess _; _}
        | A.SubtractStmt {dest=A.OpArrayAccess _; _} -> Some s.loc
        | _ -> None) (statements ast) |> Option.get in
      let conversion = Str.regexp "(builtin subtractInteger)[ \n]+\\((con integer 2)\\)[ \n]+(con integer 1)" in
      let rec conversions start acc =
        match (try Some (Str.search_forward conversion text start) with Not_found -> None) with
        | None -> List.rev acc
        | Some _ ->
            let offset = Str.group_beginning 1 and next = Str.match_end () in
            conversions next (at_offset text mappings offset :: acc)
      in
      let operands = conversions 0 [] in
      (* ADD/SUBTRACT read the indexed value and then write it back. The
         later IF adds one separate read. Neither update operand is owned
         by the variable's declaration or that following condition. *)
      assert_equal ~msg:"read, write and later IF index conversions" 3 (List.length operands);
      let authored = List.filter (fun (loc,_) -> loc = use) operands in
      assert_equal ~msg:"both array update index uses keep the statement span" 2 (List.length authored);
      List.iter (fun operand -> assert_owner "array arithmetic index use" use operand "2") authored)
      [false;true]) ["ADD 7 TO NUMS(WS-IDX)"; "SUBTRACT 7 FROM NUMS(WS-IDX)"]

let test_bytes_datum_replacement_use _ =
  let filename = "../../examples/complex/hydra_channel.cabol" in
  let source = read filename |> Str.global_replace
    (Str.regexp "MOVE NEW-DIGEST[ ]+TO WS-NEW-DIGEST")
    "MOVE \"stampCCCCCCCCCCCCCCCCCCCCCCCCCCC\" TO WS-NEW-DIGEST" in
  List.iter (fun pretty ->
    let ast,text,mappings = compile ~pretty "bytes-datum.cabol" source in
    let use = List.find_map (fun (s : A.statement A.node) -> match s.node with
      | A.AssertStmt (A.AssertOutputDatumFrom _) -> Some s.loc
      | _ -> None) (statements ast) |> Option.get in
    let operand = Str.regexp "(builtin bData)[ \n]+\\((con bytestring #7374616d70434343434343434343434343434343434343434343434343434343)\\)" in
    let rec check start count =
      match (try Some (Str.search_forward operand text start) with Not_found -> None) with
      | None -> assert_equal ~msg:"two inlined byte-string field replacements" 2 count
      | Some _ ->
          let offset = Str.group_beginning 1 and next = Str.match_end () in
          assert_owner "byte-string datum field use" use
            (at_offset text mappings offset) "?";
          check next (count+1)
    in check 0 0) [false;true]

let () = run_test_tt_main ("CPS producer seams" >::: [
  "independent loop scalar producers" >:: test_loop;
  "shifted renamed reordered scalar producers" >:: test_shifted_reordered_loop;
  "authored range bounds" >:: test_range_fixture;
  "value and range desugaring across levels" >:: test_value_and_range_desugaring;
  "scalar fallback and explicit use across value types" >:: test_scalar_scope_and_explicit_use;
  "located replacements and shadowing" >:: test_explicit_replacement_and_shadowing;
  "explicit WHEN condition remains precise" >:: test_explicit_when_condition;
  "complete binding wrapper chain" >:: test_wrapper_chain_scope;
  "located continuation and authored operand" >:: test_continuation_scope;
  "wrapped RHS uses and binders" >:: test_wrapped_rhs_and_binders;
  "CONTINUE before independent loop scalar" >:: test_continue_loop;
  "DISPLAY operand versus appended loop" >:: test_display_loop;
  "terminal loop keeps implicit initializer producers" >:: test_terminal_loop;
  "nested IF preserves child sequence boundaries" >:: test_nested_loop;
  "dynamic-index MOVE retains authored use" >:: test_dynamic_index_authored_use;
  "ADD and SUBTRACT indexed consumers" >:: test_equivalent_array_updates;
  "byte-string datum field consumer" >:: test_bytes_datum_replacement_use;
  "datum replacement retains authored use" >:: test_datum_replacement_authored_use;
])
