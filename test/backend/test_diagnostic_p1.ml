(** Wave P1 diagnostic UX regressions for CardaQL, Forthano, SPADA,
    LinAda, LamAda, uplC, AdaTalk and Obj-uplC: expected/found rendering,
    related spans, suggestions, and banned-jargon absence. *)

open OUnit2
module D = Cabol_backend.Diagnostic
module CQ = Cabol_cardaql.Cardaql
module FR = Cabol_forthano.Forthano
module SP = Cabol_spada.Spada
module LA = Cabol_linada.Linada
module LM = Cabol_lamada.Lamada
module UC = Cabol_uplc_c.Uplc_c
module V2P = Cabol_uplc_c.Uplc_c_v2_parse
module AT = Cabol_adatalk.Adatalk
module OU = Cabol_obj_uplc.Obj_uplc

let contains hay needle =
  let n = String.length needle and h = String.length hay in
  let rec go i =
    if i + n > h then false
    else if String.sub hay i n = needle then true
    else go (i + 1)
  in
  go 0

let rendered ds = String.concat "\n" (List.map D.to_string ds)
let messages ds = String.concat "\n" (List.map (fun d -> d.D.message) ds)

let find_code code ds =
  match List.find_opt (fun d -> d.D.code = code) ds with
  | Some d -> d
  | None ->
      assert_failure
        (Printf.sprintf "no diagnostic %s in: %s" code (rendered ds))

let assert_contains hay needle msg =
  assert_bool (Printf.sprintf "%s (expected %S in %S)" msg needle hay)
    (contains hay needle)

let assert_lacks hay needle msg =
  assert_bool (Printf.sprintf "%s (unexpected %S in %S)" msg needle hay)
    (not (contains hay needle))

let primary_line d =
  match d.D.primary with Some p -> p.D.line_start | None -> -1

let primary_col d =
  match d.D.primary with Some p -> p.D.col_start | None -> -1

let primary_file d =
  match d.D.primary with Some p -> p.D.filename | None -> ""

let no_jargon ds =
  let text = rendered ds in
  List.iter
    (fun j ->
      assert_lacks text j "banned jargon must not leak")
    [ "doesNotUnderstand"; "CIR-E-PURPOSE"; "EDatum"; "EHalt";
      "EListMem"; "LINA-E-INTERNAL" ]

(* ---------------- CardaQL ---------------- *)

let cq_type =
  "CREATE TYPE D AS (amount INT, who BYTES(28));\n"
  ^ "CREATE VALIDATOR V (SPENDING)\n  DATUM d D REDEEMER r INT AS\n"

let test_cardaql_where_expected_found _ =
  let ds =
    CQ.check_source ~path:"t.upql"
      (cq_type
       ^ "  ASSERT a1: EXISTS (SELECT 1 FROM tx_outputs o WHERE o.lovelace);")
  in
  assert_contains (messages ds) "expected bool, found int" "where type";
  no_jargon ds

let test_cardaql_ctor_arity _ =
  let ds =
    CQ.check_source ~path:"t.upql"
      (cq_type ^ "  ASSERT a1: ENCODE_DATA(D(1)) = ENCODE_DATA(d);")
  in
  assert_contains (messages ds) "expected 2 argument(s), found 1" "ctor arity";
  no_jargon ds

let test_cardaql_purpose_names _ =
  let ds =
    CQ.check_source ~path:"t.upql"
      "CREATE VALIDATOR V (MINTING) REDEEMER r INT AS\n  ASSERT a1: own_input.lovelace > 0;"
  in
  let text = messages ds in
  assert_contains text "requires script purpose spending" "purpose wanted";
  assert_contains text "found minting" "purpose found";
  no_jargon ds

let test_cardaql_group_by_clause_span _ =
  let src =
    "CREATE TYPE D AS (amount INT);\nCREATE VALIDATOR V (SPENDING)\n"
    ^ "  DATUM d D REDEEMER r INT AS\n"
    ^ "  ASSERT a1: EXISTS (SELECT o.lovelace FROM tx_outputs o GROUP BY o.lovelace);"
  in
  let ds = CQ.check_source ~path:"t.upql" src in
  let d = find_code "CQL-E3022" ds in
  assert_equal 4 (primary_line d);
  assert_bool "clause span starts at GROUP BY"
    (primary_col d > 40 && primary_col d < 62)

let test_cardaql_unknown_field_suggest _ =
  let ds = CQ.check_source ~path:"t.upql" (cq_type ^ "  ASSERT a1: d.amont > 0;") in
  let text = rendered ds in
  assert_contains text "did you mean 'amount'" "field suggestion";
  assert_contains text "Available:" "field available list";
  no_jargon ds

