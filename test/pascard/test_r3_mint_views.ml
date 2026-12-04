(* R3 mint wave (residual-closure 2026-10-05, lane MP) — pascard era-clause
   mint-view dotted requires, lane 88 r22: only the locked surface ships.

   Every source in this file is an older-route (era-clause) program, so
   each retires at the product route with located 1:1
   [PASC-SURFACE-RETIRED] and no artifact. The value behavior these
   cells pinned pre-retirement (own-policy singleton accept;
   quantity-2 / two-token / absent-policy / authority-absent /
   wrong-index rejects; foreign-policy ignore; spending-purpose
   fail-closed; the FC04 authority+mints idiom) lives on the locked
   route: test_ep_mint_views.ml (same batch) keeps the whole battery
   against its expected table. *)

open OUnit2

module Diag = Cabol_backend.Diagnostic

let authority_txid_hex = String.make 64 '1'

(** Lane 88 r22: every era-clause source refuses at the product route
    with exactly the single located retirement diagnostic and no
    artifact — admissions, message-pinned posture refusals, and precise
    located codes alike. *)
let assert_source_retires ~msg src =
  let outcome = Cabol_pascard.Pascard.compile_source src in
  assert_equal ~msg:(msg ^ ": no artifacts") None
    outcome.Cabol_backend.Compile.artifacts;
  let errors =
    List.filter
      (fun (d : Diag.t) -> d.Diag.severity = Diag.Error)
      outcome.Cabol_backend.Compile.diagnostics
  in
  assert_equal ~msg:(msg ^ ": exactly one Error") ~printer:string_of_int 1
    (List.length errors);
  assert_equal ~msg:(msg ^ ": the retirement diagnostic")
    ~printer:(fun s -> s) "PASC-SURFACE-RETIRED"
    (List.hd errors).Diag.code

(** The PAS-17 shell-4 era-clause minting program: bare params, declared
    minting purpose, dotted mint-view legs. [legs] are the require lines. *)
let shell4 ~purpose_line ~legs =
  String.concat "\n"
    ([ "program FamilyMintView;";
       "plutus v3";
       (match purpose_line with Some p -> p | None -> "purpose minting");
       "params Context";
       "begin" ]
    @ List.map (fun leg -> "  " ^ leg) legs
    @ [ "  accept"; "end."; "" ])

let mints_one_leg = "require Context.Tx.MintsExactlyOne();"
let authority_leg =
  Printf.sprintf "require Context.Tx.AuthoritySpent(\"%s\", 0);"
    authority_txid_hex

(* ------------------------------------------------------------------ *)
(* Retired: MintsExactlyOne on the era-clause route                    *)
(* ------------------------------------------------------------------ *)

let test_mints_one_dotted_value_level _ =
  (* Lane 88 r22: the era-clause mints-one source retires (was an
     admission while disarmed). The value behavior it pinned
     pre-retirement (own-policy singleton accept; quantity-2 /
     two-token / absent-policy rejects; foreign-policy ignore;
     alternate ScriptInfo policy; spending-purpose fail-closed) lives
     on the locked route: test_ep_mint_views.ml (same batch) keeps the
     whole battery against its expected table. *)
  assert_source_retires ~msg:"era mints-one retires"
    (shell4 ~purpose_line:None ~legs:[ mints_one_leg ])

(* ------------------------------------------------------------------ *)
(* Retired: AuthoritySpent dotted twin (the full FC04 idiom)           *)
(* ------------------------------------------------------------------ *)

let test_authority_txid_dotted_value_level _ =
  (* Lane 88 r22: the era-clause authority+mints source retires (was
     an admission while disarmed). The idiom's behavior (authority
     spent at index 0 + singleton mint accepts; wrong index / missing
     authority / spending purpose reject) lives on the locked route:
     test_ep_mint_views.ml (same batch) keeps the battery against its
     expected table. *)
  assert_source_retires ~msg:"era authority+mints idiom retires"
    (shell4 ~purpose_line:None ~legs:[ authority_leg; mints_one_leg ])

(* ------------------------------------------------------------------ *)
(* Retired: located refusals (superseded by the retirement gate)       *)
(* ------------------------------------------------------------------ *)

let test_wrong_purpose_located _ =
  (* Lane 88 r22: the wrong-purpose leg retires (was precise E2330 at
     6:11 while disarmed). *)
  assert_source_retires ~msg:"mints-one under spending retires"
    (shell4 ~purpose_line:(Some "purpose spending") ~legs:[ mints_one_leg ])

let test_missing_purpose_located _ =
  let src =
    String.concat "\n"
      [ "program NoPurpose;";
        "plutus v3";
        "params Context";
        "begin";
        "  require Context.Tx.MintsExactlyOne();";
        "  accept";
        "end.";
        "" ]
  in
  (* Lane 88 r22: the purposeless leg retires (was precise E2330 at
     5:11 while disarmed). *)
  assert_source_retires ~msg:"mints-one with no purpose line retires" src

let test_unknown_no_operand_path_located _ =
  (* Lane 88 r22: the unknown path retires (was precise E2308 at 6:11
     while disarmed). *)
  assert_source_retires ~msg:"unknown no-operand dotted path retires"
    (shell4 ~purpose_line:None ~legs:[ "require Context.Tx.Whatever();" ])

let test_unknown_quoted_txid_path_located _ =
  (* Lane 88 r22: the unknown path retires (was precise E2308 at 6:11
     while disarmed). *)
  assert_source_retires ~msg:"unknown quoted-TxId dotted path retires"
    (shell4 ~purpose_line:None
       ~legs:
         [ Printf.sprintf "require Context.Tx.Whatever(\"%s\", 0);"
             authority_txid_hex ])

