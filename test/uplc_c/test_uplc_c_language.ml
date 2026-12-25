open OUnit2
open Uplc_c_test_support

let entry body =
  "[[plutus::validator(spending)]]\nbool entry(const ScriptContext *ctx, data_t datum, plutus_int_t r) {\n"
  ^ body ^ "\n}\n"
let context n = with_redeemer (purpose_context "spending") (U.I (Z.of_int n))
let verify ?level ?(n=7) source =
  let arts = compile ?level source in
  check_both ~label:"language/accept" ~accept:true arts (context n);
  arts
let must_reject source =
  let ds = C.check_source ~filename:"negative.upc" source in
  assert_bool ("expected located compile error: " ^ diagnostics ds)
    (List.exists (fun d -> d.D.severity = D.Error && d.primary <> None) ds)

let division _ =
  let source = entry {|return r / 2 == -3 && r % 2 == -1
      && 7 / -2 == -3 && 7 % -2 == 1 && -7 / -2 == 3 && -7 % -2 == -1;|} in
  List.iter (fun level ->
    let arts = verify ~level ~n:(-7) source in
    check_both ~label:"division/reject-other-input" ~accept:false arts (context (-8)))
    [O.O0;O.O1;O.O2;O.O3]

let short_circuit _ =
  ignore (verify (entry {|return (r == 7 || 1 / 0 == 1) && !(false && 1 / 0 == 1);|}));
  let arts = compile (entry {|return false && 1 / 0 == 1;|}) in
  check_both ~label:"short-circuit/false" ~accept:false arts (context 7)

let local_state _ =
  ignore (verify (entry {|
    int total = 0;
    for (int i = 0; i < 8; i++) {
        if (i == 2) { continue; }
        if (i == 6) { break; }
        total += i;
    }
    int shadow = 4;
    { int shadow = 99; total += shadow - 99; }
    if (r == 7) { total += shadow; } else { total = 0; }
    return total == 17;
  |}))

let loop_return _ =
  let source = entry {|
    for (int i = 0; i < 10; i++) {
        if (i == r) { return i == 7; }
    }
    return false;
  |} in
  let arts = verify source in
  check_both ~label:"return-loop/missing" ~accept:false arts (context 20)

let compositional_records _ =
  ignore (verify {|
    typedef struct { int x; int y; } Point;
    static Point moved(Point p, const int delta) {
        p.x += delta;
        return p;
    }
    [[plutus::validator(spending)]]
    bool e(const ScriptContext *ctx, data_t d, int r) {
        const int limit = 2 + 1;
        Point p = {.x = 1, .y = 2};
        for (int i = 0; i < limit; i++) { p = moved(p, 2); }
        int x;
        if (r == 7) { x = p.x; } else { x = p.y; }
        return x == 7 && (Point){.x = 9, .y = 4}.y == 4;
    }
  |})

let bytes_bitwise _ =
  let source = {|
    typedef struct { bytes_t a; bytes_t b; } Pair;
    [[plutus::validator(spending)]]
    bool bitwise(const ScriptContext *ctx, data_t d, const Pair *r) {
        bytes_t and_expected = "\x00\xf0";
        bytes_t or_expected = "\xff\xff";
        bytes_t xor_expected = "\xff\x0f";
        bytes_t not_expected = "\xf0\x0f";
        bytes_t left_expected = "\x1f\xe0";
        bytes_t right_expected = "\x07\xf8";
        return (r->a & r->b) == and_expected && (r->a | r->b) == or_expected
            && (r->a ^ r->b) == xor_expected && ~r->a == not_expected
            && (r->a << 1) == left_expected && (r->a >> 1) == right_expected;
    }
  |} in
  let arts = compile source in
  let payload : U.data = U.Constr (Z.zero,[U.B (bytes_of_hex "0ff0"); U.B (bytes_of_hex "f0ff")]) in
  check_both ~label:"PV11/bytes" ~accept:true arts
    (with_redeemer (purpose_context "spending") payload);
  check_both ~label:"PV11/wrong-bytes" ~accept:false arts
    (with_redeemer (purpose_context "spending")
      (U.Constr (Z.zero,[U.B (bytes_of_hex "0ff1"); U.B (bytes_of_hex "f0ff")])))

let strings _ =
  ignore (verify (entry {|
    str_t greeting = plutus_append_string("hello", " world");
    bytes_t wire = plutus_encode_utf8(greeting);
    return greeting == "hello world" && plutus_decode_utf8(wire) == greeting;
  |}))

let unsigned_bits _ =
  ignore (verify (entry {|
    uint8_t a = 15;
    uint8_t b = 240;
    uint8_t one = 1;
    uint32_t wide = 65536;
    return (a | b) == 255 && (a & b) == 0 && (a ^ b) == 255
        && (uint8_t)(~a) == 240 && (one << 7) == 128 && (b >> 4) == 15
        && (wide << 1) == 131072;
  |}))

