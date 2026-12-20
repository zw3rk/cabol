(** SPADA Wave S3 gates: VC classes, exact negative division
    semantics cross-checked against Zarith, McCormick conservation,
    dead-branch classification, ghost hard error, budget overflow. *)
open OUnit2
module Ast = Cabol_spada.Spada.Ast
module Ck = Cabol_spada.Spada.Check
module Vc = Cabol_spada.Spada.Vc
module D = Cabol_backend.Diagnostic

let sp0 =
  { D.filename = "t.ada"; D.line_start = 1; D.line_end = 1;
    D.col_start = 0; D.col_end = 1 }

let mk_int z = { Ast.e_node = Ast.E_int z; Ast.e_span = sp0 }
let mk_name n = { Ast.e_node = Ast.E_name n; Ast.e_span = sp0 }
let mk_bin op l r = { Ast.e_node = Ast.E_binary (op, l, r); Ast.e_span = sp0 }

let z n = Z.of_int n

let check_ok src =
  let (ds, ck) = Cabol_spada.Spada.check_source ~path:"t.ada" src in
  let ds =
    List.filter (fun d -> d.D.code <> "SPADA-E-PURPOSE") ds
  in
  assert_bool
    (Printf.sprintf "snippet must check: %s"
       (String.concat "; " (List.map D.to_string ds)))
    (not (D.has_error ds));
  match ck with Some ck -> ck | None -> assert_failure "no checked program"

let report_of src =
  let ck = check_ok src in
  Vc.generate_and_prove ck

let statuses report klass sub =
  List.filter_map (fun v ->
    if v.Vc.vc_klass = klass && v.Vc.vc_sub = sub then Some v.Vc.vc_status
    else None) report.Vc.vcs

let has_status report klass sub st =
  List.mem st (statuses report klass sub)

let diag_codes report = List.map (fun d -> d.D.code) report.Vc.diags

(* ---------- exact Ada/UPLC division semantics ---------- *)

let test_div_semantics _ =
  (* hardcoded UPLC QuotientInteger/RemainderInteger/ModInteger table *)
  let table =
    [ (-7, 2, -3, -1, 1); (7, 2, 3, 1, 1); (-7, -2, 3, -1, -1);
      (7, -2, -3, 1, -1); (0, 5, 0, 0, 0); (-6, 3, -2, 0, 0) ]
  in
  List.iter (fun (a, b, q, r, m) ->
    assert_equal (Some (z q)) (Vc.ada_quot (z a) (z b)) ~msg:"quot";
    assert_equal (Some (z r)) (Vc.ada_rem (z a) (z b)) ~msg:"rem";
    assert_equal (Some (z m)) (Vc.ada_mod_ (z a) (z b)) ~msg:"mod") table;
  assert_equal None (Vc.ada_quot (z 1) Z.zero);
  assert_equal None (Vc.ada_rem (z 1) Z.zero);
  assert_equal None (Vc.ada_mod_ (z 1) Z.zero);
  (* Zarith grid cross-check via defining properties *)
  for a = -12 to 12 do
    for b = -4 to 4 do
      if b <> 0 then begin
        let (q, r, m) =
          (Option.get (Vc.ada_quot (z a) (z b)),
           Option.get (Vc.ada_rem (z a) (z b)),
           Option.get (Vc.ada_mod_ (z a) (z b)))
        in
        assert_bool "a = b*q + r" (Z.equal (z a) (Z.add (Z.mul (z b) q) r));
        let qf = Z.div (Z.sub (z a) m) (z b) in
        assert_bool "a = b*qf + m" (Z.equal (z a) (Z.add (Z.mul (z b) qf) m));
        assert_bool "|r| < |b|" (Z.compare (Z.abs r) (Z.abs (z b)) < 0);
        assert_bool "|m| < |b|" (Z.compare (Z.abs m) (Z.abs (z b)) < 0);
        assert_bool "rem sign = dividend sign"
          (Z.compare r Z.zero = 0
           || (a > 0 && Z.compare r Z.zero > 0)
           || (a < 0 && Z.compare r Z.zero < 0));
        assert_bool "mod sign = divisor sign"
          (Z.compare m Z.zero = 0
           || (b > 0 && Z.compare m Z.zero > 0)
           || (b < 0 && Z.compare m Z.zero < 0));
        (* independent truncating oracle via Z.div on magnitudes *)
        let qabs = Z.div (Z.abs (z a)) (Z.abs (z b)) in
        let qexp = if (a < 0) <> (b < 0) then Z.neg qabs else qabs in
        assert_equal qexp q ~msg:"quot oracle"
      end
    done
  done

