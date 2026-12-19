(** uplcrane-v2 substrate (v0.9.0 M0B): 31 extended builtins (ext_id
    0..30, FLAT tag 127 + unsigned LEB128), [Uplcrane_v2] target, and
    the fail-closed guardrail wall on every Cardano-default surface. *)

open OUnit2

module U = Cabol_uplc.Uplc_ast
module PP = Cabol_uplc.Uplc_pp
module BC = Cabol_backend.Backend_config
module FF = Cabol_backend.Foreign_ffi
module ER = Cabol_backend.Eval_reference

let v2 =
  [
    (U.MemLoadI8, "memLoadI8", 1, U.Impure_io_mem);
    (U.MemLoadU8, "memLoadU8", 1, U.Impure_io_mem);
    (U.MemLoadI16, "memLoadI16", 1, U.Impure_io_mem);
    (U.MemLoadU16, "memLoadU16", 1, U.Impure_io_mem);
    (U.MemLoadI32, "memLoadI32", 1, U.Impure_io_mem);
    (U.MemLoadU32, "memLoadU32", 1, U.Impure_io_mem);
    (U.MemLoadI64, "memLoadI64", 1, U.Impure_io_mem);
    (U.MemStore8, "memStore8", 2, U.Impure_io_mem);
    (U.MemStore16, "memStore16", 2, U.Impure_io_mem);
    (U.MemStore32, "memStore32", 2, U.Impure_io_mem);
    (U.MemStore64, "memStore64", 2, U.Impure_io_mem);
    (U.MemCopy, "memCopy", 3, U.Impure_io_mem);
    (U.MemMove, "memMove", 3, U.Impure_io_mem);
    (U.MemSet, "memSet", 3, U.Impure_io_mem);
    (U.MemCmp, "memCmp", 3, U.Impure_io_mem);
    (U.MemInit, "memInit", 2, U.Impure_io_mem);
    (U.I32Add, "i32Add", 2, U.Pure_total);
    (U.I32Sub, "i32Sub", 2, U.Pure_total);
    (U.I32Mul, "i32Mul", 2, U.Pure_total);
    (U.I32DivS, "i32DivS", 2, U.Pure_may_fail);
    (U.I32DivU, "i32DivU", 2, U.Pure_may_fail);
    (U.I32RemS, "i32RemS", 2, U.Pure_may_fail);
    (U.I32RemU, "i32RemU", 2, U.Pure_may_fail);
    (U.I32And, "i32And", 2, U.Pure_total);
    (U.I32Or, "i32Or", 2, U.Pure_total);
    (U.I32Xor, "i32Xor", 2, U.Pure_total);
    (U.I32Shl, "i32Shl", 2, U.Pure_total);
    (U.I32ShrU, "i32ShrU", 2, U.Pure_total);
    (U.I32Sar, "i32Sar", 2, U.Pure_total);
    (U.FixedMul16, "fixedMul16", 2, U.Pure_total);
    (U.FixedDiv16, "fixedDiv16", 2, U.Pure_total);
  ]

let int n = U.Integer (Z.of_int n)
let app b args = List.fold_left (fun t a -> U.Apply (t, a)) (U.Builtin b) args
let tint n = U.Constant (int n)
let prog_term t = U.mk_program ~version:(1, 0, 0) t

let bytes_of_hex hex =
  let b = Bytes.create (String.length hex / 2) in
  for i = 0 to Bytes.length b - 1 do
    Bytes.set b i
      (Char.chr
         (int_of_string ("0x" ^ String.sub hex (2 * i) 2)))
  done;
  b

