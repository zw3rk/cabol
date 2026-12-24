open OUnit2

module A = Cabol_common.Ast
module C = Cabol_cps.Cps_ast
module U = Cabol_uplc.Uplc_ast
module O = Cabol_uplc.Optimize
module S = Cabol_uplc.Span_final_complete
module F = Cabol_uplc.Span_flatten_stack

let loc line col =
  A.{ filename = "provenance.cbl"; line_start = line; line_end = line;
      col_start = col; col_end = col + 1 }

let named_locs name mappings =
  List.filter_map
    (function
      | F.SourceMapping { loc; name = Some actual; _ } when actual = name ->
          Some loc
      | _ -> None)
    mappings

let render ?(loc_map = []) ?(use_locs = []) term =
  S.generate_complete ~loc_map ~use_locs ~synthetic_names:(Hashtbl.create 1)
    term

let rec erase_locations = function
  | U.TLocated (_, term) -> erase_locations term
  | U.Delay term -> U.Delay (erase_locations term)
  | U.Lambda (name, body) -> U.Lambda (name, erase_locations body)
  | U.Apply (f, x) -> U.Apply (erase_locations f, erase_locations x)
  | U.Force term -> U.Force (erase_locations term)
  | U.Case (c, bs) -> U.Case (erase_locations c, List.map erase_locations bs)
    | U.Constr (tag, fields) ->
        U.Constr (tag, List.map erase_locations fields)
  | (U.Var _ | U.Constant _ | U.Error | U.Builtin _) as term -> term

let variable_origins term =
  let rec walk inherited acc = function
    | U.TLocated (origin, term) -> walk (Some origin) acc term
    | U.Var (U.Name (name, _)) -> (name, inherited) :: acc
    | U.Var (U.DeBruijn _) | U.Constant _ | U.Error | U.Builtin _ -> acc
    | U.Delay term | U.Force term -> walk inherited acc term
    | U.Lambda (_, body) -> walk inherited acc body
    | U.Apply (f, x) -> walk inherited (walk inherited acc f) x
    | U.Case (c, bs) ->
        List.fold_left (walk inherited) (walk inherited acc c) bs
    | U.Constr (_, fs) -> List.fold_left (walk inherited) acc fs
  in
  List.rev (walk None [] term)

let test_codegen_retains_cps_location _ =
  let origin = loc 7 3 in
  match
    (Cabol_uplc.Codegen_textual.generate_validator_program [ "ctx" ]
       (C.TLocated (origin, C.TVar "ctx"))).term
  with
  | U.Lambda (_, U.TLocated (actual, U.Var _)) -> assert_equal origin actual
  | actual ->
      assert_failure
        ("located CPS origin was erased by UPLC codegen: "
        ^ Cabol_uplc.Uplc_pp.string_of_term actual)

let generated_body term =
  match
    (Cabol_uplc.Codegen_textual.generate_validator_program [ "ctx" ] term).term
  with
  | U.Lambda (_, body) -> body
  | term -> assert_failure ("expected validator lambda: " ^
      Cabol_uplc.Uplc_pp.string_of_term term)

let test_codegen_inherits_enclosing_origin _ =
  let outer = loc 12 4 in
  let cps =
    C.TLocated
      (outer, C.TLet ("x", C.TVar "ctx", C.THalt (C.TVar "x")))
  in
  let origins = variable_origins (generated_body cps) in
  assert_equal 2 (List.length origins);
  List.iter
    (fun (_name, origin) -> assert_equal (Some outer) origin)
    origins

let test_codegen_nested_origin_overrides_without_crossing_siblings _ =
  let outer = loc 12 4 and nested = loc 19 7 in
  let cps =
    C.TLocated
      (outer,
       C.TLet
         ("x", C.TLocated (nested, C.TVar "ctx"), C.THalt (C.TVar "x")))
  in
  match variable_origins (generated_body cps) with
  | [ (_bound_use, Some outer_actual); (_ctx_use, Some nested_actual) ] ->
      assert_equal outer outer_actual;
      assert_equal nested nested_actual
  | _ -> assert_failure "nested location did not override only its subtree"