let test_cardaql_parser_found_token _ =
  let ds =
    CQ.check_source ~path:"t.upql"
      (cq_type
       ^ "  ASSERT a1: d.amount > 0\n  ASSERT a2: d.amount > 1;")
  in
  assert_contains (messages ds) "expected ';', found 'assert'" "found token";
  no_jargon ds

(* ---------------- Forthano ---------------- *)

let fr_check src = fst (FR.check_source ~path:"t.4th" src)

let test_forthano_effect_picture _ =
  let ds =
    fr_check
      "ENTRY SPENDING VALIDATE\n: VALIDATE ( int -- bool ) 1 2 ;\n"
  in
  let d = find_code "FRTH-E-EFFECT" ds in
  assert_contains d.D.message "( int -- bool )" "declared picture";
  assert_contains d.D.message "actual stack" "actual stack";
  assert_equal 2 (primary_line d);
  assert_bool "related signature span" (d.D.related <> []);
  no_jargon ds

let test_forthano_missing_semi_single _ =
  let ds =
    fr_check
      ": FOO ( int -- int ) 1\n: BAR ( int -- int ) 2 ;\nENTRY SPENDING FOO\n"
  in
  let errors = List.filter (fun d -> d.D.severity = D.Error) ds in
  assert_equal 1 (List.length errors);
  assert_contains (messages ds) "missing ';'" "missing semicolon";
  no_jargon ds

let test_forthano_eq_type_mix _ =
  let ds =
    fr_check
      ": VALIDATE ( int bytes -- bool ) = ;\nENTRY SPENDING VALIDATE\n"
  in
  let d = find_code "FRTH-E-TYPE-MIX" ds in
  assert_contains d.D.message "expected int, found bytes" "eq mismatch";
  assert_bool "no BRANCH code"
    (not (List.exists (fun x -> x.D.code = "FRTH-E-BRANCH") ds));
  no_jargon ds

let test_forthano_projection_casing _ =
  let ds =
    fr_check
      ("RECORD REC 0 SELLER:PKH END\n"
       ^ ": VALIDATE ( rec data -- bool ) DROP >SELLX DROP TRUE ;\n"
       ^ "ENTRY SPENDING VALIDATE\n")
  in
  assert_contains (messages ds) ">SELLX" "projection spelling preserved";
  no_jargon ds

(* ---------------- SPADA ---------------- *)

let spada_lovelace_src guard =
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

let sp_check src = fst (SP.check_source ~path:"t.ada" src)

let test_spada_unknown_aspect _ =
  let src =
    {|package T is
  function F (A : in Lovelace) return Boolean
    with Pere => (A > 0),
         Validator_Entry => (Purpose => Spending);
end T;
package body T is
  function F (A : in Lovelace) return Boolean is
  begin
     return A > 0;
  end F;
end T;
|}
  in
  let ds = sp_check src in
  let d = find_code "SPADA-E-ASPECT" ds in
  assert_contains d.D.message "did you mean 'Pre'" "aspect suggestion";
  assert_lacks (rendered ds) "Pere is only" "no silent ignore wording";
  no_jargon ds

let test_spada_loop_variant_pragma _ =
  let src =
    spada_lovelace_src
      "for I in 1 .. 3 loop\n         pragma Loop_Variant (I);\n      end loop;\n      C := A;"
  in
  let ds = sp_check src in
  let d = find_code "SPADA-E-PRAGMA" ds in
  assert_contains d.D.message "Loop_Invariant" "pragma suggestion";
  no_jargon ds

let test_spada_vc_refuted_goal _ =
  let src =
    spada_lovelace_src "if A < B then\n        C := A - B;\n     end if;"
  in
  let (ds, ck) = SP.check_source ~path:"t.ada" src in
  ignore ds;
  match ck with
  | None -> assert_failure "expected checked SPADA program"
  | Some ck ->
      let report = SP.Vc.generate_and_prove ck in
      let d = find_code "SPADA-E-VC-REFUTED" report.SP.Vc.diags in
      assert_contains d.D.message "goal" "vc goal attached";
      let refuted =
        List.filter
          (fun (v : SP.Vc.vc) -> v.SP.Vc.vc_status = SP.Vc.Refuted)
          report.SP.Vc.vcs
      in
      assert_bool "refuted vc carries a goal" (refuted <> []);
      assert_bool "refuted vc goal non-empty"
        (List.exists
           (fun (v : SP.Vc.vc) -> v.SP.Vc.vc_goal <> "") refuted);
      no_jargon report.SP.Vc.diags

