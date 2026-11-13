(* R3 mint wave (residual-closure 2026-10-05, lane MP) — pascard era-clause
   mint-view dotted requires, retired with the Menhir route (FAM-1).

   The mint views read the running script's own policy id from ScriptInfo
   and TxInfo's mint Value through the era-clause owner. That owner is
   retired, so every shell below pins the product-route retirement —
   exactly one PASC-SURFACE-RETIRED error at 1:1 with no artifact
   (the old located codes PASC-E2330/E2308/E010 and the plan-gate
   refusals are gone with their routes). The transferable law survives
   on locked: SignedBy stays usable under a minting purpose (locked
   MintingScript cast + SignedBy compiles clean). *)

open OUnit2

module Diag = Cabol_backend.Diagnostic

let authority_txid_hex = String.make 64 '1'

let retire_code = "PASC-SURFACE-RETIRED"

(** Retired-capability pin: the old shell is refused at the product route
    with exactly one PASC-SURFACE-RETIRED error at 1:1, no artifact. *)
let assert_retired ~label src =
  let outcome = Cabol_pascard.Pascard.compile_source src in
  assert_equal ~msg:(label ^ ": retired artifacts=None") None
    outcome.Cabol_backend.Compile.artifacts;
  let errors =
    List.filter
      (fun (d : Diag.t) -> d.Diag.severity = Diag.Error)
      outcome.Cabol_backend.Compile.diagnostics
  in
  assert_equal ~msg:(label ^ ": exactly one retire error") 1
    (List.length errors);
  let diag = List.hd errors in
  assert_equal ~msg:(label ^ ": retire code") retire_code
    diag.Cabol_backend.Diagnostic.code;
  match diag.Cabol_backend.Diagnostic.primary with
  | None -> assert_failure (label ^ ": retire diagnostic has no span")
  | Some loc ->
      assert_equal ~msg:(label ^ ": retire line") 1
        loc.Cabol_backend.Diagnostic.line_start;
      assert_equal ~msg:(label ^ ": retire column") 1
        loc.Cabol_backend.Diagnostic.col_start

let ben_hex = "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b"

(** Locked MintingScript cast + SignedBy compiles clean. *)
let assert_locked_minting_signed_compiles ~label =
  let src =
    Printf.sprintf
      {|program LockedMintingSigned;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;

const
  ben: PaymentKeyHash =
    PaymentKeyHash('%s');

var
  Mint: PlutusV3.MintingScript;

begin
  Mint :=
    ctx.ScriptInfo as PlutusV3.MintingScript;

  require(SignedBy(ctx.TxInfo, ben));
  accept
end.
|}
      ben_hex
  in
  let outcome = Cabol_pascard.Pascard.compile_source src in
  assert_bool (label ^ ": no error diagnostics")
    (not
       (Diag.has_error outcome.Cabol_backend.Compile.diagnostics));
  assert_bool (label ^ ": artifact present")
    (outcome.Cabol_backend.Compile.artifacts <> None)

(* The dotted AuthoritySpent leg stores the DECODED 32-byte payload; the
   fixture's TxOutRef TxId is the ASCII bytes of the given string, so the
   positive authority fixtures carry the decoded payload as that string. *)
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
(* Value-level: MintsExactlyOne on the era-clause route                *)
(* ------------------------------------------------------------------ *)

(** Era mints-one shell retires at the product route. *)
let test_mints_one_shell_retires _ =
  assert_retired ~label:"era mints-one"
    (shell4 ~purpose_line:None ~legs:[ mints_one_leg ])

(** Era authority+mints shell retires at the product route. *)
let test_authority_shell_retires _ =
  assert_retired ~label:"era authority+mints"
    (shell4 ~purpose_line:None ~legs:[ authority_leg; mints_one_leg ])

(** Wrong-purpose shell retires at the product route. *)
let test_wrong_purpose_shell_retires _ =
  assert_retired ~label:"mints-one under spending"
    (shell4 ~purpose_line:(Some "purpose spending") ~legs:[ mints_one_leg ])

