(** Native PureDOOM end-to-end (v0.9.0 M2 part 2).

    Compiles the sibling uplcrane checkout's [doom_guest.c] natively
    through [uplcc compile --target uplcrane-v2 --cpp
    -D__UPLC_V2__ --flat] and executes the resulting flat program
    live on [doom-host --tics 2000 --verify-ref].  The run must be
    bit-identical to the wasm reference: [verify-ref: PASS], final
    gametic 1958, and the expected framebuffer SHA-256, with startup
    strictly under 2000 ms and sustained FPS at least 35.

    Binary/source resolution: [$DOOM_GUEST_C], [$DOOM_WAD],
    [$DOOM_HOST_BIN], [$UPLCC_BIN] else the sibling uplcrane
    checkout / the built [uplcc_main.exe] (same convention as
    [test_uplc_c_v2_diff.ml]).  Set-but-missing env vars fail
    loudly; absent sibling assets skip cleanly. *)

open OUnit2

(* R3: the sibling uplcrane checkout is configurable — [$UPLCRANE_REPO]
   wins, then the relative sibling [../uplcrane] (cwd- and
   executable-relative), then the historical absolute path as a last
   candidate.  Absent assets skip cleanly on other hosts. *)
let exe_dir = Filename.dirname Sys.executable_name

let first_existing_or_first = function
  | [] -> ""
  | [ p ] -> p
  | p :: rest ->
      (match List.find_opt Sys.file_exists (p :: rest) with
       | Some hit -> hit
       | None -> p)

let sibling_dir name =
  first_existing_or_first
    [ Filename.concat ".." name;
      Filename.concat exe_dir ("../../../../../" ^ name);
      "/Users/angerman/Projects/zw3rk/" ^ name ]

let uplcrane_repo () =
  match Sys.getenv_opt "UPLCRANE_REPO" with
  | Some p -> p
  | None -> sibling_dir "uplcrane"

let default_doom_guest_c =
  Filename.concat (uplcrane_repo ()) "doom/c/doom_guest.c"

let default_doom_wad =
  Filename.concat (uplcrane_repo ()) "doom/assets/freedoom1.wad"

let default_doom_host =
  Filename.concat (uplcrane_repo ()) "target/release/doom-host"

let resolve_env_or_default env default =
  match Sys.getenv_opt env with
  | Some p ->
      if Sys.file_exists p then Some p
      else assert_failure (Printf.sprintf "%s=%s is set but missing" env p)
  | None -> if Sys.file_exists default then Some default else None

let doom_guest_c () = resolve_env_or_default "DOOM_GUEST_C" default_doom_guest_c
let doom_wad () = resolve_env_or_default "DOOM_WAD" default_doom_wad
let doom_host_bin () = resolve_env_or_default "DOOM_HOST_BIN" default_doom_host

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

let parse_float_at s start =
  let len = String.length s in
  let rec go j =
    if j >= len then j
    else
      let c = s.[j] in
      if (c >= '0' && c <= '9') || c = '.' || c = '-' then go (j + 1) else j
  in
  let stop = go start in
  float_of_string (String.sub s start (stop - start))

let startup_ms out =
  match find_sub out "startup: " with
  | None -> assert_failure ("no startup time in doom-host output: " ^ out)
  | Some i -> parse_float_at out (i + String.length "startup: ")

let sustained_fps out =
  match find_sub out " FPS sustained" with
  | None -> assert_failure ("no sustained FPS in doom-host output: " ^ out)
  | Some i ->
      let rec back j =
        if j < 0 then assert_failure ("no FPS value in output: " ^ out)
        else if out.[j] = '(' then j + 1
        else back (j - 1)
      in
      parse_float_at out (back (i - 1))

(* The prebuilt legacy uplcrane doom-host caps the entry at 3 fields;
   the uplcrane-snes doom-host accepts the 8-slot extended entry the
   native PureDOOM guest emits.  Prefer it when present (the mini
   guest test below uses the same convention); [$DOOM_HOST_BIN] wins. *)
let mini_host_bin () =
  let snes =
    Filename.concat (sibling_dir "uplcrane-snes")
      "target/release/doom-host"
  in
  match Sys.getenv_opt "DOOM_HOST_BIN" with
  | Some _ -> doom_host_bin ()
  | None -> if Sys.file_exists snes then Some snes else doom_host_bin ()

