(** 50-test C99 [clang -O2] differential suite for [uplcrane-v2]
    (v0.9.0 M1B part 2).

    Each case defines [int32_t entry_fn(void)] (plus helpers/globals).
    The same source is compiled natively with [clang -O2 -fwrapv]
    (wrapper [main] prints the full signed 32-bit result via
    [PRId32], never the truncated 8-bit exit code) and through
    [uplcc --target uplcrane-v2 --flat] (wrapper [main] returns
    [entry_fn()]), then executed live on
    [uplcrane eval --engine fast].  The two 32-bit results must
    match exactly.  A final case asserts [uplcrane inspect] reports
    [FuncKind::Loop] ([Loop(] in output) on a compiled hot loop.

    Binary resolution: [$UPLCRANE_BIN] else the sibling release
    binary; clang via [$CLANG] else [/usr/bin/clang].  Missing live
    tools skip (set-but-missing env vars fail loudly). *)

open OUnit2

let () = Unix.putenv "TMPDIR" (Sys.getcwd ())

let default_uplcrane =
  "/Users/angerman/Projects/zw3rk/uplcrane/target/release/uplcrane"

let uplcrane_bin () =
  match Sys.getenv_opt "UPLCRANE_BIN" with
  | Some p ->
      if Sys.file_exists p then Some p
      else assert_failure (Printf.sprintf "UPLCRANE_BIN=%s is set but missing" p)
  | None ->
      if Sys.file_exists default_uplcrane then Some default_uplcrane else None

let clang_bin () =
  match Sys.getenv_opt "CLANG" with
  | Some p ->
      if Sys.file_exists p then Some p
      else assert_failure (Printf.sprintf "CLANG=%s is set but missing" p)
  | None -> if Sys.file_exists "/usr/bin/clang" then Some "/usr/bin/clang" else None

let uplcc_exe =
  let path =
    Filename.concat (Filename.dirname Sys.executable_name)
      "../../src/uplc_c/uplcc_main.exe"
  in
  if Filename.is_relative path then Filename.concat (Sys.getcwd ()) path else path

let contains haystack needle =
  let n = String.length needle in
  let rec find i =
    i + n <= String.length haystack
    && (String.sub haystack i n = needle || find (i + 1))
  in
  find 0

let find_sub haystack needle =
  let n = String.length needle in
  let rec find i =
    if i + n > String.length haystack then None
    else if String.sub haystack i n = needle then Some i
    else find (i + 1)
  in
  find 0

(* Run argv capturing combined stdout+stderr, killing after [secs]. *)
let run_capture secs argv =
  let rd, wr = Unix.pipe () in
  let pid = Unix.fork () in
  if pid = 0 then begin
    Unix.dup2 wr Unix.stdout;
    Unix.dup2 wr Unix.stderr;
    Unix.close rd;
    Unix.close wr;
    (try Unix.execve (Array.get argv 0) argv (Unix.environment ())
     with Unix.Unix_error _ -> ());
    exit 127
  end;
  Unix.close wr;
  let buf = Buffer.create 4096 in
  let chunk = Bytes.create 4096 in
  let deadline = Unix.gettimeofday () +. secs in
  let rec loop () =
    if Unix.gettimeofday () > deadline then begin
      (try Unix.kill pid Sys.sigkill with _ -> ());
      ignore (Unix.waitpid [] pid);
      assert_failure
        (Printf.sprintf "%s timed out after %.0fs" (Array.get argv 0) secs)
    end;
    match Unix.select [ rd ] [] [] 1.0 with
    | [], _, _ -> loop ()
    | _ :: _, _, _ ->
        (match Unix.read rd chunk 0 (Bytes.length chunk) with
         | 0 -> ()
         | n ->
             Buffer.add_subbytes buf chunk 0 n;
             loop ())
  in
  loop ();
  Unix.close rd;
  let _, status = Unix.waitpid [] pid in
  (status, Buffer.contents buf)

let write_temp content suffix =
  let path = Filename.temp_file "uplc_c_v2_diff_" suffix in
  Out_channel.with_open_bin path (fun oc -> output_string oc content);
  path

let exit_code_ok = function Unix.WEXITED 0 -> true | _ -> false

let trim s =
  let len = String.length s in
  let i = ref 0 in
  while !i < len && (s.[!i] = ' ' || s.[!i] = '\n' || s.[!i] = '\r' || s.[!i] = '\t')
  do
    incr i
  done;
  let j = ref len in
  while !j > !i
    && (s.[!j - 1] = ' ' || s.[!j - 1] = '\n' || s.[!j - 1] = '\r' || s.[!j - 1] = '\t')
  do
    decr j
  done;
  String.sub s !i (!j - !i)

let parse_integer_output name out =
  match find_sub out "Integer(" with
  | None -> assert_failure (name ^ ": no Integer( in uplcrane output: " ^ out)
  | Some i ->
      let start = i + String.length "Integer(" in
      let rec go j =
        if j >= String.length out || out.[j] = ')' then j else go (j + 1)
      in
      let stop = go start in
      String.sub out start (stop - start)

let common_header =
  "#include <stdint.h>\n#include <stddef.h>\n#include <string.h>\n"

let clang_wrap =
  "\n#include <stdio.h>\n#include <inttypes.h>\n"
  ^ "int main(void){ printf(\"%" ^ "\" PRId32 \"\\n\", entry_fn()); return 0; }\n"

let uplcc_wrap = "\nint main(void){ return entry_fn(); }\n"

(* [__builtin_fixed_mul16] is the CABOL/uplcrane builtin name; clang
   has no such builtin, so the native TU gets a reference shim with
   the same 16.16 fixed-point semantics [(a * b) >> 16].  Test inputs
   are exact multiples so the comparison is rounding-independent;
   the explicit [(int64)a * (int64)b >> 16] form is also exercised. *)
let clang_fixed_shim =
  "static int32_t fixed_mul16_clang_ref(int32_t a, int32_t b)"
  ^ "{ return (int32_t)(((int64_t)a * (int64_t)b) >> 16); }\n"
  ^ "#define __builtin_fixed_mul16(a, b) fixed_mul16_clang_ref((a), (b))\n"

let clang_value name source =
  match clang_bin () with
  | None -> skip_if true "clang not found"; assert_failure "unreachable"
  | Some clang ->
      let src =
        write_temp (common_header ^ clang_fixed_shim ^ source ^ clang_wrap) ".c"
      in
      let exe = src ^ ".exe" in
      let status, out =
        run_capture 60.0
          [| clang; "-O2"; "-fwrapv"; "-std=c99"; "-w"; src; "-o"; exe |]
      in
      if not (exit_code_ok status) then
        assert_failure (name ^ ": clang failed: " ^ out);
      let status, out = run_capture 30.0 [| exe |] in
      if not (exit_code_ok status) then
        assert_failure (name ^ ": clang run failed: " ^ out);
      trim out

let uplc_value name source =
  match uplcrane_bin () with
  | None -> skip_if true "uplcrane not found"; assert_failure "unreachable"
  | Some uplcrane ->
      let src = write_temp (common_header ^ source ^ uplcc_wrap) ".upc" in
      let flat = src ^ ".flat" in
      let status, out =
        run_capture 120.0
          [| uplcc_exe; "compile"; "--target"; "uplcrane-v2"; "--flat"; src;
             "-o"; flat |]
      in
      if not (exit_code_ok status) then
        assert_failure (name ^ ": uplcc failed: " ^ out);
      let status, out =
        run_capture 60.0 [| uplcrane; "eval"; flat; "--engine"; "fast" |]
      in
      if not (exit_code_ok status) then
        assert_failure (name ^ ": uplcrane eval failed: " ^ out);
      parse_integer_output name out

let check_case (name, source) =
  let expected = clang_value name source in
  let actual = uplc_value name source in
  assert_equal ~msg:(name ^ ": clang vs uplcrane-v2 result") expected actual
  ~printer:(fun s -> s)

(* ---- 1. wraparound arithmetic, shifts, bitwise, fixed, div/mod ---- *)

let arith_cases = [
  ("wrap_add_sub", {|
int32_t entry_fn(void){
  int32_t hi = (int32_t)0x7fffffffu;
  int32_t lo = (int32_t)0x80000000u;
  int32_t a = (int32_t)((uint32_t)hi + 1u);
  int32_t b = (int32_t)((uint32_t)lo - 1u);
  return (a == (int32_t)0x80000000u ? 1000 : 0) + (b == hi ? 1 : 0) + a - b;
}|});
  ("mul_wrap", {|
int32_t entry_fn(void){
  uint32_t a = 1000003u, b = 999983u;
  uint32_t p = a * b;
  int32_t s = (int32_t)(p + 7u);
  return s + (int32_t)(p >> 16);
}|});
  ("sar_shru", {|
int32_t entry_fn(void){
  int32_t a = -256;
  int32_t sar = a >> 4;
  uint32_t u = (uint32_t)a;
  int32_t shr = (int32_t)(u >> 28);
  return sar * 100 + shr;
}|});
  ("shl_bitwise", {|
int32_t entry_fn(void){
  int32_t x = (int32_t)((1u << 20) | 0x123u);
  int32_t y = (0xF0F0 & 0x0FF0) | (0x1234 ^ 0x00FF);
  int32_t z = (~0x0F0F) & 0xFF;
  return x + y * 100000 + z;
}|});
  ("divmod_neg", {|
int32_t entry_fn(void){
  int32_t a = -7, b = 2, c = 7, d = -2;
  return (a / b) * 1000 + (a % b) * 100 + (c / d) * 10 + (c % d);
}|});
  ("divmod_unsigned", {|
int32_t entry_fn(void){
  uint32_t a = 0xFFFFFFF0u;
  uint32_t q = a / 3u;
  uint32_t r = a % 3u;
  return (int32_t)q + (int32_t)r;
}|});
  ("fixed_pos", {|
int32_t entry_fn(void){
  int32_t a = 196608;
  int32_t b = 98304;
  int32_t f = (int32_t)(((int64_t)a * (int64_t)b) >> 16);
  return f + __builtin_fixed_mul16(a, b);
}|});
  ("fixed_neg_builtin", {|
int32_t entry_fn(void){
  int32_t a = -98304;
  int32_t b = 65536;
  int32_t f = (int32_t)(((int64_t)a * (int64_t)b) >> 16);
  int32_t g = __builtin_fixed_mul16(-32768, 32768);
  return f + g;
}|});
  ("ternary_shortcircuit", {|
int32_t entry_fn(void){
  int32_t z = 0;
  int32_t r1 = (z != 0 && (100 / z) > 1) ? 111 : 222;
  int32_t r2 = (z == 0 || (100 / z) > 1) ? 33 : 44;
  int32_t r3 = z > 0 ? 5 : (z < 0 ? 6 : 7);
  return r1 + r2 + r3;
}|});
]

(* ---- 2. pointers ---- *)

let pointer_cases = [
  ("ptr_write", {|
int32_t entry_fn(void){
  int32_t x = 41;
  int32_t *p = &x;
  *p += 1;
  return x * 10 + *p;
}|});
  ("ptr_arith_diff", {|
int32_t entry_fn(void){
  int32_t a[10];
  int32_t i;
  for (i = 0; i < 10; i++) a[i] = i * 3;
  int32_t *p = &a[2];
  int32_t *q = &a[7];
  return (q - p) * 1000 + *(p + 3) * 10 + *p;
}|});
  ("ptr_multilevel", {|
int32_t entry_fn(void){
  int32_t x = 41;
  int32_t *p = &x;
  int32_t **pp = &p;
  **pp += 1;
  *p += 10;
  return x;
}|});
  ("ptr_struct_array", {|
struct Box { int32_t v; int32_t w; };
int32_t entry_fn(void){
  struct Box b;
  b.v = 12; b.w = 30;
  struct Box *sp = &b;
  sp->v += 3;
  int32_t x = 1, y = 2, z = 3;
  int32_t *arr[3];
  arr[0] = &x; arr[1] = &y; arr[2] = &z;
  *arr[1] += 20;
  return sp->v * 10000 + sp->w * 100 + *arr[0] * 10 + *arr[1] + *arr[2];
}|});
  ("ptr_null", {|
int32_t entry_fn(void){
  int32_t x = 5;
  int32_t *p = &x;
  int32_t *n = 0;
  return (n == 0 ? 100 : 0) + (p != 0 ? 10 : 0) + (p == 0 ? 1 : 0);
}|});
]

(* ---- 3. arrays, strings, memory intrinsics, narrow types ---- *)

let array_cases = [
  ("arr1d_mutation", {|
int32_t entry_fn(void){
  int32_t a[6];
  int32_t i;
  for (i = 0; i < 6; i++) a[i] = i + 1;
  a[2] *= 10;
  a[5] += 100;
  int32_t s = 0;
  for (i = 0; i < 6; i++) s += a[i] * (i + 1);
  return s;
}|});
  ("arr2d_rowmajor", {|
int32_t entry_fn(void){
  int32_t m[3][3];
  int32_t i, j;
  for (i = 0; i < 3; i++)
    for (j = 0; j < 3; j++) m[i][j] = i * 3 + j + 1;
  m[1][1] = 50;
  return m[0][2] * 10000 + m[1][1] * 100 + m[2][0] * 10 + m[2][2];
}|});
  ("string_literal", {|
int32_t entry_fn(void){
  const char *s = "uplcrane-v2";
  int32_t h = 0;
  int32_t i = 0;
  while (s[i] != 0) { h += (unsigned char)s[i] * (i + 1); i++; }
  return h * 100 + i;
}|});
  ("memcpy_array_struct", {|
struct Rec { int32_t a; int16_t b; char c; };
int32_t entry_fn(void){
  struct Rec r;
  r.a = 123456; r.b = -7; r.c = 3;
  unsigned char buf[16];
  memcpy(buf, &r, sizeof(struct Rec));
  struct Rec q;
  memcpy(&q, buf, sizeof(struct Rec));
  int32_t src[4];
  int32_t dst[4];
  int32_t i;
  for (i = 0; i < 4; i++) src[i] = i * 11 + 1;
  memcpy(dst, src, sizeof(src));
  return q.a + q.b + q.c + dst[0] + dst[3] * 10;
}|});
  ("memmove_overlap_both", {|
int32_t entry_fn(void){
  char buf[8];
  int32_t i;
  int32_t s = 0;
  for (i = 0; i < 8; i++) buf[i] = (char)i;
  memmove(buf + 2, buf, 4);
  for (i = 0; i < 8; i++) s += buf[i];
  for (i = 0; i < 8; i++) buf[i] = (char)(i + 1);
  memmove(buf, buf + 2, 4);
  for (i = 0; i < 8; i++) s = s * 10 + buf[i];
  return s;
}|});
  ("memset_memcmp", {|
int32_t entry_fn(void){
  char a[4];
  char b[4];
  memset(a, 'x', 4);
  memset(b, 'x', 4);
  int32_t eq = memcmp(a, b, 4) == 0 ? 100 : 0;
  b[2] = 'y';
  int32_t lt = memcmp(a, b, 4) < 0 ? 10 : 0;
  a[3] = 'z';
  int32_t gt = memcmp(a, b, 4) > 0 ? 1 : 0;
  return eq + lt + gt + (unsigned char)a[0];
}|});
  ("narrow_unaligned", {|
int32_t entry_fn(void){
  int8_t sa[3];
  uint8_t ua[2];
  sa[0] = (int8_t)-5; sa[1] = (int8_t)100; sa[2] = (int8_t)-128;
  ua[0] = (uint8_t)200; ua[1] = (uint8_t)255;
  unsigned char buf[8];
  int32_t i;
  for (i = 0; i < 8; i++) buf[i] = 0;
  buf[1] = 0xFF; buf[2] = 0xFF; buf[3] = 0x34; buf[4] = 0x12;
  int16_t v16;
  uint16_t u16;
  memcpy(&v16, buf + 1, 2);
  memcpy(&u16, buf + 3, 2);
  return sa[0] * 1000000 + sa[1] * 10000 + sa[2] * 100 + ua[0] * 10 + ua[1]
       + v16 + (int32_t)u16;
}|});
]

(* ---- 4. structs, unions, packed ---- *)

let struct_cases = [
  ("struct_plain_sizeof", {|
struct Plain { char c; int32_t v; int16_t t; };
int32_t entry_fn(void){
  struct Plain s;
  s.c = 1; s.v = 1000; s.t = 2;
  return (int32_t)sizeof(struct Plain) * 1000000 + s.v + s.t + s.c;
}|});
  ("struct_nested_byval", {|
struct Inner { int32_t x; int32_t y; };
struct Outer { struct Inner in; int32_t z; };
static struct Outer mk_outer(int32_t a, int32_t b, int32_t c){
  struct Outer o;
  o.in.x = a; o.in.y = b; o.z = c;
  return o;
}
static int32_t sum_outer(struct Outer o){ return o.in.x + o.in.y + o.z; }
int32_t entry_fn(void){
  struct Outer o = mk_outer(1, 2, 3);
  struct Outer p;
  p = mk_outer(10, 20, 30);
  return sum_outer(o) * 1000 + sum_outer(p) + o.in.x * 10 + o.z;
}|});
  ("union_type_pun", {|
union Pun { uint32_t w; uint8_t b[4]; int16_t h[2]; };
int32_t entry_fn(void){
  union Pun u;
  u.w = 0x04030201u;
  int32_t s = u.b[0] * 1000 + u.b[1] * 100 + u.b[2] * 10 + u.b[3];
  u.h[0] = (int16_t)-2;
  return s * 10 + u.b[0] + u.b[1] * 100;
}|});
  ("pragma_pack1", {|
#pragma pack(push, 1)
struct Packet { char kind; int32_t value; int16_t tag; };
#pragma pack(pop)
int32_t entry_fn(void){
  struct Packet p;
  p.kind = 2; p.value = 1000; p.tag = 58;
  unsigned char raw[16];
  int32_t i;
  for (i = 0; i < 16; i++) raw[i] = 0;
  memcpy(raw, &p, sizeof(struct Packet));
  struct Packet q;
  memcpy(&q, raw, sizeof(struct Packet));
  return (int32_t)sizeof(struct Packet) * 1000000 + q.value + q.tag + q.kind;
}|});
  ("packed_attr_array", {|
struct __attribute__((packed)) PRec { char c; int32_t v; int16_t t; };
int32_t entry_fn(void){
  struct PRec arr[3];
  int32_t i;
  for (i = 0; i < 3; i++) {
    arr[i].c = (char)(i + 1);
    arr[i].v = 100 * (i + 1);
    arr[i].t = (int16_t)(i + 10);
  }
  int32_t s = 0;
  for (i = 0; i < 3; i++) s += arr[i].v + arr[i].t + arr[i].c;
  return s * 100 + (int32_t)sizeof(struct PRec);
}|});
  ("struct_embed_array_ptr", {|
struct Holder { int32_t data[3]; int32_t *ptr; };
int32_t entry_fn(void){
  int32_t ext = 77;
  struct Holder h;
  h.data[0] = 1; h.data[1] = 2; h.data[2] = 3;
  h.ptr = &ext;
  *h.ptr += 3;
  return h.data[0] * 100000 + h.data[1] * 1000 + h.data[2] * 100 + *h.ptr;
}|});
]

(* ---- 5. globals, .bss, function-pointer tables, .rodata ---- *)

let global_cases = [
  ("global_data_mutate", {|
static int32_t g_counter = 10;
static int32_t g_table[3] = { 100, 200, 300 };
static void bump(int32_t d){ g_counter += d; g_table[1] += d; }
int32_t entry_fn(void){
  bump(1); bump(2); bump(3);
  return g_counter * 10000 + g_table[0] + g_table[1] * 10 + g_table[2];
}|});
  ("global_bss_array", {|
static int32_t bssarr[16];
static int32_t bss_counter;
int32_t entry_fn(void){
  int32_t i;
  for (i = 0; i < 16; i++) bssarr[i] = i * 3;
  bss_counter += bssarr[15];
  bss_counter += bssarr[0];
  return bss_counter * 1000 + bssarr[7] + bssarr[15];
}|});
  ("global_state_table", {|
typedef struct { int (*fn)(void); int32_t v; } state_t;
static int f_a(void){ return 5; }
static int f_b(void){ return 7; }
static state_t states[3] = { { f_a, 10 }, { f_b, 20 }, { f_a, 30 } };
int32_t entry_fn(void){
  return states[0].fn() * 100000 + states[1].fn() * 1000
       + states[2].v * 10 + states[2].fn();
}|});
  ("rodata_tables", {|
static const int32_t tbl[4] = { 3, 5, 7, 11 };
static const char *names[3] = { "aa", "bbb", "c" };
int32_t entry_fn(void){
  int32_t s = tbl[0] + tbl[1] * 10 + tbl[2] * 100 + tbl[3] * 1000;
  int32_t i = 0;
  while (names[1][i] != 0) i++;
  return s * 10 + i + (unsigned char)names[2][0] + (unsigned char)names[0][1];
}|});
]

(* ---- 6. function pointers ---- *)

let fnptr_cases = [
  ("fnptr_variable", {|
static int32_t add2(int32_t a, int32_t b){ return a + b; }
static int32_t mul2(int32_t a, int32_t b){ return a * b; }
int32_t entry_fn(void){
  int32_t (*fn)(int32_t, int32_t) = add2;
  int32_t r = fn(10, 20);
  fn = mul2;
  return r * 100 + fn(6, 7);
}|});
  ("fnptr_parameter", {|
static int32_t apply_inc(int32_t (*f)(int32_t), int32_t x){ return f(x) + 1; }
static int32_t sq(int32_t x){ return x * x; }
static int32_t neg(int32_t x){ return -x; }
int32_t entry_fn(void){
  return apply_inc(sq, 9) * 100 + apply_inc(neg, 5);
}|});
  ("actionf_union", {|
typedef union {
  int (*p0)(void);
  int (*p1)(int32_t);
  int (*p2)(int32_t, int32_t);
} actionf_t;
static int32_t three(void){ return 3; }
static int32_t plus1(int32_t x){ return x + 1; }
static int32_t add2(int32_t a, int32_t b){ return a + b; }
int32_t entry_fn(void){
  actionf_t a;
  a.p2 = add2;
  int32_t r = a.p2(10, 20);
  a.p1 = plus1;
  r += a.p1(5) * 100;
  a.p0 = three;
  r += a.p0() * 10000;
  return r;
}|});
  ("fnptr_array_dynamic", {|
static int32_t op0(int32_t x){ return x + 1; }
static int32_t op1(int32_t x){ return x * 2; }
static int32_t op2(int32_t x){ return x * x; }
static int32_t op3(int32_t x){ return x - 5; }
static int32_t (*ops[4])(int32_t) = { op0, op1, op2, op3 };
int32_t entry_fn(void){
  int32_t s = 0;
  int32_t i;
  for (i = 0; i < 4; i++) s += ops[(i * 2 + 1) % 4](10 + i);
  return s;
}|});
]

(* ---- 7. control flow ---- *)

let control_cases = [
  ("loop_while_break", {|
int32_t entry_fn(void){
  int32_t i = 0;
  int32_t s = 0;
  while (i < 100) {
    i++;
    if (i == 7) break;
    s += i;
  }
  return s * 100 + i;
}|});
  ("loop_for_continue", {|
int32_t entry_fn(void){
  int32_t s = 0;
  int32_t i;
  for (i = 0; i < 20; i++) {
    if (i % 2 == 0) continue;
    s += i;
  }
  return s;
}|});
  ("loop_do_while_once", {|
int32_t entry_fn(void){
  int32_t i = 10;
  int32_t s = 0;
  do { s += i; i++; } while (i < 5);
  int32_t j = 0;
  do { j++; } while (j < 4);
  return s * 100 + j;
}|});
  ("loop_nested_matmul", {|
int32_t entry_fn(void){
  int32_t a[9] = { 1, 2, 3, 4, 5, 6, 7, 8, 9 };
  int32_t b[9] = { 9, 8, 7, 6, 5, 4, 3, 2, 1 };
  int32_t c[9];
  int32_t i, j, k;
  for (i = 0; i < 9; i++) c[i] = 0;
  for (i = 0; i < 3; i++)
    for (j = 0; j < 3; j++)
      for (k = 0; k < 3; k++) c[i * 3 + j] += a[i * 3 + k] * b[k * 3 + j];
  int32_t s = 0;
  for (i = 0; i < 9; i++) s += c[i] * (i + 1);
  return s;
}|});
  ("loop_many_locals", {|
int32_t entry_fn(void){
  int32_t a0 = 1, a1 = 2, a2 = 3, a3 = 4, a4 = 5, a5 = 6;
  int32_t a6 = 7, a7 = 8, a8 = 9, a9 = 10, a10 = 11, a11 = 12;
  int32_t a12 = 13, a13 = 14, a14 = 15, a15 = 16, a16 = 17, a17 = 18;
  int32_t i;
  for (i = 0; i < 3; i++) {
    a0 += i; a3 += i; a6 += i; a9 += i; a12 += i; a15 += i; a17 += i;
  }
  return a0 + a1 + a2 + a3 + a4 + a5 + a6 + a7 + a8 + a9 + a10 + a11
       + a12 + a13 + a14 + a15 + a16 + a17;
}|});
]

(* ---- 8. switch fallthrough/default, goto ---- *)

let switch_goto_cases = [
  ("switch_fallthrough", {|
int32_t entry_fn(void){
  int32_t x = 1;
  int32_t s = 0;
  switch (x) {
    case 0: s += 100; break;
    case 1: s += 10;
    case 2: s += 2;
    case 3: s += 1; break;
    default: s += 999;
  }
  return s;
}|});
  ("switch_default_nested", {|
int32_t entry_fn(void){
  int32_t s = 0;
  int32_t i;
  for (i = 0; i < 6; i++) {
    switch (i % 3) {
      case 0: s += 1; break;
      case 1: s += 10; continue;
      default: s += 100;
    }
    s += 1000;
  }
  return s;
}|});
  ("goto_forward", {|
int32_t entry_fn(void){
  int32_t s = 5;
  goto skip;
  s += 100;
  skip: s += 2;
  return s;
}|});
  ("goto_backward_loop", {|
int32_t entry_fn(void){
  int32_t i = 0;
  int32_t s = 0;
  top: s += i; i++;
  if (i < 6) goto top;
  return s * 100 + i;
}|});
  ("switch_goto_combined", {|
int32_t entry_fn(void){
  int32_t buf[8];
  int32_t i;
  for (i = 0; i < 8; i++) buf[i] = i + 1;
  int32_t n = 7;
  int32_t s = 0;
  int32_t idx = 0;
  switch (n % 3) {
    case 2: s += 1; break;
    case 1: s += 10; break;
    default: s += 100;
  }
  goto mid;
  top: s += buf[idx++] * 100;
  mid: s += buf[idx++];
  if (idx < n) goto top;
  return s;
}|});
]

(* ---- 9. recursion ---- *)

let recursion_cases = [
  ("rec_factorial", {|
static int32_t fact(int32_t n){
  if (n <= 1) return 1;
  return n * fact(n - 1);
}
int32_t entry_fn(void){ return fact(10); }
|});
  ("rec_fibonacci", {|
static int32_t fib(int32_t n){
  if (n < 2) return n;
  return fib(n - 1) + fib(n - 2);
}
int32_t entry_fn(void){ return fib(20); }
|});
  ("rec_ackermann", {|
static int32_t ack(int32_t m, int32_t n){
  if (m == 0) return n + 1;
  if (n == 0) return ack(m - 1, 1);
  return ack(m - 1, ack(m, n - 1));
}
int32_t entry_fn(void){ return ack(3, 4); }
|});
  ("rec_mutual", {|
static int32_t is_even(int32_t n);
static int32_t is_odd(int32_t n){
  if (n == 0) return 0;
  return is_even(n - 1);
}
static int32_t is_even(int32_t n){
  if (n == 0) return 1;
  return is_odd(n - 1);
}
int32_t entry_fn(void){ return is_even(1000) * 10 + is_odd(999); }
|});
  ("rec_quicksort", {|
static void qs(int32_t *a, int32_t lo, int32_t hi){
  while (lo < hi) {
    int32_t piv = a[(lo + hi) / 2];
    int32_t i = lo, j = hi;
    while (i <= j) {
      while (a[i] < piv) i++;
      while (a[j] > piv) j--;
      if (i <= j) {
        int32_t t = a[i]; a[i] = a[j]; a[j] = t; i++; j--;
      }
    }
    if (j - lo < hi - i) {
      if (lo < j) qs(a, lo, j);
      lo = i;
    } else {
      if (i < hi) qs(a, i, hi);
      hi = j;
    }
  }
}
int32_t entry_fn(void){
  int32_t a[8];
  a[0] = 7; a[1] = 3; a[2] = 9; a[3] = 1;
  a[4] = 8; a[5] = 2; a[6] = 5; a[7] = 4;
  qs(a, 0, 7);
  int32_t s = 0;
  int32_t i;
  for (i = 0; i < 8; i++) s += a[i] * (i + 1);
  return s;
}
|});
]

(* Extra regression cases (v0.9.0 M2) kept outside the frozen 50-case
   count above: i64 truncating div/mod, sizeof-with-declarator, nested
   subscript, leading-dot float constants and double arithmetic. *)
let extra_cases = [
  (* Wave 4B 2b: designated initializer followed by an implicit one.
     C99: the implicit initializer continues at the field after the
     designated one (.b=20, then 30 lands in .c, .a stays 0). *)
  ("struct_designated_then_implicit", {|
struct DT { int32_t a; int32_t b; int32_t c; };
int32_t entry_fn(void){
  struct DT t = {.b = 20, 30};
  return t.a * 10000 + t.b * 100 + t.c;
}|});
  ("struct_designated_only_tail", {|
struct DT2 { int32_t a; int32_t b; int32_t c; };
int32_t entry_fn(void){
  struct DT2 t = {.c = 3};
  return t.a * 10000 + t.b * 100 + t.c;
}|});
  ("struct_global_designated", {|
struct DG { int32_t a; int32_t b; int32_t c; };
static struct DG g = {.b = 7, 8};
int32_t entry_fn(void){
  return g.a * 10000 + g.b * 100 + g.c;
}|});
  ("narrow_promote_wrap", {|
int32_t entry_fn(void){
  uint8_t a = 200;
  uint8_t b = 100;
  uint16_t c = 60000;
  int32_t r = (int32_t)a + (int32_t)b;
  uint8_t m = (uint8_t)(a * b);
  int32_t n = (int32_t)c + (int32_t)b;
  return r + m + n - (a < b ? 1000 : 0);
}|});
  ("u32_i32_reinterpret", {|
int32_t entry_fn(void){
  uint32_t u = 0x80000000u;
  int32_t s = (int32_t)u;
  uint32_t back = (uint32_t)s;
  int32_t neg = -5;
  uint32_t uneg = (uint32_t)neg;
  return (s < 0 ? 1000 : 0) + (back == u ? 100 : 0)
       + (uneg > 4000000000u ? 10 : 0) + (int32_t)(uneg / 1000000u);
}|});
  ("u32_max_to_i32_wrap", {|
int32_t entry_fn(void){
  int32_t s = (int32_t)(uint32_t)0xffffffffu;
  uint32_t u = 0xffffffffu;
  int32_t s2 = (int32_t)u;
  return (s == -1 ? 1000 : 0) + (s < 0 ? 100 : 0)
       + (s2 == -1 ? 10 : 0) + (int32_t)(u + 1u);
}|});
  ("big_switch_dispatch", {|
int32_t entry_fn(void){
  int32_t x = 137;
  int32_t r = 0;
  switch (x) {
    case 0: r = 1; break;
    case 17: r = 2; break;
    case 42: r = 3; break;
    case 99: r = 4; break;
    case 128: r = 5; break;
    case 137: r = 6; break;
    case 200: r = 7; break;
    case 255: r = 8; break;
    case 3: r = 10; break;
    case 7: r = 20; break;
    case 23: r = 30; break;
    case 55: r = 40; break;
    case 71: r = 50; break;
    case 88: r = 60; break;
    case 111: r = 70; break;
    case 150: r = 80; break;
    case 180: r = 90; break;
    case 222: r = 100; break;
    case 240: r = 110; break;
    case 250: r = 120; break;
    default: r = 9; break;
  }
  switch (x + 100) {
    case 237: r += 1000; break;
    default: r += 1; break;
  }
  return r;
}|});
  ("switch_fallthrough", {|
int32_t entry_fn(void){
  int32_t r = 0;
  int32_t x = 3;
  switch (x) {
    case 1: r += 1;
    case 2: r += 2;
    case 3: r += 4; break;
    case 4: r += 8;
    default: r += 16; break;
  }
  switch (x + 10) {
    case 13: r += 100;
    case 14: r += 1000;
  }
  return r;
}|});
  ("block_extern_global", {|
int zz_cross;
int32_t entry_fn(void){
  extern int zz_cross;
  return zz_cross;
}|});
  ("block_extern_write", {|
int zz_val = 41;
static int32_t zz_get(void){ extern int zz_val; return zz_val; }
int32_t entry_fn(void){
  extern int zz_val;
  zz_val = zz_val + 1;
  return zz_get() + zz_val;
}|});
  ("block_extern_array", {|
int zz_tabs[3] = {10, 20, 30};
int32_t entry_fn(void){
  extern int zz_tabs[];
  return zz_tabs[1] + zz_tabs[2];
}|});
  ("uncanonical_hex_cmp", {|
int32_t entry_fn(void){
  int32_t s = (int32_t)0x80000000u;
  int32_t t = (int32_t)0xffffffffu;
  return (s < 0 ? 1000 : 0) + (t == -1 ? 100 : 0) + (t < 0 ? 10 : 0)
       + (int32_t)(s + 1) + (int32_t)((uint32_t)t + 2u);
}|});
  ("enum_shadow_local_if", {|
enum { zz_top = 5, zz_bottom = 3, top = 5, bottom = 3 };
int32_t entry_fn(void){
  int32_t top = 10;
  int32_t bottom = 20;
  int32_t r = 0;
  if (top <= bottom) r = 111; else r = 222;
  return r + (top < bottom ? 1000 : 0) + top + bottom;
}|});
  ("enum_shadow_local_ok", {|
enum { ok = 1, zz_ok = 2 };
int32_t entry_fn(void){
  int32_t ok = 0;
  if (!ok) return 7;
  return 9;
}|});
  ("enum_unshadowed_folds", {|
enum { zz_k = 40, zz_m = 2 };
int32_t entry_fn(void){
  int32_t r = 0;
  if (zz_k > 10) r = 111; else r = 222;
  return r + zz_k * zz_m + (zz_m ? 1000 : 0);
}|});
  ("i64_divmod_trunc", {|
int32_t entry_fn(void){
  int64_t a = -7, b = 2, c = 7, d = -2;
  int32_t r = (int32_t)((a / b) * 1000 + (a % b) * 100 + (c / d) * 10 + (c % d));
  int64_t e = ((int64_t)4000) / 35;
  return r * 1000 + (int32_t)e;
}|});
  ("sizeof_declarator", {|
int32_t entry_fn(void){
  int32_t x = 4000;
  int32_t aligned = (x + (int32_t)sizeof(void *) - 1) & ~(int32_t)(sizeof(void *) - 1);
  return (int32_t)sizeof(int[3]) * 100000 + (int32_t)sizeof(char[7]) * 1000 + aligned;
}|});
  ("nested_subscript", {|
int32_t entry_fn(void){
  int32_t a[4];
  int32_t b[4];
  int32_t i;
  for (i = 0; i < 4; i++) { a[i] = i + 1; b[i] = 3 - i; }
  return a[b[2]] * 1000 + a[b[a[1]]] * 10 + a[b[0]];
}|});
  ("float_fixeddiv", {|
static int32_t ga = (int32_t)(-.867 * ((1<<16)));
int32_t entry_fn(void){
  double c = ((double)7) / ((double)2) * (1<<16);
  if (c >= 2147483648.0 || c < -2147483648.0) return -999;
  return (int32_t)c + ga;
}|});
  ("float_fixeddiv_neg", {|
static int32_t fixeddiv2(int32_t a, int32_t b){
  double c = ((double)a) / ((double)b) * (1<<16);
  if (c >= 2147483648.0 || c < -2147483648.0) return -999;
  return (int32_t)c;
}
int32_t entry_fn(void){
  return fixeddiv2(-100000, -7) / 1000 + fixeddiv2(100000, 3) / 1000
         + fixeddiv2(-3, 100000) * 10 + (int32_t)(double)123456;
}|});
  ("type_words_any_order", {|
typedef long unsigned int my_size_t;
int32_t entry_fn(void){
  my_size_t v = 70000;
  unsigned long w = 4000000000u;
  return (int32_t)(v / 7) + (int32_t)(w / 1000000u);
}|});
  (* R2 (0.9.2): local positional struct init must advance the
     implicit sequence (was returning idx: {11,22} wrote 22 into .a
     and left .b = 0).  Pins positional, designated-then-implicit,
     positional-then-designated, nested, array-of-struct, global and
     union forms against clang. *)
  ("r2_struct_positional_mixed", {|
struct S { int32_t a; int32_t b; int32_t c; };
struct N { struct S s; int32_t z; };
static struct S g = {11, 22, 33};
int32_t entry_fn(void){
  struct S s = {11, 22, 33};
  struct S t = {.b = 5, 6};
  struct S u = {7, .c = 9};
  struct N n = {{1, 2, 3}, 4};
  struct S arr[2] = {{1,2,3},{4,5,6}};
  union { int32_t w; uint8_t b[4]; } pun = {.w = 0x04030201u};
  return s.a*100 + s.b*10 + s.c + t.a*10000 + t.b*1000 + t.c*100
       + u.a*100000 + u.b*1000000 + u.c*10000000
       + n.s.a*100000000 + n.s.b + n.z*10 + arr[0].b + arr[1].c*1000
       + g.a + g.b*10 + g.c*100 + (int32_t)pun.b[2];
}|});
  (* R2 (0.9.2): typed constant folding through common_int_ty.
     (4294967295u == -1) is 1 and (-1 < 1u) is 0 under the usual
     arithmetic conversions; both literal folds and the global
     initializer fold must agree with clang. *)
  ("r2_const_fold_mixed_sign", {|
static int32_t gfold = (4294967295u == -1);
static int32_t gfold2 = (-1 < 1u);
int32_t entry_fn(void){
  int32_t r = 0;
  if (4294967295u == -1) r += 1000;
  if (-1 == 4294967295u) r += 100;
  if (-1 < 1u) r += 10;
  if (1u > -1) r += 1;
  if (4294967295u > 0) r += 10000;
  if (1ULL > -1) r += 100000;
  if (18446744073709551615ULL == -1) r += 1000000;
  if ((int32_t)(4294967295u + 1u) == 0) r += 10000000;
  r += gfold * 100000000;
  r += (gfold2 == 0) * 1000000000 - 1000000000;
  return r;
}|});
  (* R2 (0.9.2): strncmp with a runtime bound of 0 returns 0 without
     loading bytes; bounded comparisons stop exactly at n. *)
  ("r2_strncmp_bound", {|
static int32_t sgn2(int32_t x){ return x > 0 ? 1 : (x < 0 ? -1 : 0); }
int32_t entry_fn(void){
  const char *a = "abc"; const char *b = "xyz";
  char x[3]; char y[3];
  x[0]='a'; x[1]=0; x[2]='z'; y[0]='a'; y[1]=0; y[2]='q';
  int32_t n0 = 0;
  int32_t r = 0;
  if (strncmp(a, b, n0)==0) r += 100000;
  if (strncmp((const char*)0, "a", n0)==0) r += 10000;
  if (sgn2(strncmp(a, b, 1))<0) r += 1000;
  if (strncmp(a, b, 0)==0) r += 100;
  if (sgn2(strncmp(x, y, 3))==0) r += 10;
  if (sgn2(strncmp(a, b, 100))<0) r += 1;
  return r;
}|});
  (* R2 (0.9.2): struct-by-value arguments/returns across indirect
     (function-pointer) calls copy through the callee frame. *)
  ("r2_indirect_struct", {|
struct Pt { int32_t x; int32_t y; };
static int32_t sum_pt(struct Pt p){ return p.x*100 + p.y; }
static struct Pt mkpt(int32_t a, int32_t b){ struct Pt p; p.x=a; p.y=b; return p; }
int32_t entry_fn(void){
  int32_t (*fp)(struct Pt) = sum_pt;
  struct Pt (*fm)(int32_t,int32_t) = mkpt;
  struct Pt q = fm(5,6);
  int32_t (*table[2])(struct Pt) = { sum_pt, sum_pt };
  return fp(mkpt(3,4)) * 10000 + fp(q) + q.x * 1000000 + table[1](q);
}|});
  (* R2 (0.9.2): &function yields the function table index, so
     fn == &fn and assignment through &fn both work. *)
  ("r2_addr_function", {|
static int32_t seven(void){ return 7; }
int32_t entry_fn(void){
  int32_t (*p)(void) = &seven;
  int32_t r = 0;
  if (seven == &seven) r += 100;
  if (p == &seven) r += 10;
  if (p == seven) r += 1000;
  r += p() + seven();
  return r;
}|});
  (* R2 (0.9.2): literal bases/suffixes (hex/octal/binary, u/l/ll/ul/
     ull in either case and order) tokenize with their values and
     C99 literal types intact. *)
  ("r2_literal_suffixes", {|
int32_t entry_fn(void){
  int32_t r = 0;
  if (0xFFu == 255) r += 1;
  if (077UL == 63) r += 10;
  if (1ULL == 1) r += 100;
  if (0u == 0) r += 1000;
  if (0b1010 == 10) r += 10000;
  if (017 == 15) r += 100000;
  if (0X10ul == 16) r += 1000000;
  if (0B101UL == 5) r += 10000000;
  if (0xffffffffUL == 4294967295u) r += 100000000;
  if (10l == 10) r += 1000000000 - 1000000000 + (10LL == 10 ? 1 : 0);
  return r;
}|});
  (* R2 (0.9.2): char/int8_t resolution.  Plain char is signed in
     this target ABI (legacy-consistent); the explicit signed/
     unsigned spellings pin their exact representations here. *)
  ("r2_char_variants", {|
int32_t entry_fn(void){
  signed char sc = -1;
  unsigned char uc = 200;
  int8_t s8 = (int8_t)200;
  uint8_t u8 = 200;
  int32_t r = 0;
  if (sc < 0) r += 1;
  if (uc == 200) r += 10;
  if (s8 < 0) r += 100;
  if (u8 == 200) r += 1000;
  if ((int32_t)uc + (int32_t)sc == 199) r += 10000;
  if ((int32_t)s8 == -56) r += 100000;
  return r;
}|});
]

let test_cpp_bridge _ =
  match uplcrane_bin (), clang_bin () with
  | None, _ -> skip_if true "uplcrane not found"
  | Some _, None -> skip_if true "clang not found"
  | Some uplcrane, Some _ ->
      (* --cpp forwards -I/-D to clang -E (uplcrane-v2 only). *)
      let dir = Filename.temp_file "uplcc_cpp_inc_" "" in
      Unix.unlink dir;
      Unix.mkdir dir 0o755;
      let hdr = Filename.concat dir "cfg.h" in
      let oc = open_out hdr in
      output_string oc "#define CFGVAL 1234\n";
      close_out oc;
      let src =
        write_temp "#include \"cfg.h\"\nint main(void){ return CFGVAL + EXTRA; }\n" ".c"
      in
      let flat = src ^ ".flat" in
      let status, out =
        run_capture 120.0
          [| uplcc_exe; "compile"; "--target"; "uplcrane-v2"; "--cpp";
             "-I"; dir; "-D"; "EXTRA=7"; "--flat"; src; "-o"; flat |]
      in
      if not (exit_code_ok status) then
        assert_failure ("cpp-bridge: uplcc failed: " ^ out);
      let status, out =
        run_capture 60.0 [| uplcrane; "eval"; flat; "--engine"; "fast" |]
      in
      if not (exit_code_ok status) then
        assert_failure ("cpp-bridge: uplcrane eval failed: " ^ out);
      assert_equal ~msg:"cpp-bridge result" "1241"
        (parse_integer_output "cpp-bridge" out) ~printer:(fun s -> s)

let all_cases =
  arith_cases @ pointer_cases @ array_cases @ struct_cases @ global_cases
  @ fnptr_cases @ control_cases @ switch_goto_cases @ recursion_cases

let test_count _ =
  assert_equal ~msg:"suite must contain exactly 50 differential cases" 50
    (List.length all_cases)

let test_inspect_loop _ =
  match uplcrane_bin () with
  | None -> skip_if true "uplcrane not found"
  | Some uplcrane ->
      let source =
        common_header
        ^ {|
int32_t entry_fn(void){
  int32_t s = 0;
  int32_t i;
  for (i = 0; i < 100; i++) s += i;
  return s;
}
|}
        ^ uplcc_wrap
      in
      let src = write_temp source ".upc" in
      let flat = src ^ ".flat" in
      let status, out =
        run_capture 120.0
          [| uplcc_exe; "compile"; "--target"; "uplcrane-v2"; "--flat"; src;
             "-o"; flat |]
      in
      if not (exit_code_ok status) then
        assert_failure ("inspect: uplcc failed: " ^ out);
      let status, out = run_capture 60.0 [| uplcrane; "inspect"; flat |] in
      if not (exit_code_ok status) then
        assert_failure ("inspect: uplcrane inspect failed: " ^ out);
      assert_bool ("inspect output must contain Loop(: " ^ out)
        (contains out "Loop(")

let () =
  let diff_tests =
    List.map (fun case -> fst case >:: (fun _ -> check_case case)) all_cases
  in
  let extra_tests =
    List.map (fun case -> fst case >:: (fun _ -> check_case case)) extra_cases
  in
  run_test_tt_main
    ("uplC uplcrane-v2 clang differential (50)"
     >::: ("case-count-50" >:: test_count)
          :: ("inspect-func-kind-loop" >:: test_inspect_loop)
          :: ("cpp-bridge" >:: test_cpp_bridge)
          :: (diff_tests @ extra_tests))
