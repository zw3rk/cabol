(** Wave 3e-3 — [Cardano_ir] micro-unlock battery for Stage A (Wave 3f
    clusters C2 & D).

    Covers the new Phase 3e-3 constructors end to end (compiled at both
    [-O3] and labelled [-O1], executed through pinned [pluc]):

    - bounded [EForRange] loops: fixed-iteration Newton convergence
      (Stableswap CU-045 shape), bounded bubble-sort/median (CU-059
      shape), fixed-depth halving folds (CU-229 trie-step shape), empty
      ranges, over-bound fail-closed rejects, and a no-unroll code-size
      check (the body is emitted once, never duplicated per iteration);
    - direct [EMapFold] folds over [Value] asset maps (DEX pool
      validators CU-043/CU-044/CU-128, CIP-113 tokens CU-160/CU-161);
    - [EValueQty]/[EValueLovelace] conservation and diff checks over
      ledger outputs (missing entry = 0).

    Byte-string slice/concat/length for CU-229 needs no new node:
    [SliceBytes]/[AppendBytes]/[ByteLength] already lower (see the
    Phase 3c-1 unlock battery). *)

open OUnit2
open Cir_test_support

let mini ?purpose ?(params = []) ?(fns = []) name body =
  {
    IR.prog_name = name; language_id = None;
    purpose;
    script_params = params;
    check_policy = IR.Strict_lengths;
    source_path = "cu3e3.cabol";
    fns;
    body;
  }

let o3 = progs

let bare ?(redeemer = uC 1 []) ?(sigs = []) ?wdrl ?votes ?mint ~inputs
    ~outputs () =
  ctx_of ?wdrl ?votes ?mint ~inputs ~outputs
    ~range:(interval (bound neginf true) (bound posinf true))
    ~sigs ~redeemer ~scriptinfo:(uC 1 []) ()

let has_code code ds = List.exists (fun d -> d.D.code = code) ds

let expect_error code prog =
  match IR.validate prog with
  | Ok () -> assert_failure ("expected " ^ code)
  | Error ds -> assert_bool ("expected " ^ code) (has_code code ds)

let req_int name e expected rest =
  reqn name (ebinop IR.Eq e (eint expected)) rest

let efor_range ?stop ?(bound = 16) lo hi acc_ty init acc idx body =
  IR.EForRange
    ( {
        for_lo = lo;
        for_hi = hi;
        for_bound = bound;
        for_acc_ty = acc_ty;
        for_acc_init = init;
        for_acc = acc;
        for_index = idx;
        for_stop = stop;
        for_body = body;
      },
      fresh_sp () )

let emapfold m acc_ty init acc key value body =
  IR.EMapFold
    ( {
        map_fold_map = m;
        map_fold_acc_ty = acc_ty;
        map_fold_acc_init = init;
        map_fold_acc = acc;
        map_fold_key = key;
        map_fold_value = value;
        map_fold_body = body;
      },
      fresh_sp () )

let evalueqty v p t = IR.EValueQty (v, p, t, fresh_sp ())
let elovelace v = IR.EValueLovelace (v, fresh_sp ())
let emintdata = IR.ETxMintData (fresh_sp ())

(* ------------------------------------------------------------------ *)
(* EForRange: sums, Newton, empty ranges.                               *)
(* ------------------------------------------------------------------ *)

let test_for_sum _ =
  (* Sum 0..9 = 45, and the index binder sees every step. *)
  let prog =
    o3
      (mini "for-sum"
         (req_int "sum"
            (efor_range (eint 0) (eint 10) IR.TInt (eint 0) "s" "i"
               (ebinop IR.Add (evar "s") (evar "i")))
            45 eunit))
  in
  check_accept ~label:"for-range sum" prog (bare ~inputs:[] ~outputs:[] ())

let test_for_stop _ =
  let loop stop =
    efor_range ~stop (eint 0) (eint 10) IR.TInt (eint 0) "s" "i"
      (ebinop IR.Add (evar "s") (eint 2))
  in
  let pred = ebinop IR.Eq (evar "s") (ebinop IR.Add (evar "i") (eint 3)) in
  let prog = mini "stop" (req_int "early" (loop pred) 6 eunit) in
  check_accept ~label:"first true guard" (o3 prog) (bare ~inputs:[] ~outputs:[] ());
  expect_error "CIR-E-TYPE"
    (mini "bad-stop" (req_int "bad" (loop (eint 0)) 0 eunit))

