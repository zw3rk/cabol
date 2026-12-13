(** Constant occurrences must retain their own producers, including after
    substitution. Equal values in separate statements are not one source name. *)
open OUnit2

module A = Cabol_common.Ast
module C = Cabol_cps.Cps_ast
module U = Cabol_uplc.Uplc_ast
module O = Cabol_uplc.Optimize
module S = Cabol_uplc.Span_final_complete
module F = Cabol_uplc.Span_flatten_stack
module B = Cabol_backend

let loc line column =
  A.{ filename = "constant-origin.cabol"; line_start = line; line_end = line;
      col_start = column; col_end = column + 1 }

let integer n = U.Constant (U.Integer (Z.of_int n))
let located origin term = U.TLocated (origin, term)
let levels = Cabol_common.Optimization_level.[O0; O1; O2; O3]

let rec erase = function
  | U.TLocated (_, term) -> erase term
  | U.Apply (f, x) -> U.Apply (erase f, erase x)
  | U.Lambda (n, body) -> U.Lambda (n, erase body)
  | U.Delay body -> U.Delay (erase body)
  | U.Force body -> U.Force (erase body)
  | U.Case (c, bs) -> U.Case (erase c, List.map erase bs)
  | U.Constr (tag, fields) -> U.Constr (tag, List.map erase fields)
  | (U.Var _ | U.Constant _ | U.Builtin _ | U.Error) as term -> term

let text term = Cabol_uplc.Uplc_pp.string_of_program_compact (U.mk_program term)

let render ?(loc_map=[]) term =
  S.generate_complete ~loc_map ~synthetic_names:(Hashtbl.create 1) term

let occurrences name mappings =
  List.filter_map (function
    | F.SourceMapping { name = Some actual; loc; _ } when actual = name -> Some loc
    | _ -> None) mappings

let assert_origins name expected mappings =
  let actual = occurrences name mappings in
  let positions = List.map (fun l -> l.A.line_start, l.col_start) in
  assert_equal ~msg:(name ^ " occurrence origins")
    ~printer:(fun xs -> String.concat ", " (List.map (fun (l, c) ->
      Printf.sprintf "%d:%d" l c) xs))
    (positions expected) (positions actual)

let generated term =
  (Cabol_uplc.Codegen_textual.generate_validator_program ["ctx"] term).term

let test_codegen_constant_origin _ =
  List.iter (fun value ->
    let producer = loc 32 11 in
    let term = generated (C.TLocated (producer, C.TValue value)) in
    let _, mappings = render term in
    let name = match value with C.VInt _ -> "42" | C.VString _ -> "payload" | _ -> assert false in
    assert_origins name [producer] mappings)
    [C.VInt 42; C.VString "payload"]

let test_equal_values_keep_separate_owners _ =
  let declaration = loc 15 10 and move = loc 32 11 and use = loc 33 41 in
  let term = U.Apply (U.Apply (U.Builtin U.EqualsInteger,
      located move (integer 42)), located use (integer 42)) in
  let tables = [["const_42", declaration; "EXPECTED", declaration];
                ["EXPECTED", declaration; "const_42", declaration]] in
  List.iter (fun loc_map ->
    let _, mappings = render ~loc_map term in
    assert_origins "42" [move; use] mappings;
    assert_equal ~msg:"equal-valued declaration must not rename either literal"
      [] (occurrences "EXPECTED" mappings)) tables

let test_unlocated_value_does_not_borrow_a_name _ =
  let declaration = loc 15 10 and enclosing = loc 30 7 in
  let _, mappings = render
    ~loc_map:["_program", enclosing; "const_0", declaration; "WS-FLAG", declaration]
    (integer 0) in
  assert_origins "0" [enclosing] mappings;
  assert_equal [] (occurrences "WS-FLAG" mappings)

let test_substitution_preserves_constant_producer _ =
  let producer = loc 32 11 and use = loc 39 14 in
  let x = U.Name ("x", 1) in
  let replacement = located producer (integer 5) in
  List.iter (fun substitute ->
    let result = substitute replacement (located use (U.Var x)) in
    let _, mappings = render result in
    assert_origins "5" [producer] mappings;
    assert_equal (text replacement) (text result))
    [O.uplc_subst "x"; O.uplc_subst_name x]

let test_identity_preserves_constant_producer _ =
  let producer = loc 32 11 and use = loc 39 14 in
  let x = U.Name ("x", 1) in
  let term = U.Apply (U.Lambda (x, located use (U.Var x)),
      located producer (integer 11)) in
  List.iter (fun level ->
    let actual = O.optimize_at_level level term in
    assert_equal ~msg:"constant provenance must not hide an identity redex"
      (text (O.optimize_at_level level (erase term))) (text actual);
    let _, mappings = render actual in
    assert_origins "11" [producer] mappings) levels