(* Wave 4B 2a: C99 integer promotions (6.3.1.1) and usual arithmetic
   conversions (6.3.1.8). uint8 operands promote to int (no 8-bit
   wrap in arithmetic/unary/comparison); uint32 vs int converts the
   int operand to uint32. Narrowing happens only on assignment or
   explicit cast (the [coerce] path), per C99. *)
let promotions _ =
  ignore (verify (entry {|
    uint8_t a = 200;
    uint8_t b = 100;
    int neg = -1;
    return (a + b) == 300 && (a * b) == 20000 && (a + neg) == 199
        && (uint8_t)(a + b) == 44;
  |}));
  ignore (verify (entry {|
    uint8_t a = 200;
    return (a << 1) == 400 && (a >> 1) == 100 && ~a == -201
        && -a == -200 && +a == 200;
  |}));
  ignore (verify (entry {|
    uint8_t a = 200;
    uint32_t wide_max = 4294967295;
    int neg = -1;
    return (wide_max == neg) && !(wide_max > neg) && (neg < a) && (a > neg);
  |}));
  ignore (verify (entry {|
    uint8_t a = 200;
    uint8_t b = 100;
    return (a | b) == 236 && (a & b) == 64 && (a ^ b) == 172;
  |}));
  (* conditional usual conversions: common type is int, so the
     untaken-branch conversion must not wrap -1 to 255 *)
  let arts = compile (entry {|
    uint8_t a = 200;
    return (r == 7 ? a : -1) == -1;
  |}) in
  check_both ~label:"promotions/cond-false-arm" ~accept:true arts (context 8);
  check_both ~label:"promotions/cond-true-arm" ~accept:false arts (context 7);
  (* assignment still narrows: uint8_t dest wraps mod 256 *)
  ignore (verify (entry {|
    uint8_t a = 200;
    uint8_t b = 100;
    uint8_t s = a + b;
    return s == 44;
  |}))

let helpers_and_preprocessor _ =
  ignore (verify {|
#define WANTED 7
#define DELTA \
  2
#ifndef NEVER_DEFINED
static plutus_int_t add(plutus_int_t x, plutus_int_t y) { return x + y; }
#endif
#ifdef NEVER_DEFINED
this branch is not C;
#endif
[[plutus::validator(spending)]]
bool e(const ScriptContext *ctx, data_t d, plutus_int_t r) {
    bytes_t literal = "WANTED"; /* WANTED must not expand inside strings. */
    // Spliced line comment hides the next physical line. \
    this is still a comment;
    return add(r, DELTA) == 9 && r == WANTED && literal != "7";
}
|})

let source_map _ =
  let source = entry "return r == 7;" in
  let arts = compile ~filename:"precise.upc" source in
  match arts.B.Backend_artifacts.source_map_v3 with
  | None -> assert_failure "missing source map"
  | Some json ->
      let source_map = Yojson.Safe.from_string json in
      let files = Yojson.Safe.Util.(source_map |> member "sources" |> to_list |> List.map to_string) in
      assert_bool "source-map retains filename" (List.mem "precise.upc" files)

let explicit_constr _ =
  let source = {|
    typedef struct [[plutus::constr(9)]] { plutus_int_t value; } Tagged;
    [[plutus::validator(spending)]]
    bool e(const ScriptContext *ctx, const Tagged *d, data_t r) { return d->value == 7; }
  |} in
  let arts = compile source in
  let ctx = purpose_context "spending" in
  check_both ~label:"record/custom-tag" ~accept:true arts
    (with_datum ctx (U.Constr (Z.of_int 9,[U.I (Z.of_int 7)])));
  check_both ~label:"record/wrong-tag" ~accept:false arts
    (with_datum ctx (U.Constr (Z.zero,[U.I (Z.of_int 7)])))

let negative_diagnostics _ =
  List.iter (fun (code,source) -> require_error ~code source) [
    "FFI-E4001", "extern \"c\" int puts(str_t s);\n" ^ entry "return true;";
    "UPLC-E3012", entry "int *p; return true;";
    "UPLC-E3012", entry "int value = 1; return &value == &value;";
    "UPLC-E3012", entry "return ctx + 1 == ctx;";
    "UPLC-E3012", entry "int values[4]; return true;";
    "UPLC-E3015", entry "while (true) { } return true;";
    "UPLC-E3018", entry "double value = 1; return true;";
    "UPLC-E3018", entry "float value = 1; return true;";
    "UPLC-E3019", entry "plutus_int_t a = r; return (a & r) == 7;";
  ];
  must_reject (entry "switch (r) { case 0: r = 1; case 1: return true; default: return false; }");
  must_reject (entry "const int x = 1; x = 2; return true;");
  must_reject ("static int f(const int x) { x = 2; return x; }\n" ^ entry "return f(1) == 2;");
  must_reject (entry "return missing_name == 1;");
  must_reject (entry "if (r == 7) { return true; }");
  must_reject {|
    enum Tag { Some = 0, None = 1 };
    typedef struct { enum Tag tag; union { struct { int value; } some; } as; } Choice;
    [[plutus::validator(spending)]]
    bool e(const ScriptContext *ctx, data_t d, const Choice *r) {
        return r->as.some.value == 7;
    }
  |}

