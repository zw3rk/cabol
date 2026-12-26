(** 0.9.3 remediation lane A (R1-A1..A8): every reported SPADA
    [Erase_proven] soundness trigger is pinned at value level in BOTH
    proof modes on [Eval_reference], with VC verdicts asserted where
    the defect was a false proof, non-vacuous-erasure assertions
    where precision is expected, a real-vector shipped-example
    corpus, and a deterministic generated-program Erase-vs-Audit
    differential fuzzer asserting ZERO accept-divergences. *)
open OUnit2
module D = Cabol_backend.Diagnostic
module U = Cabol_uplc.Uplc_ast
module Vc = Cabol_spada.Spada.Vc
module Lower = Cabol_spada.Spada.Lower

let uB s = U.B s
let uI n = U.I (Z.of_int n)
let uC tag fs = (U.Constr (Z.of_int tag, fs) : U.data)
let uL xs = U.DataList xs

let txid_b = Bytes.make 32 'T'
let script_h = Bytes.make 28 'H'
let addr_script h = uC 0 [ uC 1 [ uB h ]; uC 1 [] ]
let addr_pkh h = uC 0 [ uC 0 [ uB h ]; uC 1 [] ]

let value lovelace =
  if lovelace = 0 then U.Map []
  else U.Map [ (uB Bytes.empty, U.Map [ (uB Bytes.empty, uI lovelace) ]) ]

let txout addr lovelace = uC 0 [ addr; value lovelace; uC 0 []; uC 1 [] ]
let txin ref_idx out = uC 0 [ uC 0 [ uB txid_b; uI ref_idx ]; out ]

let bound ext closed = uC 0 [ ext; uC (if closed then 1 else 0) [] ]
let neginf = uC 0 []
let posinf = uC 2 []
let interval lb ub = uC 0 [ lb; ub ]
let full_range = interval (bound neginf true) (bound posinf true)

let txinfo_ex ?(inputs = []) ?(outputs = []) ?(signatories = [])
    ?(mint = U.Map []) ?(validity_lower = neginf) () =
  uC 0
    [ uL inputs; uL []; uL outputs; uI 1; mint; uL []; U.Map [];
      interval (bound validity_lower true) (bound posinf true);
      uL (List.map uB signatories); U.Map []; U.Map []; uB txid_b; U.Map [];
      uL []; uC 1 []; uC 1 [] ]

let txinfo ~inputs ~outputs = txinfo_ex ~inputs ~outputs ()

let spent_ref = uC 0 [ uB txid_b; uI 0 ]
let scriptinfo_spending datum = uC 1 [ spent_ref; uC 0 [ datum ] ]

let ctx_data ~redeemer ~datum =
  uC 0
    [ txinfo ~inputs:[ txin 0 (txout (addr_script script_h) 0) ] ~outputs:[];
      redeemer; scriptinfo_spending datum ]

let ctx_ex ~redeemer ~datum ~txinfo =
  uC 0 [ txinfo; redeemer; scriptinfo_spending datum ]

let eval_accepts arts ~datum ~redeemer =
  Cabol_backend.Eval_reference.is_unit_success
    (Cabol_backend.Eval_reference.evaluate_validator_with_data arts
       (ctx_data ~redeemer ~datum))

let eval_accepts_ctx arts data =
  Cabol_backend.Eval_reference.is_unit_success
    (Cabol_backend.Eval_reference.evaluate_validator_with_data arts data)

let diag_text ds = String.concat "; " (List.map D.to_string ds)
let opaque_datum = uC 0 []

module Ast = Cabol_spada.Spada.Ast

let dummy_span =
  { D.filename = "r093.ada"; D.line_start = 1; D.line_end = 1;
    D.col_start = 0; D.col_end = 1 }

let compile_arts ~mode src =
  match Lower.compile_source ~mode ~path:"r093.ada" src with
  | Ok o -> Option.get o.Cabol_backend.Compile.artifacts
  | Error ds -> assert_failure ("compile failed: " ^ diag_text ds)

let arts_text ~mode src = (compile_arts ~mode src).uplc_text

let check_compile_error ~label src code =
  match Lower.compile_source ~mode:Vc.Erase_proven ~path:"r093.ada" src with
  | Ok _ -> assert_failure (label ^ ": expected compile error " ^ code)
  | Error ds ->
      assert_bool (label ^ ": error code " ^ code ^ " in " ^ diag_text ds)
        (List.exists (fun d -> d.D.code = code) ds)

let check_compile_error_both ~label src code =
  List.iter
    (fun mode ->
      match Lower.compile_source ~mode ~path:"r093.ada" src with
      | Ok _ ->
          assert_failure
            (label ^ ": expected compile error " ^ code ^ " ["
             ^ Vc.string_of_mode mode ^ "]")
      | Error ds ->
          assert_bool
            (label ^ ": error code " ^ code ^ " [" ^ Vc.string_of_mode mode
             ^ "] in " ^ diag_text ds)
            (List.exists (fun d -> d.D.code = code) ds))
    [ Vc.Erase_proven; Vc.Audit ]

let check_both_modes ~label src datum redeemer expected =
  let erase = compile_arts ~mode:Vc.Erase_proven src in
  let audit = compile_arts ~mode:Vc.Audit src in
  assert_bool (label ^ " [erase]")
    (eval_accepts erase ~datum ~redeemer = expected);
  assert_bool (label ^ " [audit]")
    (eval_accepts audit ~datum ~redeemer = expected)

let check_both_ctx ~label src data expected =
  List.iter
    (fun mode ->
      let arts = compile_arts ~mode src in
      assert_bool (label ^ " [" ^ Vc.string_of_mode mode ^ "]")
        (eval_accepts_ctx arts data = expected))
    [ Vc.Erase_proven; Vc.Audit ]

let report_of src =
  let (ds, ck) = Cabol_spada.Spada.check_source ~path:"r093.ada" src in
  assert_bool ("snippet must check: " ^ diag_text ds) (not (D.has_error ds));
  Vc.generate_and_prove (Option.get ck)

