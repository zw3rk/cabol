(** Wave 4a-1 CPS layer: [PDropList], [TConstr] and [TCase].

    Covers the primop mapping to the [DropList] builtin (1 force),
    textual codegen lowering of [TConstr]/[TCase] to UPLC
    [Constr]/[Case] with reference-evaluator agreement, CPS
    validation of free variables inside the new nodes, pretty
    printing, and source-location preservation through codegen
    (the [uplc.map] v3 span route). *)

open OUnit2

module C = Cabol_cps.Cps_ast
module U = Cabol_uplc.Uplc_ast
module CB = Cabol_backend.Cps_builder
module CG = Cabol_uplc.Codegen_textual

let loc_at line : Cabol_common.Ast.loc =
  {
    filename = "constr-case.cps";
    line_start = line;
    line_end = line;
    col_start = 1;
    col_end = 2;
  }

let span_at line : CB.span =
  {
    filename = "constr-case.cps";
    line_start = line;
    line_end = line;
    col_start = 1;
    col_end = 2;
  }

let eval_int term =
  match Cabol_backend.Eval_reference.run (U.mk_program ~version:(1, 1, 0) term) with
  | Cabol_backend.Eval_reference.Success
      (Cabol_backend.Eval_reference.VConst (U.Integer z)) ->
      Z.to_int z
  | Cabol_backend.Eval_reference.Success _ ->
      assert_failure "expected an integer result"
  | Cabol_backend.Eval_reference.Failure msg ->
      assert_failure ("unexpected failure: " ^ msg)
  | Cabol_backend.Eval_reference.Unsupported msg ->
      assert_failure ("unsupported: " ^ msg)

let lam_cps param body =
  C.TApp (C.TValue (C.VBuiltin "lambda"), [ C.TVar param; body ])

let halt_int n = C.THalt (C.TValue (C.VInt n))

let test_builder_and_codegen _ =
  let span = span_at 3 in
  (* Builder wraps TConstr/TCase in TLocated with the given span. *)
  (match CB.constr span 1 [ CB.int span 7 ] with
   | C.TLocated (l, C.TConstr (1, _)) ->
       assert_equal 3 l.line_start
   | _ -> assert_failure "builder constr shape");
  (match CB.case_ span (CB.int span 1) [ halt_int 0 ] with
   | C.TLocated (l, C.TCase (_, _)) -> assert_equal 3 l.line_start
   | _ -> assert_failure "builder case shape");
  (* Codegen lowers TCase (TConstr (1, [7])) to dispatch on branch 1. *)
  let body =
    C.THalt
      (C.TCase
         ( C.TConstr (1, [ C.TValue (C.VInt 7) ]),
           [ lam_cps "x" (halt_int 0); lam_cps "x" (C.THalt (C.TVar "x")) ] ))
  in
  let uplc = CG.generate body in
  assert_equal 7 (eval_int uplc);
  (* Empty-field constructor. *)
  let body0 = C.THalt (C.TConstr (0, [])) in
  let uplc0 = CG.generate body0 in
  (match uplc0 with
   | U.Constr (0, []) -> ()
   | _ -> assert_failure "expected bare UPLC Constr 0")

let test_droplist _ =
  assert_equal U.DropList (CG.convert_primop C.PDropList);
  assert_equal 1 (CG.builtin_force_count U.DropList);
  (* UPLC-level: force dropList 1 [2; 3] = [3]. *)
  let lst =
    U.Constant (U.List (U.TyInteger, [ U.Integer (Z.of_int 2); U.Integer (Z.of_int 3) ]))
  in
  let term =
    U.Apply
      ( U.Apply (U.Force (U.Builtin U.DropList), U.Constant (U.Integer Z.one)),
        lst )
  in
  (match Cabol_backend.Eval_reference.run (U.mk_program ~version:(1, 1, 0) term) with
   | Cabol_backend.Eval_reference.Success
       (Cabol_backend.Eval_reference.VConst
          (U.List (_, [ U.Integer z ]))) ->
       assert_equal 3 (Z.to_int z)
   | _ -> assert_failure "dropList did not drop exactly one element");
  (* CPS codegen shape: generated term mentions the builtin once. *)
  let cps =
    C.TLetCont
      ( "dk",
        [ "r" ],
        C.THalt (C.TVar "r"),
        C.TPrimApp
          ( C.PDropList,
            [ C.TValue (C.VInt 1); C.TValue (C.VInt 0) ],
            "dk" ) )
  in
  let generated = CG.generate cps in
  let rec count_droplist = function
    | U.TLocated (_, t) -> count_droplist t
    | U.Builtin U.DropList -> 1
    | U.Apply (f, x) -> count_droplist f + count_droplist x
    | U.Constr (_, fs) -> List.fold_left (fun a f -> a + count_droplist f) 0 fs
    | U.Case (s, bs) ->
        count_droplist s
        + List.fold_left (fun a b -> a + count_droplist b) 0 bs
    | U.Lambda (_, b) | U.Delay b | U.Force b -> count_droplist b
    | _ -> 0
  in
  assert_equal 1 (count_droplist generated)