let test_intervals _ =
  let ivs = [ ("x", (Some (z (-7)), Some (z (-5)))) ] in
  let quot = Vc.interval_of ~intervals:ivs (mk_bin "/" (mk_name "x") (mk_int (z 2))) in
  assert_equal (Some (z (-3)), Some (z (-2))) quot ~msg:"interval quot";
  let rem = Vc.interval_of ~intervals:ivs (mk_bin "rem" (mk_name "x") (mk_int (z 2))) in
  assert_equal (Some (z (-1)), Some Z.zero) rem ~msg:"interval rem";
  let md = Vc.interval_of ~intervals:ivs (mk_bin "mod" (mk_name "x") (mk_int (z 2))) in
  assert_equal (Some Z.zero, Some Z.one) md ~msg:"interval mod";
  (* eval_Z agrees on witnesses *)
  let e = mk_bin "mod" (mk_name "x") (mk_int (z 2)) in
  assert_equal (Some Z.one) (Vc.eval_int_Z [ ("x", z (-7)) ] e)

let test_mccormick _ =
  let pot = mk_name "Pot" and fee = mk_name "Fee_Bps" in
  let lhs =
    mk_bin "+"
      (mk_bin "/" (mk_bin "*" pot (mk_bin "-" (mk_int (z 10000)) fee)) (mk_int (z 10000)))
      (mk_bin "/" (mk_bin "*" pot fee) (mk_int (z 10000)))
  in
  let goal = mk_bin "<=" lhs pot in
  let intervals =
    [ ("pot", (Some Z.zero, Some (Z.of_string "45000000000000000")));
      ("fee_bps", (Some Z.zero, Some (z 10000))) ]
  in
  let (st, _, _, budget) =
    Vc.prove_formula ?ck:None ?subst:None ~intervals ~hyps:[] ~goal
  in
  assert_bool "McCormick budget" (not budget);
  assert_equal Vc.Proved st ~msg:"McCormick conservation PROVED"

