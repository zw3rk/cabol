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

let mixed_tuple _ =
  let pack = C.prelude ~closed_lambda:(fun t -> O.ExactNameSet.is_empty (O.free_name_set t)) in
  let t = bind 1 (Force (Builtin HeadList)) @@ bind 2 (mk_integer 3) @@
    bind 3 (Apply (Builtin AddInteger, mk_integer 4)) @@ bind 4 (lam 7 (var 7)) @@
    bind 5 (lam 8 (Apply (var 3, var 8))) (Apply (var 5, Apply (var 4, var 2))) in
  (match both pack (Some 7) t with
   | Case (Constr (0, [_; _; _; _]), [_]) -> ()
   | _ -> assert_failure "only closed initializers belong in the tuple");
  let bad = bind 1 (Force (Builtin HeadList)) @@ bind 2 (mk_integer 0) @@
    bind 3 (op DivideInteger (mk_integer 1) (mk_integer 0)) @@
    bind 4 (mk_integer 7) (var 4) in
  ignore (both pack None bad)

(* A closed initializer may already saturate a faulting builtin. Its
   failure must precede the next initializer in either source order. *)
let prelude_order _ =
  let decode = Apply (Builtin UnIData, Constant (Data (B Bytes.empty))) in
  let divide = op DivideInteger (mk_integer 1) (mk_integer 0) in
  let first a b expected =
    let t = bind 1 a (bind 2 b (bind 3 (mk_integer 1) (bind 4 (mk_integer 2) (var 4)))) in
    let packed = C.prelude t in
    (match packed with
     | Case (Constr (0, [x;y;_;_]), [_]) -> assert_equal (a,b) (x,y)
     | _ -> assert_failure "expected packed initializers");
    List.iter (fun program ->
      match E.run (mk_program program) with
      | E.Failure msg -> assert_equal ~printer:Fun.id expected msg
      | _ -> assert_failure "expected first saturated builtin to fail") [t;packed]
  in
  first decode divide "unIData: expected I Data";
  first divide decode "divideInteger: divide by zero"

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
  let helper = lam 8 (lam 9 (Apply (Apply (var 8, step), var 9))) in
  let via v = Apply (Apply (var 7, v), mk_integer 4) in
  let factored calls = bind 7 helper (bind 6 z calls) in
  let ok = factored (op AddInteger (via (var 6)) (call (var 6) 1)) in
  assert_equal 0 (O.count_z_combinators (both direct (Some 84) ok));
  let other = lam 10 (lam 11 (mk_integer 5)) in
  let mixed = factored (op AddInteger (via (var 6)) (via other)) in
  assert_equal mixed (both direct (Some 47) mixed);
  let escape = factored (bind 12 (var 7) (via (var 6))) in
  assert_equal escape (both direct (Some 42) escape);
  let unguarded = bind 7 (lam 8 (var 8)) (bind 6 z (call (Apply (var 7, var 6)) 1)) in
  assert_equal unguarded (both direct (Some 42) unguarded);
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

