(** Live uplcrane end-to-end tests (v0.8.0 Wave 3A).

    Compile real UPLC ASTs through our optimizer + gated [Uplc_pp] /
    [Flat_encode.encode_program_gated] and execute them on the live
    [uplcrane] binary. Binary resolution: [$UPLCRANE_BIN] when set
    (failing loudly if set-but-missing), else the companion release
    binary in the sibling checkout; when neither exists every test
    skips. *)

open OUnit2

module U = Cabol_uplc.Uplc_ast
module PP = Cabol_uplc.Uplc_pp
module Opt = Cabol_uplc.Optimize
module Lvl = Cabol_common.Optimization_level
module FF = Cabol_backend.Foreign_ffi

let default_bin =
  "/Users/angerman/Projects/zw3rk/uplcrane/target/release/uplcrane"

let binary () =
  match Sys.getenv_opt "UPLCRANE_BIN" with
  | Some p ->
      if Sys.file_exists p then Some p
      else
        assert_failure
          (Printf.sprintf "UPLCRANE_BIN=%s is set but missing" p)
  | None -> if Sys.file_exists default_bin then Some default_bin else None

let bin_or_skip () =
  match binary () with
  | Some b -> b
  | None ->
      skip_if true "uplcrane binary not found";
      assert_failure "unreachable: skip_if raises"

(* Run [argv] with [env], capturing stdout; 30s deadline. *)
let run_with_env ~env argv =
  let rd, wr = Unix.pipe () in
  let pid = Unix.fork () in
  if pid = 0 then begin
    Unix.dup2 wr Unix.stdout;
    Unix.dup2 wr Unix.stderr;
    Unix.close rd;
    Unix.close wr;
    (try Unix.execve (Array.get argv 0) argv env
     with Unix.Unix_error _ -> ());
    exit 127
  end;
  Unix.close wr;
  let buf = Buffer.create 1024 in
  let chunk = Bytes.create 4096 in
  let deadline = Unix.gettimeofday () +. 30.0 in
  let rec loop () =
    if Unix.gettimeofday () > deadline then begin
      Unix.kill pid Sys.sigkill;
      ignore (Unix.waitpid [] pid);
      assert_failure "uplcrane subprocess timed out after 30s"
    end;
    let ready, _, _ = Unix.select [ rd ] [] [] 1.0 in
    if ready = [] then loop ()
    else
      match Unix.read rd chunk 0 (Bytes.length chunk) with
      | 0 -> ()
      | n ->
          Buffer.add_subbytes buf chunk 0 n;
          loop ()
  in
  loop ();
  Unix.close rd;
  let _, status = Unix.waitpid [] pid in
  (status, Buffer.contents buf)

let run_uplcrane args =
  let env = Array.of_list (Array.to_list (Unix.environment ())) in
  run_with_env ~env (Array.of_list (bin_or_skip () :: args))

let write_temp content suffix =
  let path = Filename.temp_file "uplcrane_live_" suffix in
  Out_channel.with_open_bin path (fun oc -> output_string oc content);
  path

let contains haystack needle =
  let n = String.length needle in
  let rec find i =
    i + n <= String.length haystack
    && (String.sub haystack i n = needle || find (i + 1))
  in
  find 0

(* Term builders *)
let int n = U.Constant (U.Integer (Z.of_int n))
let int64 n = U.Constant (U.Integer (Z.of_int64 n))
let app b args = U.apply_builtin b args
let var name = U.Var name
let let_ name value body = U.Apply (U.Lambda (name, body), value)
let nm s u = U.Name (s, u)
let string_bytes s = Bytes.of_string s

let data_int t = app U.IData [ t ]
let data_bytes b = app U.BData [ U.Constant (U.ByteString b) ]

let ffi_open lib = app U.FfiOpen [ U.mk_string lib ]
let ffi_sym handle sym = app U.FfiSym [ handle; U.mk_string sym ]

let ffi_call fn cif args =
  app U.FfiCall [ fn; U.mk_string cif; FF.data_list_term args ]

let ite cond then_ else_ =
  U.Force
    (U.Apply
       (U.Apply
          (U.Apply (U.Force (U.Builtin U.IfThenElse), cond), U.Delay then_),
        U.Delay else_))

let sqrt_term =
  let h = nm "h" 1 in
  let f = nm "fn" 2 in
  let_ h (ffi_open "")
    (let_ f (ffi_sym (var h) "sqrt")
       (ffi_call (var f) "D->D" [ data_int (int64 (Int64.bits_of_float 16.0)) ]))

