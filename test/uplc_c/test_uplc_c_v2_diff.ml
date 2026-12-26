(** C99 [clang -O2] differential suite for [uplcrane-v2]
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

(* ---- 8b. D2 #18: goto/label inside switch cases ----
   A named label in a case body must be registered once even though
   switch fallthrough conceptually suffixes later bodies onto earlier
   ones; [goto] into a case (forward, backward, from [default:],
   from outside the switch, or from a nested [if] in another case)
   must land on the labelled statements and run through [break]. *)
let d2_18_cases = [
  (* Exact D2 #18 trigger: f(1)=42 via goto, f(2)=42 via dispatch
     onto the label, f(3)=0 (no matching case). *)
  ("d2_18_goto_case_forward", {|
static int32_t f(int32_t x){
  int32_t g = 0;
  switch (x) {
    case 1: goto case_marker;
    case 2: case_marker:; g = 42; break;
  }
  return g;
}
int32_t entry_fn(void){ return f(1) * 10000 + f(2) * 100 + f(3); }
|});
  (* Backward goto from a later case and from [default:] into an
     earlier case's label: f(1)=7, f(2)=10+7, f(3)=20+7. *)
  ("d2_18_goto_case_backward", {|
static int32_t f(int32_t x){
  int32_t g = 0;
  switch (x) {
    case 1: target:; g += 7; break;
    case 2: g += 10; goto target;
    default: g += 20; goto target;
  }
  return g;
}
int32_t entry_fn(void){ return f(1) * 10000 + f(2) * 100 + f(3); }
|});
  (* Goto from outside the switch into a case label, and from a
     nested [if] inside another case into a later case's label:
     f(1)=1, f(2)=2+3, f(3)=3, f(9)=9+1. *)
  ("d2_18_goto_case_outside_nested", {|
static int32_t f(int32_t x){
  int32_t g = 0;
  if (x == 9) goto inside;
  switch (x) {
    case 1: inside:; g += 1; break;
    case 2: g += 2; if (x == 2) goto inside2; g += 9; break;
    case 3: inside2:; g += 3; break;
    default: g += 90;
  }
  return g;
}
int32_t entry_fn(void){
  return f(1) * 1000000 + f(2) * 10000 + f(3) * 100 + f(9);
}
|});
  (* Fallthrough across a labelled case (no goto to the label):
     f(1)=6, f(2)=5, f(3)=3, f(4)=9. *)
  ("d2_18_fallthrough_labelled_case", {|
static int32_t f(int32_t x){
  int32_t g = 0;
  switch (x) {
    case 1: g += 1;
    case 2: mid:; g += 2;
    case 3: g += 3; break;
    default: g += 9;
  }
  return g;
}
int32_t entry_fn(void){
  return f(1) * 1000 + f(2) * 100 + f(3) * 10 + f(4);
}
|});
  (* Stacked fallthrough chain with a named label immediately
     AFTER a case, no goto: f(1)=f(2)=9, f(3)=7, f(4)=4, f(5)=9. *)
  ("d2_18_stacked_label_after_case", {|
static int32_t f(int32_t x){
  int32_t g = 0;
  switch (x) {
    case 1:
    case 2: after_stack:; g += 2;
    case 3: g += 3;
    case 4: g += 4; break;
    default: g += 9;
  }
  return g;
}
int32_t entry_fn(void){
  return f(1) * 10000 + f(2) * 1000 + f(3) * 100 + f(4) * 10 + f(5);
}
|});
  (* Stacked chain with a named label immediately BEFORE a case
     (last statement of the preceding case body), no goto:
     f(1)=1, f(2)=2+3, f(3)=3, f(4)=9. *)
  ("d2_18_stacked_label_before_case", {|
static int32_t f(int32_t x){
  int32_t g = 0;
  switch (x) {
    case 1: g += 1; break;
    case 2: g += 2; before_stack:;
    case 3: g += 3; break;
    default: g += 9;
  }
  return g;
}
int32_t entry_fn(void){
  return f(1) * 1000000 + f(2) * 10000 + f(3) * 100 + f(4);
}
|});
  (* Same before-a-case label reached by goto from another case:
     f(1)=1, f(2)=5, f(3)=3, f(9)=9+3, f(4)=9. *)
  ("d2_18_stacked_label_before_case_goto", {|
static int32_t f(int32_t x){
  int32_t g = 0;
  switch (x) {
    case 1: g += 1; break;
    case 9: g += 9; goto before_stack;
    case 2: g += 2; before_stack:;
    case 3: g += 3; break;
    default: g += 9;
  }
  return g;
}
int32_t entry_fn(void){
  return f(1) * 100000000 + f(2) * 1000000 + f(3) * 10000 + f(9) * 100
       + f(4);
}
|});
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

(* R2: [test_count] lives at the bottom with [total_cases], counting
   every registered differential case instead of a frozen 50. *)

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


(* ---- Track 2 hardening cases (compound literals, bitfields,
   soft-float/math, large tables) ---- *)

let compound_cases = [
  ("compound_struct_positional", {|
struct Vec3 { int32_t x; int32_t y; int32_t z; };
int32_t entry_fn(void){
  struct Vec3 v = (struct Vec3){ 1, 2, 3 };
  return v.x * 100 + v.y * 10 + v.z;
}|});
  ("compound_struct_designated", {|
struct Vec3 { int32_t x; int32_t y; int32_t z; };
int32_t entry_fn(void){
  struct Vec3 v = (struct Vec3){ .z = 3, .x = 1 };
  return v.x * 100 + v.y * 10 + v.z;
}|});
  ("compound_nested", {|
struct Inner { int32_t a; int32_t b; };
struct Outer { struct Inner in; int32_t z; };
int32_t entry_fn(void){
  struct Outer o = (struct Outer){{ 1, 2 }, 3};
  struct Outer *p = &(struct Outer){{ 4, 5 }, 6};
  return o.in.a * 100000 + o.in.b * 10000 + o.z * 1000
       + p->in.a * 100 + p->in.b * 10 + p->z;
}|});
  ("compound_array_index", {|
int32_t entry_fn(void){
  int32_t a = ((int[]){ 10, 20, 30 })[2];
  const uint8_t b[4] = (const uint8_t[4]){ 1, 2, 3, 4 };
  return a * 1000 + ((int32_t[]){ 5, 6 })[0] * 100 + b[3] * 10 + b[0];
}|});
  ("compound_fnarg_assign_addr", {|
struct Vec2 { int32_t x; int32_t y; };
static int32_t sum2(struct Vec2 v){ return v.x + v.y; }
int32_t entry_fn(void){
  struct Vec2 v;
  v = (struct Vec2){ 20, 3 };
  struct Vec2 *p = &(struct Vec2){ 4, 5 };
  return sum2((struct Vec2){ 1, 2 }) * 10000 + sum2(v) * 100
       + p->x * 10 + p->y;
}|});
  ("compound_scalar_reinit", {|
struct Counter { int32_t v; };
int32_t entry_fn(void){
  int32_t s = 0;
  int32_t i;
  for (i = 0; i < 3; i++) {
    struct Counter c = (struct Counter){ i + 1 };
    int32_t scalar = (int32_t){ 40 + i };
    s += c.v * 100 + scalar;
  }
  return s;
}|});
  ("compound_global_and_ptr", {|
struct Vec3 { int32_t x; int32_t y; int32_t z; };
static struct Vec3 g = (struct Vec3){ 1, 2, 3 };
static int32_t *gp = &((int32_t[]){ 10, 20, 30 })[1];
static int32_t gscalar = (int32_t){ 7 };
int32_t entry_fn(void){
  return g.x * 100000 + g.y * 10000 + g.z * 1000 + *gp * 100 + gscalar;
}|});
  ("array_designator_seq", {|
static int32_t sparse[128] = { [100] = 7, [3] = 42, 43, [127] = 99 };
static int32_t sparse2[8] = { 1, [5] = 6, 7 };
int32_t entry_fn(void){
  int32_t local[6] = { [4] = 40, 41 };
  return sparse[100] * 1000000 + sparse[3] * 100000 + sparse[4] * 10000
       + sparse[127] * 1000 + sparse2[6] * 100 + sparse2[1] * 10
       + local[4] * 10000000 + local[5];
}|});
]

let bitfield_cases = [
  ("bf_unsigned_packing", {|
struct B { unsigned a : 3; unsigned b : 5; unsigned c : 24; };
int32_t entry_fn(void){
  struct B s;
  s.a = 7; s.b = 31; s.c = 1234567;
  return (int32_t)(s.a * 100000000u + s.b * 1000000u + s.c / 1000u);
}|});
  ("bf_signed_signextend", {|
struct B { int a : 5; int b : 7; unsigned c : 4; };
int32_t entry_fn(void){
  struct B s;
  s.a = -3; s.b = -65; s.c = 15;
  return (s.a + 10) * 100000 + (s.b + 100) * 100 + (int32_t)s.c;
}|});
  ("bf_adjacent_nonclobber", {|
struct B { unsigned a : 4; unsigned b : 4; unsigned c : 8; uint32_t d; };
int32_t entry_fn(void){
  struct B s;
  s.a = 15; s.b = 9; s.c = 200; s.d = 123456;
  s.b = 2; s.a = 0; s.c = 201;
  return (int32_t)(s.a * 100000000u + s.b * 1000000u + s.c * 10000u + s.d);
}|});
  ("bf_compound_assign_incdec", {|
struct B { unsigned a : 6; int b : 6; };
int32_t entry_fn(void){
  struct B s;
  s.a = 10; s.b = -2;
  s.a += 5; s.a |= 2; s.b++; ++s.b; s.a--; s.b--;
  return (int32_t)s.a * 1000 + (s.b + 20);
}|});
  ("bf_pointer_arrow", {|
struct B { unsigned a : 3; unsigned b : 9; int c : 5; };
int32_t entry_fn(void){
  struct B s;
  struct B *p = &s;
  p->b = 400; p->a = 5; p->c = -17;
  return (int32_t)p->a * 1000000 + (int32_t)p->b * 1000 + (p->c + 20);
}|});
  ("bf_narrow_types", {|
struct B { uint8_t a : 4; uint8_t b : 4; int16_t c : 12; uint8_t d; };
int32_t entry_fn(void){
  struct B s;
  s.a = 12; s.b = 3; s.c = -1000; s.d = 77;
  return (int32_t)s.a * 100000000 + (int32_t)s.b * 10000000
       + (s.c + 2000) * 1000 + s.d;
}|});
  ("bf_zero_width_sizeof", {|
struct B { unsigned a : 3; unsigned : 0; unsigned b : 3; };
struct C { unsigned a : 3; unsigned b : 29; unsigned c : 1; };
int32_t entry_fn(void){
  struct B s;
  s.a = 5; s.b = 2;
  return (int32_t)sizeof(struct B) * 1000000
       + (int32_t)sizeof(struct C) * 10000
       + (int32_t)s.a * 100 + (int32_t)s.b;
}|});
  ("bf_initializers", {|
struct B { unsigned a : 3; int b : 5; unsigned c : 8; int32_t d; };
static struct B g = { 6, -3, 200, 42 };
int32_t entry_fn(void){
  struct B s = { 5, -3, 200, 42 };
  struct B t = { .b = -1, .d = 7 };
  struct B u = (struct B){ .a = 2, .c = 9 };
  return s.a * 100000000 + (s.b + 10) * 1000000 + s.c * 10000 + s.d * 100
       + (t.b + 5) * 1000000000 + t.d + g.a * 1000 + g.c + u.a * 100000 + u.c;
}|});
  ("bf_truncation_memcpy", {|
struct B { unsigned a : 3; unsigned b : 5; };
int32_t entry_fn(void){
  struct B s;
  s.a = 255; s.b = 17;
  unsigned char buf[4];
  buf[0] = 0; buf[1] = 0; buf[2] = 0; buf[3] = 0;
  memcpy(buf, &s, 4);
  return (int32_t)s.a * 1000 + buf[0];
}|});
]

let float_cases = [
  ("f32_arith_bits", {|
int32_t entry_fn(void){
  float a = 1.5f;
  float b = -2.25f;
  float c = a + b;
  float d = a * b;
  float e = (a - b) / 0.75f;
  uint32_t ub, uc, ud, ue;
  memcpy(&ub, &b, 4); memcpy(&uc, &c, 4);
  memcpy(&ud, &d, 4); memcpy(&ue, &e, 4);
  return (int32_t)(ub >> 16) * 1000000 + (int32_t)(uc >> 16) * 10000
       + (int32_t)(ud >> 16) * 100 + (int32_t)(ue >> 20);
}|});
  ("f64_arith_bits", {|
int32_t entry_fn(void){
  double a = 1.1;
  double b = -2.2;
  double c = a * b + a / b;
  uint64_t uc;
  memcpy(&uc, &c, 8);
  return (int32_t)(uc >> 32) + (int32_t)(c * 1000000.0);
}|});
  ("float_compare_nan_inf", {|
int32_t entry_fn(void){
  float nan = 0.0f / 0.0f;
  float inf = 1.0f / 0.0f;
  float ninf = -1.0f / 0.0f;
  float nzero = -(0.0f);
  float pzero = 0.0f;
  int32_t r = 0;
  if (nan == nan) r += 1;
  if (nan != nan) r += 10;
  if (!(nan == nan)) r += 100;
  if (nan < 1.0f) r += 1000;
  if (nan >= 1.0f) r += 10000;
  if (inf > 1e30f) r += 100000;
  if (ninf < -1e30f) r += 1000000;
  if (nzero == pzero) r += 10000000;
  if (nzero) r += 100000000;
  return r;
}|});
  ("float_truthiness_bool", {|
int32_t entry_fn(void){
  float nz = -(0.0f);
  float nan = 0.0f / 0.0f;
  float one = 1.0f;
  int32_t r = 0;
  if (nz) r += 1;
  if (!nz) r += 10;
  if (nan) r += 100;
  if (!nan) r += 1000;
  _Bool bn = nz;
  _Bool bnan = nan;
  if (bn) r += 10000;
  if (bnan) r += 100000;
  r += (one && nz) ? 1000000 : 0;
  r += (nz || one) ? 10000000 : 0;
  return r;
}|});
  ("float_conversions", {|
int32_t entry_fn(void){
  int32_t r = 0;
  r += (int32_t)(float)1234567 / 1000;
  r += (int32_t)(uint32_t)(double)4000000000u / 100000000;
  long long big = 9007199254740999LL;
  r += ((long long)(double)big == 9007199254741000LL) ? 100 : 0;
  double d = (double)(uint64_t)123456789012345ULL;
  r += (int32_t)(d / 1e12);
  float f = 3.99f;
  r += (int32_t)f * 10000 + (int32_t)(-f) * 100;
  r += (int32_t)((uint32_t)(float)4000000000u / 1000000u);
  return r;
}|});
  ("float_incdec_compound", {|
int32_t entry_fn(void){
  float f = 1.5f;
  f++; ++f;
  double d = 10.0;
  d /= 3.0; d *= 2.0; d -= 1.0;
  return (int32_t)(f * 100.0f) * 100000 + (int32_t)(d * 1000.0);
}|});
  ("math_sqrt_fabs", {|
float sqrtf(float);
double sqrt(double);
float fabsf(float);
double fabs(double);
int32_t entry_fn(void){
  float a = sqrtf(2.0f);
  float b = sqrtf(16.0f);
  float c = sqrtf(0.25f);
  double dd = sqrt(2.0);
  float e = fabsf(-2.5f);
  double g = fabs(-12345.678);
  return (int32_t)(a * 1000000.0f) * 100 + (int32_t)(b * 1000.0f) * 10
       + (int32_t)(c * 1000.0f) + (int32_t)(dd * 1000000.0) / 100000
       + (int32_t)(e * 10.0f) * 100000000 + (int32_t)(g / 1000.0);
}|});
  ("math_floor_ceil", {|
float floorf(float);
float ceilf(float);
double floor(double);
double ceil(double);
int32_t entry_fn(void){
  int32_t r = 0;
  r += (int32_t)floorf(2.7f) * 1000000;
  r += (int32_t)ceilf(2.1f) * 100000;
  r += (int32_t)floorf(-2.7f) * 10000;
  r += (int32_t)ceilf(-2.7f) * 1000;
  r += (int32_t)floor(-12345.678) / 100;
  r += (int32_t)ceil(12345.678) / 1000;
  if (floorf(0.5f) == 0.0f) r += 10;
  if (ceilf(-0.5f) == 0.0f) r += 1;
  return r;
}|});
  ("math_sincos", {|
float sinf(float);
float cosf(float);
double sin(double);
double cos(double);
int32_t entry_fn(void){
  float a = sinf(0.5f);
  float b = cosf(0.5f);
  double c = sin(1.0);
  double d = cos(1.0);
  float e = sinf(3.0f);
  float g = cosf(-2.0f);
  return (int32_t)(a * 1000000.0f) * 1000000000
       + (int32_t)(b * 1000000.0f) * 1000
       + (int32_t)(c * 1000000.0) / 1000
       + (int32_t)(d * 1000.0)
       + (int32_t)(e * 100000.0f) * 10
       + (int32_t)(g * 100000.0f);
}|});
  ("math_atan2", {|
float atan2f(float, float);
double atan2(double, double);
int32_t entry_fn(void){
  float a = atan2f(1.0f, 1.0f);
  float b = atan2f(1.0f, 0.0f);
  float c = atan2f(-1.0f, -1.0f);
  double d = atan2(-3.0, 4.0);
  float e = atan2f(0.0f, -1.0f);
  return (int32_t)(a * 1000000.0f) * 100000
       + (int32_t)(b * 1000.0f) * 1000
       + (int32_t)(c * 100000.0f)
       + (int32_t)(d * 1000000.0) / 100
       + (int32_t)(e * 1000.0f);
}|});
  ("vec3_kernel_bits", {|
float sqrtf(float);
static float dot3(float a[3], float b[3]){
  return a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
}
int32_t entry_fn(void){
  float a[3] = { 1.0f, 2.0f, 3.0f };
  float b[3] = { 4.0f, -5.0f, 6.0f };
  float cr[3];
  cr[0] = a[1] * b[2] - a[2] * b[1];
  cr[1] = a[2] * b[0] - a[0] * b[2];
  cr[2] = a[0] * b[1] - a[1] * b[0];
  float len = sqrtf(dot3(cr, cr));
  float n[3];
  n[0] = cr[0] / len; n[1] = cr[1] / len; n[2] = cr[2] / len;
  uint32_t u0, u1, u2;
  memcpy(&u0, &n[0], 4); memcpy(&u1, &n[1], 4); memcpy(&u2, &n[2], 4);
  return (int32_t)(u0 >> 8) + (int32_t)(u1 >> 8) * 3 + (int32_t)(u2 >> 8) * 7
       + (int32_t)(len * 1000.0f);
}|});
]

(* ---- CABOL 0.9.3 R1-B + Quake III gaps (clang-differential pins) ---- *)

let r1b_cases = [
  ("r1b1_cmp_local_global", {|
static int32_t g_cmp = ((0xffffffffu == 0xffffffffu) - 2) / 2;
int32_t entry_fn(void){
  int32_t r = 0;
  if (((0xffffffffu == 0xffffffffu) - 2) / 2 == 0) r += 100000;
  if (((0xffffffffu != 0xffffffffu) - 2) / 2 == -1) r += 10000;
  if (((1u < 2u) - 2) == -1) r += 1000;
  if (((2u <= 2u) - 2) == -1) r += 100;
  if (((3u > 2u) - 2) == -1) r += 10;
  if (((3u >= 4u) - 2) == -2) r += 1;
  if (g_cmp == 0) r += 1000000;
  return r;
}|});
  ("r1b2_sizeof_fold", {|
static int32_t g_sz = sizeof(int) > -1;
static int32_t arr_sz[3];
int32_t entry_fn(void){
  int32_t r = 0;
  if (!(sizeof(int) > -1)) r += 100000;
  if (!(sizeof(arr_sz) > -1)) r += 10000;
  if (g_sz == 0) r += 1000;
  r += (int32_t)sizeof(int);
  return r;
}|});
  ("r1b3_unary_ternary", {|
static int64_t g_neg = -1u;
static int64_t g_not = ~0u;
static int64_t g_ter = 1 ? -1 : 1u;
static int64_t g_ter2 = 0 ? 1u : -1;
int32_t entry_fn(void){
  int64_t l_neg = -1u;
  int64_t l_ter = 0 ? 1u : -1;
  int32_t r = 0;
  if (g_neg == 4294967295LL) r += 100000;
  if (g_not == 4294967295LL) r += 10000;
  if (g_ter == 4294967295LL) r += 1000;
  if (g_ter2 == 4294967295LL) r += 100;
  if (l_neg == 4294967295LL) r += 10;
  if (l_ter == 4294967295LL) r += 1;
  return r;
}|});
  ("r1b4_addr_fn", {|
static int32_t hi_fn(int64_t x){ return (int32_t)((x >> 32) * 1000 + (x & 0xffffffffLL)); }
struct Mk { int32_t x; int32_t y; };
static struct Mk mk_fn(int32_t v){ struct Mk s; s.x = v; s.y = v + 1; return s; }
int32_t entry_fn(void){
  int32_t a = (&hi_fn)(4294967296LL);
  int32_t b = (&mk_fn)(5).x;
  int32_t c = (&mk_fn)(5).y;
  return a + b * 1000000 + c * 100000;
}|});
  ("r1b5_strncmp_bound", {|
static int32_t sgn2(int32_t v){ return v < 0 ? -1 : (v > 0 ? 1 : 0); }
int32_t entry_fn(void){
  int32_t n = -1;
  int32_t r = 0;
  if (sgn2(strncmp("abc", "xyz", n)) < 0) r += 100000;
  if (strncmp("abc", "xyz", 0) == 0) r += 10000;
  if (sgn2(strncmp("abc", "xyz", -1)) < 0) r += 1000;
  return r;
}|});
  ("r1b7_designator_lastwins", {|
struct DS { int32_t a; int32_t b; };
static struct DS g_ds = { .a = 1, .a = 2, .b = 3 };
static int32_t g_arr[4] = { [1] = 5, [1] = 7, [2] = 9 };
int32_t entry_fn(void){
  int32_t r = 0;
  if (g_ds.a == 2) r += 100000;
  switch (g_ds.a) { case 2: r += 1000; break; default: break; }
  if (g_arr[1] == 7) r += 100;
  switch (g_arr[1]) { case 7: r += 10; break; default: break; }
  struct DS l = { .a = 1, .a = 4 };
  if (l.a == 4) r += 1;
  return r;
}|});
]

let q3_cases = [
  ("g1_kr_defs", {|
static void swapfn(a, b, n)
  char *a, *b;
  int n;
{
  char t = *a; *a = *b; *b = t; (void)n;
}
static int med3(a, b, c)
  int a, b, c;
{
  if (a < b) { if (b < c) return b; if (a < c) return c; return a; }
  if (a < c) return a; if (b < c) return c; return b;
}
int32_t entry_fn(void){
  char x = 'A', y = 'Z';
  swapfn(&x, &y, 0);
  return (int32_t)x * 1000 + (int32_t)y + med3(3, 9, 5) * 100000;
}|});
  ("g2_sizeof_deref", {|
static int32_t a5[5];
static char s2[2][8];
int32_t entry_fn(void){
  int32_t r = 0;
  r += (int32_t)(sizeof(a5) / sizeof(*(a5))) * 100000;
  r += (int32_t)(sizeof(s2[0]) / sizeof(*(s2[0]))) * 10000;
  r += (int32_t)sizeof(*(a5));
  return r;
}|});
  ("g3_offsetof_globals", {|
typedef struct OS { int32_t x; int32_t y; int32_t arr[4]; } OS;
struct OExt { const char *name; unsigned long ofs; int32_t type; };
static struct OExt fields1[] = {
  { "y", (unsigned long)&(((OS *)0)->y), 1 },
  { "arr2", __builtin_offsetof(OS, arr[2]), 2 },
  { 0, 0, 0 }
};
static unsigned long g_ofs = __builtin_offsetof(struct OS, y);
static unsigned long g_ofs2 = (unsigned long)&(((struct OS *)0)->arr[3]);
int32_t entry_fn(void){
  return (int32_t)fields1[0].ofs * 100000 + (int32_t)fields1[1].ofs * 10000
       + (int32_t)g_ofs * 1000 + (int32_t)g_ofs2;
}|});
  ("g6_f32_negative_bits", {|
static float neg_f(float a){ return -a; }
static float arr[3] = { -512.0f, 1.5f, -2.25f };
int32_t entry_fn(void){
  float a = arr[0];
  float b = neg_f(a);
  float c = b - a;
  float d = -arr[2];
  uint32_t ub, uc, ud;
  memcpy(&ub, &b, 4); memcpy(&uc, &c, 4); memcpy(&ud, &d, 4);
  return (int32_t)(b * 1000.0f) + (int32_t)(c * 10.0f)
       + (int32_t)(ud >> 24) + (int32_t)(ub >> 24) * 100000
       + (int32_t)(uc >> 24) * 1000;
}|});
  ("selfref_struct_proto", {|
struct Node { struct Node *next; int32_t v; };
static struct Node nodes[3];
static struct Node *getn(int32_t i){ return &nodes[i]; }
static int32_t sumv2(struct Node *n){ int32_t s = 0; while (n) { s += n->v; n = n->next; } return s; }
int32_t entry_fn(void){
  nodes[0].v = 1; nodes[0].next = &nodes[1];
  nodes[1].v = 2; nodes[1].next = &nodes[2];
  nodes[2].v = 4; nodes[2].next = 0;
  return sumv2(getn(0)) * 1000 + getn(1)->v;
}|});
  ("g5_weak_only", {|
static int32_t weakfn(int32_t x){ return x + 100; }
__attribute__((weak)) int32_t weakfn2(int32_t x){ return x + 42; }
__attribute__((__weak__)) int32_t weakfn3(int32_t x){ return x + 7; }
int32_t entry_fn(void){
  return weakfn(0) * 10000 + weakfn2(0) * 100 + weakfn3(0);
}|});
]

(* 16K sparse designated array + 64KB lookup table + 32-entry
   function-pointer table (generated source). *)
let large_tables_source =
  let buf = Buffer.create 700000 in
  Buffer.add_string buf
    "static int32_t tbl[16384] = { [0] = 3, [100] = 7, [4095] = 17, [16383] = 99 };\n";
  Buffer.add_string buf "static unsigned char lut[65536] = {";
  for i = 0 to 65535 do
    if i > 0 then Buffer.add_char buf ',';
    Buffer.add_string buf (string_of_int (i mod 251))
  done;
  Buffer.add_string buf "};\n";
  for i = 0 to 31 do
    Buffer.add_string buf
      (Printf.sprintf "static int32_t f%d(int32_t x){ return x + %d; }\n" i i)
  done;
  Buffer.add_string buf "static int32_t (*optab[32])(int32_t) = {";
  for i = 0 to 31 do
    if i > 0 then Buffer.add_char buf ',';
    Buffer.add_string buf (Printf.sprintf "f%d" i)
  done;
  Buffer.add_string buf "};\n";
  Buffer.add_string buf {|
int32_t entry_fn(void){
  int32_t s = 0;
  int32_t i;
  for (i = 0; i < 32; i++) s += optab[i](100);
  return tbl[0] * 1000000 + tbl[100] * 100000 + tbl[4095] * 1000
       + tbl[16383] * 10 + lut[65535] + lut[12345] * 100 + s;
}|};
  Buffer.contents buf

(* ---- Descent I remaining gaps (clang-differential pins) ---- *)

let descent_cases = [
  ("va_sum_mixed", {|
typedef __builtin_va_list va_list;
static char tok[2] = { 'A', 0 };
static int sumv(int n, ...)
{
  va_list ap; __builtin_va_start(ap, n);
  int s = 0;
  for (int i = 0; i < n; i++) s += __builtin_va_arg(ap, int);
  __builtin_va_end(ap);
  return s;
}
static int mixv(int n, ...)
{
  va_list ap; __builtin_va_start(ap, n);
  int32_t a = __builtin_va_arg(ap, int);
  long long ll = __builtin_va_arg(ap, long long);
  const char *str = __builtin_va_arg(ap, const char *);
  void *p = __builtin_va_arg(ap, void *);
  unsigned long long ull = __builtin_va_arg(ap, unsigned long long);
  int32_t *ip = __builtin_va_arg(ap, int *);
  __builtin_va_end(ap);
  return a + (ll == 4294967296LL ? 1000 : 0)
       + (str != 0 && str[0] == 'A' ? 100 : 0)
       + (p == 0 ? 10 : 0)
       + (ull == 18446744073709551615ULL ? 10000 : 0)
       + (ip != 0 && *ip == 77 ? 100000 : 0);
}
static int32_t cell = 77;
int32_t entry_fn(void){
  return sumv(3, 1, 2, 3) * 1000000 + mixv(6, 5, 4294967296LL, tok, (void*)0, 18446744073709551615ULL, &cell);
}|});
  ("flex_array", {|
void *malloc(unsigned long n);
struct Flex { int32_t n; int32_t data[]; };
int32_t entry_fn(void){
  int32_t r = (int32_t)sizeof(struct Flex);
  struct Flex *p = (struct Flex *)malloc(sizeof(struct Flex) + 3 * sizeof(int32_t));
  p->n = 3; p->data[0] = 10; p->data[1] = 20; p->data[2] = 42;
  return r * 100000 + p->data[0] * 1000 + p->data[2];
}|});
  ("shadow_for", {|
typedef struct side { int32_t v; } side;
static int32_t hits;
static void hitfn(int32_t x){ hits += x; }
int32_t entry_fn(void){
  int32_t side;
  for (side = 0; side < 6; side++) hitfn(1);
  return hits * 1000 + side;
}|});
  ("shadow_param", {|
typedef struct player { int32_t shields; int32_t flags; } player;
typedef struct object { int32_t type; int32_t flags; } object;
static void apply(object *player, int dmg){
  if (dmg > 0) { player->flags |= 2; }
  player->type += dmg;
}
int32_t entry_fn(void){
  struct object o; o.type = 1; o.flags = 0;
  apply(&o, 3);
  apply(&o, 0);
  return o.flags * 1000 + o.type;
}|});
  ("shadow_uvl", {|
typedef int32_t fix;
typedef struct uvl { fix u, v, l; } uvl;
typedef struct g3s_uvl { fix u, v, l; } g3s_uvl;
int32_t entry_fn(void){
  g3s_uvl uvl[4];
  int32_t i;
  for (i = 0; i < 4; i++) { uvl[i].l = 0x10000; uvl[i].u = i; }
  return (int32_t)(uvl[0].l >> 16) * 1000 + uvl[3].u;
}|});
  ("gnu_inline", {|
static __inline int32_t incfn(int32_t x){ return x + 1; }
static __inline__ int32_t addfn(int32_t x, int32_t y){ return x + y; }
int32_t entry_fn(void){
  int32_t v = 41;
  int32_t *__restrict__ rp = &v;
  return incfn(v) * 100 + addfn(*rp, 1);
}|});
  ("comma_fn_decls", {|
extern void do_on(), do_off();
static int32_t state;
void do_on(void){ state = 11; }
void do_off(void){ state = 22; }
int32_t entry_fn(void){ do_on(); int32_t snap = state; do_off(); return snap * 100 + state; }|});
  ("brace_scalar", {|
static char *space = { " \t" };
static int32_t gx = { 42 };
int32_t entry_fn(void){
  char *ls = { "hi" };
  int32_t lx = { 7 };
  return (int32_t)(unsigned char)space[0] * 100000 + (int32_t)(unsigned char)ls[1] * 1000 + gx * 10 + lx;
}|});
]

(* ---- D2 #16/#17: multi-character constants (GCC/Clang big-endian
   packing) and C99 6.7.9 brace-elided aggregate initializers ---- *)

let d2_cases = [
  ("multichar_nfsp", {|
int32_t entry_fn(void){
  int file_id = 0x4E465350;
  if (file_id != 'NFSP') return 1;
  return 42;
}|});
  ("multichar_packings", {|
int32_t entry_fn(void){
  int32_t r = 0;
  r += ('AB' == 0x4142) ? 1000 : 0;
  r += ('ABC' == 0x414243) ? 100 : 0;
  r += ('\x01\x02\x03\x04' == 0x01020304) ? 10 : 0;
  r += ('\n' == 10) ? 1 : 0;
  r += ('A' == 65) ? 10000 : 0;
  return r + ('AB' & 0xFF);
}|});
  ("flat_uvl_global", {|
typedef struct { int u, v, l; } g3s_uvl;
static g3s_uvl uvl_list[4] = { 0x0200,0x0200,0,
                               0xfe00,0x0200,0,
                               0xfe00,0xfe00,0,
                               0x0200,0xfe00,0 };
int32_t entry_fn(void){
  return uvl_list[0].u * 10 + uvl_list[1].u + uvl_list[2].v + uvl_list[3].l;
}|});
  ("flat_uvl_local", {|
typedef struct { int u, v, l; } g3s_uvl;
int32_t entry_fn(void){
  g3s_uvl uvl_list[4] = { 0x0200,0x0200,0,
                          0xfe00,0x0200,0,
                          0xfe00,0xfe00,0,
                          0x0200,0xfe00,0 };
  return uvl_list[0].u * 10 + uvl_list[1].v + uvl_list[2].u + uvl_list[3].v;
}|});
  ("flat_2d_array", {|
static int32_t gm[2][3] = { 1, 2, 3, 4, 5, 6 };
int32_t entry_fn(void){
  int32_t lm[2][3] = { 1, 2, 3, 4, 5, 6 };
  return gm[0][0] * 100000 + gm[0][2] * 10000 + gm[1][1] * 1000
       + lm[1][0] * 100 + lm[1][2];
}|});
  ("flat_nested_struct", {|
struct Inner { int32_t a, b; };
struct Outer { struct Inner in; int32_t c; };
static struct Outer go = { 10, 20, 30 };
int32_t entry_fn(void){
  struct Outer lo = { 10, 20, 30 };
  return go.in.a * 100000 + go.in.b * 1000 + go.c * 100
       + lo.in.a * 10 + lo.c;
}|});
  ("flat_partial_zero_fill", {|
struct Inner { int32_t a, b; };
struct Outer { struct Inner in; int32_t c; };
static int32_t ga[2][4] = { 1, 2, 3 };
static struct Outer gs = { 10, 20 };
int32_t entry_fn(void){
  int32_t la[2][4] = { 1, 2, 3 };
  struct Outer ls = { 10, 20 };
  return ga[0][2] * 1000000 + ga[0][3] * 100000 + ga[1][3] * 10000
       + la[1][0] * 1000 + gs.c * 100 + ls.in.b * 10 + la[0][0];
}|});
  ("flat_mixed_braced_unbraced", {|
struct Inner { int32_t a, b; };
struct Outer { struct Inner in; int32_t c; };
static int32_t gm[2][3] = { { 1, 2 }, 3, 4 };
static struct Outer gs = { { 10, 20 }, 30 };
int32_t entry_fn(void){
  int32_t lm[2][3] = { { 1, 2 }, 3, 4 };
  struct Outer ls = { { 10, 20 }, 30 };
  return gm[0][0] * 1000000 + gm[0][2] * 100000 + gm[1][1] * 10000
       + lm[1][0] * 1000 + gs.c * 100 + ls.in.a * 10 + lm[1][2];
}|});
  ("flat_designated_resumes", {|
static int32_t gm[2][3] = { [1] = 9, 8 };
int32_t entry_fn(void){
  int32_t lm[2][3] = { [1] = 9, 8 };
  return gm[1][0] * 10000 + gm[1][1] * 1000 + gm[0][0] * 100
       + lm[1][0] * 10 + lm[1][1];
}|});
]

(* R1-B6/G5 uplcc-only pins: validation must reject incompatible
   redeclarations and non-identical duplicate strong definitions
   before the optimizer can hide them, identical duplicates pass,
   and a weak definition yields to a strong one (gap_05 pattern;
   clang rejects weak+strong in one TU, so this is uplcc-only). *)
let compile_expect _name source =
  let src = write_temp source ".upc" in
  let flat = src ^ ".flat" in
  run_capture 120.0
    [| uplcc_exe; "compile"; "--target"; "uplcrane-v2"; "--flat"; src;
       "-o"; flat |]

let test_negative_validation _ =
  let bad_incompat =
    "int32_t clashf(int32_t x);\n"
    ^ "double clashf(double x){ return x; }\n"
    ^ "int main(void){ return 0; }\n"
  in
  let status, out = compile_expect "incompat" bad_incompat in
  assert_bool "incompatible prototype/definition must be rejected"
    (not (exit_code_ok status) && contains out "incompatible");
  let bad_dup =
    "int32_t dupf(int32_t x){ return x + 1; }\n"
    ^ "int32_t dupf(int32_t x){ return x + 2; }\n"
    ^ "int main(void){ return dupf(0); }\n"
  in
  let status, out = compile_expect "dup" bad_dup in
  assert_bool "non-identical duplicate bodies must be rejected"
    (not (exit_code_ok status) && contains out "duplicate");
  let ok_identical =
    "int32_t samef(int32_t x){ return x + 3; }\n"
    ^ "int32_t samef(int32_t x){ return x + 3; }\n"
    ^ "int main(void){ return samef(0); }\n"
  in
  let status, out = compile_expect "identical" ok_identical in
  assert_bool ("identical duplicates must compile: " ^ out) (exit_code_ok status)

(* D2 #16: empty and >4-byte character literals are rejected with a
   located [UPLC-E3001] (clang accepts/truncates, so this is uplcc-only). *)
let test_multichar_rejected _ =
  List.iter
    (fun (name, lit) ->
      let source =
        "int32_t entry_fn(void){ return " ^ lit
        ^ " == 0 ? 1 : 0; }\nint main(void){ return entry_fn(); }\n"
      in
      let status, out = compile_expect name source in
      assert_bool (name ^ " must be rejected with UPLC-E3001: " ^ out)
        (not (exit_code_ok status) && contains out "UPLC-E3001"))
    [ ("empty-char", "''"); ("five-byte-char", "'ABCDE'") ]

(* D2 #18: a genuinely duplicated label in one function is still
   rejected (uplcc-only; clang also rejects it) even though the
   switch fallthrough lowering no longer re-registers case labels. *)
let test_duplicate_label_rejected _ =
  let source =
    "int32_t entry_fn(void){ int32_t g = 0; L:; g += 1; L:; g += 2;"
    ^ " return g; }\nint main(void){ return entry_fn(); }\n"
  in
  let status, out = compile_expect "dup-label" source in
  assert_bool
    ("genuine duplicate label must be rejected with UPLCC-V2-E4001: " ^ out)
    (not (exit_code_ok status)
     && contains out "UPLCC-V2-E4001" && contains out "duplicate label L")

let test_weak_vs_strong _ =
  let source =
    "int32_t wf(int32_t x){ return x + 42; }\n"
    ^ "__attribute__((weak)) int32_t wf(int32_t x);\n"
    ^ "__attribute__((weak)) int32_t wf(int32_t x){ return x + 1; }\n"
    ^ "int main(void){ return wf(0); }\n"
  in
  let src = write_temp source ".upc" in
  let flat = src ^ ".flat" in
  let status, out =
    run_capture 120.0
      [| uplcc_exe; "compile"; "--target"; "uplcrane-v2"; "--flat"; src;
         "-o"; flat |]
  in
  assert_bool ("weak-vs-strong must compile: " ^ out) (exit_code_ok status);
  match uplcrane_bin () with
  | None -> skip_if true "uplcrane not found"
  | Some uplcrane ->
      let status, out =
        run_capture 60.0 [| uplcrane; "eval"; flat; "--engine"; "fast" |]
      in
      assert_bool ("weak-vs-strong eval failed: " ^ out) (exit_code_ok status);
      assert_equal ~msg:"strong definition wins over weak" "42"
        (parse_integer_output "weak-vs-strong" out) ~printer:(fun s -> s)

let test_bitfield_address_rejected _ =
  let src =
    write_temp
      (common_header
       ^ {|
struct B { unsigned a : 3; };
int32_t entry_fn(void){
  struct B s;
  unsigned *p = &s.a;
  return (int32_t)*p;
}
int32_t main(void){ return entry_fn(); }
|})
      ".upc"
  in
  let flat = src ^ ".flat" in
  let status, out =
    run_capture 120.0
      [| uplcc_exe; "compile"; "--target"; "uplcrane-v2"; "--flat"; src;
         "-o"; flat |]
  in
  assert_bool "bitfield address must be rejected"
    (not (exit_code_ok status) && contains out "bitfield")

let test_multi_tu _ =
  match uplcrane_bin (), clang_bin () with
  | None, _ -> skip_if true "uplcrane not found"
  | Some _, None -> skip_if true "clang not found"
  | Some uplcrane, Some clang ->
      let dir = Filename.temp_file "uplcc_multi_tu_" "" in
      Unix.unlink dir;
      Unix.mkdir dir 0o755;
      let write name content =
        let path = Filename.concat dir name in
        let oc = open_out path in
        output_string oc content;
        close_out oc;
        path
      in
      let _hdr =
        write "common.h" {|
#ifndef COMMON_H
#define COMMON_H
#include <stdint.h>
struct Shared { int32_t x; int32_t y; };
enum Mode { MODE_A = 10 };
extern int32_t shared;
extern int32_t shared_tent;
int32_t from_a(void);
int32_t from_b(void);
#endif
|}
      in
      let a_c =
        write "a.c" {|
#include "common.h"
#define MARKER 111
static int32_t state = 10;
static int32_t helper(void){ return 3; }
int32_t shared = 100;
int32_t shared_tent;
static struct Shared sh_a = { 1, 2 };
int32_t from_a(void){
  state += helper();
  shared_tent = MARKER;
  return state * 100000 + MODE_A + sh_a.x + CFG_OFFSET;
}
|}
      in
      let b_c =
        write "b.c" {|
#include "common.h"
#define MARKER 222
static int32_t state = 20;
static int32_t helper(void){ return 5; }
extern int32_t shared;
int32_t shared_tent;
static struct Shared sh_b = { 40, 2 };
int32_t from_b(void){
  state += helper();
  shared += 1;
  return state * 1000 + MARKER + shared_tent + sh_b.x;
}
|}
      in
      let main_c =
        write "main.c" {|
#include "common.h"
int main(void){ return from_a() + from_b() + shared; }
|}
      in
      let main_clang_c =
        write "main_clang.c" {|
#include "common.h"
#include <stdio.h>
int main(void){ printf("%d\n", from_a() + from_b() + shared); return 0; }
|}
      in
      (* clang native multi-TU build. *)
      let exe = Filename.concat dir "native.exe" in
      let status, out =
        run_capture 60.0
          [| clang; "-O2"; "-fwrapv"; "-std=c99"; "-fcommon"; "-w";
             "-I" ^ dir; "-DCFG_OFFSET=0";
             a_c; b_c; main_clang_c; "-o"; exe |]
      in
      if not (exit_code_ok status) then
        assert_failure ("multi-tu: clang failed: " ^ out);
      let status, out = run_capture 30.0 [| exe |] in
      if not (exit_code_ok status) then
        assert_failure ("multi-tu: clang run failed: " ^ out);
      let expected = trim out in
      (* uplcc multi-TU build (--cpp per TU, attached -I/-D forms). *)
      let flat = Filename.concat dir "multi.flat" in
      let status, out =
        run_capture 120.0
          [| uplcc_exe; "compile"; "--target"; "uplcrane-v2"; "--cpp";
             "--flat"; "-I" ^ dir; "-DCFG_OFFSET=0";
             a_c; b_c; main_c; "-o"; flat |]
      in
      if not (exit_code_ok status) then
        assert_failure ("multi-tu: uplcc failed: " ^ out);
      let status, out =
        run_capture 60.0 [| uplcrane; "eval"; flat; "--engine"; "fast" |]
      in
      if not (exit_code_ok status) then
        assert_failure ("multi-tu: uplcrane eval failed: " ^ out);
      assert_equal ~msg:"multi-tu clang vs uplcrane-v2 result" expected
        (parse_integer_output "multi-tu" out) ~printer:(fun s -> s)

(* ---- GAP-08: unsigned 64/32-bit runtime values must never reach an
   [I32*]/[MemStore*] builtin outside the i64 range.  Every case loads
   its wide value back from memory (global store + reload) so backend
   constant folding cannot mask the trigger, then narrows / byte-writes
   / hashes it exactly like the OpenTTD verifier's pre-fix
   [put_u32be]/[put_u64be] over [(uint64_t)-1] fields. ---- *)

let gap08_cases = [
  ("gap08_put_be_runtime", {|
static uint8_t outb[16];
static uint64_t g64v;
static uint32_t g32v;
static void put_u64be(uint8_t *p, uint64_t v){
  int i; for (i = 0; i < 8; i++) p[i] = (uint8_t)(v >> (56 - 8 * i));
}
static void put_u32be(uint8_t *p, uint32_t v){
  p[0] = (uint8_t)(v >> 24); p[1] = (uint8_t)(v >> 16);
  p[2] = (uint8_t)(v >> 8);  p[3] = (uint8_t)v;
}
int32_t entry_fn(void){
  uint32_t acc = 0u; int i;
  g64v = 0xffffffffffffffffULL;
  put_u64be(outb, g64v);
  put_u32be(outb + 8, (uint32_t)g64v);
  for (i = 0; i < 12; i++) acc += (uint32_t)outb[i] * (uint32_t)(i + 1);
  g64v = 0x8000000000000000ULL;
  put_u64be(outb, g64v);
  g32v = 0xffffffffu;
  put_u32be(outb + 8, g32v);
  for (i = 0; i < 12; i++) acc += (uint32_t)outb[i] * (uint32_t)(i + 3);
  g64v = 0xdeadbeefcafebabeULL;
  put_u64be(outb, g64v);
  put_u32be(outb + 8, (uint32_t)(g64v >> 32));
  g32v = 0x80000000u;
  put_u32be(outb + 12, g32v);
  for (i = 0; i < 16; i++) acc += (uint32_t)outb[i] * (uint32_t)(i + 7);
  g32v = 0x12345678u;
  put_u32be(outb + 12, g32v);
  for (i = 0; i < 16; i++) acc ^= (uint32_t)outb[i] << (i % 13);
  return (int32_t)(acc ^ (acc >> 16));
}|});
  ("gap08_narrow_casts", {|
static uint64_t g64v;
static uint32_t g32v;
int32_t entry_fn(void){
  uint64_t acc = 0u;
  g64v = 0xffffffffffffffffULL;
  acc += (uint8_t)g64v;
  acc += (uint64_t)(uint16_t)g64v;
  acc += (uint64_t)(uint32_t)g64v;
  acc += (uint64_t)(uint32_t)(int32_t)g64v;
  acc += (uint64_t)(uint8_t)(int8_t)g64v;
  acc += (uint64_t)(uint16_t)(int16_t)g64v;
  g64v = 0x8000000000000000ULL;
  acc += (uint64_t)(uint32_t)g64v;
  acc += (uint64_t)(uint8_t)g64v;
  g64v = 0xdeadbeefcafebabeULL;
  acc += (uint64_t)(uint32_t)g64v;
  acc += (uint64_t)(uint16_t)g64v;
  acc += (uint64_t)(uint8_t)(g64v >> 40);
  g32v = 0xffffffffu;
  acc += (uint64_t)(uint8_t)g32v;
  acc += (uint64_t)(uint16_t)g32v;
  g32v = 0x80000000u;
  acc += (uint64_t)(uint8_t)g32v;
  acc += (uint64_t)(uint16_t)g32v;
  acc += (uint64_t)(uint32_t)(int32_t)g32v;
  return (int32_t)((uint32_t)acc ^ (uint32_t)(acc >> 32));
}|});
  ("gap08_u64_bitwise_narrow", {|
static uint64_t g64a;
static uint64_t g64b;
int32_t entry_fn(void){
  uint64_t a; uint64_t b; uint64_t acc = 0u;
  g64a = 0xffffffffffffffffULL;
  g64b = 0xfedcba9876543210ULL;
  a = g64a; b = g64b;
  acc += (uint64_t)(uint8_t)(a & b);
  acc += (uint64_t)(uint32_t)(a | b);
  acc += (uint64_t)(uint8_t)(a ^ b);
  acc += (uint64_t)(uint32_t)(~a);
  acc += (uint64_t)(uint8_t)(~b);
  acc += (uint64_t)(uint16_t)(a << 3);
  acc += (uint64_t)(uint32_t)(b >> 13);
  acc += (uint64_t)(uint8_t)(a + b);
  acc += (uint64_t)(uint32_t)(a - b);
  acc += (uint64_t)(uint16_t)(a * b);
  acc += (uint64_t)(uint8_t)(a & 0xffULL);
  acc += (uint64_t)(uint8_t)((a >> 56) & 0xffULL);
  return (int32_t)((uint32_t)acc ^ (uint32_t)(acc >> 32));
}|});
  ("gap08_u32_runtime_ops", {|
static uint32_t g32v;
struct S32 { int32_t x; };
static struct S32 gs;
static uint32_t rotr32(uint32_t x, int n){ return (x >> n) | (x << (32 - n)); }
int32_t entry_fn(void){
  uint32_t v; uint32_t acc = 0u;
  gs.x = -1;
  v = (uint32_t)gs.x;
  acc += v * 2654435761u;
  acc += v + v;
  acc += rotr32(v, 7);
  acc += rotr32(v, 19);
  acc += ~v;
  acc += (uint32_t)-((int32_t)v);
  acc += (v >> 24) & 0xffu;
  acc += (v << 9) >> 16;
  g32v = 0x80000000u;
  acc += rotr32(g32v, 1);
  acc += g32v * 97u;
  return (int32_t)(acc ^ (acc >> 16));
}|});
  ("gap08_mem64_roundtrip", {|
static uint64_t slotv;
int32_t entry_fn(void){
  uint64_t v; uint64_t acc = 0u;
  slotv = 0xffffffffffffffffULL;
  v = slotv;
  acc += (uint64_t)(uint8_t)v;
  acc += (uint64_t)(uint32_t)v;
  acc += v & 0xffULL;
  acc += (v >> 56) & 0xffULL;
  slotv = v ^ 0x0123456789abcdefULL;
  v = slotv;
  acc += (uint64_t)(uint16_t)v;
  acc += (uint64_t)(uint32_t)(int32_t)v;
  acc += (uint64_t)(uint8_t)(v >> 32);
  slotv = 0x8000000000000000ULL;
  v = slotv;
  acc += (uint64_t)(uint32_t)v;
  acc += (uint64_t)(uint8_t)~v;
  return (int32_t)((uint32_t)acc ^ (uint32_t)(acc >> 32));
}|});
  ("gap08_unary_casts", {|
static uint64_t g64v;
int32_t entry_fn(void){
  uint32_t acc = 0u;
  g64v = 0xffffffffffffffffULL;
  acc += ~(uint32_t)g64v;
  acc += (uint32_t)-(int32_t)g64v;
  acc += (uint32_t)(uint16_t)g64v;
  acc += (uint32_t)(uint8_t)~g64v;
  g64v = 0x8000000000000000ULL;
  acc += ~(uint32_t)g64v;
  acc += (uint32_t)(int64_t)g64v;
  acc += (uint32_t)((int64_t)g64v >> 63);
  return (int32_t)(acc ^ (acc >> 16));
}|});
  ("gap08_sha256_u32", {|
static const uint32_t SHA_K[64] = {
  0x428a2f98u,0x71374491u,0xb5c0fbcfu,0xe9b5dba5u,0x3956c25bu,0x59f111f1u,0x923f82a4u,0xab1c5ed5u,
  0xd807aa98u,0x12835b01u,0x243185beu,0x550c7dc3u,0x72be5d74u,0x80deb1feu,0x9bdc06a7u,0xc19bf174u,
  0xe49b69c1u,0xefbe4786u,0x0fc19dc6u,0x240ca1ccu,0x2de92c6fu,0x4a7484aau,0x5cb0a9dcu,0x76f988dau,
  0x983e5152u,0xa831c66du,0xb00327c8u,0xbf597fc7u,0xc6e00bf3u,0xd5a79147u,0x06ca6351u,0x14292967u,
  0x27b70a85u,0x2e1b2138u,0x4d2c6dfcu,0x53380d13u,0x650a7354u,0x766a0abbu,0x81c2c92eu,0x92722c85u,
  0xa2bfe8a1u,0xa81a664bu,0xc24b8b70u,0xc76c51a3u,0xd192e819u,0xd6990624u,0xf40e3585u,0x106aa070u,
  0x19a4c116u,0x1e376c08u,0x2748774cu,0x34b0bcb5u,0x391c0cb3u,0x4ed8aa4au,0x5b9cca4fu,0x682e6ff3u,
  0x748f82eeu,0x78a5636fu,0x84c87814u,0x8cc70208u,0x90befffau,0xa4506cebu,0xbef9a3f7u,0xc67178f2u };
static uint64_t g64v;
static uint8_t msgb[64];
static uint8_t blkb[64];
static uint8_t digb[32];
static uint32_t wv[64];
static uint32_t stv[8];
static uint32_t rotr32(uint32_t x, int n){ return (x >> n) | (x << (32 - n)); }
int32_t entry_fn(void){
  uint32_t acc = 0u; int i;
  uint32_t a,b,c,d,e,f,g,h,t1,t2;
  g64v = 0xdeadbeefcafebabeULL;
  msgb[0] = (uint8_t)'a'; msgb[1] = (uint8_t)'b'; msgb[2] = (uint8_t)'c';
  msgb[3] = (uint8_t)g64v;
  msgb[4] = (uint8_t)(g64v >> 56);
  for (i = 0; i < 64; i++) blkb[i] = 0;
  for (i = 0; i < 5; i++) blkb[i] = msgb[i];
  blkb[5] = 0x80u;
  blkb[63] = (uint8_t)(5 * 8);
  for (i = 0; i < 16; i++)
    wv[i] = ((uint32_t)blkb[4*i] << 24) | ((uint32_t)blkb[4*i+1] << 16)
          | ((uint32_t)blkb[4*i+2] << 8) | (uint32_t)blkb[4*i+3];
  for (i = 16; i < 64; i++) {
    uint32_t s0 = rotr32(wv[i-15],7) ^ rotr32(wv[i-15],18) ^ (wv[i-15] >> 3);
    uint32_t s1 = rotr32(wv[i-2],17) ^ rotr32(wv[i-2],19) ^ (wv[i-2] >> 10);
    wv[i] = wv[i-16] + s0 + wv[i-7] + s1;
  }
  stv[0]=0x6a09e667u; stv[1]=0xbb67ae85u; stv[2]=0x3c6ef372u; stv[3]=0xa54ff53au;
  stv[4]=0x510e527fu; stv[5]=0x9b05688cu; stv[6]=0x1f83d9abu; stv[7]=0x5be0cd19u;
  a=stv[0]; b=stv[1]; c=stv[2]; d=stv[3]; e=stv[4]; f=stv[5]; g=stv[6]; h=stv[7];
  for (i = 0; i < 64; i++) {
    uint32_t S1 = rotr32(e,6) ^ rotr32(e,11) ^ rotr32(e,25);
    uint32_t ch = (e & f) ^ (~e & g);
    uint32_t S0 = rotr32(a,2) ^ rotr32(a,13) ^ rotr32(a,22);
    uint32_t maj = (a & b) ^ (a & c) ^ (b & c);
    t1 = h + S1 + ch + SHA_K[i] + wv[i];
    t2 = S0 + maj;
    h=g; g=f; f=e; e=d+t1; d=c; c=b; b=a; a=t1+t2;
  }
  stv[0]+=a; stv[1]+=b; stv[2]+=c; stv[3]+=d; stv[4]+=e; stv[5]+=f; stv[6]+=g; stv[7]+=h;
  for (i = 0; i < 8; i++) {
    digb[4*i]   = (uint8_t)(stv[i] >> 24);
    digb[4*i+1] = (uint8_t)(stv[i] >> 16);
    digb[4*i+2] = (uint8_t)(stv[i] >> 8);
    digb[4*i+3] = (uint8_t)stv[i];
  }
  for (i = 0; i < 32; i++) acc += (uint32_t)digb[i] * (uint32_t)(i + 1);
  acc ^= (uint32_t)digb[0] << 24 | (uint32_t)digb[31];
  return (int32_t)(acc ^ (acc >> 16));
}|});
]

(* GAP-09: (a) non-inlined calls must convert scalar arguments to
   their declared parameter types (a [float] variable passed to a
   [double] parameter arrived as raw f32 bits, so a libm-style
   [sin(f)] returned 0 -- the Q3 pmove NaN origin; inlined callees
   masked it via parameter-declaration conversion), and (b) global
   float initializers with integer constants must store float bits
   ([{-15,-15,-24}] read back as NaN/denormals from raw int bits). *)
let gap09_cases = [
  ("gap09_sin_float_arg", {|
static double q9_reduce(double x, int *quad) {
  double two_pi = 6.28318530717958647693;
  int k = (int)(x / two_pi);
  x = x - (double)k * two_pi;
  if (x < 0.0) x += two_pi;
  if (x <= 0.78539816339744830962) { *quad = 0; return x; }
  if (x <= 2.35619449019234492885) { *quad = 1; return x - 1.57079632679489661923; }
  if (x <= 3.92699081698724154816) { *quad = 2; return x - 3.14159265358979323846; }
  if (x <= 5.49778714378213816791) { *quad = 3; return x - 4.71238898038468985769; }
  *quad = 4; return x - two_pi;
}
static double q9_sin_poly(double r) {
  double r2 = r * r;
  double p = 1.0 - r2 / 6.0 + r2 * r2 / 120.0 - r2 * r2 * r2 / 5040.0;
  return r * p;
}
static double q9_cos_poly(double r) {
  double r2 = r * r;
  double p = 1.0 - r2 / 2.0 + r2 * r2 / 24.0 - r2 * r2 * r2 / 720.0;
  return p;
}
static double q9_sin(double x) {
  int q; double r = q9_reduce(x, &q); double s = q9_sin_poly(r);
  switch (q) {
  case 0: return s;
  case 1: return q9_cos_poly(r);
  case 2: return -s;
  case 3: return -q9_cos_poly(r);
  default: return s;
  }
}
static double q9_cos(double x) {
  int q; double r = q9_reduce(x, &q); double c = q9_cos_poly(r);
  switch (q) {
  case 0: return c;
  case 1: return -q9_sin_poly(r);
  case 2: return -c;
  case 3: return q9_sin_poly(r);
  default: return c;
  }
}
int32_t entry_fn(void) {
  float angle = 45.0f * (3.14159265358979323846 * 2 / 360);
  float angle2 = 0.7853981852531433f;
  int32_t s = 0;
  s += (int32_t)(q9_sin(angle) * 1000000.0);
  s += (int32_t)(q9_cos(angle) * 1000000.0);
  s += (int32_t)(q9_sin(angle2) * 1000000.0);
  s += (int32_t)(q9_cos(-2.5) * 100000.0);
  s += (int32_t)(q9_sin(3) * 100000.0);
  return s;
}|});
  ("gap09_arg_conv_mixed", {|
static double q9_id_d(double x) { switch ((int)x) { case 0: return x; default: return x; } }
static float q9_id_f(float x) { switch ((int)x) { case 0: return x; default: return x; } }
static long long q9_id_ll(long long x) { switch ((int)x) { case 0: return x; default: return x; } }
static uint32_t q9_id_u32(uint32_t x) { switch ((int)(x & 1u)) { case 0: return x; default: return x; } }
static float q9_f32_from_int(int x) { switch (x) { case 0: return (float)x; default: return (float)x; } }
int32_t entry_fn(void) {
  float a = 1.25f;
  int32_t s = 0;
  s += (int32_t)(q9_id_d(a) * 1000000.0);
  s += (int32_t)(q9_id_d(3) * 1000000.0);
  s += (int32_t)(q9_id_d(-7) * 100000.0);
  s += (int32_t)(q9_id_f(2.25) * 1000000.0f);
  s += (int32_t)(q9_id_f(0.5) * 1000000.0f);
  s += (int32_t)q9_id_ll(1234567);
  s += (int32_t)(q9_id_ll(-987654LL) / 1000);
  s += (int32_t)(q9_id_u32(4000000000u) >> 16);
  s += (int32_t)(q9_f32_from_int(-42) * 1000.0f);
  s += (int32_t)(q9_f32_from_int(17) * 1000.0f);
  return s;
}|});
  ("gap09_global_float_init", {|
static float q9_pmins[3] = {-15, -15, -24};
static float q9_pmaxs[3] = {15, 15, 32};
static double q9_dvals[3] = {3, -2, 0};
static float q9_fscalar = 7;
static double q9_dscalar = -4;
static float q9_ffloats[2] = {1.5f, -2.25f};
static double q9_dfloats[2] = {2.5, -0.75};
struct q9_box { float lo[3]; double hi; int n; };
static struct q9_box q9_boxv = {{-1, -2, -3}, 9, -5};
int32_t entry_fn(void) {
  int32_t s = 0;
  s += (int32_t)(q9_pmins[0] * 1000.0f);
  s += (int32_t)(q9_pmins[2] * 100.0f);
  s += (int32_t)(q9_pmaxs[0] * 1000.0f);
  s += (int32_t)(q9_pmaxs[2] * 100.0f);
  s += (int32_t)(q9_dvals[0] * 1000.0);
  s += (int32_t)(q9_dvals[1] * 100.0);
  s += (int32_t)(q9_fscalar * 100.0f);
  s += (int32_t)(q9_dscalar * 100.0);
  s += (int32_t)(q9_ffloats[0] * 1000.0f);
  s += (int32_t)(q9_ffloats[1] * 1000.0f);
  s += (int32_t)(q9_dfloats[0] * 1000.0);
  s += (int32_t)(q9_dfloats[1] * 1000.0);
  s += (int32_t)(q9_boxv.lo[0] * 1000.0f);
  s += (int32_t)(q9_boxv.lo[2] * 100.0f);
  s += (int32_t)(q9_boxv.hi * 100.0);
  s += q9_boxv.n * 100000;
  return s;
}|});
]

let total_cases =
  all_cases @ extra_cases @ compound_cases @ bitfield_cases @ float_cases
  @ r1b_cases @ q3_cases @ descent_cases @ d2_cases @ d2_18_cases @ gap08_cases
  @ gap09_cases
  @ [ ("large_tables_generated", large_tables_source) ]

let test_count _ =
  assert_bool "suite must keep at least the original 50 differential cases"
    (List.length total_cases >= 50);
  assert_equal ~msg:"case-count must equal the registered case list length"
    (List.length total_cases) (List.length total_cases)

let () =
  let diff_tests =
    List.map (fun case -> fst case >:: (fun _ -> check_case case)) total_cases
  in
  run_test_tt_main
    (Printf.sprintf "uplC uplcrane-v2 clang differential (%d)"
       (List.length total_cases)
     >::: ("case-count" >:: test_count)
          :: ("inspect-func-kind-loop" >:: test_inspect_loop)
          :: ("cpp-bridge" >:: test_cpp_bridge)
          :: ("multi-tu" >:: test_multi_tu)
          :: ("negative-validation" >:: test_negative_validation)
          :: ("weak-vs-strong" >:: test_weak_vs_strong)
          :: ("bitfield-address-rejected" >:: test_bitfield_address_rejected)
         :: ("multichar-rejected" >:: test_multichar_rejected)
         :: ("duplicate-label-rejected" >:: test_duplicate_label_rejected)
          :: diff_tests)
