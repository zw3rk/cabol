open OUnit2
open Cabol_cps
open Cps_ast

module Optimization_level = Cabol_common.Optimization_level

let loc filename line : Cabol_common.Ast.loc =
  {
    filename;
    line_start = line;
    line_end = line;
    col_start = line;
    col_end = line + 1;
  }

let outer_loc = loc "located.cps" 10
let inner_loc = loc "located.cps" 20
let use_loc = loc "located.cps" 30
let origin_loc = loc "located.cps" 40

let assert_loc_equal ?(msg = "locations differ") expected actual =
  assert_equal ~msg ~printer:(fun location ->
      Printf.sprintf "%s:%d:%d-%d:%d" location.Cabol_common.Ast.filename
        location.line_start location.col_start location.line_end location.col_end)
    expected actual

let assert_nearest ?msg expected term =
  match (expected, nearest_loc term) with
  | None, None -> ()
  | Some expected, Some actual -> assert_loc_equal ?msg expected actual
  | None, Some _ -> assert_failure "expected raw CPS without a location"
  | Some _, None -> assert_failure "expected a CPS location"

let raw_term =
  TLet
    ( "x",
      TValue (VInt 2),
      TLetCont
        ( "sum_k",
          [ "sum" ],
          THalt (TVar "sum"),
          TPrimApp (PAdd, [ TVar "x"; TValue (VInt 3) ], "sum_k") ) )

let test_representation_round_trip _ =
  let wrapped = located outer_loc raw_term in
  match wrapped with
  | TLocated (actual_loc, actual_term) ->
      assert_loc_equal outer_loc actual_loc;
      assert_equal raw_term actual_term
  | _ -> assert_failure "located did not construct TLocated"

let test_nearest_location _ =
  assert_nearest None raw_term;
  assert_nearest (Some outer_loc)
    (located outer_loc (located inner_loc raw_term));
  assert_nearest (Some inner_loc) (located inner_loc raw_term)

let test_strip_and_semantic_equality _ =
  let nested =
    located outer_loc
      (TLet
         ( "x",
           located inner_loc (TValue (VInt 2)),
           located use_loc (THalt (located origin_loc (TVar "x"))) ))
  in
  assert_equal
    (TLet ("x", TValue (VInt 2), THalt (TVar "x")))
    (strip_locations nested);
  assert_bool "recursive location wrappers are semantically transparent"
    (semantic_equal nested
       (TLet ("x", TValue (VInt 2), THalt (TVar "x"))));
  assert_bool "different semantics remain unequal"
    (not (semantic_equal nested (THalt (TValue (VInt 2)))))

let test_printer_is_location_insensitive _ =
  let printed = Cps_pp.term_to_string raw_term in
  assert_equal ~printer:Fun.id printed
    (Cps_pp.term_to_string
       (located outer_loc (located inner_loc raw_term)))

let test_builder_retains_exact_locations _ =
  let sp = Cabol_backend.Cps_builder.synthetic_span ~filename:"builder" () in
  let loc : Cabol_common.Ast.loc =
    { filename=sp.filename; line_start=sp.line_start; line_end=sp.line_end;
      col_start=sp.col_start; col_end=sp.col_end }
  in
  let built =
    Cabol_backend.Cps_builder.halt sp (Cabol_backend.Cps_builder.int sp 7)
  in
  assert_nearest (Some loc) built;
  assert_equal (TLocated (loc, THalt (TLocated (loc, TValue (VInt 7))))) built

let test_validator_carries_locations_field_analysis_ignores_them _ =
  let raw_bad : program =
    { name = "bad"; params = []; body = THalt (TVar "free"); var_encodings = [] }
  in
  let located_bad =
    { raw_bad with body = located outer_loc (THalt (located use_loc (TVar "free"))) }
  in
  (* Lane 69 r20: the validator still reports the same free variable
     in both shapes, but the located shape now carries the nearest
     source span of the first occurrence (the backend reports it
     located) while the raw shape carries none. *)
  assert_equal
    [ Cps_validator.FreeVar ("free", None) ]
    (Cps_validator.validate_program raw_bad).errors;
  assert_equal
    [ Cps_validator.FreeVar ("free", Some use_loc) ]
    (Cps_validator.validate_program located_bad).errors;
  let selected =
    located outer_loc
      (TSelect (located inner_loc (TVar "record"), "field"))
  in
  assert_equal [ ("record", [ "field" ]) ]
    (Field_analysis.analyze_field_access selected)

let test_substitution_preserves_use_and_origin _ =
  let replacement = located origin_loc (TValue (VInt 9)) in
  let result = Optimize.substitute "x" replacement (located use_loc (TVar "x")) in
  assert_nearest (Some use_loc) result;
  match result with
  | TLocated (actual_use, TLocated (actual_origin, TValue (VInt 9))) ->
      assert_loc_equal use_loc actual_use;
      assert_loc_equal origin_loc actual_origin
  | _ ->
      assert_failure
        "substitution must keep the variable use location around the value origin"

let test_constant_folding_inherits_operation_location _ =
  let term =
    located outer_loc
      (TPrimApp
         ( PAdd,
           [ located inner_loc (TValue (VInt 2));
             located use_loc (TValue (VInt 3)) ],
           "k" ))
  in
  let folded = Optimize.fold_constants term in
  assert_nearest (Some outer_loc) folded;
  assert_bool "located constants still fold"
    (semantic_equal folded (TContApp ("k", [ TValue (VInt 5) ])))

let rec contains_location expected = function
  | TLocated (actual, term) -> actual = expected || contains_location expected term
  | TValue _ | TVar _ | TError _ -> false
  | TLet (_, a, b) | TLetCont (_, _, a, b) ->
      contains_location expected a || contains_location expected b
  | TApp (f, args) ->
      contains_location expected f || List.exists (contains_location expected) args
  | TContApp (_, args) | TPrimApp (_, args, _) ->
      List.exists (contains_location expected) args
  | TIf (c, a, b) ->
      contains_location expected c || contains_location expected a
      || contains_location expected b
  | TConstr (_, fields) -> List.exists (contains_location expected) fields
  | TCase (s, branches) ->
      contains_location expected s
      || List.exists (contains_location expected) branches
  | TSelect (term, _) | THalt term -> contains_location expected term

let test_array_lowering_preserves_operation_and_array_locations _ =
  let term =
    located outer_loc
      (TPrimApp
         ( PListNth,
           [ located origin_loc (TVar "items");
             located inner_loc (TValue (VInt 2)) ],
           "k" ))
  in
  let lowered = Optimize.optimize_array_accesses term in
  assert_nearest (Some outer_loc) lowered;
  assert_bool "array origin survives direct tail/head lowering"
    (contains_location origin_loc lowered);
  assert_bool "PListNth was lowered"
    (not
       (semantic_equal lowered
          (TPrimApp (PListNth, [ TVar "items"; TValue (VInt 2) ], "k"))))

let test_continuation_inlining_preserves_enclosing_and_use_locations _ =
  let term =
    located outer_loc
      (TLetCont
         ( "k",
           [ "x" ],
           located inner_loc (THalt (located use_loc (TVar "x"))),
           located origin_loc
             (TContApp ("k", [ located (loc "located.cps" 50) (TValue (VInt 7)) ])) ))
  in
  let inlined = Optimize.shrink_term term in
  assert_nearest (Some outer_loc) inlined;
  List.iter
    (fun expected ->
      assert_bool "continuation inlining discarded a required location"
        (contains_location expected inlined))
    [ inner_loc; use_loc; origin_loc; loc "located.cps" 50 ];
  assert_bool "continuation inlining preserves semantics"
    (semantic_equal inlined (THalt (TValue (VInt 7))))

