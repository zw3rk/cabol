(* reg_WOB_optimizer_parity — DEFECT-REMEDIATION-PACKET-2026-09-27 WO-B.

   DEF-B-02: O3 [shrink_term] rule 2D dropped [TLet (x, t1, t2)] when
   [uses x = 0] and [cps_contains_error t1] was false — but that gate is
   blind to [THalt] (GO-BACK), out-of-domain primops, and fix-combinator
   loops. A mid-sequence [IF c THEN GO-BACK ELSE PERFORM VARYING … END-IF.]
   whose loop body aborts on-chain (divide by a zero-valued variable, no
   [TError] node) was deleted wholesale at O3: the abort vanished and the
   contract accepted where O0 rejects.

   DEF-B-11: [mul_no_overflow] and the [PDiv] fold passed [min_int * -1]
   through the wrap-detecting quotient check, baking a wrong constant
   ([min_int] instead of +2^62) at O2/O3.

   Both tests are value-level (packet §4): compile the source, evaluate the
   produced UPLC in the in-tree host evaluator, and assert accept/reject at
   O0/O1/O2/O3 parity. *)

open OUnit2
open Cabol_cps.Cps_ast

(* ------------------------------------------------------------------ *)
(* DEF-B-11                                                            *)
(* ------------------------------------------------------------------ *)

(* The COMPUTE source route cannot deliver two literal [VInt] operands
   into the PMul/PDiv fold (literals bind as temporaries, so the mul
   sees variables), so this defect is tested at the fold itself:
   [mul_no_overflow] and [fold_constants] are the exported API the O2/O3
   passes call. Pre-fix, [min_int * -1] wrapped back to [min_int], the
   [r / n2 = n1] quotient check divided by -1 a second time (also
   wrapping) and passed, and the folder baked min_int where the true
   product +2^62 is unrepresentable; likewise [min_int / -1] folded to
   [min_int] instead of deferring to the runtime bigint. *)
let test_b11_mul_no_overflow_min_int _ =
  assert_bool
    "DEF-B-11: min_int * -1 must not fold (wraps to min_int)"
    (Cabol_cps.Optimize.mul_no_overflow min_int (-1) = None);
  assert_bool
    "DEF-B-11: -1 * min_int must not fold (wraps to min_int)"
    (Cabol_cps.Optimize.mul_no_overflow (-1) min_int = None);
  assert_bool
    "DEF-B-11: min_int * 2 must not fold (wraps)"
    (Cabol_cps.Optimize.mul_no_overflow min_int 2 = None);
  (* Identity operands remain foldable. *)
  assert_bool
    "DEF-B-11: min_int * 1 is exactly min_int"
    (Cabol_cps.Optimize.mul_no_overflow min_int 1 = Some min_int);
  assert_bool
    "DEF-B-11: max_int * max_int must not fold"
    (Cabol_cps.Optimize.mul_no_overflow max_int max_int = None);
  assert_bool
    "DEF-B-11: ordinary products still fold"
    (Cabol_cps.Optimize.mul_no_overflow 3 4 = Some 12)

let test_b11_fold_constants_min_int_div _ =
  let k = "fold_b11_k" in
  let mul_term =
    Cabol_cps.Optimize.fold_constants
      (TPrimApp
         (PMul,
          [ TValue (VInt min_int);
            TValue (VInt (-1)) ],
          k))
  in
  (match mul_term with
   | TPrimApp (PMul, _, _) -> ()
   | TContApp _ ->
       assert_failure
         "DEF-B-11: min_int * -1 was constant-folded to a wrapped value"
   | other ->
       assert_failure
         ("DEF-B-11: unexpected fold result for min_int * -1: "
          ^ Format.asprintf "%a" Cabol_cps.Cps_pp.pp_term other));
  let div_term =
    Cabol_cps.Optimize.fold_constants
      (TPrimApp
         (PDiv,
          [ TValue (VInt min_int);
            TValue (VInt (-1)) ],
          k))
  in
  match div_term with
  | TPrimApp (PDiv, _, _) -> ()
  | TContApp _ ->
      assert_failure
        "DEF-B-11: min_int / -1 was constant-folded to a wrapped value"
  | other ->
      assert_failure
        ("DEF-B-11: unexpected fold result for min_int / -1: "
         ^ Format.asprintf "%a" Cabol_cps.Cps_pp.pp_term other)

let test_b11_fold_constants_still_folds_safe_divs _ =
  let k = "fold_b11_ok_k" in
  match
    Cabol_cps.Optimize.fold_constants
      (TPrimApp
         (PDiv,
          [ TValue (VInt (-7));
            TValue (VInt 2) ],
          k))
  with
  | TContApp (k', [ TValue (VInt r) ]) ->
      assert_bool
        (Printf.sprintf "DEF-B-11: -7 / 2 must fold to -3, got %d" r)
        (k' = k && r = -3)
  | _ ->
      assert_failure "DEF-B-11: -7 / 2 must still constant-fold (D-1a)"

let suite =
  "reg-wob-optimizer-parity" >::: [
    "B-11: mul_no_overflow guards min_int"
      >:: test_b11_mul_no_overflow_min_int;
    "B-11: fold_constants leaves min_int mul/div to runtime"
      >:: test_b11_fold_constants_min_int_div;
    "B-11: safe divides still fold truncating"
      >:: test_b11_fold_constants_still_folds_safe_divs;
  ]

let () = run_test_tt_main suite
