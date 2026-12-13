(** Wave 4e shaping, exercised as named UPLC and with the reference CEK. *)
open OUnit2
open Cabol_uplc.Uplc_ast
module O = Cabol_uplc.Optimize
module C = Cabol_uplc.Compact
module E = Cabol_backend.Eval_reference

let name i = Name ("x", i)
let var i = Var (name i)
let lam i b = Lambda (name i, b)
let bind i v b = Apply (lam i b, v)
let op f a b = Apply (Apply (Builtin f, a), b)
let sub = op SubtractInteger

let check expected term =
  match expected, E.run (mk_program term) with
  | Some n, E.Success (E.VConst (Integer m)) -> assert_equal n (Z.to_int m)
  | None, E.Failure _ -> ()
  | _, E.Failure msg | _, E.Unsupported msg -> assert_failure msg
  | _ -> assert_failure "unexpected success or value"

let both rewrite expected t =
  check expected t;
  let t' = rewrite t in
  check expected t';
  t'

let tuple _ =
  let t = bind 1 (mk_integer 10) @@ bind 2 (mk_integer 2) @@
    bind 3 (mk_integer 3) @@ bind 4 (mk_integer 4) @@
    bind 5 (var 1) (sub (var 5) (sub (var 2) (sub (var 3) (var 4)))) in
  match both C.prelude (Some 7) t with
  | Case (Constr (0, [_; _; _; _]), [_]) -> ()
  | _ -> assert_failure "expected only the four independent definitions"

let direct = C.direct ~is_z:O.is_z_combinator ~uses:O.count_name_uses
    ~subst:O.uplc_subst_name

let z =
  let half = lam 2 (Apply (var 1, lam 3 (Apply (Apply (var 2, var 2), var 3)))) in
  lam 1 (Apply (half, half))

let recursion _ =
  let step = lam 4 (lam 5 (Case (op EqualsInteger (var 5) (mk_integer 0),
    [Apply (var 4, sub (var 5) (mk_integer 1));
     bind 4 (mk_integer 42) (var 4)]))) in
  let call f n = Apply (Apply (f, step), mk_integer n) in
  let shared = bind 6 z (op AddInteger (call (var 6) 4) (call (var 6) 7)) in
  List.iter (fun (n, t) ->
    assert_equal 0 (O.count_z_combinators (both direct (Some n) t)))
    [42, call z 3; 84, shared];
  (* Applying the step must still fail even when its result is unused. *)
  let bad = bind 7 (Apply (z, lam 4 Error)) (mk_integer 1) in
  assert_equal 1 (O.count_z_combinators (both direct None bad));
  let shadow = bind 6 z (bind 6 (lam 7 (mk_integer 17)) (Apply (var 6, step))) in
  ignore (both direct (Some 17) shadow)

let un x = Apply (Builtin UnConstrData, x)
let fields d tag fs b = Case (un d, [lam tag (lam fs b)])
let constr i = Constant (Data (Constr (Z.of_int i, [I (Z.of_int 7)])))
let projections _ =
  let head t = Apply (Force (Builtin HeadList), t) in
  let body = fields (var 1) 6 7 (Case (var 6, [Apply (Builtin UnIData, head (var 7))])) in
  let t i = bind 1 (constr i) (fields (var 1) 2 3
    (Case (var 2, [Case (var 3, [lam 4 (lam 5 body); Error]); Error]))) in
  ignore (both C.projections None (t 1));
  (match both C.projections (Some 7) (t 0) with
   | Apply (Lambda (_, Case (_, [Lambda (_, Lambda (_, Case (_, [
       Case (_, [Lambda (_, Lambda (_, Apply (Builtin UnIData, Var h))); _]); _])))])), _)
       when h = name 4 -> ()
   | _ -> assert_failure "expected reuse of matched head");
  let shadow = bind 1 (constr 0) (fields (var 1) 2 3 (bind 1 (constr 1) body)) in
  ignore (both C.projections None shadow);
  let generic = lam 1 (Case (var 1, [lam 2 (lam 3 (head (var 1))); Error])) in
  assert_equal generic (C.projections generic)

let dominated _ =
  let tail v = Apply (Force (Builtin TailList), v) in
  let drop v = Apply (Apply (Force (Builtin DropList), mk_integer 1), v) in
  let guard xs body = Case (xs, [Error; body]) in
  let arity d first second = bind 1 d @@ fields (var 1) 2 3
    (guard (first (var 3)) (guard (second (var 3)) (mk_integer 8))) in
  let once = bind 1 (constr 0) @@ fields (var 1) 2 3
    (guard (tail (var 3)) (mk_integer 8)) in
  assert_equal once (both C.projections (Some 8) (arity (constr 0) tail tail));
  ignore (both C.projections None
    (arity (Constant (Data (Constr (Z.zero, [])))) drop tail));
  let decode () = Apply (Builtin UnIData, var 1) in
  let t = bind 1 (Constant (Data (I (Z.of_int 8)))) @@ bind 2 (decode ()) (decode ()) in
  assert_equal (bind 1 (Constant (Data (I (Z.of_int 8)))) (bind 2 (decode ()) (var 2)))
    (both C.projections (Some 8) t)

let coins _ =
  let ada = B Bytes.empty in
  let token = Bytes.of_string "x" in
  let n i = I (Z.of_int i) in
  let amounts entries = Map [ada, Map entries] in
  let data d = Constant (Data d) in
  let native d = Apply (Builtin UnValueData, data d) in
  let lookup tok value =
    Apply (op LookupCoin (Constant (ByteString Bytes.empty))
             (Constant (ByteString tok)), value) in
  let d = amounts [ada, n 42; B token, n (-7)] in
  check (Some 42) (lookup Bytes.empty (native d));
  check (Some (-7)) (lookup token (native d));
  check (Some 0) (lookup (Bytes.of_string "missing") (native d));
  check None (lookup Bytes.empty (data d));
  check None (Apply (Builtin UnMapData, native d));
  List.iter (fun malformed ->
    let term = bind 9 (lookup Bytes.empty (native malformed)) (mk_integer 1) in
    ignore (both (O.optimize_at_level Cabol_common.Optimization_level.O3) None term))
    [n 0; Map [ada, Map []]; amounts [ada, n 0]; amounts [ada, n 1; ada, n 2];
     amounts [B token, n 3; ada, n 4]; amounts [n 3, n 1];
     amounts [B (Bytes.make 33 'x'), n 1]; amounts [ada, I (Z.shift_left Z.one 127)]]

let () = run_test_tt_main ("compact" >::: [
  "dominated" >:: dominated;
  "coins" >:: coins;
  "prelude" >:: tuple;
  "recursion" >:: recursion;
  "projections" >:: projections;
])
