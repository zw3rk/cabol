(** C++17 [clang++ -O2] vs [uplcxx --target uplcrane-v2] differential
    suite (Track 1).

    Each positive case defines [int32_t entry_fn()] plus helpers.
    The same source is compiled natively with [clang++ -O2 -std=c++17]
    (wrapper [main] prints the full signed 32-bit result) and through
    [uplcxx --target uplcrane-v2 --flat] (wrapper [main] returns
    [entry_fn()]), then executed live on [uplcrane eval --engine fast].
    Results must match exactly.  Negative cases assert uplcxx rejects
    the source with a diagnostic.  A CLI smoke test and a multi-TU
    static-isolation test invoke the installed [uplcxx] directly.

    Binary resolution: [$UPLCRANE_BIN] else the sibling release binary;
    clang++ via [$CLANGXX] else [/usr/bin/clang++]. *)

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

let contains haystack needle = find_sub haystack needle <> None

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
  let path = Filename.temp_file "uplcxx_diff_" suffix in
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
        run_capture 120.0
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

let check_negative (name, source, needle) =
  let src = write_temp (source ^ uplcxx_wrap) ".cpp" in
  let flat = src ^ ".flat" in
  let status, out =
    run_capture 60.0
      [| uplcxx_exe; "compile"; "--target"; "uplcrane-v2"; "--flat"; src;
         "-o"; flat |]
  in
  if exit_code_ok status then
    assert_failure (name ^ ": uplcxx unexpectedly accepted:\n" ^ out);
  assert_bool (name ^ ": diagnostic should mention '" ^ needle ^ "':\n" ^ out)
    (contains out needle)

let hdr = "#include <cstdint>\n#include <cstddef>\n#include <new>\n"

(* ---- 1. classes, this, access, statics, out-of-line ---- *)

let class_cases = [
  ("class_this_access", hdr ^ {|
class Acc {
private:
  int32_t secret_;
public:
  Acc(int32_t s) : secret_(s) {}
  void add(int32_t v) { this->secret_ = secret_ + v; }
  int32_t get() const { return this->secret_; }
};
int32_t entry_fn() { Acc a(40); a.add(2); return a.get(); }
|});
  ("static_members", hdr ^ {|
struct Counter {
  static int32_t instance_count;
  int32_t v_;
  Counter(int32_t v) : v_(v) { instance_count = instance_count + 1; }
  static int32_t count() { return instance_count; }
  int32_t get() const { return v_; }
};
int32_t Counter::instance_count = 100;
int32_t entry_fn() {
  Counter a(1); Counter b(2);
  return Counter::count() + a.get() * 10 + b.get();
}
|});
  ("out_of_line_methods", hdr ^ {|
struct Point {
  int32_t x_;
  int32_t y_;
  Point(int32_t x, int32_t y);
  int32_t manhattan() const;
};
Point::Point(int32_t x, int32_t y) : x_(x), y_(y) {}
int32_t Point::manhattan() const {
  int32_t ax = x_ < 0 ? -x_ : x_;
  int32_t ay = y_ < 0 ? -y_ : y_;
  return ax + ay;
}
int32_t entry_fn() { Point p(-40, 2); return p.manhattan(); }
|});
]

(* ---- 2. ctors, init lists, copy, dtors, RAII ---- *)

let raii_cases = [
  ("ctor_init_order", hdr ^ {|
static int32_t g_trace;
struct Inner {
  Inner() { g_trace = g_trace * 10 + 1; }
  ~Inner() { g_trace = g_trace * 10 + 2; }
};
struct Outer {
  Inner first_;
  int32_t v_;
  Outer(int32_t v) : v_(v), first_() { g_trace = g_trace * 10 + 3; }
  ~Outer() { g_trace = g_trace * 10 + 4; }
};
int32_t entry_fn() {
  g_trace = 0;
  { Outer o(7); }
  return g_trace * 100 + 7;
}
|});
  ("copy_ctor", hdr ^ {|
static int32_t g_copies;
struct Box {
  int32_t v_;
  Box(int32_t v) : v_(v) {}
  Box(const Box& other) : v_(other.v_) { g_copies = g_copies + 1; }
  int32_t get() const { return v_; }
};
int32_t entry_fn() {
  g_copies = 0;
  Box a(41);
  Box b = a;
  return b.get() + g_copies;
}
|});
  ("raii_return_before_destroy", hdr ^ {|
static int32_t g_destroyed_value;
struct Guard {
  int32_t v_;
  Guard(int32_t v) : v_(v) {}
  ~Guard() { g_destroyed_value = v_; }
  int32_t get() const { return v_; }
};
static int32_t run() {
  Guard g(42);
  return g.get();
}
int32_t entry_fn() {
  g_destroyed_value = -1;
  int32_t r = run();
  return r + g_destroyed_value;
}
|});
  ("raii_break_continue", hdr ^ {|
static int32_t g_dtors;
struct Guard {
  Guard() {}
  ~Guard() { g_dtors = g_dtors + 1; }
};
int32_t entry_fn() {
  g_dtors = 0;
  int32_t total = 0;
  for (int32_t i = 0; i < 10; i = i + 1) {
    Guard g;
    if (i == 3) continue;
    if (i == 7) break;
    total = total + i;
  }
  return total * 100 + g_dtors;
}
|});
  ("global_ctor_and_local_static", hdr ^ {|
static int32_t g_global_value;
struct GlobalInit {
  GlobalInit() { g_global_value = 20; }
};
static GlobalInit g_global;
static int32_t next_local_static() {
  static int32_t counter = 20;
  counter = counter + 1;
  return counter;
}
int32_t entry_fn() {
  return g_global_value + next_local_static() + next_local_static();
}
|});
  ("default_member_init_and_defaulted", hdr ^ {|
struct Config {
  int32_t width_ = 40;
  int32_t height_ = 2;
  Config() = default;
  int32_t area() const { return width_ * height_; }
};
int32_t entry_fn() { Config c; return c.area(); }
|});
]

(* ---- 3. inheritance & virtual ---- *)

let inheritance_cases = [
  ("inheritance_upcast", hdr ^ {|
struct Base {
  int32_t base_v_;
  Base(int32_t v) : base_v_(v) {}
  int32_t base_get() const { return base_v_; }
};
struct Derived : public Base {
  int32_t extra_;
  Derived(int32_t b, int32_t e) : Base(b), extra_(e) {}
  int32_t total() const { return base_v_ + extra_; }
};
int32_t entry_fn() {
  Derived d(40, 2);
  Base* p = &d;
  return p->base_get() + d.total();
}
|});
  ("virtual_dispatch", hdr ^ {|
struct Shape {
  virtual ~Shape() {}
  virtual int32_t area() const = 0;
};
struct Square : public Shape {
  int32_t side_;
  Square(int32_t s) : side_(s) {}
  int32_t area() const override { return side_ * side_; }
};
struct Rect : public Shape {
  int32_t w_;
  int32_t h_;
  Rect(int32_t w, int32_t h) : w_(w), h_(h) {}
  int32_t area() const override { return w_ * h_; }
};
int32_t entry_fn() {
  Square s(6);
  Rect r(7, 6);
  Shape* shapes[2];
  shapes[0] = &s;
  shapes[1] = &r;
  return shapes[0]->area() + shapes[1]->area();
}
|});
  ("virtual_dtor_delete_base", hdr ^ {|
static int32_t g_derived_dtor;
struct Base {
  virtual ~Base() {}
  virtual int32_t id() const { return 1; }
};
struct Derived : public Base {
  ~Derived() { g_derived_dtor = 42; }
  int32_t id() const override { return 2; }
};
int32_t entry_fn() {
  g_derived_dtor = 0;
  Base* p = new Derived();
  int32_t before = p->id();
  delete p;
  return before + g_derived_dtor;
}
|});
  ("base_qualified_call", hdr ^ {|
struct Base {
  int32_t v_;
  Base(int32_t v) : v_(v) {}
  int32_t describe() const { return v_ + 1; }
};
struct Derived : public Base {
  Derived() : Base(40) {}
  int32_t describe() const { return Base::describe() + 1; }
};
int32_t entry_fn() { Derived d; return d.describe(); }
|});
]

(* ---- 4. core language ergonomics ---- *)

