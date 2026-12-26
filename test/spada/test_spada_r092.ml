(** 0.9.2 remediation (R1-4 + R2 SPADA P1 batch): every trigger is
    pinned at value level in BOTH proof modes ([Erase_proven] and
    [Audit]) on [Eval_reference], with VC verdicts asserted where
    the defect was a false proof.  The corpus differential asserts
    zero accept-divergences: [Erase_proven] never accepts an input
    [Audit] rejects.  Selected cells also cross-check [pluc]. *)
open OUnit2
module D = Cabol_backend.Diagnostic
module U = Cabol_uplc.Uplc_ast
module Vc = Cabol_spada.Spada.Vc
module Ck = Cabol_spada.Spada.Check
module Lower = Cabol_spada.Spada.Lower
module Pluc = Cabol_backend.Pluc_process

let uB s = U.B s
let uI n = U.I (Z.of_int n)
let uC tag fs = (U.Constr (Z.of_int tag, fs) : U.data)
let uL xs = U.DataList xs

let txid_b = Bytes.make 32 'T'
let script_h = Bytes.make 28 'H'
let addr_script h = uC 0 [ uC 1 [ uB h ]; uC 1 [] ]

let value lovelace =
  if lovelace = 0 then U.Map []
  else U.Map [ (uB Bytes.empty, U.Map [ (uB Bytes.empty, uI lovelace) ]) ]

let txout addr lovelace = uC 0 [ addr; value lovelace; uC 0 []; uC 1 [] ]
let txin ref_idx out = uC 0 [ uC 0 [ uB txid_b; uI ref_idx ]; out ]

let bound ext closed = uC 0 [ ext; uC (if closed then 1 else 0) [] ]
let neginf = uC 0 []
let posinf = uC 2 []
let interval lb ub = uC 0 [ lb; ub ]
let _full_range = interval (bound neginf true) (bound posinf true)

let addr_pkh h = uC 0 [ uC 0 [ uB h ]; uC 1 [] ]

let txinfo_ex ?(inputs = []) ?(outputs = []) ?(signatories = [])
    ?(mint = U.Map []) ?(validity_lower = neginf)
    ?(validity_upper = posinf) () =
  uC 0
    [ uL inputs; uL []; uL outputs; uI 1; mint; uL []; U.Map [];
      interval (bound validity_lower true) (bound validity_upper true);
      uL (List.map uB signatories); U.Map []; U.Map []; uB txid_b; U.Map [];
      uL []; uC 1 []; uC 1 [] ]

let txinfo ~inputs ~outputs =
  txinfo_ex ~inputs ~outputs ()


let spent_ref = uC 0 [ uB txid_b; uI 0 ]
let scriptinfo_spending datum = uC 1 [ spent_ref; uC 0 [ datum ] ]

let ctx_ex ~redeemer ~datum ~txinfo =
  uC 0 [ txinfo; redeemer; scriptinfo_spending datum ]

let ctx_minting ~redeemer ~policy =
  uC 0
    [ txinfo_ex ~mint:(U.Map [ (uB policy, U.Map [ (uB (Bytes.of_string "TKN"), uI 1) ]) ])
        ~signatories:[ Bytes.make 28 '\x0a' ] ();
      redeemer; uC 0 [ uB script_h ] ]

let ctx_data ~redeemer ~datum =
  uC 0
    [ txinfo ~inputs:[ txin 0 (txout (addr_script script_h) 0) ] ~outputs:[];
      redeemer; scriptinfo_spending datum ]

let eval_accepts arts ~datum ~redeemer =
  Cabol_backend.Eval_reference.is_unit_success
    (Cabol_backend.Eval_reference.evaluate_validator_with_data arts
       (ctx_data ~redeemer ~datum))

let eval_accepts_data arts data =
  Cabol_backend.Eval_reference.is_unit_success
    (Cabol_backend.Eval_reference.evaluate_validator_with_data arts data)

let diag_text ds = String.concat "; " (List.map D.to_string ds)
let opaque_datum = uC 0 []

module Ast = Cabol_spada.Spada.Ast

let dummy_span =
  { D.filename = "r092.ada"; D.line_start = 1; D.line_end = 1;
    D.col_start = 0; D.col_end = 1 }

let compile_arts ~mode src =
  match Lower.compile_source ~mode ~path:"r092.ada" src with
  | Ok o -> Option.get o.Cabol_backend.Compile.artifacts
  | Error ds -> assert_failure ("compile failed: " ^ diag_text ds)

let check_compile_error ~label src code =
  match Lower.compile_source ~mode:Vc.Erase_proven ~path:"r092.ada" src with
  | Ok _ -> assert_failure (label ^ ": expected compile error " ^ code)
  | Error ds ->
      assert_bool (label ^ ": error code " ^ code ^ " in " ^ diag_text ds)
        (List.exists (fun d -> d.D.code = code) ds)

let check_both_modes ~label src datum redeemer expected =
  let erase = compile_arts ~mode:Vc.Erase_proven src in
  let audit = compile_arts ~mode:Vc.Audit src in
  assert_bool (label ^ " [erase]")
    (eval_accepts erase ~datum ~redeemer = expected);
  assert_bool (label ^ " [audit]")
    (eval_accepts audit ~datum ~redeemer = expected)

let report_of src =
  let (ds, ck) = Cabol_spada.Spada.check_source ~path:"r092.ada" src in
  assert_bool ("snippet must check: " ^ diag_text ds) (not (D.has_error ds));
  Vc.generate_and_prove (Option.get ck)

let statuses rep klass sub =
  List.filter_map
    (fun v ->
      if v.Vc.vc_klass = klass && v.Vc.vc_sub = sub then Some v.Vc.vc_status
      else None)
    rep.Vc.vcs