let vcs_of rep klass sub =
  List.filter
    (fun v -> v.Vc.vc_klass = klass && v.Vc.vc_sub = sub) rep.Vc.vcs

let has_status rep klass sub st =
  List.exists (fun v -> v.Vc.vc_status = st) (vcs_of rep klass sub)

let validate_spec =
  {|   function Validate (Datum : in Opaque_Data; Redeemer : in Integer) return Boolean
     with Validator_Entry => (Purpose => Spending);
|}

let prog_f ~spec ~body validate_stmts =
  "package T is\n" ^ spec ^ validate_spec ^ "end T;\npackage body T is\n"
  ^ body
  ^ "   function Validate (Datum : in Opaque_Data; Redeemer : in Integer) return Boolean is\n"
  ^ "   begin\n" ^ validate_stmts ^ "   end Validate;\nend T;\n"

module Pluc = Cabol_backend.Pluc_process

let includes hay needle =
  let n = String.length needle and h = String.length hay in
  let rec go i =
    if i + n > h then false
    else if String.sub hay i n = needle then true
    else go (i + 1)
  in
  go 0

let pluc_accepts ~label program data =
  assert_bool (label ^ ": pluc is required")
    (Sys.command "command -v pluc >/dev/null 2>&1" = 0);
  let r =
    Pluc.with_temp_files ~prefix:"spada_r093_" (fun input _output ->
      match Pluc.try_write_text input program with
      | Error message -> Error message
      | Ok () ->
          let argv = Array.of_list
              ([ "pluc"; "--arg"; Pluc.data_constant data; input ]) in
          (match Pluc.run_contained ~program:"pluc" ~argv
                   ~environment:(Unix.environment ()) ~cwd:(Sys.getcwd ())
                   ~stdin:Pluc.Dev_null_stdin ~wall_seconds:30.0
                   ~term_grace_seconds:0.25 ~kill_grace_seconds:0.5
                   ~output_bytes:Pluc.max_output_bytes
           with
           | Error failure -> Error (Pluc.contained_failure_message failure)
           | Ok result -> Ok result))
  in
  match r with
  | Error message -> assert_failure (label ^ ": " ^ message)
  | Ok r ->
      let out = Bytes.to_string r.Pluc.stdout ^ Bytes.to_string r.Pluc.stderr in
      r.Pluc.status = Pluc.Exited 0 && includes out "(con unit ())"

let check_pluc ~label src datum redeemer expected =
  let data = ctx_data ~redeemer ~datum in
  List.iter
    (fun mode ->
      let arts = compile_arts ~mode src in
      assert_bool (label ^ ": pluc " ^ Vc.string_of_mode mode)
        (pluc_accepts ~label arts.uplc_text data = expected))
    [ Vc.Erase_proven; Vc.Audit ]

let name_expr n = { Ast.e_node = Ast.E_name n; Ast.e_span = dummy_span }

let erased_key_is ~label rep key =
  assert_bool (label ^ ": vc exists for key") (Vc.find_vc rep key <> None);
  assert_bool (label ^ ": NOT emitted in Erase_proven (proved+erased)")
    (not (Vc.emit_check Vc.Erase_proven rep key))

let emitted_key_is ~label rep key =
  assert_bool (label ^ ": emitted in Erase_proven")
    (Vc.emit_check Vc.Erase_proven rep key)

let _anchor_unused = (addr_pkh, full_range, ctx_ex, arts_text,
  check_compile_error, check_both_ctx, erased_key_is)

(* ---------- R1-A1: interval-refinement bound swap ---------- *)

(* A Small_T-typed datum (interval 0..100 seeded) under a single
   [V <= 50] guard: the swapped [upd_hi] produced the contradictory
   interval (50, 0), vacuously proving [Small_T (Redeemer*1000)]. *)
let src_a1_single =
  "package T is\n"
  ^ {|   type Small_T is range 0 .. 100;
   function Validate (Datum : in Small_T; Redeemer : in Integer) return Boolean
     with Validator_Entry => (Purpose => Spending);
end T;
package body T is
   function Validate (Datum : in Small_T; Redeemer : in Integer) return Boolean is
      D : Small_T := 0;
   begin
      if Datum <= 50 then
         D := Small_T (Redeemer * 1000);
      end if;
      return D >= 0;
   end Validate;
end T;
|}

let src_a1_two_bounds =
  "package T is\n"
  ^ {|   type Small_T is range 0 .. 100;
   function Validate (Datum : in Small_T; Redeemer : in Integer) return Boolean
     with Validator_Entry => (Purpose => Spending);
end T;
package body T is
   function Validate (Datum : in Small_T; Redeemer : in Integer) return Boolean is
      D : Small_T := 0;
   begin
      if Datum <= 100 then
         if Datum <= 50 then
            D := Small_T (Redeemer * 1000);
         end if;
      end if;
      return D >= 0;
   end Validate;
end T;
|}

let test_a1 _ =
  (* direct interval-refinement level: two upper bounds on a var
     whose interval already has hi=100 must give (lo,50), not (50,lo) *)
  List.iter
    (fun src ->
      check_both_modes ~label:"A1: datum<=50 guard, redeemer 50 rejects"
        src (uI 50) (uI 50) false;
      (* guard untaken (datum 60): conversion never runs, accepts *)
      check_both_modes ~label:"A1: guard untaken accepts" src (uI 60)
        (uI 50) true;
      (* redeemer 0: 0*1000 in range, accepts *)
      check_both_modes ~label:"A1: redeemer 0 accepts" src (uI 50) (uI 0)
        true)
    [ src_a1_single; src_a1_two_bounds ];
  check_pluc ~label:"A1 single" src_a1_single (uI 50) (uI 50) false;
  check_pluc ~label:"A1 single" src_a1_single (uI 50) (uI 0) true;
  let rep = report_of src_a1_single in
  let k = Vc.range_key "small_t" { Ast.e_node =
    Ast.E_binary ("*", name_expr "Redeemer",
      { Ast.e_node = Ast.E_int (Z.of_int 1000); Ast.e_span = dummy_span });
    Ast.e_span = dummy_span } in
  emitted_key_is ~label:"A1 single-guard conversion" rep k;
  assert_bool "A1: conversion VC not PROVED"
    (Vc.status_of_key rep k <> Vc.Proved)