let core_cases = [
  ("references", hdr ^ {|
struct Box {
  int32_t v_;
  Box(int32_t v) : v_(v) {}
  int32_t& ref() { return v_; }
};
static void bump(int32_t& x) { x = x + 1; }
int32_t entry_fn() {
  Box b(40);
  int32_t& r = b.ref();
  bump(r);
  const int32_t& cr = 1;
  return r + cr;
}
|});
  ("bool_nullptr", hdr ^ {|
struct Node { int32_t v_; };
int32_t entry_fn() {
  Node* p = nullptr;
  bool was_null = (p == nullptr);
  Node n;
  n.v_ = 42;
  p = &n;
  bool has = (p != nullptr) && !was_null;
  return has ? p->v_ : -1;
}
|});
  ("namespaces_using", hdr ^ {|
namespace physics {
inline namespace v1 {
struct Vec { int32_t x_; int32_t y_; };
}
namespace detail {
inline int32_t length2(const Vec& v) { return v.x_ * v.x_ + v.y_ * v.y_; }
}
}
int32_t entry_fn() {
  using namespace physics::detail;
  physics::Vec v;
  v.x_ = 40;
  v.y_ = 2;
  return length2(v) + ::physics::v1::Vec().x_;
}
|});
  ("enum_class_and_unscoped", hdr ^ {|
enum class Color : uint8_t { Red = 40, Green, Blue };
enum Plain { kA = 1, kB };
int32_t entry_fn() {
  Color c = Color::Blue;
  int32_t base = static_cast<int32_t>(c);
  return base + kA + kB;
}
|});
  ("constexpr_static_assert", hdr ^ {|
constexpr int32_t kSize = 4;
constexpr int32_t square(int32_t x) { return x * x; }
static_assert(square(5) == 25, "square works");
static_assert(kSize == 4, "size");
struct Small { int32_t vals_[kSize]; };
int32_t entry_fn() {
  Small s;
  for (int32_t i = 0; i < kSize; i = i + 1) s.vals_[i] = square(i);
  return s.vals_[3] + kSize;
}
|});
  ("auto_and_range_for", hdr ^ {|
struct Span {
  int32_t* data_;
  int32_t size_;
  int32_t* begin() { return data_; }
  int32_t* end() { return data_ + size_; }
  const int32_t* begin() const { return data_; }
  const int32_t* end() const { return data_ + size_; }
};
int32_t entry_fn() {
  int32_t arr[4] = {10, 20, 5, 7};
  int32_t total = 0;
  for (auto& x : arr) { x = x + 1; }
  Span sp;
  sp.data_ = arr;
  sp.size_ = 4;
  for (const auto& x : sp) { total = total + x; }
  auto deduced = total;
  return deduced;
}
|});
  ("casts_and_extern_c", hdr ^ {|
extern "C" int32_t add_extern_c(int32_t a, int32_t b) { return a + b; }
struct Base { int32_t v_; };
struct Derived : public Base { int32_t e_; };
int32_t entry_fn() {
  Derived d;
  d.v_ = 40;
  d.e_ = 2;
  Base* p = static_cast<Base*>(&d);
  int32_t via_cast = reinterpret_cast<int32_t*>(p)[0];
  const int32_t c = 0;
  int32_t& r = const_cast<int32_t&>(c);
  r = 1;
  return add_extern_c(via_cast, r);
}
|});
]

(* ---- 5. overloads, operators, lambdas ---- *)

let operator_cases = [
  ("overloads_default_args", hdr ^ {|
static int32_t pick(int32_t x) { return x + 1; }
static int32_t pick(int32_t x, int32_t y) { return x + y + 1; }
static int32_t scaled(int32_t x, int32_t factor = 10) { return x * factor; }
struct Box {
  int32_t v_;
  Box(int32_t v) : v_(v) {}
  int32_t get() const { return v_; }
  int32_t get(int32_t bonus) const { return v_ + bonus; }
};
int32_t entry_fn() {
  Box b(30);
  return pick(40) + pick(1, 1) + scaled(4) - b.get() - b.get(1) + 12;
}
|});
  ("fixed16_operators", hdr ^ {|
struct Fixed16 {
  int32_t raw_;
  Fixed16() : raw_(0) {}
  explicit Fixed16(int32_t raw) : raw_(raw) {}
  static Fixed16 from_int(int32_t v) { return Fixed16(v << 16); }
  int32_t raw() const { return raw_; }
  Fixed16 operator+(const Fixed16& o) const { return Fixed16(raw_ + o.raw_); }
  Fixed16 operator-(const Fixed16& o) const { return Fixed16(raw_ - o.raw_); }
  Fixed16 operator*(const Fixed16& o) const {
    return Fixed16(static_cast<int32_t>((static_cast<int64_t>(raw_) * o.raw_) >> 16));
  }
  bool operator==(const Fixed16& o) const { return raw_ == o.raw_; }
  bool operator<(const Fixed16& o) const { return raw_ < o.raw_; }
  Fixed16 operator-() const { return Fixed16(-raw_); }
  Fixed16& operator+=(const Fixed16& o) { raw_ = raw_ + o.raw_; return *this; }
};
int32_t entry_fn() {
  Fixed16 a = Fixed16::from_int(20);
  Fixed16 b = Fixed16::from_int(2);
  Fixed16 c = a * b;
  Fixed16 d = -b;
  a += b;
  bool eq = (c == Fixed16::from_int(40));
  bool lt = (d < a);
  return c.raw() / 65536 + (eq ? 1 : 0) + (lt ? 1 : 0);
}
|});
  ("operator_index_call_arrow", hdr ^ {|
struct Vec {
  int32_t data_[3];
  int32_t& operator[](int32_t i) { return data_[i]; }
  int32_t operator[](int32_t i) const { return data_[i]; }
};
struct Adder {
  int32_t base_;
  Adder(int32_t b) : base_(b) {}
  int32_t operator()(int32_t x) const { return base_ + x; }
};
struct PtrHolder {
  Vec* p_;
  Vec* operator->() { return p_; }
};
int32_t entry_fn() {
  Vec v;
  v[0] = 40;
  v[1] = 2;
  Adder add(40);
  PtrHolder h;
  h.p_ = &v;
  return h->operator[](1) + add.operator()(1) + v[0] - 80;
}
|});
  ("lambdas", hdr ^ {|
static int32_t apply(int32_t (*f)(int32_t), int32_t x) { return f(x); }
int32_t entry_fn() {
  auto inc = [](int32_t x) { return x + 1; };
  int32_t base = 40;
  auto add_base = [base](int32_t x) { return x + base; };
  auto bump_ref = [&base](int32_t x) { base = base + x; return base; };
  int32_t direct = inc(41);
  int32_t via_fn = apply([](int32_t x) { return x * 2; }, 20);
  int32_t captured = add_base(1);
  int32_t refd = bump_ref(1);
  return direct + via_fn + captured + refd - base;
}
|});
]

(* ---- 6. dynamic memory ---- *)

let memory_cases = [
  ("new_delete", hdr ^ {|
struct Tracked {
  int32_t v_;
  Tracked(int32_t v) : v_(v) {}
  ~Tracked() {}
  int32_t get() const { return v_; }
};
int32_t entry_fn() {
  Tracked* p = new Tracked(42);
  int32_t v = p->get();
  delete p;
  Tracked* none = nullptr;
  delete none;
  return v;
}
|});
  ("new_array_and_placement", hdr ^ {|
struct Item {
  int32_t v_;
  Item() : v_(0) {}
  explicit Item(int32_t v) : v_(v) {}
  ~Item() {}
};
int32_t entry_fn() {
  Item* arr = new Item[3];
  arr[1].v_ = 40;
  Item storage[1];
  Item* placed = new (&storage[0]) Item(2);
  int32_t total = arr[1].v_ + placed->v_;
  delete[] arr;
  return total;
}
|});
]

(* ---- 7. templates ---- *)