let getenv_term name =
  let h = nm "h" 1 in
  let f = nm "fn" 2 in
  let_ h (ffi_open "")
    (let_ f (ffi_sym (var h) "getenv")
       (ffi_call (var f) "s->S" [ data_bytes (string_bytes name) ]))

let snprintf_term =
  let buf = nm "buf" 1 in
  let h = nm "h" 2 in
  let f = nm "fn" 3 in
  let n = nm "n" 4 in
  let_ buf (app U.FfiAlloc [ int 64 ])
    (let_ h (ffi_open "")
       (let_ f (ffi_sym (var h) "snprintf")
          (let_
             n
             (ffi_call (var f) "pzs|is->i"
                [
                  data_int (var buf);
                  data_int (int 64);
                  data_bytes (string_bytes "%d-%s");
                  data_int (int 42);
                  data_bytes (string_bytes "hi");
                ])
             (app U.FfiRead [ var buf; int 8 ]))))

let alloc_roundtrip_term =
  let p = nm "p" 1 in
  let s = nm "s" 2 in
  let v = nm "v" 3 in
  let_ p (app U.FfiAlloc [ int 64 ])
    (let_ s (app U.FfiStore32 [ var p; int 0; int 7 ])
       (let_ v (app U.FfiLoad32 [ var p; int 0 ])
          (let_ s (app U.FfiFree [ var p ]) (var v))))

let scalar_mem_term =
  (* ffiStore8/ffiLoadU8 at idx0, ffiLoad16/ffiStore16 at idx1 (bytes 2..3
     as i16 idx1), ffiStore64/ffiLoad64 at idx1: sum of the three reads. *)
  let p = nm "p" 1 in
  let u = nm "u" 2 in
  let a = nm "a" 3 in
  let u2 = nm "u2" 4 in
  let b = nm "b" 5 in
  let u3 = nm "u3" 6 in
  let c = nm "c" 7 in
  let_ p (app U.FfiAlloc [ int 64 ])
    (let_ u (app U.FfiStore8 [ var p; int 0; int 200 ])
       (let_ a (app U.FfiLoadU8 [ var p; int 0 ])
          (let_ u2 (app U.FfiStore16 [ var p; int 1; int 513 ])
             (let_ b (app U.FfiLoad16 [ var p; int 1 ])
                (let_ u3
                   (app U.FfiStore64 [ var p; int 1; int 123456789 ])
                   (let_ c (app U.FfiLoad64 [ var p; int 1 ])
                      (app U.AddInteger
                         [ app U.AddInteger [ var a; var b ]; var c ])))))))

let fp_term =
  (* f64Add(1.5,2.25)=3.75 bits; f64Mul(3.75bits,2.0bits)=7.5 bits;
     f64Lt(1.5,2.25)=True -> +1000. Total = bits(7.5) + 1000 or +0. *)
  let a = int64 (Int64.bits_of_float 1.5) in
  let b = int64 (Int64.bits_of_float 2.25) in
  let sum = app U.F64Add [ a; b ] in
  let prod = app U.F64Mul [ sum; int64 (Int64.bits_of_float 2.0) ] in
  let lt = app U.F64Lt [ a; b ] in
  let bonus = ite lt (int 1000) (int 0) in
  app U.AddInteger [ prod; bonus ]

let ldiv_term =
  let h = nm "h" 1 in
  let f = nm "fn" 2 in
  let r = nm "r" 3 in
  let fields =
    [
      { FF.f_name = "quot"; FF.f_ty = FF.Ffi_i64 };
      { FF.f_name = "rem"; FF.f_ty = FF.Ffi_i64 };
    ]
  in
  let_ h (ffi_open "")
    (let_ f (ffi_sym (var h) "ldiv")
       (let_
          r
          (ffi_call (var f) "ll->{ll}"
             [ data_int (int 17); data_int (int 5) ])
          (app U.AddInteger
             [
               app U.MultiplyInteger
                 [ FF.extract_field_term fields "quot" (var r); int 10 ];
               FF.extract_field_term fields "rem" (var r);
             ])))

(* Z-combinator countdown: count(n) = if n==0 then 0 else 1+count(n-1).
   Shape mirrors [Optimize.is_z_combinator]: [lam f. half half] with
   [half = lam x. f (lam v. x x v)], applied to [lam rec. lam n. body]. *)