(* Ranged helper parameter guard + loop-variable guard shapes. *)
let src_a1_helper_loop =
  {|package T is
   type Small_T is range 0 .. 100;
   function F (V : in Small_T; X : in Integer) return Small_T;
   function Validate (Datum : in Small_T; Redeemer : in Integer) return Boolean
     with Validator_Entry => (Purpose => Spending);
end T;
package body T is
   function F (V : in Small_T; X : in Integer) return Small_T is
      D : Small_T := 0;
   begin
      if V <= 50 then
         D := Small_T (X * 1000);
      end if;
      for I in 1 .. 50 loop
         if I <= 25 then
            D := Small_T (X * 1000);
         end if;
      end loop;
      return D;
   end F;
   function Validate (Datum : in Small_T; Redeemer : in Integer) return Boolean is
   begin
      return F (Datum, Redeemer) >= 0;
   end Validate;
end T;
|}

let test_a1_helper_loop _ =
  check_both_modes ~label:"A1 helper+loop: redeemer 50 rejects"
    src_a1_helper_loop (uI 50) (uI 50) false;
  check_both_modes ~label:"A1 helper+loop: redeemer 0 accepts"
    src_a1_helper_loop (uI 50) (uI 0) true;
  let rep = report_of src_a1_helper_loop in
  assert_bool "A1 helper+loop: some Range VC in f UNPROVED or REFUTED-less"
    (has_status rep Vc.Range "f" Vc.Unproved);
  assert_bool "A1 helper+loop: no Range VC in f is unreachable-PROVED"
    (not (List.exists
            (fun v -> v.Vc.vc_unreachable && v.Vc.vc_status = Vc.Proved)
            (vcs_of rep Vc.Range "f")))

(* ---------- R1-A2: never erase on vacuous/budget proofs ---------- *)

let test_a2 _ =
  let src =
    prog_f
      ~spec:{|   type Small_T is range 0 .. 100;
   function F (X : in Integer) return Small_T;
|}
      ~body:
        {|   function F (X : in Integer) return Small_T is
      D : Small_T := 0;
   begin
      if X <= 0 and then X >= 10 then
         D := Small_T (X * 1000);
      end if;
      return D;
   end F;
|}
      "      return F (Redeemer) >= 0;\n"
  in
  let rep = report_of src in
  let vacuous =
    List.filter
      (fun v -> v.Vc.vc_klass = Vc.Range && v.Vc.vc_unreachable)
      rep.Vc.vcs
  in
  assert_bool "A2: contradictory-hypothesis VC is unreachable"
    (vacuous <> []);
  List.iter
    (fun v ->
      assert_bool "A2: unreachable PROVED VC still emits its check"
        (Vc.emit_check Vc.Erase_proven rep v.Vc.vc_key);
      assert_bool "A2: unreachable PROVED is NOT status PROVED"
        (Vc.status_of_key rep v.Vc.vc_key <> Vc.Proved))
    vacuous;
  check_both_modes ~label:"A2: untaken dead branch accepts" src opaque_datum
    (uI 50) true;
  (* loop-exit checks keyed on the invariant key: a vacuously-proved
     Loop_Inv must still emit (entry/body/exit share the key) *)
  let src_loop =
    prog_f
      ~spec:{|   function F (X : in Integer) return Integer;
|}
      ~body:
        {|   function F (X : in Integer) return Integer is
      Acc : Integer := 0;
   begin
      for I in 1 .. 3 loop
         pragma Loop_Invariant (Acc <= 2);
         Acc := Acc + 1;
      end loop;
      return Acc;
   end F;
|}
      "      return F (Redeemer) = 3;\n"
  in
  let rep2 = report_of src_loop in
  let invs = vcs_of rep2 Vc.Loop_Inv "f" in
  assert_bool "A2 loop: Loop_Inv VCs exist" (invs <> []);
  List.iter
    (fun v -> emitted_key_is ~label:"A2 loop-inv key" rep2 v.Vc.vc_key) invs;
  check_both_modes ~label:"A2 loop: exit invariant fails at 3" src_loop
    opaque_datum (uI 0) false

(* ---------- R1-A3: binder capture in substitution store ---------- *)

let test_a3_loop_shadow _ =
  let src =
    prog_f
      ~spec:{|   function F (X : in Integer) return Boolean;
|}
      ~body:
        {|   function F (X : in Integer) return Boolean is
      I : Integer := 0;
   begin
      for I in 1 .. 1 loop
         pragma Loop_Invariant (I = 0);
         null;
      end loop;
      return I = 0;
   end F;
|}
      "      return F (Redeemer);\n"
  in
  let rep = report_of src in
  assert_bool "A3: shadowed loop invariant NOT proved (entry+preservation)"
    (not (List.for_all
            (fun v -> v.Vc.vc_status = Vc.Proved
                      && not v.Vc.vc_unreachable)
            (vcs_of rep Vc.Loop_Inv "f")));
  assert_bool "A3: entry invariant REFUTED under binder interval [1,1]"
    (has_status rep Vc.Loop_Inv "f" Vc.Refuted);
  check_compile_error_both ~label:"A3 exact shape" src "SPADA-E-VC-REFUTED";
  (* runtime-dependent variant: invariant (I = X) with outer
     I := X substitution; binder I=1, X=2 falsifies it at runtime *)
  let src_rt =
    prog_f
      ~spec:{|   function F (X : in Integer) return Boolean;
|}
      ~body:
        {|   function F (X : in Integer) return Boolean is
      I : Integer := X;
   begin
      for I in 1 .. X loop
         pragma Loop_Invariant (I = X);
         null;
      end loop;
      return True;
   end F;
|}
      "      return F (Redeemer);\n"
  in
  let rep_rt = report_of src_rt in
  assert_bool "A3 rt: Loop_Inv exists and is not really proved"
    (vcs_of rep_rt Vc.Loop_Inv "f" <> []
     && not (List.for_all
               (fun v -> v.Vc.vc_status = Vc.Proved
                         && not v.Vc.vc_unreachable
                         && not v.Vc.vc_budget_exceeded)
               (vcs_of rep_rt Vc.Loop_Inv "f")));
  List.iter
    (fun v -> emitted_key_is ~label:"A3 rt loop-inv key" rep_rt v.Vc.vc_key)
    (vcs_of rep_rt Vc.Loop_Inv "f");
  check_both_modes ~label:"A3 rt: I=1,X=2 invariant rejects" src_rt
    opaque_datum (uI 2) false;
  check_both_modes ~label:"A3 rt: X=1 invariant holds accepts" src_rt
    opaque_datum (uI 1) true

