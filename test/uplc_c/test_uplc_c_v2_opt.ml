(** [uplcrane-v2] optimizer unit tests: binary switch dispatch,
    small-helper inlining, byte-loop idioms, dead-function elimination,
    identity conversions and constant folding.

    AST-level assertions run [Uplc_c_v2_opt.optimize_program] directly;
    term-level assertions compile through the public v2 backend and
    inspect the emitted UPLC term. *)

open OUnit2
module C = Cabol_uplc_c.Uplc_c
module V2 = Cabol_uplc_c.Uplc_c_v2_backend
module VA = Cabol_uplc_c.Uplc_c_v2_ast
module Opt = Cabol_uplc_c.Uplc_c_v2_opt
module B = Cabol_backend
module U = Cabol_uplc.Uplc_ast

let v2_config =
  { (C.default_config ()) with
    B.Backend_config.target = B.Backend_config.Uplcrane_v2;
    B.Backend_config.entry_mode = B.Backend_config.Main_zero }

let compile_ok source =
  let out =
    C.compile_source_with ~config:v2_config ~filename:"opt_stub.c" source
  in
  match out.B.Compile.artifacts with
  | Some arts -> arts.B.Backend_artifacts.uplc_program.term
  | None ->
      assert_failure
        ("v2 compilation failed:\n"
         ^ String.concat "\n" (List.map B.Diagnostic.to_string out.B.Compile.diagnostics))

let optimize_ok source =
  match V2.parse_source ~filename:"opt_stub.c" source with
  | Error d -> assert_failure ("parse failed: " ^ B.Diagnostic.to_string d)
  | Ok prog -> Opt.optimize_program prog

let rec walk_expr_all f (e : VA.expr) =
  f e;
  match e.node with
  | VA.Member (a, _) | VA.Arrow (a, _) | VA.Unary (_, a) | VA.Cast (_, a)
  | VA.SizeofExpr a | VA.IncDec (a, _, _) ->
      walk_expr_all f a
  | VA.Index (a, b) | VA.Binary (_, a, b) | VA.Assign (_, a, b)
  | VA.Comma (a, b) ->
      walk_expr_all f a; walk_expr_all f b
  | VA.Ternary (a, b, c) ->
      walk_expr_all f a; walk_expr_all f b; walk_expr_all f c
  | VA.Call (c, args) -> walk_expr_all f c; List.iter (walk_expr_all f) args
  | VA.InitList items -> List.iter (fun (_, v) -> walk_expr_all f v) items
  | _ -> ()

let walk_body f (s : VA.stmt) =
  let rec go (s : VA.stmt) =
    match s.stmt with
    | VA.Block bs -> List.iter go bs
    | VA.Decl d ->
        (match d.dinit with Some e -> walk_expr_all f e | None -> ())
    | VA.ExprStmt e ->
        (match e with Some e -> walk_expr_all f e | None -> ())
    | VA.If (c, a, b) ->
        walk_expr_all f c; go a; Option.iter go b
    | VA.While (c, b) -> walk_expr_all f c; go b
    | VA.DoWhile (b, c) -> go b; walk_expr_all f c
    | VA.For (i, c, st, b) ->
        (match i with Some x -> go x | None -> ());
        (match c with Some e -> walk_expr_all f e | None -> ());
        (match st with Some e -> walk_expr_all f e | None -> ());
        go b
    | VA.Switch (v, cases) ->
        walk_expr_all f v;
        List.iter
          (fun (l, bs) ->
            (match l with Some e -> walk_expr_all f e | None -> ());
            List.iter go bs)
          cases
    | VA.Return e ->
        (match e with Some e -> walk_expr_all f e | None -> ())
    | VA.Label (_, inner) -> go inner
    | _ -> ()
  in
  go s

let fn_body prog name =
  let found = ref None in
  List.iter
    (function
      | VA.FunctionDecl f when f.fname = name -> found := f.fbody
      | _ -> ())
    prog.VA.declarations;
  !found

let calls_to prog_from body name =
  let n = ref 0 in
  (match body with
   | Some body ->
       walk_body
         (fun e ->
           match e.node with
           | VA.Call ({ node = VA.Name f; _ }, _) when f = name -> incr n
           | _ -> ())
         body
   | None -> ());
  ignore prog_from;
  !n

let has_call_named body name =
  let found = ref false in
  (match body with
   | Some body ->
       walk_body
         (fun e ->
           match e.node with
           | VA.Call ({ node = VA.Name f; _ }, _) when f = name ->
               found := true
           | _ -> ())
         body
   | None -> ());
  !found

(* ---------- inlining ---------- *)

let test_inline_small_helper _ =
  let source = {|
static int twice(int x) { return x + x; }
static int g;
int main(void) { g = twice(21); return g; }
|} in
  let prog = optimize_ok source in
  let main_body = fn_body prog "main" in
  assert_equal ~msg:"small helper must be inlined at its call site" 0
    (calls_to prog main_body "twice");
  (* the inlined definition remains available but is the only
     remaining direct reference is none: DCE may drop it entirely *)
  (match fn_body prog "twice" with
   | None -> ()
   | Some _ -> ())