let template_cases = [
  ("class_templates", hdr ^ {|
template <typename T, int N>
struct FixedVec {
  T data_[N];
  int32_t size_;
  FixedVec() : size_(0) {}
  void push(const T& v) { data_[size_] = v; size_ = size_ + 1; }
  T& at(int32_t i) { return data_[i]; }
  int32_t size() const { return size_; }
};
template <typename T>
struct Span {
  T* data_;
  int32_t size_;
  T* begin() { return data_; }
  T* end() { return data_ + size_; }
};
template <typename T>
static T span_sum(Span<T> sp) {
  T total = T();
  for (int32_t i = 0; i < sp.size_; i = i + 1) total = total + sp.data_[i];
  return total;
}
int32_t entry_fn() {
  FixedVec<int32_t, 4> v;
  v.push(40);
  v.push(2);
  int32_t arr[2] = {40, 2};
  Span<int32_t> sp;
  sp.data_ = arr;
  sp.size_ = 2;
  return v.at(0) + v.size() + span_sum<int32_t>(sp) - 81;
}
|});
  ("function_templates", hdr ^ {|
template <typename T>
static T my_min(const T& a, const T& b) { return b < a ? a : b; }
template <typename T>
static T my_max(const T& a, const T& b) { return a < b ? b : a; }
template <typename T>
static T my_clamp(const T& v, const T& lo, const T& hi) {
  return v < lo ? lo : (hi < v ? hi : v);
}
template <typename T>
static void my_swap(T& a, T& b) { T t = a; a = b; b = t; }
int32_t entry_fn() {
  int32_t a = 40;
  int32_t b = 2;
  my_swap(a, b);
  return a + my_min<int32_t>(40, 2) + my_clamp(100, 0, 0) + my_max(1, b);
}
|});
  ("strings_and_memcpy", hdr ^ {|
#include <cstring>
static int32_t str_len(const char* s) {
  int32_t n = 0;
  while (s[n] != 0) n = n + 1;
  return n;
}
int32_t entry_fn() {
  char buf[8] = "uplcxx";
  char copy[8];
  for (int32_t i = 0; i < 8; i = i + 1) copy[i] = 0;
  copy[0] = buf[0];
  copy[1] = buf[1];
  return str_len(buf) * 100 + str_len(copy) * 10 + (buf[5] - 'x');
}
|});
]

(* ---- 8. RTS mini-benchmark (320x200 framebuffer) ---- *)

let rts_source = hdr ^ {|
struct Fixed16 {
  int32_t raw_;
  Fixed16() : raw_(0) {}
  explicit Fixed16(int32_t raw) : raw_(raw) {}
  static Fixed16 from_int(int32_t v) { return Fixed16(v << 16); }
  int32_t to_int() const { return raw_ >> 16; }
  Fixed16 operator+(const Fixed16& o) const { return Fixed16(raw_ + o.raw_); }
  Fixed16& operator+=(const Fixed16& o) { raw_ = raw_ + o.raw_; return *this; }
  Fixed16 operator*(const Fixed16& o) const {
    return Fixed16(static_cast<int32_t>((static_cast<int64_t>(raw_) * o.raw_) >> 16));
  }
};
struct Unit {
  Fixed16 x_;
  Fixed16 y_;
  int32_t hp_;
  Unit(int32_t x, int32_t y, int32_t hp) : x_(Fixed16::from_int(x)), y_(Fixed16::from_int(y)), hp_(hp) {}
  virtual ~Unit() {}
  virtual void tick(int32_t step) = 0;
  virtual int32_t kind() const = 0;
};
struct Walker : public Unit {
  Walker(int32_t x, int32_t y) : Unit(x, y, 10) {}
  void tick(int32_t step) override {
    x_ += Fixed16::from_int(1);
    y_ += Fixed16(step);
  }
  int32_t kind() const override { return 1; }
};
struct Turret : public Unit {
  int32_t cooldown_;
  Turret(int32_t x, int32_t y) : Unit(x, y, 30), cooldown_(0) {}
  void tick(int32_t step) override {
    cooldown_ = cooldown_ + 1;
    if (cooldown_ >= 3) { cooldown_ = 0; hp_ = hp_ + step; }
  }
  int32_t kind() const override { return 2; }
};
static uint32_t g_fb[320 * 200];
template <typename T, int N>
struct FixedVec {
  T data_[N];
  int32_t size_;
  FixedVec() : size_(0) {}
  void push(const T& v) { data_[size_] = v; size_ = size_ + 1; }
};
static uint32_t plot_checksum(int32_t frames) {
  FixedVec<Unit*, 32> units;
  Walker w1(10, 20);
  Turret t1(100, 50);
  Walker w2(30, 60);
  units.push(&w1);
  units.push(&t1);
  units.push(&w2);
  uint32_t checksum = 0;
  for (int32_t f = 0; f < frames; f = f + 1) {
    for (int32_t i = 0; i < units.size_; i = i + 1) units.data_[i]->tick(f);
    for (int32_t i = 0; i < units.size_; i = i + 1) {
      Unit* u = units.data_[i];
      int32_t px = u->x_.to_int() % 320;
      int32_t py = u->y_.to_int() % 200;
      if (px < 0) px = px + 320;
      if (py < 0) py = py + 200;
      uint32_t color = static_cast<uint32_t>(u->kind() * 1000 + u->hp_);
      g_fb[py * 320 + px] = color;
      checksum = checksum + color * static_cast<uint32_t>(px + 1) + static_cast<uint32_t>(py);
    }
  }
  return checksum;
}
int32_t entry_fn() {
  return static_cast<int32_t>(plot_checksum(120));
}
|}

(* ---- 9. GAP-07: function-local static arrays/aggregates ---- *)

let gap07_cases = [
  ("gap07_member_static_constexpr_array", hdr ^ {|
struct T {
  uint64_t getk(int idx) {
    static constexpr uint64_t K[2] = {0x428a2f98ULL, 0xb5c0fbcfULL};
    return K[idx];
  }
};
int32_t entry_fn() {
  T t;
  int32_t k0 = (t.getk(0) == 0x428a2f98ULL) ? 1 : 0;
  int32_t k1 = (t.getk(1) == 0xb5c0fbcfULL) ? 1 : 0;
  return k0 * 10 + k1 + static_cast<int32_t>(t.getk(1) & 0xffULL);
}
|});
  ("gap07_local_static_arrays", hdr ^ {|
struct Pair { int32_t x_; int32_t y_; };
static uint32_t free_k(int32_t i) {
  static constexpr uint32_t K[4] = {10, 20, 30, 40};
  return K[i];
}
static int32_t deduced(int32_t i) {
  static const int32_t A[] = {10, 20, 30};
  return A[i];
}
static int32_t twod(int32_t i, int32_t j) {
  static const int32_t M[2][3] = {{1, 2, 3}, {4, 5, 6}};
  return M[i][j];
}
static int32_t pair_x() {
  static Pair p = {40, 2};
  return p.x_ + p.y_;
}
static int32_t mut_arr() {
  static int32_t arr[3] = {1, 2, 3};
  arr[0] = arr[0] + 1;
  return arr[0] * 100 + arr[1] * 10 + arr[2];
}
int32_t entry_fn() {
  return free_k(3) * 1000000 + deduced(2) * 100000 + twod(1, 2) * 1000
       + pair_x() + mut_arr() + mut_arr();
}
|});
  ("gap07_local_static_template_instances", hdr ^ {|
template <typename T>
static int32_t tmpl_acc(int32_t delta) {
  static int32_t acc[2] = {0, 0};
  acc[0] = acc[0] + delta;
  return acc[0];
}
template <typename T>
struct Acc {
  static int32_t tally(int32_t d) {
    static int32_t acc[2] = {0, 0};
    acc[1] = acc[1] + d;
    return acc[1];
  }
};
int32_t entry_fn() {
  int32_t a = tmpl_acc<int32_t>(40);
  int32_t b = tmpl_acc<int32_t>(1);
  int32_t c = tmpl_acc<int64_t>(2);
  int32_t d = Acc<int32_t>::tally(40);
  int32_t e = Acc<int64_t>::tally(1);
  int32_t f = Acc<int32_t>::tally(1);
  return a + b * 100 + c * 10000 + d * 1000000 + e * 100000000 + f;
}
|});
  ("gap07_static_member_arrays", hdr ^ {|
struct WithStatics {
  static const int32_t K[3];
  static int32_t M[2][2];
};
const int32_t WithStatics::K[3] = {10, 20, 30};
int32_t WithStatics::M[2][2] = {{1, 2}, {3, 4}};
int32_t entry_fn() {
  return WithStatics::K[2] * 100 + WithStatics::M[1][0] * 1000 + WithStatics::K[0];
}
|});
]

(* ---- 10. ternary array-element field access ---- *)