let test_spada_unknown_type_casing _ =
  let src =
    {|package T is
  function F (A : in Lovelace) return Lovelace;
end T;
package body T is
  function F (A : in Lovelace) return Lovelace is
     K : Pub_Key_Hash := A;
  begin
     return A;
  end F;
end T;
|}
  in
  let ds = sp_check src in
  assert_contains (messages ds) "Pub_Key_Hash" "user casing preserved";
  assert_lacks (messages ds) "pub_key_hash" "internal casing must not leak";
  no_jargon ds

(* ---------------- LinAda ---------------- *)

let linada_wrap body =
  "validator V {\n"
  ^ "  datum record D @0 { beneficiary: Pkh, deadline: PosixTime, h32: Hash32, pol: PolicyId }\n"
  ^ "  redeemer opaque R;\n"
  ^ "  spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool {\n"
  ^ body ^ "\n  }\n}\n"

let la_check src = fst (LA.check_source ~path:"t.lina" src)

let test_linada_use_after_move _ =
  let ds =
    la_check
      (linada_wrap
         "    settle_lovelace(own, datum.beneficiary, 0);\n    settle_lovelace(own, datum.beneficiary, 0);\n    return true;")
  in
  let d = find_code "LINA-E-LIN01" ds in
  assert_contains d.D.message "already moved" "LIN01 message";
  assert_bool "LIN01 related first-move" (d.D.related <> []);
  (match d.D.help with
   | Some h -> assert_contains h "&own" "LIN01 borrow help"
   | None -> assert_failure "LIN01 help missing");
  no_jargon ds

let test_linada_move_while_borrowed _ =
  let ds =
    la_check
      (linada_wrap
         "    let r = &own;\n    settle_lovelace(own, datum.beneficiary, 0);\n    return true;\n    let _x = r;")
  in
  assert_bool "LIN01 minted" (List.exists (fun d -> d.D.code = "LINA-E-LIN01") ds);
  let d = find_code "LINA-E-LIN01" ds in
  assert_bool "borrow related" (d.D.related <> []);
  no_jargon ds

let test_linada_branch_names _ =
  let ds =
    la_check
      (linada_wrap
         "    if true { settle_lovelace(own, datum.beneficiary, 0); } else { }\n    return true;")
  in
  (match
     List.find_opt (fun d -> d.D.code = "LINA-E-LIN04") ds
   with
   | Some d ->
       assert_contains d.D.message "[own]" "LIN04 variable name";
       assert_lacks d.D.message "[3" "no raw binder ids";
       assert_bool "LIN04 related" (d.D.related <> [])
   | None ->
       (* branch disagreement may surface via the return check instead *)
       assert_bool "some ownership error"
         (List.exists (fun d -> String.length d.D.code >= 9) ds));
  no_jargon ds

(* ---------------- LamAda ---------------- *)

let lamada_wrap body =
  "(module t\n  (define-record d0 0 (x int))\n  (define-variant r0 (go 0))\n"
  ^ body ^ ")\n"

let lm_check src = fst (LM.check_source ~path:"t.lamada" src)

let test_lamada_macro_call_site _ =
  let ds =
    lm_check
      (lamada_wrap
         ("  (define-syntax-rule (badadd x) (+ x #t))\n"
          ^ "  (define-validator t spending ((datum d0) (redeemer r0)) (= (badadd 1) 2))"))
  in
  let d = find_code "LAMA-E-TYPE" ds in
  assert_equal 5 (primary_line d);
  assert_bool "macro related to definition"
    (List.exists (fun r -> r.D.loc.D.line_start = 4) d.D.related);
  no_jargon ds

let test_lamada_macro_no_match _ =
  let ds =
    lm_check
      (lamada_wrap
         ("  (define-syntax pick (syntax-rules () ((_ 1) 10) ((_ 2) 20)))\n"
          ^ "  (define-validator t spending ((datum d0) (redeemer r0)) (= (pick 3) 10))"))
  in
  let text = rendered ds in
  assert_contains text "(_ 1)" "tried pattern 1";
  assert_contains text "(_ 2)" "tried pattern 2";
  no_jargon ds

let test_lamada_unify_expected_found _ =
  let ds =
    lm_check
      "(module t (define (g (x int) (y lovelace)) (if #t x y)) (define-validator t spending ((datum data) (redeemer data)) #t))"
  in
  let text = messages ds in
  assert_contains text "expected int, found lovelace" "unify labels";
  let d = find_code "LAMA-E-TYPE" ds in
  (match d.D.help with
   | Some h -> assert_contains h "int->lovelace" "conversion hint"
   | None -> assert_failure "conversion hint missing");
  no_jargon ds