let test_text_and_evaluation_ignore_provenance _ =
  let raw = U.Lambda (U.Name ("ctx", 1), U.Var (U.Name ("ctx", 1))) in
  let located = U.TLocated (loc 2 1, raw) in
  assert_equal
    (Cabol_uplc.Uplc_pp.string_of_program (U.mk_program raw))
    (Cabol_uplc.Uplc_pp.string_of_program (U.mk_program located));
  assert_equal
    (Cabol_uplc.Uplc_pp.string_of_program_compact (U.mk_program raw))
    (Cabol_uplc.Uplc_pp.string_of_program_compact (U.mk_program located));
  assert_bool "located unit evaluates like raw unit"
    (Cabol_backend.Eval_reference.is_unit_success
       (Cabol_backend.Eval_reference.run
          (U.mk_program (U.TLocated (loc 3 1, U.Constant U.Unit)))))

let test_exact_occurrences_survive_reorder_and_dce _ =
  let early = loc 2 1 and late = loc 8 3 in
  let ctx = U.Name ("ctx", 1) and unused = U.Name ("unused", 2) in
  (* A CPS let prints its body before its value in UPLC. O1+ then deletes the
     unused value. Each retained occurrence must keep its own origin. *)
  let term =
    U.Apply
      (U.Lambda (unused, U.TLocated (late, U.Var ctx)),
       U.TLocated (early, U.Var ctx))
  in
  List.iter
    (fun level ->
      let optimized = O.optimize_at_level level term in
      let raw_optimized = O.optimize_at_level level (erase_locations term) in
      assert_equal
        ~msg:("serialized UPLC is unchanged at "
             ^ Cabol_common.Optimization_level.to_string level)
        (Cabol_uplc.Uplc_pp.string_of_program_compact
           (U.mk_program raw_optimized))
        (Cabol_uplc.Uplc_pp.string_of_program_compact
           (U.mk_program optimized));
      let _, mappings = render optimized in
      let expected =
        match level with
        | Cabol_common.Optimization_level.O0 -> [ late; early ]
        | O1 | O2 | O3 -> [ late ]
      in
      assert_equal
        ~msg:("exact ctx origins at "
             ^ Cabol_common.Optimization_level.to_string level)
        expected (named_locs "ctx" mappings))
    [ Cabol_common.Optimization_level.O0; O1; O2; O3 ]

let test_explicit_definition_allows_derived_use _ =
  let declaration = loc 11 5 and derived = loc 22 7 in
  let ctx = U.Name ("ctx", 1) in
  let _, mappings =
    render ~loc_map:[ ("ctx", declaration) ]
      (U.TLocated (derived, U.Var ctx))
  in
  assert_equal [ derived ] (named_locs "ctx" mappings)

let test_explicit_use_policy_stays_authoritative _ =
  let explicit = loc 11 5 and derived = loc 22 7 in
  let ctx = U.Name ("ctx", 1) in
  let _, mappings =
    render ~loc_map:[ ("ctx", loc 1 1) ] ~use_locs:[ ("ctx", explicit) ]
      (U.TLocated (derived, U.Var ctx))
  in
  assert_equal [ explicit ] (named_locs "ctx" mappings)

let test_recursive_shipped_route_stays_semantically_transparent _ =
  let outcome =
    Cabol_backend.Residual_list_rec.compile_recursive_fold ~threshold:40
      ~items:(List.init 9 (fun i -> i + 1)) ()
  in
  match outcome.artifacts with
  | Some artifacts ->
      assert_bool "recursive route still evaluates to unit"
        (Cabol_backend.Eval_reference.is_unit_success
           (Cabol_backend.Eval_reference.evaluate_validator artifacts))
  | None ->
      assert_failure
        (String.concat "\n"
           (List.map Cabol_backend.Diagnostic.to_string outcome.diagnostics))

let test_identity_preserves_retained_use _ =
  let argument = loc 10 2 and retained = loc 20 4 in
  let cps = C.TLocated (retained, C.TLet ("x",
      C.TLocated (argument, C.TVar "ctx"), C.THalt (C.TVar "x"))) in
  let generated = generated_body cps in
  assert_equal ["x", Some retained; "ctx", Some argument]
    (variable_origins (O.optimize_at_level Cabol_common.Optimization_level.O0 generated));
  List.iter (fun level ->
    let optimized = O.optimize_at_level level generated in
    assert_equal ["ctx", Some retained] (variable_origins optimized);
    assert_equal
      (Cabol_uplc.Uplc_pp.string_of_term (O.optimize_at_level level (erase_locations generated)))
      (Cabol_uplc.Uplc_pp.string_of_term optimized))
    Cabol_common.Optimization_level.[O1; O2; O3]