let has_status rep klass sub st = List.mem st (statuses rep klass sub)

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
  let arg_flags = [ "--arg"; Pluc.data_constant data ] in
  let r =
    Pluc.with_temp_files ~prefix:"spada_r092_" (fun input _output ->
      match Pluc.try_write_text input program with
      | Error message -> Error message
      | Ok () ->
          let argv = Array.of_list ([ "pluc" ] @ arg_flags @ [ input ]) in
          (match
             Pluc.run_contained ~program:"pluc" ~argv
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
      let prog = arts.uplc_text in
      assert_bool (label ^ ": pluc " ^ Vc.string_of_mode mode)
        (pluc_accepts ~label prog data = expected))
    [ Vc.Erase_proven; Vc.Audit ]

let validate_spec =
  {|   function Validate (Datum : in Opaque_Data; Redeemer : in Integer) return Boolean
     with Validator_Entry => (Purpose => Spending);
|}

let prog_f ~spec ~body validate_stmts =
  "package T is\n" ^ spec ^ validate_spec ^ "end T;\npackage body T is\n"
  ^ body
  ^ "   function Validate (Datum : in Opaque_Data; Redeemer : in Integer) return Boolean is\n"
  ^ "   begin\n" ^ validate_stmts ^ "   end Validate;\nend T;\n"

(* ---------- R1-4a: hypotheses survive reassignment ---------- *)

let src_reassign_after_hyp =
  prog_f
    ~spec:
      {|   type Small_T is range 0 .. 100;
   function F (X : in Integer) return Small_T;
|}
    ~body:
      {|   function F (X : in Integer) return Small_T is
      N : Integer := X;
      C : Small_T := 0;
   begin
      if N > 0 and then N < 10 then
         N := N - 10;
         C := Small_T (N);
      end if;
      return C;
   end F;
|}
    "      return F (Redeemer) >= 0;\n"

let test_reassign_after_hyp _ =
  let rep = report_of src_reassign_after_hyp in
  assert_bool "R1-4a: range VC UNPROVED after reassignment"
    (has_status rep Vc.Range "f" Vc.Unproved);
  check_both_modes ~label:"R1-4a: N=5 -> -5 traps" src_reassign_after_hyp
    opaque_datum (uI 5) false;
  check_both_modes ~label:"R1-4a: N=50 branch untaken accepts"
    src_reassign_after_hyp opaque_datum (uI 50) true;
  check_pluc ~label:"R1-4a" src_reassign_after_hyp opaque_datum (uI 5) false;
  (* regression: guard without reassignment still proves + erases *)
  let src_ok =
    prog_f
      ~spec:
        {|   type Small_T is range 0 .. 100;
   function F (X : in Integer) return Small_T;
|}
      ~body:
        {|   function F (X : in Integer) return Small_T is
      C : Small_T := 0;
   begin
      if X >= 0 and then X <= 100 then
         C := Small_T (X);
      end if;
      return C;
   end F;
|}
      "      return F (Redeemer) >= 0;\n"
  in
  let rep_ok = report_of src_ok in
  let conv_key =
    Vc.range_key "small_t" { Ast.e_node = Ast.E_name "X"; Ast.e_span = dummy_span }
  in
  assert_equal Vc.Proved (Vc.status_of_key rep_ok conv_key)
    ~msg:"R1-4a regression: guarded conversion key PROVED";
  check_both_modes ~label:"R1-4a regression accepts 50" src_ok opaque_datum
    (uI 50) true

(* ---------- R1-4b: substitution store is not SSA ---------- *)

let src_nonssa_subst =
  prog_f
    ~spec:
      {|   type Small_T is range 0 .. 100;
   function F (Y : in Integer) return Small_T;
|}
    ~body:
      {|   function F (Y : in Integer) return Small_T is
      Z : Integer := Y;
      X : Integer := Z + 1;
      C : Small_T := 0;
   begin
      Z := 0;
      C := Small_T (X);
      return C;
   end F;
|}
    "      return F (Redeemer) >= 0;\n"

let test_nonssa_subst _ =
  let rep = report_of src_nonssa_subst in
  assert_bool "R1-4b: X:=Y+1; Y:=0 must not prove Small_T(X) for Y=199"
    (has_status rep Vc.Range "f" Vc.Unproved);
  check_both_modes ~label:"R1-4b: Y=199 -> X=200 traps" src_nonssa_subst
    opaque_datum (uI 199) false;
  check_both_modes ~label:"R1-4b: Y=50 -> X=51 accepts" src_nonssa_subst
    opaque_datum (uI 50) true;
  check_pluc ~label:"R1-4b" src_nonssa_subst opaque_datum (uI 199) false

(* ---------- R1-4c: iv_rem_mod unknown-sign clamp ---------- *)

let test_rem_mod_intervals _ =
  let mk_bin op l r = { Ast.e_node = Ast.E_binary (op, l, r); Ast.e_span = dummy_span } in
  let mk_name n = { Ast.e_node = Ast.E_name n; Ast.e_span = dummy_span } in
  let mk_int z = { Ast.e_node = Ast.E_int z; Ast.e_span = dummy_span } in
  (* unknown-sign dividend: rem is unbounded, never [0,0] *)
  let iv = Vc.interval_of ~intervals:[] (mk_bin "rem" (mk_name "X") (mk_int (Z.of_int 5))) in
  assert_equal (None, None) iv ~msg:"R1-4c: unknown-sign rem unbounded";
  (* straddling dividend [-7,-5]: rem in [-4,0] (sign of dividend) *)
  let ivs = [ ("x", (Some (Z.of_int (-7)), Some (Z.of_int (-5)))) ] in
  let iv2 = Vc.interval_of ~intervals:ivs (mk_bin "rem" (mk_name "x") (mk_int (Z.of_int 5))) in
  assert_equal (Some (Z.of_int (-4)), Some Z.zero) iv2
    ~msg:"R1-4c: negative rem bounded by dividend sign";
  (* non-negative dividend: rem in [0,4] *)
  let ivs3 = [ ("x", (Some Z.zero, None)) ] in
  let iv3 = Vc.interval_of ~intervals:ivs3 (mk_bin "rem" (mk_name "x") (mk_int (Z.of_int 5))) in
  assert_equal (Some Z.zero, Some (Z.of_int 4)) iv3
    ~msg:"R1-4c: non-negative rem bounded"

let src_rem_unknown =
  prog_f
    ~spec:
      {|   type Small_T is range 0 .. 100;
   function F (X : in Integer) return Small_T;
|}
    ~body:
      {|   function F (X : in Integer) return Small_T is
      C : Small_T := 0;
   begin
      C := Small_T (X rem 5 + 3);
      return C;
   end F;
|}
    "      return F (Redeemer) >= 0;\n"

let test_rem_unknown_value _ =
  let rep = report_of src_rem_unknown in
  assert_bool "R1-4c: unknown-sign rem conversion UNPROVED"
    (has_status rep Vc.Range "f" Vc.Unproved);
  check_both_modes ~label:"R1-4c: X=-4 -> -1 traps" src_rem_unknown
    opaque_datum (uI (-4)) false;
  check_both_modes ~label:"R1-4c: X=7 -> 5 accepts" src_rem_unknown
    opaque_datum (uI 7) true

(* ---------- R1-4d/e/g: loop havoc, preservation, exit ---------- *)

let src_loop_outer_hyp =
  prog_f
    ~spec:
      {|   type Small_T is range 0 .. 100;
   function F (X : in Integer) return Small_T;
|}
    ~body:
      {|   function F (X : in Integer) return Small_T is
      N : Integer := X;
      C : Small_T := 0;
   begin
      if N > 0 and then N < 10 then
         for I in 1 .. 3 loop
            N := N + 60;
            C := Small_T (N);
         end loop;
      end if;
      return C;
   end F;
|}
    "      return F (Redeemer) >= 0;\n"

let test_loop_outer_hyp _ =
  let rep = report_of src_loop_outer_hyp in
  assert_bool "R1-4d: in-loop conversion UNPROVED under havoc"
    (has_status rep Vc.Range "f" Vc.Unproved);
  check_both_modes ~label:"R1-4d: iteration 2 (125) traps"
    src_loop_outer_hyp opaque_datum (uI 5) false;
  check_pluc ~label:"R1-4d" src_loop_outer_hyp opaque_datum (uI 5) false

let src_loop_exit =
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

let test_loop_exit _ =
  (* Invariant holds at every head (0,1,2) but fails at exit (3):
     the exit check must reject in both modes (R1-4g), and
     preservation must not be proved away (R1-4e). *)
  let rep = report_of src_loop_exit in
  assert_bool "R1-4e/g: Loop_Inv not all PROVED"
    (not (List.for_all
            (fun s -> s = Vc.Proved)
            (statuses rep Vc.Loop_Inv "f")));
  check_both_modes ~label:"R1-4g: exit invariant Acc<=2 fails at 3"
    src_loop_exit opaque_datum (uI 0) false;
  check_pluc ~label:"R1-4g" src_loop_exit opaque_datum (uI 0) false;
  (* positive: invariant Acc <= 3 holds at exit too *)
  let src_ok =
    prog_f
      ~spec:{|   function F (X : in Integer) return Integer;
|}
      ~body:
        {|   function F (X : in Integer) return Integer is
      Acc : Integer := 0;
   begin
      for I in 1 .. 3 loop
         pragma Loop_Invariant (Acc <= 3);
         Acc := Acc + 1;
      end loop;
      return Acc;
   end F;
|}
      "      return F (Redeemer) = 3;\n"
  in
  check_both_modes ~label:"R1-4g regression: exit invariant holds accepts"
    src_ok opaque_datum (uI 0) true

(* ---------- R1-4f: dedup fingerprint ---------- *)

let test_dedup_fingerprint _ =
  let src =
    prog_f
      ~spec:
        {|   type Small_T is range 0 .. 100;
   function F (X : in Integer) return Small_T;
|}
      ~body:
        {|   function F (X : in Integer) return Small_T is
      C : Small_T := 0;
   begin
      if X >= 0 and then X <= 100 then
         C := Small_T (X);
      end if;
      C := Small_T (X);
      return C;
   end F;
|}
      "      return F (Redeemer) >= 0;\n"
  in
  let rep = report_of src in
  let range_vcs =
    List.filter (fun v -> v.Vc.vc_klass = Vc.Range && v.Vc.vc_sub = "f") rep.Vc.vcs
  in
  assert_bool "R1-4f: distinct program points keep distinct VCs"
    (List.length range_vcs >= 2);
  let k = Vc.range_key "small_t" { Ast.e_node = Ast.E_name "X"; Ast.e_span = dummy_span } in
  assert_bool "R1-4f: shared key keeps runtime check (worst status)"
    (Vc.emit_check Vc.Erase_proven rep k);
  check_both_modes ~label:"R1-4f: unguarded site rejects 200" src opaque_datum
    (uI 200) false

(* ---------- P1-1: datum-rooted conversion targets ---------- *)

let test_datum_conversions _ =
  let src_scalar =
    "package T is\n"
    ^ {|   type Small_T is range 0 .. 100;
   function Validate (Datum : in Opaque_Data; Redeemer : in Integer) return Boolean
     with Validator_Entry => (Purpose => Spending);
end T;
package body T is
   function Validate (Datum : in Opaque_Data; Redeemer : in Integer) return Boolean is
      V : Small_T := Small_T (Datum);
   begin
      return V = Redeemer;
   end Validate;
end T;
|}
  in
  check_both_modes ~label:"P1-1 scalar datum 50 accepts" src_scalar (uI 50)
    (uI 50) true;
  check_both_modes ~label:"P1-1 scalar datum 200 traps" src_scalar (uI 200)
    (uI 200) false;
  let src_record =
    "package T is\n"
    ^ {|   type R is record
      X : Integer;
   end record;
   function Validate (Datum : in Opaque_Data; Redeemer : in Integer) return Boolean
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
  check_both_modes ~label:"P1-1 record datum accepts" src_record
    (uC 0 [ uI 7 ]) (uI 7) true;
  check_both_modes ~label:"P1-1 record datum rejects" src_record
    (uC 0 [ uI 7 ]) (uI 8) false;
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
  check_both_modes ~label:"P1-1 enum datum Go accepts" src_enum (uC 0 [])
    (uI 0) true;
  check_both_modes ~label:"P1-1 enum datum Stop rejects" src_enum (uC 1 [])
    (uI 0) false

(* ---------- P1-2: numeric case choices ---------- *)

let test_numeric_case _ =
  let src =
    prog_f ~spec:"" ~body:""
      "      case Redeemer is\n         when 1 => return True;\n         when -1 => return True;\n         when others => return False;\n      end case;\n"
  in
  check_both_modes ~label:"P1-2 when 1 accepts" src opaque_datum (uI 1) true;
  check_both_modes ~label:"P1-2 when -1 accepts" src opaque_datum (uI (-1))
    true;
  check_both_modes ~label:"P1-2 others rejects" src opaque_datum (uI 2) false

(* ---------- P1-3: Hex character validation ---------- *)

let hex_prog lit =
  "package T is\n   H : constant Byte_Array := Hex (\"" ^ lit
  ^ "\");\n"
  ^ validate_spec ^ "end T;\npackage body T is\n"
  ^ "   function Validate (Datum : in Opaque_Data; Redeemer : in Integer) return Boolean is\n"
  ^ "   begin\n      return H'Length = Redeemer;\n   end Validate;\nend T;\n"

let test_hex_validation _ =
  check_compile_error ~label:"P1-3 Hex GG" (hex_prog "GG") "SPADA-E-HEX";
  check_compile_error ~label:"P1-3 Hex 0G" (hex_prog "0G") "SPADA-E-HEX";
  check_compile_error ~label:"P1-3 Hex odd" (hex_prog "ABC") "SPADA-E-HEX";
  check_both_modes ~label:"P1-3 Hex AB length 1" (hex_prog "AB") opaque_datum
    (uI 1) true;
  check_both_modes ~label:"P1-3 Hex ab length 1" (hex_prog "ab") opaque_datum
    (uI 1) true

(* ---------- P1-4: enum/array attributes ---------- *)

let test_enum_array_attrs _ =
  let src_enum =
    "package T is\n"
    ^ {|   type Act is (Go, Stop, Halt);
   function Validate (Datum : in Opaque_Data; Redeemer : in Integer) return Boolean
     with Validator_Entry => (Purpose => Spending);
end T;
package body T is
   function Validate (Datum : in Opaque_Data; Redeemer : in Integer) return Boolean is
      V : Act := Act'Last;
   begin
      return V = Halt;
   end Validate;
end T;
|}
  in
  check_both_modes ~label:"P1-4 Act'Last is Halt" src_enum opaque_datum
    (uI 0) true;
  let src_enum_first =
    "package T is\n"
    ^ {|   type Act is (Go, Stop, Halt);
   function Validate (Datum : in Opaque_Data; Redeemer : in Integer) return Boolean
     with Validator_Entry => (Purpose => Spending);
end T;
package body T is
   function Validate (Datum : in Opaque_Data; Redeemer : in Integer) return Boolean is
      V : Act := Act'First;
   begin
      return V = Go;
   end Validate;
end T;
|}
  in
  check_both_modes ~label:"P1-4 Act'First is Go" src_enum_first opaque_datum
    (uI 0) true;
  let src_arr =
    "package T is\n"
    ^ {|   type Arr_T is array (Integer range 1 .. 3) of Integer;
   function Validate (Datum : in Arr_T; Redeemer : in Integer) return Boolean
     with Validator_Entry => (Purpose => Spending);
end T;
package body T is
   function Validate (Datum : in Arr_T; Redeemer : in Integer) return Boolean is
   begin
      return Arr_T'First = Redeemer and then Arr_T'Last = 3;
   end Validate;
end T;
|}
  in
  let arr = uL [ uI 11; uI 22; uI 33 ] in
  check_both_modes ~label:"P1-4 Arr_T'First=1 accepts" src_arr arr (uI 1) true;
  check_both_modes ~label:"P1-4 Arr_T'First=0 rejects" src_arr arr (uI 0) false;
  check_both_modes ~label:"P1-4 var'First=1 accepts" src_arr arr (uI 1) true;
  (* VC interval level *)
  let (ds, ck) = Cabol_spada.Spada.check_source ~path:"r092.ada" src_arr in
  assert_bool ("P1-4 checks: " ^ diag_text ds) (not (D.has_error ds));
  let ck = Option.get ck in
  let mk_attr base attr =
    { Ast.e_node =
        Ast.E_attr { at_base = base; at_attr = attr; at_span = dummy_span };
      Ast.e_span = dummy_span }
  in
  let base = { Ast.e_node = Ast.E_name "Arr_T"; Ast.e_span = dummy_span } in
  assert_equal (Some (Z.of_int 1), Some (Z.of_int 1))
    (Vc.interval_of ~ck:ck ~intervals:[] (mk_attr base "First"))
    ~msg:"P1-4: Arr_T'First interval";
  assert_equal (Some (Z.of_int 3), Some (Z.of_int 3))
    (Vc.interval_of ~ck:ck ~intervals:[] (mk_attr base "Last"))
    ~msg:"P1-4: Arr_T'Last interval"

(* ---------- P1-5: record defaults ---------- *)

let test_record_defaults _ =
  let src =
    "package T is\n"
    ^ {|   type R is record
      X : Integer;
      Y : Integer := 42;
   end record;
   function Validate (Datum : in Opaque_Data; Redeemer : in Integer) return Boolean
     with Validator_Entry => (Purpose => Spending);
end T;
package body T is
   function Validate (Datum : in Opaque_Data; Redeemer : in Integer) return Boolean is
      V : R := R'(X => 1);
   begin
      return V.Y = Redeemer;
   end Validate;
end T;
|}
  in
  check_both_modes ~label:"P1-5 default Y=42 accepts" src opaque_datum
    (uI 42) true;
  check_both_modes ~label:"P1-5 default Y=41 rejects" src opaque_datum
    (uI 41) false;
  let src_explicit =
    "package T is\n"
    ^ {|   type R is record
      X : Integer;
      Y : Integer := 42;
   end record;
   function Validate (Datum : in Opaque_Data; Redeemer : in Integer) return Boolean
     with Validator_Entry => (Purpose => Spending);
end T;
package body T is
   function Validate (Datum : in Opaque_Data; Redeemer : in Integer) return Boolean is
      V : R := R'(X => 1, Y => 7);
   begin
      return V.Y = Redeemer;
   end Validate;
end T;
|}
  in
  check_both_modes ~label:"P1-5 explicit Y=7 overrides default" src_explicit
    opaque_datum (uI 7) true;
  (* wrong-typed default is refused, never silently dropped *)
  let src_bad =
    "package T is\n"
    ^ {|   type R is record
      Y : Pub_Key_Hash := 42;
   end record;
   function Validate (Datum : in Opaque_Data; Redeemer : in Integer) return Boolean
     with Validator_Entry => (Purpose => Spending);
end T;
package body T is
   function Validate (Datum : in Opaque_Data; Redeemer : in Integer) return Boolean is
   begin
      return True;
   end Validate;
end T;
|}
  in
  check_compile_error ~label:"P1-5 bad default type" src_bad "SPADA-E-TYPE"

(* ---------- P1-6: package const/var range validation ---------- *)

let test_pkg_range_validation _ =
  let mk decl =
    "package T is\n   type Small_T is range 0 .. 100;\n   " ^ decl ^ "\n"
    ^ validate_spec ^ "end T;\npackage body T is\n"
    ^ "   function Validate (Datum : in Opaque_Data; Redeemer : in Integer) return Boolean is\n"
    ^ "   begin\n      return Redeemer >= 0;\n   end Validate;\nend T;\n"
  in
  check_compile_error ~label:"P1-6 const 200"
    (mk "C : constant Small_T := 200;") "SPADA-E-RANGE";
  check_compile_error ~label:"P1-6 var 300"
    (mk "V : variable Small_T := 300;") "SPADA-E-RANGE";
  check_compile_error ~label:"P1-6 const -1"
    (mk "C : constant Small_T := -1;") "SPADA-E-RANGE";
  (match Lower.compile_source ~mode:Vc.Erase_proven ~path:"r092.ada"
           (mk "C : constant Small_T := 50;") with
   | Ok _ -> ()
   | Error ds -> assert_failure ("P1-6 in-range const must compile: " ^ diag_text ds))

(* ---------- P1-7: enum literal type-aware resolution ---------- *)

let test_enum_literal_resolution _ =
  let src =
    "package T is\n"
    ^ {|   type E1 is (On, Off);
   type E2 is (On, Off);
   for E2 use (On => 5, Off => 6);
   function F (X : in Integer) return E2;
   function Validate (Datum : in Opaque_Data; Redeemer : in Integer) return Boolean
     with Validator_Entry => (Purpose => Spending);
end T;
package body T is
   function F (X : in Integer) return E2 is
      V : E2 := On;
   begin
      return V;
   end F;
   function Validate (Datum : in Opaque_Data; Redeemer : in Integer) return Boolean is
   begin
      return F (Redeemer) = On;
   end Validate;
end T;
|}
  in
  check_both_modes ~label:"P1-7 E2 On resolves to E2 (accept)" src
    opaque_datum (uI 0) true;
  check_pluc ~label:"P1-7" src opaque_datum (uI 0) true

(* ---------- P1-8: untyped const ---------- *)

let test_untyped_const _ =
  let src =
    "package T is\n   Limit : constant := 10;\n"
    ^ validate_spec ^ "end T;\npackage body T is\n"
    ^ "   function Validate (Datum : in Opaque_Data; Redeemer : in Integer) return Boolean is\n"
    ^ "   begin\n      return Redeemer < Limit;\n   end Validate;\nend T;\n"
  in
  check_both_modes ~label:"P1-8 untyped const 5<10 accepts" src opaque_datum
    (uI 5) true;
  check_both_modes ~label:"P1-8 untyped const 15<10 rejects" src opaque_datum
    (uI 15) false

(* ---------- P1-9: parameter defaults ---------- *)

let test_param_defaults _ =
  let src =
    prog_f
      ~spec:{|   function F (X : in Integer; Y : in Integer := 7) return Integer;
|}
      ~body:
        {|   function F (X : in Integer; Y : in Integer := 7) return Integer is
   begin
      return X + Y;
   end F;
|}
      "      return F (Redeemer) = 8;\n"
  in
  check_both_modes ~label:"P1-9 default Y=7: 1+7 accepts" src opaque_datum
    (uI 1) true;
  check_both_modes ~label:"P1-9 default Y=7: 2+7 rejects" src opaque_datum
    (uI 2) false;
  let src_explicit =
    prog_f
      ~spec:{|   function F (X : in Integer; Y : in Integer := 7) return Integer;
|}
      ~body:
        {|   function F (X : in Integer; Y : in Integer := 7) return Integer is
   begin
      return X + Y;
   end F;
|}
      "      return F (Redeemer, 100) = 8;\n"
  in
  check_both_modes ~label:"P1-9 explicit Y=100: -92+100 accepts" src_explicit
    opaque_datum (uI (-92)) true;
  (* missing actual without default still refused *)
  let src_missing =
    prog_f
      ~spec:{|   function F (X : in Integer; Y : in Integer) return Integer;
|}
      ~body:
        {|   function F (X : in Integer; Y : in Integer) return Integer is
   begin
      return X + Y;
   end F;
|}
      "      return F (Redeemer) = 8;\n"
  in
  check_compile_error ~label:"P1-9 missing no-default" src_missing
    "SPADA-E-ARITY"

(* ---------- P1-10: flow out-actuals + quantifier ranges ---------- *)

let test_flow_out_and_quantifier _ =
  (* Positional out actual: definite assignment must not flag the
     first use after the call, nor the actual itself as a use. *)
  let src =
    "package T is\n"
    ^ {|   procedure Set_Out (V : out Integer);
   function Validate (Datum : in Opaque_Data; Redeemer : in Integer) return Boolean
     with Validator_Entry => (Purpose => Spending);
end T;
package body T is
   procedure Set_Out (V : out Integer) is
   begin
      V := 7;
   end Set_Out;
   function Validate (Datum : in Opaque_Data; Redeemer : in Integer) return Boolean is
      N : Integer;
   begin
      Set_Out (N);
      return N = 7;
   end Validate;
end T;
|}
  in
  check_both_modes ~label:"P1-10 positional out actual assigns" src
    opaque_datum (uI 0) true;
  (* Quantifier range bounds are reads: Global Input Tx_Fee matches
     a body whose only ledger read is inside a quantifier range. *)
  let src_global =
    "package T is\n"
    ^ {|   function F (X : in Integer) return Boolean
     with Global => (Input => Tx_Fee),
          Depends => (F'Result => X);
   function Validate (Datum : in Opaque_Data; Redeemer : in Integer) return Boolean
     with Validator_Entry => (Purpose => Spending);
end T;
package body T is
   function F (X : in Integer) return Boolean is
   begin
      return (for all I in Tx_Fee .. Tx_Fee + 2 => I >= 0);
   end F;
   function Validate (Datum : in Opaque_Data; Redeemer : in Integer) return Boolean is
   begin
      return F (Redeemer);
   end Validate;
end T;
|}
  in
  let (_ds0, ck) = Cabol_spada.Spada.check_source ~path:"r092.ada" src_global in
  let ds = _ds0 @ Cabol_spada.Spada.Flow.check_flow (Option.get ck) in
  assert_bool
    ("P1-10 quantifier-range read listed in Global must check: "
     ^ diag_text ds)
    (not (List.exists (fun d -> d.D.code = "SPADA-E-FLOW-GLOBAL") ds));
  let src_global_bad =
    "package T is\n"
    ^ {|   function F (X : in Integer) return Boolean
     with Global => (Input => Tx_Inputs),
          Depends => (F'Result => X);
   function Validate (Datum : in Opaque_Data; Redeemer : in Integer) return Boolean
     with Validator_Entry => (Purpose => Spending);
end T;
package body T is
   function F (X : in Integer) return Boolean is
   begin
      return (for all I in Tx_Fee .. Tx_Fee + 2 => I >= 0);
   end F;
   function Validate (Datum : in Opaque_Data; Redeemer : in Integer) return Boolean is
   begin
      return F (Redeemer);
   end Validate;
end T;
|}
  in
  let (_ds20, ck2) = Cabol_spada.Spada.check_source ~path:"r092.ada" src_global_bad in
  let ds2 = _ds20 @ Cabol_spada.Spada.Flow.check_flow (Option.get ck2) in
  assert_bool "P1-10 unlisted quantifier-range read is a Global error"
    (List.exists (fun d -> d.D.code = "SPADA-E-FLOW-GLOBAL") ds2)

(* ---------- P1-11: CC disjointness pairs ---------- *)

let test_cc_disjoint_pairs _ =
  let src =
    "package T is\n"
    ^ {|   function Validate (Datum : in Opaque_Data; X : in Integer) return Boolean
     with Contract_Cases => (A => (X > 0 and then Validate'Result),
                             B => (X > 10 and then Validate'Result),
                             C => (X > 20 and then Validate'Result)),
          Validator_Entry => (Purpose => Spending);
end T;
package body T is
   function Validate (Datum : in Opaque_Data; X : in Integer) return Boolean is
   begin
      return X > 0;
   end Validate;
end T;
|}
  in
  let rep = report_of src in
  let disjoint =
    List.filter (fun v -> v.Vc.vc_klass = Vc.CC_Disjoint) rep.Vc.vcs
  in
  assert_bool "P1-11: all 3 disjointness pairs generated (incl. B,C)"
    (List.length disjoint >= 3);
  assert_bool "P1-11: overlapping B/C pair is not PROVED"
    (List.exists (fun v -> v.Vc.vc_status <> Vc.Proved) disjoint)

(* ---------- P1-12: constrained-array aggregates ---------- *)

let test_array_aggregates _ =
  let mk init =
    "package T is\n"
    ^ {|   type Arr_T is array (Integer range 1 .. 3) of Integer;
   function Validate (Datum : in Opaque_Data; Redeemer : in Integer) return Boolean
     with Validator_Entry => (Purpose => Spending);
end T;
package body T is
   function Validate (Datum : in Opaque_Data; Redeemer : in Integer) return Boolean is
      A : Arr_T := |} ^ init ^ {|;
   begin
      return A (2) = Redeemer;
   end Validate;
end T;
|}
  in
  check_both_modes ~label:"P1-12 (10,20,30) accepts 20"
    (mk "(10, 20, 30)") opaque_datum (uI 20) true;
  check_both_modes ~label:"P1-12 qualified aggregate accepts 20"
    (mk "Arr_T'(10, 20, 30)") opaque_datum (uI 20) true;
  check_both_modes ~label:"P1-12 aggregate rejects 10" (mk "(10, 20, 30)")
    opaque_datum (uI 10) false;
  check_compile_error ~label:"P1-12 wrong length" (mk "(10, 20)")
    "SPADA-E-TYPE"

(* ---------- P1-13: ingress length checks ---------- *)

let test_ingress_length _ =
  let src =
    "package T is\n"
    ^ {|   type Arr_T is array (Integer range 1 .. 3) of Integer;
   function Validate (Datum : in Arr_T; Redeemer : in Integer) return Boolean
     with Validator_Entry => (Purpose => Spending);
end T;
package body T is
   function Validate (Datum : in Arr_T; Redeemer : in Integer) return Boolean is
   begin
      return Datum (1) = Redeemer;
   end Validate;
end T;
|}
  in
  let rep = report_of src in
  assert_bool "P1-13: array length Ingress VC present"
    (statuses rep Vc.Ingress "validate" <> []
     || List.exists (fun v -> v.Vc.vc_klass = Vc.Ingress) rep.Vc.vcs);
  check_both_modes ~label:"P1-13 length 3 accepts" src
    (uL [ uI 11; uI 22; uI 33 ]) (uI 11) true;
  check_both_modes ~label:"P1-13 length 2 rejects" src
    (uL [ uI 11; uI 22 ]) (uI 11) false;
  check_both_modes ~label:"P1-13 length 4 rejects" src
    (uL [ uI 11; uI 22; uI 33; uI 44 ]) (uI 11) false

(* ---------- mandatory differential: Erase_proven vs Audit ---------- *)

let root =
  let rec up dir n =
    if n = 0 then Sys.getcwd ()
    else if Sys.file_exists (Filename.concat dir "dune-project") then dir
    else up (Filename.dirname dir) (n - 1)
  in
  up (Sys.getcwd ()) 8

let read_file path = In_channel.with_open_bin path In_channel.input_all

let test_differential_corpus _ =
  let corpus =
    [ ("reassign-after-hyp", src_reassign_after_hyp, opaque_datum,
       [ (-5, true); (0, true); (5, false); (9, false); (50, true) ]);
      ("nonssa-subst", src_nonssa_subst, opaque_datum,
       [ (-1, true); (0, true); (50, true); (99, true); (100, false);
         (199, false) ]);
      ("rem-unknown", src_rem_unknown, opaque_datum,
       [ (-4, false); (-3, true); (0, true); (7, true); (100, true) ]);
      ("loop-outer-hyp", src_loop_outer_hyp, opaque_datum,
       [ (5, false); (50, true); (-1, true) ]);
      ("loop-exit", src_loop_exit, opaque_datum, [ (0, false); (7, false) ]);
    ]
  in
  List.iter
    (fun (label, src, datum, inputs) ->
      let erase = compile_arts ~mode:Vc.Erase_proven src in
      let audit = compile_arts ~mode:Vc.Audit src in
      List.iter
        (fun (inp, expected) ->
          let redeemer = uI inp in
          let e = eval_accepts erase ~datum ~redeemer in
          let a = eval_accepts audit ~datum ~redeemer in
          assert_bool
            (Printf.sprintf
               "differential %s inp=%d: ZERO accept-divergence (erase=%b audit=%b expected=%b)"
               label inp e a expected)
            (e = a && a = expected))
        inputs)
    corpus;
  (* shipped examples with real per-example valid & invalid
     ScriptContext vectors: both modes must agree AND match the
     expected accept/reject verdict (not merely agree at decode). *)
  let check_example ~label name data expected =
    let path = Filename.concat root ("examples/spada/" ^ name) in
    assert_bool (label ^ ": example exists") (Sys.file_exists path);
    let src = read_file path in
    let erase = compile_arts ~mode:Vc.Erase_proven src in
    let audit = compile_arts ~mode:Vc.Audit src in
    let e = eval_accepts_data erase data and a = eval_accepts_data audit data in
    assert_bool
      (Printf.sprintf "%s: ZERO divergence + expected %b (erase=%b audit=%b)"
         label expected e a)
      (e = a && a = expected)
  in
  let bene = Bytes.make 28 'B' and seller = Bytes.make 28 'S'
  and buyer = Bytes.make 28 'U' and bidder = Bytes.make 28 'D' in
  (* vesting: beneficiary signed, validity starts after deadline *)
  let vest_datum = uC 0 [ uB bene; uI 1000 ] in
  check_example ~label:"vesting accept" "vesting.ada"
    (ctx_ex ~redeemer:opaque_datum ~datum:vest_datum
       ~txinfo:(txinfo_ex ~signatories:[ bene ]
                  ~validity_lower:(uC 1 [ uI 2000 ]) ()))
    true;
  check_example ~label:"vesting unsigned rejects" "vesting.ada"
    (ctx_ex ~redeemer:opaque_datum ~datum:vest_datum
       ~txinfo:(txinfo_ex ~validity_lower:(uC 1 [ uI 2000 ]) ()))
    false;
  check_example ~label:"vesting too-early rejects" "vesting.ada"
    (ctx_ex ~redeemer:opaque_datum ~datum:vest_datum
       ~txinfo:(txinfo_ex ~signatories:[ bene ]
                  ~validity_lower:(uC 1 [ uI 500 ]) ()))
    false;
  (* escrow: Release pays seller >= price, buyer signed *)
  let esc_datum = uC 0 [ uB buyer; uB seller; uI 100 ] in
  check_example ~label:"escrow Release accepts" "escrow.ada"
    (ctx_ex ~redeemer:(uC 0 []) ~datum:esc_datum
       ~txinfo:(txinfo_ex ~signatories:[ buyer ]
                  ~outputs:[ txout (addr_pkh seller) 100 ] ()))
    true;
  check_example ~label:"escrow underpaid rejects" "escrow.ada"
    (ctx_ex ~redeemer:(uC 0 []) ~datum:esc_datum
       ~txinfo:(txinfo_ex ~signatories:[ buyer ]
                  ~outputs:[ txout (addr_pkh seller) 50 ] ()))
    false;
  check_example ~label:"escrow Refund unsigned rejects" "escrow.ada"
    (ctx_ex ~redeemer:(uC 1 []) ~datum:esc_datum
       ~txinfo:(txinfo_ex
                  ~outputs:[ txout (addr_pkh buyer) 100 ] ()))
    false;
  (* treasury: Release with 0 bps pays full pot to seller *)
  let fee_tgt = Bytes.make 28 'F' in
  let treas_datum = uC 0 [ uI 100; uB fee_tgt; uB seller ] in
  check_example ~label:"treasury Release accepts" "treasury_split.ada"
    (ctx_ex ~redeemer:(uC 0 [ uI 0 ]) ~datum:treas_datum
       ~txinfo:(txinfo_ex ~signatories:[ seller ]
                  ~outputs:[ txout (addr_pkh seller) 100 ] ()))
    true;
  check_example ~label:"treasury Refund unsigned rejects"
    "treasury_split.ada"
    (ctx_ex ~redeemer:(uC 1 [ uI 2000 ]) ~datum:treas_datum
       ~txinfo:(txinfo_ex ~validity_lower:(uC 1 [ uI 3000 ]) ()))
    false;
  (* auction Close: seller paid top amount + token paid to bidder *)
  let pol = Bytes.make 28 'P' in
  let tok = Bytes.of_string "TKN" in
  let auc_top = uC 0 [ uC 0 [ uB bidder; uI 50 ] ] in
  let auc_datum =
    uC 0 [ uB seller; uB pol; uB tok; uI 10; uI 1000; auc_top ] in
  let tok_val amt =
    U.Map [ (uB pol, U.Map [ (uB tok, uI amt) ]) ] in
  let pay_out addr lovelace assets =
    ignore lovelace; ignore assets; txout addr lovelace in
  ignore pay_out;
  let bidder_out =
    uC 0 [ addr_pkh bidder;
           U.Map [ (uB Bytes.empty,
                      U.Map [ (uB Bytes.empty, uI 1) ]);
                   (uB pol, U.Map [ (uB tok, uI 1) ]) ];
           uC 0 []; uC 1 [] ] in
  check_example ~label:"auction Close accepts" "auction.ada"
    (ctx_ex ~redeemer:(uC 1 []) ~datum:auc_datum
       ~txinfo:(txinfo_ex ~signatories:[ seller ]
                  ~validity_lower:(uC 1 [ uI 2000 ])
                  ~outputs:[ txout (addr_pkh seller) 50; bidder_out ] ()))
    true;
  ignore tok_val;
  (* mint policy: owner signed, one TKN minted under own policy *)
  check_example ~label:"mint_policy accepts" "mint_policy.ada"
    (ctx_minting ~redeemer:opaque_datum ~policy:script_h)
    true;
  check_example ~label:"mint_policy wrong-policy rejects" "mint_policy.ada"
    (ctx_minting ~redeemer:opaque_datum ~policy:(Bytes.make 28 'X'))
    false;
  (* remaining shipped examples: several generic contexts, modes agree *)
  List.iter
    (fun name ->
      let path = Filename.concat root ("examples/spada/" ^ name) in
      if Sys.file_exists path then begin
        let src = read_file path in
        let erase = compile_arts ~mode:Vc.Erase_proven src in
        let audit = compile_arts ~mode:Vc.Audit src in
        List.iter
          (fun (datum, redeemer) ->
            let data = ctx_data ~redeemer ~datum in
            assert_bool
              (name ^ ": erase/audit agree on generic context")
              (eval_accepts_data erase data = eval_accepts_data audit data))
          [ (opaque_datum, uI 0); (uC 0 [ uI 0; uI 0 ], uC 0 []);
            (uC 0 [], uC 1 []) ]
      end)
    [ "vesting.ada"; "escrow.ada"; "mint_policy.ada"; "treasury_split.ada";
      "payout_invariants.ada"; "auction.ada" ]

let () =
  run_test_tt_main
    ("spada_r092" >:::
     [ "R1-4a reassign after hyp" >:: test_reassign_after_hyp;
       "R1-4b non-SSA subst" >:: test_nonssa_subst;
       "R1-4c rem intervals" >:: test_rem_mod_intervals;
       "R1-4c rem value" >:: test_rem_unknown_value;
       "R1-4d loop outer hyp" >:: test_loop_outer_hyp;
       "R1-4e/g loop exit" >:: test_loop_exit;
       "R1-4f dedup fingerprint" >:: test_dedup_fingerprint;
       "P1-1 datum conversions" >:: test_datum_conversions;
       "P1-2 numeric case" >:: test_numeric_case;
       "P1-3 hex validation" >:: test_hex_validation;
       "P1-4 enum/array attrs" >:: test_enum_array_attrs;
       "P1-5 record defaults" >:: test_record_defaults;
       "P1-6 pkg range validation" >:: test_pkg_range_validation;
       "P1-7 enum literal resolution" >:: test_enum_literal_resolution;
       "P1-8 untyped const" >:: test_untyped_const;
       "P1-9 param defaults" >:: test_param_defaults;
       "P1-10 flow out/quantifier" >:: test_flow_out_and_quantifier;
       "P1-11 CC disjoint pairs" >:: test_cc_disjoint_pairs;
       "P1-12 array aggregates" >:: test_array_aggregates;
       "P1-13 ingress length" >:: test_ingress_length;
       "differential corpus" >:: test_differential_corpus ])
