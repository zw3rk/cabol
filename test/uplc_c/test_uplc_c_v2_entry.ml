(** [uplcrane-v2] guest-entry ABI tests.

    Covers the two contract points the SNES/interactive guests need
    (mirroring wasm2uplc's entry builder slot-for-slot):

    - [__builtin_va_list] (from freestanding shim [<stdarg.h>]) parses
      as an opaque [unsigned char *] typedef.
    - The entry [Constr 0 [...]] keeps the legacy 3-field shape
      [[init, tick, fb_info]] when no extended export is defined,
      and grows wasm2uplc-identically when they are: slots 3-5
      ([key_down, key_up, sound_ptr], integer 0 when absent) iff any
      extended export exists, slots 6-7 ([init_net, net_tick]) iff a
      net export exists.  Void slots ([key_down/key_up/init_net])
      sequence to unit; valued slots ([sound_ptr/net_tick]) return
      the guest result directly.  [init_net]/[net_tick] are ternary
      curried closures; every other slot is unary.

    A guarded live case also drives the real [snes-host] on a stub
    8-slot guest (lockstep [net_tick] frames + audio drain), like
    [test_uplc_c_v2_doom] drives [doom-host]. *)

open OUnit2
module C = Cabol_uplc_c.Uplc_c
module V2 = Cabol_uplc_c.Uplc_c_v2_backend
module VA = Cabol_uplc_c.Uplc_c_v2_ast
module B = Cabol_backend
module U = Cabol_uplc.Uplc_ast

let v2_config =
  { (C.default_config ()) with
    B.Backend_config.target = B.Backend_config.Uplcrane_v2;
    B.Backend_config.entry_mode = B.Backend_config.Main_zero }

let compile_ok source =
  let out =
    C.compile_source_with ~config:v2_config ~filename:"entry_stub.c" source
  in
  match out.B.Compile.artifacts with
  | Some arts -> arts.B.Backend_artifacts.uplc_program.term
  | None ->
      assert_failure
        ("v2 compilation failed:\n"
         ^ String.concat "\n" (List.map B.Diagnostic.to_string out.B.Compile.diagnostics))

let contains haystack needle =
  let n = String.length needle in
  let rec find i =
    i + n <= String.length haystack
    && (String.sub haystack i n = needle || find (i + 1))
  in
  find 0

(* ---------- __builtin_va_list ---------- *)

let va_list_source = {|
typedef __builtin_va_list va_list;
int probe(va_list ap) { (void)ap; return 3; }
int main(void) { return probe((va_list)0); }
|}

let test_va_list_parse _ =
  match V2.parse_source ~filename:"va.c" va_list_source with
  | Error d -> assert_failure ("parse failed: " ^ B.Diagnostic.to_string d)
  | Ok prog ->
      let tys =
        List.filter_map
          (function
            | VA.TypedefDecl (name, ty, _) -> Some (name, ty)
            | _ -> None)
          prog.VA.declarations
      in
      (match List.assoc_opt "va_list" tys with
       | Some (VA.Ptr (VA.Int { bits = 8; signed = false; is_bool = false })) -> ()
       | Some other ->
           assert_failure
             (Printf.sprintf "va_list must lower to unsigned char *, got %s"
                (match other with VA.Ptr _ -> "Ptr _" | _ -> "non-Ptr"))
       | None -> assert_failure "va_list typedef missing from parsed program")

let test_va_list_compiles _ =
  ignore (compile_ok va_list_source)

(* ---------- entry-shape inspection ---------- *)

let classic_guest = {|
static int g_frames;
static unsigned char g_fb[16];
void doom_guest_init(const void *p, int n) { (void)p; (void)n; g_frames = 0; }
void doom_guest_tick(int t) { (void)t; g_frames++; }
void *doom_guest_fb_ptr(void) { return g_fb; }
int doom_guest_gametic(void) { return g_frames; }
|}

let extended_guest =
  classic_guest ^ {|
static short g_samples[4];
static int g_key;
void doom_guest_key_down(int k) { g_key |= (1 << k); }
void doom_guest_key_up(int k) { g_key &= ~(1 << k); }
void *doom_guest_sound_ptr(void) { return g_samples; }
void doom_guest_init_net(const void *p, int n, int cfg) {
  (void)cfg; doom_guest_init(p, n);
}
int doom_guest_net_tick(int t, int p1, int p2) {
  (void)t; (void)p1; (void)p2; g_frames++; return g_frames;
}
|}

let rec collect_entry_candidates acc = function
  | U.TLocated (_, t) -> collect_entry_candidates acc t
  | U.Constr (0, fields) as t ->
      let slot_ok = function
        | U.Lambda _ | U.Constant (U.Integer _) -> true
        | _ -> false
      in
      let acc =
        if List.mem (List.length fields) [ 3; 6; 8 ] && List.for_all slot_ok fields
        then t :: acc
        else acc
      in
      List.fold_left collect_entry_candidates acc fields
  | U.Constr (_, fields) -> List.fold_left collect_entry_candidates acc fields
  | U.Var _ | U.Constant _ | U.Builtin _ | U.Error -> acc
  | U.Apply (a, b) -> collect_entry_candidates (collect_entry_candidates acc a) b
  | U.Lambda (_, b) -> collect_entry_candidates acc b
  | U.Delay b | U.Force b -> collect_entry_candidates acc b
  | U.Case (s, bs) ->
      List.fold_left collect_entry_candidates (collect_entry_candidates acc s) bs

let entry_fields source =
  (* R1-B7: with [UPLCC_V2_TABLE_ARITY=8] the function table is an
     8-field [Constr 0] of lambdas, shape-identical to the 8-slot
     doom entry.  The table tree is the argument of the outermost
     [Apply (Lambda (table, body), tree)]; the entry lives in [body],
     so search there only (the tree argument is skipped). *)
  let rec strip t =
    match t with
    | U.TLocated (_, inner) -> strip inner
    | U.Apply (U.Lambda (_, body), _) -> strip body
    | _ -> t
  in
  match collect_entry_candidates [] (strip (compile_ok source)) with
  | [ U.Constr (0, fields) ] -> fields
  | [] -> assert_failure "no entry Constr 0 [init, tick, fb_info, ...] found"
  | _ -> assert_failure "multiple entry Constr candidates found"

let rec term_contains_constr0 = function
  | U.TLocated (_, t) -> term_contains_constr0 t
  | U.Constr (0, _) -> true
  | U.Constr (_, fs) -> List.exists term_contains_constr0 fs
  | U.Apply (a, b) -> term_contains_constr0 a || term_contains_constr0 b
  | U.Lambda (_, b) -> term_contains_constr0 b
  | U.Delay b | U.Force b -> term_contains_constr0 b
  | U.Case (s, bs) ->
      term_contains_constr0 s || List.exists term_contains_constr0 bs
  | U.Var _ | U.Constant _ | U.Builtin _ | U.Error -> false

let is_int_zero = function U.Constant (U.Integer z) -> Z.equal z Z.zero | _ -> false

let lambda_depth t =
  let rec go n = function
    | U.TLocated (_, b) -> go n b
    | U.Lambda (_, b) -> go (n + 1) b
    | b -> (n, b)
  in
  go 0 t

let is_seq_to_unit = function
  | U.Apply (U.Lambda (_, U.Constant U.Unit), _) -> true
  | _ -> false

let depths fields = List.map (fun f -> fst (lambda_depth f)) fields

let assert_depths msg expected fields =
  assert_equal ~msg ~printer:(fun ds -> String.concat "," (List.map string_of_int ds))
    expected (depths fields)

let test_classic_three_slot _ =
  let fields = entry_fields classic_guest in
  assert_equal ~msg:"classic guest must keep the exact 3-slot entry" 3
    (List.length fields);
  assert_depths "init/tick/fb_info are unary closures" [ 1; 1; 1 ] fields

let test_extended_eight_slot _ =
  let fields = entry_fields extended_guest in
  assert_equal ~msg:"extended guest must emit all 8 slots" 8 (List.length fields);
  assert_depths "init_net/net_tick are ternary curried; the rest unary"
    [ 1; 1; 1; 1; 1; 1; 3; 3 ] fields;
  assert_bool "no absent-slot zeros in a fully extended guest"
    (List.for_all (fun f -> not (is_int_zero f)) fields);
  let body i = snd (lambda_depth (List.nth fields i)) in
  assert_bool "key_down (slot 3) sequences void result to unit"
    (is_seq_to_unit (body 3));
  assert_bool "key_up (slot 4) sequences void result to unit"
    (is_seq_to_unit (body 4));
  assert_bool "sound_ptr (slot 5) returns its result directly"
    (not (is_seq_to_unit (body 5)));
  assert_bool "init_net (slot 6) sequences void result to unit"
    (is_seq_to_unit (body 6));
  assert_bool "net_tick (slot 7) returns frame count directly"
    (not (is_seq_to_unit (body 7)))

let test_sound_only_six_slot _ =
  let source =
    classic_guest ^ "void *doom_guest_sound_ptr(void) { return g_fb; }\n"
  in
  let fields = entry_fields source in
  assert_equal ~msg:"sound_ptr alone grows the entry to 6 slots" 6
    (List.length fields);
  assert_bool "absent key_down slot is integer 0" (is_int_zero (List.nth fields 3));
  assert_bool "absent key_up slot is integer 0" (is_int_zero (List.nth fields 4));
  assert_bool "present sound_ptr slot is a closure"
    (match List.nth fields 5 with U.Lambda _ -> true | _ -> false)

let test_net_only_eight_slot _ =
  let source =
    classic_guest
    ^ "int doom_guest_net_tick(int t, int a, int b) { (void)t; (void)a; (void)b; g_frames++; return g_frames; }\n"
  in
  let fields = entry_fields source in
  assert_equal ~msg:"net_tick alone grows the entry to 8 slots" 8
    (List.length fields);
  assert_bool "absent key_down slot is integer 0" (is_int_zero (List.nth fields 3));
  assert_bool "absent sound_ptr slot is integer 0" (is_int_zero (List.nth fields 5));
  assert_bool "absent init_net slot is integer 0" (is_int_zero (List.nth fields 6));
  assert_depths "net_tick is a ternary curried closure" [ 3 ]
    [ List.nth fields 7 ]

(* ---------- G7 export_loop forwarding + G4 big image ---------- *)

let export_loop_guest = {|
static int counter;
[[uplcrane::export_loop]] int my_init(int ptr, int len) { counter = ptr + len; return counter; }
[[uplcrane::export_loop]] void my_tick(int frame) { counter = frame; }
struct fb { int ptr; int frame; };
[[uplcrane::export_loop]] struct fb my_fb(void) { struct fb r; r.ptr = 0; r.frame = counter; return r; }
|}

let test_export_loop_forwards _ =
  let fields = entry_fields export_loop_guest in
  assert_equal ~msg:"export_loop entry has 3 slots" 3 (List.length fields);
  assert_depths "export_loop slots are unary host closures" [ 1; 1; 1 ] fields;
  let body i = snd (lambda_depth (List.nth fields i)) in
  (* init destructures the host Constr 0 [ptr, len] (Case), instead of
     dispatching with all-zero user args. *)
  assert_bool "init slot destructures host Constr arg"
    (match body 0 with U.Case _ -> true | _ -> false);
  (* fb_info lowers the struct return to a nested Constr 0. *)
  assert_bool "fb_info slot builds a nested Constr 0"
    (term_contains_constr0 (body 2))

let big_image_guest = {|
static unsigned char big[2 * 1024 * 1024];
static unsigned char big2[1024 * 1024];
int doom_guest_init(int ptr, int len) { (void)ptr; (void)len; return big[0] + big2[0]; }
void doom_guest_tick(int frame) { big[0] = (char)frame; }
int doom_guest_fb_ptr(void) { return 0; }
|}

let test_big_image_compiles _ =
  (* G4: a >1 MiB static+BSS image no longer rejects; the entry
     keeps the classic 3-slot doom shape. *)
  let fields = entry_fields big_image_guest in
  assert_equal ~msg:"big-image guest keeps 3-slot entry" 3 (List.length fields)

(* ---------- live snes-host drive (guarded, doom-test convention) ---------- *)

(* R3 sweep: sibling uplcrane-snes paths resolve via [$SNES_REPO] /
   [$UPLCRANE_SNes_REPO], relative sibling candidates, then the
   historical absolute path; absent assets skip cleanly. *)
let sibling_candidate name rel =
  let exe_dir = Filename.dirname Sys.executable_name in
  let cands =
    [ Filename.concat ("../" ^ name) rel;
      Filename.concat exe_dir ("../../../../../" ^ name ^ "/" ^ rel);
      "/Users/angerman/Projects/zw3rk/" ^ name ^ "/" ^ rel ]
  in
  match List.find_opt Sys.file_exists cands with
  | Some hit -> hit
  | None -> List.hd cands

let snes_repo () =
  match Sys.getenv_opt "SNES_REPO" with
  | Some p -> p
  | None ->
      (match Sys.getenv_opt "UPLCRANE_SNES_REPO" with
       | Some p -> p
       | None -> sibling_candidate "uplcrane-snes" "")

let default_snes_host =
  Filename.concat (snes_repo ()) "target/release/snes-host"

let default_testrom =
  Filename.concat (snes_repo ()) "snes/build/testrom.sfc"

let resolve_env_or_default env default =
  match Sys.getenv_opt env with
  | Some p ->
      if Sys.file_exists p then Some p
      else assert_failure (Printf.sprintf "%s=%s is set but missing" env p)
  | None -> if Sys.file_exists default then Some default else None

let built_uplcc =
  let path =
    Filename.concat (Filename.dirname Sys.executable_name)
      "../../src/uplc_c/uplcc_main.exe"
  in
  if Filename.is_relative path then Filename.concat (Sys.getcwd ()) path else path

let uplcc_bin () =
  match Sys.getenv_opt "UPLCC_BIN" with
  | Some p ->
      if Sys.file_exists p then Some p
      else assert_failure (Printf.sprintf "UPLCC_BIN=%s is set but missing" p)
  | None -> if Sys.file_exists built_uplcc then Some built_uplcc else None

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
  let buf = Buffer.create 8192 in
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

let exit_code_ok = function Unix.WEXITED 0 -> true | _ -> false

let remove_dir dir =
  let rec remove path =
    let st = Unix.lstat path in
    if st.Unix.st_kind = Unix.S_DIR then begin
      Array.iter
        (fun name ->
          if name <> "." && name <> ".." then
            remove (Filename.concat path name))
        (Sys.readdir path);
      Unix.rmdir path
    end else
      Unix.unlink path
  in
  try remove dir with _ -> ()

let live_guest = {|
static int g_frames;
static unsigned char g_fb[229376];
static short g_samples[1068];
void doom_guest_init(const void *p, int n) { (void)p; (void)n; g_frames = 0; }
void doom_guest_tick(int t) { (void)t; g_frames++; }
int doom_guest_net_tick(int t, int p1, int p2) {
  (void)t; (void)p1; (void)p2; g_frames++; return g_frames;
}
void doom_guest_init_net(const void *p, int n, int cfg) {
  (void)cfg; doom_guest_init(p, n);
}
void *doom_guest_fb_ptr(void) { return g_fb; }
int doom_guest_gametic(void) { return g_frames; }
void doom_guest_key_down(int k) { (void)k; }
void doom_guest_key_up(int k) { (void)k; }
void *doom_guest_sound_ptr(void) { return g_samples; }
|}

let test_mem_size_cli _ =
  match uplcc_bin () with
  | None -> skip_if true "uplcc binary not found"
  | Some uplcc ->
      let dir = Filename.temp_file "uplc_c_v2_memsize_" "" in
      Unix.unlink dir;
      Unix.mkdir dir 0o755;
      Fun.protect ~finally:(fun () -> remove_dir dir) (fun () ->
          let src = Filename.concat dir "big_guest.c" in
          Out_channel.with_open_text src (fun oc -> output_string oc big_image_guest);
          let flat = Filename.concat dir "big_guest.flat" in
          let status, out =
            run_capture 120.0
              [| uplcc; "compile"; "--target"; "uplcrane-v2"; "--mem-size"; "32m";
                 "--flat"; "-o"; flat; src |]
          in
          assert_bool ("--mem-size 32m compile failed: " ^ out) (exit_code_ok status);
          let status, out =
            run_capture 120.0
              [| uplcc; "compile"; "--target"; "uplcrane-v2"; "--mem-size"; "bogus";
                 "--flat"; "-o"; flat; src |]
          in
          assert_bool "--mem-size bogus must be rejected"
            (not (exit_code_ok status) && contains out "--mem-size"))

let test_snes_host_live _ =
  let host = resolve_env_or_default "SNES_HOST_BIN" default_snes_host in
  let rom = resolve_env_or_default "SNES_TESTROM" default_testrom in
  match (host, rom, uplcc_bin ()) with
  | Some host, Some rom, Some uplcc ->
      let dir = Filename.temp_file "uplc_c_v2_entry_" "" in
      Unix.unlink dir;
      Unix.mkdir dir 0o755;
      Fun.protect ~finally:(fun () -> remove_dir dir) (fun () ->
          let src = Filename.concat dir "stub_guest.c" in
          Out_channel.with_open_text src (fun oc -> output_string oc live_guest);
          let flat = Filename.concat dir "stub_guest.flat" in
          let status, out =
            run_capture 120.0
              [| uplcc; "compile"; "--target"; "uplcrane-v2"; "--cpp";
                 "-D__UPLC_V2__"; "--flat"; "-o"; flat; src |]
          in
          if not (exit_code_ok status) then
            assert_failure ("uplcc stub guest compile failed: " ^ out);
          let status, out =
            run_capture 120.0
              [| host; "--flat"; flat; "--rom"; rom; "--frames=120"; "--audio" |]
          in
          if not (exit_code_ok status) then
            assert_failure ("snes-host stub run failed: " ^ out);
          assert_bool ("expected 120 lockstep frames to land: " ^ out)
            (contains out "frames=120 gametic=120");
          assert_bool ("expected zero-framebuffer SHA-256 at 120: " ^ out)
            (contains out
               "fb_sha256_at_120=d2a23a7de3af6bf70d164a0ce45201371aca7624e30079d30cccab1cb6cf52e3");
          assert_bool ("expected drained zero audio checksum: " ^ out)
            (contains out "audio_sample_checksum=0"))
  | _ ->
      skip_if true
        "sibling uplcrane-snes snes-host/testrom absent (set SNES_HOST_BIN/SNES_TESTROM)";
      assert_failure "unreachable"

let () =
  run_test_tt_main
    ("uplC uplcrane-v2 entry ABI"
     >::: [ "__builtin_va_list parse" >:: test_va_list_parse;
            "__builtin_va_list compiles" >:: test_va_list_compiles;
            "classic 3-slot entry unchanged" >:: test_classic_three_slot;
            "extended 8-slot entry arities/returns" >:: test_extended_eight_slot;
            "sound-only 6-slot entry" >:: test_sound_only_six_slot;
            "net-only 8-slot entry" >:: test_net_only_eight_slot;
            "export_loop forwards host args" >:: test_export_loop_forwards;
            "big image (>1MiB) compiles" >:: test_big_image_compiles;
            "--mem-size cli" >:: test_mem_size_cli;
            "snes-host live stub (lockstep+audio)" >:: test_snes_host_live ])