let zloop_term =
  let f = nm "f" 1 in
  let x1 = nm "x" 2 in
  let v1 = nm "v" 3 in
  let x2 = nm "x" 4 in
  let v2 = nm "v" 5 in
  let rec_ = nm "rec" 6 in
  let n = nm "n" 7 in
  let half x v =
    U.Lambda
      ( x,
        U.Apply
          ( var f,
            U.Lambda (v, U.Apply (U.Apply (var x, var x), var v)) ) )
  in
  let z = U.Lambda (f, U.Apply (half x1 v1, half x2 v2)) in
  let body =
    ite
      (app U.EqualsInteger [ var n; int 0 ])
      (int 0)
      (app U.AddInteger
         [ int 1; U.Apply (var rec_, app U.SubtractInteger [ var n; int 1 ]) ])
  in
  let count_fn = U.Lambda (rec_, U.Lambda (n, body)) in
  U.Apply (U.Apply (z, count_fn), int 5)

(* Print [term] as a gated uplcrane program file and run it live. *)
let eval_term ?(level = Lvl.O0) ?(uplcrane_mode = false)
    ?(allow_ext = true) term =
  let optimized =
    if level = Lvl.O0 then term
    else Opt.optimize_at_level ~uplcrane_mode level term
  in
  let prog = U.mk_program ~version:(1, 1, 0) optimized in
  let text =
    PP.string_of_program_gated ~allow_uplcrane_ffi:true
      ~allow_uplcrane_ext:allow_ext prog
  in
  let path = write_temp text ".uplc" in
  let status, out = run_uplcrane [ "eval"; path; "--engine"; "fast" ] in
  (match status with Unix.WEXITED 0 -> () | _ -> assert_failure (Printf.sprintf "uplcrane eval failed (%s): %s" (match status with Unix.WEXITED c -> "exit " ^ string_of_int c | _ -> "signal") out));
  match FF.parse_uplcrane_eval_output out with
  | Ok inner -> inner
  | Error e -> assert_failure (Printf.sprintf "cannot parse uplcrane output %S: %s" out e)

let eval_term_env ~env term =
  let prog = U.mk_program ~version:(1, 1, 0) term in
  let text =
    PP.string_of_program_gated ~allow_uplcrane_ffi:true
      ~allow_uplcrane_ext:true prog
  in
  let path = write_temp text ".uplc" in
  let status, out =
    run_with_env ~env [| bin_or_skip (); "eval"; path; "--engine"; "fast" |]
  in
  (match status with Unix.WEXITED 0 -> () | _ -> assert_failure (Printf.sprintf "uplcrane eval(env) failed: %s" out));
  match FF.parse_uplcrane_eval_output out with
  | Ok inner -> inner
  | Error e -> assert_failure (Printf.sprintf "cannot parse uplcrane output %S: %s" out e)

let env_without name =
  Array.of_list
    (List.filter
       (fun entry ->
         not (String.starts_with ~prefix:(name ^ "=") entry))
       (Array.to_list (Unix.environment ())))

let assert_contains haystack needle =
  assert_bool
    (Printf.sprintf "expected %S in %S" needle haystack)
    (contains haystack needle)

let test_sqrt _ =
  let inner = eval_term sqrt_term in
  (* sqrt(16.0) bits via D/F64Bits, returned as Data Integer. *)
  assert_contains inner
    (Printf.sprintf "Integer(%Ld)" (Int64.bits_of_float 4.0))

let test_snprintf _ =
  let inner = eval_term ~allow_ext:true snprintf_term in
  (* ffiRead of the buffer: "42-hi\0..." *)
  assert_contains inner "ByteString([52, 50, 45, 104, 105, 0, 0, 0])"

let test_getenv _ =
  let present_name = "CABOL_UPLCRANE_LIVE_PRESENT" in
  let value = "hello-uplcrane" in
  (* Build the child env without mutating ours (OUnit checks). *)
  let env_with =
    Array.of_list
      (Array.to_list (env_without present_name)
       @ [ present_name ^ "=" ^ value ])
  in
  let inner = eval_term_env ~env:env_with (getenv_term present_name) in
  assert_contains inner "Constr(1, [Bytes([";
  (* bytes of the value *)
  assert_contains inner "104, 101, 108, 108, 111";
  let missing = "CABOL_UPLCRANE_LIVE_MISSING_9Z" in
  let inner2 = eval_term_env ~env:(env_without missing) (getenv_term missing) in
  assert_contains inner2 "Constr(0, [])"

let test_alloc_roundtrip _ =
  let inner = eval_term alloc_roundtrip_term in
  assert_contains inner "Integer(7)"

let test_scalar_memory _ =
  let inner = eval_term ~allow_ext:true scalar_mem_term in
  (* 200 (u8) + 513 (i16) + 123456789 (i64) = 123457502 *)
  assert_contains inner (Printf.sprintf "Integer(%d)" (200 + 513 + 123456789))