let lovelace_assign_src guard =
  Printf.sprintf
    {|package T is
  function F (A : in Lovelace; B : in Lovelace) return Lovelace
    with Global => (Input => Tx_Signatories),
         Depends => (F'Result => (A, B), null => Tx_Signatories);
end T;
package body T is
  function F (A : in Lovelace; B : in Lovelace) return Lovelace is
     C : Lovelace := 0;
  begin
     %s
     return C;
  end F;
end T;
|} guard

let test_range_triples _ =
  (* unguarded A - B on Lovelace: UNPROVED *)
  let r1 = report_of (lovelace_assign_src "C := A - B;") in
  assert_bool "unguarded range UNPROVED"
    (has_status r1 Vc.Range "f" Vc.Unproved);
  (* guarded by A >= B: PROVED *)
  let r2 =
    report_of (lovelace_assign_src "if A >= B then\n        C := A - B;\n     end if;")
  in
  assert_bool "guarded range PROVED"
    (has_status r2 Vc.Range "f" Vc.Proved);
  (* always-failing: A < B branch assigning A - B: REFUTED *)
  let r3 =
    report_of (lovelace_assign_src "if A < B then\n        C := A - B;\n     end if;")
  in
  assert_bool "always-failing range REFUTED"
    (has_status r3 Vc.Range "f" Vc.Refuted);
  assert_bool "refuted diagnostic"
    (List.mem "SPADA-E-VC-REFUTED" (diag_codes r3))

let test_dead_branch _ =
  let r =
    report_of
      (lovelace_assign_src
         "if A < B and then A >= B then\n        C := A - B;\n     end if;")
  in
  assert_bool "dead branch range PROVED (vacuous)"
    (has_status r Vc.Range "f" Vc.Proved);
  assert_bool "dead branch never REFUTED"
    (not (has_status r Vc.Range "f" Vc.Refuted));
  assert_bool "unreachable warning"
    (List.mem "SPADA-W-UNREACHABLE" (diag_codes r))

let div_src body =
  Printf.sprintf
    {|package T is
  function F (X : in Integer; D : in Integer) return Integer
    with Global => (Input => Tx_Signatories),
         Depends => (F'Result => (X, D));
end T;
package body T is
  function F (X : in Integer; D : in Integer) return Integer is
  begin
     %s
  end F;
end T;
|} body

let test_div0_and_short_circuit _ =
  let r1 = report_of (div_src "return X / D;") in
  assert_bool "unguarded Div0 UNPROVED" (has_status r1 Vc.Div0 "f" Vc.Unproved);
  let r2 =
    report_of (div_src "if D /= 0 then\n        return X / D;\n     end if;\n     return 0;")
  in
  assert_bool "guarded Div0 PROVED" (has_status r2 Vc.Div0 "f" Vc.Proved);
  (* and-then adds the guard hypothesis *)
  let r3 =
    report_of (div_src "if D /= 0 and then X / D > 1 then\n        return 1;\n     end if;\n     return 0;")
  in
  assert_bool "and-then short-circuit Div0 PROVED"
    (has_status r3 Vc.Div0 "f" Vc.Proved);
  (* eager and adds no guard hypothesis *)
  let r4 =
    report_of (div_src "if D /= 0 and X / D > 1 then\n        return 1;\n     end if;\n     return 0;")
  in
  assert_bool "eager and Div0 UNPROVED"
    (List.for_all (fun s -> s = Vc.Unproved) (statuses r4 Vc.Div0 "f")
     && statuses r4 Vc.Div0 "f" <> [])

let test_discriminant_cc_loop _ =
  let src =
    {|package T is
   type Kind_T is (Release, Refund);
   for Kind_T use (Release => 0, Refund => 1);
   type R_T (K : Kind_T) is record
      case K is
         when Release => Fee : Basis_Points;
         when Refund => Deadline : Posix_Time;
      end case;
   end record;
   function F (R : in R_T) return Basis_Points
     with Global => (Input => Tx_Signatories),
          Depends => (F'Result => R),
          Contract_Cases => (Rel => (R.K = Release and then R.Fee >= 0),
                             Ref => (R.K = Refund and then True),
                             Others => True);
end T;
package body T is
   function F (R : in R_T) return Basis_Points is
      Acc : Integer := 0;
   begin
      for I in 1 .. 4 loop
         pragma Loop_Invariant (Acc >= 0);
         Acc := Acc + 1;
      end loop;
      case R.K is
         when Release =>
            return R.Fee;
         when Refund =>
            return 0;
      end case;
      return 0;
   end F;
end T;
|}
  in
  let r = report_of src in
  assert_bool "discriminant inside arm PROVED"
    (has_status r Vc.Discriminant "f" Vc.Proved);
  assert_bool "CC disjoint PROVED" (has_status r Vc.CC_Disjoint "f" Vc.Proved);
  assert_bool "CC complete PROVED" (has_status r Vc.CC_Complete "f" Vc.Proved);
  assert_bool "loop invariant VC present" (statuses r Vc.Loop_Inv "f" <> [])

let test_predicates _ =
  let src =
    {|package T is
   type Small_T is range 0 .. 100
     with Static_Predicate => (V >= 0),
          Dynamic_Predicate => (V <= 100);
   function F (X : in Integer) return Small_T
     with Global => (Input => Tx_Signatories),
          Depends => (F'Result => X);
end T;
package body T is
   function F (X : in Integer) return Small_T is
   begin
      return Small_T (X);
   end F;
end T;
|}
  in
  let r = report_of src in
  assert_bool "Static_Pred VC present" (statuses r Vc.Static_Pred "f" <> []);
  assert_bool "Dynamic_Pred VC present" (statuses r Vc.Dynamic_Pred "f" <> []);
  assert_bool "Range VC present" (statuses r Vc.Range "f" <> [])

let test_ghost_unproved _ =
  let src =
    {|package T is
   function G (X : in Integer) return Boolean
     with Ghost => True,
          Post => (G'Result = (X > 10));
   function F (X : in Integer) return Boolean
     with Global => (Input => Tx_Signatories),
          Depends => (F'Result => X);
end T;
package body T is
   function G (X : in Integer) return Boolean is
   begin
      return X > 0;
   end G;
   function F (X : in Integer) return Boolean is
   begin
      return X > 0;
   end F;
end T;
|}
  in
  let r = report_of src in
  assert_bool "ghost VC unproved hard error"
    (List.mem "SPADA-E-GHOST-UNPROVED" (diag_codes r))

let test_budget_overflow _ =
  let hyps =
    List.init 50 (fun i ->
      mk_bin ">=" (mk_name (Printf.sprintf "x%d" i)) (mk_int Z.zero))
  in
  let goal = mk_bin ">=" (mk_name "x0") (mk_int Z.zero) in
  let (st, _, _, budget) =
    Vc.prove_formula ?ck:None ?subst:None ~intervals:[] ~hyps ~goal
  in
  assert_equal Vc.Unproved st ~msg:"budget overflow degrades to UNPROVED";
  assert_bool "budget flag set" budget

let test_vesting_post_and_congruence _ =
  let path = "../../examples/spada/vesting.ada" in
  let root = Sys.getcwd () in
  let src_path =
    if Sys.file_exists (Filename.concat root "examples/spada/vesting.ada") then
      Filename.concat root "examples/spada/vesting.ada"
    else path
  in
  let source = In_channel.with_open_bin src_path In_channel.input_all in
  let (ds, ck) = Cabol_spada.Spada.check_source ~path:src_path source in
  assert_bool "vesting checks" (not (D.has_error ds));
  let ck = Option.get ck in
  let r = Vc.generate_and_prove ck in
  let posts = statuses r Vc.Post "validate" in
  assert_bool "vesting Post VCs present" (posts <> []);
  assert_bool "vesting Post PROVED via congruence"
    (List.for_all (fun s -> s = Vc.Proved) posts);
  (* quantifier congruence: helper returning a fold, caller Post = call *)
  let src2 =
    {|package T is
   type D_T is record
      Who : Pub_Key_Hash;
   end record with Plutus_Tag => 0;
   function Any_Sig (Who : in Pub_Key_Hash) return Boolean
     with Global => (Input => Tx_Signatories),
          Depends => (Any_Sig'Result => (Who, Tx_Signatories));
   function Validate (Datum : in D_T; Redeemer : in Opaque_Data) return Boolean
     with Post => (if Validate'Result then Any_Sig (Datum.Who) else True),
          Global => (Input => Tx_Signatories),
          Depends => (Validate'Result => (Datum, Tx_Signatories), null => Redeemer),
          Validator_Entry => (Purpose => Spending);
end T;
package body T is
   function Any_Sig (Who : in Pub_Key_Hash) return Boolean is
   begin
      return (for some S of Tx_Signatories => S = Who);
   end Any_Sig;
   function Validate (Datum : in D_T; Redeemer : in Opaque_Data) return Boolean is
   begin
      return Any_Sig (Datum.Who);
   end Validate;
end T;
|}
  in
  let r2 = report_of src2 in
  assert_bool "quantifier congruence Post PROVED"
    (has_status r2 Vc.Post "validate" Vc.Proved)

let test_static_quantifier _ =
  let goal =
    { Ast.e_node =
        Ast.E_quant
          { Ast.q_all = true; Ast.q_var = "I";
            q_range = Some (mk_int Z.one, mk_int (z 100));
            q_coll = None;
            q_body = mk_bin ">=" (mk_name "I") (mk_int Z.one) };
      Ast.e_span = sp0 }
  in
  let (st, _, _, _) = Vc.prove_formula ?ck:None ?subst:None ~intervals:[] ~hyps:[] ~goal in
  assert_equal Vc.Proved st ~msg:"static quantifier symbolic PROVED"

let () =
  run_test_tt_main
    ("spada_vc" >:::
     [ "ada division semantics" >:: test_div_semantics;
       "intervals negative div/rem/mod" >:: test_intervals;
       "McCormick conservation" >:: test_mccormick;
       "range triples" >:: test_range_triples;
       "dead branch" >:: test_dead_branch;
       "div0 and short-circuit" >:: test_div0_and_short_circuit;
       "discriminant/cc/loop" >:: test_discriminant_cc_loop;
       "predicates" >:: test_predicates;
       "ghost unproved" >:: test_ghost_unproved;
       "budget overflow" >:: test_budget_overflow;
       "vesting post congruence" >:: test_vesting_post_and_congruence;
       "static quantifier" >:: test_static_quantifier ])