let ternary_cases = [
  ("ternary_array_field_access", hdr ^ {|
struct Company { int32_t id; };
static Company companies[3];
static int32_t ord_[3];
int32_t entry_fn() {
  companies[0].id = 10; companies[1].id = 20; companies[2].id = 30;
  ord_[0] = 2; ord_[1] = 0; ord_[2] = 1;
  int32_t ci = 1;
  int32_t a = ci == 1 ? companies[ord_[ci]].id : -1;
  int32_t b = companies[ci == 1 ? ord_[0] : ord_[1]].id;
  int32_t c = ci == 0 ? companies[ord_[2]].id : companies[ord_[1]].id;
  return a * 10000 + b * 100 + c;
}
|});
  ("ternary_struct_value_field", hdr ^ {|
struct Company { int32_t id; int32_t tax; };
static Company companies[3];
static int32_t ord_[3];
int32_t entry_fn() {
  companies[0].id = 10; companies[0].tax = 1;
  companies[1].id = 20; companies[1].tax = 2;
  companies[2].id = 30; companies[2].tax = 3;
  ord_[0] = 2; ord_[1] = 0; ord_[2] = 1;
  int32_t ci = 1;
  Company c = (ci == 1) ? companies[ord_[ci]] : companies[ord_[0]];
  int32_t a = (ci == 1 ? companies[ord_[ci]] : companies[ord_[0]]).id;
  int32_t b = (ci == 0 ? companies[0] : companies[2]).tax;
  return a * 100 + b + c.id;
}
|});
]

(* ---- 11. if constexpr (C++17) ---- *)

let if_constexpr_cases = [
  ("if_constexpr_sizeof_template", hdr ^ {|
template <typename T>
static int32_t probe() {
  if constexpr (sizeof(T) == 4) { return 40; } else { return 2; }
}
int32_t entry_fn() {
  return probe<int32_t>() + probe<int64_t>() * 100 + probe<uint8_t>() * 10000;
}
|});
  ("if_constexpr_discarded_branch", hdr ^ {|
template <typename T>
static int32_t probe_discarded(T v) {
  if constexpr (sizeof(T) == 4) { return 40; }
  else { return v.nonexistent_field_xyz; }
}
static int32_t nt() {
  if constexpr (sizeof(int32_t) == 8) { return 1; } else { return 2; }
}
int32_t entry_fn() {
  return probe_discarded<int32_t>(7) * 100 + nt();
}
|});
]

(* ---- ra_gap_01..12 + qualified member access (Wave 3) ---- *)

let ra_wave3_cases = [
  ("ra_gap01_float_double", hdr ^ {|
typedef unsigned int u32;
static float scale(float f){ return f*2.0f + 1.5; }
static double dscale(double d){ return d*0.5; }
struct FBox { float x; double y; };
int32_t entry_fn(){ float f=2.0f; double d=dscale(3.0); FBox b; b.x=scale(f); b.y=d; return (int32_t)(b.x) + (int32_t)b.y + (b.x > 5.0f ? 100 : 0) + (f == 2.0f ? 1000:0); }
|});
  ("ra_gap02_block_typedef", hdr ^ {|
typedef unsigned int u32;
static int conv(int f){ typedef int int_a; typedef u32 u32_a; u32_a v = *(const u32_a*)(&f); return *((int_a*)(&v)); }
int32_t entry_fn(){ int r = conv(41); { using AliasInt = int; AliasInt y = 1; r += y; } return r; }
|});
  ("ra_gap03_builtin_va_list", hdr ^ {|
typedef __builtin_va_list va_list;
int vsnprintf_decl(char*b, unsigned int n, const char*f, va_list a);
static int hasva(va_list ap){ return ap != 0; }
int32_t entry_fn(){ return hasva((va_list)0) ? 1 : 42; }
|});
  ("ra_gap04_variadic_va_arg", hdr ^ {|
typedef __builtin_va_list va_list;
static int sumv(int n, ...){ va_list ap; __builtin_va_start(ap, n); int s=0; for(int i=0;i<n;i++) s+=__builtin_va_arg(ap,int); __builtin_va_end(ap); return s; }
static long long sumll(int n, ...){ va_list ap; __builtin_va_start(ap, n); long long s=0; for(int i=0;i<n;i++) s+=__builtin_va_arg(ap,long long); __builtin_va_end(ap); return s; }
int32_t entry_fn(){ return sumv(3,10,20,12) + (sumll(2,100LL,23LL)==123 ? 1000:0) + (sumv(0)==0 ? 100:0); }
|});
  ("ra_gap05_crtp_base", hdr ^ {|
template<class T> class Node { public: T* p; int kind(){ return 5; } };
template<class T> class Holder : public Node<Holder<T>> { public: T* p2; };
class Derived : public Node<Derived> { public: int extra; };
int32_t entry_fn(){ Holder<int> h; h.p=0; h.p2=0; Derived d; d.extra=37; d.p=0; return d.extra + d.kind() + (h.p==0 && h.p2==0 ? 1:0); }
|});
  ("ra_gap06_elaborated_self_member", hdr ^ {|
struct addrinfo { int ai_family; void* ai_addr; struct addrinfo* ai_next; };
static int pass(struct addrinfo* a){ return a->ai_next->ai_family; }
static struct Undeclared* g_undecl;
int32_t entry_fn(){ struct addrinfo a; struct addrinfo b; a.ai_family=3; b.ai_family=39; a.ai_next=&b; return pass(&a) + (g_undecl==0 ? 1000:0) - 1000; }
|});
  ("ra_gap07_pragma_native", hdr ^ {|
#pragma pack(push, 4)
struct S { int a; int b; };
#pragma pack(pop)
int32_t entry_fn(){ S s; s.a=41; s.b=1; return s.a+s.b; }
|});
  ("ra_gap08_operator_by_name", hdr ^ {|
struct R { int v; int operator()(void){ return v+1; } int operator+(int x){ return v+x; } int conv(void){ return (operator()()); } };
int32_t entry_fn(){ R r; r.v=40; R* p=&r; return r.conv()*10 + r.operator+(2) + p->operator()() - 41; }
|});
  ("ra_gap09_sizeof_paren_var", hdr ^ {|
struct S { int Get(void* b,int n){ return n; } bool Go(){ unsigned char d; return Get(&d, sizeof(d))==1; } };
struct Tmp { int x; char c; };
int32_t entry_fn(){ S s; unsigned char d; int arr[4]; return (s.Go()?1000:0) + (int)sizeof(d) + (int)sizeof(int) + (int)sizeof(arr) + (int)sizeof(Tmp); }
|});
  ("ra_gap10_typename_nested", hdr ^ {|
template<class T> struct Idx { struct NodeElement { T v; }; NodeElement* head; NodeElement const* Search(int id) const; };
template<class T> typename Idx<T>::NodeElement const* Idx<T>::Search(int id) const { return head; }
int32_t entry_fn(){ Idx<int> ix; Idx<int>::NodeElement elem; elem.v=41; ix.head=&elem; typename Idx<int>::NodeElement const* p = ix.Search(0); return p->v + 1; }
|});
  ("ra_gap11_out_of_class_conversion", hdr ^ {|
template<class T> struct S { T v; operator unsigned int(void) const; operator float(void) const; };
template<class T> inline S<T>::operator unsigned int(void) const { return (unsigned int)v; }
template<class T> inline S<T>::operator float(void) const { return (float)v; }
struct Plain { int v; operator int(void) const; };
inline Plain::operator int(void) const { return v; }
int32_t entry_fn(){ S<int> s; s.v=40; Plain p; p.v=2; float f=(float)s; return (int)(unsigned int)s + (int)f + (int)p; }
|});
  ("ra_gap12_leading_scope", hdr ^ {|
void* malloc(unsigned int n);
void free(void* p);
static int myglob = 39;
static int addglob(int x){ return x + ::myglob; }
namespace std { using ::malloc; using ::free; }
int32_t entry_fn(){ ::size_t n = 3; return addglob(0) + (int32_t)n; }
|});
  ("ra_qualified_member_access", hdr ^ {|
struct Base { int x; int who(){ return 1; } virtual int vwho(){ return 1; } };
struct Mid : public Base { int y; };
struct Derived : public Mid { int z; int who(){ return 3; } virtual int vwho2(){ return 9; } };
struct Cell { int overlap; };
struct Grid { Cell cells[2]; Cell& operator[](int i){ return cells[i]; } };
struct Holder2 { Grid g; int probe(int i){ return g[i].Cell::overlap; } };
int32_t entry_fn(){ Derived d; d.Base::x=41; d.Mid::y=0; Derived* p=&d; p->Base::x += 1; int a = d.Base::who(); Holder2 h; h.g.cells[1].overlap=7; return d.Base::x + a*100 + h.probe(1); }
|});
]

(* ---- ra_gap_13 block-scope enum + ra_gap_14 self-alias + aggregate init (Wave 4) ---- *)

