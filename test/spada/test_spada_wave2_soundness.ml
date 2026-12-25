(** Wave 2 (2026-12-24 correctness review): SPADA [Erase_proven]
    soundness.  One test per audited defect; each carries positive
    (+), negative (-) and regression cases, checking both the VC
    verdict and [Eval_reference] runtime behaviour under
    [Erase_proven] (default) and [Audit] (keep-all). *)
open OUnit2
module D = Cabol_backend.Diagnostic
module U = Cabol_uplc.Uplc_ast
module Vc = Cabol_spada.Spada.Vc
module Ck = Cabol_spada.Spada.Check
module Lower = Cabol_spada.Spada.Lower

let uB s = U.B s
let uI n = U.I (Z.of_int n)
let uC tag fs = (U.Constr (Z.of_int tag, fs) : U.data)
let uL xs = U.DataList xs
let uM kvs = U.Map kvs
let just d = uC 0 [ d ]
let nothing = uC 1 []

let txid_b = Bytes.make 32 'T'

let addr_script h = uC 0 [ uC 1 [ uB h ]; uC 1 [] ]
let script_h = Bytes.make 28 'H'

let value lovelace =
  if lovelace = 0 then uM []
  else uM [ (uB Bytes.empty, uM [ (uB Bytes.empty, uI lovelace) ]) ]

let txout addr lovelace =
  uC 0 [ addr; value lovelace; uC 0 []; uC 1 [] ]

let txin ref_idx out = uC 0 [ uC 0 [ uB txid_b; uI ref_idx ]; out ]

let bound ext closed = uC 0 [ ext; uC (if closed then 1 else 0) [] ]
let neginf = uC 0 []
let posinf = uC 2 []
let interval lb ub = uC 0 [ lb; ub ]
let full_range = interval (bound neginf true) (bound posinf true)

let txinfo ~inputs ~outputs =
  uC 0
    [ uL inputs; uL []; uL outputs; uI 1; uM []; uL []; uM []; full_range;
      uL []; uM []; uM []; uB txid_b; uM []; uL []; nothing; nothing ]

let spent_ref = uC 0 [ uB txid_b; uI 0 ]
let scriptinfo_spending datum = uC 1 [ spent_ref; just datum ]

let ctx_data ~redeemer ~datum =
  uC 0
    [ txinfo ~inputs:[ txin 0 (txout (addr_script script_h) 0) ] ~outputs:[];
      redeemer; scriptinfo_spending datum ]

let eval_accepts arts ~datum ~redeemer =
  Cabol_backend.Eval_reference.is_unit_success
    (Cabol_backend.Eval_reference.evaluate_validator_with_data arts
       (ctx_data ~redeemer ~datum))

let diag_text ds = String.concat "; " (List.map D.to_string ds)

let compile_arts ~mode src =
  match Lower.compile_source ~mode ~path:"wave2.ada" src with
  | Ok o -> Option.get o.Cabol_backend.Compile.artifacts
  | Error ds -> assert_failure ("compile failed: " ^ diag_text ds)

(** Compile in both erase and audit modes; assert [Eval_reference]
    agrees with [expected] in each. *)
let check_both_modes ~label src datum redeemer expected =
  let erase = compile_arts ~mode:Vc.Erase_proven src in
  let audit = compile_arts ~mode:Vc.Audit src in
  assert_bool (label ^ " [erase]")
    (eval_accepts erase ~datum ~redeemer = expected);
  assert_bool (label ^ " [audit]")
    (eval_accepts audit ~datum ~redeemer = expected)

let report_of src =
  let (ds, ck) = Cabol_spada.Spada.check_source ~path:"wave2.ada" src in
  assert_bool ("snippet must check: " ^ diag_text ds) (not (D.has_error ds));
  Vc.generate_and_prove (Option.get ck)

let statuses rep klass sub =
  List.filter_map
    (fun v ->
      if v.Vc.vc_klass = klass && v.Vc.vc_sub = sub then Some v.Vc.vc_status
      else None)
    rep.Vc.vcs

let has_status rep klass sub st = List.mem st (statuses rep klass sub)

module Ast = Cabol_spada.Spada.Ast

let dummy_span =
  { D.filename = "wave2.ada"; D.line_start = 1; D.line_end = 1;
    D.col_start = 0; D.col_end = 1 }