let test_fp _ =
  let inner = eval_term ~allow_ext:true fp_term in
  let expected = Int64.add (Int64.bits_of_float 7.5) 1000L in
  assert_contains inner (Printf.sprintf "Integer(%Ld)" expected)

let test_ldiv_struct _ =
  let inner = eval_term ldiv_term in
  (* quot=3 rem=2 -> 3*10+2 = 32 *)
  assert_contains inner "Integer(32)"

let test_flat_roundtrip _ =
  let prog = U.mk_program ~version:(1, 1, 0) alloc_roundtrip_term in
  match
    Cabol_uplc.Flat_encode.encode_program_gated ~allow_uplcrane_ffi:true
      ~allow_uplcrane_ext:true prog.version prog.term
  with
  | None -> assert_failure "gated flat encode refused alloc_roundtrip"
  | Some bytes ->
      let path = write_temp (Bytes.to_string bytes) ".flat" in
      let status, out = run_uplcrane [ "eval"; path; "--engine"; "fast" ] in
      (match status with Unix.WEXITED 0 -> () | _ -> assert_failure (Printf.sprintf "flat eval failed: %s" out));
      (match FF.parse_uplcrane_eval_output out with
       | Ok inner -> assert_contains inner "Integer(7)"
       | Error e -> assert_failure (Printf.sprintf "parse flat output %S: %s" out e))

let test_inspect_loop _ =
  let optimized = Opt.optimize_at_level ~uplcrane_mode:true Lvl.O3 zloop_term in
  let prog = U.mk_program ~version:(1, 1, 0) optimized in
  let text =
    PP.string_of_program_gated ~allow_uplcrane_ffi:true
      ~allow_uplcrane_ext:true prog
  in
  let path = write_temp text ".uplc" in
  let status, out = run_uplcrane [ "inspect"; path ] in
  (match status with Unix.WEXITED 0 -> () | _ -> assert_failure (Printf.sprintf "inspect failed: %s" out));
  assert_contains out "Loop(";
  (* and it computes 5 live *)
  let inner = eval_term ~level:Lvl.O3 ~uplcrane_mode:true zloop_term in
  assert_contains inner "Integer(5)"

let test_optimizer_differential _ =
  let cases =
    [
      ("load-store-load", alloc_roundtrip_term, "Integer(7)");
      ("scalar-memory", scalar_mem_term, "Integer(123457502)");
      ("fp", fp_term, Printf.sprintf "Integer(%Ld)" (Int64.add (Int64.bits_of_float 7.5) 1000L));
      ("zloop", zloop_term, "Integer(5)");
    ]
  in
  List.iter
    (fun (_name, term, expected) ->
       let o0 = eval_term ~level:Lvl.O0 term in
       let o3 = eval_term ~level:Lvl.O3 ~uplcrane_mode:true term in
       assert_equal ~msg:"O0 result" (assert_contains o0 expected; o0) o0;
       assert_contains o3 expected;
       (* identical runtime results: same integer payload *)
       let payload s =
         let i = String.index s '(' in
         String.sub s i (String.length s - i)
       in
         assert_equal (payload o0) (payload o3))
    cases;
  (* repeated void / stateful FFI: double-free guard is uplcrane-level;
     here: two stores then load sees the second value at O0 and O3. *)
  let store_twice =
    let p = nm "p" 1 in
    let u1 = nm "u1" 2 in
    let u2 = nm "u2" 3 in
    let_ p (app U.FfiAlloc [ int 64 ])
      (let_ u1 (app U.FfiStore32 [ var p; int 0; int 1 ])
         (let_ u2 (app U.FfiStore32 [ var p; int 0; int 9 ])
            (app U.FfiLoad32 [ var p; int 0 ])))
  in
  let o0 = eval_term ~level:Lvl.O0 store_twice in
  let o3 = eval_term ~level:Lvl.O3 ~uplcrane_mode:true store_twice in
  assert_contains o0 "Integer(9)";
  assert_contains o3 "Integer(9)"

let suite =
  "uplcrane-live" >::: [
    "sqrt" >:: test_sqrt;
    "snprintf-variadic" >:: test_snprintf;
    "getenv-nullable" >:: test_getenv;
    "alloc-roundtrip" >:: test_alloc_roundtrip;
    "scalar-memory" >:: test_scalar_memory;
    "fp-inline" >:: test_fp;
    "ldiv-struct" >:: test_ldiv_struct;
    "flat-roundtrip" >:: test_flat_roundtrip;
    "inspect-loop" >:: test_inspect_loop;
    "optimizer-differential" >:: test_optimizer_differential;
  ]

let () = run_test_tt_main suite
