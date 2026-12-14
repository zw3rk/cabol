open OUnit2
open Cabol_uplc
open Uplc_ast
module E = Cabol_backend.Eval_reference

let pack = Pack.run ~fits:(fun t ->
    Optimize.program_nesting_depth t <= Optimize.max_encodable_program_depth)

let name i = Name ("x", i)
let var i = Var (name i)
let lam i x = Lambda (name i, x)
let bind i a b = Apply (lam i b, a)
let call f args = List.fold_left (fun f a -> Apply (f,a)) f args
let params start k body =
  List.fold_right lam (List.init k (fun i -> start+i)) body
let fields k = List.init k mk_integer
let case args start body = Case (Constr (0, args), [params start (List.length args) body])
let add a b = call (Builtin AddInteger) [a; b]
let bytes t = Bytes.length (Option.get (Flat_encode.encode_program (1,1,0) t))
let rec count k = function
  | Case (Constr (0, args), [fn]) ->
      (if List.length args = k then 1 else 0) + count k fn
      + List.fold_left (fun n t -> n + count k t) 0 args
  | Lambda (_, b) | Force b | Delay b | TLocated (_, b) -> count k b
  | Apply (f,a) -> count k f + count k a
  | _ -> 0

let check want t =
  let verify u = match E.run (mk_program u) with
    | E.Success (E.VConst (Integer z)) -> assert_equal want (Ok (Z.to_int z))
    | E.Failure msg -> assert_equal want (Result.Error msg)
    | _ -> assert_failure "unexpected CEK result"
  in
  verify t;
  let result = pack t in
  assert_bool "Flat grew" (bytes result <= bytes t);
  assert_equal [] (Validator.validate_binder_uniques result);
  verify result;
  result

(* The k=3 call coalesces into an eight-field case (two + three + three). Neither a k=2 call
   nor a partial or over-applied spine may be folded into that budget. *)
let room body = case (fields 2) 50 (case (fields 3) 52 body)
let packing _ =
  let sum = add (var 1) (var 3) in
  let loc = Cabol_common.Ast.dummy_loc in
  let f = params 1 3 sum in
  let body = call (TLocated (loc, f)) (fields 3) in
  let out = check (Ok 2) (room body) in
  assert_equal ~printer:string_of_int 1 (count 8 out);
  let two = call (params 1 2 (var 2)) (fields 2) in
  assert_equal 0 (count 2 (check (Ok 1) (room two)));
  let wide = call (params 1 9 (var 9)) (fields 9) in
  assert_equal 1 (count 9 (check (Ok 8) wide));
  let named = bind 4 (params 5 9 (var 7)) (call (var 4) (fields 9)) in
  assert_equal 1 (count 9 (check (Ok 2) named));
  assert_equal named (Pack.run ~fits:(fun _ -> false) named);
  let partial = call (params 1 4 (var 1)) (fields 3) in
  assert_equal 0 (count 3 (pack (room partial)));
  let unknown = lam 1 (call (var 1) (fields 9)) in
  assert_equal unknown (pack unknown);
  assert_equal body (pack body)

let order _ =
  let bad = Apply (Builtin UnIData, Constant (Data (B Bytes.empty))) in
  let div = call (Builtin DivideInteger) [mk_integer 1; mk_integer 0] in
  let err = Result.Error "unIData: expected I Data" in
  let first = case [bad; mk_unit] 1 (case [div; mk_unit] 3 (var 1)) in
  assert_equal 1 (count 4 (check err first));
  let backwards = case [div; mk_unit] 1 (case [bad; mk_unit] 3 (var 1)) in
  ignore (check (Result.Error "divideInteger: divide by zero") backwards);
  let over = call (lam 1 bad) (mk_unit :: div :: fields 7) in
  assert_equal over (check err over);
  let dependent = case (fields 3) 1 (case [var 3;mk_unit] 4 (var 4)) in
  assert_equal dependent (check (Ok 2) dependent);
  let mismatch = Case (Constr (0, fields 3), [params 1 2 bad]) in
  assert_equal mismatch (check err mismatch);
  let extra = Case (Constr (0, fields 3), [params 1 4 (case (fields 3) 5 (var 1))]) in
  assert_equal extra (pack extra);
  let free = call (var 99) (fields 8) in
  assert_equal free (pack free);
  let dbn = lam 1 (Var (DeBruijn 1)) in
  assert_equal dbn (pack dbn)

let rec sum x = function 1 -> var x | n -> add (var x) (sum x (n-1))

let distances _ =
  let t = case (fields 128) 1 (add (sum 1 6) (var 128)) in
  let u = check (Ok 127) t in
  assert_equal ~printer:string_of_int (bytes t - 6) (bytes u);
  let distant k = bind 1 (mk_integer 7)
      (Force (Delay (case (fields k) 2 (sum 1 7)))) in
  let close = distant 126 in
  assert_equal close (check (Ok 49) close);
  let far = distant 127 in
  let aliased = check (Ok 49) far in
  assert_bool "128th binder should have a local alias" (bytes aliased < bytes far)

let () = run_test_tt_main ("pack" >::: [
  "saturation" >:: packing; "order" >:: order; "distances" >:: distances])
