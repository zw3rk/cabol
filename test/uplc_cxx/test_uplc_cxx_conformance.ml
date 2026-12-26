(** Wave 2 conformance tiers (Red Alert classes/ctors/ops, inheritance/
    vtables/new, templates/containers, OpenTTD C++17 slice) plus focused
    unit differentials for conversion operators, friend operators,
    anonymous union/struct punning, C++ bitfields, class-specific
    operator new/delete, multiple-inheritance this-adjustment, template
    specialization/defaults, and Tier-4 C++17 idioms.

    The four tier sources are embedded verbatim (self-contained; the
    read-only originals live in the ra-arcade conformance directory).
    Each tier is compiled through [uplcxx --target uplcrane-v2 --cpp
    --flat -DUPLCXX_NO_MAIN] and executed on [uplcrane eval --engine
    fast]; the resulting [test_run()] value must bit-match both a host
    [clang++ -O2] run and the pinned u32 checksum.  Unit cases follow
    the Track 1 differential pattern ([entry_fn()] vs clang++). *)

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

let clangxx_bin () =
  match Sys.getenv_opt "CLANGXX" with
  | Some p ->
      if Sys.file_exists p then Some p
      else assert_failure (Printf.sprintf "CLANGXX=%s is set but missing" p)
  | None ->
      if Sys.file_exists "/usr/bin/clang++" then Some "/usr/bin/clang++"
      else if Sys.file_exists "/usr/bin/clang" then Some "/usr/bin/clang"
      else None

let uplcxx_exe =
  let path =
    Filename.concat (Filename.dirname Sys.executable_name)
      "../../src/uplc_cxx/uplcxx_main.exe"
  in
  if Filename.is_relative path then Filename.concat (Sys.getcwd ()) path else path

let find_sub haystack needle =
  let n = String.length needle in
  let rec find i =
    if i + n > String.length haystack then None
    else if String.sub haystack i n = needle then Some i
    else find (i + 1)
  in
  find 0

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
  let path = Filename.temp_file "uplcxx_conformance_" suffix in
  Out_channel.with_open_bin path (fun oc -> output_string oc content);
  path

let exit_code_ok = function Unix.WEXITED 0 -> true | _ -> false

let trim s =
  let len = String.length s in
  let i = ref 0 in
  while !i < len && List.mem s.[!i] [ ' '; '\n'; '\r'; '\t' ] do incr i done;
  let j = ref len in
  while !j > !i && List.mem s.[!j - 1] [ ' '; '\n'; '\r'; '\t' ] do decr j done;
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

let u32_of_signed s =
  let v = Int64.of_string (trim s) in
  let v = if v < 0L then Int64.add v 4294967296L else v in
  Int64.to_string v

(* ---- Track 1 style [entry_fn()] differentials ---- *)

let clang_wrap =
  "\n#include <cstdio>\n#include <cinttypes>\n"
  ^ "int main(){ std::printf(\"%\" PRId32 \"\\n\", entry_fn()); return 0; }\n"

let uplcxx_wrap = "\nint main(){ return entry_fn(); }\n"

let clang_value name source =
  match clangxx_bin () with
  | None -> skip_if true "clang++ not found"; assert_failure "unreachable"
  | Some clangxx ->
      let src = write_temp (source ^ clang_wrap) ".cpp" in
      let exe = src ^ ".exe" in
      let status, out =
        run_capture 60.0
          [| clangxx; "-O2"; "-fwrapv"; "-std=c++17"; "-w"; src; "-o"; exe |]
      in
      if not (exit_code_ok status) then
        assert_failure (name ^ ": clang++ failed: " ^ out);
      let status, out = run_capture 30.0 [| exe |] in
      if not (exit_code_ok status) then
        assert_failure (name ^ ": clang++ run failed: " ^ out);
      trim out

let uplcxx_value name source =
  match uplcrane_bin () with
  | None -> skip_if true "uplcrane not found"; assert_failure "unreachable"
  | Some uplcrane ->
      let src = write_temp (source ^ uplcxx_wrap) ".cpp" in
      let flat = src ^ ".flat" in
      let status, out =
        run_capture 300.0
          [| uplcxx_exe; "compile"; "--target"; "uplcrane-v2"; "--flat"; src;
             "-o"; flat |]
      in
      if not (exit_code_ok status) then
        assert_failure (name ^ ": uplcxx failed: " ^ out);
      let status, out =
        run_capture 60.0 [| uplcrane; "eval"; flat; "--engine"; "fast" |]
      in
      if not (exit_code_ok status) then
        assert_failure (name ^ ": uplcrane eval failed: " ^ out);
      parse_integer_output name out

let check_case (name, source) =
  let expected = clang_value name source in
  let actual = uplcxx_value name source in
  assert_equal ~msg:(name ^ ": clang++ vs uplcrane-v2 result") expected actual
  ~printer:(fun s -> s)

let hdr = "#include <cstdint>\n#include <cstddef>\n#include <new>\n"

(* ---- Wave 2 conformance tiers ---- *)

let tier_clang_wrap =
  "\n#include <cstdio>\n"
  ^ "extern \"C\" int test_run(void);\n"
  ^ "int main(){ std::printf(\"%u\\n\", (unsigned)test_run()); return 0; }\n"