let test_validator _ =
  let prog body =
    { C.name = "t"; params = []; body; var_encodings = [] }
  in
  let free_in_constr =
    Cabol_cps.Cps_validator.validate_program
      (prog (C.THalt (C.TConstr (0, [ C.TVar "free_var" ]))))
  in
  assert_bool "free var in TConstr field reported"
    (List.exists
       (function Cabol_cps.Cps_validator.FreeVar ("free_var", _) -> true
         | _ -> false)
       free_in_constr.errors);
  let free_in_case =
    Cabol_cps.Cps_validator.validate_program
      (prog (C.THalt (C.TCase (C.TVar "scrut_free", [ halt_int 0 ]))))
  in
  assert_bool "free var in TCase scrutinee reported"
    (List.exists
       (function Cabol_cps.Cps_validator.FreeVar ("scrut_free", _) -> true
         | _ -> false)
       free_in_case.errors);
  let bound =
    Cabol_cps.Cps_validator.validate_program
      (prog
         (C.TLet
            ( "v",
              C.TValue (C.VInt 1),
              C.THalt (C.TConstr (0, [ C.TVar "v" ])) )))
  in
  assert_equal [] bound.errors

let test_pp _ =
  assert_equal "dropList"
    (Format.asprintf "%a" Cabol_cps.Cps_pp.pp_primop C.PDropList);
  let s =
    Format.asprintf "%a" Cabol_cps.Cps_pp.pp_term
      (C.TConstr (1, [ C.TValue (C.VInt 7) ]))
  in
  assert_bool "TConstr pp" (String.length s > 0 && s.[0] = '(');
  let contains needle haystack =
    let nlen = String.length needle and hlen = String.length haystack in
    let rec go i =
      i + nlen <= hlen
      && (String.sub haystack i nlen = needle || go (i + 1))
    in
    go 0
  in
  assert_bool "TConstr pp mentions constr" (contains "constr" s)

let test_source_locations _ =
  let body =
    C.TLocated
      ( loc_at 10,
        C.TConstr (1, [ C.TLocated (loc_at 20, C.TValue (C.VInt 7)) ]) )
  in
  let generated = CG.generate body in
  let rec find_loc0 = function
    | U.TLocated (l, t) -> if l.line_start = 20 then Some t else find_loc0 t
    | U.Constr (_, fs) ->
        List.fold_left
          (fun acc f -> match acc with Some _ -> acc | None -> find_loc0 f)
          None fs
    | _ -> None
  in
  (match find_loc0 generated with
   | Some (U.Constant (U.Integer z)) -> assert_equal 7 (Z.to_int z)
   | _ -> assert_failure "field location 20 not preserved through codegen")

let test_b1_shrink_preserves_failing_case _ =
  (* B1: (-O3) [shrink_term] must never drop a [TCase] — out-of-range
     tags, empty-list traps, arity mismatches, and [lam_wrap] branches
     holding [TError] all fail at run time. *)
  let eval_outcome term =
    match
      Cabol_backend.Eval_reference.run
        (U.mk_program ~version:(1, 1, 0) (CG.generate term))
    with
    | Cabol_backend.Eval_reference.Success _ -> `Success
    | Cabol_backend.Eval_reference.Failure _ -> `Failure
    | Cabol_backend.Eval_reference.Unsupported m ->
        assert_failure ("unsupported: " ^ m)
  in
  let shrink = Cabol_cps.Optimize.shrink_term in
  (* Out-of-range tag: tag 5 with a single branch. *)
  let term_range =
    C.TLet
      ( "tag",
        C.TConstr (5, []),
        C.TLet
          ( "_u",
            C.TCase (C.TVar "tag", [ C.TValue (C.VInt 0) ]),
            halt_int 7 ) )
  in
  assert_equal `Failure (eval_outcome term_range);
  assert_equal ~msg:"B1: shrink preserves out-of-range TCase failure"
    `Failure (eval_outcome (shrink term_range));
  (* [lam_wrap] branch whose body is [TError]. *)
  let term_err =
    C.TLet
      ( "lst",
        C.TConstr (0, [ C.TValue (C.VInt 1); C.TValue (C.VInt 2) ]),
        C.TLet
          ( "_u",
            C.TCase
              ( C.TVar "lst",
                [ lam_cps "hd" (lam_cps "tl" (C.TError "boom")) ] ),
            halt_int 7 ) )
  in
  assert_equal `Failure (eval_outcome term_err);
  assert_equal ~msg:"B1: shrink preserves lam_wrap TError failure" `Failure
    (eval_outcome (shrink term_err));
  (* Structural: the dead [TCase] binding itself survives shrink. *)
  let dead =
    C.TLet
      ( "_u",
        C.TCase (C.TVar "tag", [ C.TValue (C.VInt 0); C.TValue (C.VInt 1) ]),
        C.THalt (C.TValue C.VUnit) )
  in
  (match shrink dead with
   | C.TLet ("_u", C.TCase _, _) -> ()
   | _ -> assert_failure "B1: shrink dropped a dead TCase binding")

let suite =
  "constr-case-cps"
  >::: [
         "builder+codegen" >:: test_builder_and_codegen;
         "droplist" >:: test_droplist;
         "validator" >:: test_validator;
         "pp" >:: test_pp;
         "source locations" >:: test_source_locations;
         "B1 shrink preserves failing TCase" >:: test_b1_shrink_preserves_failing_case;
       ]

let () = run_test_tt_main suite
