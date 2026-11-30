(* IP lane (gap-closure 2026-10-03) — pascard own-script identity +
   credential equality tests.

   Lane 88 r22 pass-2: the retired route is gone. What stays: the twin-9
   locked OwnHashIs battery (twin-off/twin-on verdicts on concrete Plutus
   V3 ScriptContext fixtures), the twin-15d rekey battery, the
   quoted-credential locked refusal, and the malformed-shape agreement
   with hardcoded retired-route expectations. Everything else went with
   the route:
   - parse positivity, residual-structure/source-map pins, diagnostics,
     and the FC05 additive leg are retired-route shapes → the sources
     retire at the product route;
   - the OwnHashIs bytewise verdicts are covered by the twin-9 datum and
     const batteries (same accept/reject cells);
   - the own-keyed value probes (outputs/mint/spends keyed by the
     DYNAMIC own hash) have NO locked spelling — locked value predicates
     take const/symbol operands, and OwnHashIs is equality-only — so the
     battery goes with the route (GAP candidate, reported in pass-2);
   - the fail-closed malformed-context verdicts keep on the locked
     OwnHashIs twin (rewritten to locked spelling, same contexts). *)

open OUnit2

module Pc = Cabol_pascard.Pascard
module Eval = Cabol_backend.Eval_reference
module Arts = Cabol_backend.Backend_artifacts
module Diag = Cabol_backend.Diagnostic
module U = Cabol_uplc.Uplc_ast
module Fix = Cabol_kernel.Sc_fixture

(* Lane 88 r22 pass-2: [src] is a retired-route source. It must refuse
   at [Pascard.compile_source] with exactly the single located 1:1
   retirement diagnostic and no artifact. *)
let assert_source_retires ~label src =
  let outcome =
    try Pc.compile_source src
    with exn ->
      assert_failure
        (label ^ ": unexpected exception " ^ Printexc.to_string exn)
  in
  assert_equal ~msg:(label ^ ": no artifacts") None
    outcome.Cabol_backend.Compile.artifacts;
  let errors =
    List.filter
      (fun (d : Diag.t) -> d.Diag.severity = Diag.Error)
      outcome.Cabol_backend.Compile.diagnostics
  in
  assert_equal ~msg:(label ^ ": exactly one Error") ~printer:string_of_int 1
    (List.length errors);
  let diag = List.hd errors in
  assert_equal ~msg:(label ^ ": the retirement diagnostic")
    ~printer:(fun s -> s) "PASC-SURFACE-RETIRED" diag.Diag.code;
  (match diag.Diag.primary with
  | None -> assert_failure (label ^ ": retirement diagnostic unlocated")
  | Some loc ->
      assert_equal ~msg:(label ^ ": primary line") ~printer:string_of_int 1
        loc.Diag.line_start;
      assert_equal ~msg:(label ^ ": primary column") ~printer:string_of_int 1
        loc.Diag.col_start)

(* The running script's own credential payload used across the fixtures:
   28 ASCII bytes, and its 56-hex spelling for quoted/const operands. *)
let own_ascii = "ownscripthash" ^ String.make 15 '0'
let own_hex = "6f776e73637269707468617368" ^ String.concat "" (List.init 15 (fun _ -> "30"))
let other_ascii = "otherscript00" ^ String.make 15 '0'

(* FAM-2 (user decision 2026-11-03): the symbol/token placeholders are
   declared consts spelling these frozen 28-byte keys (clearly
   synthetic). Fixture vectors that must match carry the decoded keys;
   foreign-policy fixtures keep literals. *)
let ip_policyA_hex = "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
let ip_tokenA_hex = "cccccccccccccccccccccccccccccccccccccccccccccccccccccccc"

let assert_failure_outcome ~msg ev =
  assert_bool
    (Printf.sprintf "%s: expected failure; got %s" msg
       (Eval.string_of_outcome ev))
    (Eval.is_failure ev)

let eval arts ctx = Eval.evaluate_validator_with_data arts ctx

(* Lane 88 r12 (BL-1/B2): envelope mutants shared by the twin
   batteries. TxInfo tag/arity/kind mutants off the battery accept
   context; ScriptInfo purpose/arity/kind mutants off its Spending
   ScriptInfo. *)
let ip_verdict ~what ev =
  if Eval.is_unit_success ev then `Accept
  else if Eval.is_failure ev then `Reject
  else
    assert_failure
      (what ^ ": unsupported outcome " ^ Eval.string_of_outcome ev)

(* Lane 88 r22 pass-2: the older artifact is gone (its source retires,
   pinned at the twin call site); only the twin-off/twin-on expectations
   apply. The [old] row literal stays as the retired route's documented
   verdict. *)
let ip_check3 ~what ~old:_ ~off ~on (f_arts, n_arts) ctx =
  let show = function `Accept -> "accept" | `Reject -> "reject" in
  assert_equal ~msg:("twin-off/" ^ what) ~printer:show off
    (ip_verdict ~what:("twin-off/" ^ what) (eval f_arts ctx));
  assert_equal ~msg:("twin-on/" ^ what) ~printer:show on
    (ip_verdict ~what:("twin-on/" ^ what) (eval n_arts ctx))

let ip_txinfo_fields = function
  | U.Constr (_, U.Constr (_, fields) :: _) -> fields
  | _ -> assert_failure "ip: TxInfo not Constr"

let ip_with_txinfo tx = function
  | U.Constr (sc_tag, _ :: sc_rest) -> U.Constr (sc_tag, tx :: sc_rest)
  | _ -> assert_failure "ip: ScriptContext not Constr"

let ip_si_fields = function
  | U.Constr (_, [ _; _; U.Constr (_, fields) ]) -> fields
  | _ -> assert_failure "ip: ScriptInfo not Constr"

let ip_with_si si = function
  | U.Constr (sc_tag, [ tx; rd; _ ]) -> U.Constr (sc_tag, [ tx; rd; si ])
  | _ -> assert_failure "ip: ScriptContext not Constr"

let ip_drop_last fields =
  match List.rev fields with _ :: rest -> List.rev rest | [] -> []

(* Envelope rows for a Spending-cast own-hash twin (twin 9): the
   own-hash walk reads the inputs list itself and checks the TxInfo
   tag exactly like the older identity route (tag mistarget rejects
   on every artifact; arity mutants accept on every artifact; a
   non-Constr TxInfo faults every artifact); wrong-purpose ScriptInfo
   rejects on every artifact (the Spending cast; the tag gate stays
   under ledger-context off); [~datum] marks the datum-bound twin
   (the datum walk faults a short ScriptInfo even ledger-off). Each
   row: (name, older, twin-off, twin-on, context). *)