let test_fixpoints_terminate_with_location_only_differences _ =
  let located_term = located outer_loc (located inner_loc raw_term) in
  let o2 = Optimize.optimize_fixpoint located_term in
  let o3 = Optimize.shrink_fixpoint o2 in
  assert_nearest (Some outer_loc) o2;
  assert_nearest (Some outer_loc) o3;
  assert_bool "O2 fixpoint remains semantically equal to raw CPS"
    (semantic_equal (Optimize.optimize_fixpoint raw_term) o2);
  assert_bool "O3 shrink fixpoint remains semantically equal to raw CPS"
    (semantic_equal (Optimize.shrink_fixpoint (Optimize.optimize_fixpoint raw_term)) o3)

let rec locate_all line term =
  let recurse = locate_all (line + 1) in
  let body =
    match term with
    | TValue _ | TVar _ | TError _ -> term
    | TLet (x, a, b) -> TLet (x, recurse a, recurse b)
    | TLetCont (k, params, a, b) -> TLetCont (k, params, recurse a, recurse b)
    | TApp (f, args) -> TApp (recurse f, List.map recurse args)
    | TContApp (k, args) -> TContApp (k, List.map recurse args)
    | TPrimApp (op, args, k) -> TPrimApp (op, List.map recurse args, k)
    | TIf (c, a, b) -> TIf (recurse c, recurse a, recurse b)
    | TSelect (record, field) -> TSelect (recurse record, field)
    | THalt value -> THalt (recurse value)
    | TConstr (tag, fields) -> TConstr (tag, List.map recurse fields)
    | TCase (s, branches) -> TCase (recurse s, List.map recurse branches)
    | TLocated _ -> invalid_arg "locate_all expects raw CPS"
  in
  located (loc "located-all.cps" line) body

let make_input body : Cabol_backend.Backend_input.t =
  {
    program = { name = "located-equivalence"; params = [ "ctx" ]; body; var_encodings = [] };
    source_files = [];
    field_strategy = Cabol_backend.Backend_input.No_fields;
    language_id = "cabol";
    language_version = "0.0.0";
    purpose = None;
    source_map_locs = None;
  }

let config level emit_source_map : Cabol_backend.Backend_config.t =
  {
    (Cabol_backend.Backend_config.default ()) with
    optimization = level;
    pretty = true;
    emit_source_map;
    deterministic_seed = "located-equivalence";
  }

let artifacts_exn outcome =
  match outcome.Cabol_backend.Compile.artifacts with
  | Some artifacts -> artifacts
  | None ->
      assert_failure
        (String.concat "; "
           (List.map Cabol_backend.Diagnostic.to_string outcome.diagnostics))

let compile level emit_source_map body =
  Cabol_backend.Compile.compile_from_cps (config level emit_source_map)
    (make_input body)
  |> artifacts_exn

let test_raw_and_located_compile_identically_at_all_levels _ =
  let located_term = locate_all 100 raw_term in
  List.iter
    (fun level ->
      let raw = compile level false raw_term in
      let located = compile level false located_term in
      let level_name = Optimization_level.to_string level in
      assert_equal ~msg:(level_name ^ " pretty UPLC bytes") ~printer:Fun.id
        raw.uplc_text located.uplc_text;
      assert_equal ~msg:(level_name ^ " compact UPLC bytes")
        raw.uplc_compact_text located.uplc_compact_text;
      assert_equal ~msg:(level_name ^ " disabled map state") None
        raw.source_map_v3;
      assert_equal ~msg:(level_name ^ " located disabled map state") None
        located.source_map_v3;
      let raw_result =
        Cabol_backend.Eval_reference.run_applied raw.uplc_program
          [ Cabol_uplc.Uplc_ast.Unit ]
      in
      let located_result =
        Cabol_backend.Eval_reference.run_applied located.uplc_program
          [ Cabol_uplc.Uplc_ast.Unit ]
      in
      assert_equal ~msg:(level_name ^ " semantic result") ~printer:Fun.id
        (Cabol_backend.Eval_reference.string_of_outcome raw_result)
        (Cabol_backend.Eval_reference.string_of_outcome located_result))
    [ Optimization_level.O0; O1; O2; O3 ]

let test_unlocated_source_map_skeleton_is_byte_identical _ =
  let located_term = locate_all 200 raw_term in
  List.iter
    (fun level ->
      let raw = compile level true raw_term in
      let located = compile level true located_term in
      assert_equal
        ~msg:(Optimization_level.to_string level ^ " mapped UPLC bytes")
        ~printer:Fun.id raw.uplc_text located.uplc_text;
      match (raw.source_map_v3, located.source_map_v3) with
      | Some raw_map, Some located_map ->
          assert_equal
            ~msg:(Optimization_level.to_string level ^ " source-map bytes")
            ~printer:Fun.id raw_map located_map
      | _ -> assert_failure "emit_source_map=true must retain the map skeleton")
    [ Optimization_level.O0; O1; O2; O3 ]

(* Shrink rules 2A/2B match continuations by name. A nested same-named
   [TLetCont] shadows the outer one: uses inside belong to the inner
   binding and must not be counted, found, or rewritten as the outer's.
   The FC03 fixture residual nests two same-named list builders; O3
   inlined across the shadow boundary and flipped a reject to accept. *)
let shadow_2b_input =
  TLetCont
    ( "k",
      [ "p" ],
      THalt (TVar "p"),
      TLetCont ("k", [ "q" ], TError "inner", TContApp ("k", [ TValue (VInt 7) ])) )

let test_shrink_single_use_inline_respects_cont_shadowing _ =
  let expected = TLetCont ("k", [ "p" ], THalt (TVar "p"), TError "inner") in
  assert_equal ~msg:"shadowed uses must not inline the outer body"
    ~printer:Cps_pp.term_to_string expected
    (Optimize.shrink_fixpoint shadow_2b_input)

let shadow_2a_input =
  TLetCont
    ( "k",
      [ "x" ],
      TVar "x",
      TLetCont ("k", [ "q" ], TError "inner", TContApp ("k", [ TValue (VInt 7) ])) )

let test_shrink_identity_elim_respects_cont_shadowing _ =
  (* The outer identity is dropped (its only apparent use is the shadowed
     inner one); the inner jump then correctly inlines the inner body,
     whose wrapper is dropped in turn. *)
  let expected = TError "inner" in
  assert_equal ~msg:"shadowed uses must not substitute the outer identity"
    ~printer:Cps_pp.term_to_string expected
    (Optimize.shrink_fixpoint shadow_2a_input)

(* CORRECTNESS-3: rule 2A rewrites each [TContApp (k, [arg])] to [arg]
   and drops the identity binder. A use nested inside another use's
   argument is still the same [k] (no shadowing binder between them),
   so it must be rewritten too — otherwise the binder is removed while
   a call to it survives. *)
let nested_identity_use_input =
  TLetCont
    ( "k",
      [ "x" ],
      TVar "x",
      TContApp ("k", [ TContApp ("k", [ TValue (VInt 1) ]) ]) )

let test_shrink_identity_elim_substitutes_nested_use_in_argument _ =
  assert_equal
    ~msg:"nested identity-continuation use in the argument must be eliminated"
    ~printer:Cps_pp.term_to_string
    (TValue (VInt 1))
    (Optimize.shrink_fixpoint nested_identity_use_input)

(* CORRECTNESS-3, wrapped variant from the finding: the leftover call
   after binder removal binds the OUTER same-named continuation, so it
   runs the error continuation instead of returning the value. *)
let nested_identity_use_shadowed_input =
  TLetCont ("k", [ "x" ], TError "outer", nested_identity_use_input)

let test_shrink_identity_elim_nested_use_under_outer_binder _ =
  let expected = TLetCont ("k", [ "x" ], TError "outer", TValue (VInt 1)) in
  assert_equal
    ~msg:"leftover nested call must not dispatch to the outer continuation"
    ~printer:Cps_pp.term_to_string expected
    (Optimize.shrink_fixpoint nested_identity_use_shadowed_input)

(* A [TContApp]/[TPrimApp] in [TLet] RHS position jumps and never binds
   the variable; the let body is unreachable. Rule 2D must decline to
   drop or duplicate it. *)