let key_statuses rep key =
  List.filter_map
    (fun v ->
      if v.Vc.vc_key = key then Some v.Vc.vc_status else None)
    rep.Vc.vcs

let x_key ty =
  Vc.range_key ty { Ast.e_node = Ast.E_name "X"; Ast.e_span = dummy_span }

let opaque_datum = uC 0 []

let validate_spec =
  {|   function Validate (Datum : in Opaque_Data; Redeemer : in Integer) return Boolean
     with Validator_Entry => (Purpose => Spending);
|}

let validate_body stmts =
  "   function Validate (Datum : in Opaque_Data; Redeemer : in Integer) return Boolean is\n"
  ^ "   begin\n" ^ stmts ^ "   end Validate;\n"

let prog2 ~extra ~spec ~body validate_stmts =
  "package T is\n" ^ extra ^ spec ^ validate_spec ^ "end T;\n"
  ^ "package body T is\n" ^ body ^ validate_body validate_stmts ^ "end T;\n"

(* ---------- defect 1: VC dedup cross-path / status_of_key ---------- *)

let small_spec =
  {|   type Small_T is range 0 .. 100;
   function F (X : in Integer) return Small_T;
|}

let small_body branch =
  "   function F (X : in Integer) return Small_T is\n"
  ^ "      C : Small_T := 0;\n   begin\n" ^ branch
  ^ "      return C;\n   end F;\n"