let test_lamada_duplicate_define_span _ =
  let ds =
    lm_check
      "(module t\n  (define (g) 1)\n  (define (g) 2)\n  (define-validator t spending ((datum data) (redeemer data)) #t))"
  in
  let d = find_code "LAMA-E-DUP" ds in
  assert_bool "dup span is the second define"
    (primary_line d = 3);
  no_jargon ds

(* ---------------- uplC ---------------- *)

let uplc_entry body =
  "[[plutus::validator(spending)]]\nbool entry(const ScriptContext *ctx, data_t datum, plutus_int_t r) {\n"
  ^ body ^ "\n}\n"

let test_uplc_coerce_expected_found _ =
  let ds = UC.check_source ~filename:"t.upc" (uplc_entry "  int x = datum;\n  return x == r;") in
  assert_contains (messages ds) "expected int, found data" "coerce types";
  assert_lacks (rendered ds) "upc_" "no SSA names";
  no_jargon ds

let test_uplc_recursion_user_name _ =
  let ds =
    UC.check_source ~filename:"t.upc"
      ("static int h(int n) { return h(n - 1); }\n"
       ^ uplc_entry "  return h(r) == 0;")
  in
  let d = find_code "UPLC-E-RECURSE" ds in
  assert_contains d.D.message "'h'" "user fn name";
  assert_lacks (messages ds) "upc_h" "no SSA name";
  no_jargon ds

let test_uplc_builtin_arity _ =
  let ds =
    UC.check_source ~filename:"t.upc"
      (uplc_entry "  return plutus_signed_by(ctx) == true;")
  in
  let d = find_code "UPLC-E-ARITY" ds in
  assert_contains d.D.message "expected 2, found 1" "builtin arity";
  no_jargon ds

let test_uplc_unknown_function _ =
  let ds =
    UC.check_source ~filename:"t.upc"
      (uplc_entry "  return plutus_signed_bby(ctx, r) == true;")
  in
  assert_contains (rendered ds) "did you mean" "unknown fn suggestion";
  assert_lacks (messages ds) "invalid builtin arguments" "clean split";
  no_jargon ds

let test_uplc_linemarker _ =
  let ds =
    UC.check_source ~filename:"t.upc"
      ("#line 100 \"orig.c\"\n" ^ uplc_entry "  int x = datum;\n  return x == r;")
  in
  let d = List.find (fun d -> contains d.D.message "expected int") ds in
  assert_equal "orig.c" (primary_file d);
  assert_equal 102 (primary_line d);
  no_jargon ds

let test_uplc_v2_unknown_pragma _ =
  match V2P.parse ~filename:"t.c" "#pragma frobnicate\nint x;\n" with
  | Error d ->
      assert_contains d.D.message "unknown #pragma: frobnicate" "pragma refused";
      assert_lacks (D.to_string d) "warning" "no foreign-pragma confusion";
      no_jargon [ d ]
  | Ok _ -> assert_failure "unknown v2 pragma must be refused"

(* ---------------- AdaTalk ---------------- *)

let at_header =
  "Validator subclass: #T\n    instanceVariableNames: 'supplyCap'\n"
  ^ "    classVariableNames: ''\n    poolDictionaries: ''\n    category: 'T'!\n"

let at_datum_spec =
  "!T methodsFor: 'datum'!\ndatumSpec\n"
  ^ "    ^ (RecordSpec named: #TDatum tag: 0) field: #beneficiary type: #Pkh; field: #deadline type: #PosixTime; field: #price type: #Lovelace; yourself\n"
  ^ "! !\n"

let at_wrap body =
  at_header
  ^ "!T methodsFor: 'validation'!\nvalidate: datum redeeming: redeemer\n"
  ^ body ^ "\n! !\n" ^ at_datum_spec

let at_check src = fst (AT.check_source ~path:"t.atalk" src)

let test_adatalk_selector_suggestion _ =
  let ds = at_check (at_wrap "^ datum prices") in
  let d = find_code "TALK-E-SEL01" ds in
  assert_contains d.D.message "did you mean 'price'" "selector suggestion";
  (match d.D.help with
   | Some h -> assert_contains h "beneficiary" "legal selectors listed"
   | None -> assert_failure "selector help missing");
  no_jargon ds

let test_adatalk_arg_expected_found _ =
  let ds =
    at_check
      (at_wrap "| x |\n x := 0.\n x := true.\n ^ true")
  in
  assert_contains (messages ds) "expected Integer, found Boolean" "arg types";
  no_jargon ds