let switch_break _ =
  let source = entry {|
    int x = 0;
    switch (r) {
        case 6: case 7: x = 3; break;
        default: x = 4; break;
    }
    return x == 3;
  |} in
  let arts = verify source in
  check_both ~label:"switch/default" ~accept:false arts (context 8)

let includes_and_locations _ =
  let src = {|#include <types.uph>
#include <types.uph>
[[plutus::validator(spending)]]
bool e(const ScriptContext *ctx, const Included *d, data_t r) {
    return d->value == INCLUDED_VALUE;
}
|} in
  (match C.lower_source ~filename:"include.upc" ~include_dirs:["fixtures"] src with
   | Error d -> assert_failure (D.to_string d)
   | Ok _ -> ());
  let ds = C.check_source ~filename:"include.upc" ~include_dirs:["fixtures"]
      ("#include <bad.uph>\n" ^ entry "return true;") in
  assert_bool ("included file must retain line 3: " ^ diagnostics ds)
    (List.exists (fun d -> match d.D.primary with
      | Some loc -> d.code = "UPLC-E3015" && Filename.basename loc.filename = "bad.uph"
                    && loc.line_start = 3
      | None -> false) ds)

(* R2 (0.9.2): a forward prototype followed by its definition merges
   into one signature instead of duplicate-refusing, while
   conflicting signatures and duplicate definitions still fail. *)
let prototype_merge _ =
  ignore (verify {|
    static int addmul(int a, int b);
    [[plutus::validator(spending)]]
    bool e(const ScriptContext *ctx, data_t d, int r) {
        return addmul(r, 3) == 23;
    }
    static int addmul(int a, int b) { return a * b + 2; }
  |})

let prototype_conflict_rejects _ =
  must_reject {|
    static int f(int a);
    [[plutus::validator(spending)]]
    bool e(const ScriptContext *ctx, data_t d, int r) {
        return f(r) == 7;
    }
    static int f(int a, int b) { return a + b; }
  |}

let duplicate_definition_rejects _ =
  must_reject {|
    static int f(int a) { return a; }
    [[plutus::validator(spending)]]
    bool e(const ScriptContext *ctx, data_t d, int r) {
        return f(r) == 7;
    }
    static int f(int a) { return a + 1; }
  |}

let native_ast _ =
  let source = {|
#pragma target uplcrane-v1
extern "libm" double sin(double x);
int main(void) { return 0; }
#pragma test "native" : true
#pragma blaster invariant "name": true
  |} in
  match Cabol_uplc_c.Uplc_c_parse.parse ~filename:"native.upc" source with
  | Error d -> assert_failure (D.to_string d)
  | Ok ast ->
      assert_equal "uplcrane-v1" ast.Cabol_uplc_c.Uplc_c_ast.target;
      assert_equal 2 (List.length ast.pragmas);
      assert_bool "FFI declaration retains its library"
        (List.exists (function Cabol_uplc_c.Uplc_c_ast.Function f -> f.library = Some "libm" | _ -> false) ast.declarations)

let () = run_test_tt_main ("uplC language" >::: [
  "C99 division all levels" >:: division;
  "short circuit" >:: short_circuit;
  "SSA break continue shadowing" >:: local_state;
  "loop return" >:: loop_return;
  "records helpers static bounds definite assignment" >:: compositional_records;
  "PV11 bytes bitwise" >:: bytes_bitwise;
  "unsigned bitwise" >:: unsigned_bits;
  "C99 integer promotions" >:: promotions;
  "Plutus strings and UTF8" >:: strings;
  "macros splice helpers" >:: helpers_and_preprocessor;
  "source map" >:: source_map;
  "custom constructor" >:: explicit_constr;
  "located diagnostics" >:: negative_diagnostics;
  "switch break labels" >:: switch_break;
  "include directories and source locations" >:: includes_and_locations;
  "prototype definition merge" >:: prototype_merge;
  "prototype conflict rejects" >:: prototype_conflict_rejects;
  "duplicate definition rejects" >:: duplicate_definition_rejects;
  "native FFI AST" >:: native_ast;
])