let test_for_newton _ =
  (* Newton/Babylonian sqrt with a fixed 8-iteration budget (the CU-045
     Stableswap solver shape): 81 -> 9 and 144 -> 12, plus an empty
     range yielding its init. *)
  let newton n =
    efor_range (eint 0) (eint 8) IR.TInt (evar n) "x" "k"
      (ebinop IR.Div
         (ebinop IR.Add (evar "x")
            (ebinop IR.Div (evar n) (evar "x")))
         (eint 2))
  in
  let prog =
    o3
      (mini "for-newton"
         (elet "n1" IR.TInt (eint 81)
            (elet "n2" IR.TInt (eint 144)
               (elet "r1" IR.TInt (newton "n1")
                  (elet "r2" IR.TInt (newton "n2")
                     (elet "r3" IR.TInt
                        (efor_range (eint 3) (eint 3) IR.TInt (eint 7)
                           "s" "i" (evar "s"))
                        (req_int "sqrt81" (evar "r1") 9
                           (req_int "sqrt144" (evar "r2") 12
                              (req_int "empty" (evar "r3") 7 eunit)))))))))
  in
  check_accept ~label:"for-range newton" prog
    (bare ~inputs:[] ~outputs:[] ())

let test_for_halving _ =
  (* Fixed-depth halving (the CU-229 bounded trie-step shape):
     100 -> 50 -> 25 -> 12 -> 6. *)
  let prog =
    o3
      (mini "for-halving"
         (req_int "halved"
            (efor_range (eint 0) (eint 4) IR.TInt (eint 100) "h" "k"
               (ebinop IR.Div (evar "h") (eint 2)))
            6 eunit))
  in
  check_accept ~label:"for-range halving" prog
    (bare ~inputs:[] ~outputs:[] ())

let test_for_bound_reject _ =
  (* Width 100 exceeds the static bound 8: fail closed. *)
  let prog =
    o3
      (mini "for-overbound"
         (elet "_r" IR.TInt
            (efor_range ~bound:8 (eint 0) (eint 100) IR.TInt (eint 0)
               "s" "i"
               (ebinop IR.Add (evar "s") (evar "i")))
            eunit))
  in
  check_reject ~expect:"cir: for-range exceeds static bound"
    ~label:"for-range over bound" prog
    (bare ~inputs:[] ~outputs:[] ())

let test_for_validate _ =
  let good =
    efor_range (eint 0) (eint 4) IR.TInt (eint 0) "s" "i" (evar "s")
  in
  (match IR.validate (mini "ok" (elet "_r" IR.TInt good eunit)) with
  | Ok () -> ()
  | Error ds -> assert_failure ("for-range should validate: " ^ diag_text ds));
  expect_error "CIR-E-ARITY"
    (mini "bound-zero"
       (elet "_r" IR.TInt
          (efor_range ~bound:0 (eint 0) (eint 4) IR.TInt (eint 0) "s"
             "i" (evar "s"))
          eunit));
  expect_error "CIR-E-ARITY"
    (mini "bound-huge"
       (elet "_r" IR.TInt
          (efor_range ~bound:(IR.max_for_range_bound + 1) (eint 0)
             (eint 4) IR.TInt (eint 0) "s" "i" (evar "s"))
          eunit));
  expect_error "CIR-E-TYPE"
    (mini "lo-bool"
       (elet "_r" IR.TInt
          (efor_range (ebool true) (eint 4) IR.TInt (eint 0) "s" "i"
             (evar "s"))
          eunit));
  expect_error "CIR-E-TYPE"
    (mini "acc-mismatch"
       (elet "_r" IR.TInt
          (efor_range (eint 0) (eint 4) IR.TInt (ebool true) "s" "i"
             (evar "s"))
          eunit));
  expect_error "CIR-E-RESERVED"
    (mini "reserved-acc"
       (elet "_r" IR.TInt
          (efor_range (eint 0) (eint 4) IR.TInt (eint 0) "cir_evil" "i"
             (evar "cir_evil"))
          eunit))

(* ------------------------------------------------------------------ *)
(* EForRange: bounded bubble-sort / median (CU-059 shape).               *)
(* ------------------------------------------------------------------ *)

let t3 =
  IR.TRecord
    {
      name = "T3";
      constr_tag = 0;
      arity = IR.Exact_arity;
      fields = [ ("a", IR.TInt); ("b", IR.TInt); ("c", IR.TInt) ];
    }

(** One bubble pass over the triple in [s]: compare-swap (0,1) then
    (1,2). Two passes sort any triple. *)