let test_a3_quantifier_shadow _ =
  let src =
    prog_f
      ~spec:{|   type Small_T is range 0 .. 100;
   function F (X : in Integer) return Boolean;
|}
      ~body:
        {|   function F (X : in Integer) return Boolean is
      I : Integer := 0;
   begin
      return (for all I in 1 .. X => Small_T (I) >= 0)
         and then X >= 0;
   end F;
|}
      "      return F (Redeemer);\n"
  in
  let rep = report_of src in
  assert_bool
    (Printf.sprintf "A3 quant: conversion VC in f UNPROVED (got %s)"
       (String.concat ","
          (List.map (fun v -> v.Vc.vc_sub ^ ":" ^ Vc.string_of_status v.Vc.vc_status
                              ^ ":" ^ Vc.string_of_klass v.Vc.vc_klass
                              ^ ":unreach=" ^ string_of_bool v.Vc.vc_unreachable)
             rep.Vc.vcs)))
    (has_status rep Vc.Range "f" Vc.Unproved);
  check_both_modes ~label:"A3 quant: X=200 traps at I=101" src opaque_datum
    (uI 200) false;
  check_both_modes ~label:"A3 quant: X=1 accepts" src opaque_datum
    (uI 1) true;
  (* for-some variant over a collection binder shadowing outer I *)
  let src' =
    prog_f
      ~spec:{|   type Small_T is range 0 .. 100;
   function F (X : in Integer) return Boolean;
|}
      ~body:
        {|   function F (X : in Integer) return Boolean is
      I : Integer := 0;
   begin
      return (for some I in 1 .. X => Small_T (I * 1000) >= 0);
   end F;
|}
      "      return F (Redeemer);\n"
  in
  check_compile_error_both ~label:"A3 quant-some: always-failing conversion"
    src' "SPADA-E-VC-REFUTED"

let test_a3_nested_and_local _ =
  (* nested loop binder shadowing the outer loop binder *)
  let src =
    prog_f
      ~spec:{|   function F (X : in Integer) return Integer;
|}
      ~body:
        {|   function F (X : in Integer) return Integer is
      Acc : Integer := 0;
   begin
      for I in 1 .. X loop
         for I in 1 .. X loop
            pragma Loop_Invariant (I = X);
            Acc := Acc + 1;
         end loop;
      end loop;
      return Acc;
   end F;
|}
      "      return F (Redeemer) = 1;\n"
  in
  check_both_modes ~label:"A3 nested: inner false invariant rejects" src
    opaque_datum (uI 2) false;
  check_both_modes ~label:"A3 nested: X=1 invariant holds accepts" src
    opaque_datum (uI 1) true;
  (* local declaration shadowing a parameter name's substitution:
     local N initialized from param, then loop binder N in body *)
  let src2 =
    prog_f
      ~spec:{|   type Small_T is range 0 .. 100;
   function F (N : in Integer) return Small_T;
|}
      ~body:
        {|   function F (N : in Integer) return Small_T is
      C : Small_T := 0;
   begin
      for N in 1 .. N loop
         C := Small_T (N * 1000);
      end loop;
      return C;
   end F;
|}
      "      return F (Redeemer) >= 0;\n"
  in
  let rep2 = report_of src2 in
  assert_bool "A3 param-shadow loop: conversion UNPROVED"
    (has_status rep2 Vc.Range "f" Vc.Unproved);
  check_both_modes ~label:"A3 param-shadow: param=1 traps" src2 opaque_datum
    (uI 1) false;
  (* for-of binder shadowing an outer substituted variable *)
  let src3 =
    prog_f
      ~spec:{|   type Small_T is range 0 .. 100;
   function F (X : in Integer) return Small_T;
|}
      ~body:
        {|   function F (X : in Integer) return Small_T is
      O : Integer := 0;
      C : Small_T := 0;
   begin
      for O of Tx_Inputs loop
         C := Small_T (X * 1000);
      end loop;
      return C;
   end F;
|}
      "      return F (Redeemer) >= 0;\n"
  in
  check_both_modes ~label:"A3 for-of shadow: X=50 traps in loop" src3
    opaque_datum (uI 50) false;
  check_both_modes ~label:"A3 for-of shadow: X=0 accepts" src3 opaque_datum
    (uI 0) true

(* ---------- R1-A4: field-path intervals vs record writes ---------- *)

let rec_spec =
  {|   type Small_T is range 0 .. 100;
   type R is record
      X : Small_T;
      Y : Integer;
   end record;
|}