let test_shrink_dead_let_keeps_unreachable_rest_after_cont_jump _ =
  let input =
    TLet ("x", TContApp ("k", [ TValue (VInt 1) ]), THalt (TValue (VInt 2)))
  in
  assert_equal ~msg:"unreachable rest after a jump must be kept"
    ~printer:Cps_pp.term_to_string input (Optimize.shrink_fixpoint input)

let test_shrink_dead_let_keeps_unreachable_rest_after_prim_jump _ =
  let input =
    TLet
      ( "x",
        TPrimApp (PAdd, [ TValue (VInt 1); TValue (VInt 2) ], "k"),
        THalt (TValue (VInt 3)) )
  in
  assert_equal ~msg:"unreachable rest after a primop jump must be kept"
    ~printer:Cps_pp.term_to_string input (Optimize.shrink_fixpoint input)

(* Inlining moves the continuation body to the use site. A free variable
   of the body must not be captured by a binder enclosing the use site:
   here [y] is [1] outside but [2] at the use site, so the inline must
   wait until the shadowing binding is gone. *)
let test_shrink_inline_declines_body_capture_at_use_site _ =
  let input =
    TLet
      ( "y",
        TValue (VInt 1),
        TLetCont
          ( "k",
            [ "p" ],
            THalt (TVar "y"),
            TLet ("y", TValue (VInt 2), TContApp ("k", [ TValue (VInt 7) ])) ) )
  in
  assert_equal ~msg:"inlined body must not capture outer y at use site"
    ~printer:Cps_pp.term_to_string (THalt (TValue (VInt 1)))
    (Optimize.shrink_fixpoint input)

(* Review probe F1 (default-O3 lane round 1): the moved continuation body
   calls free continuation [h], and the use site sits under a different
   same-named [h]. Inlining [k] must be declined: the script rejects at
   every level. *)
let continuation_capture_input =
  let unit = TValue VUnit in
  TLetCont
    ( "h", [ "z" ], TError "outer rejects",
      TLetCont
        ( "k", [ "p" ], TPrimApp (PChooseUnit, [ unit; unit ], "h"),
          TLetCont ("h", [ "q" ], THalt unit, TContApp ("k", [ unit ])) ) )

let eval_applied level arg body =
  let arts = compile level false body in
  Cabol_backend.Eval_reference.run_applied arts.uplc_program [ arg ]

let test_shrink_2b_declines_continuation_capture _ =
  List.iter
    (fun level ->
      let outcome =
        eval_applied level Cabol_uplc.Uplc_ast.Unit continuation_capture_input
      in
      assert_bool
        (Printf.sprintf "%s continuation-capture probe must reject"
           (Optimization_level.to_string level))
        (Cabol_backend.Eval_reference.is_failure outcome))
    [ Optimization_level.O1; O2; O3 ]

(* Review probe F2 (default-O3 lane round 1): sequential parameter
   substitution rewrites one argument with another parameter
   ([x := ctx] then [ctx := false] flips the caller's true condition to
   false). The call must be declined: the script rejects at every level
   when applied to true. *)
let cross_parameter_input =
  TLetCont
    ( "k",
      [ "x"; "ctx" ],
      TIf (TVar "x", TError "true rejects", THalt (TValue VUnit)),
      TContApp ("k", [ TVar "ctx"; TValue (VBool false) ]) )

let test_shrink_2b_declines_cross_parameter_substitution _ =
  List.iter
    (fun level ->
      let outcome =
        eval_applied level (Cabol_uplc.Uplc_ast.Bool true) cross_parameter_input
      in
      assert_bool
        (Printf.sprintf "%s cross-parameter probe must reject"
           (Optimization_level.to_string level))
        (Cabol_backend.Eval_reference.is_failure outcome))
    [ Optimization_level.O1; O2; O3 ]

(* Review probe F3 (default-O3 lane round 1): lowering is nonrecursive, so
   the inner same-named continuation's definition still calls the outer
   [k]. Dropping the outer identity orphans that call ([BE-CPS-WF]).
   The script must compile and accept at every level. *)
let nonrecursive_shadow_input =
  let unit = TValue VUnit in
  TLetCont
    ( "k", [ "x" ], TVar "x",
      TLetCont
        ( "k", [ "q" ], TPrimApp (PChooseUnit, [ unit; unit ], "k"),
          TContApp ("k", [ unit ]) ) )

let test_shrink_keeps_live_outer_continuation _ =
  List.iter
    (fun level ->
      let outcome =
        eval_applied level Cabol_uplc.Uplc_ast.Unit nonrecursive_shadow_input
      in
      assert_bool
        (Printf.sprintf "%s nonrecursive-shadow probe must accept"
           (Optimization_level.to_string level))
        (Cabol_backend.Eval_reference.is_unit_success outcome))
    [ Optimization_level.O1; O2; O3 ]

(* Review probe F1-R2 (default-O3 lane round 2): the *argument*
   substituted into the continuation body calls free continuation [h],
   and the body binds a different same-named [h] at the substitution
   site. Inlining [k] must be declined: the script rejects at every
   level when applied to unit. *)
let f1r2_arg_capture_input =
  let unit = TValue VUnit in
  TLetCont
    ( "h", [ "z" ], TError "outer rejects",
      TLetCont
        ( "k", [ "p" ],
          TLetCont ("h", [ "q" ], THalt unit, TVar "p"),
          TContApp ("k", [ TPrimApp (PChooseUnit, [ unit; unit ], "h") ]) ) )

let test_shrink_2b_declines_argument_continuation_capture _ =
  List.iter
    (fun level ->
      let outcome =
        eval_applied level Cabol_uplc.Uplc_ast.Unit f1r2_arg_capture_input
      in
      assert_bool
        (Printf.sprintf "%s argument-capture probe must reject"
           (Optimization_level.to_string level))
        (Cabol_backend.Eval_reference.is_failure outcome))
    [ Optimization_level.O1; O2; O3 ]

(* F1-R2 three-parameter variation: renamed continuations, same shape. *)
let f1r2_arg_capture3_input =
  let unit = TValue VUnit in
  TLetCont
    ( "finish", [ "z" ], TError "outer rejects",
      TLetCont
        ( "dispatch", [ "p"; "other"; "third" ],
          TLetCont ("finish", [ "q" ], THalt unit, TVar "p"),
          TContApp
            ( "dispatch",
              [ TPrimApp (PChooseUnit, [ unit; unit ], "finish"); unit; unit ] ) ) )

let test_shrink_2b_declines_argument_continuation_capture3 _ =
  List.iter
    (fun level ->
      let outcome =
        eval_applied level Cabol_uplc.Uplc_ast.Unit f1r2_arg_capture3_input
      in
      assert_bool
        (Printf.sprintf "%s argument-capture3 probe must reject"
           (Optimization_level.to_string level))
        (Cabol_backend.Eval_reference.is_failure outcome))
    [ Optimization_level.O1; O2; O3 ]

(* F1-R2 lambda-argument variation: the argument is a function value
   whose body invokes the free continuation [h]. *)
let f1r2_arg_capture_lambda_input =
  let unit = TValue VUnit in
  TLetCont
    ( "h", [ "z" ], TError "outer rejects",
      TLetCont
        ( "k", [ "p" ],
          TLetCont ("h", [ "q" ], THalt unit, TApp (TVar "p", [ unit ])),
          TContApp
            ( "k",
              [ TApp
                  ( TValue (VBuiltin "lambda"),
                    [ TVar "ignored";
                      TPrimApp (PChooseUnit, [ unit; unit ], "h") ] ) ] ) ) )

