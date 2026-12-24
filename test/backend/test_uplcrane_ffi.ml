(** uplcrane substrate (v0.8.0 Wave 1A): 26 builtins, 3-tier effect
    safety, 4-layer on-chain guardrail wall, [Foreign_ffi], [Uplc_pp]
    fixes, flat tags, [uplcrane eval] parsing, and [Backend_config]
    targets/entry modes. *)

open OUnit2

module U = Cabol_uplc.Uplc_ast
module PP = Cabol_uplc.Uplc_pp
module Opt = Cabol_uplc.Optimize
module Lvl = Cabol_common.Optimization_level
module BC = Cabol_backend.Backend_config
module FF = Cabol_backend.Foreign_ffi
module ER = Cabol_backend.Eval_reference

let contains haystack needle =
  let n = String.length needle in
  let rec find i =
    i + n <= String.length haystack
    && (String.sub haystack i n = needle || find (i + 1))
  in
  find 0

let ffi_builtins =
  [
    (U.FfiOpen, 101, U.Pure_may_fail);
    (U.FfiSym, 102, U.Pure_may_fail);
    (U.FfiCall, 103, U.Impure_io_mem);
    (U.FfiAlloc, 104, U.Impure_io_mem);
    (U.FfiFree, 105, U.Impure_io_mem);
    (U.FfiRead, 106, U.Impure_io_mem);
    (U.FfiWrite, 107, U.Impure_io_mem);
    (U.FfiLoad32, 108, U.Impure_io_mem);
    (U.FfiStore32, 109, U.Impure_io_mem);
    (U.FfiLoadI8, 110, U.Impure_io_mem);
    (U.FfiStore8, 111, U.Impure_io_mem);
    (U.FfiLoadU8, 112, U.Impure_io_mem);
    (U.FfiLoad16, 113, U.Impure_io_mem);
    (U.FfiStore16, 114, U.Impure_io_mem);
    (U.FfiLoad64, 115, U.Impure_io_mem);
    (U.FfiStore64, 116, U.Impure_io_mem);
    (U.F32Add, 117, U.Pure_total);
    (U.F32Sub, 118, U.Pure_total);
    (U.F32Mul, 119, U.Pure_total);
    (U.F32Div, 120, U.Pure_total);
    (U.F32Lt, 121, U.Pure_total);
    (U.F64Add, 122, U.Pure_total);
    (U.F64Sub, 123, U.Pure_total);
    (U.F64Mul, 124, U.Pure_total);
    (U.F64Div, 125, U.Pure_total);
    (U.F64Lt, 126, U.Pure_total);
  ]

let test_classifier _ =
  List.iter
    (fun (b, tag, eff) ->
      assert_equal ~msg:(Printf.sprintf "tag %d" tag) (Some tag)
        (U.uplcrane_tag b);
      assert_equal
        ~msg:(Printf.sprintf "effect %s" (U.string_of_builtin b))
        eff (U.effect_of_fun b);
      assert_bool "is_ffi_builtin"
        (U.is_ffi_builtin b))
    ffi_builtins;
  (* Sample Cardano builtins. *)
  assert_equal U.Pure_total (U.effect_of_fun U.AddInteger);
  assert_equal U.Pure_may_fail (U.effect_of_fun U.DivideInteger);
  assert_equal U.Pure_may_fail (U.effect_of_fun U.HeadList);
  assert_equal U.Pure_total (U.effect_of_fun U.DropList);
  assert_equal None (U.uplcrane_tag U.AddInteger);
  (* Textual names match upstream uplcrane exactly. *)
  assert_equal "ffiOpen" (U.string_of_builtin U.FfiOpen);
  assert_equal "ffiLoadI8" (U.string_of_builtin U.FfiLoadI8);
  assert_equal "f32Add" (U.string_of_builtin U.F32Add);
  assert_equal "f64Lt" (U.string_of_builtin U.F64Lt)

let test_may_fail _ =
  List.iter
    (fun (b, _, eff) ->
      let mf = Cabol_uplc.Builtin_domain.may_fail b in
      match eff with
      | U.Pure_total ->
          assert_bool (Printf.sprintf "%s not may_fail" (U.string_of_builtin b))
            (not mf)
      | U.Pure_may_fail | U.Impure_io_mem ->
          assert_bool (Printf.sprintf "%s may_fail" (U.string_of_builtin b)) mf)
    ffi_builtins;
  assert_bool "divideInteger may_fail"
    (Cabol_uplc.Builtin_domain.may_fail U.DivideInteger);
  assert_bool "addInteger total"
    (not (Cabol_uplc.Builtin_domain.may_fail U.AddInteger))