let wave4_cases = [
  ("ra_gap14_typedef_enum_self_alias", hdr ^ {|
typedef enum DirType : unsigned char { DIR_MIN = 0, DIR_N = 0, DIR_E = 2 << 5, DIR_MAX = 255 } DirType;
int32_t entry_fn() { DirType d = DIR_E; return (int32_t)d; }
|});
  ("typedef_struct_self_alias", hdr ^ {|
typedef struct Foo { int32_t v; } Foo;
int32_t entry_fn() { Foo f; f.v = 42; return f.v; }
|});
  ("typedef_union_self_alias", hdr ^ {|
typedef union Bar { int32_t i; } Bar;
int32_t entry_fn() { Bar b; b.i = 42; return b.i; }
|});
  ("ra_gap13_block_enum_anon", hdr ^ {|
int32_t entry_fn() { enum { A = 0, B = 1, C = 2 }; return A + B * 10 + C * 100; }
|});
  ("block_enum_named", hdr ^ {|
int32_t entry_fn() { enum LocalE { X = 40, Y = 2 }; LocalE e = Y; return (int32_t)e + X; }
|});
  ("block_enum_class", hdr ^ {|
int32_t entry_fn() { enum class LocalE : unsigned int { X = 40, Y = 2 }; LocalE e = LocalE::Y; return (int32_t)e + (int32_t)LocalE::X; }
|});
  ("block_enum_colliding_functions", hdr ^ {|
static int32_t fa() { enum { K = 40 }; return K; }
static int32_t fb() { enum { K = 2 }; return K; }
int32_t entry_fn() { return fa() + fb(); }
|});
  ("block_enum_sibling_blocks", hdr ^ {|
int32_t entry_fn() { int32_t r = 0; { enum { K = 40 }; r += K; } { enum { K = 2 }; r += K; } return r; }
|});
  ("aggregate_file_scope_default", hdr ^ {|
struct Co { int32_t id; int32_t cash = 5; };
static Co g_cos[2] = {Co{3}, Co{7}};
int32_t entry_fn() { return g_cos[0].id * 10 + g_cos[0].cash + g_cos[1].id + g_cos[1].cash * 1000; }
|});
  ("aggregate_file_scope_no_default", hdr ^ {|
struct Co { int32_t id; int32_t cash; };
static Co g_cos[2] = {Co{3, 30}, Co{7, 70}};
int32_t entry_fn() { return g_cos[0].id + g_cos[0].cash + g_cos[1].id + g_cos[1].cash; }
|});
  ("aggregate_local_temp", hdr ^ {|
struct Co { int32_t id; int32_t cash = 5; };
static int32_t get(Co c) { return c.id + c.cash; }
int32_t entry_fn() { Co a = Co{37}; Co b{1}; return get(Co{1}) + a.id + b.cash; }
|});
  ("aggregate_local_array", hdr ^ {|
struct Co { int32_t id; int32_t cash = 5; };
int32_t entry_fn() { Co a[2] = {Co{3}, Co{7}}; return a[0].id + a[1].id + a[0].cash + a[1].cash; }
|});
  ("aggregate_partial_zero", hdr ^ {|
struct Co { int32_t id; int32_t cash; };
int32_t entry_fn() { Co c{42}; return c.id + c.cash; }
|});
  ("aggregate_user_ctor_brace", hdr ^ {|
struct P { int32_t v; P(int32_t x) : v(x + 1) {} };
static int32_t get(P p) { return p.v; }
int32_t entry_fn() { return get(P{41}); }
|});
]

let wave5_cases = [
  ("ra_gap15_incomplete_static_array", hdr ^ {|
struct S {
    static int32_t const Off[];
};
int32_t const S::Off[] = {10, 20, 30, 12};
int32_t entry_fn() { return S::Off[2] + S::Off[3]; }
|});
  ("ra_gap15_static_array_bounded_def", hdr ^ {|
struct Map {
    static int32_t const RadiusOffset[];
};
int32_t const Map::RadiusOffset[3] = {1, 2, 39};
int32_t entry_fn() { return Map::RadiusOffset[2] + 3; }
|});
  ("ra_gap16_incomplete_extern_array", hdr ^ {|
struct FD { int32_t a; };
extern FD FileData[];
FD FileData[] = {{40}, {2}};
int32_t entry_fn() { return FileData[0].a + FileData[1].a; }
|});
  ("ra_gap16_extern_array_after_def", hdr ^ {|
static int32_t Table[] = {40, 2};
extern int32_t Table[];
int32_t entry_fn() { return Table[0] + Table[1]; }
|});
  ("ra_gap17_incomplete_array_parameter", hdr ^ {|
struct S {
    int32_t f(int32_t h, char const pal[]);
    int32_t g(int32_t arr[]);
    int32_t h(int32_t arr[3]);
};
int32_t S::f(int32_t h, char const pal[]) { return h + (pal[0] - 'P'); }
int32_t S::g(int32_t arr[]) { return arr[2] - 1; }
int32_t S::h(int32_t arr[3]) { return arr[1] - 2; }
static int32_t sum(int32_t a[], int32_t n) { int32_t s = 0; for (int32_t i = 0; i < n; i = i + 1) s = s + a[i]; return s; }
int32_t entry_fn() {
  S s;
  int32_t arr[3];
  arr[0] = 1; arr[1] = 2; arr[2] = 3;
  return s.f(40, "P") + s.g(arr) + s.h(arr) - sum(arr, 3) + 6;
}
|});
  ("ra_gap18_dependent_default_template_arg", hdr ^ {|
template <class T, int32_t TCOUNT, int32_t FIRST = 0, int32_t DEFAULT = FIRST>
struct Arr {
    T data[TCOUNT];
    int32_t first;
    int32_t def;
    Arr() : first(FIRST), def(DEFAULT) {}
};
enum Houses { HOUSE_COUNT = 2, HOUSE_FIRST = 7 };
typedef Arr<int32_t*, HOUSE_COUNT, HOUSE_FIRST> Sel;
int32_t entry_fn() { Sel s; return s.first * 5 + s.def; }
|});
  ("ra_gap18_type_default_is_T", hdr ^ {|
template <class T, class U = T> struct Duo {
    T t;
    U u;
    Duo(T tv, U uv) : t(tv), u(uv) {}
};
template <class T> struct Wrap { T v; Wrap(T x) : v(x) {} };
template <class T, class Alloc = Wrap<T> > struct Box {
    Alloc a;
    Box(T x) : a(x) {}
};
int32_t entry_fn() { Duo<int32_t> d(40, 2); Box<int32_t> b(0); return d.t + d.u + b.a.v; }
|});
  ("ra_gap19_qualified_nested_type", hdr ^ {|
struct H {
    struct Inner { int32_t a; Inner(int32_t x) : a(x) {} };
    H::Inner* ptr;
};
static int32_t take_ptr(H::Inner* p) { return p->a; }
static H::Inner make_inner(int32_t x) { return H::Inner(x); }
int32_t entry_fn() {
  H::Inner v(40);
  H h;
  h.ptr = &v;
  H::Inner w = make_inner(2);
  return take_ptr(h.ptr) + w.a;
}
|});
  ("ra_gap19_inherited_nested_type", hdr ^ {|
struct H { struct Inner { int32_t a; Inner(int32_t x) : a(x) {} }; };
struct Mid : public H {};
int32_t entry_fn() { Mid::Inner v(42); return v.a; }
|});
  ("ra_gap20_qualified_inherited_call", hdr ^ {|
struct Grand {
    virtual int32_t ID(void const* p) const { (void)p; return 40; }
};
struct Mid : public Grand {};
template <class T> struct D : public Mid {
    int32_t ID(T const* p) const { return Mid::ID(p) + 2; }
};
struct S { int32_t a; };
int32_t entry_fn() { D<S> d; S s; return d.ID(&s); }
|});
  ("ra_gap21_heap_save_put", hdr ^ {|
struct FileClass {
    virtual ~FileClass() {}
    virtual void Put(void const* data, int32_t size) { (void)data; (void)size; }
};
struct PipeClass : public FileClass {
    using FileClass::Put;
    int32_t written;
    PipeClass() : written(0) {}
    void Put(void const* data, int32_t size) override {
        (void)size;
        written = *(int32_t const*)data;
    }
    void Put(char c) { (void)c; }
};
typedef PipeClass Pipe;
struct FixedHeapClass {
    int32_t ActiveCount;
    FixedHeapClass() : ActiveCount(0) {}
    virtual ~FixedHeapClass() {}
    virtual int32_t ID(void const* p) const { (void)p; return 1; }
    virtual int32_t Count() const { return ActiveCount; }
};
struct FixedIHeapClass : public FixedHeapClass {
    virtual int32_t Save(Pipe& file) const { (void)file; return 0; }
};
template <class T> struct TFixedIHeapClass : public FixedIHeapClass {
    T* Items[4];
    virtual int32_t Save(Pipe& file) const {
        file.Put(&ActiveCount, sizeof(ActiveCount));
        return 2;
    }
    virtual int32_t ID(T const* p) const { return FixedIHeapClass::ID(p); }
};
struct Foo { int32_t a; Foo() : a(0) {} int32_t Save(Pipe&) const { return 1; } };
int32_t entry_fn() {
  TFixedIHeapClass<Foo> heap;
  heap.ActiveCount = 40;
  Pipe pipe;
  int32_t r = heap.Save(pipe);
  return pipe.written + r;
}
|});
  ("ra_gap22_qualified_base_member", hdr ^ {|
template <class E> struct Vec {
    E* buf;
    E& operator[](int32_t i) const { return buf[i]; }
};
struct Mid { Vec<void*> ActivePointers; };
template <class T> struct D : public Mid {
    T* Ptr(int32_t index) const { return (T*)Mid::ActivePointers[index]; }
};
struct S { int32_t a; };
int32_t entry_fn() {
  D<S> d;
  S s;
  void* arr[1];
  arr[0] = (void*)&s;
  d.ActivePointers.buf = arr;
  return d.Ptr(0) == &s ? 42 : 0;
}
|});
  ("ra_gap22_qualified_array_field", hdr ^ {|
struct Grand { int32_t vals[3]; };
struct Mid : public Grand {};
struct D : public Mid {
    int32_t get(int32_t i) const { return Mid::vals[i]; }
    int32_t get_grand(int32_t i) const { return Grand::vals[i]; }
};
int32_t entry_fn() {
  D d;
  d.vals[0] = 40;
  d.vals[1] = 2;
  return d.get(0) + d.get_grand(1);
}
|});
  ("ra_gap23_derived_default_ctor", hdr ^ {|
struct NoInitClass {};
struct A {
    A(int32_t x, int32_t y, int32_t z);
    A(NoInitClass const&) : a(0) {}
    int32_t a;
};
struct B : public A {
    B(NoInitClass const& x) : A(x) { a = 40; }
    B(int32_t x, int32_t y, int32_t z, int32_t w);
    int32_t b;
};
int32_t entry_fn() { NoInitClass ni; B b(ni); return b.a + 2; }
|});
]

