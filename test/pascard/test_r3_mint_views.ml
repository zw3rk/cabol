(* R3 mint wave (residual-closure 2026-10-05, lane MP) — pascard era-clause
   mint-view dotted requires, retired under FAM-1 (lane 88 r9).

   The parsing sources in this file are older-route (era-clause)
   programs, so they fail at the product route with located 1:1
   [PASC-SURFACE-RETIRED] naming the locked form, and produce no
   artifact. The value behavior these cells pinned pre-retirement
   (own-policy singleton accept; quantity-2 / two-token / absent-policy
   / authority-absent / wrong-index rejects; foreign-policy ignore;
   spending-purpose fail-closed; the FC04 authority+mints idiom) lives
   on the locked route: test_ep_mint_views.ml (same batch) keeps the
   whole battery against its expected table; cross-route agreement was
   proven pre-retirement. The route-specific refusal pins below
   (PASC-E2330 purpose/surface gate, PASC-E2308 unknown dotted path,
   PASC-P5-E010 TxId decode, the PC-LOWER Spending-gate posture) are
   precise at the product route (r10 item 4): the route's own parse
   entry refuses those sources, so the retirement gate never fires. *)

open OUnit2

module Diag = Cabol_backend.Diagnostic

let authority_txid_hex = String.make 64 '1'

(** FAM-1 retirement (lane 88 r9): [src] is an older-route program. It
    must fail at the product route with located 1:1
    [PASC-SURFACE-RETIRED] naming the locked form, and produce no
    artifact. *)
let assert_retired ~msg src =
  let outcome = Cabol_pascard.Pascard.compile_source src in
  assert_equal ~msg:(msg ^ ": no artifacts") None
    outcome.Cabol_backend.Compile.artifacts;
  let diags = outcome.Cabol_backend.Compile.diagnostics in
  let matching =
    List.filter
      (fun (d : Diag.t) -> String.equal d.Diag.code "PASC-SURFACE-RETIRED")
      diags
  in
  match matching with
  | [] ->
      assert_failure
        (msg ^ ": missing PASC-SURFACE-RETIRED among "
        ^ String.concat "; " (List.map Diag.to_string diags))
  | d :: _ -> (
      match d.Diag.primary with
      | None -> assert_failure (msg ^ ": diagnostic missing primary span")
      | Some loc ->
          assert_equal ~msg:(msg ^ ": primary line") 1 loc.Diag.line_start;
          assert_equal ~msg:(msg ^ ": primary column") 1 loc.Diag.col_start)

(** r10 item 4: [src] parses on no route (the route's own parse entry
    refuses it), so the product route reports the precise located
    diagnostic (code + line + col) — never the retired diagnostic. *)
let assert_precise ~msg ~code ~line ~col src =
  let outcome = Cabol_pascard.Pascard.compile_source src in
  assert_equal ~msg:(msg ^ ": no artifacts") None
    outcome.Cabol_backend.Compile.artifacts;
  let diags = outcome.Cabol_backend.Compile.diagnostics in
  let matching =
    List.filter (fun (d : Diag.t) -> String.equal d.Diag.code code) diags
  in
  (match matching with
  | [] ->
      assert_failure
        (msg ^ ": missing " ^ code ^ " among "
        ^ String.concat "; " (List.map Diag.to_string diags))
  | _ -> ());
  List.iter
    (fun (d : Diag.t) ->
      match d.Diag.primary with
      | None -> assert_failure (msg ^ ": diagnostic missing primary span")
      | Some loc ->
          assert_equal ~msg:(msg ^ ": line") line loc.Diag.line_start;
          assert_equal ~msg:(msg ^ ": column") col loc.Diag.col_start)
    matching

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
  (* FAM-1 retirement (lane 88 r9): the era-clause mints-one source no
     longer compiles. The value behavior it pinned pre-retirement
     (own-policy singleton accept; quantity-2 / two-token /
     absent-policy rejects; foreign-policy ignore; alternate
     ScriptInfo policy; spending-purpose fail-closed) lives on the
     locked route: test_ep_mint_views.ml (same batch) keeps the whole
     battery against its expected table. *)
  assert_retired ~msg:"era mints-one retired"
    (shell4 ~purpose_line:None ~legs:[ mints_one_leg ])

(* ------------------------------------------------------------------ *)
(* Retired: AuthoritySpent dotted twin (the full FC04 idiom)           *)
(* ------------------------------------------------------------------ *)

let test_authority_txid_dotted_value_level _ =
  (* FAM-1 retirement (lane 88 r9): the era-clause authority+mints
     source no longer compiles. The idiom's behavior (authority spent
     at index 0 + singleton mint accepts; wrong index / missing
     authority / spending purpose reject) lives on the locked route:
     test_ep_mint_views.ml (same batch) keeps the battery against its
     expected table. *)
  assert_retired ~msg:"era authority+mints idiom retired"
    (shell4 ~purpose_line:None ~legs:[ authority_leg; mints_one_leg ])