let test_shrink_2b_declines_lambda_argument_continuation_capture _ =
  List.iter
    (fun level ->
      let outcome =
        eval_applied level Cabol_uplc.Uplc_ast.Unit
          f1r2_arg_capture_lambda_input
      in
      assert_bool
        (Printf.sprintf "%s lambda-argument-capture probe must reject"
           (Optimization_level.to_string level))
        (Cabol_backend.Eval_reference.is_failure outcome))
    [ Optimization_level.O1; O2; O3 ]

(* Rule 2B totality probe (a) — minimized seed-860 shape (shrinkdiff-r2):
   the continuation parameter [p] is unused and the call-site argument
   fails ([TError]). The CPS the compiler implements is call-by-value:
   codegen emits [Apply (lam p body, error)] and both the reference
   evaluator and pluc evaluate the argument before the jump, so the
   off-shrink script rejects. Rule 2B substituted without a totality
   check, dropped the failing argument, and the shrunk script accepted.
   Must reject at every level. *)
let seed860_unused_param_failing_arg_input =
  TLetCont
    ("k", [ "p" ], THalt (TValue (VInt 0)),
     TContApp ("k", [ TError "seed860-unused-arg" ]))

let test_shrink_2b_seed860_unused_param_must_reject _ =
  List.iter
    (fun level ->
      let outcome =
        eval_applied level Cabol_uplc.Uplc_ast.Unit
          seed860_unused_param_failing_arg_input
      in
      assert_bool
        (Printf.sprintf "%s seed860 unused-param probe must reject"
           (Optimization_level.to_string level))
        (Cabol_backend.Eval_reference.is_failure outcome))
    [ Optimization_level.O1; O2; O3 ]

(* Rule 2B totality probe (b) — conditional-move variant (shrinkdiff-r2):
   [p] occurs exactly once but only inside the then-branch of a [TIf]
   on the program parameter [ctx]; the call-site argument fails. Applied
   to [false] the taken branch never uses [p], but call-by-value still
   evaluates the argument before the jump, so the off-shrink script
   rejects. Inlining moves the failing argument into the untaken branch
   and the shrunk script accepts. Must reject at every level. *)
let condmove_branch_input =
  TLetCont
    ( "k",
      [ "p" ],
      TIf (TVar "ctx", THalt (TVar "p"), THalt (TValue (VInt 0))),
      TContApp ("k", [ TError "condmove-arg" ]) )

let test_shrink_2b_condmove_branch_must_reject _ =
  List.iter
    (fun level ->
      let outcome =
        eval_applied level (Cabol_uplc.Uplc_ast.Bool false)
          condmove_branch_input
      in
      assert_bool
        (Printf.sprintf "%s condmove probe must reject"
           (Optimization_level.to_string level))
        (Cabol_backend.Eval_reference.is_failure outcome))
    [ Optimization_level.O1; O2; O3 ]

(* Rule 2B totality positive control (c) — strict single use
   (shrinkdiff-r2): [p] occurs exactly once, as the halted value itself.
   The failing argument is still evaluated before the jump off-shrink
   and as the halted value on-shrink, so both sides reject and the
   inline stays sound. Asserts the shrunk shape is inlined, so the
   totality guard is not too broad. *)
let strict_single_use_input =
  TLetCont
    ("k", [ "p" ], THalt (TVar "p"),
     TContApp ("k", [ TError "strict-arg" ]))

let test_shrink_2b_inlines_strict_single_use _ =
  assert_equal ~msg:"strict single halt-use must still inline"
    ~printer:Cps_pp.term_to_string
    (THalt (TError "strict-arg"))
    (Optimize.shrink_fixpoint strict_single_use_input)

(* Rule 2B totality positive control (d) — total argument, unused
   parameter (shrinkdiff-r2): dropping a value argument cannot drop a
   failure, so the inline stays sound. Asserts the shrunk shape is
   inlined, so the totality guard is not too broad. *)
let total_arg_unused_param_input =
  TLetCont
    ("k", [ "p" ], THalt (TValue (VInt 0)),
     TContApp ("k", [ TValue (VInt 7) ]))

let test_shrink_2b_inlines_total_unused_arg _ =
  assert_equal ~msg:"total unused argument must still inline"
    ~printer:Cps_pp.term_to_string
    (THalt (TValue (VInt 0)))
    (Optimize.shrink_fixpoint total_arg_unused_param_input)

(* Review probe R1-guard (shrinkdiff-r3 round-1 review, finding 1):
   [TApp (f, args)] counted as failing only when [f] is a bare [TVar],
   so [(if ctx then f else f)(())] with [f = fun u -> error "boom"] is
   "total", and rule 2B moves that failing call into branches the
   inputs skip. Applied to [false] the argument calls [f] before the
   jump, so the off-shrink script rejects while the shrunk one accepts.
   Must reject at every level. *)
let r1_computed_head_failing_app_input =
  let unit = TValue VUnit in
  let lam p body = TApp (TValue (VBuiltin "lambda"), [ TVar p; body ]) in
  let computed = TApp (TIf (TVar "ctx", TVar "f", TVar "f"), [ unit ]) in
  let guarded =
    TLetCont
      ( "after", [ "z" ],
        TIf (TVar "ctx", THalt (TVar "p"), THalt (TValue (VInt 0))),
        TPrimApp (PUnIData, [ TIf (TVar "ctx", TVar "p", TVar "d") ], "after") )
  in
  TLetCont
    ( "data", [ "d" ],
      TLet
        ( "f", lam "u" (TError "boom"),
          TLetCont ("k", [ "p" ], guarded, TContApp ("k", [ computed ])) ),
      TPrimApp (PIData, [ TValue (VInt 0) ], "data") )

let test_shrink_2b_declines_computed_failing_app _ =
  List.iter
    (fun level ->
      let outcome =
        eval_applied level (Cabol_uplc.Uplc_ast.Bool false)
          r1_computed_head_failing_app_input
      in
      assert_bool
        (Printf.sprintf "%s computed-head probe must reject"
           (Optimization_level.to_string level))
        (Cabol_backend.Eval_reference.is_failure outcome))
    [ Optimization_level.O1; O2; O3 ]

(* Review probe R1-halt (shrinkdiff-r3 round-1 review, finding 2): the
   halt exception permits the 2B inline of the halting continuation
   [k] at its [TLet]-RHS use site, then rule 2C truncates the rest.
   Codegen lowers [TLet (x, t1, t2)] to [Apply (Lambda (x, t2), t1)]
   and [THalt v] to just [v], so a non-tail [THalt] RHS still runs
   [rest]: applied to [1] the off-shrink script rejects in [rest]
   while the shrunk one halts with 1. Must reject at every level. *)
let r1_non_tail_halt_input =
  TLetCont
    ( "h", [ "r" ], TVar "r",
      TLetCont
        ( "k", [ "p" ], THalt (TVar "p"),
          TLet
            ( "ignored",
              TContApp
                ( "k",
                  [
                    TPrimApp
                      (PDiv, [ TValue (VInt 1); TVar "ctx" ], "h");
                  ] ),
              TError "rest" ) ) )

let test_shrink_2c_keeps_non_tail_halt_rest _ =
  List.iter
    (fun level ->
      let outcome =
        eval_applied level (Cabol_uplc.Uplc_ast.Integer Z.one)
          r1_non_tail_halt_input
      in
      assert_bool
        (Printf.sprintf "%s non-tail-halt probe must reject"
           (Optimization_level.to_string level))
        (Cabol_backend.Eval_reference.is_failure outcome))
    [ Optimization_level.O1; O2; O3 ]

(* Rule 2C positive control: a [TError] RHS aborts — codegen lowers the
   [TLet] to [Apply (Lambda (x, rest), Error)], which fails before
   [rest] runs — so truncation stays sound and must still fire. *)
let test_shrink_2c_truncates_error_rhs _ =
  let input = TLet ("x", TError "dead", TError "rest") in
  assert_equal ~msg:"error RHS must still truncate the rest"
    ~printer:Cps_pp.term_to_string (TError "dead")
    (Optimize.shrink_fixpoint input)