(* Impure builtin occurrences in structural (evaluation-skeleton) order. *)
let impure_sequence term =
  let rec go acc = function
    | U.TLocated (_, t) -> go acc t
    | U.Builtin b ->
        if U.is_impure_builtin b then U.string_of_builtin b :: acc else acc
    | U.Apply (f, x) -> go (go acc f) x
    | U.Lambda (_, body) -> go acc body
    | U.Delay t | U.Force t -> go acc t
    | U.Constr (_, fields) -> List.fold_left go acc fields
    | U.Case (s, branches) -> List.fold_left go (go acc s) branches
    | U.Var _ | U.Constant _ | U.Error -> acc
  in
  go [] term

let count_builtin b term =
  let rec go n = function
    | U.TLocated (_, t) -> go n t
    | U.Builtin x -> n + (if x = b then 1 else 0)
    | U.Apply (f, x) -> go (go n f) x
    | U.Lambda (_, body) -> go n body
    | U.Delay t | U.Force t -> go n t
    | U.Constr (_, fields) -> List.fold_left go n fields
    | U.Case (s, branches) -> List.fold_left (go) (go n s) branches
    | U.Var _ | U.Constant _ | U.Error -> n
  in
  go 0 term

let int n = U.Constant (U.Integer (Z.of_int n))

let app b args = U.apply_builtin b args

let let_ name value body = U.Apply (U.Lambda (name, body), value)

let var name = U.Var name

(* ffiLoad32 -> ffiStore32 -> ffiLoad32 over one allocation. *)
let load_store_load =
  let p = U.Name ("p", 1) in
  let s = U.Name ("s", 2) in
  let l1 = U.Name ("l1", 3) in
  let l2 = U.Name ("l2", 4) in
  let_ p (app U.FfiAlloc [ int 64 ])
    (let_
       s
       (app U.FfiStore32 [ var p; int 0; int 7 ])
       (let_
          l1
          (app U.FfiLoad32 [ var p; int 0 ])
          (let_
             l2
             (app U.FfiLoad32 [ var p; int 0 ])
             (app U.AddInteger [ var l1; var l2 ]))))

let load_then_free =
  let p = U.Name ("p", 1) in
  let v = U.Name ("v", 2) in
  let_ p (app U.FfiAlloc [ int 64 ])
    (let_
       v
       (app U.FfiLoad32 [ var p; int 0 ])
       (app U.FfiFree [ var p ]))

let duplicate_alloc =
  let a = U.Name ("a", 1) in
  let b = U.Name ("b", 2) in
  let_ a (app U.FfiAlloc [ int 64 ])
    (let_ b (app U.FfiAlloc [ int 64 ]) (app U.AddInteger [ var a; var b ]))

let repeated_void =
  let p = U.Name ("p", 1) in
  let u1 = U.Name ("u1", 2) in
  let u2 = U.Name ("u2", 3) in
  let_ p (app U.FfiAlloc [ int 64 ])
    (let_ u1 (app U.FfiFree [ var p ]) (let_ u2 (app U.FfiFree [ var p ]) U.mk_unit))

let pure_inside_ffi =
  let x = U.Name ("x", 1) in
  let_ x (U.Apply (U.Lambda (U.Name ("y", 2), var (U.Name ("y", 2))), int 64))
    (app U.FfiAlloc [ var x ])