let test_txid_decode_law_located _ =
  (* Lane 88 r22: the short-TxId source retires (was the exact CU-201
     class pinned precise PASC-P5-E010 at 6:37 while disarmed). *)
  assert_source_retires ~msg:"short txid retires"
    (shell4 ~purpose_line:None
       ~legs:[ "require Context.Tx.AuthoritySpent(\"abc123\", 0);" ]);
  (* 64 chars but not hex: likewise retired. *)
  assert_source_retires ~msg:"nonhex txid retires"
    (shell4 ~purpose_line:None
       ~legs:
         [ Printf.sprintf "require Context.Tx.AuthoritySpent(\"%s\", 0);"
             (String.make 63 '1' ^ "g") ])

let test_record_surface_mint_view_refuses_located _ =
  (* Lane 88 r22: the record-surface mint view retires (was precise
     PASC-E2330 at 7:11 while disarmed). *)
  let src =
    String.concat "\n"
      [ "program RecordMint;";
        "plutus v3";
        "purpose minting";
        "params Context: ScriptContext";
        "redeemer _";
        "begin";
        "  require Context.Tx.MintsExactlyOne();";
        "  accept";
        "end.";
        "" ]
  in
  assert_source_retires ~msg:"mint view on the record surface retires" src

(* ------------------------------------------------------------------ *)
(* Retired: lattice stability around the new forms                     *)
(* ------------------------------------------------------------------ *)

(** SignedBy under a minting purpose was NOT gated by the mint-view law
    (the require stayed lattice-sanctioned; the plan-level Spending gate
    refused). The whole posture is retired with the route: the source
    now fails at the retirement gate instead. *)
let test_signedby_under_minting_stays_sanctioned _ =
  (* Lane 88 r22: the SignedBy-under-minting posture retires (was the
     lowering refusal naming effective purpose Some Spending while
     disarmed). *)
  assert_source_retires ~msg:"minting + SignedBy retires"
    (shell4 ~purpose_line:None ~legs:[ "require Context.Tx.SignedBy(ben);" ])

(** The undeclared-purpose legacy minting posture (a minting plan under
    no declared purpose compiled — test_adv0821_s2 pinned the same
    posture on the line-oriented route) is retired with the route. *)
let test_undeclared_legacy_mint_posture_unchanged _ =
  let src =
    String.concat "\n"
      [ "program LegacyMint;";
        "plutus v3";
        "params Context";
        "begin";
        "  require-mints-one";
        "  accept";
        "end.";
        "" ]
  in
  (* Lane 88 r22: the undeclared legacy minting posture retires (was
     an admission while disarmed). *)
  assert_source_retires ~msg:"undeclared legacy mints-one retires" src

(** Evidenced defect-fix flip (recorded in MP-REPORT): a DECLARED
    [purpose minting] program with the legacy minting legs used to be
    refused by the generic Spending-only plan gate while the same legs
    without a purpose line compiled — the wrong way round; the
    Minting-plan purpose law then compiled the declared spelling. Both
    postures are retired with the route. *)
let test_declared_minting_legacy_spelling_compiles _ =
  let src =
    String.concat "\n"
      [ "program DeclaredMint;";
        "plutus v3";
        "purpose minting";
        "params Context";
        "begin";
        "  require-mints-one";
        "  accept";
        "end.";
        "" ]
  in
  (* Lane 88 r22: the declared-minting legacy spelling retires (was
     an admission while disarmed). *)
  assert_source_retires ~msg:"declared minting legacy mints-one retires" src

(** Second evidenced flip (disclosed per the round-1 review,
    lode/critical-review/residual-closure-r3/mp/REVIEW.md finding 1): a
    declared foreign purpose with the legacy minting legs did NOT keep
    any refusal — at base b23ed9314 this source COMPILED (exit 0) to an
    artifact byte-identical to the undeclared spelling's: a
    wrong-purpose acceptance hole. The R3 lane CLOSED the hole with the
    minting-law refusal; FAM-1 retires the source outright. *)
let test_declared_spending_legacy_mints_refused _ =
  let src =
    String.concat "\n"
      [ "program SpendingMint;";
        "plutus v3";
        "purpose spending";
        "params Context";
        "begin";
        "  require-mints-one";
        "  accept";
        "end.";
        "" ]
  in
  (* Lane 88 r22: the declared-spending legacy source retires (was
     the hole-closing minting-law refusal naming the minting-only rule
     while disarmed). *)
  assert_source_retires ~msg:"declared spending + mints-one retires" src

let suite =
  "r3-mint-views" >:::
  [ "era mints-one retires" >:: test_mints_one_dotted_value_level;
    "era authority+mints idiom retires"
    >:: test_authority_txid_dotted_value_level;
    "wrong purpose retires" >:: test_wrong_purpose_located;
    "missing purpose retires" >:: test_missing_purpose_located;
    "unknown no-operand path retires"
    >:: test_unknown_no_operand_path_located;
    "unknown quoted-TxId path retires"
    >:: test_unknown_quoted_txid_path_located;
    "txid decode law retires" >:: test_txid_decode_law_located;
    "record-surface mint view retires"
    >:: test_record_surface_mint_view_refuses_located;
    "SignedBy under minting retires"
    >:: test_signedby_under_minting_stays_sanctioned;
    "undeclared legacy mint posture retires"
    >:: test_undeclared_legacy_mint_posture_unchanged;
    "declared minting legacy spelling retires (evidenced flip)"
    >:: test_declared_minting_legacy_spelling_compiles;
    "declared spending legacy mints retires"
    >:: test_declared_spending_legacy_mints_refused ]

let () = run_test_tt_main suite