let bubble_pass s =
  elet "s1" t3
    (eif
       (ebinop IR.Lt (eproject (evar s) 1) (eproject (evar s) 0))
       (emake_record t3
          [ eproject (evar s) 1; eproject (evar s) 0; eproject (evar s) 2 ])
       (evar s))
    (eif
       (ebinop IR.Lt (eproject (evar "s1") 2) (eproject (evar "s1") 1))
       (emake_record t3
          [
            eproject (evar "s1") 0;
            eproject (evar "s1") 2;
            eproject (evar "s1") 1;
          ])
       (evar "s1"))

let test_bounded_sort_median _ =
  (* (3,1,2) sorts to (1,2,3) after two bounded passes: median 2. *)
  let prog =
    o3
      (mini "bounded-sort"
         (elet "sorted" t3
            (efor_range (eint 0) (eint 2) t3
               (emake_record t3 [ eint 3; eint 1; eint 2 ])
               "s" "k" (bubble_pass "s"))
            (req_int "min" (eproject (evar "sorted") 0) 1
               (req_int "median" (eproject (evar "sorted") 1) 2
                  (req_int "max" (eproject (evar "sorted") 2) 3 eunit)))))
  in
  check_accept ~label:"bounded sort/median" prog
    (bare ~inputs:[] ~outputs:[] ())

(* ------------------------------------------------------------------ *)
(* EMapFold over Value maps + EValueQty/EValueLovelace conservation.    *)
(* ------------------------------------------------------------------ *)

let policy_q = Bytes.make 28 'Q'
let token_u2 = Bytes.of_string "U2"
let token_t = Bytes.of_string "T"

let dex_mint =
  [
    (uB policy_b, uM [ (uB token_b, uI 9); (uB token_u2, uI 3) ]);
    (uB policy_q, uM [ (uB token_t, uI 2) ]);
  ]

let test_mapfold_sums _ =
  (* Nested EMapFold over the mint Value sums every quantity
     (9 + 3 + 2 = 14): the DEX pool validator census shape
     (CU-043/CU-044/CU-128). *)
  let inner =
    emapfold (evar "inner") IR.TInt (evar "s") "s2" "tok" "q"
      (ebinop IR.Add (evar "s2") (evar "q"))
  in
  let prog =
    o3
      (mini "mapfold-sum"
         (req_int "total"
            (emapfold emintdata IR.TInt (eint 0) "s" "pol" "inner" inner)
            14 eunit))
  in
  check_accept ~label:"mapfold value sum" prog
    (bare ~mint:dex_mint ~inputs:[] ~outputs:[] ())

let test_mapfold_count _ =
  (* Two policies in the mint map; CIP-113 single-policy tokens
     (CU-160/CU-161) pin the count at 1. *)
  let prog =
    o3
      (mini "mapfold-count"
         (req_int "npol"
            (emapfold emintdata IR.TInt (eint 0) "s" "pol" "inner"
               (ebinop IR.Add (evar "s") (eint 1)))
            2 eunit))
  in
  check_accept ~label:"mapfold policy count" prog
    (bare ~mint:dex_mint ~inputs:[] ~outputs:[] ())

let test_value_qty _ =
  (* EValueQty reads a known quantity, 0 for a missing token; the mint
     carries no ADA so EValueLovelace is 0. *)
  let prog =
    o3
      (mini "value-qty"
         (req_int "known"
            (evalueqty emintdata (ebytes policy_b) (ebytes token_b))
            9
            (req_int "missing"
               (evalueqty emintdata (ebytes policy_b)
                  (ebytes (Bytes.of_string "NOPE")))
               0
               (req_int "lovelace-zero" (elovelace emintdata) 0 eunit))))
  in
  check_accept ~label:"value qty" prog
    (bare ~mint:dex_mint ~inputs:[] ~outputs:[] ())

let out_a =
  txout (addr_pkh (Bytes.make 28 'K')) 1_000_000 [ (policy_b, token_b, 7) ]
    None

let out_b = txout (addr_pkh (Bytes.make 28 'H')) 500_000 [] None

let output_sums qty_expr =
  IR.EFold
    ( {
        fold_coll = IR.TxOutputs;
        fold_acc_ty = IR.TInt;
        fold_acc_init = eint 0;
        fold_acc = "s";
        fold_elem = "x";
        fold_index = "i";
        fold_pred = None;
        fold_body =
          elet "v" IR.value_ty
            (etxout IR.OutValueData (evar "x"))
            (ebinop IR.Add (evar "s") qty_expr);
      },
      fresh_sp () )