let test_no_inline_recursive _ =
  let source = {|
static int fact(int n) { if (n <= 1) return 1; return n * fact(n - 1); }
int main(void) { return fact(5); }
|} in
  let prog = optimize_ok source in
  assert_bool "recursive helper must stay a call"
    (has_call_named (fn_body prog "main") "fact")

let test_inline_early_return_guards _ =
  (* Declared-after-early-return shape (cart_readExHirom): the
     declaration after the conditional return must stay in scope for
     later statements after inlining. *)
  let source = {|
static unsigned char buf[8];
static int pick(int bank, int adr) {
  if (bank < 2 && adr > 3) {
    return buf[1];
  }
  int second = bank < 4;
  bank &= 3;
  if (adr > 2 || bank >= 2) {
    return buf[second ? 2 : 0];
  }
  return buf[3];
}
int main(void) { return pick(1, 5) + pick(3, 1); }
|} in
  ignore (compile_ok source)

let test_nested_inline_decl_pairing _ =
  (* Regression: a guarded Decl created by inlining [g] into [f] must
     keep its slot when [f] is itself inlined into [main] (the bare /
     guarded pair must not split into two slots). *)
  let source = {|
static unsigned char heap[1024];
static unsigned int bump;
static unsigned int align8(unsigned int n) { return (n + 7u) & ~7u; }
void *myalloc(unsigned int n) {
  unsigned int need = align8(n);
  if (bump + need > 512u) return (void *)0;
  unsigned char *p = heap + bump;
  bump += need;
  for (unsigned int i = 0; i < need; i++) p[i] = 0;
  return p;
}
typedef struct { int x; } Box;
static Box *make_box(int v) {
  Box *b = (Box *)myalloc(sizeof(Box));
  b->x = v;
  return b;
}
static Box *g_box;
int main(void) {
  g_box = make_box(7);
  return g_box->x;
}
|} in
  ignore (compile_ok source)

(* ---------- byte-loop idioms ---------- *)

let test_idiom_memset_memcpy _ =
  let source = {|
typedef unsigned char u8;
typedef unsigned int u32;
static void g_zero(void *d, u8 v, u32 n) {
  u8 *dd = d;
  while (n--) *dd++ = v;
}
void *memset(void *d, int v, u32 n) { g_zero(d, (u8)v, n); return d; }
void *memcpy(void *d, const void *s, u32 n) {
  u8 *dd = d; const u8 *ss = s;
  while (n--) *dd++ = *ss++;
  return d;
}
static u8 buf[16];
static u8 srcb[16];
int main(void) {
  memset(buf, 0, 16);
  memcpy(buf, srcb, 16);
  return buf[0];
}
|} in
  let prog = optimize_ok source in
  assert_bool "MemSet idiom must be present after inlining"
    (has_call_named (fn_body prog "memset") "__v2_memset"
     || has_call_named (fn_body prog "g_zero") "__v2_memset"
     || has_call_named (fn_body prog "main") "__v2_memset");
  assert_bool "MemCopy idiom must be present after inlining"
    (has_call_named (fn_body prog "memcpy") "__v2_memcpy"
     || has_call_named (fn_body prog "main") "__v2_memcpy");
  ignore (compile_ok source)

let test_idiom_for_zero_fill _ =
  let source = {|
typedef unsigned char u8;
typedef unsigned int u32;
void *myalloc(u32 n) {
  static u8 heap[256];
  u8 *p = heap;
  for (u32 i = 0; i < n; i++) p[i] = 0;
  return p;
}
int main(void) { void *p = myalloc(9); return p != (void *)0; }
|} in
  let prog = optimize_ok source in
  assert_bool "for-index zero fill must become MemSet"
    (has_call_named (fn_body prog "myalloc") "__v2_memset")

let test_idiom_rejects_effectful_loop _ =
  let source = {|
typedef unsigned char u8;
typedef unsigned int u32;
static u32 calls;
static u32 nextv(void) { calls++; return 1; }
void fill(u8 *p, u32 n) {
  for (u32 i = 0; i < n; i++) p[i] = (u8)nextv();
}
int main(void) { u8 b[4]; fill(b, 4); return b[0] + (int)calls; }
|} in
  let prog = optimize_ok source in
  assert_bool "loop with call in body must not become MemSet"
    (not (has_call_named (fn_body prog "fill") "__v2_memset"))

(* ---------- dead-function elimination ---------- *)

let test_dce_drops_dead_keeps_export _ =
  let source = {|
static int dead_helper(int x) { return x * 3; }
static int live_helper(int x) { return x + 1; }
void doom_guest_init(const void *p, int n) { (void)p; (void)n; }
void doom_guest_tick(int t) { (void)t; }
void *doom_guest_fb_ptr(void) { return (void *)0; }
int doom_guest_gametic(void) { return (1 ? live_helper(1) : 0); }
|} in
  let prog = optimize_ok source in
  assert_bool "unreferenced helper must be eliminated"
    (fn_body prog "dead_helper" = None);
  assert_bool "reachable helper must be kept"
    (fn_body prog "live_helper" <> None);
  assert_bool "export must be kept"
    (fn_body prog "doom_guest_init" <> None)