let test_constant_redexes_remain_transparent _ =
  let here = loc 10 2 in
  let c constant = U.Constant constant in
  let bin op x y = U.Apply (U.Apply (U.Builtin op, located here x), located here y) in
  let terms =
    List.map (fun op -> bin op (integer 6) (integer 2))
      U.[AddInteger; SubtractInteger; MultiplyInteger; DivideInteger;
         EqualsInteger; LessThanInteger; LessThanEqualsInteger]
    @ [bin U.DivideInteger (integer 6) (integer 0);
       bin U.AppendByteString (c (U.ByteString (Bytes.of_string "a"))) (c (U.ByteString (Bytes.of_string "b")));
       bin U.EqualsByteString (c (U.ByteString (Bytes.of_string "a"))) (c (U.ByteString (Bytes.of_string "a")));
       bin U.EqualsString (c (U.String "a")) (c (U.String "a"));
       bin U.EqualsData (c (U.Data (U.I Z.one))) (c (U.Data (U.I Z.one)))]
    @ List.concat_map (fun op -> [bin op (integer 0) (U.Var (U.Name ("ctx", 0)));
                                 bin op (U.Var (U.Name ("ctx", 0))) (integer 0)])
        U.[AddInteger; SubtractInteger]
    @ List.concat_map (fun op -> [bin op (integer 1) (U.Var (U.Name ("ctx", 0)));
                                 bin op (U.Var (U.Name ("ctx", 0))) (integer 1)])
        U.[MultiplyInteger; DivideInteger]
    @ List.map (fun b -> U.Force (U.Apply (U.Apply (U.Apply
        (U.Force (U.Builtin U.IfThenElse), located here (c (U.Bool b))),
        U.Delay (located here (integer 7))), U.Delay (located here (integer 8))))) [true; false]
  in
  List.iteri (fun i term -> List.iter (fun level ->
    U.reset_names ();
    let expected = text (O.optimize_at_level level (erase term)) in
    U.reset_names ();
    let actual = text (O.optimize_at_level level term) in
    assert_equal ~msg:(Printf.sprintf "redex %d at %s" i
      (Cabol_common.Optimization_level.to_string level)) ~printer:Fun.id expected actual) levels) terms

let read_file path =
  let channel = open_in_bin path in
  Fun.protect ~finally:(fun () -> close_in channel)
    (fun () -> really_input_string channel (in_channel_length channel))

let fixture_path fixture suffix =
  Printf.sprintf "../golden/sourcemaps/%s/%s%s" fixture fixture suffix

let compile_fixture_with ~optimization ~check_baseline fixture =
  let filename = fixture_path fixture ".cabol" in
  let program = Cabol_parser.Parse.parse_file_exn filename in
  (* Pass the effective level to the transform: the backend lowers at
     [optimization], so the transform must resolve D2 at the same level.
     [None] keeps every named check (library default), which is a different
     lowering than the CLI/production path and its pinned baselines. *)
  let cps, _ =
    Cir_fixture.lower_with_locations
      ~optimization:(Some optimization) program
  in
  let decl_locs, _ = Cabol_cps.Add_locations_enhanced.build_split_loc_map program in
  let config = {(B.Backend_config.default ()) with pretty = false; emit_source_map = true; optimization} in
  (* Use the production IR backend configuration, including its
     Data round trips and name-to-location bindings. *)
  let policy = Cabol_common.Check_policy.merge
      ~cli:Cabol_common.Check_policy.empty_cli
      ~source:program.A.environment.node.check_directives in
  let outcome =
    match Cabol_cir.compile ~source_path:filename ~policy config program with
    | Ok result -> result
    | Error ds ->
        assert_failure (String.concat "\n" (List.map B.Diagnostic.to_string ds))
  in
  match outcome.artifacts with
  | None -> assert_failure (String.concat "\n" (List.map B.Diagnostic.to_string outcome.diagnostics))
  | Some artifact ->
      (if check_baseline then
        assert_equal ~msg:(fixture ^ " executable baseline must stay exact")
          ~printer:Fun.id (read_file (fixture_path fixture ".uplc")) artifact.uplc_text);
      let derived = Cabol_cps.Add_locations_enhanced.cps_binding_locations
        (Cabol_cps.Optimize.optimize_at_level config.optimization cps).body in
      let loc_map = decl_locs @ List.filter (fun (name, _) -> not (List.mem_assoc name decl_locs)) derived in
      let printed, mappings = render ~loc_map artifact.uplc_program.term in
      assert_equal ~msg:"occurrence inspection uses the exact emitted text" artifact.uplc_text printed;
      artifact.uplc_text, mappings

let compile_fixture fixture =
  compile_fixture_with ~optimization:Cabol_common.Optimization_level.default
    ~check_baseline:true fixture

(* Ruling 25: map-content fidelity pins the O1 lowering. The tracked
   bytes are the O3 default, so callers keep one O3 baseline compile. *)
let compile_fixture_o1 fixture =
  compile_fixture_with ~optimization:Cabol_common.Optimization_level.O1
    ~check_baseline:false fixture