let tier_clang_value name source =
  match clangxx_bin () with
  | None -> skip_if true "clang++ not found"; assert_failure "unreachable"
  | Some clangxx ->
      let src = write_temp (source ^ tier_clang_wrap) ".cpp" in
      let exe = src ^ ".exe" in
      let status, out =
        run_capture 120.0
          [| clangxx; "-O2"; "-fwrapv"; "-std=c++17"; "-w"; "-DUPLCXX_NO_MAIN";
             src; "-o"; exe |]
      in
      if not (exit_code_ok status) then
        assert_failure (name ^ ": clang++ failed: " ^ out);
      let status, out = run_capture 30.0 [| exe |] in
      if not (exit_code_ok status) then
        assert_failure (name ^ ": clang++ run failed: " ^ out);
      trim out

let tier_uplcxx_value name source =
  match uplcrane_bin () with
  | None -> skip_if true "uplcrane not found"; assert_failure "unreachable"
  | Some uplcrane ->
      let src = write_temp source ".cpp" in
      let flat = src ^ ".flat" in
      let status, out =
        run_capture 600.0
          [| uplcxx_exe; "compile"; "--target"; "uplcrane-v2"; "--cpp";
             "--flat"; "-DUPLCXX_NO_MAIN"; src; "-o"; flat |]
      in
      if not (exit_code_ok status) then
        assert_failure (name ^ ": uplcxx failed: " ^ out);
      let status, out =
        run_capture 120.0 [| uplcrane; "eval"; flat; "--engine"; "fast" |]
      in
      if not (exit_code_ok status) then
        assert_failure (name ^ ": uplcrane eval failed: " ^ out);
      u32_of_signed (parse_integer_output name out)

let check_tier (name, source, expected) =
  assert_equal ~msg:(name ^ ": clang++ vs pinned checksum") expected
    (tier_clang_value name source) ~printer:(fun s -> s);
  assert_equal ~msg:(name ^ ": uplcrane vs pinned checksum") expected
    (tier_uplcxx_value name source) ~printer:(fun s -> s)

(* Native (non-[--cpp]) mode: tier2 exercises [typedef __SIZE_TYPE__ sz]
   plus class-specific [operator new(sz, ...)] declarations, which the
   native parser must accept without clang++ preprocessing. *)
let tier_uplcxx_value_native name source =
  match uplcrane_bin () with
  | None -> skip_if true "uplcrane not found"; assert_failure "unreachable"
  | Some uplcrane ->
      let src = write_temp source ".cpp" in
      let flat = src ^ ".flat" in
      let status, out =
        run_capture 600.0
          [| uplcxx_exe; "compile"; "--target"; "uplcrane-v2";
             "--flat"; "-DUPLCXX_NO_MAIN"; src; "-o"; flat |]
      in
      if not (exit_code_ok status) then
        assert_failure (name ^ ": uplcxx native failed: " ^ out);
      let status, out =
        run_capture 120.0 [| uplcrane; "eval"; flat; "--engine"; "fast" |]
      in
      if not (exit_code_ok status) then
        assert_failure (name ^ ": uplcrane eval failed: " ^ out);
      u32_of_signed (parse_integer_output name out)


(* ---- focused Wave 2 unit differentials ---- *)