(* Rule 2C decline pin: a non-tail [THalt] RHS means its value —
   [rest] still runs — so the binding and [rest] must be kept. *)
let test_shrink_2c_declines_non_tail_halt _ =
  let input = TLet ("ignored", THalt (TValue (VInt 1)), TError "rest") in
  assert_equal ~msg:"non-tail halt RHS must keep the binding and rest"
    ~printer:Cps_pp.term_to_string input (Optimize.shrink_fixpoint input)

(* Review probe F3-R2 (default-O3 lane round 2): a primitive use of
   the outer [k] sits in a [TApp] function child. The continuation-use
   counters must visit that child, like the find/path/rewrite helpers,
   or rule 2A drops the live outer identity ([BE-CODEGEN] unbound [k]).
   The script must compile and accept at every level when applied to
   unit. *)
let f3r2_head_prim_input =
  let unit = TValue VUnit in
  let thunk = TApp (TValue (VBuiltin "lambda"), [ TVar "ignored"; unit ]) in
  TLetCont
    ( "k", [ "x" ], TVar "x",
      TApp (TPrimApp (PChooseUnit, [ unit; thunk ], "k"), [ unit ]) )

let test_shrink_counts_continuation_use_in_app_function _ =
  List.iter
    (fun level ->
      let outcome =
        eval_applied level Cabol_uplc.Uplc_ast.Unit f3r2_head_prim_input
      in
      assert_bool
        (Printf.sprintf "%s head-prim probe must accept"
           (Optimization_level.to_string level))
        (Cabol_backend.Eval_reference.is_unit_success outcome))
    [ Optimization_level.O1; O2; O3 ]

(* F3-R2 shadow variation: the [TApp] function child is a same-named
   inner definition whose primitive use refers to the outer [k]. *)
let f3r2_head_prim_shadow_input =
  let unit = TValue VUnit in
  let thunk = TApp (TValue (VBuiltin "lambda"), [ TVar "ignored"; unit ]) in
  TLetCont
    ( "k", [ "x" ], TVar "x",
      TApp
        ( TLetCont
            ( "k", [ "q" ], TPrimApp (PChooseUnit, [ unit; thunk ], "k"),
              TContApp ("k", [ unit ]) ),
          [ unit ] ) )

let test_shrink_counts_continuation_use_in_shadowed_app_function _ =
  List.iter
    (fun level ->
      let outcome =
        eval_applied level Cabol_uplc.Uplc_ast.Unit
          f3r2_head_prim_shadow_input
      in
      assert_bool
        (Printf.sprintf "%s head-prim-shadow probe must accept"
           (Optimization_level.to_string level))
        (Cabol_backend.Eval_reference.is_unit_success outcome))
    [ Optimization_level.O1; O2; O3 ]

(* Review probe R2-capture (shrinkdiff-r4 round-2 review, BLOCKING):
   rule 2D moved a total lambda formation below a [TLetCont] that
   rebinds one of its free continuation names. The moved closure then
   jumps to the inner [h] (halt) instead of the outer [h] (error):
   applied to [1] the off-shrink script rejects while the shrunk one
   accepts. Since [a2d34a868] a lambda formation counts as total, the
   totality guard cannot stop this move — 2D must decline when a free
   continuation name of the RHS is bound between the binding and the
   use. Must reject at every level (only O3 shrinks, so O1/O2 pin the
   non-move). *)
let r2_capture_input =
  let unit = TValue VUnit in
  let lam p body = TApp (TValue (VBuiltin "lambda"), [ TVar p; body ]) in
  TLetCont
    ( "h", [ "r" ], TError "outer",
      TLet
        ( "f", lam "u" (TPrimApp (PDiv, [ TValue (VInt 1); TVar "ctx" ], "h")),
          TLetCont
            ("h", [ "r" ], THalt (TValue (VInt 1)), TApp (TVar "f", [ unit ])) ) )

let test_shrink_2d_declines_continuation_capture _ =
  List.iter
    (fun level ->
      let outcome =
        eval_applied level (Cabol_uplc.Uplc_ast.Integer Z.one)
          r2_capture_input
      in
      assert_bool
        (Printf.sprintf "%s capture probe must reject"
           (Optimization_level.to_string level))
        (Cabol_backend.Eval_reference.is_failure outcome))
    [ Optimization_level.O1; O2; O3 ]

(* Rule 2D shape pin for the R2 capture probe: the [f] binding must
   survive shrinking — the lambda keeps naming the outer [h] because
   the move below the shadowing inner [h] is declined. *)
let test_shrink_2d_declines_capture_move _ =
  assert_equal ~msg:"2D must not move the lambda below the shadowing h"
    ~printer:Cps_pp.term_to_string r2_capture_input
    (Optimize.shrink_fixpoint r2_capture_input)

(* Rule 2D positive control: a lambda whose free continuation names are
   NOT rebound between the binding and the single use must still
   inline, so the capture guard is not too broad. *)
let capture_free_lambda_input =
  let unit = TValue VUnit in
  let lam =
    TApp
      ( TValue (VBuiltin "lambda"),
        [ TVar "u"; TPrimApp (PDiv, [ TValue (VInt 1); TVar "ctx" ], "h") ] )
  in
  TLetCont
    ( "h", [ "r" ], THalt (TVar "r"),
      TLet ("f", lam, TApp (TVar "f", [ unit ])) )

let test_shrink_2d_inlines_lambda_without_rebound_conts _ =
  let unit = TValue VUnit in
  let lam =
    TApp
      ( TValue (VBuiltin "lambda"),
        [ TVar "u"; TPrimApp (PDiv, [ TValue (VInt 1); TVar "ctx" ], "h") ] )
  in
  let expected =
    TLetCont ("h", [ "r" ], THalt (TVar "r"), TApp (lam, [ unit ]))
  in
  assert_equal ~msg:"2D must still inline a capture-free lambda"
    ~printer:Cps_pp.term_to_string expected
    (Optimize.shrink_fixpoint capture_free_lambda_input)

(* Review probe R3-array (shrinkdiff-r5 round-3 review, BLOCKING):
   [optimize_array_accesses] minted its new [TLetCont] binders from the
   global counter without checking them against the names already in the
   term: for index 2 the first mint is [tail_1_k_k_1]. Here the moved
   array argument jumps to an outer continuation of exactly that
   spelling, so the generated binder rebinds the jump and the script
   accepts with 2 instead of rejecting with the outer error. The array
   pass runs at O2/O3 with shrink on or off, so every non-O1 leg must
   reject too. *)
let r3_array_capture_input =
  let unit = TValue VUnit in
  TLetCont
    ( "tail_1_k_k_1", [ "r" ], TError "outer",
      TLetCont
        ( "done", [ "v" ], THalt (TVar "v"),
          TPrimApp
            ( PListNth,
              [ TPrimApp (PChooseUnit, [ unit; TVar "ctx" ], "tail_1_k_k_1");
                TValue (VInt 2) ],
              "done" ) ) )

let r3_array_capture_arg =
  Cabol_uplc.Uplc_ast.List
    ( Cabol_uplc.Uplc_ast.TyList Cabol_uplc.Uplc_ast.TyInteger,
      [ Cabol_uplc.Uplc_ast.List
          ( Cabol_uplc.Uplc_ast.TyInteger,
            [ Cabol_uplc.Uplc_ast.Integer Z.one;
              Cabol_uplc.Uplc_ast.Integer (Z.of_int 2) ] );
        Cabol_uplc.Uplc_ast.List
          ( Cabol_uplc.Uplc_ast.TyInteger,
            [ Cabol_uplc.Uplc_ast.Integer (Z.of_int 3);
              Cabol_uplc.Uplc_ast.Integer (Z.of_int 4) ] ) ] )

(* Shrink-bisection evaluation: the [CABOL_DEBUG_CPS_DISABLE] gate is
   read on every query, so the flag must be set in the compiling
   process's environment — which OUnit requires stay unchanged. Like
   the differential test, run the disabled-side compile in a forked
   child (one fork) and marshal back only whether it rejects. *)