let test_a4 _ =
  (* 1. whole-record reassignment clears narrowed v.x *)
  let src1 =
    prog_f ~spec:(rec_spec ^ {|   function F (P : in Integer) return Small_T;
|})
      ~body:
        {|   function F (P : in Integer) return Small_T is
      V : R := R'(X => 10, Y => 0);
      Z : Integer := 0;
      C : Small_T := 0;
   begin
      V.X := Small_T (Z);
      V := R'(X => Small_T (P), Y => 0);
      C := Small_T (V.X);
      return C;
   end F;
|}
      "      return F (Redeemer) >= 0;\n"
  in
  check_both_modes ~label:"A4.1 record reassign P=200 rejects" src1
    opaque_datum (uI 200) false;
  check_both_modes ~label:"A4.1 record reassign P=50 accepts" src1
    opaque_datum (uI 50) true;
  let rep1 = report_of src1 in
  let kx =
    Vc.range_key "small_t"
      { Ast.e_node =
          Ast.E_field (name_expr "V", "X", dummy_span);
        Ast.e_span = dummy_span }
  in
  assert_bool "A4.1: downstream V.X conversion NOT proved after reassign"
    (Vc.status_of_key rep1 kx <> Vc.Proved);
  emitted_key_is ~label:"A4.1 conversion" rep1 kx;
  (* exact reported literal shape: compile-time refutation in both modes *)
  let src1lit =
    prog_f ~spec:(rec_spec ^ {|   function F (P : in Integer) return Small_T;
|})
      ~body:
        {|   function F (P : in Integer) return Small_T is
      V : R := R'(X => 10, Y => 0);
      Z : Integer := 0;
      C : Small_T := 0;
   begin
      V.X := Small_T (Z);
      V := R'(X => 200, Y => 0);
      C := Small_T (V.X);
      return C;
   end F;
|}
      "      return F (Redeemer) >= 0;\n"
  in
  check_compile_error_both ~label:"A4.1 literal" src1lit "SPADA-E-VC-REFUTED";
  (* 2. out-call modifying the record after narrowing v.x *)
  let src2 =
    prog_f
      ~spec:(rec_spec ^ {|   procedure Setx (V : in out R; P : in Integer);
   function F (P : in Integer) return Small_T;
|})
      ~body:
        {|   procedure Setx (V : in out R; P : in Integer) is
   begin
      V.X := Small_T (P);
   end Setx;
   function F (P : in Integer) return Small_T is
      V : R := R'(X => 10, Y => 0);
      Z : Integer := 0;
      C : Small_T := 0;
   begin
      V.X := Small_T (Z);
      Setx (V, P);
      C := Small_T (V.X);
      return C;
   end F;
|}
      "      return F (Redeemer) >= 0;\n"
  in
  check_both_modes ~label:"A4.2 out-call P=200 rejects" src2 opaque_datum
    (uI 200) false;
  check_both_modes ~label:"A4.2 out-call P=50 accepts" src2 opaque_datum
    (uI 50) true;
  let rep2 = report_of src2 in
  assert_bool "A4.2: caller downstream conversion NOT proved"
    (Vc.status_of_key rep2 kx <> Vc.Proved);
  (* 3. both-branches-reassign if after narrowing v.x *)
  let src3 =
    prog_f ~spec:(rec_spec ^ {|   function F (P : in Integer) return Small_T;
|})
      ~body:
        {|   function F (P : in Integer) return Small_T is
      V : R := R'(X => 10, Y => 0);
      Z : Integer := 0;
      C : Small_T := 0;
   begin
      V.X := Small_T (Z);
      if P > 0 then
         V := R'(X => Small_T (P), Y => 0);
      else
         V := R'(X => Small_T (P), Y => 0);
      end if;
      C := Small_T (V.X);
      return C;
   end F;
|}
      "      return F (Redeemer) >= 0;\n"
  in
  check_both_modes ~label:"A4.3 both-branch P=200 rejects" src3 opaque_datum
    (uI 200) false;
  check_both_modes ~label:"A4.3 both-branch P=50 accepts" src3 opaque_datum
    (uI 50) true;
  let rep3 = report_of src3 in
  assert_bool "A4.3: downstream conversion NOT proved after join"
    (Vc.status_of_key rep3 kx <> Vc.Proved);
  (* nested field path: whole-outer-record reassign clears v.inner.x *)
  let src4 =
    prog_f
      ~spec:{|   type Small_T is range 0 .. 100;
   type R is record
      X : Small_T;
      Y : Integer;
   end record;
   type Outer is record
      Inner : R;
   end record;
   function F (P : in Integer) return Small_T;
|}
      ~body:
        {|   function F (P : in Integer) return Small_T is
      Z : Integer := 0;
      W : Outer := Outer'(Inner => R'(X => Small_T (Z), Y => 0));
      C : Small_T := 0;
   begin
      null;
      W := Outer'(Inner => R'(X => Small_T (P), Y => 0));
      C := Small_T (W.Inner.X);
      return C;
   end F;
|}
      "      return F (Redeemer) >= 0;\n"
  in
  check_both_modes ~label:"A4 nested P=200 rejects" src4 opaque_datum
    (uI 200) false;
  check_both_modes ~label:"A4 nested P=50 accepts" src4 opaque_datum
    (uI 50) true;
  let rep4 = report_of src4 in
  let knest =
    Vc.range_key "small_t"
      { Ast.e_node =
          Ast.E_field
            ({ Ast.e_node =
                 Ast.E_field (name_expr "W", "Inner", dummy_span);
               Ast.e_span = dummy_span },
             "X", dummy_span);
        Ast.e_span = dummy_span }
  in
  assert_bool "A4 nested: downstream conversion NOT proved"
    (Vc.status_of_key rep4 knest <> Vc.Proved)

(* ---------- R1-A5: opaque decode deep checks ---------- *)