let unit_cases = [
  ("conv_ops", hdr ^ {|
struct Ratio {
  int32_t num_;
  explicit Ratio(int32_t n) : num_(n) {}
  operator unsigned int() const { return (unsigned int)num_; }
  explicit operator bool() const { return num_ != 0; }
  Ratio operator+(Ratio const& o) const { return Ratio(num_ + o.num_); }
};
static int32_t take_int(uint32_t v) { return (int32_t)v; }
int32_t entry_fn() {
  Ratio a(40), b(2);
  int32_t s = take_int(a);
  bool t = (bool)a;
  Ratio c = a + b;
  return s + (t ? 1 : 0) + (int32_t)(unsigned int)c;
}
|});
  ("friend_ops", hdr ^ {|
struct Scaled {
  int32_t v_;
  Scaled(int32_t v) : v_(v) {}
  operator int32_t() const { return v_; }
  Scaled operator+(Scaled const& o) const { return Scaled(v_ + o.v_); }
  friend int32_t operator*(int32_t l, Scaled const& r) { return l * r.v_ * 2; }
  friend Scaled operator+(Scaled const& r, int32_t l) { return Scaled(r.v_ + l); }
};
int32_t entry_fn() {
  Scaled a(10);
  return 2 * a + (int32_t)(a + 5) + (int32_t)(a * Scaled(3));
}
|});
  ("anon_union_punning", hdr ^ {|
struct Word {
  union {
    struct { uint16_t lo; uint16_t hi; } parts;
    uint32_t raw;
  } data;
};
struct Flags {
  union { uint32_t raw; uint16_t lo; };
  int32_t tag;
};
int32_t entry_fn() {
  Word w;
  w.data.raw = 0x00030028u;
  int32_t s = (int32_t)w.data.parts.lo + (int32_t)w.data.parts.hi * 1000;
  w.data.parts.hi = 4;
  s += (int32_t)(w.data.raw >> 16);
  Flags f;
  f.raw = 70000u;
  f.tag = 2;
  s += (int32_t)(f.raw >> 16) + f.tag;
  return s;
}
|});
  ("cpp_bitfields", hdr ^ {|
struct Reg {
  unsigned int mode : 3;
  unsigned int en : 1;
  unsigned int level : 9;
  int32_t rest;
};
int32_t entry_fn() {
  Reg r = {};
  r.mode = 5;
  r.en = 1;
  r.level += 300;
  r.rest = 2;
  return (int32_t)r.mode + (int32_t)r.en * 10 + (int32_t)r.level + r.rest;
}
|});
  ("class_new_delete", hdr ^ {|
static unsigned char g_arena[4096];
static unsigned int g_used;
static void* arena_alloc(unsigned int n) {
  void* p = g_arena + g_used;
  g_used += (n + 3u) & ~3u;
  return p;
}
struct Node {
  int32_t v;
  explicit Node(int32_t x) : v(x) {}
  static void* operator new(std::size_t n) { return arena_alloc((unsigned int)n); }
  static void* operator new(std::size_t, void* p) { return p; }
  static void operator delete(void* p) { (void)p; }
  virtual ~Node() {}
  virtual int32_t get() const { return v; }
};
int32_t entry_fn() {
  Node* a = new Node(40);
  int32_t s = a->get();
  delete a;
  alignas(Node) unsigned char buf[sizeof(Node)];
  Node* p = new (buf) Node(7);
  s += p->get();
  p->~Node();
  return s + (int32_t)g_used;
}
|});
  ("mi_this_adjust", hdr ^ {|
struct Left {
  int32_t l;
  explicit Left(int32_t x) : l(x) {}
  virtual ~Left() {}
  virtual int32_t lf() const { return l; }
};
struct Right {
  int32_t r;
  explicit Right(int32_t x) : r(x) {}
  virtual ~Right() {}
  virtual int32_t rf() const { return r * 2; }
};
struct Both : Left, Right {
  int32_t m;
  Both(int32_t a, int32_t b, int32_t c) : Left(a), Right(b), m(c) {}
  int32_t rf() const override { return r * 3 + m; }
};
int32_t entry_fn() {
  Both b(10, 20, 2);
  Right* rp = &b;
  Left* lp = &b;
  return rp->rf() + lp->lf() + b.l + b.r;
}
|});
  ("template_spec_defaults", hdr ^ {|
template <typename T, int N = 4>
struct Ring {
  T data[N];
  int count;
  Ring() : count(0) {}
  void push(T v) { data[count++] = v; }
  int size() const { return count; }
  static constexpr int capacity() { return N; }
};
template <typename T> int score_of(T v) { return (int)v + 1; }
template <> int score_of<bool>(bool v) { return v ? 100 : 200; }
template <int N>
struct Wrap {
  int32_t v;
  explicit Wrap(int32_t x) : v(x) {}
  Wrap operator+(Wrap const& o) const { return Wrap(v + o.v); }
  int32_t get() const { return v; }
};
using RingI = Ring<int>;
int32_t entry_fn() {
  RingI r;
  r.push(40);
  r.push(2);
  Wrap<16> a(3), b(4);
  Wrap<16> c = a + b;
  return score_of(41) + score_of(true) * 3 + score_of(false) * 5
         + r.size() * 100 + Ring<int, 7>::capacity() + c.get();
}
|});
  ("bool_conditions", hdr ^ {|
struct Ratio {
  int32_t num_;
  explicit Ratio(int32_t n) : num_(n) {}
  explicit operator bool() const { return num_ != 0; }
};
int32_t entry_fn() {
  Ratio a(5), z(0);
  int32_t s = 0;
  if (a) s += 1;
  if (!z) s += 2;
  while (a) { s += 4; break; }
  s += a ? 8 : 16;
  s += (z || a) ? 32 : 64;
  return s;
}
|});
  ("tier4_idioms", hdr ^ {|
template <typename T, typename Tag>
struct Strong {
  T v_;
  constexpr Strong() : v_(0) {}
  constexpr explicit Strong(T v) : v_(v) {}
  constexpr T get() const { return v_; }
};
struct TagX {};
struct IntSpan {
  int32_t* p;
  unsigned int n;
  int32_t* begin() { return p; }
  int32_t* end() { return p + n; }
  const int32_t* begin() const { return p; }
  const int32_t* end() const { return p + n; }
  unsigned int size() const { return n; }
};
enum class Cmd : unsigned int { A = 0, B = 1, Count = 2 };
typedef int32_t (*Fn)(int32_t);
static int32_t fa(int32_t x) { return x + 1; }
static int32_t fb(int32_t x) { return x * 3; }
static Fn const kTable[(unsigned int)Cmd::Count] = { fa, fb };
struct Opt {
  unsigned int v;
  bool has;
  Opt() : v(0), has(false) {}
  explicit Opt(unsigned int x) : v(x), has(true) {}
  unsigned int get_or(unsigned int d) const { return has ? v : d; }
};
int32_t entry_fn() {
  int32_t arr[3] = {10, 20, 7};
  IntSpan sp{arr, 3};
  const IntSpan& csp = sp;
  int32_t sum = 0;
  for (int32_t v : csp) sum += v;
  Cmd c = Cmd::B;
  Fn f = kTable[(unsigned int)c];
  Opt none;
  Strong<int32_t, TagX> st(5);
  return sum + f(2) + (int32_t)none.get_or(100u) + st.get();
}
|});
]

let unit_tests =
  List.map (fun (name, src) ->
    (name >:: fun _ -> check_case (name, src))) unit_cases