let eval_no_shrink_rejects level arg body =
  let rd, wr = Unix.pipe () in
  match Unix.fork () with
  | 0 ->
      Unix.close rd;
      Unix.putenv "CABOL_DEBUG_CPS_DISABLE" "shrink";
      let rejects =
        Cabol_backend.Eval_reference.is_failure
          (eval_applied level arg body)
      in
      let channel = Unix.out_channel_of_descr wr in
      (try Marshal.to_channel channel rejects [] with _ -> ());
      close_out channel;
      Unix._exit 0
  | pid ->
      Unix.close wr;
      let channel = Unix.in_channel_of_descr rd in
      let rejects : bool = Marshal.from_channel channel in
      close_in channel;
      let _, _ = Unix.waitpid [] pid in
      rejects
  | exception _ -> assert_failure "fork failed for no-shrink evaluation"

let test_array_lowering_declines_continuation_capture _ =
  let here name outcome =
    assert_bool
      (name ^ " array-capture probe must reject")
      (Cabol_backend.Eval_reference.is_failure outcome)
  in
  here "O1"
    (eval_applied Optimization_level.O1 r3_array_capture_arg
       r3_array_capture_input);
  here "O2"
    (eval_applied O2 r3_array_capture_arg r3_array_capture_input);
  here "O3"
    (eval_applied O3 r3_array_capture_arg r3_array_capture_input);
  assert_bool "O3-no-shrink array-capture probe must reject"
    (eval_no_shrink_rejects Optimization_level.O3 r3_array_capture_arg
       r3_array_capture_input)

(* Positive pin for the R3-array fix: without a collision the array
   lowering keeps its historical binder spellings, so real compiler
   outputs stay byte-identical (no golden churn). Index 2 mints the
   continuation [tail_1_k_k_1] first, then the tail variable
   [tail_1_2], around the untouched array argument. *)
let array_no_collision_input =
  let unit = TValue VUnit in
  TLetCont
    ( "h", [ "r" ], TError "outer",
      TLetCont
        ( "done", [ "v" ], THalt (TVar "v"),
          TPrimApp
            ( PListNth,
              [ TPrimApp (PChooseUnit, [ unit; TVar "ctx" ], "h");
                TValue (VInt 2) ],
              "done" ) ) )

let test_array_lowering_keeps_historical_names_without_collision _ =
  Transform_utils.reset_var_counter ();
  assert_equal
    ~msg:"collision-free array lowering must keep historical spellings"
    ~printer:Cps_pp.term_to_string
    (TLetCont
       ( "h", [ "r" ], TError "outer",
         TLetCont
           ( "done", [ "v" ], THalt (TVar "v"),
             TLetCont
               ( "tail_1_k_k_1", [ "tail_1_2" ],
                 TPrimApp (PHeadList, [ TVar "tail_1_2" ], "done"),
                 TPrimApp
                   ( PTailList,
                     [ TPrimApp
                         ( PChooseUnit,
                           [ TValue VUnit; TVar "ctx" ],
                           "h" ) ],
                     "tail_1_k_k_1" ) ) ) ))
    (Optimize.optimize_array_accesses array_no_collision_input)

(* Lane 41 r11, E3 (REVIEW-R3 N11/K4): the always-on halt-erasure guard
   refuses a [TLet] that sequences a rest after a term that may halt,
   with the located H1 message naming the paragraph. No source program
   reaches the guard after K1/K2, so this direct unit call is the
   backstop's permanent positive control. The loop-binding skip is
   pinned alongside: a [TLet] binding the fix spine (a closure value)
   applied by its tail is not sequencing and must not refuse, while a
   [TLet] binding the whole loop application (the invocation with
   reachable halts, not the bare fix value) is still refused. *)
let k4_contains haystack needle =
  let hn = String.length haystack and nn = String.length needle in
  let rec scan i =
    if i + nn > hn then false
    else if String.sub haystack i nn = needle then true
    else scan (i + 1)
  in
  scan 0

let test_k4_guard_refuses_halt_erasing_tlet _ =
  let stmt_loc = loc "k4-guard.cabol" 42 in
  let run_guard term =
    try
      Transform_utils.with_stmt_loc stmt_loc (fun () ->
          Transform_perform.assert_no_halt_erase ~para:"PA" term);
      None
    with Transform_error.Error (Transform_error.Located (loc_opt, msg)) ->
      Some (loc_opt, msg)
  in
  (* (a) A TLet sequencing a rest after a halting term is refused,
     located at the statement, naming the paragraph. *)
  let halting = TLet ("x", THalt (TValue (VInt 5)), TVar "rest") in
  (match run_guard halting with
  | None ->
      assert_failure "K4 guard did not refuse TLet with may-halt bound term"
  | Some (loc_opt, msg) ->
      assert_bool
        ("H1 refusal must name the paragraph, got: " ^ msg)
        (k4_contains msg "cannot lower PERFORM of PA");
      (match loc_opt with
      | Some l -> assert_loc_equal stmt_loc l
      | None -> assert_failure "K4 refusal is unlocated"));
  (* (b) A TLet binding the loop fix value (a deferred closure:
     the self-lambda's body is itself a parameter lambda, the shape
     the transform and the front ends produce) applied by its tail is
     not sequencing: the kernel halts run only on invocation.
     No refusal. *)
  let kernel =
    TIf (TVar "c", THalt (TValue (VInt 5)), THalt (TValue (VInt 6)))
  in
  let deferred_kernel =
    TApp (TValue (VBuiltin "lambda"), [ TVar "arg"; kernel ])
  in
  let fix_spine =
    TApp
      ( TValue (VBuiltin "fix"),
        [
          TApp
            (TValue (VBuiltin "lambda"), [ TVar "self"; deferred_kernel ]);
        ] )
  in
  let loop_binding = TLet ("lv", fix_spine, TApp (TVar "lv", [])) in
  (match run_guard loop_binding with
  | None -> ()
  | Some (_, msg) ->
      assert_failure ("K4 guard refused a loop binding: " ^ msg));
  (* (c) A TLet binding the whole loop application (the invocation with
     reachable halts, not the bare fix value) is still refused. *)
  (match run_guard (TLet ("x", loop_binding, TVar "rest")) with
  | None ->
      assert_failure
        "K4 guard did not refuse TLet binding a loop application"
  | Some (_, msg) ->
      assert_bool
        ("H1 refusal must name the paragraph, got: " ^ msg)
        (k4_contains msg "cannot lower PERFORM of PA"))

(* Lane 44 r3 (REVIEW N1): the guard's [tail_applies_var] recognises
   the loop invocation in the join's continuation body but NOT in
   the join argument. A [TLet] binding the fix spine whose tail is
   a join [TLetCont] that applies the loop variable only in its
   argument (a halting kernel whose halt value would flow into the
   join and run REST) is sequencing after a may-halt term and must
   be refused: the argument is the exit code, never the
   invocation. *)
let test_k4_guard_refuses_join_argument_application _ =
  let stmt_loc = loc "k4-join-arg.cabol" 7 in
  let run_guard term =
    try
      Transform_utils.with_stmt_loc stmt_loc (fun () ->
          Transform_perform.assert_no_halt_erase ~para:"PA" term);
      None
    with Transform_error.Error (Transform_error.Located (loc_opt, msg)) ->
      Some (loc_opt, msg)
  in
  let kernel =
    TIf (TVar "c", THalt (TValue (VInt 5)), THalt (TValue (VInt 6)))
  in
  let fix_spine =
    TApp
      ( TValue (VBuiltin "fix"),
        [ TApp (TValue (VBuiltin "lambda"), [ TVar "self"; kernel ]) ] )
  in
  (* The dangerous shape: the loop variable is applied only in the
     join argument, so the kernel's halt value flows into [k] and
     REST runs — exactly the erasure the guard exists for. *)
  let dangerous =
    TLet
      ( "lv",
        fix_spine,
        TLetCont ("k", [ "r" ], TVar "REST", TApp (TVar "lv", [])) )
  in
  (match run_guard dangerous with
  | None ->
      assert_failure
        "K4 guard did not refuse TLet applying the loop var only in \
         the join argument"
  | Some (_, msg) ->
      assert_bool
        ("H1 refusal must name the paragraph, got: " ^ msg)
        (k4_contains msg "cannot lower PERFORM of PA"))