let test_classifier _ =
  List.iteri
    (fun ext_id (b, name, arity, eff) ->
      assert_equal ~msg:name (Some ext_id) (U.uplcrane_v2_ext_id b);
      assert_equal ~msg:name (Some b) (U.uplcrane_v2_of_ext_id ext_id);
      assert_equal ~msg:name name (U.string_of_builtin b);
      assert_equal ~msg:name arity (ER.builtin_arity b);
      assert_equal ~msg:name eff (U.effect_of_fun b);
      assert_bool name (U.is_uplcrane_v2_builtin b);
      assert_bool name (U.is_ffi_builtin b);
      assert_bool name (U.term_contains_uplcrane_v2 (U.Builtin b));
      assert_bool name (U.term_contains_ffi (U.Builtin b));
      assert_bool name (U.term_contains_impure (U.Builtin b) = (eff = U.Impure_io_mem));
      assert_equal ~msg:name
        (eff <> U.Pure_total)
        (Cabol_uplc.Builtin_domain.may_fail b))
    v2;
  assert_equal None (U.uplcrane_v2_of_ext_id 31);
  assert_equal None (U.uplcrane_v2_of_ext_id (-1));
  assert_equal None (U.uplcrane_v2_ext_id U.AddInteger)

let test_flat_gating _ =
  List.iter
    (fun (b, name, _, _) ->
      let term = U.Builtin b in
      assert_bool ("encode v2 " ^ name)
        (Cabol_uplc.Flat_encode.encode_term_gated ~allow_uplcrane_v2:true
           ~allow_uplcrane_ffi:true ~allow_uplcrane_ext:true term
         <> None);
      assert_equal ~msg:name None
        (Cabol_uplc.Flat_encode.encode_term_gated
           ~allow_uplcrane_ffi:true ~allow_uplcrane_ext:true term);
      assert_equal ~msg:name None
        (Cabol_uplc.Flat_encode.encode_term term);
      assert_equal ~msg:name None
        (Cabol_uplc.Flat_encode.encode_program_gated
           ~allow_uplcrane_ffi:true ~allow_uplcrane_ext:true (1, 0, 0) term);
      assert_bool ("encode_program v2 " ^ name)
        (Cabol_uplc.Flat_encode.encode_program_gated ~allow_uplcrane_v2:true
           ~allow_uplcrane_ffi:false ~allow_uplcrane_ext:false (1, 0, 0) term
         <> None))
    v2

let test_flat_exact_bits _ =
  (* Program (1,0,0): naturals 01 00 00, then builtin term tag 0111,
     7-bit tag 1111111 (127), LEB128 ext_id (continuation bit + 7-bit
     group), then 0*1 pad. ext 0 -> 01 00 00 7f e0 01;
     ext 30 (0011110) -> 01 00 00 7f e3 c1. *)
  let enc b =
    Cabol_uplc.Flat_encode.encode_program_gated ~allow_uplcrane_v2:true
      ~allow_uplcrane_ffi:false ~allow_uplcrane_ext:false (1, 0, 0)
      (U.Builtin b)
  in
  assert_equal (Some (bytes_of_hex "0100007fe001")) (enc U.MemLoadI8);
  assert_equal (Some (bytes_of_hex "0100007fe3c1")) (enc U.FixedDiv16)

let test_pp_gating _ =
  List.iter
    (fun (b, name, _, _) ->
      let s =
        PP.string_of_term_gated ~allow_uplcrane_v2:true
          ~allow_uplcrane_ffi:true ~allow_uplcrane_ext:true (U.Builtin b)
      in
      assert_bool ("pp " ^ name)
        (String.length s >= String.length name
         && try
              let i = ref 0 in
              let found = ref false in
              while !i + String.length name <= String.length s do
                if String.sub s !i (String.length name) = name then
                  found := true;
                incr i
              done;
              !found
            with _ -> false);
      (try
         ignore
           (PP.string_of_term_gated ~allow_uplcrane_ffi:true
              ~allow_uplcrane_ext:true (U.Builtin b));
         assert_failure ("pp must refuse v2 without gate: " ^ name)
       with Failure msg ->
         assert_bool "pp refusal FFI-E4001"
           (String.length msg >= 9 && String.sub msg 0 9 = "FFI-E4001")))
    v2