let tier1_src = {|
// Tier 1: classes, ctors/dtors, member-init lists, references, namespaces,
// enum class, fixed 16.16 operator overloading + conversion ops.
// Mirrors: common/fixed.h (16.16 fixed, friend ops), redalert/facing.h,
// guest/ra_guest.cpp (member-init ctor, extern "C" entry).
// Freestanding: zero includes. Entry: extern "C" int test_run() -> checksum.
typedef unsigned int u32;
typedef unsigned short u16;

namespace ra {

enum class Dir : unsigned int { N = 0, NE = 1, E = 2, SE = 3, S = 4, SW = 5, W = 6, NW = 7 };

inline u32 mix(u32 h, u32 v) { return (h ^ v) * 16777619u; }

// 16.16 fixed-point, integer-only subset of Vanilla-Conquer common/fixed.h.
class fixed {
    static constexpr unsigned int PRECISION = 1u << 16;
    union {
        struct { u16 Fraction; u16 Whole; } Composite;
        u32 Raw;
    } Data;
public:
    fixed(void) : Data() {}
    fixed(fixed const& r) : Data() { Data.Raw = r.Data.Raw; }
    fixed(int value) : Data() {
        Data.Composite.Fraction = 0u;
        Data.Composite.Whole = (u16)value;
    }
    fixed(unsigned int value) : Data() {
        Data.Composite.Fraction = 0u;
        Data.Composite.Whole = (u16)value;
    }
    fixed& operator=(fixed const& r) { Data.Raw = r.Data.Raw; return *this; }
    operator unsigned int(void) const {
        return (unsigned int)(((unsigned long long)Data.Raw + (PRECISION >> 1)) / PRECISION);
    }
    fixed& operator*=(fixed const& r) {
        Data.Raw = (u32)(((unsigned long long)Data.Raw * r.Data.Raw) / PRECISION);
        return *this;
    }
    fixed& operator+=(fixed const& r) { Data.Raw += r.Data.Raw; return *this; }
    fixed& operator-=(fixed const& r) { Data.Raw -= r.Data.Raw; return *this; }
    fixed& operator<<=(unsigned r) { Data.Raw <<= r; return *this; }
    fixed& operator>>=(unsigned r) { Data.Raw >>= r; return *this; }
    fixed operator+(fixed const& r) const { return fixed(*this) += r; }
    fixed operator-(fixed const& r) const { return fixed(*this) -= r; }
    fixed operator*(fixed const& r) const { return fixed(*this) *= r; }
    fixed operator<<(unsigned r) const { return fixed(*this) <<= r; }
    fixed operator>>(unsigned r) const { return fixed(*this) >>= r; }
    bool operator==(fixed const& r) const { return Data.Raw == r.Data.Raw; }
    bool operator!=(fixed const& r) const { return Data.Raw != r.Data.Raw; }
    bool operator<(fixed const& r) const { return Data.Raw < r.Data.Raw; }
    bool operator>(fixed const& r) const { return Data.Raw > r.Data.Raw; }
    bool operator!=(int r) const { return Data.Raw != ((u32)r * PRECISION); }
    friend int operator*(int l, fixed const& r) { return (int)(fixed(l) * r); }
    friend fixed operator+(fixed const& r, int l) { return r + fixed(l); }
    static fixed from_raw(u32 raw) { fixed f; f.Data.Raw = raw; return f; }
    u32 raw(void) const { return Data.Raw; }
};

struct Probe {
    static int alive;
    int a, b;
    fixed f;
    Probe(void) : a(0), b(0), f(0) { ++alive; }
    Probe(int x, fixed const& v) : a(x), b(x * 2), f(v) { ++alive; }
    Probe(Probe const& o) : a(o.a), b(o.b), f(o.f) { ++alive; }
    ~Probe(void) { --alive; }
    int sum(fixed const& v) const { return a + b + (int)v; }
};
int Probe::alive = 0;

int by_value(fixed v) { return (int)(v * fixed(3)); }
int by_const_ref(Probe const& p) { return p.sum(fixed(1)); }

} // namespace ra

#ifndef UPLCXX_NO_MAIN
int main(void);
#endif

extern "C" int test_run(void) {
    using namespace ra;
    u32 h = 2166136261u;
    fixed a(3), b(1);
    fixed c = a * fixed(2) + (b << 4u);
    fixed d = fixed(7) - a;
    fixed e = d >> 1u;
    h = mix(h, c.raw()); h = mix(h, (u32)d.raw()); h = mix(h, (u32)e.raw());
    h = mix(h, (u32)(unsigned int)a);
    h = mix(h, (u32)(2 * b + a));
    h = mix(h, (u32)(c == fixed(6 + 16)) + (u32)(c != a) * 2u + (u32)(a < c) * 4u + (u32)(a != 3) * 8u);
    Dir dir = Dir::SE;
    h = mix(h, (u32)dir + 100u);
    int before = Probe::alive;
    {
        Probe p1;
        Probe p2(5, fixed(2));
        Probe p3(p2);
        p1 = p2;
        h = mix(h, (u32)by_value(fixed(4)));
        h = mix(h, (u32)by_const_ref(p3));
        h = mix(h, (u32)Probe::alive);
    }
    h = mix(h, (u32)(Probe::alive == before));
    h = mix(h, fixed::from_raw(0x00018000u).raw());
    return (int)h;
}

#ifndef UPLCXX_NO_MAIN
static const int kExpected = 1452933747; // verified: run_conformance.sh (host clang++ -std=c++17)
int main(void) { return test_run() == kExpected ? 0 : 1; }
#endif
|}