(* Lane 42 r10, F1, tightened r11, B1/N1: the loop-binding skip sees
   through [TLocated] at tail-call head position, but only for a
   genuine deferred closure (self-lambda body is itself a [lambda]).
   Front ends that build CPS with a located constructor on every node
   (CardaLog FC03 via [Cps_builder], which wraps the applied tail
   variable's head) build such a binding and the guard must not
   refuse it. The negative controls pin that the transparency changes
   nothing for genuine halt-erasures: a wrapped head applying a
   different variable, a wrapped non-fix halting binding, and the
   reviewer's immediately-halting fix shape (wrapped and unwrapped),
   are all still refused. *)
let test_k4_guard_sees_through_located_loop_tail _ =
  let stmt_loc = loc "k4-located.cabol" 7 in
  let run_guard term =
    try
      Transform_utils.with_stmt_loc stmt_loc (fun () ->
          Transform_perform.assert_no_halt_erase ~para:"PA" term);
      None
    with Transform_error.Error (Transform_error.Located (_, msg)) ->
      Some msg
  in
  (* Lane 42 r11, B1/N1: the positive fixture is a genuine deferred
     closure — the self-lambda's body is itself a parameter lambda,
     the loop-kernel shape the transform and the front ends (FC03)
     produce. The reviewer's fake-fix shape [fix (lambda self. THalt
     ...)] halts when the fix is evaluated, so it may halt and both
     its unwrapped and head-wrapped forms must be refused. *)
  let kernel =
    TIf (TVar "c", THalt (TValue (VInt 5)), THalt (TValue (VInt 6)))
  in
  let deferred_kernel =
    TApp (TValue (VBuiltin "lambda"), [ TVar "arg"; kernel ])
  in
  let fix_spine =
    TApp
      ( TValue (VBuiltin "fix"),
        [
          TApp
            (TValue (VBuiltin "lambda"), [ TVar "self"; deferred_kernel ]);
        ] )
  in
  let fake_fix_spine =
    TApp
      ( TValue (VBuiltin "fix"),
        [
          TApp
            ( TValue (VBuiltin "lambda"),
              [ TVar "self"; THalt (TValue (VInt 5)) ] );
        ] )
  in
  (* (a) The FC03 shape: the tail call HEAD wrapped in [TLocated]
     ([TApp (TLocated (loc, TVar "lv"), ...)], what [Cps_builder.app]
     builds), over a genuine deferred closure. No refusal. *)
  let wrapped_head_tail =
    TApp (TLocated (outer_loc, TVar "lv"), [])
  in
  (match run_guard (TLet ("lv", fix_spine, wrapped_head_tail)) with
  | None -> ()
  | Some msg ->
      assert_failure
        ("K4 guard refused a located-head loop tail call: " ^ msg));
  (* (b) Head-wrapped call applying a DIFFERENT variable is not the
     bound loop: still refused. *)
  let wrong_head_tail =
    TApp (TLocated (outer_loc, TVar "other"), [])
  in
  (match run_guard (TLet ("lv", fix_spine, wrong_head_tail)) with
  | None ->
      assert_failure
        "K4 guard did not refuse a loop spine applied by another variable"
  | Some msg ->
      assert_bool
        ("H1 refusal must name the paragraph, got: " ^ msg)
        (k4_contains msg "cannot lower PERFORM of PA"));
  (* (c) Head-wrapped non-fix halting binding is still refused. *)
  let wrapped_halt_tail =
    TApp (TLocated (outer_loc, TVar "x"), [])
  in
  (match
     run_guard
       (TLet ("x", THalt (TValue (VInt 5)), wrapped_halt_tail))
   with
  | None ->
      assert_failure
        "K4 guard did not refuse a wrapped halt-erasing TLet"
  | Some msg ->
      assert_bool
        ("H1 refusal must name the paragraph, got: " ^ msg)
        (k4_contains msg "cannot lower PERFORM of PA"));
  (* (d) The reviewer's fake-fix shape (unwrapped): [fix] applied to a
     self-lambda whose body halts immediately is not a deferred
     closure — the halt runs at binding time — so the following halt
     is erased and the binding must be refused. *)
  (match
     run_guard (TLet ("lv", fake_fix_spine, TApp (TVar "lv", [])))
   with
  | None ->
      assert_failure
        "K4 guard did not refuse an immediately-halting fix binding"
  | Some msg ->
      assert_bool
        ("H1 refusal must name the paragraph, got: " ^ msg)
        (k4_contains msg "cannot lower PERFORM of PA"));
  (* (e) The same fake-fix shape with a located-wrapped head (the r10
     extension made this pass): still refused. *)
  (match
     run_guard
       (TLet
          ( "lv",
            fake_fix_spine,
            TApp (TLocated (outer_loc, TVar "lv"), []) ))
   with
  | None ->
      assert_failure
        "K4 guard did not refuse a head-wrapped immediately-halting fix binding"
  | Some msg ->
      assert_bool
        ("H1 refusal must name the paragraph, got: " ^ msg)
        (k4_contains msg "cannot lower PERFORM of PA"));
  (* (f) Wave 3f-4a (lane 86 r26 shape preserved): a genuine deferred
     fix-spine binding whose tail is a lambda-headed continuation
     application (the pasted-kernel shared-call shape) is a closure
     binding, not sequencing of another variable: no refusal. *)
  let lambda_tail =
    TApp
      ( TValue (VBuiltin "lambda"),
        [ TVar "ret"; TApp (TLocated (outer_loc, TVar "lv"), []) ] )
  in
  (match run_guard (TLet ("lv", fix_spine, lambda_tail)) with
  | None -> ()
  | Some msg ->
      assert_failure
        ("K4 guard refused a lambda-tailed fix binding: " ^ msg))


(* Lane 42 r12, B1 residual (REVIEW-R5): the inner [lambda] application
   is a closure constructor only for the two shapes codegen lowers to
   [Lambda] — zero arguments (the marker itself) and exactly
   [[param; body]] with [param] a variable (through [TLocated]).
   One argument, two arguments with a non-variable first argument,
   and three or more arguments are ordinary strict identity
   applications that evaluate their arguments when the fix is
   evaluated: not loops (no loop exemption), and conservatively
   may-halt, so the guard refuses them. The zero and proper forms
   stay accepted. *)