let ip_cast_envelope_rows ?(datum = false) accept_ctx =
  let tfields = ip_txinfo_fields accept_ctx in
  let sfields = ip_si_fields accept_ctx in
  let tx tag fs =
    ip_with_txinfo (U.Constr (Z.of_int tag, fs)) accept_ctx
  in
  let si tag fs = ip_with_si (U.Constr (Z.of_int tag, fs)) accept_ctx in
  let policy28 = U.B (Bytes.make 28 'p') in
  let cred28 = U.Constr (Z.zero, [ U.B (Bytes.make 28 'q') ]) in
  [
    ("txinfo-tag1", `Reject, `Reject, `Reject, tx 1 tfields);
    ( "txinfo-arity15",
      `Accept,
      `Accept,
      `Accept,
      tx 0 (ip_drop_last tfields) );
    ( "txinfo-arity17",
      `Accept,
      `Accept,
      `Accept,
      tx 0 (tfields @ [ U.I Z.zero ]) );
    ( "txinfo-int",
      `Reject,
      `Reject,
      `Reject,
      ip_with_txinfo (U.I (Z.of_int 7)) accept_ctx );
    ("si-minting", `Reject, `Reject, `Reject, si 0 [ policy28 ]);
    ("si-rewarding", `Reject, `Reject, `Reject, si 2 [ cred28 ]);
    ( "si-certifying",
      `Reject,
      `Reject,
      `Reject,
      si 3
        [
          U.I Z.zero;
          U.Constr (Z.one, [ policy28; U.Constr (Z.zero, []) ]);
        ] );
    ( "si-voting",
      `Reject,
      `Reject,
      `Reject,
      si 4 [ U.Constr (Z.one, [ policy28; U.Constr (Z.zero, []) ]) ] );
    ( "si-proposing",
      `Reject,
      `Reject,
      `Reject,
      si 5 [ U.Constr (Z.one, [ policy28; U.Constr (Z.zero, []) ]) ] );
    ( "si-arity-plus1",
      `Reject,
      `Accept,
      `Reject,
      si 1 (sfields @ [ U.I Z.zero ]) );
    ( "si-arity-minus1",
      `Reject,
      (if datum then `Reject else `Accept),
      `Reject,
      si 1 (ip_drop_last sfields) );
    ( "si-int",
      `Reject,
      `Reject,
      `Reject,
      ip_with_si (U.I (Z.of_int 7)) accept_ctx );
  ]

(* Envelope rows for the Spending-cast rekey twin (twin 15d,
   twin-only; r13 ADDENDUM 8(1), audit): the signer walk reads staged
   signatories (the TxInfo envelope stages through E_signed_by), so
   the checked twin rejects tag/arity mutants; the older menhir route
   rejects a mistagged or resized TxInfo too (audit). The Spending
   cast rejects every non-Spending ScriptInfo exactly like the older
   Spending program (the r12 no-cast R2 rows accepted any purpose and
   are removed). Each row: (name, older, twin-off, twin-on, context). *)
let ip_cast_signer_envelope_rows accept_ctx =
  let tfields = ip_txinfo_fields accept_ctx in
  let sfields = ip_si_fields accept_ctx in
  let tx tag fs =
    ip_with_txinfo (U.Constr (Z.of_int tag, fs)) accept_ctx
  in
  let si tag fs = ip_with_si (U.Constr (Z.of_int tag, fs)) accept_ctx in
  let policy28 = U.B (Bytes.make 28 'p') in
  let cred28 = U.Constr (Z.zero, [ U.B (Bytes.make 28 'q') ]) in
  [
    ("txinfo-tag1", `Reject, `Accept, `Reject, tx 1 tfields);
    ( "txinfo-arity15",
      `Reject,
      `Accept,
      `Reject,
      tx 0 (ip_drop_last tfields) );
    ( "txinfo-arity17",
      `Reject,
      `Accept,
      `Reject,
      tx 0 (tfields @ [ U.I Z.zero ]) );
    ( "txinfo-int",
      `Reject,
      `Reject,
      `Reject,
      ip_with_txinfo (U.I (Z.of_int 7)) accept_ctx );
    ("si-minting", `Reject, `Reject, `Reject, si 0 [ policy28 ]);
    ("si-rewarding", `Reject, `Reject, `Reject, si 2 [ cred28 ]);
    ( "si-certifying",
      `Reject,
      `Reject,
      `Reject,
      si 3
        [
          U.I Z.zero;
          U.Constr (Z.one, [ policy28; U.Constr (Z.zero, []) ]);
        ] );
    ( "si-voting",
      `Reject,
      `Reject,
      `Reject,
      si 4 [ U.Constr (Z.one, [ policy28; U.Constr (Z.zero, []) ]) ] );
    ( "si-proposing",
      `Reject,
      `Reject,
      `Reject,
      si 5 [ U.Constr (Z.one, [ policy28; U.Constr (Z.zero, []) ]) ] );
    ( "si-arity-plus1",
      `Reject,
      `Accept,
      `Reject,
      si 1 (sfields @ [ U.I Z.zero ]) );
    ( "si-arity-minus1",
      `Reject,
      `Accept,
      `Reject,
      si 1 (ip_drop_last sfields) );
    ( "si-int",
      `Reject,
      `Reject,
      `Reject,
      ip_with_si (U.I (Z.of_int 7)) accept_ctx );
  ]

(* ------------------------------------------------------------------ *)
(* Fixture shaping                                                     *)
(* ------------------------------------------------------------------ *)

(** The c01 spending fixture with the inline datum's bytes field 0 set to
    [pkh] (the declared record's [beneficiary: PaymentKeyHash]). *)
let c01_with_datum_beneficiary pkh =
  match Fix.c01_accept_fixture () with
  | Fix.Spending s -> Fix.Spending { s with Fix.datum_beneficiary = pkh }
  | m -> m

(** TxOut with a Script-credential address (Constr 1 [B script_hash]). *)
let txout_script ~script_hash ~lovelace =
  U.Constr
    ( Z.of_int 0,
      [
        Fix.data_ledger_script_address ~script_hash;
        Fix.data_map_value_ada ~lovelace;
        U.Constr (Z.of_int 0, []);
        U.Constr (Z.of_int 1, []);
      ] )

(** TxOut with a PubKey-credential address (the negative twin). *)
let txout_pubkey ~pkh ~lovelace =
  U.Constr
    ( Z.of_int 0,
      [
        Fix.data_ledger_address ~pkh;
        Fix.data_map_value_ada ~lovelace;
        U.Constr (Z.of_int 0, []);
        U.Constr (Z.of_int 1, []);
      ] )

(** TxInInfo = Constr 0 [TxOutRef; TxOut]. *)
let txin ~(tx_id : string) ~(index : int) ~(txout : U.data) =
  U.Constr
    ( Z.of_int 0,
      [ U.Constr (Z.of_int 0, [ U.B (Bytes.of_string tx_id); U.I (Z.of_int index) ]);
        txout ] )

(** Replace TxInfo field 0 (inputs) wholesale. *)
let set_inputs (ins : U.data) (ctx : U.data) : U.data =
  match ctx with
  | U.Constr (sc_tag, txinfo :: sc_rest) -> (
      match txinfo with
      | U.Constr (ti_tag, fields) ->
          let fields =
            List.mapi (fun i field -> if i = 0 then ins else field) fields
          in
          U.Constr (sc_tag, U.Constr (ti_tag, fields) :: sc_rest)
      | _ -> assert_failure "ip: TxInfo not Constr")
  | _ -> assert_failure "ip: ScriptContext not Constr"

(** Replace the ScriptContext's ScriptInfo (field 2) wholesale — the
    non-Spending negative. *)
let set_script_info (si : U.data) (ctx : U.data) : U.data =
  match ctx with
  | U.Constr (sc_tag, [ txinfo; redeemer; _ ]) ->
      U.Constr (sc_tag, [ txinfo; redeemer; si ])
  | _ -> assert_failure "ip: ScriptContext not 3-field Constr"

(** The canonical own-input list: the script's own spending reference
    ("c01tx", 0) resolved to a Script-credential output at [own_ascii],
    plus one unrelated PubKey input the walk must skip. *)
let own_inputs =
  U.DataList
    [ txin ~tx_id:"unrelated_tx" ~index:3
        ~txout:(txout_pubkey ~pkh:"unrelated" ~lovelace:7);
      txin ~tx_id:"c01tx" ~index:0
        ~txout:(txout_script ~script_hash:own_ascii ~lovelace:9) ]

(* ------------------------------------------------------------------ *)
(* Sources (PAS-17 shells 1/2, clauseless route register)              *)
(* ------------------------------------------------------------------ *)

(* FAM-2: shell bodies move to line 10 (two const lines). *)
let shell_consts =
  Printf.sprintf
    "const policyA: PaymentKeyHash = \"%s\";\nconst tokenA: PaymentKeyHash = \
     \"%s\";\n"
    ip_policyA_hex ip_tokenA_hex

let shell1 program_body =
  Printf.sprintf
    "program IpIdentity;\nparams Context\ntype D record\n  beneficiary: \
     PaymentKeyHash;\n  minimum: Integer;\nend;\n%sbegin\n%s  accept\nend.\n"
    shell_consts program_body

let shell2 program_body =
  Printf.sprintf
    "program IpIdentity;\nparams Context\npurpose spending\ntype D record\n  \
     beneficiary: PaymentKeyHash;\n  minimum: Integer;\nend;\n%sbegin\n%s  \
     accept\nend.\n"
    shell_consts program_body

let shell1_const program_body =
  Printf.sprintf
    "program IpIdentity;\nparams Context\nconst expected: PaymentKeyHash = \
     \"%s\";\ntype D record\n  beneficiary: PaymentKeyHash;\n  minimum: \
     Integer;\nend;\nbegin\n%s  accept\nend.\n"
    own_hex program_body

(* ------------------------------------------------------------------ *)
(* 1. Parse positivity — both forms, own-keyed probes, both shells,    *)
(*    all evidenced operand spellings.                                 *)
(* ------------------------------------------------------------------ *)

let test_parse_positive_retires _ =
  (* Lane 88 r22 pass-2: the retired parse-positivity cells retire at the
     product route (the V2.parse shapes went with the route). *)
  let cases =
    [
      ("own-hash-is datum operand",
       shell1 "  require Context.OwnHashIs(Datum.beneficiary);\n");
      ("own-hash-is quoted 56-hex operand",
       shell1 ("  require Context.OwnHashIs(\"" ^ own_hex ^ "\");\n"));
      ("own-hash-is const operand",
       shell1_const "  require Context.OwnHashIs(expected);\n");
      ("own-hash-is shell2",
       shell2 "  require Context.OwnHashIs(Datum.beneficiary);\n");
      ("own-keyed output-pays-lovelace",
       shell1 "  require Context.Tx.OutputPaysLovelaceAtLeast(Context.OwnHash, 5);\n");
      ("own-keyed output-pays-asset",
       shell1
         "  require Context.Tx.OutputPaysAssetAtLeast(Context.OwnHash, policyA, tokenA, 5);\n");
      ("own-keyed asset-paid-to",
       shell1
         "  require Context.Tx.AssetPaidToAtLeast(Context.OwnHash, policyA, tokenA, 5);\n");
      ("own-policy role-token mint",
       shell1 "  require Context.Tx.MintsAssetAtLeast(Context.OwnHash, tokenA, 1);\n");
      ("own-policy spends-asset",
       shell1 "  require Context.Tx.SpendsAssetAtLeast(Context.OwnHash, tokenA, 1);\n");
      ("composite two legs",
       shell1
         "  require Context.OwnHashIs(Datum.beneficiary);\n  require Context.Tx.OutputPaysLovelaceAtLeast(Context.OwnHash, 5);\n");
    ]
  in
  List.iter (fun (name, src) -> assert_source_retires ~label:name src) cases

(* ------------------------------------------------------------------ *)
(* 2. OwnHashIs bytewise verdicts — covered by the twin-9 datum battery *)
(*    ("twin 9 OwnHashIs locked twin": datum-equals-accept,              *)
(*    datum-differs-reject, unresolved-reject, txid-mismatch-reject,     *)
(*    index-mismatch-reject (lane 88 r26), pubkey-credential-reject,     *)
(*    duplicate-reference-reject) and the const battery                 *)
(*    (const-equals-accept). The older-route legs are deleted; the    *)
(*    shared sources retire (pinned in the twin test).                   *)
(* ------------------------------------------------------------------ *)

(* The quoted-literal legs (quoted 56-hex accept) have NO locked twin:
   the locked route REFUSES quoted strings in key slots (PASC-P5-E005,
   pinned by "twin 9 quoted credential refused (FAM-2)") — a deliberate
   strictness divergence, so the older accept verdicts go with the route
   (GAP note in the file header). The const leg is covered by the twin-9
   const battery. The shared const source retires (pinned in the twin
   test); the quoted-literal sources retire below. *)
let test_own_hash_is_literal_retires _ =
  let src_lit = shell1 ("  require Context.OwnHashIs(\"" ^ own_hex ^ "\");\n") in
  assert_source_retires ~label:"own-hash-is quoted literal" src_lit;
  let other_hex =
    "6f746865727363726970743030" ^ String.concat "" (List.init 15 (fun _ -> "30"))
  in
  let src_other =
    shell1 ("  require Context.OwnHashIs(\"" ^ other_hex ^ "\");\n")
  in
  assert_source_retires ~label:"own-hash-is other literal" src_other

(* ------------------------------------------------------------------ *)
(* 3. Own-keyed value probes — outputs-at-own-script variants          *)
(* ------------------------------------------------------------------ *)

(* Dynamic own-hash-keyed value probes have NO locked spelling (see file
   header): the verdicts go with the route; the sources retire below. *)
let test_own_keyed_probes_retire _ =
  (* Existence: SOME output at MY script carries >= n lovelace. *)
  let src_ll =
    shell1 "  require Context.Tx.OutputPaysLovelaceAtLeast(Context.OwnHash, 5);\n"
  in
  assert_source_retires ~label:"own lovelace probe" src_ll;
  let src_ll11 =
    shell1 "  require Context.Tx.OutputPaysLovelaceAtLeast(Context.OwnHash, 11);\n"
  in
  assert_source_retires ~label:"own lovelace probe 11" src_ll11;
  (* Asset existence at my script under my own policy (the
     continuing-output role-token half): symbol = own hash too. *)
  let src_asset =
    shell1
      "  require Context.Tx.OutputPaysAssetAtLeast(Context.OwnHash, Context.OwnHash, tokenA, 5);\n"
  in
  assert_source_retires ~label:"own asset probe" src_asset;
  (* Role-token mint under the OWN policy id (symbol = own hash). *)
  let src_mint =
    shell1 "  require Context.Tx.MintsAssetAtLeast(Context.OwnHash, tokenA, 1);\n"
  in
  assert_source_retires ~label:"role-token mint" src_mint

(* ------------------------------------------------------------------ *)
(* 4. Fail-closed runtime shapes — rewritten to the locked OwnHashIs   *)
(*    twin (twin-9 datum source, Spending cast): the same malformed     *)
(*    contexts reject on the locked artifacts (see test_fail_closed_    *)
(*    shapes_locked, next to the twin-9 battery). The older-route legs  *)
(*    are deleted; the shared source retires (pinned in the twin test). *)
(* 5. Residual structure + source map pins — deleted with the route     *)
(*    (V2 residual internals, category (a)).                            *)
(* ------------------------------------------------------------------ *)

(* ------------------------------------------------------------------ *)
(* 6. Located diagnostics                                              *)
(* ------------------------------------------------------------------ *)

(* Lane 88 r22 pass-2: the retired diagnostic sources retire (was
   precise E002/E010/E023/E005/E025 pins). *)
let unknown_context_src =
  shell1 "  require NotTheContext.OwnHashIs(Datum.beneficiary);\n"

let arity_src = shell1 "  require Context.OwnHashIs();\n"

let bare_read_src = shell1 "  require Context.OwnHash;\n"

let undeclared_field_src = shell1 "  require Context.OwnHashIs(Datum.nofield);\n"

let digest_src = shell1 "  require Context.Redeemer.Sha256(Context.OwnHash);\n"

let case_placement_src =
  "program IpIdentity;\nparams Context\ntype D record\n  beneficiary: \
   PaymentKeyHash;\n  minimum: Integer;\nend;\ntype A = (Go, Stop);\nbegin\n  \
   case Context.Redeemer of\n  Go: begin\n    require \
   Context.OwnHashIs(Datum.beneficiary);\n    accept\n  end;\n  Stop: \
   begin\n    accept\n  end\n  end\nend.\n"

let mixed_src =
  shell1
    "  require Context.Tx.SignedBy(Datum.beneficiary);\n  require Context.OwnHashIs(Datum.beneficiary);\n"

let test_diagnostics_retire _ =
  (* Unknown context spelling (was located E002 at the context token). *)
  assert_source_retires ~label:"unknown context" unknown_context_src;
  (* Missing operand (was E010 at the expected-token position). *)
  assert_source_retires ~label:"zero-arg OwnHashIs" arity_src;
  (* The bare read (was E010: a typed operand, not a policy). *)
  assert_source_retires ~label:"bare Context.OwnHash" bare_read_src;
  (* Undeclared datum field (was resolve-time E023 at the field). *)
  assert_source_retires ~label:"undeclared datum field" undeclared_field_src;
  (* The own credential is not a Sha256 digest (was E005). *)
  assert_source_retires ~label:"OwnHash as digest" digest_src;
  (* Case placement (was fail-closed E025 at the fence). *)
  assert_source_retires ~label:"OwnHashIs under case" case_placement_src;
  (* Mixed legacy + own-identity legs (was E025 at the legacy leg). *)
  assert_source_retires ~label:"mixed SignedBy + OwnHashIs" mixed_src

(* ------------------------------------------------------------------ *)
(* 7. Additivity: the existing route-register surface is unchanged     *)
(* ------------------------------------------------------------------ *)

let fc05_vault_source =
  {|program VaultClaimCancelV2;
params Context
type VaultDatum record
  beneficiary: PaymentKeyHash;
  custodian: PaymentKeyHash;
  deadline: Integer;
  minimum: Integer;
end;
type RecoveryAction = (Claim, Cancel);
begin
  case Context.Redeemer of
  Claim: begin
    require Context.Tx.SignedBy(Datum.beneficiary);
    require Context.Validity.StartsAtOrAfter(Datum.deadline);
    require Context.Tx.ValuePaidToAtLeast(Datum.beneficiary, Datum.minimum);
    accept
  end;
  Cancel: begin
    require Context.Tx.SignedBy(Datum.custodian);
    accept
  end
  end
end.|}

let test_additive_fc05_retires _ =
  (* Lane 88 r22 pass-2: the FC05 vault source retires at the product
     route (family behavior is covered on the locked surface). *)
  assert_source_retires ~label:"FC05 vault" fc05_vault_source

(* ------------------------------------------------------------------ *)
(* 9t. Twin 9 (lane 88 r10): locked OwnHashIs forward spelling         *)
(* ------------------------------------------------------------------ *)

module Twin9_Pc = Cabol_pascard.Pascard
module Twin9_Env = Cabol_pascard.Flagship_envelope
module Twin9_CPt = Cabol_common.Check_policy

let twin9_old_datum_source =
  shell1 "  require Context.OwnHashIs(Datum.beneficiary);\n"

let twin9_old_const_source =
  shell1_const "  require Context.OwnHashIs(expected);\n"

(** ADDENDUM 6(3): the own-hash leg requires the Spending purpose cast. *)
let twin9_new_const_source =
  Printf.sprintf
    {|program OwnTwin;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  cred: PaymentKeyHash = PaymentKeyHash('%s');
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  require(OwnHashIs(ctx.TxInfo, cred));
  accept
end.|}
    own_hex

let twin9_new_datum_source =
  {|program OwnDatumTwin;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
type
  VestingDatum = record
    beneficiary: PaymentKeyHash;
    minimum: Integer;
  end;
var
  Spend: PlutusV3.SpendingScript;
  D: VestingDatum;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  D :=
    Spend.Datum as VestingDatum;
  require(OwnHashIs(ctx.TxInfo, D.beneficiary));
  accept
end.|}

let twin9_off_policy () =
  match Twin9_CPt.add_unchecked Twin9_CPt.empty_cli "ledger-context" with
  | Error message -> assert_failure message
  | Ok cli -> Twin9_CPt.merge ~cli ~source:[]

(* Lane 88 r22 pass-2: the older twin source is pinned retired at the
   product route (no artifact, exactly the single retirement
   diagnostic) — the retired [twin9_compile_old] entry is gone. *)
let twin9_compile_new ~opt ~ledger src =
  let check_policy = if ledger then Twin9_CPt.all_on else twin9_off_policy () in
  match opt with
  | None -> Twin9_Pc.compile_source ~check_policy src
  | Some level ->
      Twin9_Pc.compile_source_with ~requested_optimization:level ~check_policy
        src

let twin9_arts ~label ~opt ~ledger compile src =
  let outcome = compile ~opt ~ledger src in
  match outcome.Cabol_backend.Compile.artifacts with
  | Some arts
    when not
           (Diag.has_error outcome.Cabol_backend.Compile.diagnostics) ->
      arts
  | _ ->
      let diags =
        String.concat "; "
          (List.map Diag.to_string outcome.Cabol_backend.Compile.diagnostics)
      in
      assert_failure (Printf.sprintf "%s: compile failed: [%s]" label diags)

let rec twin9_render_data = function
  | U.Constr (tag, fields) ->
      Printf.sprintf "Constr %s [%s]" (Z.to_string tag)
        (String.concat ", " (List.map twin9_render_data fields))
  | U.I n -> Printf.sprintf "I %s" (Z.to_string n)
  | U.B bytes ->
      let buf = Buffer.create 8 in
      Bytes.iter
        (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
        bytes;
      "B #" ^ Buffer.contents buf
  | U.DataList ds ->
      Printf.sprintf "List [%s]" (String.concat ", " (List.map twin9_render_data ds))
  | U.Map pairs ->
      Printf.sprintf "Map [%s]"
        (String.concat ", "
           (List.map
              (fun (k, v) ->
                Printf.sprintf "(%s, %s)" (twin9_render_data k)
                  (twin9_render_data v))
              pairs))

let test_own_hash_is_twin _ =
  (* Lane 88 r12 (BL-1/B2): [~datum] marks the datum-bound twin.
     Lane 88 r22 pass-2: the older source retires at the product route;
     the parity battery below is twin-off/twin-on. *)
  let run_pair ~datum ~label ~opt ~old_src ~new_src ~rows ~accept_ctx =
    (* The older source retires — no artifact, exactly the single
       retirement diagnostic (pinned here, once per label). *)
    assert_source_retires ~label:("older/" ^ label) old_src;
    let off_arts =
      twin9_arts ~label:"off" ~opt ~ledger:false twin9_compile_new new_src
    in
    let on_arts =
      twin9_arts ~label:"on" ~opt ~ledger:true twin9_compile_new new_src
    in
    let check ~what wants ctx =
      let off_ev = eval off_arts ctx in
      let on_ev = eval on_arts ctx in
      let verdict ev =
        if Eval.is_unit_success ev then `Accept
        else if Eval.is_failure ev then `Reject
        else
          assert_failure
            (what ^ ": unsupported outcome " ^ Eval.string_of_outcome ev)
      in
      let show = function `Accept -> "accept" | `Reject -> "reject" in
      assert_equal ~msg:("twin-off/" ^ what) ~printer:show wants
        (verdict off_ev);
      assert_equal ~msg:("twin-on/" ^ what) ~printer:show wants
        (verdict on_ev)
    in
    List.iter (fun (name, wants, ctx) -> check ~what:name wants ctx) rows;
    (* Lane 88 r22: envelope rows on the pair accept context (twin-only;
       the older verdicts are pinned retired above). *)
    List.iter
      (fun (name, _old, off, on, ctx) ->
        ip_check3 ~what:name ~old:_old ~off ~on (off_arts, on_arts) ctx)
      (ip_cast_envelope_rows ~datum accept_ctx);
    let cost_of ~what arts =
      match
        Twin9_Env.cost_with_data
          ~data:(Printf.sprintf "(con data (%s))" (twin9_render_data accept_ctx))
          arts.Arts.uplc_text
      with
      | Twin9_Env.Measured_cost { cpu; memory } -> (cpu, memory)
      | Twin9_Env.Uncosted reason ->
          assert_failure (what ^ ": uncosted: " ^ reason)
    in
    (* Lane 88 r22: the older route has no artifact, so the old-baseline
       cap is gone with it; both twin costs are still measured and
       printed. *)
    let off_cost = cost_of ~what:"off" off_arts in
    let on_cost = cost_of ~what:"on" on_arts in
    Printf.printf "twin9-twin uplc %s: off_len=%d on_len=%d\n%!" label
      (String.length off_arts.Arts.uplc_text)
      (String.length on_arts.Arts.uplc_text);
    let show (cpu, mem) = Printf.sprintf "%d/%d" cpu mem in
    Printf.printf "twin9-twin cost %s accept: off=%s on=%s\n%!" label
      (show off_cost) (show on_cost)
  in
  let ctx_of datum_beneficiary inputs =
    Fix.to_script_context_data (c01_with_datum_beneficiary datum_beneficiary)
    |> set_inputs inputs
  in
  let run_datum ~label ~opt =
    run_pair ~datum:true ~label ~opt ~old_src:twin9_old_datum_source
      ~new_src:twin9_new_datum_source
      ~accept_ctx:(ctx_of own_ascii own_inputs)
      ~rows:
        [
          ("datum-equals-accept", `Accept, ctx_of own_ascii own_inputs);
          ("datum-differs-reject", `Reject, ctx_of other_ascii own_inputs);
          ( "unresolved-reject",
            `Reject,
            Fix.to_script_context_data (c01_with_datum_beneficiary own_ascii) );
          ( "txid-mismatch-reject",
            `Reject,
            ctx_of own_ascii
              (U.DataList
                 [ txin ~tx_id:"wrong_tx" ~index:0
                     ~txout:(txout_script ~script_hash:own_ascii ~lovelace:9) ]) );
          (* Lane 88 r26 (FAM-1 rule 4, restored from the deleted
             index-mismatch cell): an index mismatch on the carrying
             input leaves the own reference unresolved — fail closed. *)
          ( "index-mismatch-reject",
            `Reject,
            ctx_of own_ascii
              (U.DataList
                 [ txin ~tx_id:"c01tx" ~index:5
                     ~txout:(txout_script ~script_hash:own_ascii ~lovelace:9) ]) );
          ( "pubkey-credential-reject",
            `Reject,
            ctx_of own_ascii
              (U.DataList
                 [ txin ~tx_id:"c01tx" ~index:0
                     ~txout:(txout_pubkey ~pkh:own_ascii ~lovelace:9) ]) );
          ( "duplicate-reference-reject",
            `Reject,
            ctx_of own_ascii
              (U.DataList
                 [ txin ~tx_id:"c01tx" ~index:0
                     ~txout:(txout_script ~script_hash:own_ascii ~lovelace:9);
                   txin ~tx_id:"c01tx" ~index:0
                     ~txout:(txout_script ~script_hash:own_ascii ~lovelace:9) ]) );
        ]
  in
  let run_const ~label ~opt =
    let ctx =
      Fix.to_script_context_data (c01_with_datum_beneficiary "irrelevant")
      |> set_inputs
           (U.DataList
              [ txin ~tx_id:"c01tx" ~index:0
                  ~txout:(txout_script ~script_hash:own_ascii ~lovelace:9) ])
    in
    run_pair ~datum:false ~label:(label ^ "-const") ~opt
      ~old_src:twin9_old_const_source
      ~new_src:twin9_new_const_source ~accept_ctx:ctx
      ~rows:[ ("const-equals-accept", `Accept, ctx) ]
  in
  run_datum ~label:"default" ~opt:None;
  run_datum ~label:"-O1" ~opt:(Some Cabol_common.Optimization_level.O1);
  run_const ~label:"default" ~opt:None;
  run_const ~label:"-O1" ~opt:(Some Cabol_common.Optimization_level.O1)

(* Lane 88 r22 pass-2 (category (c)): the retired fail-closed battery
   rewritten to the locked OwnHashIs twin (twin-9 datum source, Spending
   cast). Same malformed contexts, same reject verdicts — on both the
   ledger-off and ledger-on artifacts (the Spending cast rejects
   non-Spending ScriptInfo on both). *)
let test_fail_closed_shapes_locked _ =
  let off_arts =
    twin9_arts ~label:"off" ~opt:None ~ledger:false twin9_compile_new
      twin9_new_datum_source
  in
  let on_arts =
    twin9_arts ~label:"on" ~opt:None ~ledger:true twin9_compile_new
      twin9_new_datum_source
  in
  let assert_rejects_both ~msg ctx =
    assert_failure_outcome ~msg:(msg ^ " (twin-off)")
      (eval off_arts ctx);
    assert_failure_outcome ~msg:(msg ^ " (twin-on)")
      (eval on_arts ctx)
  in
  let own_datum = c01_with_datum_beneficiary own_ascii in
  let own_input_only =
    U.DataList
      [ txin ~tx_id:"c01tx" ~index:0
          ~txout:(txout_script ~script_hash:own_ascii ~lovelace:9) ]
  in
  (* Non-Spending ScriptInfo (a Minting info) rejects. *)
  let ctx_minting_info =
    Fix.to_script_context_data own_datum
    |> set_inputs own_input_only
    |> set_script_info
         (U.Constr (Z.of_int 0, [ U.B (Bytes.of_string own_ascii) ]))
  in
  assert_rejects_both ~msg:"minting ScriptInfo rejects" ctx_minting_info;
  (* Malformed Address (not Constr 0) rejects. *)
  let ctx_bad_address =
    Fix.to_script_context_data own_datum
    |> set_inputs
         (U.DataList
            [ U.Constr
                ( Z.of_int 0,
                  [ U.Constr
                      ( Z.of_int 0,
                        [ U.B (Bytes.of_string "c01tx"); U.I (Z.of_int 0) ] );
                    U.Constr (Z.of_int 5, []) ] ) ])
  in
  assert_rejects_both ~msg:"malformed address rejects" ctx_bad_address;
  (* Credential tag outside 0/1 rejects. *)
  let ctx_bad_cred =
    Fix.to_script_context_data own_datum
    |> set_inputs
         (U.DataList
            [ txin ~tx_id:"c01tx" ~index:0
                ~txout:
                  (U.Constr
                     ( Z.of_int 0,
                       [ U.Constr (Z.of_int 0, [ U.Constr (Z.of_int 7, []) ]);
                         U.Constr (Z.of_int 1, []) ] )) ])
  in
  assert_rejects_both ~msg:"credential tag 7 rejects" ctx_bad_cred

(* FAM-2 strictness (not a verdict flip): the older route accepts a
   quoted 56-hex credential while the locked twin refuses quoted
   strings in key slots with PASC-P5-E005. *)
let test_own_hash_is_twin_quoted_refused _ =
  let src =
    {|program OwnQuoted;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
begin
  require(OwnHashIs(ctx.TxInfo, "e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0"));
  accept
end.|}
  in
  let outcome = Twin9_Pc.compile_source src in
  assert_equal ~msg:"quoted own credential: no artifacts" None
    outcome.Cabol_backend.Compile.artifacts;
  let codes =
    List.map
      (fun (d : Diag.t) -> d.Diag.code)
      outcome.Cabol_backend.Compile.diagnostics
  in
  assert_bool "quoted own credential refuses PASC-P5-E005"
    (List.mem "PASC-P5-E005" codes)

(* ------------------------------------------------------------------ *)
(* 15d. Twin 15 (lane 88 r10): declared-redeemer-key parity (survey  *)
(* row 14). The older menhir `redeemer key: bytes` + `SignedBy(key)` *)
(* shape has a locked twin spelling `SignedBy` over the whole        *)
(* redeemer bytes (`ctx.Redeemer` reads as bytes, Capability 2 — the *)
(* leg unBData's it with no length gate, like the older Message      *)
(* walk). The key-length question is answered at value level: byte   *)
(* comparison decides, so a short key simply never matches while a   *)
(* listed non-28-byte key still authorizes.                          *)
(* ------------------------------------------------------------------ *)

(** Replace the ScriptContext redeemer (field 1) with [B bytes]. *)
let with_redeemer_bytes bytes ctx =
  match ctx with
  | U.Constr (tag, [ txinfo; _; script_info ]) ->
      U.Constr (tag, [ txinfo; U.B (Bytes.of_string bytes); script_info ])
  | _ -> assert_failure "ip15d: ScriptContext not Constr"

(** The survey menhir shell (`redeemer key: bytes`) is not a
    canonical-v2 shell: the older program goes through the singular
    product route (the same entry the CLI binds) — where lane 88 r22
    retires it with the single located retirement diagnostic and no
    artifact. *)
let twin15d_compile_old ~opt src =
  match opt with
  | None -> Twin9_Pc.compile_source src
  | Some level ->
      Twin9_Pc.compile_source_with ~requested_optimization:level src

let twin15d_old_rekey =
  {|program RedeemerOccurrences;
plutus v3
purpose spending
params Context: ScriptContext
redeemer key: bytes
begin
  let first := Context.Tx.SignedBy(key);
    let second := Context.Tx.SignedBy(key);
  if not first then reject;
  accept
end.|}

(* Lane 88 r13 (ADDENDUM 8(1), audit): the rekey twin carries the
   Spending cast the older Spending program defaults to; the no-cast
   spelling is a located refusal. *)
let twin15d_new_rekey =
  {|program RekeyTwin;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  require(SignedBy(ctx.TxInfo, ctx.Redeemer));
  accept
end.|}

let test_twin15_rekey _ =
  let short_key = "abc" in
  let narrow19 = String.make 19 'q' in
  let run_rekey ~label ~opt =
    (* Lane 88 r22: the older rekey program retires at the product
       route — no artifact, exactly the single retirement diagnostic. *)
    let old_outcome = twin15d_compile_old ~opt twin15d_old_rekey in
    assert_equal ~msg:"old: no artifacts" None
      old_outcome.Cabol_backend.Compile.artifacts;
    let old_errors =
      List.filter
        (fun (d : Diag.t) -> d.Diag.severity = Diag.Error)
        old_outcome.Cabol_backend.Compile.diagnostics
    in
    assert_equal ~msg:"old: exactly one Error" ~printer:string_of_int 1
      (List.length old_errors);
    assert_equal ~msg:"old: the retirement diagnostic"
      ~printer:(fun s -> s) "PASC-SURFACE-RETIRED"
      (List.hd old_errors).Diag.code;
    let off_arts =
      twin9_arts ~label:"off" ~opt ~ledger:false twin9_compile_new
        twin15d_new_rekey
    in
    let on_arts =
      twin9_arts ~label:"on" ~opt ~ledger:true twin9_compile_new
        twin15d_new_rekey
    in
    let verdict ~what ev =
      if Eval.is_unit_success ev then `Accept
      else if Eval.is_failure ev then `Reject
      else
        assert_failure
          (what ^ ": unsupported outcome " ^ Eval.string_of_outcome ev)
    in
    let show = function `Accept -> "accept" | `Reject -> "reject" in
    let check ~what wants ctx =
      assert_equal ~msg:("twin-off/" ^ what) ~printer:show wants
        (verdict ~what (eval off_arts ctx));
      assert_equal ~msg:("twin-on/" ^ what) ~printer:show wants
        (verdict ~what (eval on_arts ctx))
    in
    let ctx_with redeemer signatories =
      Fix.to_script_context_data ~signatories
        (Fix.c01_accept_fixture ())
      |> with_redeemer_bytes redeemer
    in
    List.iter
      (fun (name, wants, ctx) -> check ~what:name wants ctx)
      [
        ( "key-matches-signer-accept",
          `Accept,
          ctx_with own_ascii [ own_ascii ] );
        ( "unsigned-reject",
          `Reject,
          ctx_with own_ascii [] );
        ( "wrong-key-reject",
          `Reject,
          ctx_with other_ascii [ own_ascii ] );
        ( "short-key-reject",
          `Reject,
          ctx_with short_key [ own_ascii ] );
        ( "int-redeemer-reject",
          `Reject,
          Fix.to_script_context_data ~signatories:[ own_ascii ]
            (Fix.c01_accept_fixture ()) );
      ];
    (* FAM-2 strictness (twin-9 quoted-row precedent): a listed
       non-28-byte key authorizes off-product but the ledger-context
       checks refuse it on-product. Lane 88 r22: the older route
       retires (pinned above), so only the twin legs pin per-route
       verdicts here. *)
    (let narrow_ctx = ctx_with narrow19 [ narrow19 ] in
     let verdict ev =
       if Eval.is_unit_success ev then `Accept
       else if Eval.is_failure ev then `Reject
       else assert_failure "non28: unsupported outcome"
     in
     let show = function `Accept -> "accept" | `Reject -> "reject" in
     assert_equal ~msg:"twin-off/non28" ~printer:show `Accept
       (verdict (eval off_arts narrow_ctx));
     assert_equal ~msg:"twin-on/non28" ~printer:show `Reject
       (verdict (eval on_arts narrow_ctx)));
    (* Cost cap on the accept path. *)
    let accept_ctx = ctx_with own_ascii [ own_ascii ] in
    (* Lane 88 r22: envelope rows on the rekey accept shape
       (twin-only Spending-cast signer twin; the cast gates ScriptInfo
       exactly like the retired older Spending program — whose
       verdicts are pinned retired above, so only the twin-off/twin-on
       expectations apply). *)
    List.iter
      (fun (name, _old, off, on, ctx) ->
        assert_equal ~msg:("twin-off/" ^ name) ~printer:show off
          (verdict ~what:("twin-off/" ^ name) (eval off_arts ctx));
        assert_equal ~msg:("twin-on/" ^ name) ~printer:show on
          (verdict ~what:("twin-on/" ^ name) (eval on_arts ctx)))
      (ip_cast_signer_envelope_rows accept_ctx);
    let cost_of ~what arts =
      match
        Twin9_Env.cost_with_data
          ~data:
            (Printf.sprintf "(con data (%s))" (twin9_render_data accept_ctx))
          arts.Arts.uplc_text
      with
      | Twin9_Env.Measured_cost { cpu; memory } -> (cpu, memory)
      | Twin9_Env.Uncosted reason ->
          assert_failure (what ^ ": uncosted: " ^ reason)
    in
    (* Lane 88 r22: the older route has no artifact, so the
       old-baseline cap is gone with it; both twin costs are still
       measured and printed. *)
    let off_cost = cost_of ~what:"off" off_arts in
    let on_cost = cost_of ~what:"on" on_arts in
    let show (cpu, mem) = Printf.sprintf "%d/%d" cpu mem in
    Printf.printf "twin15d-rekey %s accept: off=%s on=%s\n%!" label
      (show off_cost) (show on_cost)
  in
  run_rekey ~label:"default" ~opt:None;
  run_rekey ~label:"-O1" ~opt:(Some Cabol_common.Optimization_level.O1)