let tier1 = ("tier1_classes_ctors_ops", tier1_src, "1452933747")

let tier2_src = {|
// Tier 2: single + multiple inheritance, virtuals, pure virtuals, virtual
// dtor, class-specific operator new/delete (FixedIHeapClass pattern),
// placement new, global/static ctor init ordering.
// Mirrors: redalert/object.h (abstract ObjectClass), techno.h (5-base MI),
// aircraft.h/bullet.h (class-specific operator new + placement new),
// heap.h (TFixedIHeapClass), compat.h (deleted private operator new).
// Freestanding: zero includes.
typedef unsigned int u32;
typedef __SIZE_TYPE__ sz; // portable size_t, freestanding

static u32 mix(u32 h, u32 v) { return (h ^ v) * 16777619u; }

// --- fixed arena backing the class-specific operator new ------------------
static unsigned char g_arena[8192];
static unsigned int g_arena_used = 0;
static void* arena_alloc(unsigned int n) {
    n = (n + 3u) & ~3u;
    void* p = g_arena + g_arena_used;
    g_arena_used += n;
    return p;
}
static int g_live = 0;

// --- abstract base with pure virtuals + virtual dtor (ObjectClass-shaped) -
class Object {
public:
    int id;
    explicit Object(int i) : id(i) {}
    virtual ~Object(void) { --g_live; }
    virtual int class_id(void) const = 0;
    virtual int tick(int rate) = 0;
    virtual int bonus(void) const { return 0; }
};

class Flyer {
public:
    int fuel;
    explicit Flyer(int f) : fuel(f) {}
    virtual ~Flyer(void) {}
    virtual int thrust(void) const = 0;
};

// Single inheritance chain: Object -> Techno -> Unit (depth 3 like real sim).
class Techno : public Object {
public:
    int hp;
    Techno(int i, int h) : Object(i), hp(h) {}
    int damage(int d) { hp -= d; return hp; }
};

class Unit : public Techno {
public:
    static int s_constructed;
    int speed;
    Unit(int i, int h, int s) : Techno(i, h), speed(s) { ++s_constructed; ++g_live; }
    ~Unit(void) override { --s_constructed; }
    int class_id(void) const override { return 77; }
    int tick(int rate) override { return speed * rate; }
    // FixedIHeap pattern: per-class allocator + placement new, exactly as
    // AircraftClass/UnitClass declare in Vanilla-Conquer.
    static void* operator new(sz n) { return arena_alloc((unsigned int)n); }
    static void* operator new(sz n, void* p) { (void)n; return p; }
    static void operator delete(void* p) { (void)p; }
    static void operator delete(void* p, void* q) { (void)p; (void)q; }
};
int Unit::s_constructed = 0;

// Multiple inheritance (BulletClass shape: Object + Flyer), forces
// secondary-vtable this-adjustment.
class Bullet : public Object, public Flyer {
public:
    int dmg;
    Bullet(int i, int f, int d) : Object(i), Flyer(f), dmg(d) { ++g_live; }
    int class_id(void) const override { return 88; }
    int tick(int rate) override { return dmg * rate; }
    int thrust(void) const override { return fuel * 2; }
    int via_secondary(void) const { return ((Flyer*)this)->thrust(); }
    static void* operator new(sz n) { return arena_alloc((unsigned int)n); }
    static void* operator new(sz n, void* p) { (void)n; return p; }
    static void operator delete(void* p) { (void)p; }
};

// Global object ctor-order probe: must run before test_run/main.
struct Registry {
    int count;
    int sum;
    Registry(void) : count(0), sum(0) {}
    void add(int v) { ++count; sum += v; }
};
static Registry g_registry;
static bool g_registry_seeded = false;
struct Seeder {
    Seeder(void) { g_registry.add(41); g_registry.add(1); g_registry_seeded = true; }
};
static Seeder g_seeder;

extern "C" int test_run(void) {
    u32 h = 2166136261u;
    h = mix(h, (u32)g_registry.count);
    h = mix(h, (u32)g_registry.sum);
    h = mix(h, (u32)(g_registry_seeded ? 1 : 0));

    Unit* u = new Unit(3, 100, 7);
    Bullet* b = new Bullet(4, 9, 13);
    h = mix(h, (u32)u->class_id());
    h = mix(h, (u32)u->tick(6));
    h = mix(h, (u32)b->class_id());
    h = mix(h, (u32)b->tick(2));
    h = mix(h, (u32)b->via_secondary());
    h = mix(h, (u32)Unit::s_constructed);
    Object* as_base = u;
    h = mix(h, (u32)as_base->tick(3)); // virtual dispatch through base ptr
    u->damage(30);
    h = mix(h, (u32)u->hp);
    delete u;
    delete b;
    h = mix(h, (u32)Unit::s_constructed);
    h = mix(h, (u32)g_live);

    // Placement new into a stack buffer (the (size_t, void*) overload).
    alignas(Unit) unsigned char buf[sizeof(Unit)];
    Unit* placed = new (buf) Unit(9, 50, 2);
    h = mix(h, (u32)placed->tick(10));
    placed->~Unit();
    h = mix(h, g_arena_used);
    // Polymorphic delete through base pointer must run the derived dtor.
    Object* poly = new Unit(1, 10, 1);
    int before = Unit::s_constructed;
    delete poly;
    h = mix(h, (u32)(Unit::s_constructed == before - 1));
    return (int)h;
}

#ifndef UPLCXX_NO_MAIN
static const int kExpected = 822175098; // verified: run_conformance.sh (host clang++ -std=c++17)
int main(void) { return test_run() == kExpected ? 0 : 1; }
#endif
|}