let wave6_cases = [
  ("ra_gap24_friend_class_access", hdr ^ {|
class B;
class A {
    friend class B;
    friend struct F;
    union { unsigned Raw; struct { unsigned short F; unsigned short W; } Composite; } Data;
protected:
    int prot_;
public:
    A(unsigned v) : prot_(2) { Data.Raw = v; }
};
struct B {
    unsigned get(A const& a) { return a.Data.Raw; }
    unsigned getF(A const& a) { return a.Data.Composite.F; }
    int prot(A const& a) { return a.prot_; }
};
struct F { int getp(A const& a) { return a.prot_ + 40; } };
int32_t entry_fn() { B b; F f; A a(9); return (int32_t)(b.get(a) + b.getF(a) + b.prot(a) + f.getp(a)); }
|});
  ("ra_gap24_friend_function", hdr ^ {|
struct Secret {
private:
    int32_t v_;
public:
    Secret(int32_t v) : v_(v) {}
    friend int32_t reveal(Secret const& s) { return s.v_; }
};
int32_t entry_fn() { Secret s(42); return reveal(s); }
|});
  ("ra_gap25_placement_array_new_const", hdr ^ {|
struct Item { Item() : v(0) {} int32_t v; };
int32_t entry_fn() {
    Item storage[4];
    Item* p = new ((void*)storage) Item[4];
    if (p != storage) return -1;
    p[0].v = 1; p[3].v = 2;
    return storage[0].v + storage[3].v + 39;
}
|});
  ("ra_gap25_placement_array_new_dynamic", hdr ^ {|
static int32_t g_constructed;
struct Item {
    Item() { g_constructed = g_constructed + 1; v = g_constructed; }
    int32_t v;
};
int32_t entry_fn() {
    g_constructed = 0;
    Item storage[4];
    int32_t n = 3;
    Item* p = new ((void*)storage) Item[n];
    return p[0].v + p[1].v + p[2].v;
}
|});
  ("ra_gap25_placement_scalar_and_pod_value_init", hdr ^ {|
struct Item { Item(int32_t x) : v(x) {} int32_t v; };
int32_t entry_fn() {
    Item storage(0);
    Item* p = new ((void*)&storage) Item(41);
    int32_t buf[3];
    buf[0] = 9; buf[1] = 9; buf[2] = 9;
    int32_t* q = new ((void*)buf) int32_t[3]();
    return p->v + q[0] + q[1] + q[2];
}
|});
  ("ra_gap26_functional_cast_builtin", hdr ^ {|
typedef unsigned int myu;
int32_t entry_fn() {
    unsigned long x = 5;
    int32_t r = int(x);
    r += (int32_t)unsigned(x);
    r += (int32_t)long(x);
    r += (int32_t)myu(x);
    r += int(bool(x));
    r += int(short(7));
    r += int(double(2));
    r += int(float(3));
    r += int();
    r += (int32_t)unsigned(260);
    return r;
}
|});
  ("ra_gap27_local_nested_brace_init", hdr ^ {|
struct Pt { int32_t x; int32_t y; };
int32_t entry_fn() {
    const int32_t p[3][3] = {{18, 44}, {78, 52}, {48, 48}};
    int32_t q[2][2][2] = {{{1, 2}, {3, 4}}, {{5, 6}, {7, 8}}};
    int32_t f[2][3] = {1, 2, 3, 4, 5, 6};
    int32_t g[3] = {7};
    Pt pts[2] = {{1, 2}, {3, 4}};
    int32_t m[2][2] = {{9}};
    return p[1][0] + p[2][2] + q[1][0][1] + f[1][2] + g[2] + pts[1].y + m[0][1] + m[1][0];
}
|});
  ("ra_gap28_builtin_bswap16_32_64", hdr ^ {|
static const uint32_t kBswap = __builtin_bswap32(0x01020304u);
int32_t entry_fn() {
    uint32_t x = 0x12340000u + 0x5678u;
    uint32_t a = __builtin_bswap32(x);
    uint32_t b = __builtin_bswap32(0xdeadbeefu);
    uint32_t c = __builtin_bswap32(0x80000001u);
    uint32_t d = __builtin_bswap16(0x12340102u);
    uint64_t e = __builtin_bswap64(0x0102030405060708ull);
    uint64_t f = __builtin_bswap64(0xfedcba9876543210ull);
    int32_t r = 0;
    if ((a >> 16) == 0x7856u) r += 1;
    if ((b & 0xffffu) == 0xaddeu) r += 2;
    if ((c >> 24) == 1u) r += 4;
    if (d == 0x0201u) r += 8;
    if ((e >> 56) == 0x08u) r += 16;
    if ((f & 0xffu) == 0xf0u) r += 32;
    if ((kBswap >> 24) == 4u) r += 64;
    return r;
}
|});
  ("wave6_strcasecmp_strdup_helpers", hdr ^ {|
extern "C" int strcasecmp(const char* a, const char* b);
extern "C" char* strdup(const char* s);
int32_t entry_fn() {
    char* d = strdup("AbC");
    int32_t r = 0;
    if (d && d[0] == 'A' && d[1] == 'b' && d[2] == 'C' && d[3] == 0) r += 1;
    if (strcasecmp("Hello", "hELLo") == 0) r += 2;
    if (strcasecmp("abc", "abd") < 0) r += 4;
    if (strcasecmp("abd", "abc") > 0) r += 8;
    if (strcasecmp("same", "same") == 0) r += 16;
    return r + 11;
}
|});
  ("wave6_const_member_array_bound", hdr ^ {|
class BF {
public:
    static const int ROUNDS = 16;
private:
    static unsigned int const P_Init[(int)ROUNDS + 2];
    unsigned int P_Encrypt[(int)ROUNDS + 2];
    unsigned int S[4][255 + 1];
public:
    int32_t get() { P_Encrypt[17] = 42; return (int32_t)P_Encrypt[17]; }
};
unsigned int const BF::P_Init[18] = {0};
int32_t entry_fn() { BF b; return b.get(); }
|});
  ("wave6_flexible_array_member", hdr ^ "#include <cstdlib>\n" ^ {|
struct Flex {
    int32_t n;
    int32_t vals[];
};
int32_t entry_fn() {
    Flex* p = (Flex*)malloc(sizeof(Flex) + 2 * sizeof(int32_t));
    p->n = 2;
    p->vals[0] = 40;
    p->vals[1] = 2;
    return p->vals[0] + p->vals[1] + p->n - 2;
}
|});
  (* hang regression: mutual converting ctors A(B) / B(A) listed first
     must not recurse forever in overload scoring / conversion *)
  ("wave6_mutual_converting_ctors", hdr ^ {|
enum Kind { KIND_A, KIND_B };
class B;
class A {
public:
    A(B const&);
    A(int32_t);
    int32_t operator==(A const& o) const { return o.v == v; }
    int32_t v;
};
class B {
public:
    B(A const&);
    B(int32_t);
    int32_t v;
};
A::A(B const& b) : v(b.v) {}
A::A(int32_t x) : v(x) {}
B::B(A const& a) : v(a.v) {}
B::B(int32_t x) : v(x) {}
int32_t entry_fn() { A a(40); return (a == KIND_A) ? 1 : a.v + 2; }
|});
]