let test_output_conservation _ =
  (* Pool output census (CU-043 shape): lovelace and token totals over
     real ledger outputs via EValueLovelace/EValueQty. *)
  let prog =
    o3
      (mini "output-conservation"
         (req_int "lovelace" (output_sums (elovelace (evar "v"))) 1_500_000
            (req_int "tokens"
               (output_sums
                  (evalueqty (evar "v") (ebytes policy_b)
                     (ebytes token_b)))
               7 eunit)))
  in
  check_accept ~label:"output value conservation" prog
    (bare ~inputs:[] ~outputs:[ out_a; out_b ] ())

let test_value_validate _ =
  (match
     IR.validate
       (mini "value-ok"
          (elet "_q" IR.TInt
             (evalueqty emintdata (ebytes policy_b) (ebytes token_b))
             eunit))
   with
  | Ok () -> ()
  | Error ds ->
      assert_failure ("value qty should validate: " ^ diag_text ds));
  expect_error "CIR-E-TYPE"
    (mini "qty-bad-value"
       (elet "_q" IR.TInt
          (evalueqty (eint 1) (ebytes policy_b) (ebytes token_b))
          eunit));
  expect_error "CIR-E-TYPE"
    (mini "qty-bad-token"
       (elet "_q" IR.TInt
          (evalueqty emintdata (eint 1) (ebytes token_b))
          eunit));
  expect_error "CIR-E-TYPE"
    (mini "mapfold-nomap"
       (elet "_s" IR.TInt
          (emapfold (eint 1) IR.TInt (eint 0) "s" "k" "v" (evar "s"))
          eunit))

(* ------------------------------------------------------------------ *)
(* No exponential AST blowup: the body is emitted once.                  *)
(* ------------------------------------------------------------------ *)

let newton_body acc n =
  ebinop IR.Div
    (ebinop IR.Add (evar acc) (ebinop IR.Div (evar n) (evar acc)))
    (eint 2)

let test_no_unroll _ =
  (* The same Newton body under bound 8 vs bound 4096: UPLC size must
     not scale with the bound (one shared step combinator, applied
     once). *)
  let loop bound =
    mini "for-size"
      (elet "n" IR.TInt (eint 81)
         (elet "r" IR.TInt
            (efor_range ~bound (eint 0) (eint 8) IR.TInt (evar "n") "x"
               "k" (newton_body "x" "n"))
            eunit))
  in
  let small = compile_text O.O3 (loop 8) in
  let big = compile_text O.O3 (loop IR.max_for_range_bound) in
  let ls = String.length small and lb = String.length big in
  assert_bool
    (Printf.sprintf
       "for-range body must be shared, not unrolled: bound 8 -> %d bytes, \
        bound %d -> %d bytes"
       ls IR.max_for_range_bound lb)
    (abs (lb - ls) < 64)

(* ------------------------------------------------------------------ *)
(* Native-record projection chains: consecutive [EProject] lets from   *)
(* the same [Rep_sop] record variable lower through one fused Case.    *)
(* The record source is an [EForRange] accumulator result, so the      *)
(* projections cannot be folded away against a literal [EMakeRecord].  *)
(* ------------------------------------------------------------------ *)

let req_bytes name e expected rest =
  reqn name (ebinop IR.Eq e (ebytes expected)) rest

let trec4 =
  IR.TRecord
    {
      name = "T4";
      constr_tag = 0;
      arity = IR.Exact_arity;
      fields =
        [ ("a", IR.TInt); ("b", IR.TBytes); ("c", IR.TInt); ("d", IR.TInt) ];
    }

(** [r] bound to a loop-produced [trec4] = (10, "XX", 30, 40). *)
let trec4_source body =
  elet "r" trec4
    (efor_range (eint 0) (eint 2) trec4
       (emake_record trec4
          [ eint 10; ebytes (Bytes.of_string "XX"); eint 30; eint 40 ])
       "acc" "k" (evar "acc"))
    body

let tinner =
  IR.TRecord
    {
      name = "TInner";
      constr_tag = 0;
      arity = IR.Exact_arity;
      fields = [ ("p", IR.TInt); ("q", IR.TBytes); ("s", IR.TInt) ];
    }

let touter =
  IR.TRecord
    {
      name = "TOuter";
      constr_tag = 0;
      arity = IR.Exact_arity;
      fields = [ ("inr", tinner); ("n", IR.TInt) ];
    }