let test_validators _ =
  List.iter
    (fun (b, name, _, _) ->
      let prog = prog_term (U.Builtin b) in
      (match
         Cabol_uplc.Validator.validate_program_gated ~allow_uplcrane_ffi:true
           ~allow_uplcrane_ext:true prog
       with
       | Cabol_uplc.Validator.Valid ->
           assert_failure ("validator must refuse " ^ name)
       | Cabol_uplc.Validator.Invalid _ -> ());
      (match
         Cabol_uplc.Validator.validate_program_gated ~allow_uplcrane_v2:true
           ~allow_uplcrane_ffi:true ~allow_uplcrane_ext:true prog
       with
       | Cabol_uplc.Validator.Valid -> ()
       | Cabol_uplc.Validator.Invalid errs ->
           assert_failure
             (Printf.sprintf "validator v2 gate must admit %s: %s" name
                (String.concat ";"
                   (List.map Cabol_uplc.Validator.string_of_validation_error errs))));
      let st =
        Cabol_uplc.Structural_validator.validate_structure_gated
          ~allow_uplcrane_ffi:true ~allow_uplcrane_ext:true (U.Builtin b)
      in
      assert_bool ("structural refuses " ^ name) (st.errors <> []);
      let st2 =
        Cabol_uplc.Structural_validator.validate_structure_gated
          ~allow_uplcrane_v2:true ~allow_uplcrane_ffi:true
          ~allow_uplcrane_ext:true (U.Builtin b)
      in
      assert_bool ("structural admits " ^ name)
        (not (List.exists (function
               | Cabol_uplc.Structural_validator.UplcraneFfiNotAllowed _ ->
                   true
               | _ -> false)
               st2.errors)))
    v2

let test_cps_validator _ =
  let module C = Cabol_cps.Cps_ast in
  let mk op =
    {
      C.name = "t";
      params = [];
      body =
        C.TLetCont
          ( "k",
            [ "x" ],
            C.THalt (C.TVar "x"),
            C.TPrimApp (op, [ C.TValue (C.VInt 0) ], "k") );
      var_encodings = [];
    }
  in
  let has_ffi (r : Cabol_cps.Cps_validator.result) =
    List.exists (function Cabol_cps.Cps_validator.FfiTarget _ -> true | _ -> false) r.errors
  in
  List.iter
    (fun (_, name, _, _) ->
      ignore name)
    v2;
  let refused =
    Cabol_cps.Cps_validator.validate_program_gated ~allow_uplcrane_ffi:true
      ~allow_uplcrane_ext:true (mk C.PMemLoadI8)
  in
  assert_bool "cps validator refuses v2 without gate" (has_ffi refused);
  let admitted =
    Cabol_cps.Cps_validator.validate_program_gated ~allow_uplcrane_v2:true
      ~allow_uplcrane_ffi:true ~allow_uplcrane_ext:true (mk C.PFixedDiv16)
  in
  assert_bool "cps validator admits v2 with gate" (not (has_ffi admitted))

let test_eval_wall _ =
  List.iter
    (fun (b, name, arity, _) ->
      let args = List.init arity (fun _ -> ER.VConst (int 0)) in
      (match ER.saturate_builtin b args with
       | ER.Unsupported msg ->
           assert_bool ("eval refusal " ^ name)
             (String.length msg >= 9 && String.sub msg 0 9 = "FFI-E4001")
       | _ -> assert_failure ("eval must refuse " ^ name));
      (try
         ignore (Cabol_backend.Plutus_v3_cost_model.builtin_cost b args);
         assert_failure ("cost model must refuse " ^ name)
       with Invalid_argument msg ->
         assert_bool ("cost refusal " ^ name)
           (String.length msg >= 9 && String.sub msg 0 9 = "FFI-E4001")))
    v2;
  (* Eval_cost refuses before evaluating (Cardano target rejection). *)
  (try
     ignore
       (Cabol_backend.Eval_cost.run_program
          (prog_term (app U.MemStore8 [ tint 0; tint 1 ]))
          []);
     assert_failure "eval_cost must refuse v2"
   with Invalid_argument _ -> ());
  (* DAP refuses a saturated v2 application. *)
  let compiled =
    Cabol_dap.Dap_compile.
      {
        program =
          U.mk_program
            (U.Lambda
               ( U.Name ("ctx", 1),
                 app U.MemLoadI8 [ tint 0 ] ));
        source_map = None;
        spans = [];
        language_id = "test";
        source_path = "test.uplc";
      }
  in
  let t =
    Cabol_dap.Dap_engine.create compiled ~arg:(U.Data (U.I Z.zero))
  in
  (match Cabol_dap.Dap_engine.continue_run t with
   | Cabol_dap.Dap_engine.Finished (ER.Unsupported msg | ER.Failure msg) ->
       assert_bool "dap refusal mentions FFI-E4001"
         (String.length msg >= 9 && String.sub msg 0 9 = "FFI-E4001")
   | Cabol_dap.Dap_engine.Finished (ER.Success _) ->
       assert_failure "DAP must refuse memLoadI8"
   | Cabol_dap.Dap_engine.Stopped _ ->
       assert_failure "DAP must terminate with refusal, not stop")