let constants_after prefix text mappings =
  let needle = prefix ^ "(con integer " in
  let start = ref 0 in
  let rec find acc =
    try
      let index = Str.search_forward (Str.regexp_string needle) text !start + String.length prefix in
      start := index + 1;
      let matching = List.filter_map (function
        | F.SourceMapping {pos; loc; name; _} when pos.line = 1 && pos.column = index -> Some (loc, name)
        | _ -> None) mappings in
      find (acc @ matching)
    with Not_found -> acc
  in
  find []

let assert_literal_producers fixture expected =
  let text, mappings = compile_fixture fixture in
  let actual = constants_after "[(builtin iData) " text mappings in
  List.iter (fun (value, line) ->
    let matches = List.filter (fun (_, name) -> name = Some value) actual in
    assert_bool (fixture ^ " emitted iData " ^ value) (matches <> []);
    List.iter (fun (origin, _) ->
      assert_equal ~msg:(fixture ^ " literal " ^ value ^ " must belong to its MOVE")
        ~printer:string_of_int line origin.A.line_start) matches) expected

let test_array_same_value_control _ =
  (* The comparison operand is the expected-value variable's declaration
     constant, bound by Cardano IR at its VALUE clause; the MOVE literal
     is the independent producer at [line]. The two equal-valued
     producers must stay distinct and attributed to their own sites. *)
  List.iter (fun (fixture, value, line, decl_line) ->
    assert_literal_producers fixture [value, line];
    let _, mappings = compile_fixture fixture in
    let origins = occurrences value mappings in
    assert_bool "distinct comparison constant keeps its declaration producer"
      (List.exists (fun l -> l.A.line_start = decl_line) origins);
    assert_bool "equal-value producer swap must not pass"
      (List.exists (fun l -> l.A.line_start = line) origins))
    ["array_assign_test", "42", 32, 15;
     "array_assign_dynamic_test", "99", 34, 16]

let test_array_continuation_control _ =
  List.iter (fun (fixture, expected) -> assert_literal_producers fixture expected)
    ["inspect_all_test", ["5", 36; "11", 34];
     "search_all_test", ["20", 36; "10", 34; "5", 33];
     "search_test", ["17", 35; "11", 33; "7", 32]]

let test_preamble_zero_control _ =
  let _baseline = compile_fixture "size_error_test" in
  let text, mappings = compile_fixture_o1 "size_error_test" in
  (* Check every zero tag, including the declared record validation.
     The IR gives all tag binders the same fresh-name prefix. *)
  let pattern = Str.regexp "\\[(builtin equalsInteger) cir_tag_[0-9_]+ (con integer 0)" in
  let rec check start count =
    match Str.search_forward pattern text start with
    | exception Not_found ->
        assert_equal ~msg:"all preamble tag zeros" ~printer:string_of_int 4 count
    | _ ->
        let stop = Str.match_end () in
        let column = stop - String.length "(con integer 0)" in
        let actual = List.filter_map (function
          | F.SourceMapping {pos; loc; name; _} when pos.line = 1 && pos.column = column ->
              Some (loc, name)
          | _ -> None) mappings in
        (match actual with
         | [origin, name] ->
             assert_equal (Some "0") name;
             assert_equal ~msg:"protocol zero belongs to preamble, not WS VALUE 0"
               ~printer:string_of_int 30 origin.A.line_start
         | _ -> assert_failure "expected exactly one tag-constant occurrence");
        check stop (count + 1)
  in
  check 0 0

let test_constant_only_comparison_control _ =
  let _baseline = compile_fixture "test_replace_directive" in
  let _, mappings = compile_fixture_o1 "test_replace_directive" in
  let origins = occurrences "12345" mappings in
  assert_equal ~msg:"both comparison operands remain mapped" 2 (List.length origins);
  List.iter (fun origin ->
    assert_bool "comparison operands keep MOVE/IF origin, never paragraph fallback"
      (List.mem origin.A.line_start [36; 37])) origins;
  (* Lines 36 and 37 since the fixture gained its SCRIPT-PURPOSE paragraph
     (explicit-purpose lane): MOVE 12345 and IF … = 12345. *)
  assert_bool "authored RHS literal retains IF origin"
    (List.exists (fun origin -> origin.A.line_start = 37) origins)

let () = run_test_tt_main ("constant provenance" >::: [
  "codegen constant producer" >:: test_codegen_constant_origin;
  "equal values have separate owners" >:: test_equal_values_keep_separate_owners;
  "unlocated constant has no borrowed variable name" >:: test_unlocated_value_does_not_borrow_a_name;
  "substitution keeps constant producer" >:: test_substitution_preserves_constant_producer;
  "identity keeps constant producer O0..O3" >:: test_identity_preserves_constant_producer;
  "constant redex text O0..O3" >:: test_constant_redexes_remain_transparent;
  "array equal-value producer/use controls" >:: test_array_same_value_control;
  "array producer/continuation controls" >:: test_array_continuation_control;
  "protocol zero/WS declaration controls" >:: test_preamble_zero_control;
  "constant-only comparison control" >:: test_constant_only_comparison_control;
])