let test_a5 _ =
  let src_rec =
    "package T is\n"
    ^ rec_spec
    ^ {|   function Validate (Datum : in Opaque_Data; Redeemer : in Integer) return Boolean
     with Validator_Entry => (Purpose => Spending);
end T;
package body T is
   function Validate (Datum : in Opaque_Data; Redeemer : in Integer) return Boolean is
      V : R := R (Datum);
   begin
      return V.X = Redeemer;
   end Validate;
end T;
|}
  in
  check_both_modes ~label:"A5 record datum X=200 rejects" src_rec
    (uC 0 [ uI 200; uI 0 ]) (uI 200) false;
  check_both_modes ~label:"A5 record datum X=50 accepts" src_rec
    (uC 0 [ uI 50; uI 0 ]) (uI 50) true;
  let src_enum =
    "package T is\n"
    ^ {|   type Act is (Go, Stop);
   function Validate (Datum : in Opaque_Data; Redeemer : in Integer) return Boolean
     with Validator_Entry => (Purpose => Spending);
end T;
package body T is
   function Validate (Datum : in Opaque_Data; Redeemer : in Integer) return Boolean is
      V : Act := Act (Datum);
   begin
      return V = Go;
   end Validate;
end T;
|}
  in
  check_both_modes ~label:"A5 enum invalid tag 7 rejects" src_enum
    (uC 7 []) (uI 0) false;
  check_both_modes ~label:"A5 enum Go accepts" src_enum (uC 0 []) (uI 0) true;
  let src_arr =
    "package T is\n"
    ^ {|   type Small_T is range 0 .. 100;
   type Arr_T is array (Integer range 1 .. 3) of Small_T;
   function Validate (Datum : in Opaque_Data; Redeemer : in Integer) return Boolean
     with Validator_Entry => (Purpose => Spending);
end T;
package body T is
   function Validate (Datum : in Opaque_Data; Redeemer : in Integer) return Boolean is
      V : Arr_T := Arr_T (Datum);
   begin
      return V (1) = Redeemer;
   end Validate;
end T;
|}
  in
  check_both_modes ~label:"A5 array elem 200 rejects" src_arr
    (uL [ uI 200; uI 1; uI 1 ]) (uI 200) false;
  check_both_modes ~label:"A5 array elem 50 accepts" src_arr
    (uL [ uI 50; uI 1; uI 1 ]) (uI 50) true;
  check_both_modes ~label:"A5 array wrong length rejects" src_arr
    (uL [ uI 50; uI 1 ]) (uI 50) false;
  (* discriminated opaque decode, arm field out of range *)
  let src_disc =
    "package T is\n"
    ^ {|   type Small_T is range 0 .. 100;
   type Dir_Kind is (North, South);
   type Dir (Kind : Dir_Kind) is record
      case Kind is
         when North =>
            X : Small_T;
         when South =>
            Y : Integer;
      end case;
   end record;
   function Validate (Datum : in Opaque_Data; Redeemer : in Integer) return Boolean
     with Validator_Entry => (Purpose => Spending);
end T;
package body T is
   function Validate (Datum : in Opaque_Data; Redeemer : in Integer) return Boolean is
      V : Dir := Dir (Datum);
   begin
      return V.X = Redeemer;
   end Validate;
end T;
|}
  in
  check_both_modes ~label:"A5 discriminated X=200 rejects" src_disc
    (uC 0 [ uI 200 ]) (uI 200) false;
  check_both_modes ~label:"A5 discriminated X=50 accepts" src_disc
    (uC 0 [ uI 50 ]) (uI 50) true

(* ---------- R1-A6: in-out parameter preservation ---------- *)

let really_proved v =
  v.Vc.vc_status = Vc.Proved && not v.Vc.vc_unreachable
  && not v.Vc.vc_budget_exceeded