let all_positive =
  class_cases @ raii_cases @ inheritance_cases @ core_cases
  @ operator_cases @ memory_cases @ template_cases
  @ gap07_cases @ ternary_cases @ if_constexpr_cases @ ra_wave3_cases
  @ wave4_cases @ wave5_cases @ wave6_cases
  @ [ ("rts_320x200_benchmark", rts_source) ]

let negative_cases = [
  ("negative_deleted_function", hdr ^ {|
struct NoCopy {
  NoCopy() = default;
  NoCopy(const NoCopy& other) = delete;
};
int32_t entry_fn() {
  NoCopy a;
  NoCopy b = a;
  return 1;
}
|}, "deleted");
  ("negative_static_assert_false", hdr ^ {|
static_assert(1 == 2, "one is not two");
int32_t entry_fn() { return 1; }
|}, "static_assert");
  ("negative_unknown_type", hdr ^ {|
int32_t entry_fn() { NoSuchType42 x; return 1; }
|}, "unknown");
  ("negative_private_access", hdr ^ {|
struct Vault {
private:
  int32_t secret_;
public:
  void set(int32_t v) { secret_ = v; }
};
int32_t entry_fn() { Vault v; return v.secret_; }
|}, "private");
  ("negative_no_matching_ctor", hdr ^ {|
struct OnlyPair {
  OnlyPair(int32_t a, int32_t b) { (void)a; (void)b; }
};
int32_t entry_fn() { OnlyPair p(1); return 1; }
|}, "constructor");
  ("negative_no_matching_ctor_brace", hdr ^ {|
struct OnlyPair {
  OnlyPair(int32_t a, int32_t b) { (void)a; (void)b; }
};
int32_t entry_fn() { OnlyPair p{1}; return 1; }
|}, "constructor");
  ("negative_nonfriend_class_access", hdr ^ {|
struct Vault {
private:
  int32_t secret_;
public:
  Vault(int32_t v) : secret_(v) {}
};
struct Stranger {
public:
  int32_t peek(Vault const& v) { return v.secret_; }
};
int32_t entry_fn() { Vault v(1); Stranger s; return s.peek(v); }
|}, "private");
  ("negative_nonfriend_function_access", hdr ^ {|
struct Vault {
private:
  int32_t secret_;
public:
  Vault(int32_t v) : secret_(v) {}
};
int32_t peek(Vault const& v) { return v.secret_; }
int32_t entry_fn() { Vault v(1); return peek(v); }
|}, "private");
  ("negative_cyclic_converting_ctors_only", hdr ^ {|
enum Kind { KIND_A, KIND_B };
class B;
class A {
public:
  A(B const&);
  int32_t v;
};
class B {
public:
  B(A const&);
  int32_t v;
};
A::A(B const& b) : v(b.v) {}
B::B(A const& a) : v(a.v) {}
int32_t entry_fn() { A a(KIND_A); return a.v; }
|}, "constructor");
]

let positive_tests =
  List.map (fun (name, src) ->
    (name >:: fun _ -> check_case (name, src))) all_positive

let negative_tests =
  List.map (fun (name, src, needle) ->
    (name >:: fun _ -> check_negative (name, src, needle))) negative_cases

let cli_smoke_test =
  ("cli_smoke_cpp_flat" >:: fun _ ->
    match uplcrane_bin () with
    | None -> skip_if true "uplcrane not found"
    | Some uplcrane ->
        let src =
          write_temp (hdr ^ {|
struct Greeter {
  int32_t base_;
  Greeter(int32_t b) : base_(b) {}
  int32_t greet() const { return base_ + 2; }
};
int main() { Greeter g(40); return g.greet(); }
|}) ".cpp" in
        let flat = src ^ ".flat" in
        let status, out =
          run_capture 120.0
            [| uplcxx_exe; "compile"; "--target"; "uplcrane-v2"; "--cpp";
               "--flat"; "-O2"; src; "-o"; flat |]
        in
        assert_bool ("uplcxx --cpp smoke failed: " ^ out) (exit_code_ok status);
        let status, out =
          run_capture 60.0 [| uplcrane; "eval"; flat; "--engine"; "fast" |]
        in
        assert_bool ("uplcrane eval smoke failed: " ^ out) (exit_code_ok status);
        assert_equal ~msg:"cli smoke checksum" "42"
          (trim (parse_integer_output "cli_smoke" out)))

let multi_tu_test =
  ("multi_tu_static_isolation" >:: fun _ ->
    match uplcrane_bin () with
    | None -> skip_if true "uplcrane not found"
    | Some uplcrane ->
        let a_src =
          write_temp (hdr ^ {|
static int32_t helper() { return 40; }
int32_t from_a() { return helper(); }
|}) ".cpp" in
        let b_src =
          write_temp (hdr ^ {|
static int32_t helper() { return 2; }
int32_t from_b() { return helper(); }
int main() { return from_a() + from_b(); }
|}) ".cpp" in
        let flat = Filename.temp_file "uplcxx_multi_" ".flat" in
        let status, out =
          run_capture 120.0
            [| uplcxx_exe; "compile"; "--target"; "uplcrane-v2"; "--flat";
               a_src; b_src; "-o"; flat |]
        in
        assert_bool ("multi-TU uplcxx failed: " ^ out) (exit_code_ok status);
        let status, out =
          run_capture 60.0 [| uplcrane; "eval"; flat; "--engine"; "fast" |]
        in
        assert_bool ("multi-TU uplcrane failed: " ^ out) (exit_code_ok status);
        assert_equal ~msg:"multi-TU checksum" "42"
          (trim (parse_integer_output "multi_tu" out)))

let uplc_text_test =
  ("uplc_text_without_flat" >:: fun _ ->
    let src = write_temp "int main() { return 42; }\n" ".cpp" in
    let out_path = src ^ ".uplc" in
    let status, out =
      run_capture 60.0
        [| uplcxx_exe; "compile"; "--target"; "uplcrane-v2"; src;
           "-o"; out_path |]
    in
    assert_bool ("uplc text compile failed: " ^ out) (exit_code_ok status);
    assert_bool "uplc output file missing" (Sys.file_exists out_path);
    let text =
      In_channel.with_open_text out_path In_channel.input_all in
    assert_bool "uplc text output empty" (String.length text > 0))

let version_test =
  ("version_banner" >:: fun _ ->
    let status, out = run_capture 10.0 [| uplcxx_exe; "--version" |] in
    assert_bool "version exit" (exit_code_ok status);
    assert_bool "version text"
      (contains out "uplcxx 0.9.2 (language_id=uplcxx)"))


let mixed_tu_test =
  ("mixed_c_cpp_tu" >:: fun _ ->
    match uplcrane_bin () with
    | None -> skip_if true "uplcrane not found"
    | Some uplcrane ->
        let c_src =
          write_temp "#include <stdint.h>\nint32_t c_helper(void) { return 40; }\n" ".c" in
        let cpp_src =
          write_temp (hdr ^ {|
int32_t c_helper();
struct Box { int32_t v_; Box(int32_t v) : v_(v) {} int32_t get() const { return v_; } };
int main() { Box b(2); return c_helper() + b.get(); }
|}) ".cpp" in
        let flat = Filename.temp_file "uplcxx_mixed_" ".flat" in
        let status, out =
          run_capture 120.0
            [| uplcxx_exe; "compile"; "--target"; "uplcrane-v2"; "--flat";
               c_src; cpp_src; "-o"; flat |]
        in
        assert_bool ("mixed TU uplcxx failed: " ^ out) (exit_code_ok status);
        let status, out =
          run_capture 60.0 [| uplcrane; "eval"; flat; "--engine"; "fast" |]
        in
        assert_bool ("mixed TU uplcrane failed: " ^ out) (exit_code_ok status);
        assert_equal ~msg:"mixed TU checksum" "42"
          (trim (parse_integer_output "mixed_tu" out)))