(** Malformed-shape agreement (lane 88 r10, r22 pass-2): the retired
    route's verdicts are hardcoded below (twin-off matched old on every
    row while disarmed); only the locked twins still evaluate. The datum
    record tag/arity rows pin the deliberate strictness divergence (the
    old route projected tag-blind and accepted; the locked route enforces
    the exact record gate, pinned by the flat-signer suite) so no
    lowering "fix" can silently flip them. *)
let test_malformed_agreement _ =
  let set_datum datum ctx =
    match ctx with
    | U.Constr (sc_tag, [ txinfo; redeemer; si ]) -> (
        match si with
        | U.Constr (si_tag, [ txoutref; maybe ]) -> (
            match maybe with
            | U.Constr (tag, [ _ ]) when Z.equal tag Z.zero ->
                U.Constr
                  (sc_tag,
                    [ txinfo; redeemer;
                      U.Constr (si_tag, [ txoutref; U.Constr (Z.zero, [ datum ]) ]) ])
            | _ -> assert_failure "probe: no Just datum")
        | _ -> assert_failure "probe: SI not Constr")
    | _ -> assert_failure "probe: ctx not Constr"
  in
  let set_txoutref txoutref ctx =
    match ctx with
    | U.Constr (sc_tag, [ txinfo; redeemer; si ]) -> (
        match si with
        | U.Constr (si_tag, [ _; maybe ]) ->
            U.Constr (sc_tag, [ txinfo; redeemer; U.Constr (si_tag, [ txoutref; maybe ]) ])
        | _ -> assert_failure "probe: SI not Constr")
    | _ -> assert_failure "probe: ctx not Constr"
  in
  let set_maybe maybe ctx =
    match ctx with
    | U.Constr (sc_tag, [ txinfo; redeemer; si ]) -> (
        match si with
        | U.Constr (si_tag, [ txoutref; _ ]) ->
            U.Constr (sc_tag, [ txinfo; redeemer; U.Constr (si_tag, [ txoutref; maybe ]) ])
        | _ -> assert_failure "probe: SI not Constr")
    | _ -> assert_failure "probe: ctx not Constr"
  in
  (* The older datum source retires at the product route (pinned once
     here for the agreement battery). *)
  assert_source_retires ~label:"older/datum" twin9_old_datum_source;
  let off_arts =
    twin9_arts ~label:"off" ~opt:None ~ledger:false twin9_compile_new
      twin9_new_datum_source
  in
  let on_arts =
    twin9_arts ~label:"on" ~opt:None ~ledger:true twin9_compile_new
      twin9_new_datum_source
  in
  let verdict ev =
    if Eval.is_unit_success ev then `Accept
    else if Eval.is_failure ev then `Reject
    else assert_failure "unsupported outcome"
  in
  let show = function `Accept -> "accept" | `Reject -> "reject" in
  let base = Fix.to_script_context_data (c01_with_datum_beneficiary own_ascii) |> set_inputs own_inputs in
  let ben = U.B (Bytes.of_string own_ascii) in
  (* (row, ctx, twin-off verdict, twin-on verdict): the twin-off
     column is the retired route's verdict (twin-off matched old on every
     row while disarmed). Only the datum-wrong-kind-minimum and
     txoutref-wrong-tag rows accept off-product; twin-on additionally runs
     the ledger-context checks, so the TxOutRef tag the old route ignores
     rejects there. *)
  let agree_rows =
    [
      ("datum-wrong-kind-minimum", set_datum (U.Constr (Z.zero, [ ben; U.B (Bytes.of_string "junk") ])) base, `Accept, `Accept);
      ("datum-wrong-kind-beneficiary", set_datum (U.Constr (Z.zero, [ U.I Z.zero; U.I Z.zero ])) base, `Reject, `Reject);
      ("datum-no-datum", set_maybe (U.Constr (Z.of_int 1, [])) base, `Reject, `Reject);
      ("txoutref-wrong-tag", set_txoutref (U.Constr (Z.of_int 9, [ U.B (Bytes.of_string "c01tx"); U.I Z.zero ])) base, `Accept, `Reject);
      ("txoutref-bytes-as-int", set_txoutref (U.Constr (Z.zero, [ U.I Z.zero; U.I Z.zero ])) base, `Reject, `Reject);
      ("ctx-wrong-tag", (match base with U.Constr (_, [ ti; r; si ]) -> U.Constr (Z.of_int 7, [ ti; r; si ]) | _ -> assert_failure "x"), `Reject, `Reject);
      ("si-wrong-tag", (match base with U.Constr (sc, [ ti; r; si ]) -> (match si with U.Constr (_, [ o; m ]) -> U.Constr (sc, [ ti; r; U.Constr (Z.of_int 9, [ o; m ]) ]) | _ -> assert_failure "x") | _ -> assert_failure "x"), `Reject, `Reject);
      ("si-minting-tag", (match base with U.Constr (sc, [ ti; r; si ]) -> (match si with U.Constr (_, [ o; m ]) -> U.Constr (sc, [ ti; r; U.Constr (Z.zero, [ o; m ]) ]) | _ -> assert_failure "x") | _ -> assert_failure "x"), `Reject, `Reject);
      ("ti-wrong-tag", (match base with U.Constr (sc, [ ti; r; si ]) -> (match ti with U.Constr (_, f) -> U.Constr (sc, [ U.Constr (Z.of_int 9, f); r; si ]) | _ -> assert_failure "x") | _ -> assert_failure "x"), `Reject, `Reject);
      ("ti-short-arity", (match base with U.Constr (sc, [ ti; r; si ]) -> (match ti with U.Constr (t, _ :: rest) -> U.Constr (sc, [ U.Constr (t, rest); r; si ]) | _ -> assert_failure "x") | _ -> assert_failure "x"), `Reject, `Reject);
      ("maybe-wrong-tag", set_maybe (U.Constr (Z.of_int 9, [ ben ])) base, `Reject, `Reject);
      ("just-arity-2", set_maybe (U.Constr (Z.zero, [ ben; U.I Z.zero ])) base, `Reject, `Reject);
    ]
  in
  List.iter
    (fun (name, ctx, off_want, on_want) ->
      assert_equal ~msg:("twin-off/" ^ name) ~printer:show off_want
        (verdict (eval off_arts ctx));
      assert_equal ~msg:("twin-on/" ^ name) ~printer:show on_want
        (verdict (eval on_arts ctx)))
    agree_rows;
  (* Deliberate strictness divergence: the old route projected the datum
     record tag-blind and accepted; the locked route enforces the exact
     record gate (flat-signer suite pins it) and rejects — by design,
     never to be "aligned" by a lowering. *)
  let diverge_rows =
    [
      ("datum-wrong-tag", set_datum (U.Constr (Z.of_int 5, [ ben; U.I Z.zero ])) base);
      ("datum-arity-1", set_datum (U.Constr (Z.zero, [ ben ])) base);
      ("datum-arity-3", set_datum (U.Constr (Z.zero, [ ben; U.I Z.zero; U.I Z.one ])) base);
    ]
  in
  List.iter
    (fun (name, ctx) ->
      assert_equal ~msg:("twin-off/" ^ name) ~printer:show `Reject
        (verdict (eval off_arts ctx));
      assert_equal ~msg:("twin-on/" ^ name) ~printer:show `Reject
        (verdict (eval on_arts ctx)))
    diverge_rows

let suite =
  "IP own-script identity and credential equality (r22: locked twins + retirements)"
  >::: [
         "malformed-shape agreement (retired vs twins)"
         >:: test_malformed_agreement;
         "parse positive retires at the product route"
         >:: test_parse_positive_retires;
         "OwnHashIs quoted literals retire at the product route"
         >:: test_own_hash_is_literal_retires;
         "twin 9 OwnHashIs locked twin"
         >:: test_own_hash_is_twin;
         "twin 9 quoted credential refused (FAM-2)"
         >:: test_own_hash_is_twin_quoted_refused;
         "own-keyed value probes retire (no locked spelling)"
         >:: test_own_keyed_probes_retire;
         "twin 15 declared redeemer-key parity" >:: test_twin15_rekey;
         "fail-closed shapes on the locked twin"
         >:: test_fail_closed_shapes_locked;
         "located diagnostics retire at the product route"
         >:: test_diagnostics_retire;
         "additive: FC05 vault retires at the product route"
         >:: test_additive_fc05_retires;
       ]

let () = run_test_tt_main suite