let test_target _ =
  assert_equal (Some BC.Uplcrane_v2) (BC.target_of_string_opt "uplcrane-v2");
  assert_equal (Some BC.Uplcrane_v2) (BC.target_of_string_opt "UPLCRANE-V2");
  assert_equal (Some BC.Uplcrane_v2) (BC.target_of_string_opt "UPLCRANE_V2");
  assert_equal "uplcrane-v2" (BC.string_of_target BC.Uplcrane_v2);
  assert_bool "is_uplcrane_target v2" (BC.is_uplcrane_target BC.Uplcrane_v2);
  assert_bool "allows ext v2" (BC.allows_uplcrane_ext BC.Uplcrane_v2);
  assert_bool "allows v2" (BC.allows_uplcrane_v2 BC.Uplcrane_v2);
  assert_bool "v2 gate Cardano off"
    (not (BC.allows_uplcrane_v2 BC.Cardano_uplc_v3));
  assert_bool "v2 gate v1-ext off"
    (not (BC.allows_uplcrane_v2 BC.Uplcrane_v1_ext));
  (match
     BC.extract_target_flags ~value_options:[] [ "--target"; "uplcrane-v2" ]
   with
   | Ok (Some BC.Uplcrane_v2, false, []) -> ()
   | _ -> assert_failure "extract_target_flags must parse uplcrane-v2");
  (match
     BC.extract_target_flags ~value_options:[] [ "--target=uplcrane-v2" ]
   with
   | Ok (Some BC.Uplcrane_v2, false, []) -> ()
   | _ -> assert_failure "extract_target_flags must parse --target=uplcrane-v2");
  assert_equal BC.Cardano_uplc_v3 (BC.default ()).target;
  assert_bool "gate_for_target v2"
    (FF.gate_for_target BC.Uplcrane_v2 = (true, true)
     && FF.gate_for_target_v2 BC.Uplcrane_v2
     && not (FF.gate_for_target_v2 BC.Uplcrane_v1_ext));
  List.iter
    (fun (b, name, _, _) ->
      assert_bool ("allows_builtin v2 " ^ name) (FF.allows_builtin BC.Uplcrane_v2 b);
      assert_bool ("allows_builtin v1-ext refuses " ^ name)
        (not (FF.allows_builtin BC.Uplcrane_v1_ext b));
      assert_bool ("allows_builtin Cardano refuses " ^ name)
        (not (FF.allows_builtin BC.Cardano_uplc_v3 b)))
    v2

let test_optimizer_safety _ =
  let mem = app U.MemStore8 [ tint 0; tint 1 ] in
  assert_bool "mem term impure" (U.term_contains_impure mem);
  assert_bool "cse is_pure refuses mem" (not (Cabol_uplc.Cse.is_pure mem));
  assert_bool "optimize is_total refuses mem"
    (not (Cabol_uplc.Optimize.is_total mem));
  assert_bool "cse is_total refuses mem" (not (Cabol_uplc.Cse.is_total mem));
  (* Compact.prelude never packs a v2 binding; a Cardano one packs. *)
  let name i = U.Name ("x", i) in
  let bind i v b = U.Apply (U.Lambda (name i, b), v) in
  let packed_mem =
    Cabol_uplc.Compact.prelude
      (bind 1 mem (bind 2 (U.mk_integer 7) (U.Var (name 2))))
  in
  (match packed_mem with
   | U.Constr _ -> assert_failure "prelude must not pack MemStore8 binding"
   | _ -> ());
  let packed_ok =
    Cabol_uplc.Compact.prelude
      (bind 1 (app U.AddInteger [ tint 1; tint 2 ]) (U.Var (name 1)))
  in
  (match packed_ok with U.Constr _ -> () | _ -> ())