let variant_guard _ =
  let nil xs ok = Case (xs, [Error; ok]) in
  let check = Case (var 2,
    [Case (var 3, [lam 4 (lam 5 (nil (var 5) mk_unit)); Error]);
     nil (var 3) mk_unit]) in
  let read = Case (var 3, [lam 6 (lam 7 (Apply (Builtin UnIData, var 6)))]) in
  let test tag xs first =
    let data = Constant (Data (Constr (Z.of_int tag, xs))) in
    bind 1 data (fields (var 1) 2 3
      (bind 8 check (Case (var 2, [first; mk_integer 42]))))
  in
  let one = [I Z.one] in
  let ok = test 0 one read in
  let result = both C.projections (Some 1) ok in
  (match result with
   | Apply (Lambda (_, Case (_, [Lambda (_, Lambda (_, body))])), _) ->
       assert_equal ~printer:string_of_int 1 (O.count_name_uses (name 2) body)
   | _ -> assert_failure "expected a single dominating tag split");
  (* This decoder faults even on a valid empty second variant. *)
  ignore (both C.projections (Some 42) (test 1 [] read));
  (* Guard an otherwise successful branch on malformed payloads. *)
  List.iter (fun (tag, xs) ->
    ignore (both C.projections None (test tag xs (mk_integer 7))))
    [0, []; 0, one @ one; 1, one; 2, []];
  (* Moving the first arm under the guard's h would capture x4. *)
  ignore (both C.projections (Some 9) (bind 4 (mk_integer 9) (test 0 one (var 4))));
  (* A strict let that uses its result cannot simply be discarded. *)
  let use = Apply (Apply (Force (Builtin ChooseUnit), var 8), mk_integer 8) in
  ignore (both C.projections (Some 8) (test 0 one use))

let explicit_tag_error _ =
  let eq = op EqualsInteger (var 2) (mk_integer 0) in
  let guard b = Case (eq, [Error; b]) in
  let test tag b = bind 1 (constr tag) (fields (var 1) 2 3 b) in
  let one = mk_integer 1 in
  let repeated tag = C.projections (test tag (guard (guard one))) in
  assert_equal (test 0 (guard one)) (repeated 0);
  List.iter (fun tag ->
    match E.run (mk_program (repeated tag)) with
    | E.Failure "error term" -> ()
    | _ -> assert_failure "tag guard must reach the explicit error arm")
    [-1; 1; 999]

let exact_spine _ =
  let tail v = Apply (Force (Builtin TailList), v) in
  let nil xs yes = Case (xs, [Error; yes]) in
  let pair = Case (var 3, [lam 4 (lam 5
    (Case (var 5, [lam 6 (lam 7 (nil (var 7) (Apply (Builtin UnIData, var 6))))])))]) in
  let term fields_data body =
    bind 1 (Constant (Data (Constr (Z.zero, fields_data)))) (fields (var 1) 2 3 body)
  in
  let two = [I Z.zero; I Z.one] in
  let twice = nil (tail (tail (var 3))) pair in
  assert_equal (term two pair) (both C.projections (Some 1) (term two twice));
  let drop xs = Apply (Apply (Force (Builtin DropList), mk_integer 1), xs) in
  let checked = nil (tail (drop (var 3))) pair in
  assert_equal (term two pair) (both C.projections (Some 1) (term two checked));
  List.iter (fun xs -> ignore (both C.projections None (term xs checked)))
    [[]; [I Z.one]; I Z.one :: two];
  ignore (both C.projections None (term two (nil (drop (var 3)) pair)));
  List.iter (fun xs -> ignore (both C.projections None (term xs twice)))
    [[]; [I Z.one]; I Z.one :: two];
  (* Checking one tail instead of two is a materially different guard. *)
  ignore (both C.projections None (term two (nil (tail (var 3)) pair)));
  (* A second arm on the initial cons match can accept the short list. *)
  let optional = Case (var 3, [lam 4 (lam 5 (nil (var 5) (mk_integer 8))); mk_integer 9]) in
  ignore (both C.projections None (term [] (nil (tail (var 3)) optional)))

let decoder_bool _ =
  let cond b = Force (Apply (Apply (Apply (Force (Builtin IfThenElse), b),
      Delay (mk_integer 7)), Delay Error)) in
  let decoded scrutinee branch =
    cond (fields scrutinee 2 3 (Case (var 2,
      [Case (var 3, [lam 4 (lam 5 branch); Error]); Error])))
  in
  let rewrite t = O.ifthenelse_to_case t |> O.bool_case_delay_elision in
  let ok = decoded (constr 0) (op EqualsInteger (Apply (Builtin UnIData, var 4)) (mk_integer 7)) in
  (match both rewrite (Some 7) ok with
   | Case _ -> ()
   | _ -> assert_failure "expected direct Bool case on decoder result");
  (* An integer 1 is a valid Case index but not a Boolean. *)
  let bad = decoded (constr 0) (mk_integer 1) in
  assert_equal bad (both rewrite None bad);
  let shadow = bind 4 (Constant (Bool true)) (decoded (constr 0) (var 4)) in
  assert_equal shadow (both rewrite None shadow);
  ignore (both rewrite None (decoded (constr 1) (Constant (Bool true))));
  let mk_nil = Apply (Builtin MkNilData, mk_unit) in
  let len xs = Case (xs, [Error; mk_integer 0]) in
  assert_equal (len (Constant (List (TyData, []))))
    (both C.projections (Some 0) (len mk_nil));
  ignore (both C.projections None (len (Apply (Builtin MkNilData, Error))))

let bool_folds _ =
  let cond b t f = Force (Apply (Apply (Apply (Force (Builtin IfThenElse), b),
                                            Delay t), Delay f)) in
  let fold seed next =
    let again = Apply (var 4, sub (var 5) (mk_integer 1)) in
    let update = bind 7 (lam 8 (Apply (again, var 8)))
      (cond (var 6) (Apply (var 7, mk_bool true)) (Apply (var 7, next))) in
    let last = cond (var 6) (mk_integer 42) Error in
    let step = lam 4 (lam 5 (lam 6 (Case (op EqualsInteger (var 5) (mk_integer 0),
      [update; last])))) in
    Apply (Apply (Apply (z, step), mk_integer 1), seed)
  in
  let good = fold (mk_bool false) (mk_bool true) in
  let rewrite = O.optimize_o3_without_factor in
  let result = both rewrite (Some 42) good in
  let rec has_if = function
    | Builtin IfThenElse -> true
    | TLocated (_, b) | Force b | Delay b | Lambda (_, b) -> has_if b
    | Apply (f, x) -> has_if f || has_if x
    | Case (s, bs) -> has_if s || List.exists has_if bs
    | Constr (_, xs) -> List.exists has_if xs
    | _ -> false in
  assert_bool "Boolean loop must use Case" (not (has_if result));
  (* Integer 1 selects the true Case arm, but ifThenElse must reject. *)
  ignore (both rewrite None (fold (mk_bool false) (mk_integer 1)));
  ignore (both rewrite None (fold (mk_integer 1) (mk_bool true)))

let dominated_width _ =
  let length n width =
    op EqualsInteger (Apply (Builtin LengthOfByteString, var n)) (mk_integer width) in
  let guard n body = Case (length n 3, [Error;body]) in
  let bs s = Constant (ByteString (Bytes.of_string s)) in
  let t x = bind 1 x @@ guard 1 (guard 1
    (Case (length 1 2, [mk_integer 7; Error]))) in
  let good = bs "abc" in
  assert_equal (bind 1 good (guard 1 (mk_integer 7)))
    (both C.projections (Some 7) (t good));
  ignore (both C.projections None (t (bs "aa")));
  ignore (both C.projections None (t (mk_integer 3)));
  ignore (both C.projections None
    (bind 1 good (guard 1 (bind 1 (bs "aa") (guard 1 (mk_integer 7))))));
  ignore (both C.projections None
    (bind 1 (bs "aa") (Case (length 1 3, [guard 1 (mk_integer 7); Error]))))


let decoded_pair _ =
  let project op x = Apply (Force (Force (Builtin op)), un (var x)) in
  let decode d =
    bind 1 d @@ bind 2 (project SndPair 1) @@ bind 3 (project FstPair 1)
      (Case (var 3, [Case (var 2, [lam 4 (lam 5 (Apply (Builtin UnIData, var 4)))])]))
  in
  (match both C.projections (Some 7) (decode (constr 0)) with
   | Apply (Lambda (_,Case (_,[_])),_) -> ()
   | _ -> assert_failure "expected one matched pair");
  List.iter (fun d -> ignore (both C.projections None (decode d)))
    [constr 1; Constant (Data (I Z.zero)); Constant (Data (Constr (Z.zero,[])))];
  let distinct = bind 1 (constr 0) @@ bind 2 (constr 1) @@
    bind 3 (project SndPair 1) @@ bind 4 (project FstPair 2) (var 4) in
  ignore (both C.projections (Some 1) distinct)

let width_limit _ =
  let limit n body = Case (op LessThanInteger (mk_integer n)
    (Apply (Builtin LengthOfByteString, var 1)), [body;Error]) in
  let input n body = bind 1 (Constant (ByteString (Bytes.make n 'x'))) body in
  let t n = input n (limit 3 (limit 4 (mk_integer 8))) in
  assert_equal (input 3 (limit 3 (mk_integer 8))) (both C.projections (Some 8) (t 3));
  ignore (both C.projections None (t 4));
  ignore (both C.projections None (input 3 (limit 3 (limit 2 (mk_integer 8)))))

let integer_sections _ =
  let plus t = op AddInteger t (mk_integer 1) in
  let bad = Apply (Builtin UnIData, Constant (Data (B Bytes.empty))) in
  let t n = Case (mk_integer n, [plus (mk_integer 8);plus bad;plus Error;plus (mk_bool true)]) in
  ignore (both C.prelude (Some 9) (t 0));
  List.iter (fun n -> ignore (both C.prelude None (t n))) [1;2;3]

let curried _ =
  let opt = O.optimize_o3_without_factor in
  let bad = Apply (Builtin UnIData, Constant (Data (B Bytes.empty))) in
  let use_second a b = Apply (Apply (lam 1 (lam 2 (var 2)), a), b) in
  (* The outer x must not be captured by the first formal, and the
     first argument must still be evaluated even when unused. *)
  ignore (both opt (Some 7) (bind 1 (mk_integer 7) (use_second (mk_integer 3) (var 1))));
  ignore (both opt None (use_second bad (mk_integer 4)));
  ignore (both opt None (use_second (mk_integer 4) bad))

let boolean_calls _ =
  let opt = O.optimize_o3_without_factor in
  let branch test = Force (Apply (Apply (Apply (Force (Builtin IfThenElse), test),
    Delay (mk_integer 8)), Delay Error)) in
  let call arg = Apply (var 1, arg) in
  let choose arg = bind 1 (lam 2 (branch (var 2))) (Case (mk_integer 1,
      [call (mk_bool true);call arg])) in
  ignore (both opt (Some 8) (choose (mk_bool true)));
  (* Integer Case would take arm 1. IfThenElse must reject. *)
  ignore (both opt None (choose (mk_integer 1)));
  let fn = lam 2 (lam 3 (op EqualsInteger (var 2) (var 3))) in
  let partial = call (mk_integer 7) in
  ignore (both opt None (bind 1 fn (branch partial)));
  ignore (both opt (Some 8) (bind 1 fn (branch (Apply (partial, mk_integer 7)))))

let size_rescue _ =
  let bytes t =
    match Cabol_uplc.Flat_encode.encode_program (1,1,0) t with
    | None -> assert_failure "expected closed named term"
    | Some b -> Bytes.length b
  in
  let shrink = Cabol_uplc.Size_rescue.shrink ~fits:(fun _ -> true) in
  let blob = Constant (ByteString (Bytes.make 8500 'x')) in
  let copy a b =
    bind a blob (op SubtractInteger (var b)
      (Apply (Builtin LengthOfByteString, var a))) in
  let permute i =
    let x = 30000 + i * 3 in
    let y = x + 1 in
    bind x (mk_integer 4) @@ bind y (mk_integer 7) @@ bind (x+2) blob
      (if i = 0 then sub (var x) (var y) else sub (var y) (var x)) in
  List.iter (fun (i,n) ->
    let t = Case (mk_integer i, [permute 0; permute 1]) in
    assert_bool "parameter order survives sharing"
      (bytes (both shrink (Some n) t) < 16384)
  ) [0,-3; 1,3];
  let choose i =
    bind 20001 (mk_integer 8504) @@ bind 20002 (mk_integer 8507) @@
    Case (mk_integer i, [copy 20003 20001; copy 20004 20002]) in
  List.iter (fun (i,expected) ->
    let input = choose i in
    let output = both shrink expected input in
    assert_bool "large input" (bytes input >= 16384);
    assert_bool "fits after outlining" (bytes output < 16384);
    assert_bool "depth veto"
      (Cabol_uplc.Size_rescue.shrink ~fits:(fun _ -> false) input == input);
    assert_bool "small input unchanged" (shrink output == output)
  ) [0,Some 4; 1,Some 7; 2,None];
  (* Both bad decodes are closed. A strict outer let would reject the
     unselected good arm. A missing Force would accept the bad arms. *)
  let bad = Apply (Builtin UnIData, Constant (Data (B (Bytes.make 8500 'x')))) in
  List.iter (fun (i,result) ->
    let input = Case (mk_integer i, [mk_integer 99; bad; bad]) in
    assert_bool "share guarded decode"
      (bytes (both shrink result input) < 16384)
  ) [0,Some 99; 1,None; 2,None]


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

let captured_key _ =
  let key = Apply (Builtin BData, var 1) in
  let test k = op EqualsData k (var 3) in
  let loop = lam 1 (bind 2 key (lam 3 (test (var 2)))) in
  assert_equal loop (O.beta_reduce loop);
  let once = lam 1 (lam 3 (bind 2 key (test (var 2)))) in
  assert_equal (lam 1 (lam 3 (test key))) (O.beta_reduce once)

let encoded_target _ =
  let pk = Constant (Data (B (Bytes.make 28 'P'))) in
  let raw = Apply (Builtin UnBData, var 1) in
  let encoded = Apply (Builtin BData, var 2) in
  let guard = op EqualsInteger (Apply (Builtin LengthOfByteString, var 2)) (mk_integer 28) in
  let use d = Case (op EqualsData d pk, [Error; mk_integer 7]) in
  let test key body = bind 1 key (bind 2 raw (Case (guard, [Error; body]))) in
  let optimized = both C.projections (Some 7) (test pk (use encoded)) in
  assert_equal (test pk (use (var 1))) optimized;
  ignore (both C.projections None (test (Constant (Data (I Z.zero))) (use encoded)));
  ignore (both C.projections None (test (Constant (Data (B Bytes.empty))) (use encoded)));
  let shadow = bind 2 (Constant (ByteString Bytes.empty)) (use encoded) in
  ignore (both C.projections None (test pk shadow));
  let shadow = bind 1 (Constant (Data (I Z.zero))) (use encoded) in
  ignore (both C.projections (Some 7) (test pk shadow))

let () = run_test_tt_main ("compact" >::: [
  "dominated" >:: dominated;
  "encoded target" >:: encoded_target;
  "captured byte key" >:: captured_key;
  "explicit tag error" >:: explicit_tag_error;
  "boolean folds" >:: bool_folds;
  "curried strict calls" >:: curried;
  "boolean call proof" >:: boolean_calls;
  "decoded pair" >:: decoded_pair;
  "width limit" >:: width_limit;
  "integer sections stay partial" >:: integer_sections;
  "boolean decoder" >:: decoder_bool;
  "exact spine" >:: exact_spine;
  "coins" >:: coins;
  "dominated byte width" >:: dominated_width;
  "large script sharing" >:: size_rescue;
  "prelude" >:: tuple;
  "mixed tuple" >:: mixed_tuple;
  "strict prelude order" >:: prelude_order;
  "recursion" >:: recursion;
  "projections" >:: projections;
  "variant guard" >:: variant_guard;
])