(** [r] bound to a loop-produced [touter] = ((111, "IN", 333), 77). *)
let touter_source body =
  elet "r" touter
    (efor_range (eint 0) (eint 2) touter
       (emake_record touter
          [
            emake_record tinner
              [ eint 111; ebytes (Bytes.of_string "IN"); eint 333 ];
            eint 77;
          ])
       "acc" "k" (evar "acc"))
    body

(** Nonsequential consecutive projections (3, then 1, then 0) of the same
    native record: each binder must receive its own field. *)
let chain_body lo_expect =
  elet "hi" IR.TInt (eproject (evar "r") 3)
    (elet "blob" IR.TBytes (eproject (evar "r") 1)
       (elet "lo" IR.TInt (eproject (evar "r") 0)
          (req_int "lo" (evar "lo") lo_expect
             (req_bytes "blob" (evar "blob") (Bytes.of_string "XX")
                (req_int "hi" (evar "hi") 40 eunit)))))

let test_proj_chain _ =
  let prog = o3 (mini "proj-chain" (trec4_source (chain_body 10))) in
  check_accept ~label:"proj chain nonsequential" prog
    (bare ~inputs:[] ~outputs:[] ())

let test_proj_chain_reject _ =
  (* Field 0 holds 10, not 40: swapping the index mapping must reject
     at exactly the [lo] check. *)
  let prog = o3 (mini "proj-chain-neg" (trec4_source (chain_body 40))) in
  check_reject ~expect:(site "lo") ~label:"proj chain wrong field" prog
    (bare ~inputs:[] ~outputs:[] ())

let test_proj_chain_early_shadow _ =
  (* The first projection rebinds [r] itself to the inner record; the
     following consecutive projections read the inner record. *)
  let body =
    elet "r" tinner (eproject (evar "r") 0)
      (elet "s2" IR.TInt (eproject (evar "r") 2)
         (elet "q" IR.TBytes (eproject (evar "r") 1)
            (elet "p" IR.TInt (eproject (evar "r") 0)
               (req_int "p" (evar "p") 111
                  (req_bytes "q" (evar "q") (Bytes.of_string "IN")
                     (req_int "s2" (evar "s2") 333 eunit))))))
  in
  let prog = o3 (mini "proj-chain-early" (touter_source body)) in
  check_accept ~label:"proj chain early shadow" prog
    (bare ~inputs:[] ~outputs:[] ())

let test_proj_chain_late_shadow _ =
  (* Two projections of the outer record, then [r] is rebound to the
     inner record mid-chain; later projections read the inner record,
     earlier binders keep the outer values. *)
  let reqs =
    req_int "hi" (evar "hi") 77
      (req_int "hi2" (evar "hi2") 77
         (req_int "p" (evar "p") 111
            (req_bytes "q" (evar "q") (Bytes.of_string "IN")
               (req_int "s2" (evar "s2") 333 eunit))))
  in
  let b3 = elet "p" IR.TInt (eproject (evar "r") 0) reqs in
  let b2 = elet "q" IR.TBytes (eproject (evar "r") 1) b3 in
  let b1 = elet "s2" IR.TInt (eproject (evar "r") 2) b2 in
  let b0 = elet "r" tinner (eproject (evar "r") 0) b1 in
  let body =
    elet "hi" IR.TInt (eproject (evar "r") 1)
      (elet "hi2" IR.TInt (eproject (evar "r") 1) b0)
  in
  let prog = o3 (mini "proj-chain-late" (touter_source body)) in
  check_accept ~label:"proj chain late shadow" prog
    (bare ~inputs:[] ~outputs:[] ())

let suite =
  "cardano_ir_wave3e_ir"
  >::: [
         "for-sum" >:: test_for_sum;
         "for-stop" >:: test_for_stop;
         "for-newton" >:: test_for_newton;
         "for-halving" >:: test_for_halving;
         "for-bound-reject" >:: test_for_bound_reject;
         "for-validate" >:: test_for_validate;
         "bounded-sort-median" >:: test_bounded_sort_median;
         "mapfold-sums" >:: test_mapfold_sums;
         "mapfold-count" >:: test_mapfold_count;
         "value-qty" >:: test_value_qty;
         "output-conservation" >:: test_output_conservation;
         "value-validate" >:: test_value_validate;
         "no-unroll" >:: test_no_unroll;
         "proj-chain" >:: test_proj_chain;
         "proj-chain-reject" >:: test_proj_chain_reject;
         "proj-chain-early-shadow" >:: test_proj_chain_early_shadow;
         "proj-chain-late-shadow" >:: test_proj_chain_late_shadow;
       ]

let () = run_test_tt_main suite