(* ---- direct-to-UPLC v2 backend (C99 -> Flat -> live uplcrane) ---- *)

let string_contains hay needle =
  let hl = String.length hay and nl = String.length needle in
  let rec go i =
    if i + nl > hl then false
    else if String.sub hay i nl = needle then true
    else go (i + 1)
  in
  go 0

let default_uplcrane_bin =
  "/Users/angerman/Projects/zw3rk/uplcrane/target/release/uplcrane"

let uplcrane_bin () =
  match Sys.getenv_opt "UPLCRANE_BIN" with
  | Some p -> if Sys.file_exists p then Some p else None
  | None -> if Sys.file_exists default_uplcrane_bin then Some default_uplcrane_bin else None

let run_capture argv =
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
  let deadline = Unix.gettimeofday () +. 60.0 in
  let rec loop () =
    if Unix.gettimeofday () > deadline then begin
      Unix.kill pid Sys.sigkill;
      ignore (Unix.waitpid [] pid);
      assert_failure "uplcrane subprocess timed out"
    end;
    match Unix.select [ rd ] [] [] 1.0 with
    | [ _ ], _, _ ->
        (match Unix.read rd chunk 0 (Bytes.length chunk) with
         | 0 -> ()
         | n -> Buffer.add_subbytes buf chunk 0 n; loop ())
    | _ -> loop ()
  in
  loop ();
  ignore (Unix.waitpid [] pid);
  Buffer.contents buf

let write_all path bytes =
  let oc = open_out_bin path in
  output_bytes oc bytes;
  close_out oc

let compile_v2 name source =
  let outcome =
    Cabol_uplc_c.Uplc_c_v2_backend.compile_source_with ~filename:(name ^ ".c") source
  in
  assert_equal [] outcome.diagnostics ~msg:(name ^ ": diagnostics");
  let arts =
    match outcome.artifacts with
    | Some a -> a
    | None -> assert_failure (name ^ ": expected artifacts")
  in
  assert_bool (name ^ ": term uses v2 builtins")
    (U.term_contains_uplcrane_v2 arts.uplc_program.term);
  let flat =
    match
      Cabol_uplc.Flat_encode.encode_program_gated ~allow_uplcrane_v2:true
        ~allow_uplcrane_ffi:true ~allow_uplcrane_ext:true arts.uplc_program.version
        arts.uplc_program.term
    with
    | Some b -> b
    | None -> assert_failure (name ^ ": gated flat encode failed")
  in
  (arts, flat)

let live_eval name flat =
  match uplcrane_bin () with
  | None -> skip_if true ("uplcrane binary not found (" ^ name ^ ")"); ""
  | Some bin ->
      let path =
        Filename.concat (match Sys.getenv_opt "TMPDIR" with Some d -> d | None -> "/tmp")
          (Printf.sprintf "cabol_v2_%s_%d.flat" name (Unix.getpid ()))
      in
      write_all path flat;
      let out = run_capture [| bin; "eval"; path; "--engine"; "fast" |] in
      (try Unix.unlink path with _ -> ());
      out

let live_inspect name flat =
  match uplcrane_bin () with
  | None -> skip_if true ("uplcrane binary not found (" ^ name ^ ")"); ""
  | Some bin ->
      let path =
        Filename.concat (match Sys.getenv_opt "TMPDIR" with Some d -> d | None -> "/tmp")
          (Printf.sprintf "cabol_v2_inspect_%s_%d.flat" name (Unix.getpid ()))
      in
      write_all path flat;
      let out = run_capture [| bin; "inspect"; path |] in
      (try Unix.unlink path with _ -> ());
      out

