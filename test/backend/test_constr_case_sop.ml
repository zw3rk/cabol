(** Wave 4a-1: CIP-85 [Constr], PV11 [Case] SOP fold, and [SConstr]
    static typing in the shared UPLC substrate.

    Covers flat tag-8 encoding (fail-closed on negative tags; byte
    parity against pinned pluc lives in [flat_encode_pluc_battery]),
    pretty-printing, structural validation of negative tags, totality,
    reference-evaluator strict left-to-right field evaluation and
    [Case] dispatch, the optimizer's SOP beta-fold soundness
    (total fields only, single evaluation of non-trivial args,
    preserved error verdicts), [SInt]/[SConstr] scrutinees never
    triggering the bool delay-elision, and the pluc-calibrated
    nesting-depth boundary for nested [Constr]. *)

open OUnit2

module U = Cabol_uplc.Uplc_ast
module Opt = Cabol_uplc.Optimize
module E = Cabol_backend.Eval_reference

let ci k = U.Constant (U.Integer (Z.of_int k))
let cx s u = U.Var (U.Name (s, u))
let lam s u body = U.Lambda (U.Name (s, u), body)
let app f x = U.Apply (f, x)
let add x y = app (app (U.Builtin U.AddInteger) x) y

let eval_prog term =
  E.run (U.mk_program ~version:(1, 1, 0) term)

let eval_int term =
  match eval_prog term with
  | E.Success (E.VConst (U.Integer z)) -> Z.to_int z
  | E.Success _ -> assert_failure "expected an integer result"
  | E.Failure msg -> assert_failure ("unexpected failure: " ^ msg)
  | E.Unsupported msg -> assert_failure ("unsupported: " ^ msg)

let eval_fails term =
  match eval_prog term with
  | E.Success _ -> assert_failure "expected evaluation failure"
  | E.Failure _ -> ()
  | E.Unsupported msg -> assert_failure ("unsupported: " ^ msg)

let rec has_case_constr = function
  | U.TLocated (_, t) -> has_case_constr t
  | U.Case (s, _) -> (
      match s with U.TLocated (_, s) -> has_case_constr s | U.Constr _ -> true
      | _ -> has_case_constr s)
  | U.Constr (_, fs) -> List.exists has_case_constr fs
  | U.Apply (f, x) -> has_case_constr f || has_case_constr x
  | U.Lambda (_, b) | U.Delay b | U.Force b -> has_case_constr b
  | U.Var _ | U.Constant _ | U.Builtin _ | U.Error -> false

let optimized term = Opt.optimize_at_level Cabol_common.Optimization_level.O3 term

let test_flat_and_pp _ =
  assert_bool "constr 0 encodes"
    (Cabol_uplc.Flat_encode.encode_program (1, 1, 0) (U.Constr (0, [])) <> None);
  assert_equal ~msg:"negative tag fails closed"
    None
    (Cabol_uplc.Flat_encode.encode_program (1, 1, 0) (U.Constr (-1, [])));
  let pp t = Format.asprintf "%a" Cabol_uplc.Uplc_pp.pp_term t in
  assert_equal "(constr 0)" (pp (U.Constr (0, [])));
  assert_equal "(constr 2 (con integer 7))" (pp (U.Constr (2, [ ci 7 ])));
  (* mk_constr alias *)
  assert_equal (U.Constr (1, [ ci 1 ])) (U.mk_constr 1 [ ci 1 ])

let test_validators_and_totality _ =
  let r = Cabol_uplc.Structural_validator.validate_structure (U.Constr (-1, [])) in
  assert_bool "negative tag is a structural error"
    (List.exists
       (function Cabol_uplc.Structural_validator.InvalidConstrTag _ -> true
         | _ -> false)
       r.errors);
  let r_ok =
    Cabol_uplc.Structural_validator.validate_structure (U.Constr (0, [ ci 1 ]))
  in
  assert_equal [] r_ok.errors;
  assert_bool "total constr" (Cabol_uplc.Totality.is_total (U.Constr (0, [ ci 1 ])));
  assert_bool "negative tag not total"
    (not (Cabol_uplc.Totality.is_total (U.Constr (-1, []))));
  assert_bool "error field not total"
    (not (Cabol_uplc.Totality.is_total (U.Constr (0, [ U.Error ]))));
  assert_bool "constr is not a value" (not (Opt.is_value (U.Constr (0, []))))