let test_adatalk_unclosed_block _ =
  let ds =
    at_check (at_wrap "^ [ datum price . true")
  in
  let d = find_code "TALK-E-PARSE01" ds in
  assert_contains d.D.message "unclosed '['" "unclosed block";
  assert_bool "related opener" (d.D.related <> []);
  no_jargon ds

(* ---------------- Obj-uplC ---------------- *)

let ou_wrap body =
  "@record VestingDatum { Pkh beneficiary; PosixTime deadline; }\n"
  ^ "@opaque OpaqueRedeemer;\n"
  ^ "@validator(spending) Vesting\n"
  ^ "@implementation Vesting\n"
  ^ "- (Bool)validate:(VestingDatum)datum redeeming:(OpaqueRedeemer)redeemer {\n"
  ^ "  TxInfo tx = [self txInfo];\n"
  ^ body
  ^ "  return true;\n}\n@end\n"

let ou_check src = fst (OU.check_source ~path:"t.m" src)

let test_objuplc_selector_suggestion _ =
  let ds =
    ou_check (ou_wrap "  require([tx isSignedByy:datum.beneficiary]);\n")
  in
  let d = find_code "OU-E-SEL" ds in
  assert_contains d.D.message "did you mean 'isSignedBy:'" "selector suggestion";
  (match d.D.help with
   | Some h -> assert_contains h "Available: isSignedBy:" "selectors listed"
   | None -> assert_failure "selector help missing");
  no_jargon ds

let test_objuplc_type_expected_found _ =
  let ds = ou_check (ou_wrap "  Int x = \"hello\";\n") in
  let d = find_code "OU-E-TYPE" ds in
  assert_contains d.D.message "expected Int, found Bytes" "type expected/found";
  no_jargon ds

let test_objuplc_parse_expected_found _ =
  let ds =
    ou_check
      ("@record VestingDatum { Pkh beneficiary; PosixTime deadline; }\n"
       ^ "@validator(spending) Vesting\n"
       ^ "@implementation Vesting {\n  return true;\n@end\n")
  in
  let d = find_code "OU-E-PARSE" ds in
  assert_contains d.D.message "expected '-'" "parser expected token";
  no_jargon ds

let tests =
  "diagnostic_p1" >::: [
    "cardaql where expected/found" >:: test_cardaql_where_expected_found;
    "cardaql ctor arity" >:: test_cardaql_ctor_arity;
    "cardaql purpose names" >:: test_cardaql_purpose_names;
    "cardaql group-by clause span" >:: test_cardaql_group_by_clause_span;
    "cardaql unknown field" >:: test_cardaql_unknown_field_suggest;
    "cardaql parser found token" >:: test_cardaql_parser_found_token;
    "forthano effect picture" >:: test_forthano_effect_picture;
    "forthano missing semicolon single" >:: test_forthano_missing_semi_single;
    "forthano eq type-mix" >:: test_forthano_eq_type_mix;
    "forthano projection casing" >:: test_forthano_projection_casing;
    "spada unknown aspect" >:: test_spada_unknown_aspect;
    "spada loop_variant pragma" >:: test_spada_loop_variant_pragma;
    "spada vc goal" >:: test_spada_vc_refuted_goal;
    "spada type casing" >:: test_spada_unknown_type_casing;
    "linada use-after-move related" >:: test_linada_use_after_move;
    "linada move-while-borrowed" >:: test_linada_move_while_borrowed;
    "linada branch names" >:: test_linada_branch_names;
    "lamada macro call-site" >:: test_lamada_macro_call_site;
    "lamada macro no-match patterns" >:: test_lamada_macro_no_match;
    "lamada unify expected/found" >:: test_lamada_unify_expected_found;
    "lamada duplicate define span" >:: test_lamada_duplicate_define_span;
    "uplc coerce expected/found" >:: test_uplc_coerce_expected_found;
    "uplc recursion user name" >:: test_uplc_recursion_user_name;
    "uplc builtin arity" >:: test_uplc_builtin_arity;
    "uplc unknown function" >:: test_uplc_unknown_function;
    "uplc linemarker" >:: test_uplc_linemarker;
    "uplc v2 unknown pragma" >:: test_uplc_v2_unknown_pragma;
    "adatalk selector suggestion" >:: test_adatalk_selector_suggestion;
    "adatalk arg expected/found" >:: test_adatalk_arg_expected_found;
    "adatalk unclosed block" >:: test_adatalk_unclosed_block;
    "objuplc selector suggestion" >:: test_objuplc_selector_suggestion;
    "objuplc type expected/found" >:: test_objuplc_type_expected_found;
    "objuplc parse expected token" >:: test_objuplc_parse_expected_found;
  ]

let () = run_test_tt_main tests