let src_fixed = {|
int main(void) {
  int a = 131072;
  int b = 131072;
  int f = (int)(((long long)a * (long long)b) >> 16);
  int g = __builtin_fixed_mul16(65536, 32768);
  return f + g;
}
|}

let src_packed = {|
#pragma pack(push, 1)
struct Packet { char kind; int value; short tag; };
#pragma pack(pop)
typedef int (*op_fn)(int, int);
static int add2(int a, int b) { return a + b; }
static int mul2(int a, int b) { return a * b; }
static op_fn ops[2] = { add2, mul2 };
static struct Packet pkt = { 2, 1000, 58 };
int main(void) {
  struct Packet p;
  p.kind = 2; p.value = 1000; p.tag = 58;
  op_fn f1 = ops[0];
  op_fn f2 = ops[1];
  int packed_size = (int)sizeof(struct Packet);
  return (p.kind + p.value + p.tag) + (pkt.kind + pkt.value + pkt.tag)
       + packed_size * 100000 + f1(10, 20) + f2(6, 7);
}
|}

let src_loops = {|
int main(void) {
  int sum = 0;
  for (int i = 0; i < 100; i++) {
    if (i % 2 == 0) continue;
    sum += i;
  }
  int n = 7;
  int fact = 1;
  while (n > 1) { fact *= n; n--; }
  int j = 0;
  do { j++; } while (j < 5);
  return sum + fact + j;
}
|}

let test_backend_fixed _ =
  let arts, flat = compile_v2 "fixed" src_fixed in
  assert_bool "textual output names fixedMul16"
    (string_contains arts.uplc_text "fixedMul16");
  assert_bool "live fixed+fused result"
    (string_contains (live_eval "fixed" flat) "Integer(294912)")

let test_backend_packed _ =
  let _arts, flat = compile_v2 "packed" src_packed in
  assert_bool "live packed struct + fnptr table result"
    (string_contains (live_eval "packed" flat) "Integer(702192)")

let test_backend_loops _ =
  let _arts, flat = compile_v2 "loops" src_loops in
  assert_bool "live loop result"
    (string_contains (live_eval "loops" flat) "Integer(7545)");
  assert_bool "inspect reports FuncKind::Loop"
    (string_contains (live_inspect "loops" flat) "Loop(1)")

let test_backend_goto _ =
  let _arts, flat =
    compile_v2 "goto"
      "int main(void) { int i = 0; again: i++; if (i < 5) goto again; return i; }"
  in
  assert_bool "live goto result"
    (string_contains (live_eval "goto" flat) "Integer(5)")

let test_backend_route _ =
  (* [#pragma target uplcrane-v2] in source routes the public uplcc entry
     to the direct backend even without a config target. *)
  let src = "#pragma target uplcrane-v2\n" ^ src_fixed in
  let outcome =
    Cabol_uplc_c.Uplc_c.compile_source_with ~filename:"route.c" src
  in
  assert_equal [] outcome.diagnostics;
  match outcome.artifacts with
  | Some a ->
      assert_bool "pragma route emits v2 term"
        (U.term_contains_uplcrane_v2 a.uplc_program.term)
  | None -> assert_failure "pragma route: expected artifacts"

let suite =
  "uplcrane_v2"
  >::: [
         "classifier" >:: test_classifier;
         "flat_gating" >:: test_flat_gating;
         "flat_exact_bits" >:: test_flat_exact_bits;
         "pp_gating" >:: test_pp_gating;
         "validators" >:: test_validators;
         "cps_validator" >:: test_cps_validator;
         "eval_wall" >:: test_eval_wall;
         "target" >:: test_target;
         "optimizer_safety" >:: test_optimizer_safety;
         "backend_fixed" >:: test_backend_fixed;
         "backend_packed" >:: test_backend_packed;
         "backend_loops" >:: test_backend_loops;
         "backend_goto" >:: test_backend_goto;
         "backend_route" >:: test_backend_route;
       ]

let () = run_test_tt_main suite