let test_doom_native _ =
  match (doom_guest_c (), doom_wad (), mini_host_bin (), uplcc_bin ()) with
  | Some guest, Some wad, Some host, Some uplcc ->
      let dir = Filename.temp_file "uplc_c_v2_doom_" "" in
      Unix.unlink dir;
      Unix.mkdir dir 0o755;
      Fun.protect ~finally:(fun () -> remove_dir dir) (fun () ->
          let flat = Filename.concat dir "doom_native.flat" in
          let status, out =
            run_capture 600.0
              [| uplcc; "compile"; "--target"; "uplcrane-v2"; "--cpp";
                 "-D__UPLC_V2__"; "--flat"; "-o"; flat; guest |]
          in
          if not (exit_code_ok status) then
            assert_failure ("uplcc doom_guest.c compile failed: " ^ out);
          let size =
            if Sys.file_exists flat then (Unix.stat flat).Unix.st_size else 0
          in
          assert_bool
            (Printf.sprintf "doom_native.flat missing or empty (size %d)" size)
            (size > 0);
          let status, out =
            run_capture 600.0
              [| host; "--tics"; "2000"; "--verify-ref"; "--wad"; wad;
                 "--flat"; flat |]
          in
          if not (exit_code_ok status) then
            assert_failure ("doom-host failed: " ^ out);
          assert_bool ("expected 'verify-ref: PASS' in: " ^ out)
            (contains out "verify-ref: PASS");
          assert_bool ("expected 'final gametic: 1958' in: " ^ out)
            (contains out "final gametic: 1958");
          assert_bool
            ("expected framebuffer SHA-256 "
             ^ "e1763d711afedc0d47f327a7dd7094eaf210f64d2355d4add5d688477004d82e"
             ^ " in: " ^ out)
            (contains out
               ("framebuffer SHA-256: "
                ^ "e1763d711afedc0d47f327a7dd7094eaf210f64d2355d4add5d688477004d82e"));
          let startup = startup_ms out in
          assert_bool
            (Printf.sprintf "startup %.1f ms must be < 2000.0 ms" startup)
            (startup < 2000.0);
          let fps = sustained_fps out in
          assert_bool
            (Printf.sprintf "sustained FPS %.2f must be >= 35.0" fps)
            (fps >= 35.0))
  | _ ->
      skip_if true
        "sibling PureDOOM/doom-host assets absent (doom_guest.c / freedoom1.wad / doom-host / uplcc)";
      assert_failure "unreachable"

(* Regression: an in-body function declaration ([void target(void);]
   inside [wipe_step]) declares no variable and must not shadow the
   function.  Before the fix it materialised as an uninitialised local
   slot, so [target()] dispatched indirectly through garbage frame
   contents, clamped to the last table leaf ([doom_guest_net_tick],
   [called = 99]) instead of running [target] ([called = 42]).  In
   PureDOOM this was the [V_MarkRect] declaration inside
   [wipe_ScreenWipe]: every melt-wipe tic invoked the guest's last
   export leaf, skipping the 42-tic wipe (gametic 2000 vs 1958). *)
let mini_inbody_decl_source =
  "int called;\n"
  ^ "int gametic;\n"
  ^ "int maketic;\n"
  ^ "int is_wiping;\n"
  ^ "int steps;\n"
  ^ "static unsigned char fb[256000];\n"
  ^ "void target(void) { called = 42; }\n"
  ^ "void wipe_step(void) { void target(void); target();"
  ^ " if (--steps <= 0) is_wiping = 0; }\n"
  ^ "void normal_step(void) { gametic++; maketic++; }\n"
  ^ "void force_update(void) { if (is_wiping) wipe_step();"
  ^ " else normal_step(); }\n"
  ^ "void doom_guest_init(const void *w, int l) { (void)w; (void)l;"
  ^ " called = 0; gametic = 0; maketic = 0; steps = 3; is_wiping = 1; }\n"
  ^ "void doom_guest_tick(int t) { (void)t; force_update(); }\n"
  ^ "unsigned char *doom_guest_fb_ptr(void) { return fb; }\n"
  ^ "int doom_guest_gametic(void) { return called; }\n"
  ^ "int doom_guest_net_tick(int a, int b, int c) { (void)a; (void)b;"
  ^ " (void)c; called = 99; return 0; }\n"

let test_inbody_fn_decl _ =
  match (doom_wad (), mini_host_bin (), uplcc_bin ()) with
  | Some wad, Some host, Some uplcc ->
      let dir = Filename.temp_file "uplc_c_v2_inbody_" "" in
      Unix.unlink dir;
      Unix.mkdir dir 0o755;
      Fun.protect ~finally:(fun () -> remove_dir dir) (fun () ->
          let src = Filename.concat dir "mini.c" in
          let oc = open_out src in
          output_string oc mini_inbody_decl_source;
          close_out oc;
          let flat = Filename.concat dir "mini.flat" in
          let status, out =
            run_capture 120.0
              [| uplcc; "compile"; "--target"; "uplcrane-v2"; "--flat";
                 "-o"; flat; src |]
          in
          if not (exit_code_ok status) then
            assert_failure ("uplcc mini compile failed: " ^ out);
          let status, out =
            run_capture 120.0
              [| host; "--tics"; "10"; "--wad"; wad; "--flat"; flat |]
          in
          if not (exit_code_ok status) then
            assert_failure ("doom-host mini failed: " ^ out);
          assert_bool
            ("expected 'final gametic: 42' (in-body decl must not shadow "
             ^ "target; garbage dispatch would yield 99) in: " ^ out)
            (contains out "final gametic: 42"))
  | _ ->
      skip_if true
        "sibling doom-host assets absent (freedoom1.wad / doom-host / uplcc)";
      assert_failure "unreachable"

let () =
  run_test_tt_main
    ("uplC uplcrane-v2 native PureDOOM doom-host"
     >::: [ "doom_guest_native_2000_tics" >:: test_doom_native;
            "inbody_fn_decl_no_shadow" >:: test_inbody_fn_decl ])