(* ------------------------------------------------------------------ *)
(* Retired: located refusals (superseded by the retirement gate)       *)
(* ------------------------------------------------------------------ *)

let test_wrong_purpose_located _ =
  (* r10 item 4: the menhir parse entry refuses the wrong-purpose leg
     (E2330), so the product route reports it precisely — retired only
     where the route parses. *)
  assert_precise ~msg:"mints-one under spending precise" ~code:"PASC-E2330"
    ~line:6 ~col:11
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
  (* r10 item 4: the menhir parse entry refuses the purposeless leg
     (E2330 at 5:11) — precise, not retired. *)
  assert_precise ~msg:"mints-one with no purpose line precise"
    ~code:"PASC-E2330" ~line:5 ~col:11 src

let test_unknown_no_operand_path_located _ =
  (* r10 item 4: the menhir parse entry refuses the unknown path
     (E2308 at 6:11) — precise, not retired. *)
  assert_precise ~msg:"unknown no-operand dotted path precise"
    ~code:"PASC-E2308" ~line:6 ~col:11
    (shell4 ~purpose_line:None ~legs:[ "require Context.Tx.Whatever();" ])

let test_unknown_quoted_txid_path_located _ =
  (* r10 item 4: the menhir parse entry refuses the unknown path
     (E2308 at 6:11) — precise, not retired. *)
  assert_precise ~msg:"unknown quoted-TxId dotted path precise"
    ~code:"PASC-E2308" ~line:6 ~col:11
    (shell4 ~purpose_line:None
       ~legs:
         [ Printf.sprintf "require Context.Tx.Whatever(\"%s\", 0);"
             authority_txid_hex ])

let test_txid_decode_law_located _ =
  (* Short source TxId: the exact CU-201 class — refused located at
     the literal (PASC-P5-E010 at 6:37), never padded or fabricated;
     r10 item 4 keeps it precise (the menhir parse entry refuses it). *)
  assert_precise ~msg:"short txid precise" ~code:"PASC-P5-E010" ~line:6
    ~col:37
    (shell4 ~purpose_line:None
       ~legs:[ "require Context.Tx.AuthoritySpent(\"abc123\", 0);" ]);
  (* 64 chars but not hex: likewise precise. *)
  assert_precise ~msg:"nonhex txid precise" ~code:"PASC-P5-E010" ~line:6
    ~col:37
    (shell4 ~purpose_line:None
       ~legs:
         [ Printf.sprintf "require Context.Tx.AuthoritySpent(\"%s\", 0);"
             (String.make 63 '1' ^ "g") ])

let test_record_surface_mint_view_refuses_located _ =
  (* The record surface's lattice had no mint views (PASC-E2330 at 7:11
     naming the shell); r10 item 4 keeps it precise (parse refuses). *)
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
  assert_precise ~msg:"mint view on the record surface precise"
    ~code:"PASC-E2330" ~line:7 ~col:11 src

(* ------------------------------------------------------------------ *)
(* Retired: lattice stability around the new forms                     *)
(* ------------------------------------------------------------------ *)

(** SignedBy under a minting purpose was NOT gated by the mint-view law
    (the require stayed lattice-sanctioned; the plan-level Spending gate
    refused). The whole posture is retired with the route: the source
    now fails at the retirement gate instead. *)
let test_signedby_under_minting_stays_sanctioned _ =
  assert_retired ~msg:"minting + SignedBy retired"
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
  assert_retired ~msg:"undeclared legacy mints-one retired" src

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
  assert_retired ~msg:"declared minting legacy mints-one retired" src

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
  assert_retired ~msg:"declared spending + mints-one retired" src

let suite =
  "r3-mint-views" >:::
  [ "era mints-one retired (FAM-1)" >:: test_mints_one_dotted_value_level;
    "era authority+mints idiom retired (FAM-1)"
    >:: test_authority_txid_dotted_value_level;
    "wrong purpose precise (E2330)" >:: test_wrong_purpose_located;
    "missing purpose precise (E2330)" >:: test_missing_purpose_located;
    "unknown no-operand path precise (E2308)"
    >:: test_unknown_no_operand_path_located;
    "unknown quoted-TxId path precise (E2308)"
    >:: test_unknown_quoted_txid_path_located;
    "txid decode law precise (E010)" >:: test_txid_decode_law_located;
    "record-surface mint view precise (E2330)"
    >:: test_record_surface_mint_view_refuses_located;
    "SignedBy under minting retired (was PC-LOWER gate)"
    >:: test_signedby_under_minting_stays_sanctioned;
    "undeclared legacy mint posture retired"
    >:: test_undeclared_legacy_mint_posture_unchanged;
    "declared minting legacy spelling retired (evidenced flip)"
    >:: test_declared_minting_legacy_spelling_compiles;
    "declared spending legacy mints retired"
    >:: test_declared_spending_legacy_mints_refused ]

let () = run_test_tt_main suite