let doom_abi_test =
  ("doom_abi_compile" >:: fun _ ->
    let src =
      write_temp (hdr ^ {|
#include <uplcxx_rt.hpp>
static uint32_t g_pixels[320 * 200];
struct Unit {
  int32_t x_;
  Unit(int32_t x) : x_(x) {}
  virtual ~Unit() {}
  virtual int32_t tick() { return x_; }
};
static Unit g_unit(42);
extern "C" void doom_guest_init() { uplcxx::run_constructors(); }
extern "C" uint32_t doom_guest_tick() { return static_cast<uint32_t>(g_unit.tick()); }
extern "C" void* doom_guest_fb_ptr() { return g_pixels; }
extern "C" uint32_t doom_guest_fb_size() { return 320 * 200 * 4; }
|}) ".cpp" in
    let flat = src ^ ".flat" in
    let status, out =
      run_capture 120.0
        [| uplcxx_exe; "compile"; "--target"; "uplcrane-v2"; "--cpp";
           "--flat"; src; "-o"; flat |]
    in
    assert_bool ("doom ABI uplcxx failed: " ^ out) (exit_code_ok status);
    assert_bool "doom flat missing" (Sys.file_exists flat))

let pragma_cpp_test =
  ("pragma_in_cpp_mode" >:: fun _ ->
    match uplcrane_bin () with
    | None -> skip_if true "uplcrane not found"
    | Some uplcrane ->
        let src =
          write_temp (hdr ^ {|
struct S {
#pragma pack(push, 4)
    int32_t a;
    int32_t b;
#pragma pack(pop)
};
int main() { S s; s.a = 41; s.b = 1; return s.a + s.b; }
|}) ".cpp" in
        let flat = src ^ ".flat" in
        let status, out =
          run_capture 120.0
            [| uplcxx_exe; "compile"; "--target"; "uplcrane-v2"; "--cpp";
               "--flat"; src; "-o"; flat |]
        in
        assert_bool ("--cpp #pragma compile failed: " ^ out) (exit_code_ok status);
        let status, out =
          run_capture 60.0 [| uplcrane; "eval"; flat; "--engine"; "fast" |]
        in
        assert_bool ("--cpp #pragma eval failed: " ^ out) (exit_code_ok status);
        assert_equal ~msg:"pragma checksum" "42"
          (trim (parse_integer_output "pragma_cpp" out)))

let wave5_fwd_decl_test =
  ("ra_gap21_multi_tu_fwd_decl" >:: fun _ ->
    match uplcrane_bin () with
    | None -> skip_if true "uplcrane not found"
    | Some uplcrane ->
        let heap_src =
          write_temp (hdr ^ {|
struct FileClass {
    virtual ~FileClass() {}
    virtual void Put(void const* data, int32_t size) { (void)data; (void)size; }
};
struct PipeClass : public FileClass {
    using FileClass::Put;
    void Put(char c) { (void)c; }
};
typedef PipeClass Pipe;
struct FixedHeapClass {
    int32_t ActiveCount;
    FixedHeapClass() : ActiveCount(0) {}
    virtual ~FixedHeapClass() {}
    virtual int32_t Count() const { return ActiveCount; }
};
struct FixedIHeapClass : public FixedHeapClass {
    virtual int32_t Save(Pipe& file) const { (void)file; return 0; }
};
template <class T> struct TFixedIHeapClass : public FixedIHeapClass {
    T* Items[4];
    virtual int32_t Save(Pipe& file) const {
        file.Put(&ActiveCount, sizeof(ActiveCount));
        return 2;
    }
};
struct Foo { int32_t a; Foo() : a(0) {} int32_t Save(Pipe&) const { return 1; } };
TFixedIHeapClass<Foo> FooHeap;
int32_t get_count() { FooHeap.ActiveCount = 40; return FooHeap.Count(); }
|}) ".cpp" in
        let fwd_src =
          write_temp (hdr ^ {|
class PipeClass;
class FileClass;
int32_t get_count();
int main() { return get_count() + 2; }
|}) ".cpp" in
        let flat = Filename.temp_file "uplcxx_wave5fwd_" ".flat" in
        let status, out =
          run_capture 120.0
            [| uplcxx_exe; "compile"; "--target"; "uplcrane-v2"; "--flat";
               heap_src; fwd_src; "-o"; flat |]
        in
        assert_bool ("wave5 fwd-decl multi-TU uplcxx failed: " ^ out) (exit_code_ok status);
        let status, out =
          run_capture 60.0 [| uplcrane; "eval"; flat; "--engine"; "fast" |]
        in
        assert_bool ("wave5 fwd-decl multi-TU uplcrane failed: " ^ out) (exit_code_ok status);
        assert_equal ~msg:"wave5 fwd-decl checksum" "42"
          (trim (parse_integer_output "wave5_fwd_decl" out)))

(* ra_gap_29: TU-local anonymous-union names must not collide in the
   merged multi-TU registry. TU_b has its own first anonymous types;
   TU_a's [A::Data.Raw] access (via friend class B) must still resolve
   to TU_a's union. Compared differentially against clang++. *)
let wave6_multi_tu_anon_union_test =
  ("ra_gap29_multi_tu_anon_union" >:: fun _ ->
    match uplcrane_bin (), clangxx_bin () with
    | None, _ | _, None -> skip_if true "uplcrane/clang++ not found"
    | Some uplcrane, Some clangxx ->
        let a_body = hdr ^ {|
class B;
class A {
    friend class B;
    union { unsigned Raw; struct { unsigned short F; unsigned short W; } Composite; } Data;
public:
    A(unsigned v) { Data.Raw = v; }
};
class B {
public:
    unsigned get(A const& a) { return a.Data.Raw; }
    unsigned getF(A const& a) { return a.Data.Composite.F; }
};
int32_t entry_fn() { B b; A a(9); return (int32_t)(b.get(a) + b.getF(a)); }
|} in
        let b_body = hdr ^ {|
struct Dummy {
    struct { int32_t x; int32_t y; } P;
    union { long L; double D; } U;
};
int32_t dummy_fn() { Dummy d; d.P.x = 1; d.U.L = 2; return (int32_t)(d.P.x + d.U.L); }
|} in
        let a_src = write_temp a_body ".cpp" in
        let b_src = write_temp b_body ".cpp" in
        (* clang++ oracle over the same two TUs *)
        let wrap_src =
          write_temp ("#include <cstdint>\nint32_t entry_fn();\n" ^ clang_wrap) ".cpp" in
        let status, out =
          run_capture 60.0
            [| clangxx; "-O2"; "-fwrapv"; "-std=c++17"; "-w";
               a_src; b_src; wrap_src; "-o"; a_src ^ ".exe" |]
        in
        assert_bool ("ra_gap29 clang++ failed: " ^ out) (exit_code_ok status);
        let status, expected = run_capture 30.0 [| a_src ^ ".exe" |] in
        assert_bool ("ra_gap29 clang++ run failed: " ^ expected) (exit_code_ok status);
        let flat = Filename.temp_file "uplcxx_wave6mtu_" ".flat" in
        let status, out =
          run_capture 120.0
            [| uplcxx_exe; "compile"; "--target"; "uplcrane-v2"; "--flat";
               "--export"; "entry_fn"; a_src; b_src; "-o"; flat |]
        in
        assert_bool ("ra_gap29 multi-TU uplcxx failed: " ^ out) (exit_code_ok status);
        let status, out =
          run_capture 60.0 [| uplcrane; "eval"; flat; "--engine"; "fast" |]
        in
        assert_bool ("ra_gap29 multi-TU uplcrane failed: " ^ out) (exit_code_ok status);
        assert_equal ~msg:"ra_gap29 multi-TU anon union parity"
          (trim expected) (trim (parse_integer_output "ra_gap29" out))
          ~printer:(fun s -> s))

let suite =
  "uplcxx_diff" >:::
    (positive_tests @ negative_tests
     @ [ cli_smoke_test; multi_tu_test; mixed_tu_test; doom_abi_test;
         pragma_cpp_test; uplc_text_test; version_test; wave5_fwd_decl_test;
         wave6_multi_tu_anon_union_test ])

let () = run_test_tt_main suite