let test_eval_constr_case _ =
  (* Strict field evaluation: a failing field fails in either position. *)
  eval_fails (U.Constr (0, [ U.Error; ci 1 ]));
  eval_fails (U.Constr (0, [ ci 1; U.Error ]));
  (* Negative tag fails at evaluation. *)
  eval_fails (U.Constr (-1, []));
  (* Case dispatch applies the selected branch to the field values. *)
  let t =
    U.Case
      ( U.Constr (1, [ ci 7 ]),
        [ lam "x" 1 (ci 0); lam "x" 1 (cx "x" 1) ] )
  in
  assert_equal 7 (eval_int t);
  eval_fails
    (U.Case (U.Constr (5, []), [ lam "x" 1 (ci 0) ]));
  (* Two-field branch. *)
  let t2 =
    U.Case
      ( U.Constr (0, [ ci 3; ci 4 ]),
        [ lam "a" 1 (lam "b" 2 (add (cx "a" 1) (cx "b" 2))) ] )
  in
  assert_equal 7 (eval_int t2)

let test_sop_fold_sound _ =
  let cases =
    [ (* linear, trivial arg *)
      (7,
       U.Case
         ( U.Constr (1, [ ci 7 ]),
           [ lam "x" 1 (ci 0); lam "x" 1 (cx "x" 1) ] ));
      (* nonlinear, non-trivial total arg: (7+1) used twice = 16 *)
      (16,
       U.Case
         ( U.Constr (0, [ app (lam "y" 2 (add (cx "y" 2) (ci 1))) (ci 7) ]),
           [ lam "x" 1 (add (cx "x" 1) (cx "x" 1)) ] ));
      (* branch ignores its field *)
      (42,
       U.Case
         ( U.Constr (0, [ app (lam "y" 2 (add (cx "y" 2) (ci 1))) (ci 7) ]),
           [ lam "x" 1 (ci 42) ] ));
      (* two fields, second selected *)
      (3,
       U.Case
         ( U.Constr (0, [ app (lam "y" 2 (add (cx "y" 2) (ci 1))) (ci 7); ci 3 ]),
           [ lam "a" 1 (lam "b" 2 (cx "b" 2)) ] )) ]
  in
  List.iter
    (fun (expected, term) ->
      assert_equal ~msg:"original evaluates" expected (eval_int term);
      let opt = optimized term in
      assert_equal ~msg:"optimized evaluates identically" expected (eval_int opt);
      assert_bool "SOP fold fired" (not (has_case_constr opt)))
    cases;
  (* Non-total field: the fold must not fire; verdict stays failure. *)
  let bad =
    U.Case
      ( U.Constr (0, [ U.Error ]),
        [ lam "x" 1 (ci 0); lam "x" 1 (cx "x" 1) ] )
  in
  eval_fails bad;
  eval_fails (optimized bad)

let test_sint_and_sconstr_case_soundness _ =
  assert_equal (Some Opt.SInt) (Opt.typeof_env [] (ci 1));
  assert_equal (Some (Opt.SConstr 3)) (Opt.typeof_env [] (U.Constr (3, [ ci 1 ])));
  (* Integer scrutinee selects branch 1; bool elision must not refold
     it to the then-branch. *)
  let tint =
    U.Force
      (U.Case (ci 1, [ U.Delay (ci 10); U.Delay (ci 20) ]))
  in
  assert_equal 20 (eval_int tint);
  assert_equal 20 (eval_int (optimized tint));
  (* Constr scrutinee likewise (SConstr, never SBool). *)
  let tconstr =
    U.Force
      (U.Case
         ( U.Constr (1, [ ci 7 ]),
           [ lam "x" 1 (U.Delay (ci 10)); lam "x" 1 (U.Delay (ci 20)) ] ))
  in
  assert_equal 20 (eval_int tconstr);
  assert_equal 20 (eval_int (optimized tconstr))

let test_nesting_calibration _ =
  let rec nest k = if k = 0 then ci 0 else U.Constr (0, [ nest (k - 1) ]) in
  assert_equal 1024 (Opt.program_nesting_depth (nest 1022));
  assert_equal 1025 (Opt.program_nesting_depth (nest 1023));
  assert_bool "1022 fits the pluc budget"
    (Opt.program_nesting_depth (nest 1022) <= Opt.max_encodable_program_depth);
  assert_bool "1023 exceeds the pluc budget"
    (Opt.program_nesting_depth (nest 1023) > Opt.max_encodable_program_depth)

let suite =
  "constr-case-sop"
  >::: [
         "flat+pp" >:: test_flat_and_pp;
         "validators+totality" >:: test_validators_and_totality;
         "eval constr/case" >:: test_eval_constr_case;
         "sop fold soundness" >:: test_sop_fold_sound;
         "sint/sconstr case soundness" >:: test_sint_and_sconstr_case_soundness;
         "nesting calibration" >:: test_nesting_calibration;
       ]

let () = run_test_tt_main suite