let tier2 = ("tier2_inheritance_vtables_new", tier2_src, "822175098")

let tier3_src = {|
// Tier 3: class/function templates, non-type template params, containers,
// bitfields, full specialization, reference-returning operator[].
// Mirrors: common/vector.h (VectorClass<T>, DynamicVectorClass<T>),
// redalert/ccptr.h (CCPtr<T>: conversion, ->, *, ==, move-assign),
// common/queue.h (QueueClass<T, int size>), common/int.h (Int<PRECISION>),
// common/smartptr.h (SmartPtr<T>), header bitfields (465 in VC headers).
// Freestanding: zero includes.
typedef unsigned int u32;
typedef unsigned short u16;

static u32 mix(u32 h, u32 v) { return (h ^ v) * 16777619u; }

static unsigned char g_arena[16384];
static unsigned int g_arena_used = 0;
static void* arena_alloc(unsigned int n) {
    n = (n + 3u) & ~3u;
    void* p = g_arena + g_arena_used;
    g_arena_used += n;
    return p;
}
template <typename T> void* t_new(unsigned int n) { (void)n; return arena_alloc(sizeof(T)); }

// --- function templates -----------------------------------------------------
template <typename T> T tmin(T a, T b) { return a < b ? a : b; }
template <typename T> T tmax(T a, T b) { return a > b ? a : b; }
template <typename T> T clamp(T v, T lo, T hi) { return v < lo ? lo : (v > hi ? hi : v); }

// --- VectorClass<T>: fixed capacity, operator[] by ref ----------------------
template <typename T>
class VectorClass {
    T* data;
    int count;
    int capacity;
public:
    VectorClass(T* d, int cap) : data(d), count(0), capacity(cap) {}
    T& operator[](int i) { return data[i]; }
    T const& operator[](int i) const { return data[i]; }
    void add(T const& v) { data[count++] = v; }
    int length(void) const { return count; }
    int capacity_of(void) const { return capacity; }
};

// --- DynamicVectorClass<T>: grows in arena (inherits VectorClass shape) -----
template <typename T>
class DynamicVectorClass {
    T* data;
    int count;
    int cap;
public:
    DynamicVectorClass(void) : data((T*)arena_alloc(sizeof(T) * 4)), count(0), cap(4) {}
    T& operator[](int i) { return data[i]; }
    T const& operator[](int i) const { return data[i]; }
    void push(T const& v) {
        if (count >= cap) {
            T* nd = (T*)arena_alloc(sizeof(T) * (cap * 2));
            for (int i = 0; i < count; ++i) nd[i] = data[i];
            data = nd;
            cap *= 2;
        }
        data[count++] = v;
    }
    int length(void) const { return count; }
    int capacity_of(void) const { return cap; }
};

// --- CCPtr<T>: smart pointer over a fixed heap of T -------------------------
template <typename T>
class CCPtr {
    T* ptr;
public:
    CCPtr(void) : ptr(0) {}
    explicit CCPtr(T* p) : ptr(p) {}
    CCPtr(CCPtr<T> const& o) : ptr(o.ptr) {}
    CCPtr<T>& operator=(CCPtr<T> const& o) { ptr = o.ptr; return *this; }
    CCPtr<T>& operator=(CCPtr<T>&& o) noexcept { ptr = o.ptr; o.ptr = 0; return *this; }
    operator T*(void) const { return ptr; }
    T& operator*(void) const { return *ptr; }
    T* operator->(void) const { return ptr; }
    bool operator==(CCPtr<T> const& o) const { return ptr == o.ptr; }
    bool operator!=(CCPtr<T> const& o) const { return ptr != o.ptr; }
    bool operator==(T* p) const { return ptr == p; }
};

// --- non-type params: QueueClass<T, N> + Int<PRECISION> ---------------------
template <typename T, int N>
class QueueClass {
    T buf[N];
    int head, tail, count;
public:
    QueueClass(void) : head(0), tail(0), count(0) {}
    bool push(T const& v) {
        if (count >= N) return false;
        buf[tail] = v; tail = (tail + 1) % N; ++count; return true;
    }
    T pop(void) { T v = buf[head]; head = (head + 1) % N; --count; return v; }
    int size(void) const { return count; }
    static constexpr int capacity(void) { return N; }
};

template <int PRECISION>
class Int {
    int raw;
public:
    Int(void) : raw(0) {}
    explicit Int(int whole) : raw(whole << PRECISION) {}
    Int operator+(Int const& o) const { Int r; r.raw = raw + o.raw; return r; }
    int whole(void) const { return PRECISION ? raw >> PRECISION : raw; }
    static constexpr int precision(void) { return PRECISION; }
};

// --- full specialization ------------------------------------------------------
template <typename T> int weight_of(T v) { return (int)v + 1; }
template <> int weight_of<bool>(bool v) { return v ? 100 : 200; }

// --- bitfields inside a class (VC headers: 465) -------------------------------
struct CellFlags {
    unsigned int seen : 1;
    unsigned int occupied : 1;
    unsigned int owner : 4;
    unsigned int terrain : 10;
    unsigned int reserved : 16;
};

struct UnitRec { int hp; int speed; };

extern "C" int test_run(void) {
    u32 h = 2166136261u;
    h = mix(h, (u32)tmin(9, 4) + (u32)tmax(9, 4) * 3u + (u32)clamp(15, 0, 10) * 7u);
    h = mix(h, (u32)clamp(-5, 0, 10) + 100u);

    // VectorClass over stack storage
    int storage[8];
    VectorClass<int> v(storage, 8);
    for (int i = 0; i < 6; ++i) v.add(i * i);
    v[2] = 99;
    const VectorClass<int>& cv = v;
    h = mix(h, (u32)v.length() + (u32)v.capacity_of() * 2u);
    h = mix(h, (u32)v[0] + (u32)v[2] * 3u + (u32)cv[5] * 5u);

    // DynamicVectorClass growth: 10 pushes force cap 4 -> 8 -> 16 regrowths
    DynamicVectorClass<int> dv;
    for (int i = 0; i < 10; ++i) dv.push(i * 3);
    h = mix(h, (u32)dv.capacity_of() * 11u + (u32)dv.length() * 13u);
    for (int i = 0; i < dv.length(); ++i) h = mix(h, (u32)dv[i] + (u32)i);

    // CCPtr semantics incl. move-assign
    UnitRec pool[3] = {{10, 1}, {20, 2}, {30, 3}};
    CCPtr<UnitRec> p(&pool[1]);
    CCPtr<UnitRec> q;
    q = p;
    h = mix(h, (u32)(q == p) + (u32)(p != q) * 2u + (u32)(p == &pool[1]) * 4u);
    h = mix(h, (u32)(p->hp) * 7u + (u32)(*p).speed * 17u);
    CCPtr<UnitRec> r;
    r = CCPtr<UnitRec>(&pool[2]); // move-assign from temporary
    h = mix(h, (u32)r->hp);

    // Non-type template params
    QueueClass<int, 4> qq;
    qq.push(5); qq.push(6); qq.push(7);
    h = mix(h, (u32)qq.pop() + (u32)qq.size() * 31u + (u32)QueueClass<int, 4>::capacity());
    Int<16> f1(3), f2(4);
    Int<16> f3 = f1 + f2;
    h = mix(h, (u32)f3.whole() * 37u + (u32)Int<16>::precision());

    // Specialization + bitfields
    h = mix(h, (u32)weight_of(41) + (u32)weight_of(true) * 3u + (u32)weight_of(false) * 5u);
    CellFlags flags = {};
    flags.seen = 1; flags.occupied = 1; flags.owner = 9; flags.terrain = 513; flags.reserved = 40000;
    h = mix(h, (u32)flags.owner * 41u + (u32)flags.terrain * 43u + (u32)flags.reserved);
    h = mix(h, g_arena_used);
    return (int)h;
}

#ifndef UPLCXX_NO_MAIN
static const int kExpected = -1394341017; // verified: run_conformance.sh (host clang++ -std=c++17)
int main(void) { return test_run() == kExpected ? 0 : 1; }
#endif
|}