let test_optimizer_differential _ =
  let programs =
    [ ("load-store-load", load_store_load);
      ("load-then-free", load_then_free);
      ("duplicate-alloc", duplicate_alloc);
      ("repeated-void", repeated_void);
      ("pure-inside-ffi", pure_inside_ffi);
    ]
  in
  List.iter
    (fun (name, term) ->
      let base = impure_sequence term in
      List.iter
        (fun level ->
          let opt = Opt.optimize_at_level level term in
          assert_equal
            ~msg:
              (Printf.sprintf "%s impure order at %s" name
                 (Lvl.to_string level))
            base (impure_sequence opt))
        [ Lvl.O1; Lvl.O2; Lvl.O3 ])
    programs;
  (* Duplicate ffiAlloc(64) must NOT be CSE'd / deduplicated. *)
  List.iter
    (fun level ->
      let opt = Opt.optimize_at_level level duplicate_alloc in
      assert_equal ~msg:"two ffiAlloc survive" 2
        (count_builtin U.FfiAlloc opt);
      let opt = Opt.optimize_at_level level repeated_void in
      assert_equal ~msg:"two ffiFree survive" 2
        (count_builtin U.FfiFree opt))
    [ Lvl.O1; Lvl.O2; Lvl.O3 ];
  (* Cse.is_pure: false only on impure subtrees. *)
  assert_bool "impure not pure" (not (Cabol_uplc.Cse.is_pure duplicate_alloc));
  assert_bool "pure subexpr pure"
    (Cabol_uplc.Cse.is_pure (app U.AddInteger [ int 1; int 2 ]));
  let csed = Cabol_uplc.Cse.apply_cse duplicate_alloc in
  assert_equal ~msg:"apply_cse keeps both allocs" 2
    (count_builtin U.FfiAlloc csed);
  (* Pure redex inside an FFI program still beta-reduces away. *)
  let opt = Opt.optimize_at_level Lvl.O2 pure_inside_ffi in
  let rec count_lambda = function
    | U.TLocated (_, t) -> count_lambda t
    | U.Lambda _ -> 1
    | U.Apply (f, x) -> count_lambda f + count_lambda x
    | U.Delay t | U.Force t -> count_lambda t
    | U.Constr (_, fs) -> List.fold_left (fun a f -> a + count_lambda f) 0 fs
    | U.Case (s, bs) ->
        count_lambda s + List.fold_left (fun a f -> a + count_lambda f) 0 bs
    | U.Var _ | U.Constant _ | U.Builtin _ | U.Error -> 0
  in
  assert_bool "pure lambda beta-reduced"
    (count_lambda opt < count_lambda pure_inside_ffi);
  assert_equal 1 (count_builtin U.FfiAlloc opt)

let rec head_is_case = function
  | U.TLocated (_, t) -> head_is_case t
  | U.Case _ -> true
  | _ -> false

let test_compact_prelude _ =
  (* Four closed ffiAlloc bindings: prelude must not pack them. *)
  let names = List.init 4 (fun i -> U.Name ("v" ^ string_of_int i, 100 + i)) in
  let term =
    List.fold_right
      (fun n body -> let_ n (app U.FfiAlloc [ int 64 ]) body)
      names (var (List.hd names))
  in
  let packed = Cabol_uplc.Compact.prelude term in
  assert_bool "prelude does not pack Ffi bindings" (not (head_is_case packed));
  (* Z/self-pass shapes pack only outside uplcrane mode. *)
  let zlike i =
    let f = U.Name ("f", 200 + i) in
    U.Lambda
      ( f,
        U.Lambda
          ( U.Name ("x", 300 + i),
            U.Apply (var f, U.Constant (U.Integer (Z.of_int i))) ) )
  in
  let znames = List.init 4 (fun i -> U.Name ("z" ^ string_of_int i, 400 + i)) in
  let zterm2 =
    let rec build i acc =
      if i >= 4 then acc
      else
        let n = List.nth znames i in
        build (i + 1) (let_ n (zlike i) acc)
    in
    build 0 (var (List.hd znames))
  in
  let packed_uplcrane =
    Cabol_uplc.Compact.prelude ~closed_lambda:(fun _ -> true)
      ~uplcrane_mode:true zterm2
  in
  assert_bool "uplcrane prelude skips Z bindings"
    (not (head_is_case packed_uplcrane))

(* --- 4-layer guardrail wall --- *)

let ffi_program_term = app U.FfiAlloc [ int 64 ]

let ffi_program = U.mk_program ffi_program_term

let test_validator_gate _ =
  let errors =
    match Cabol_uplc.Validator.validate_program ffi_program with
    | Cabol_uplc.Validator.Invalid errors -> errors
    | Cabol_uplc.Validator.Valid ->
        assert_failure "Cardano validator must refuse ffiAlloc"
  in
  assert_bool "FFI-E4001 in validator errors"
    (List.exists
       (function
         | Cabol_uplc.Validator.UplcraneFfiNotAllowed U.FfiAlloc -> true
         | _ -> false)
       errors);
  (match
     Cabol_uplc.Validator.validate_program_gated
       ~allow_uplcrane_ffi:true ~allow_uplcrane_ext:false ffi_program
   with
  | Cabol_uplc.Validator.Valid -> ()
  | Cabol_uplc.Validator.Invalid errors ->
      assert_failure
        (Printf.sprintf "gated validator refused upstream ffi: %s"
           (String.concat "; "
              (List.map Cabol_uplc.Validator.string_of_validation_error
                 errors))));
  (* Ext builtin refused when only upstream allowed. *)
  let ext_prog = U.mk_program (app U.F32Add [ int 1; int 2 ]) in
  (match
     Cabol_uplc.Validator.validate_program_gated
       ~allow_uplcrane_ffi:true ~allow_uplcrane_ext:false ext_prog
   with
  | Cabol_uplc.Validator.Invalid errors ->
      assert_bool "ext refused on upstream gate"
        (List.exists
           (function
             | Cabol_uplc.Validator.UplcraneFfiNotAllowed _ -> true
             | _ -> false)
           errors)
  | Cabol_uplc.Validator.Valid ->
      assert_failure "upstream gate must refuse f32Add")

let test_structural_gate _ =
  let result =
    Cabol_uplc.Structural_validator.validate_structure ffi_program_term
  in
  assert_bool "structural refusal"
    (List.exists
       (function
         | Cabol_uplc.Structural_validator.UplcraneFfiNotAllowed "ffiAlloc" ->
             true
         | _ -> false)
       result.errors);
  let gated =
    Cabol_uplc.Structural_validator.validate_structure_gated
      ~allow_uplcrane_ffi:true ~allow_uplcrane_ext:false ffi_program_term
  in
  assert_bool "structural gated admits"
    (not
       (List.exists
          (function
            | Cabol_uplc.Structural_validator.UplcraneFfiNotAllowed _ -> true
            | _ -> false)
          gated.errors))

let test_pp_gate _ =
  let raised =
    try
      ignore (PP.string_of_program ffi_program);
      false
    with Failure msg ->
      String.length msg >= 9 && String.sub msg 0 9 = "FFI-E4001"
  in
  assert_bool "default pp refuses ffi (FFI-E4001)" raised;
  let text =
    PP.string_of_program_gated ~allow_uplcrane_ffi:true
      ~allow_uplcrane_ext:false ffi_program
  in
  assert_bool "gated pp prints ffiAlloc" (contains text "ffiAlloc")

let test_flat_gate _ =
  assert_equal None
    (Cabol_uplc.Flat_encode.encode_program (1, 0, 0) ffi_program_term);
  assert_bool "gated upstream encodes"
    (Cabol_uplc.Flat_encode.encode_program_gated ~allow_uplcrane_ffi:true
       ~allow_uplcrane_ext:false (1, 0, 0) ffi_program_term
     <> None);
  (* Every tag 101..126 encodes only under its gate tier. *)
  List.iter
    (fun (b, _tag, eff) ->
      let term = U.Builtin b in
      let upstream =
        Cabol_uplc.Flat_encode.encode_term_gated ~allow_uplcrane_ffi:true
          ~allow_uplcrane_ext:false term
      in
      let both =
        Cabol_uplc.Flat_encode.encode_term_gated ~allow_uplcrane_ffi:true
          ~allow_uplcrane_ext:true term
      in
      assert_bool "ext encodes with both gates" (both <> None);
      (match eff with
      | U.Impure_io_mem | U.Pure_may_fail when not (U.is_uplcrane_ext_builtin b) ->
          assert_bool "upstream encodes with ffi gate" (upstream <> None)
      | _ -> ()))
    ffi_builtins;
  (* Distinct tags give distinct encodings. *)
  let enc b =
    Cabol_uplc.Flat_encode.encode_term_gated ~allow_uplcrane_ffi:true
      ~allow_uplcrane_ext:true (U.Builtin b)
  in
  assert_bool "101 /= 110 encodings" (enc U.FfiOpen <> enc U.FfiLoadI8)

let test_eval_and_cost_refusals _ =
  (match
     ER.saturate_builtin U.FfiAlloc [ ER.VConst (U.Integer (Z.of_int 64)) ]
   with
  | ER.Unsupported msg ->
      assert_bool "FFI-E4001 in eval refusal" (contains msg "FFI-E4001")
  | _ -> assert_failure "Eval_reference must refuse ffiAlloc");
  (match ER.run ffi_program with
  | ER.Unsupported _ -> ()
  | _ -> assert_failure "Eval_reference.run must refuse ffiAlloc program");
  let raised =
    try
      ignore
        (Cabol_backend.Plutus_v3_cost_model.builtin_cost U.FfiAlloc [
           ER.VConst (U.Integer (Z.of_int 64));
         ]);
      false
    with Invalid_argument msg ->
      String.length msg >= 9 && String.sub msg 0 9 = "FFI-E4001"
  in
  assert_bool "cost model refuses ffi" raised;
  (* Eval_cost refuses through the shared target gate. *)
  let raised2 =
    try
      ignore (Cabol_backend.Eval_cost.run_program ffi_program []);
      false
    with Invalid_argument _ -> true
  in
  assert_bool "eval_cost refuses ffi" raised2;
  (* Shared rejection helper (also the CIP-57/compile seam). *)
  assert_bool "target_rejection Cardano"
    (FF.target_rejection BC.Cardano_uplc_v3 ffi_program_term <> None);
  assert_equal None
    (FF.target_rejection BC.Uplcrane_v1 ffi_program_term);
  assert_bool "target_rejection ext on v1"
    (FF.target_rejection BC.Uplcrane_v1 (U.Builtin U.F32Add) <> None)

let test_dap_refusal _ =
  let compiled =
    Cabol_dap.Dap_compile.
      {
        program =
          U.mk_program
            (U.Lambda
               ( U.Name ("ctx", 1),
                 app U.FfiAlloc [ int 64 ] ));
        source_map = None;
        spans = [];
        language_id = "test";
        source_path = "test.uplc";
      }
  in
  let t =
    Cabol_dap.Dap_engine.create compiled
      ~arg:(U.Data (U.I Z.zero))
  in
  match Cabol_dap.Dap_engine.continue_run t with
  | Cabol_dap.Dap_engine.Finished outcome -> (
      match outcome with
      | ER.Unsupported msg | ER.Failure msg ->
          assert_bool "dap refusal mentions FFI-E4001"
            (String.length msg >= 9 && String.sub msg 0 9 = "FFI-E4001")
      | ER.Success _ -> assert_failure "DAP must refuse ffiAlloc")
  | Cabol_dap.Dap_engine.Stopped _ ->
      assert_failure "DAP must terminate with refusal, not stop"

let test_cps_validator_gate _ =
  let module C = Cabol_cps.Cps_ast in
  let prog =
    {
      C.name = "ffi-test";
      params = [ "ctx" ];
      var_encodings = [];
      body =
        C.TLetCont
          ( "k",
            [ "x" ],
            C.THalt (C.TVar "x"),
            C.TPrimApp
              ( C.PFfiAlloc,
                [ C.TValue (C.VInteger (Z.of_int 64)) ],
                "k" ) );
    }
  in
  let check =
    Cabol_cps.Cps_validator.validate_program_gated
      ~allow_uplcrane_ffi:false ~allow_uplcrane_ext:false prog
  in
  assert_bool "CPS BE-FFI-TARGET issue"
    (List.exists
       (function Cabol_cps.Cps_validator.FfiTarget C.PFfiAlloc -> true | _ -> false)
       check.errors);
  let rendered =
    String.concat " "
      (List.map Cabol_cps.Cps_validator.string_of_issue check.errors)
  in
  assert_bool "FFI-E4001 rendered" (contains rendered "FFI-E4001");
  let allowed =
    Cabol_cps.Cps_validator.validate_program_gated
      ~allow_uplcrane_ffi:true ~allow_uplcrane_ext:false prog
  in
  assert_bool "CPS gated admits upstream"
    (not
       (List.exists
          (function
            | Cabol_cps.Cps_validator.FfiTarget _ -> true | _ -> false)
          allowed.errors))

let test_foreign_ffi _ =
  (* CIF parse/serialize round-trip. *)
  let cif =
    match FF.parse_cif "iis->v" with
    | Ok c -> c
    | Error e -> assert_failure ("parse iis->v: " ^ FF.string_of_abi_error e)
  in
  assert_equal "iis->v" (FF.string_of_cif cif);
  assert_equal 3 (List.length cif.cif_args);
  (* Target gate FFI-E4001. *)
  (match FF.validate_cif BC.Cardano_uplc_v3 cif with
  | Error e -> assert_equal "FFI-E4001" e.code
  | Ok () -> assert_failure "Cardano target must refuse CIF");
  (match FF.validate_cif BC.Uplcrane_v1 cif with
  | Ok () -> ()
  | Error e -> assert_failure ("v1 must accept iis->v: " ^ e.code));
  (* Variadic: FFI-E4005 on v1, allowed on ext. *)
  let variadic =
    match FF.parse_cif "s|i->i" with
    | Ok c -> c
    | Error e -> assert_failure ("parse variadic: " ^ e.code)
  in
  assert_bool "variadic flag" variadic.cif_variadic;
  assert_equal 1 variadic.cif_fixed;
  (match FF.validate_cif BC.Uplcrane_v1 variadic with
  | Error e -> assert_equal "FFI-E4005" e.code
  | Ok () -> assert_failure "v1 must refuse variadic");
  (match FF.validate_cif BC.Uplcrane_v1_ext variadic with
  | Ok () -> ()
  | Error e -> assert_failure ("ext must accept variadic: " ^ e.code));
  (* Callbacks: FFI-E4006 everywhere. *)
  let with_cb =
    { cif with cif_args = [ FF.Ffi_fn_ptr ]; cif_fixed = 1 }
  in
  (match FF.validate_cif BC.Uplcrane_v1_ext with_cb with
  | Error e -> assert_equal "FFI-E4006" e.code
  | Ok () -> assert_failure "callbacks must be refused");
  (* Unsupported widths: FFI-E4007 on v1, allowed on ext. *)
  let wide =
    match FF.parse_cif "c->i" with
    | Ok c -> c
    | Error e -> assert_failure ("parse c->i: " ^ e.code)
  in
  (match FF.validate_cif BC.Uplcrane_v1 wide with
  | Error e -> assert_equal "FFI-E4007" e.code
  | Ok () -> assert_failure "v1 must refuse i8 width");
  (match FF.validate_cif BC.Uplcrane_v1_ext wide with
  | Ok () -> ()
  | Error e -> assert_failure ("ext must accept i8: " ^ e.code));
  (* Reachability-filtered prologue. *)
  let mk_decl lib symbol cif_s =
    {
      FF.lib;
      symbol;
      cif =
        (match FF.parse_cif cif_s with Ok c -> c | Error _ -> cif);
    }
  in
  let decls =
    [
      mk_decl "raylib" "InitWindow" "iis->v";
      mk_decl "optional" "UnusedThing" "->i";
      mk_decl "raylib" "CloseWindow" "->v";
    ]
  in
  let hoisted =
    FF.hoisted_symbols
      [ ("raylib", "InitWindow"); ("raylib", "CloseWindow") ]
      decls
  in
  assert_equal 2 (List.length hoisted);
  let () = U.reset_names () in
  let bindings = FF.prologue_bindings hoisted in
  (* One handle (ffiOpen) for raylib + one sym per reachable symbol. *)
  let opens =
    List.filter
      (fun (_, t) -> U.term_contains_builtin (fun b -> b = U.FfiOpen) t)
      bindings
  in
  assert_equal 1 (List.length opens);
  assert_equal 3 (List.length bindings);
  (* ffi_call_term carries the CIF string. *)
  let handle = U.Name ("ffi_handle_raylib", 999) in
  let call =
    FF.ffi_call_term handle cif [ U.mk_data_integer 640 ]
  in
  assert_bool "ffi_call_term has ffiCall"
    (U.term_contains_builtin (fun b -> b = U.FfiCall) call)

let test_struct_layout _ =
  let fields =
    [
      { FF.f_name = "tag"; f_ty = FF.Ffi_u8 };
      { FF.f_name = "value"; f_ty = FF.Ffi_i32 };
      { FF.f_name = "count"; f_ty = FF.Ffi_u8 };
      { FF.f_name = "big"; f_ty = FF.Ffi_i64 };
    ]
  in
  let layout, total = FF.struct_layout fields in
  assert_equal [ (0, 1); (4, 4); (8, 1); (16, 8) ] layout;
  assert_equal 24 total;
  (* Extraction of the i32 field slices bytes [4, 8). *)
  let data_term = U.Var (U.Name ("resp", 42)) in
  let extracted = FF.extract_field_term fields "value" data_term in
  let text =
    PP.string_of_term_gated ~allow_uplcrane_ffi:true
      ~allow_uplcrane_ext:true extracted
  in
  assert_bool "sliceByteString used" (contains text "sliceByteString");
  assert_bool "unBData used" (contains text "unBData");
  (* Opaque passthrough is identity (zero-copy forwarding). *)
  assert_bool "opaque passthrough"
    (FF.opaque_passthrough data_term == data_term);
  (* Unknown field raises. *)
  let raised =
    try
      ignore (FF.extract_field_term fields "nope" data_term);
      false
    with Invalid_argument _ -> true
  in
  assert_bool "unknown field raises" raised

let test_pp_list_and_strings _ =
  let list_term =
    U.Constant
      (U.List (U.TyInteger, [ U.Integer (Z.of_int 1); U.Integer (Z.of_int 2) ]))
  in
  let text = PP.string_of_term list_term in
  assert_bool "non-empty list literal"
    (contains text "(con (list integer) [1, 2])");
  (* Cardano mode: control char fails loudly (existing DEF-A-09). *)
  let bell = Printf.sprintf "a%c007b" (Char.chr 0x07) in
  let raised =
    try
      ignore (PP.string_of_program (U.mk_program (U.Constant (U.String bell))));
      false
    with Failure _ -> true
  in
  assert_bool "Cardano control char fails" raised;
  (* Uplcrane mode: full \u00XX escape. *)
  let text2 =
    PP.string_of_program_gated ~allow_uplcrane_ffi:true
      ~allow_uplcrane_ext:false
      (U.mk_program (U.Constant (U.String bell)))
  in
  assert_bool "uplcrane control escape" (contains text2 "\\a");
  assert_bool "no unicode escape" (not (contains text2 "\\u"))

let test_eval_parser _ =
  assert_equal (Ok "Constant (Integer 0)")
    (FF.parse_uplcrane_eval_output "Ok(Constant (Integer 0))");
  assert_equal (Error "boom") (FF.parse_uplcrane_eval_output "Err(boom)");
  assert_bool "garbage is error"
    (match FF.parse_uplcrane_eval_output "noise" with
    | Error _ -> true
    | Ok _ -> false);
  assert_equal 0 (FF.uplcrane_exit_status "Ok(())");
  assert_equal 1 (FF.uplcrane_exit_status "Err(trap)");
  assert_equal 1 (FF.uplcrane_exit_status "")

let test_backend_config _ =
  assert_equal BC.Uplcrane_v1 (BC.target_of_string "uplcrane-v1");
  assert_equal BC.Uplcrane_v1_ext (BC.target_of_string "uplcrane-v1-ext");
  assert_equal BC.Uplcrane_v1 (BC.target_of_string "UPLCRANE_V1");
  assert_equal BC.Cardano_uplc_v3
    (BC.target_of_string "cardano-uplc-v3");
  assert_equal "uplcrane-v1" (BC.string_of_target BC.Uplcrane_v1);
  assert_bool "is_uplcrane" (BC.is_uplcrane_target BC.Uplcrane_v1);
  assert_bool "ext only on ext"
    (BC.allows_uplcrane_ext BC.Uplcrane_v1_ext
     && not (BC.allows_uplcrane_ext BC.Uplcrane_v1));
  assert_equal BC.Main_zero (BC.entry_mode_of_string "main-zero");
  assert_equal BC.Main_string (BC.entry_mode_of_string "main-string");
  assert_equal BC.Validator_v3 (BC.entry_mode_of_string "validator-v3");
  let default = BC.default () in
  assert_equal BC.Cardano_uplc_v3 default.target;
  assert_equal BC.Validator_v3 default.entry_mode;
  (* Shared --target/--flat extraction. *)
  (match
     BC.extract_target_flags ~value_options:[]
       [ "compile"; "--target"; "uplcrane-v1-ext"; "--flat"; "f.cabol" ]
   with
  | Ok (Some BC.Uplcrane_v1_ext, true, rest) ->
      assert_equal [ "compile"; "f.cabol" ] rest
  | Ok _ -> assert_failure "extract_target_flags shape"
  | Error (_, msg) -> assert_failure ("extract failed: " ^ msg));
  (match
     BC.extract_target_flags ~value_options:[] [ "--target=uplcrane-v1"; "x" ]
   with
  | Ok (Some BC.Uplcrane_v1, false, [ "x" ]) -> ()
  | _ -> assert_failure "attached --target= shape");
  (match BC.extract_target_flags ~value_options:[] [ "--target" ] with
  | Error (2, _) -> ()
  | _ -> assert_failure "missing --target value must be status 2")

let test_effect_classes_mirror _ =
  let module C = Cabol_cps.Cps_ast in
  assert_equal C.Impure_io_mem (C.effect_of_primop C.PFfiLoad32);
  assert_equal C.Pure_may_fail (C.effect_of_primop C.PFfiOpen);
  assert_equal C.Pure_total (C.effect_of_primop C.PF64Add);
  assert_bool "CPS ffi primop" (C.is_ffi_primop C.PFfiCall);
  assert_equal Cabol_backend.Cardano_ir.Pure_may_fail
    (Cabol_backend.Cardano_ir.effect_of_binop Cabol_backend.Cardano_ir.Div);
  assert_equal Cabol_backend.Cardano_ir.Pure_total
    (Cabol_backend.Cardano_ir.effect_of_binop Cabol_backend.Cardano_ir.Add)

(* Wave-5A 3a: same C symbol in two libraries must hoist both
   declarations, and every caller alias name must be bound. *)
let test_ffi_same_symbol _ =
  let mk_decl lib symbol =
    {
      FF.lib;
      symbol;
      cif =
        (match FF.parse_cif "->i" with
        | Ok c -> c
        | Error e -> assert_failure e.FF.message);
    }
  in
  let decls = [ mk_decl "libA" "foo"; mk_decl "libB" "foo" ] in
  (* -/+: reachability keyed by (lib, symbol) keeps both. *)
  let hoisted =
    FF.hoisted_symbols [ ("libA", "foo"); ("libB", "foo") ] decls
  in
  assert_equal 2 (List.length hoisted);
  let () = U.reset_names () in
  let na = U.fresh_name "ffi_sym_foo" in
  let nb = U.fresh_name "ffi_sym_foo" in
  let bindings =
    FF.prologue_bindings_named
      [ (("libA", "foo"), na); (("libB", "foo"), nb) ]
      hoisted
  in
  let bound_names = List.map fst bindings in
  assert_bool "libA alias bound" (List.mem na bound_names);
  assert_bool "libB alias bound" (List.mem nb bound_names);
  (* reg: two aliases for the same (lib, symbol) both bind. *)
  let named = [ (("libA", "foo"), na); (("libA", "foo"), nb) ] in
  let bindings2 =
    FF.prologue_bindings_named named [ mk_decl "libA" "foo" ]
  in
  let bound2 = List.map fst bindings2 in
  assert_bool "same-lib alias 1 bound" (List.mem na bound2);
  assert_bool "same-lib alias 2 bound" (List.mem nb bound2);
  (* -: an unrelated lib's symbol is not hoisted. *)
  assert_equal 0
    (List.length (FF.hoisted_symbols [ ("libC", "foo") ] decls))

let () =
  run_test_tt_main
    ("uplcrane-ffi-substrate"
     >::: [
           "effect classifier (26 builtins + Cardano samples)" >:: test_classifier;
           "Builtin_domain.may_fail tiers" >:: test_may_fail;
           "optimizer differential / CSE / pure-inside-ffi"
           >:: test_optimizer_differential;
           "Compact.prelude FFI + Z skip" >:: test_compact_prelude;
           "Validator gate (FFI-E4001)" >:: test_validator_gate;
           "Structural_validator gate" >:: test_structural_gate;
           "Uplc_pp fail-closed gate" >:: test_pp_gate;
           "Flat_encode tags + gate" >:: test_flat_gate;
           "Eval/cost refusals" >:: test_eval_and_cost_refusals;
           "DAP refusal" >:: test_dap_refusal;
           "CPS validator BE-FFI-TARGET" >:: test_cps_validator_gate;
           "Foreign_ffi CIF/ABI/prologue" >:: test_foreign_ffi;
           "struct layout + extraction" >:: test_struct_layout;
           "Uplc_pp list + control escapes" >:: test_pp_list_and_strings;
           "uplcrane eval output parser" >:: test_eval_parser;
           "Backend_config targets/entry/flags" >:: test_backend_config;
           "effect mirrors (CPS + Cardano_ir)" >:: test_effect_classes_mirror;
           "FFI same-symbol different-lib" >:: test_ffi_same_symbol;
         ])