let test_dedup_cross_path _ =
  (* Two assignments C := X share one range key (range:small_t:x) but
     sit under different path conditions.  The proven branch must not
     suppress the unproven branch's check. *)
  let src =
    prog2 ~extra:"" ~spec:small_spec
      ~body:(small_body
               "      if X >= 0 and then X <= 100 then\n         C := Small_T (X);\n      end if;\n      if X >= 0 then\n         C := Small_T (X);\n      end if;\n")
      "      return F (Redeemer) >= 0;\n"
  in
  let rep = report_of src in
  assert_bool "dedup +: proven branch VC present"
    (has_status rep Vc.Range "f" Vc.Proved);
  assert_bool "dedup -: unproven branch VC present (not deduplicated away)"
    (has_status rep Vc.Range "f" Vc.Unproved);
  (* the shared key must keep its runtime check under Erase_proven *)
  let k = x_key "small_t" in
  let ks = key_statuses rep k in
  assert_bool "dedup: shared conversion key has PROVED and UNPROVED"
    (List.mem Vc.Proved ks && List.mem Vc.Unproved ks);
  assert_bool "dedup: emit_check keeps shared-key check"
    (Vc.emit_check Vc.Erase_proven rep k);
  assert_equal Vc.Unproved (Vc.status_of_key rep k)
    ~msg:"dedup: status_of_key is worst-status";
  check_both_modes ~label:"dedup guarded path accepts 50" src opaque_datum
    (uI 50) true;
  check_both_modes ~label:"dedup unguarded path rejects 200" src opaque_datum
    (uI 200) false;
  check_both_modes ~label:"dedup neither branch taken accepts -1 (C=0)" src
    opaque_datum (uI (-1)) true;
  (* regression: both branches guarded -> site proved, runtime accepts *)
  let src_ok =
    prog2 ~extra:"" ~spec:small_spec
      ~body:(small_body
               "      if X >= 0 and then X <= 100 then\n         C := Small_T (X);\n      else\n         C := 0;\n      end if;\n")
      "      return F (Redeemer) >= 0;\n"
  in
  let rep_ok = report_of src_ok in
  assert_equal Vc.Proved (Vc.status_of_key rep_ok (x_key "small_t"))
    ~msg:"dedup regression: conversion key PROVED";
  check_both_modes ~label:"dedup regression accepts 50" src_ok opaque_datum
    (uI 50) true;
  check_both_modes ~label:"dedup regression accepts 200 (else arm)" src_ok
    opaque_datum (uI 200) true

(* ---------- defect 3: direction-inverted refinement ---------- *)

let test_refinement_direction _ =
  (* Just [X <= 100] must NOT prove the lower bound 0.  Pre-fix the
     refinement turned [<=] into lo=100 and falsely proved. *)
  let src =
    prog2 ~extra:"" ~spec:small_spec
      ~body:(small_body
               "      if X <= 100 then\n         C := Small_T (X);\n      end if;\n")
      "      return F (Redeemer) >= 0;\n"
  in
  let rep = report_of src in
  assert_bool "refine -: X<=100 alone leaves range UNPROVED"
    (has_status rep Vc.Range "f" Vc.Unproved);
  assert_equal Vc.Unproved (Vc.status_of_key rep (x_key "small_t"))
    ~msg:"refine -: conversion key UNPROVED for X<=100";
  check_both_modes ~label:"refine rejects -5" src opaque_datum (uI (-5)) false;
  check_both_modes ~label:"refine accepts 50" src opaque_datum (uI 50) true;
  (* flipped form [100 >= X] is the same fact *)
  let src_flip =
    prog2 ~extra:"" ~spec:small_spec
      ~body:(small_body
               "      if 100 >= X then\n         C := Small_T (X);\n      end if;\n")
      "      return F (Redeemer) >= 0;\n"
  in
  let rep_flip = report_of src_flip in
  assert_bool "refine - flipped: range UNPROVED"
    (has_status rep_flip Vc.Range "f" Vc.Unproved);
  check_both_modes ~label:"refine flipped rejects -5" src_flip opaque_datum
    (uI (-5)) false;
  (* +: both bounds present, in either operand order *)
  let src_ok =
    prog2 ~extra:"" ~spec:small_spec
      ~body:(small_body
               "      if 0 <= X and then 100 >= X then\n         C := Small_T (X);\n      end if;\n")
      "      return F (Redeemer) >= 0;\n"
  in
  let rep_ok = report_of src_ok in
  assert_equal Vc.Proved (Vc.status_of_key rep_ok (x_key "small_t"))
    ~msg:"refine +: conversion key PROVED with both bounds";
  check_both_modes ~label:"refine + accepts 50" src_ok opaque_datum (uI 50)
    true;
  (* strict comparisons: [X < 100] gives hi=99, [X > 0] gives lo=1 *)
  let src_strict =
    prog2 ~extra:"" ~spec:small_spec
      ~body:(small_body
               "      if X > 0 and then X < 101 then\n         C := Small_T (X);\n      end if;\n")
      "      return F (Redeemer) >= 0;\n"
  in
  let rep_strict = report_of src_strict in
  assert_equal Vc.Proved (Vc.status_of_key rep_strict (x_key "small_t"))
    ~msg:"refine strict: conversion key PROVED"

(* ---------- defect 2: loop walks only one iteration ---------- *)

let test_loop_havoc _ =
  (* N starts at 0 and grows by 60 each iteration: iteration 1 (60) is
     in range, iteration 2 (120) is not.  A one-iteration VC proves
     the check; havocing loop-modified N leaves it UNPROVED. *)
  let body =
    {|   function F (X : in Integer) return Small_T is
      N : Integer := 0;
      C : Small_T := 0;
   begin
      for I in 1 .. 3 loop
         N := N + 60;
         C := Small_T (N);
      end loop;
      return C;
   end F;
|}
  in
  let src =
    "package T is\n" ^ "   type Small_T is range 0 .. 100;\n"
    ^ {|   function F (X : in Integer) return Small_T;
|} ^ validate_spec ^ "end T;\npackage body T is\n" ^ body
    ^ validate_body "      return F (Redeemer) >= 0;\n" ^ "end T;\n"
  in

  let rep = report_of src in
  assert_bool "loop -: range VC inside loop UNPROVED after havoc"
    (has_status rep Vc.Range "f" Vc.Unproved);
  check_both_modes ~label:"loop -: iteration 2 traps (reject)" src
    opaque_datum (uI 0) false;
  (* +: a loop whose body stays in range on every iteration accepts *)
  let body_ok =
    {|   function F (X : in Integer) return Small_T is
      N : Integer := 0;
      C : Small_T := 0;
   begin
      for I in 1 .. 3 loop
         pragma Loop_Invariant (N >= 0);
         N := N + 1;
         C := Small_T (N);
      end loop;
      return C;
   end F;
|}
  in
  let src_ok =
    "package T is\n" ^ "   type Small_T is range 0 .. 100;\n"
    ^ {|   function F (X : in Integer) return Small_T;
|} ^ validate_spec ^ "end T;\npackage body T is\n" ^ body_ok
    ^ validate_body "      return F (Redeemer) = 3;\n" ^ "end T;\n"
  in
  check_both_modes ~label:"loop +: in-range loop accepts (=3)" src_ok
    opaque_datum (uI 0) true;
  (* - invariant preservation: Acc >= 0 invariant, body decrements.
     Entry holds (0) but preservation must not be erased. *)
  let body_inv =
    {|   function F (X : in Integer) return Integer is
      Acc : Integer := 0;
   begin
      for I in 1 .. 3 loop
         pragma Loop_Invariant (Acc >= 0);
         Acc := Acc - 1;
      end loop;
      return Acc;
   end F;
|}
  in
  let src_inv =
    "package T is\n"
    ^ {|   function F (X : in Integer) return Integer;
|} ^ validate_spec ^ "end T;\npackage body T is\n" ^ body_inv
    ^ validate_body "      return F (Redeemer) >= 0;\n" ^ "end T;\n"
  in
  let rep_inv = report_of src_inv in
  assert_bool "loop invariant -: preservation UNPROVED"
    (has_status rep_inv Vc.Loop_Inv "f" Vc.Unproved);
  check_both_modes ~label:"loop invariant -: decrement traps (reject)"
    src_inv opaque_datum (uI 0) false;
  (* regression: preserving invariant (+1) accepts and invariant VCs
     are not refuted *)
  let body_inv_ok =
    {|   function F (X : in Integer) return Integer is
      Acc : Integer := 0;
   begin
      for I in 1 .. 3 loop
         pragma Loop_Invariant (Acc >= 0);
         Acc := Acc + 1;
      end loop;
      return Acc;
   end F;
|}
  in
  let src_inv_ok =
    "package T is\n"
    ^ {|   function F (X : in Integer) return Integer;
|} ^ validate_spec ^ "end T;\npackage body T is\n" ^ body_inv_ok
    ^ validate_body "      return F (Redeemer) = 3;\n" ^ "end T;\n"
  in
  let rep_inv_ok = report_of src_inv_ok in
  assert_bool "loop invariant regression: no Loop_Inv REFUTED"
    (not (has_status rep_inv_ok Vc.Loop_Inv "f" Vc.Refuted));
  check_both_modes ~label:"loop invariant +: accepts (=3)" src_inv_ok
    opaque_datum (uI 0) true

(* ---------- defect 4: branch join drops out-param calls ---------- *)

let test_out_param_join _ =
  let spec =
    {|   procedure Bump (V : in out Integer);
|}
  in
  let body =
    {|   procedure Bump (V : in out Integer) is
   begin
      V := V + 10;
   end Bump;
|}
  in
  let src =
    "package T is\n" ^ spec ^ validate_spec ^ "end T;\npackage body T is\n"
    ^ body
    ^ {|   function Validate (Datum : in Opaque_Data; Redeemer : in Integer) return Boolean is
      N : Integer := 1;
   begin
      if Redeemer > 0 then
         Bump (N);
      end if;
      return N = 11;
   end Validate;
|} ^ "end T;\n"
  in

  check_both_modes ~label:"out-join +: bumped branch accepts 11" src
    opaque_datum (uI 5) true;
  check_both_modes ~label:"out-join -: untaken branch keeps 1 (reject)" src
    opaque_datum (uI 0) false;
  (* regression: straight-line out call (no branch) still works *)
  let src_straight =
    "package T is\n" ^ spec ^ validate_spec ^ "end T;\npackage body T is\n"
    ^ body
    ^ {|   function Validate (Datum : in Opaque_Data; Redeemer : in Integer) return Boolean is
      N : Integer := 1;
   begin
      Bump (N);
      return N = 11;
   end Validate;
|} ^ "end T;\n"
  in
  check_both_modes ~label:"out-join regression: straight-line accepts" src_straight
    opaque_datum (uI 0) true;
  (* regression: plain assignment in branch still joins *)
  let src_plain =
    "package T is\n" ^ validate_spec ^ "end T;\npackage body T is\n"
    ^ {|   function Validate (Datum : in Opaque_Data; Redeemer : in Integer) return Boolean is
      N : Integer := 1;
   begin
      if Redeemer > 0 then
         N := 11;
      end if;
      return N = 11;
   end Validate;
|} ^ "end T;\n"
  in
  check_both_modes ~label:"out-join regression: plain assign accepts" src_plain
    opaque_datum (uI 5) true

(* ---------- defect 5: array index bounds dropped at parse ---------- *)

let array_validate_spec =
  {|   function Validate (Datum : in Arr_T; Redeemer : in Integer) return Boolean
     with Validator_Entry => (Purpose => Spending);
|}

let array_src ~index_ty ~guard =
  "package T is\n"
  ^ "   type Arr_T is array (" ^ index_ty ^ ") of Integer;\n"
  ^ {|   function E (A : in Arr_T; I : in Integer) return Integer;
|} ^ array_validate_spec ^ "end T;\npackage body T is\n"
  ^ "   function E (A : in Arr_T; I : in Integer) return Integer is\n   begin\n"
  ^ guard ^ "   end E;\n"
  ^ {|   function Validate (Datum : in Arr_T; Redeemer : in Integer) return Boolean is
   begin
      return E (Datum, Redeemer) = 22;
   end Validate;
|} ^ "end T;\n"

let arr_datum = uL [ uI 11; uI 22; uI 33 ]

let test_array_bounds _ =
  let src =
    array_src ~index_ty:"Integer range 1 .. 3"
      ~guard:"      return A (I);\n"
  in
  let rep = report_of src in
  assert_bool "array -: unguarded index range VC UNPROVED"
    (has_status rep Vc.Range "e" Vc.Unproved);
  check_both_modes ~label:"array +: index 2 accepts (=22)" src arr_datum
    (uI 2) true;
  check_both_modes ~label:"array -: index 5 rejects" src arr_datum (uI 5)
    false;
  check_both_modes ~label:"array -: index 0 rejects" src arr_datum (uI 0)
    false;
  (* declared bounds survive into the checker type info *)
  let (ds, ck) = Cabol_spada.Spada.check_source ~path:"wave2.ada" src in
  assert_bool "array checks" (not (D.has_error ds));
  let ck = Option.get ck in
  (match Ck.find_type ck "arr_t" with
   | Some i ->
       assert_equal (Some (Z.of_int 1)) i.Cabol_spada.Spada.Prelude.ti_index_lo
         ~msg:"array index lo preserved";
       assert_equal (Some (Z.of_int 3)) i.Cabol_spada.Spada.Prelude.ti_index_hi
         ~msg:"array index hi preserved"
   | None -> assert_failure "arr_t missing");
  (* +: guarded index proves *)
  let src_ok =
    array_src ~index_ty:"Integer range 1 .. 3"
      ~guard:
        "      if I >= 1 and then I <= 3 then\n         return A (I);\n      end if;\n      return 0;\n"
  in
  let rep_ok = report_of src_ok in
  assert_bool "array +: guarded index range PROVED (no UNPROVED)"
    (has_status rep_ok Vc.Range "e" Vc.Proved
     && not (has_status rep_ok Vc.Range "e" Vc.Unproved));
  check_both_modes ~label:"array +: guarded index 2 accepts" src_ok arr_datum
    (uI 2) true;
  check_both_modes ~label:"array +: guarded index 9 rejects" src_ok arr_datum
    (uI 9) false;
  (* regression: unbounded array index type still works end to end *)
  let src_plain =
    array_src ~index_ty:"Integer" ~guard:"      return A (I);\n"
  in
  check_both_modes ~label:"array regression: plain index 1 accepts (=22)"
    src_plain arr_datum (uI 1) true;
  check_both_modes ~label:"array regression: plain index 2 is 33 (reject)"
    src_plain arr_datum (uI 2) false;
  check_both_modes ~label:"array regression: plain index 9 rejects"
    src_plain arr_datum (uI 9) false;
  (* R1-4 wrong-reason pin: plain (unbounded) indexing must RETURN
     the element at index 2 (33), not error.  A validator accepting
     exactly 33 proves the read: an indexing error would reject. *)
  let src_plain33 =
    "package T is\n"
    ^ "   type Arr_T is array (Integer) of Integer;\n"
    ^ {|   function E (A : in Arr_T; I : in Integer) return Integer;
|} ^ array_validate_spec ^ "end T;\npackage body T is\n"
    ^ "   function E (A : in Arr_T; I : in Integer) return Integer is\n   begin\n"
    ^ "      return A (I);\n   end E;\n"
    ^ {|   function Validate (Datum : in Arr_T; Redeemer : in Integer) return Boolean is
   begin
      return E (Datum, Redeemer) = 33;
   end Validate;
|} ^ "end T;\n"
  in
  check_both_modes ~label:"array regression: plain index 2 returns 33 (accept)"
    src_plain33 arr_datum (uI 2) true;
  check_both_modes ~label:"array regression: plain index 1 is 22 not 33 (reject)"
    src_plain33 arr_datum (uI 1) false

(* ---------- defect 6: named-constant bounds vanish ---------- *)

let test_named_const_bounds _ =
  let extra =
    {|   Max_Items : constant Integer := 10;
   type Capped_T is range 0 .. Max_Items;
   subtype Sub_T is Integer range 0 .. Max_Items;
|}
  in
  let spec =
    {|   function F (X : in Integer) return Capped_T;
   function G (X : in Integer) return Sub_T;
|}
  in
  let body =
    {|   function F (X : in Integer) return Capped_T is
      C : Capped_T := 0;
   begin
      C := Capped_T (X);
      return C;
   end F;
   function G (X : in Integer) return Sub_T is
      C : Sub_T := 0;
   begin
      C := Sub_T (X);
      return C;
   end G;
|}
  in
  let src =
    prog2 ~extra ~spec ~body "      return F (Redeemer) >= 0 and then G (Redeemer) >= 0;\n"
  in
  let (ds, ck) = Cabol_spada.Spada.check_source ~path:"wave2.ada" src in
  assert_bool ("const-bounds checks: " ^ diag_text ds) (not (D.has_error ds));
  let ck = Option.get ck in
  (match Ck.find_type ck "capped_t" with
   | Some i ->
       assert_equal (Some (Z.of_int 10)) i.Cabol_spada.Spada.Prelude.ti_hi
         ~msg:"Capped_T hi resolves Max_Items"
   | None -> assert_failure "capped_t missing");
  (match Ck.find_type ck "sub_t" with
   | Some i ->
       assert_equal (Some (Z.of_int 10)) i.Cabol_spada.Spada.Prelude.ti_hi
         ~msg:"Sub_T hi resolves Max_Items"
   | None -> assert_failure "sub_t missing");
  let rep = Vc.generate_and_prove ck in
  assert_bool "const-bounds -: range VC present and UNPROVED"
    (has_status rep Vc.Range "f" Vc.Unproved);
  check_both_modes ~label:"const-bounds +: X=10 accepts" src opaque_datum
    (uI 10) true;
  check_both_modes ~label:"const-bounds -: X=11 rejects" src opaque_datum
    (uI 11) false;
  check_both_modes ~label:"const-bounds -: X=-1 rejects" src opaque_datum
    (uI (-1)) false;
  (* regression: literal bounds unchanged *)
  let rep_lit = report_of (prog2 ~extra:"" ~spec:small_spec
    ~body:(small_body "      C := Small_T (X);\n") "      return F (Redeemer) >= 0;\n") in
  assert_bool "const-bounds regression: literal range VC present"
    (statuses rep_lit Vc.Range "f" <> [])

(* ---------- defect 7: reverse loop runs forward ---------- *)

let reverse_src ~expected =
  let spec =
    {|   function G (X : in Integer) return Integer;
|}
  in
  let body =
    {|   function G (X : in Integer) return Integer is
      Total : Integer := 0;
   begin
      for I in reverse 1 .. 3 loop
         Total := Total * 10 + I;
      end loop;
      return Total;
   end G;
|}
  in
  prog2 ~extra:"" ~spec ~body
    (Printf.sprintf "      return G (Redeemer) = %d;
" expected)

let test_reverse_loop _ =
  (* reverse 1..3 visits 3,2,1 -> Total = 321, never 123 *)
  check_both_modes ~label:"reverse +: 321 accepts" (reverse_src ~expected:321)
    opaque_datum (uI 0) true;
  check_both_modes ~label:"reverse -: 123 rejects" (reverse_src ~expected:123)
    opaque_datum (uI 0) false;
  (* dynamic bounds *)
  let spec =
    {|   function G (X : in Integer) return Integer;
|}
  in
  let body =
    {|   function G (X : in Integer) return Integer is
      Total : Integer := 0;
   begin
      for I in reverse 1 .. X loop
         Total := Total * 10 + I;
      end loop;
      return Total;
   end G;
|}
  in
  let src =
    prog2 ~extra:"" ~spec ~body "      return G (Redeemer) = 321;\n"
  in
  check_both_modes ~label:"reverse dynamic +: X=3 gives 321" src opaque_datum
    (uI 3) true;
  check_both_modes ~label:"reverse dynamic -: X=2 gives 21 not 321" src
    opaque_datum (uI 2) false;
  (* regression: forward loop unchanged -> 123 *)
  let body_fwd =
    {|   function G (X : in Integer) return Integer is
      Total : Integer := 0;
   begin
      for I in 1 .. 3 loop
         Total := Total * 10 + I;
      end loop;
      return Total;
   end G;
|}
  in
  let src_fwd =
    prog2 ~extra:"" ~spec ~body:body_fwd "      return G (Redeemer) = 123;\n"
  in
  check_both_modes ~label:"forward regression: 123 accepts" src_fwd
    opaque_datum (uI 0) true

(* ---------- defect 8: negative exponent evaluates to 1 ---------- *)

let pow_src ~call ~exp_ty ~guard ~expected =
  let spec =
    Printf.sprintf
      {|   function P (X : in %s) return Integer;
|} exp_ty
  in
  let body =
    "   function P (X : in " ^ exp_ty ^ ") return Integer is\n   begin\n"
    ^ guard ^ "      return 2 ** X;\n   end P;\n"
  in
  prog2 ~extra:"" ~spec ~body
    (Printf.sprintf "      return %s = %d;\n" call expected)

let test_negative_exponent _ =
  let guard = "" in
  let src = pow_src ~call:"P (Redeemer)" ~exp_ty:"Integer" ~guard ~expected:8 in
  let rep = report_of src in
  assert_bool "pow -: exp>=0 VC UNPROVED for Integer"
    (has_status rep Vc.Pow "p" Vc.Unproved);
  check_both_modes ~label:"pow +: 2**3=8 accepts" src opaque_datum (uI 3)
    true;
  check_both_modes ~label:"pow +: 2**0=1 accepts"
    (pow_src ~call:"P (Redeemer)" ~exp_ty:"Integer" ~guard ~expected:1) opaque_datum (uI 0) true;
  check_both_modes ~label:"pow -: 2**(-1) traps (reject)" src opaque_datum
    (uI (-1)) false;
  check_both_modes ~label:"pow -: 2**(-5) traps (reject)" src opaque_datum
    (uI (-5)) false;
  (* +: Natural exponent proves exp>=0 *)
  let src_nat =
    pow_src ~call:"P (Natural (Redeemer))" ~exp_ty:"Natural" ~guard
      ~expected:8
  in
  let rep_nat = report_of src_nat in
  assert_bool "pow + Natural: exp>=0 PROVED"
    (has_status rep_nat Vc.Pow "p" Vc.Proved
     && not (has_status rep_nat Vc.Pow "p" Vc.Unproved));
  (* +: guarded exponent proves *)
  let src_guard =
    pow_src ~call:"P (Redeemer)" ~exp_ty:"Integer"
      ~guard:"      if X < 0 then\n         return 0;\n      end if;\n"
      ~expected:8
  in
  let rep_guard = report_of src_guard in
  assert_bool "pow + guarded: exp>=0 PROVED on the pow path"
    (has_status rep_guard Vc.Pow "p" Vc.Proved);
  check_both_modes ~label:"pow guarded: X=3 accepts" src_guard opaque_datum
    (uI 3) true;
  (* statically negative exponent: REFUTED VC / compile rejection *)
  let src_static =
    "package T is\n"
    ^ {|   function P (X : in Integer) return Integer;
|} ^ validate_spec ^ "end T;\npackage body T is\n"
    ^ {|   function P (X : in Integer) return Integer is
   begin
      return 2 ** (-1);
   end P;
|} ^ validate_body "      return P (Redeemer) = 0;\n" ^ "end T;\n"
  in
  let rep_static = report_of src_static in
  assert_bool "pow static -: REFUTED"
    (has_status rep_static Vc.Pow "p" Vc.Refuted);
  (match Lower.compile_source ~mode:Vc.Erase_proven ~path:"wave2.ada"
           src_static with
   | Ok _ -> assert_failure "pow static negative must not compile"
   | Error _ -> ());
  (match Lower.compile_source ~mode:Vc.Audit ~path:"wave2.ada" src_static with
   | Ok _ -> assert_failure "pow static negative must not compile (audit)"
   | Error _ -> ())

(* ---------- defect 9: fallthrough skips postcondition ---------- *)

let test_fallthrough_post _ =
  (* Helper function falls off the end (no return): lowering returns
     the default 0.  Post (Result > 100) must be checked there. *)
  let spec =
    {|   function F (X : in Integer) return Integer
     with Post => (F'Result > 100);
|}
  in
  let body_fall =
    {|   function F (X : in Integer) return Integer is
      Y : Integer := X;
   begin
      Y := Y + 1;
   end F;
|}
  in
  let src =
    prog2 ~extra:"" ~spec ~body:body_fall
      "      return F (Redeemer) >= 0;\n"
  in
  let rep = report_of src in
  assert_bool "fallthrough -: Post VC emitted for F"
    (statuses rep Vc.Post "f" <> []);
  assert_bool "fallthrough -: Post VC not PROVED (default 0 violates)"
    (not (List.for_all (fun s -> s = Vc.Proved) (statuses rep Vc.Post "f")));
  check_both_modes ~label:"fallthrough -: default 0 violates Post (reject)"
    src opaque_datum (uI 200) false;
  (* +: explicit return satisfying Post proves and accepts *)
  let body_ret =
    {|   function F (X : in Integer) return Integer is
   begin
      return 200;
   end F;
|}
  in
  let src_ok =
    prog2 ~extra:"" ~spec ~body:body_ret "      return F (Redeemer) >= 0;\n"
  in
  let rep_ok = report_of src_ok in
  assert_bool "fallthrough +: explicit-return Post PROVED"
    (has_status rep_ok Vc.Post "f" Vc.Proved);
  check_both_modes ~label:"fallthrough +: return 200 accepts" src_ok
    opaque_datum (uI 0) true;
  (* procedure fallthrough: Post over out param *)
  let pspec =
    {|   procedure P (V : in out Integer; X : in Integer)
     with Post => (V >= 0);
|}
  in
  let pbody =
    {|   procedure P (V : in out Integer; X : in Integer) is
   begin
      V := X;
   end P;
|}
  in
  let src_proc =
    "package T is\n" ^ pspec ^ validate_spec ^ "end T;\npackage body T is\n"
    ^ pbody
    ^ {|   function Validate (Datum : in Opaque_Data; Redeemer : in Integer) return Boolean is
      N : Integer := 5;
   begin
      P (N, Redeemer);
      return N >= 0;
   end Validate;
|} ^ "end T;\n"
  in
  let rep_proc = report_of src_proc in
  assert_bool "fallthrough proc -: Post VC emitted for P"
    (statuses rep_proc Vc.Post "p" <> []);
  check_both_modes ~label:"fallthrough proc -: V=-1 violates Post (reject)"
    src_proc opaque_datum (uI (-1)) false;
  check_both_modes ~label:"fallthrough proc +: V=3 satisfies Post (accept)"
    src_proc opaque_datum (uI 3) true;
  (* regression: explicit return in a procedure is still checked *)
  let pbody_ret =
    {|   procedure P (V : in out Integer; X : in Integer) is
   begin
      V := 7;
      return;
   end P;
|}
  in
  let src_proc_ok =
    "package T is\n" ^ pspec ^ validate_spec ^ "end T;\npackage body T is\n"
    ^ pbody_ret
    ^ {|   function Validate (Datum : in Opaque_Data; Redeemer : in Integer) return Boolean is
      N : Integer := 5;
   begin
      P (N, Redeemer);
      return N = 7;
   end Validate;
|} ^ "end T;\n"
  in
  check_both_modes ~label:"fallthrough regression: return V=7 accepts"
    src_proc_ok opaque_datum (uI 0) true

let () =
  run_test_tt_main
    ("spada_wave2_soundness" >:::
     [ "dedup cross-path" >:: test_dedup_cross_path;
       "loop havoc" >:: test_loop_havoc;
       "refinement direction" >:: test_refinement_direction;
       "out-param join" >:: test_out_param_join;
       "array bounds" >:: test_array_bounds;
       "named-constant bounds" >:: test_named_const_bounds;
       "reverse loop" >:: test_reverse_loop;
       "negative exponent" >:: test_negative_exponent;
       "fallthrough postcondition" >:: test_fallthrough_post ])