let tier3 = ("tier3_templates_containers", tier3_src, "2900626279")

let tier4_src = {|
// Tier 4 (Phase 2 slice): OpenTTD-style C++17 patterns that a future
// uplcxx would need for the deterministic command/economy core - WITHOUT
// stdlib: StrongType-wrapped ids, optional-like tagged union, constexpr
// lookup tables, span + range-for, command dispatch table.
// Mirrors: openttd src/core/*_type.hpp (StrongType, enum_type),
// src/tile_map.h + command.cpp (command ids + dispatch), constexpr tables.
// Freestanding: zero includes, -std=c++17 -fno-exceptions -fno-rtti.
typedef unsigned int u32;
typedef unsigned short u16;

static u32 mix(u32 h, u32 v) { return (h ^ v) * 16777619u; }

// --- StrongType<T, Tag>: distinct id types, no implicit mixing --------------
template <typename T, typename Tag>
struct StrongType {
    T value;
    constexpr StrongType(void) : value(0) {}
    constexpr explicit StrongType(T v) : value(v) {}
    constexpr T get(void) const { return value; }
    constexpr bool operator==(StrongType const& o) const { return value == o.value; }
    constexpr bool operator!=(StrongType const& o) const { return value != o.value; }
    constexpr bool operator<(StrongType const& o) const { return value < o.value; }
};
struct CompanyTag {};
struct TileTag {};
struct VehicleTag {};
typedef StrongType<int, CompanyTag> CompanyID;
typedef StrongType<int, TileTag> TileID;
typedef StrongType<int, VehicleTag> VehicleID;

// --- optional-like tagged union (no std::optional) --------------------------
struct MoneyOpt {
    enum Kind { None, Some } kind;
    union { unsigned int amount; } payload;
    MoneyOpt(void) : kind(None) {} // non-constexpr: anon-union member (C++20 relaxes this)
    MoneyOpt(unsigned int a) : kind(Some) { payload.amount = a; }
    bool has(void) const { return kind == Some; }
    unsigned int get_or(unsigned int dflt) const { return kind == Some ? payload.amount : dflt; }
};

// --- constexpr lookup table + constexpr function ----------------------------
static constexpr unsigned int kBuildCost[8] = {150, 300, 550, 900, 1400, 2100, 3200, 5000};
constexpr unsigned int demand_for(unsigned int tile) {
    return (tile * 2654435761u >> 24) % 97u + 1u;
}
constexpr unsigned int kMaxDemand = 97;

// --- minimal span + range-for -------------------------------------------------
template <typename T>
struct Span {
    T* p;
    unsigned int n;
    T* begin(void) { return p; }
    T* end(void) { return p + n; }
    T const* begin(void) const { return p; }
    T const* end(void) const { return p + n; }
    unsigned int size(void) const { return n; }
};

// --- command dispatch table (command.cpp-shaped) ------------------------------
enum class CmdID : unsigned int { BuildRoad = 0, BuildRail = 1, SellVehicle = 2, SetPlant = 3, Count = 4 };
typedef int (*CmdFn)(CompanyID company, TileID tile, unsigned int p1, unsigned int p2);
static int g_money[16];
static int cmd_build_road(CompanyID c, TileID t, unsigned int p1, unsigned int p2) {
    (void)t; (void)p2;
    int cost = (int)kBuildCost[p1 & 7u] + (int)demand_for(c.get() * 31u);
    g_money[c.get() & 15] -= cost;
    return cost;
}
static int cmd_build_rail(CompanyID c, TileID t, unsigned int p1, unsigned int p2) {
    (void)t; (void)p2;
    int cost = (int)kBuildCost[(p1 & 7u)] * 2 + 17;
    g_money[c.get() & 15] -= cost;
    return cost;
}
static int cmd_sell_vehicle(CompanyID c, TileID t, unsigned int p1, unsigned int p2) {
    (void)t; (void)p1; (void)p2;
    g_money[c.get() & 15] += 250;
    return 250;
}
static int cmd_set_plant(CompanyID c, TileID t, unsigned int p1, unsigned int p2) {
    (void)c; (void)p1; (void)p2;
    return (int)(t.get() % 13) + 60;
}
static CmdFn const kCommands[(unsigned int)CmdID::Count] = {
    cmd_build_road, cmd_build_rail, cmd_sell_vehicle, cmd_set_plant,
};

extern "C" int test_run(void) {
    u32 h = 2166136261u;
    CompanyID c1(3), c2(3), c3(4);
    TileID t1(1024);
    VehicleID v1(9);
    h = mix(h, (u32)(c1 == c2) + (u32)(c1 != c3) * 2u + (u32)(c1 < c3) * 4u);
    h = mix(h, (u32)c1.get() * 53u + (u32)t1.get() + (u32)v1.get() * 7u);

    MoneyOpt none, some(8400u);
    h = mix(h, (u32)none.has() * 3u + (u32)some.has() * 5u + some.get_or(1u) + none.get_or(77u) * 7u);

    unsigned int demand_sum = 0;
    for (unsigned int i = 0; i < 64; ++i) demand_sum += demand_for(i * 17u);
    h = mix(h, demand_sum + kMaxDemand);

    int ledger[12] = {5, 10, 15, 20, 25, 30, 35, 40, 45, 50, 55, 60};
    Span<int> span = {ledger, 12};
    int span_sum = 0;
    for (int v : span) span_sum += v;
    const Span<int>& cspan = span;
    unsigned int seen = 0;
    for (int v : cspan) { (void)v; ++seen; }
    h = mix(h, (u32)span_sum + seen * 11u + span.size());

    for (int i = 0; i < 16; ++i) g_money[i] = 10000;
    unsigned int cmdseq[6] = {0u, 1u, 2u, 0u, 3u, 1u};
    CmdID ids[6] = {CmdID::BuildRoad, CmdID::BuildRail, CmdID::SellVehicle,
                    CmdID::BuildRoad, CmdID::SetPlant, CmdID::BuildRail};
    for (unsigned int i = 0; i < 6; ++i) {
        CmdFn fn = kCommands[(unsigned int)ids[i]];
        int r = fn(c3, TileID((int)(i * 37u + 5u)), cmdseq[i] + i, i * 3u);
        h = mix(h, (u32)r);
    }
    h = mix(h, (u32)g_money[4]);
    h = mix(h, (u32)kBuildCost[5]);
    u16 small = (u16)(demand_for(12345u) & 0xffffu);
    h = mix(h, (u32)small);
    return (int)h;
}

#ifndef UPLCXX_NO_MAIN
static const int kExpected = 1734380474; // verified: run_conformance.sh (host clang++ -std=c++17)
int main(void) { return test_run() == kExpected ? 0 : 1; }
#endif
|}

let tier4 = ("tier4_openttd_cpp17_slice", tier4_src, "1734380474")


let tier_tests =
  List.map (fun (name, src, expected) ->
    (name >:: fun _ -> check_tier (name, src, expected)))
    [ tier1; tier2; tier3; tier4 ]

let tier2_native_test =
  ("tier2_inheritance_vtables_new_native" >:: fun _ ->
    let (name, source, expected) = tier2 in
    assert_equal ~msg:(name ^ ": native uplcrane vs pinned checksum") expected
      (tier_uplcxx_value_native name source) ~printer:(fun s -> s))

let suite = "uplcxx_conformance" >:::
  (tier_tests @ [ tier2_native_test ] @ unit_tests)

let () = run_test_tt_main suite