let test_unlocated_identity_keeps_argument_origin _ =
  let origin = loc 10 2 in
  let cps = C.TLet ("x", C.TLocated (origin, C.TVar "ctx"), C.THalt (C.TVar "x")) in
  let generated = generated_body cps in
  assert_equal ["ctx", Some origin]
    (variable_origins (O.optimize_identity_applications generated))

(* Wave-5A 3c: span-final constant printing matches [Uplc_pp]:
   list/pair elements are bare payloads and pairs are balanced. *)
let test_span_constant_list_pair _ =
  let pp c =
    let buf = Buffer.create 64 in
    let fmt = Format.formatter_of_buffer buf in
    Cabol_uplc.Uplc_pp.pp_constant fmt c;
    Format.pp_print_flush fmt ();
    Buffer.contents buf
  in
  let cases =
    [
      U.List (U.TyInteger, [ U.Integer (Z.of_int 1); U.Integer (Z.of_int 2) ]);
      U.List (U.TyInteger, []);
      U.Pair (U.TyInteger, U.TyInteger, U.Integer (Z.of_int 3), U.Integer (Z.of_int 4));
      U.List
        ( U.TyPair (U.TyInteger, U.TyBool),
          [
            U.Pair (U.TyInteger, U.TyBool, U.Integer (Z.of_int 1), U.Bool true);
            U.Pair (U.TyInteger, U.TyBool, U.Integer (Z.of_int 2), U.Bool false);
          ] );
      U.Pair
        ( U.TyList U.TyInteger,
          U.TyString,
          U.List (U.TyInteger, [ U.Integer (Z.of_int 9) ]),
          U.String "hi" );
    ]
  in
  List.iter
    (fun c ->
      let text, _ = render (U.Constant c) in
      assert_equal
        ~msg:(Printf.sprintf "span==pp expected=%s got=%s" (pp c) text)
        ("(program 1.1.0 " ^ pp c ^ ")")
        text)
    cases;
  (* -: the exact pre-fix malformed spellings are gone. *)
  assert_equal "(program 1.1.0 (con (list integer) [1, 2]))"
    (fst
       (render
          (U.Constant
             (U.List
                ( U.TyInteger,
                  [ U.Integer (Z.of_int 1); U.Integer (Z.of_int 2) ] )))));
  assert_equal "(program 1.1.0 (con (pair integer integer) (3, 4)))"
    (fst
       (render
          (U.Constant
             (U.Pair
                ( U.TyInteger,
                  U.TyInteger,
                  U.Integer (Z.of_int 3),
                  U.Integer (Z.of_int 4) )))))

let suite =
  "uplc provenance"
  >::: [
         "codegen retains CPS origin" >:: test_codegen_retains_cps_location;
         "codegen inherits enclosing origin"
         >:: test_codegen_inherits_enclosing_origin;
         "nested origin overrides without crossing siblings"
         >:: test_codegen_nested_origin_overrides_without_crossing_siblings;
         "text and evaluation are transparent"
         >:: test_text_and_evaluation_ignore_provenance;
         "exact occurrences survive reorder and DCE O0..O3"
         >:: test_exact_occurrences_survive_reorder_and_dce;
         "explicit definition allows derived use"
         >:: test_explicit_definition_allows_derived_use;
         "explicit use policy remains authoritative"
         >:: test_explicit_use_policy_stays_authoritative;
         "recursive shipped route stays semantically transparent"
         >:: test_recursive_shipped_route_stays_semantically_transparent;
         "identity keeps retained use O1..O3" >:: test_identity_preserves_retained_use;
         "unlocated identity keeps argument origin" >:: test_unlocated_identity_keeps_argument_origin;
         "span-final list/pair constants" >:: test_span_constant_list_pair;
       ]

let () = run_test_tt_main suite
