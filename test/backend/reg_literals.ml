open OUnit2
open Cabol_uplc.Uplc_ast
module L = Cabol_uplc.Literals
module F = Cabol_uplc.Flat_encode
module E = Cabol_backend.Eval_reference

let name i = Name ("x",i)
let int = mk_integer
let bytes s = Constant (ByteString (Bytes.of_string s))
let bin op a b = Apply (Apply (Builtin op,a),b)
let add = bin AddInteger
let loc line = Cabol_common.Ast.{
  filename = "literal.cabol"; line_start = line; line_end = line; col_start = 1; col_end = 3 }
let size t = Bytes.length (Option.get (F.encode_program (1,1,0) t))
let check n t =
  match E.run (mk_program t) with
  | E.Success (E.VConst (Integer v)) -> assert_equal n (Z.to_int v)
  | E.Failure s | E.Unsupported s -> assert_failure s
  | _ -> assert_failure "integer expected"

let bits _ =
  assert_equal None (F.term_bits (Var (name 1)));
  assert_equal (Some 18) (F.term_bits (int 63));
  assert_equal (Some 26) (F.term_bits (int 64));
  List.iter (fun n ->
    let t = Constr (0,[int n;bytes (String.make n 'a');int (-n)]) in
    assert_equal (size t) (4 + Option.get (F.term_bits t) / 8))
    [0; 1; 63; 64; 127; 128; 255; 256; 512]

let share _ =
  let v = bytes (String.make 64 'z') in
  let a = TLocated (loc 2,v) and b = TLocated (loc 4,v) in
  let t = bin EqualsByteString a b in
  let result = L.share t in
  assert_bool "strict savings" (size result < size t);
  (match result with
   | Apply (Lambda (n,Apply (Apply (_,TLocated (p,Var x)),TLocated (q,Var y))),c) ->
       assert_equal (n,n,loc 2,loc 4,v) (x,y,p,q,c)
   | _ -> assert_failure "shared literal lost source occurrences");
  let small = add (int 1) (int 1) in
  assert_equal small (L.share small)

let closed _ =
  let read i = bin IndexByteString (bytes "AZ") (int i) in
  let t = TLocated (loc 5,add (read 1) (Apply (Builtin LengthOfByteString,bytes "ABC"))) in
  check 93 t;
  let folded = L.fold t in
  assert_equal (TLocated (loc 5,int 93)) folded;
  check 93 folded;
  let bad = [read (-1);read 2;bin DivideInteger (int 3) (int 0);
             Apply (Builtin UnIData,Constant (Data (B Bytes.empty)))] in
  List.iter (fun f ->
    let guarded = Case (Constant (Bool true),[f;int 42]) in
    assert_equal guarded (L.fold guarded);
    check 42 (L.fold guarded);
    assert_equal f (L.fold f)) bad;
  (* An integer Data literal with CBOR headers exceeds this redex's budget. *)
  let boxed = Apply (Builtin IData,int 1) in
  assert_equal boxed (L.fold boxed)

let sections _ =
  let x = name 1 and y = name 2 in
  let a = Var x and b = Var y in
  let work = add (add (add a b) (add b a)) (add (add a b) (add b a)) in
  let fn = Lambda (x,Lambda (y,work)) in
  let run t = check 20 (Apply (Apply (t,int 2),int 3)) in
  run fn;
  let shared = Cabol_uplc.Compact.sections fn in
  assert_bool "share outside inner lambda" (size shared < size fn);
  run shared;
  let shadow = Lambda (x,Lambda (y,Lambda (x,Lambda (y,work)))) in
  assert_equal shadow (Cabol_uplc.Compact.sections shadow);
  let fault = Apply (Builtin UnIData,Constant (Data (B Bytes.empty))) in
  let body = Case (Constant (Bool true),[add fault work;int 9]) in
  let result = Cabol_uplc.Compact.sections (Lambda (x,Lambda (y,body))) in
  check 9 (Apply (Apply (result,int 2),int 3))

let dynamic _ =
  (* Saturating a partial builtin or decoding its operand early would
     turn this untaken arm into an unconditional error. *)
  let x = name 7 in
  let fault = Apply (Builtin UnIData,Constant (Data (B Bytes.empty))) in
  let rhs = add fault (Var x) in
  let t = Lambda (x, Case (Constant (Bool false),[int 23;
      add (add rhs rhs) (add rhs rhs)])) in
  let result = Cabol_uplc.Compact.sections t in
  assert_bool "repeated guarded use" (size result < size t);
  check 23 (Apply (result,int 4));
  let sub = bin SubtractInteger in
  let fn = Lambda (x,add (sub (int 20) (Var x)) (sub (int 7) (Var x))) in
  check 19 (Apply (Cabol_uplc.Compact.sections fn,int 4))

let () = run_test_tt_main ("literals" >::: [
  "flat bits" >:: bits; "payloads" >:: share; "closed" >:: closed; "sections" >:: sections;
  "dynamic" >:: dynamic])
