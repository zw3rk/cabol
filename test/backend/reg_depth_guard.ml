(** Regression: depth-guarded O3 tail rescue (CU-176).

    CU-176 (Marlowe CFD) compiled at Wave 4a-1 but refused with
    [BE-UPLC-DEPTH] depth 1090 > 1024 after the Wave 4a-2 lowering:
    the early O3 passes compress the term under the limit (depth
    1018 after lazycase) and the tail shaping passes (pv11pair,
    CSE, fbprelude) re-deepen it past the limit. The depth ladder's
    final rung reruns O3 from the pre-optimization term with the
    tail passes depth-guarded — a pass that would push a fitting
    term over the limit is rolled back — so the program compiles
    with semantics intact.

    The synthetic term mirrors the trigger shape: [k] nested pair
    destructures [(lam p B) (unConstrData d)] whose bodies project
    both components of [p] (the pv11pair shape). At [k = 250] the
    pre-optimization term fits (depth 1004), the unguarded O3 tail
    re-deepens it past the limit (depth 1251), the plain ladder
    ends at [None], and only the guarded rung rescues it. *)

open OUnit2

module U = Cabol_uplc.Uplc_ast
module Opt = Cabol_uplc.Optimize
module O = Cabol_common.Optimization_level

let nm s i = U.Name (s, i)
let var s i = U.Var (nm s i)

let proj fst p =
  U.Apply
    ( U.Force (U.Force (U.Builtin (if fst then U.FstPair else U.SndPair))),
      U.Var p )

let e_term = U.Apply (U.Builtin U.UnConstrData, var "d" 0)

let rec nest k =
  if k = 0 then var "r" 0
  else
    let p = nm ("p" ^ string_of_int k) k in
    U.Apply
      ( U.Lambda
          ( p,
            U.Apply
              ( U.Apply (var "use" 0, proj true p),
                U.Apply (proj false p, nest (k - 1)) ) ),
        e_term )

let test_guarded_rung_rescues _ =
  let pre = nest 250 in
  let level = Opt.optimize_at_level O.O3 pre in
  assert_bool "pre-optimization term fits the depth budget"
    (Opt.program_nesting_depth pre <= Opt.max_encodable_program_depth);
  assert_bool "unguarded O3 tail re-deepens past the limit"
    (Opt.program_nesting_depth level > Opt.max_encodable_program_depth);
  (match Opt.ensure_encodable_depth level with
  | None -> ()
  | Some _ ->
      assert_failure "plain ladder cannot rescue the re-deepened term");
  match Opt.ensure_encodable_depth ~pre_opt:pre level with
  | None -> assert_failure "guarded rung must rescue the term"
  | Some rescued ->
      assert_bool "guarded rescue fits the depth budget"
        (Opt.program_nesting_depth rescued
         <= Opt.max_encodable_program_depth)

let test_fitting_term_unchanged _ =
  (* Ruling 1: a fitting term returns physically unchanged. *)
  let x = nm "x" 0 in
  let t = U.Lambda (x, U.Var x) in
  match Opt.ensure_encodable_depth t with
  | Some t' -> assert_bool "fitting term is identical" (t' == t)
  | None -> assert_failure "fitting term must be returned"

let test_over_limit_unrescuable _ =
  (* A term whose pre-optimization depth already exceeds the limit
     and which no rung compresses ([k = 300]) stays refused. *)
  let pre = nest 300 in
  let level = Opt.optimize_at_level O.O3 pre in
  (match Opt.ensure_encodable_depth ~pre_opt:pre level with
  | None -> ()
  | Some _ -> assert_failure "unrescuable term stays refused")

let test_closed_rescue _ =
  (* Binding d now enables projection reuse. Keep a spine that still
     exceeds the budget even after all repeated pair splits disappear. *)
  let pre = List.fold_right (fun n body -> U.Lambda (nm n 0, body))
      ["use"; "d"; "r"] (nest 600) in
  let level = Opt.optimize_at_level O.O3 pre in
  assert_bool "closed input needs rescue"
    (Opt.program_nesting_depth level > Opt.max_encodable_program_depth);
  assert_bool "legacy keeps its existing depth refusal"
    (Option.is_none (Opt.ensure_encodable_depth ~pre_opt:pre level));
  match Opt.ensure_encodable_depth ~allow_outline:true ~pre_opt:pre level with
  | None -> assert_failure "closed deep program was refused"
  | Some t ->
      assert_bool "closed rescue fits" (Opt.program_nesting_depth t <= Opt.max_encodable_program_depth)

let test_many_closed_cuts _ =
  (* Each independent field needs a cut and references the same outer
     binder. Include a deeper spine so the early rescue applies. *)
  let rec delays n body =
    if n = 0 then body else delays (n - 1) (U.Delay body)
  in
  let x = nm "outer" 0 in
  let fields = List.init 70 (fun i ->
      delays (if i = 0 then 2300 else 650) (U.Var x)) in
  let term = U.Lambda (x, U.Constr (0, fields)) in
  match Opt.ensure_encodable_depth ~allow_outline:true term with
  | None -> assert_failure "many independent deep fields were refused"
  | Some t ->
      assert_bool "complete outlined term fits"
        (Opt.program_nesting_depth t <= Opt.max_encodable_program_depth)

let suite =
  "depth-guard"
  >:::
    [
      "guarded-rung-rescues" >:: test_guarded_rung_rescues;
      "fitting-term-unchanged" >:: test_fitting_term_unchanged;
      "closed-rescue" >:: test_closed_rescue;
      "many-closed-cuts" >:: test_many_closed_cuts;
      "over-limit-unrescuable" >:: test_over_limit_unrescuable;
    ]

let () = run_test_tt_main suite