(* ---------- term-level: switch / folding / conversions ---------- *)

let term_contains_builtin name t =
  let found = ref false in
  let rec go = function
    | U.TLocated (_, x) -> go x
    | U.Builtin b -> if b = name then found := true
    | U.Apply (a, b) -> go a; go b
    | U.Lambda (_, b) -> go b
    | U.Delay b | U.Force b -> go b
    | U.Constr (_, fs) -> List.iter go fs
    | U.Case (s, bs) -> go s; List.iter go bs
    | U.Var _ | U.Constant _ | U.Error -> ()
  in
  go t;
  !found

let term_count_builtin name t =
  let n = ref 0 in
  let rec go = function
    | U.TLocated (_, x) -> go x
    | U.Builtin b -> if b = name then incr n
    | U.Apply (a, b) -> go a; go b
    | U.Lambda (_, b) -> go b
    | U.Delay b | U.Force b -> go b
    | U.Constr (_, fs) -> List.iter go fs
    | U.Case (s, bs) -> go s; List.iter go bs
    | U.Var _ | U.Constant _ | U.Error -> ()
  in
  go t;
  !n

let dense_switch_source =
  let cases =
    String.concat ""
      (List.init 16 (fun i ->
           Printf.sprintf "    case %d: r = %d; break;\n" (i * 7) (i + 100)))
  in
  "static int dispatch(int op) {\n  int r = -1;\n  switch (op) {\n"
  ^ cases
  ^ "    default: r = 999; break;\n  }\n  return r;\n}\n"
  ^ "int main(void) { return dispatch(21); }\n"

let test_binary_switch _ =
  let t = compile_ok dense_switch_source in
  assert_bool "dense switch must dispatch with LessThanInteger ranges"
    (term_contains_builtin U.LessThanInteger t);
  let eqs = term_count_builtin U.EqualsInteger t in
  assert_bool
    (Printf.sprintf "binary dispatch must use O(log n) equality tests, got %d" eqs)
    (eqs <= 24)

let fallthrough_switch_source = {|
static int classify(int x) {
  int r = 0;
  switch (x) {
    case 1:
    case 2:
      r += 10;
      /* fall through */
    case 3:
      r += 100;
      break;
    default:
      r = -5;
      break;
  }
  return r;
}
int main(void) { return classify(2); }
|}

let test_fallthrough_switch_compiles _ =
  ignore (compile_ok fallthrough_switch_source)

let test_const_fold_literals _ =
  let t = compile_ok "int main(void) { return (2 + 3) * 4; }\n" in
  let has_const20 = ref false in
  let rec go = function
    | U.TLocated (_, x) -> go x
    | U.Constant (U.Integer z) when Z.equal z (Z.of_int 20) -> has_const20 := true
    | U.Apply (a, b) -> go a; go b
    | U.Lambda (_, b) -> go b
    | U.Delay b | U.Force b -> go b
    | U.Constr (_, fs) -> List.iter go fs
    | U.Case (s, bs) -> go s; List.iter go bs
    | U.Var _ | U.Constant _ | U.Builtin _ | U.Error -> ()
  in
  go t;
  assert_bool "literal arithmetic must fold to a constant" !has_const20

let test_no_fold_mutable_global _ =
  let source = {|
static int g = 5;
int main(void) { g = 9; return g + 1; }
|} in
  let t = compile_ok source in
  assert_bool "mutable global arithmetic must not be folded"
    (term_contains_builtin U.I32Add t)

let test_identity_convert_no_ite _ =
  (* Assigning i32->i32 must not wrap in a to_u32 range check (LessThan
     on the value against 0); a widening u16->i32 store still must
     sign-extend.  We only assert compilation and shape sanity here. *)
  let source = {|
static int g;
static short h;
int main(void) { g = 3; h = -2; return g + h; }
|} in
  ignore (compile_ok source)

let () =
  run_test_tt_main
    ("uplC uplcrane-v2 optimizations"
     >::: [ "inline small helper" >:: test_inline_small_helper;
            "no inline recursive" >:: test_no_inline_recursive;
            "inline early-return guards" >:: test_inline_early_return_guards;
            "nested inline decl pairing" >:: test_nested_inline_decl_pairing;
            "idiom memset/memcpy" >:: test_idiom_memset_memcpy;
            "idiom for zero-fill" >:: test_idiom_for_zero_fill;
            "idiom rejects effectful loop" >:: test_idiom_rejects_effectful_loop;
            "dce drops dead keeps export" >:: test_dce_drops_dead_keeps_export;
            "binary switch dispatch" >:: test_binary_switch;
            "fallthrough switch compiles" >:: test_fallthrough_switch_compiles;
            "const fold literals" >:: test_const_fold_literals;
            "no fold mutable global" >:: test_no_fold_mutable_global;
            "identity convert compiles" >:: test_identity_convert_no_ite ])