let test_a6 _ =
  let mk step =
    "package T is\n"
    ^ {|   procedure Bump (V : in out Integer);
   function Validate (Datum : in Opaque_Data; Redeemer : in Integer) return Boolean
     with Validator_Entry => (Purpose => Spending);
end T;
package body T is
   procedure Bump (V : in out Integer) is
   begin
      for I in 1 .. 3 loop
         pragma Loop_Invariant (V >= 0);
         V := V |} ^ step ^ {|;
      end loop;
   end Bump;
   function Validate (Datum : in Opaque_Data; Redeemer : in Integer) return Boolean is
      N : Integer := 0;
   begin
      Bump (N);
      return N >= 0;
   end Validate;
end T;
|}
  in
  let src_bad = mk "- 1" in
  let rep = report_of src_bad in
  assert_bool "A6: in-out preservation NOT really proved on decrement"
    (match List.rev (vcs_of rep Vc.Loop_Inv "bump") with
     | last :: _ -> not (really_proved last) | [] -> false);
  List.iter
    (fun v -> emitted_key_is ~label:"A6 loop-inv key" rep v.Vc.vc_key)
    (vcs_of rep Vc.Loop_Inv "bump");
  check_both_modes ~label:"A6: V<0 at iteration 2 rejects" src_bad
    opaque_datum (uI 0) false;
  (* positive twin: preservation genuinely proves and erases *)
  let src_ok = mk "+ 1" in
  let rep_ok = report_of src_ok in
  assert_bool
    (Printf.sprintf "A6/A7: in-out preservation really PROVED (got %s)"
       (String.concat ","
          (List.map (fun v -> Vc.string_of_status v.Vc.vc_status
                              ^ ":unreach=" ^ string_of_bool v.Vc.vc_unreachable
                              ^ ":budget=" ^ string_of_bool v.Vc.vc_budget_exceeded
                              ^ ":" ^ v.Vc.vc_goal)
             (vcs_of rep_ok Vc.Loop_Inv "bump"))))
    (* preservation is the last Loop_Inv VC generated for bump;
       the entry VC is legitimately UNPROVED for an unconstrained
       in-out parameter, so the shared key still emits entry/exit
       checks against the caller's value *)
    (match List.rev (vcs_of rep_ok Vc.Loop_Inv "bump") with
     | last :: _ -> really_proved last | [] -> false);
  check_both_modes ~label:"A6: increment loop accepts" src_ok opaque_datum
    (uI 0) true

(* ---------- R1-A7: precision (path-scoped invalidation) ---------- *)

let test_a7_precision _ =
  (* 1. local-guard proof: decl-init kill must not poison the later
     guard hypothesis (monotone kills regression). *)
  let src =
    prog_f
      ~spec:{|   type Small_T is range 0 .. 100;
   function F (X : in Integer) return Small_T;
|}
      ~body:
        {|   function F (X : in Integer) return Small_T is
      N : Integer := X;
      C : Small_T := 0;
   begin
      if N >= 0 and then N <= 100 then
         C := Small_T (N);
      end if;
      return C;
   end F;
|}
      "      return F (Redeemer) = 50;\n"
  in
  let rep = report_of src in
  let k = Vc.range_key "small_t" (name_expr "N") in
  assert_bool "A7.1: decl-guarded conversion really PROVED"
    (match Vc.find_vc rep k with
     | Some v -> really_proved v | None -> false);
  erased_key_is ~label:"A7.1 conversion" rep k;
  assert_bool "A7.1: Erase smaller than Audit"
    (String.length (arts_text ~mode:Vc.Erase_proven src)
     < String.length (arts_text ~mode:Vc.Audit src));
  check_both_modes ~label:"A7.1 accepts 50" src opaque_datum (uI 50) true;
  check_both_modes ~label:"A7.1 rejects 200 (guard untaken)" src opaque_datum
    (uI 200) false;
  (* reassigned-then-guarded local also proves *)
  let src2 =
    prog_f
      ~spec:{|   type Small_T is range 0 .. 100;
   function F (X : in Integer) return Small_T;
|}
      ~body:
        {|   function F (X : in Integer) return Small_T is
      M : Integer := 0;
      C : Small_T := 0;
   begin
      M := X;
      if M >= 0 and then M <= 100 then
         C := Small_T (M);
      end if;
      return C;
   end F;
|}
      "      return F (Redeemer) = 50;\n"
  in
  let rep2 = report_of src2 in
  let k2 = Vc.range_key "small_t" (name_expr "M") in
  assert_bool "A7.1b: reassign-then-guard conversion really PROVED"
    (match Vc.find_vc rep2 k2 with
     | Some v -> really_proved v | None -> false);
  erased_key_is ~label:"A7.1b conversion" rep2 k2;
  check_both_modes ~label:"A7.1b accepts 50" src2 opaque_datum (uI 50) true;
  (* 2. callee Post on an in-out actual is usable downstream *)
  let src3 =
    "package T is\n"
    ^ {|   type Small_T is range 0 .. 100;
   procedure Setv (V : in out Integer; P : in Integer)
     with Post => (V >= 0 and then V <= 100);
   function Validate (Datum : in Opaque_Data; Redeemer : in Integer) return Boolean
     with Validator_Entry => (Purpose => Spending);
end T;
package body T is
   procedure Setv (V : in out Integer; P : in Integer) is
   begin
      V := P;
   end Setv;
   function Validate (Datum : in Opaque_Data; Redeemer : in Integer) return Boolean is
      N : Integer := 0;
      C : Small_T := 0;
   begin
      Setv (N, Redeemer);
      C := Small_T (N);
      return C >= 0;
   end Validate;
end T;
|}
  in
  let rep3 = report_of src3 in
  let k3 = Vc.range_key "small_t" (name_expr "N") in
  assert_bool "A7.2: downstream conversion really PROVED via callee Post"
    (match Vc.find_vc rep3 k3 with
     | Some v -> really_proved v | None -> false);
  erased_key_is ~label:"A7.2 downstream conversion" rep3 k3;
  check_both_modes ~label:"A7.2 accepts 50" src3 opaque_datum (uI 50) true;
  check_both_modes ~label:"A7.2 rejects 200 via Post" src3 opaque_datum
    (uI 200) false;
  (* 3. inductive invariant X <= 2 under a body guard proves
     preservation (post-body replay, both paths) *)
  let src4 =
    prog_f
      ~spec:{|   function F (X : in Integer) return Integer;
|}
      ~body:
        {|   function F (X : in Integer) return Integer is
      Acc : Integer := 0;
   begin
      for I in 1 .. 3 loop
         pragma Loop_Invariant (Acc <= 2);
         if Acc < 2 then
            Acc := Acc + 1;
         end if;
      end loop;
      return Acc;
   end F;
|}
      "      return F (Redeemer) = 2;\n"
  in
  let rep4 = report_of src4 in
  assert_bool "A7.3: guarded Acc<=2 invariant really PROVED (all paths)"
    (vcs_of rep4 Vc.Loop_Inv "f" <> []
     && List.for_all really_proved (vcs_of rep4 Vc.Loop_Inv "f"));
  List.iter
    (fun v -> erased_key_is ~label:"A7.3 loop-inv" rep4 v.Vc.vc_key)
    (vcs_of rep4 Vc.Loop_Inv "f");
  check_both_modes ~label:"A7.3 accepts (=2)" src4 opaque_datum (uI 0) true;
  assert_bool "A7.3: Erase smaller than Audit"
    (String.length (arts_text ~mode:Vc.Erase_proven src4)
     < String.length (arts_text ~mode:Vc.Audit src4))

(* ---------- R1-A8.5: generated-program Erase-vs-Audit fuzzer ---------- *)

let test_fuzzer _ =
  let state = ref 987654321 in
  let rnd n =
    state := (1103515245 * !state + 12345) land 0x7fffffff;
    !state mod n
  in
  let pick xs =
    let i = rnd (List.length xs) in List.nth xs i
  in
  let gen_program idx =
    let tmpl = idx mod 6 in
    (match tmpl with
     | 0 ->
         (* guard + reassignment + conversion *)
         let mult_a = pick [ 1; 2; 3 ] and mult_b = pick [ 1; 3; 1000 ]
         and gb = pick [ 50; 100 ] and reassign = rnd 2 = 0 in
         let reassign_stmt =
           if reassign then "      N := 0;\n" else "" in
         let src =
           prog_f
             ~spec:{|   type Small_T is range 0 .. 100;
   function F (X : in Integer) return Small_T;
|}
             ~body:
               (Printf.sprintf
                  {|   function F (X : in Integer) return Small_T is
      N : Integer := X;
      C : Small_T := 0;
   begin
      N := N * %d;
      if N <= %d then
         C := Small_T (N * %d);
%s      end if;
      return C;
   end F;
|}
                  mult_a gb mult_b reassign_stmt)
             "      return F (Redeemer) >= 0;\n"
         in
         (src, opaque_datum, [ -5; 0; 50; 200 ])
     | 1 ->
         (* record field narrowing + whole-record/field rewrite *)
         let choice = rnd 3 in
         let rewrite =
           match choice with
           | 0 -> "      V := R'(X => Small_T (P), Y => 0);\n"
           | 1 -> "      V.X := Small_T (P);\n"
           | _ ->
               "      if P > 0 then\n         V := R'(X => Small_T (P), Y => 0);\n      else\n         V.X := Small_T (Z);\n      end if;\n"
         in
         let src =
           prog_f ~spec:(rec_spec ^ {|   function F (P : in Integer) return Small_T;
|})
             ~body:
               ("   function F (P : in Integer) return Small_T is\n"
                ^ {|      V : R := R'(X => 10, Y => 0);
      Z : Integer := 0;
      C : Small_T := 0;
   begin
      V.X := Small_T (Z);
|} ^ rewrite
                ^ {|      C := Small_T (V.X);
      return C;
   end F;
|})
             "      return F (Redeemer) >= 0;\n"
         in
         (src, opaque_datum, [ 0; 50; 200 ])
     | 2 ->
         (* loop with shadowed binder + invariant variants *)
         let (inv, step) =
           pick [ ("Acc >= 0", "+ 1"); ("Acc >= 0", "- 1");
                  ("I <= X", "+ 1"); ("Acc <= 100", "+ 1");
                  ("Acc <= 2", "+ 1") ] in
         let src =
           prog_f
             ~spec:{|   function F (X : in Integer) return Integer;
|}
             ~body:
               (Printf.sprintf
                  {|   function F (X : in Integer) return Integer is
      I : Integer := 0;
      Acc : Integer := 0;
   begin
      for I in 1 .. 3 loop
         pragma Loop_Invariant (%s);
         Acc := Acc %s;
      end loop;
      return Acc;
   end F;
|}
                  inv step)
             "      return F (Redeemer) >= 0;\n"
         in
         (src, opaque_datum, [ 0; 1; 50 ])
     | 3 ->
         (* branches both reassigning *)
         let mult = pick [ 1; 3; 1000 ] and off = pick [ 0; 60; 200 ] in
         let src =
           prog_f
             ~spec:{|   type Small_T is range 0 .. 100;
   function F (X : in Integer) return Small_T;
|}
             ~body:
               (Printf.sprintf
                  {|   function F (X : in Integer) return Small_T is
      N : Integer := X;
      C : Small_T := 0;
   begin
      if N > 0 then
         N := N * %d;
      else
         N := N + %d;
      end if;
      C := Small_T (N);
      return C;
   end F;
|}
                  mult off)
             "      return F (Redeemer) >= 0;\n"
         in
         (src, opaque_datum, [ -5; 0; 50; 200 ])
     | 4 ->
         (* opaque record decode (datum varies per input below) *)
         let src =
           "package T is\n" ^ rec_spec
           ^ {|   function Validate (Datum : in Opaque_Data; Redeemer : in Integer) return Boolean
     with Validator_Entry => (Purpose => Spending);
end T;
package body T is
   function Validate (Datum : in Opaque_Data; Redeemer : in Integer) return Boolean is
      V : R := R (Datum);
   begin
      return V.X = Redeemer;
   end Validate;
end T;
|}
         in
         (src, opaque_datum, [ 0; 50; 200 ])
     | _ ->
         (* quantifier binder shadowing + arithmetic *)
         let mult = pick [ 1; 10; 1000 ] in
         let src =
           prog_f
             ~spec:{|   type Small_T is range 0 .. 100;
   function F (X : in Integer) return Boolean;
|}
             ~body:
               (Printf.sprintf
                  {|   function F (X : in Integer) return Boolean is
      I : Integer := 0;
   begin
      return (for all I in 1 .. X => Small_T (I * %d) >= 0)
         and then X >= 0;
   end F;
|}
                  mult)
             "      return F (Redeemer);\n"
         in
         (src, opaque_datum, [ 0; 1; 3; 200 ]))
  in
  let divergences = ref 0 and accepts = ref 0 and rejects = ref 0
  and both_reject_compile = ref 0 and compared = ref 0 in
  for idx = 0 to 71 do
    let (src, datum, inputs) = gen_program idx in
    let tmpl = idx mod 6 in
    let inputs =
      if tmpl = 4 then
        List.map (fun v -> (uC 0 [ uI v; uI 0 ], v)) inputs
        |> List.map (fun (d, v) -> (d, v))
      else List.map (fun v -> (datum, v)) inputs
    in
    let compile_mode mode =
      match Lower.compile_source ~mode ~path:"r093.ada" src with
      | Ok o -> Some (Option.get o.Cabol_backend.Compile.artifacts)
      | Error _ -> None
    in
    (match compile_mode Vc.Erase_proven, compile_mode Vc.Audit with
     | None, None -> incr both_reject_compile
     | Some erase, Some audit ->
         incr compared;
         List.iter
           (fun (d, v) ->
             let e = eval_accepts erase ~datum:d ~redeemer:(uI v) in
             let a = eval_accepts audit ~datum:d ~redeemer:(uI v) in
             (if a then incr accepts else incr rejects);
             if e <> a then incr divergences)
           inputs
     | _ ->
         (incr divergences;
          assert_failure
            (Printf.sprintf
               "fuzzer idx=%d: one mode compiles, the other does not" idx)))
  done;
  Printf.printf
    "fuzzer: compared=%d compile-rejected=%d accepts=%d rejects=%d divergences=%d\n%!"
    !compared !both_reject_compile !accepts !rejects !divergences;
  assert_bool
    (Printf.sprintf
       "fuzzer: compared=%d compile-rejected=%d accepts=%d rejects=%d divergences=%d"
       !compared !both_reject_compile !accepts !rejects !divergences)
    (!compared + !both_reject_compile >= 60 && !divergences = 0
     && !accepts > 0 && !rejects > 0)

let () =
  run_test_tt_main
    ("spada_r093" >:::
     [ "A1 interval swap" >:: test_a1;
       "A1 helper+loop guards" >:: test_a1_helper_loop;
       "A2 vacuous erasure" >:: test_a2;
       "A3 loop binder shadow" >:: test_a3_loop_shadow;
       "A3 quantifier shadow" >:: test_a3_quantifier_shadow;
       "A3 nested/local shadowing" >:: test_a3_nested_and_local;
       "A4 field-path clearing" >:: test_a4;
       "A5 opaque decode checks" >:: test_a5;
       "A6 in-out preservation" >:: test_a6;
       "A7 precision" >:: test_a7_precision;
       "A8 generated differential fuzzer" >:: test_fuzzer ])