(** Missing-purpose shell retires at the product route. *)
let test_missing_purpose_shell_retires _ =
  assert_retired ~label:"mints-one with no purpose line"
    (String.concat "\n"
       [ "program NoPurpose;";
         "plutus v3";
         "params Context";
         "begin";
         "  require Context.Tx.MintsExactlyOne();";
         "  accept";
         "end.";
         "" ])

(** Unknown-path shells retire at the product route. *)
let test_unknown_path_shells_retire _ =
  assert_retired ~label:"unknown no-operand dotted path"
    (shell4 ~purpose_line:None ~legs:[ "require Context.Tx.Whatever();" ]);
  assert_retired ~label:"unknown quoted-TxId dotted path"
    (shell4 ~purpose_line:None
       ~legs:
         [ Printf.sprintf "require Context.Tx.Whatever(\"%s\", 0);"
             authority_txid_hex ])

(** TxId-decode shells retire at the product route (never padded). *)
let test_txid_shells_retire _ =
  assert_retired ~label:"short txid"
    (shell4 ~purpose_line:None
       ~legs:[ "require Context.Tx.AuthoritySpent(\"abc123\", 0);" ]);
  assert_retired ~label:"nonhex txid"
    (shell4 ~purpose_line:None
       ~legs:
         [ Printf.sprintf "require Context.Tx.AuthoritySpent(\"%s\", 0);"
             (String.make 63 '1' ^ "g") ])

(** Record-surface mint-view shell retires at the product route. *)
let test_record_surface_shell_retires _ =
  assert_retired ~label:"mint view on the record surface"
    (String.concat "\n"
       [ "program RecordMint;";
         "plutus v3";
         "purpose minting";
         "params Context: ScriptContext";
         "redeemer _";
         "begin";
         "  require Context.Tx.MintsExactlyOne();";
         "  accept";
         "end.";
         "" ])

(** SignedBy stays usable under a minting purpose on locked: the locked
    MintingScript cast + SignedBy compiles clean (the old plan-gate
    refusal is gone with the old lattice). *)
let test_signedby_under_minting_compiles_locked _ =
  assert_locked_minting_signed_compiles ~label:"minting + SignedBy"

(** Legacy mint-posture shells retire at the product route. *)
let test_legacy_mint_postures_retire _ =
  assert_retired ~label:"undeclared legacy mint posture"
    (String.concat "\n"
       [ "program LegacyMint;";
         "plutus v3";
         "params Context";
         "begin";
         "  require-mints-one";
         "  accept";
         "end.";
         "" ]);
  assert_retired ~label:"declared minting legacy spelling"
    (String.concat "\n"
       [ "program DeclaredMint;";
         "plutus v3";
         "purpose minting";
         "params Context";
         "begin";
         "  require-mints-one";
         "  accept";
         "end.";
         "" ]);
  assert_retired ~label:"declared spending legacy mints"
    (String.concat "\n"
       [ "program SpendingMint;";
         "plutus v3";
         "purpose spending";
         "params Context";
         "begin";
         "  require-mints-one";
         "  accept";
         "end.";
         "" ])

let suite =
  "r3-mint-views (retired)" >:::
  [ "era mints-one shell retires" >:: test_mints_one_shell_retires;
    "era authority+mints shell retires" >:: test_authority_shell_retires;
    "wrong-purpose shell retires" >:: test_wrong_purpose_shell_retires;
    "missing-purpose shell retires" >:: test_missing_purpose_shell_retires;
    "unknown-path shells retire" >:: test_unknown_path_shells_retire;
    "txid shells retire" >:: test_txid_shells_retire;
    "record-surface shell retires" >:: test_record_surface_shell_retires;
    "SignedBy under locked minting compiles"
    >:: test_signedby_under_minting_compiles_locked;
    "legacy mint postures retire" >:: test_legacy_mint_postures_retire ]

let () = run_test_tt_main suite