let test_k4_guard_refuses_nonclosure_marker_shapes _ =
  let stmt_loc = loc "k4-marker-shapes.cabol" 7 in
  let run_guard term =
    try
      Transform_utils.with_stmt_loc stmt_loc (fun () ->
          Transform_perform.assert_no_halt_erase ~para:"PA" term);
      None
    with Transform_error.Error (Transform_error.Located (_, msg)) ->
      Some msg
  in
  let refused_msg term =
    match run_guard term with
    | None -> None
    | Some msg ->
        assert_bool
          ("H1 refusal must name the paragraph, got: " ^ msg)
          (k4_contains msg "cannot lower PERFORM of PA");
        Some msg
  in
  let halt = THalt (TValue (VInt 5)) in
  let unit = TValue VUnit in
  let lam x b = TApp (TValue (VBuiltin "lambda"), [ TVar x; b ]) in
  let fix_of args =
    TApp
      ( TValue (VBuiltin "fix"),
        [ lam "self" (TApp (TValue (VBuiltin "lambda"), args)) ] )
  in
  let bind args =
    TLet ("lv", fix_of args, TApp (TLocated (outer_loc, TVar "lv"), [ unit ]))
  in
  (* (a) Zero arguments: the marker itself, an identity closure.
     Accepted, and provably evaluates nothing at binding time. *)
  let zero = fix_of [] in
  assert_equal ~msg:"zero-arg marker must be may-halt-free" false
    (Transform_perform.may_halt zero);
  (match refused_msg (bind []) with
  | None -> ()
  | Some msg ->
      assert_failure ("K4 guard refused a zero-arg closure marker: " ^ msg));
  (* (b) Proper [param; body]: closure construction, body unevaluated.
     Accepted (may-halt through the kernel, exempt as a loop). *)
  let proper = fix_of [ TVar "arg"; halt ] in
  assert_equal ~msg:"proper closure marker must stay may-halt" true
    (Transform_perform.may_halt proper);
  (match refused_msg (bind [ TVar "arg"; halt ]) with
  | None -> ()
  | Some msg ->
      assert_failure ("K4 guard refused a proper closure marker: " ^ msg));
  (* (c) One constant argument: strict application, not a loop. *)
  let one_constant = fix_of [ TValue (VInt 5) ] in
  assert_equal ~msg:"one-constant marker must be may-halt" true
    (Transform_perform.may_halt one_constant);
  (match refused_msg (bind [ TValue (VInt 5) ]) with
  | None ->
      assert_failure
        "K4 guard did not refuse a one-argument marker application"
  | Some _ -> ());
  (* (d) One call argument: strict application executes the halt. *)
  let one_call = fix_of [ TApp (lam "arg" halt, [ unit ]) ] in
  assert_equal ~msg:"one-call marker must be may-halt" true
    (Transform_perform.may_halt one_call);
  (match refused_msg (bind [ TApp (lam "arg" halt, [ unit ]) ]) with
  | None ->
      assert_failure "K4 guard did not refuse a one-call marker application"
  | Some _ -> ());
  (* (e) Two arguments with a non-variable first argument: strict. *)
  let two_nonbinder = fix_of [ lam "arg" halt; unit ] in
  assert_equal ~msg:"two-nonbinder marker must be may-halt" true
    (Transform_perform.may_halt two_nonbinder);
  (match refused_msg (bind [ lam "arg" halt; unit ]) with
  | None ->
      assert_failure
        "K4 guard did not refuse a two-nonbinder marker application"
  | Some _ -> ());
  (* (f) Three arguments: successive strict application. *)
  let three = fix_of [ lam "arg" (lam "arg2" halt); unit; unit ] in
  assert_equal ~msg:"three-arg marker must be may-halt" true
    (Transform_perform.may_halt three);
  (match refused_msg (bind [ lam "arg" (lam "arg2" halt); unit; unit ]) with
  | None ->
      assert_failure "K4 guard did not refuse a three-arg marker application"
  | Some _ -> ())

let suite =
  "located CPS"
  >::: [
         "representation exact round-trip" >:: test_representation_round_trip;
         "nearest location selection" >:: test_nearest_location;
         "recursive stripping and semantic equality"
         >:: test_strip_and_semantic_equality;
         "normal printer ignores locations" >:: test_printer_is_location_insensitive;
         "Cps_builder retains exact locations" >:: test_builder_retains_exact_locations;
         "validator carries locations, field analysis ignores them"
         >:: test_validator_carries_locations_field_analysis_ignores_them;
         "substitution preserves use and origin locations"
         >:: test_substitution_preserves_use_and_origin;
         "constant folding inherits operation location"
         >:: test_constant_folding_inherits_operation_location;
         "array lowering preserves locations"
         >:: test_array_lowering_preserves_operation_and_array_locations;
         "continuation inlining preserves locations"
         >:: test_continuation_inlining_preserves_enclosing_and_use_locations;
         "fixpoints terminate across location-only differences"
         >:: test_fixpoints_terminate_with_location_only_differences;
         "raw and located O0/O1/O2/O3 identity"
         >:: test_raw_and_located_compile_identically_at_all_levels;
         "empty source-map skeleton remains byte-identical"
         >:: test_unlocated_source_map_skeleton_is_byte_identical;
         "shrink 2B respects continuation shadowing"
         >:: test_shrink_single_use_inline_respects_cont_shadowing;
         "shrink 2A respects continuation shadowing"
         >:: test_shrink_identity_elim_respects_cont_shadowing;
         "shrink 2A substitutes nested use in argument"
         >:: test_shrink_identity_elim_substitutes_nested_use_in_argument;
         "shrink 2A nested use under outer binder"
         >:: test_shrink_identity_elim_nested_use_under_outer_binder;
         "shrink 2D keeps unreachable rest after cont jump"
         >:: test_shrink_dead_let_keeps_unreachable_rest_after_cont_jump;
         "shrink 2D keeps unreachable rest after prim jump"
         >:: test_shrink_dead_let_keeps_unreachable_rest_after_prim_jump;
         "shrink 2B declines body capture at use site"
         >:: test_shrink_inline_declines_body_capture_at_use_site;
         "shrink 2B declines continuation capture at use site"
         >:: test_shrink_2b_declines_continuation_capture;
         "shrink 2B declines cross-parameter substitution"
         >:: test_shrink_2b_declines_cross_parameter_substitution;
         "shrink keeps live outer continuation under shadowing"
         >:: test_shrink_keeps_live_outer_continuation;
         "shrink 2B declines argument continuation capture"
         >:: test_shrink_2b_declines_argument_continuation_capture;
         "shrink 2B declines argument continuation capture3"
         >:: test_shrink_2b_declines_argument_continuation_capture3;
         "shrink 2B declines lambda argument continuation capture"
         >:: test_shrink_2b_declines_lambda_argument_continuation_capture;
         "shrink 2B seed860 unused-param probe must reject"
         >:: test_shrink_2b_seed860_unused_param_must_reject;
         "shrink 2B condmove branch probe must reject"
         >:: test_shrink_2b_condmove_branch_must_reject;
         "shrink 2B inlines strict single halt-use"
         >:: test_shrink_2b_inlines_strict_single_use;
         "shrink 2B inlines total unused argument"
         >:: test_shrink_2b_inlines_total_unused_arg;
         "shrink 2B declines computed-head failing application"
         >:: test_shrink_2b_declines_computed_failing_app;
         "shrink 2C keeps non-tail halt rest"
         >:: test_shrink_2c_keeps_non_tail_halt_rest;
         "shrink 2C truncates error RHS"
         >:: test_shrink_2c_truncates_error_rhs;
         "shrink 2C declines non-tail halt RHS"
         >:: test_shrink_2c_declines_non_tail_halt;
         "shrink counts continuation use in TApp function"
         >:: test_shrink_counts_continuation_use_in_app_function;
         "shrink counts continuation use in shadowed TApp function"
         >:: test_shrink_counts_continuation_use_in_shadowed_app_function;
         "shrink 2D declines continuation capture"
         >:: test_shrink_2d_declines_continuation_capture;
         "shrink 2D declines capture move shape"
         >:: test_shrink_2d_declines_capture_move;
         "shrink 2D inlines capture-free lambda"
         >:: test_shrink_2d_inlines_lambda_without_rebound_conts;
         "array lowering declines continuation capture"
         >:: test_array_lowering_declines_continuation_capture;
         "array lowering keeps historical names without collision"
         >:: test_array_lowering_keeps_historical_names_without_collision;
         "K4 guard refuses halt-erasing TLet with located H1"
         >:: test_k4_guard_refuses_halt_erasing_tlet;
         "K4 guard refuses join-argument-only loop application"
         >:: test_k4_guard_refuses_join_argument_application;
         "K4 guard sees through located loop tail"
         >:: test_k4_guard_sees_through_located_loop_tail;
         "K4 guard refuses non-closure marker shapes"
         >:: test_k4_guard_refuses_nonclosure_marker_shapes;
       ]

let () = run_test_tt_main suite
