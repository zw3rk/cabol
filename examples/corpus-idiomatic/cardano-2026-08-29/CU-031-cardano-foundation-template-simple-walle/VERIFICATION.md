# Verification — CU-031-cardano-foundation-template-simple-walle

- date: 2026-09-23 (regenerated after W1 revise round 1)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact> --params <sidecar>` (battery CU-031, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 41-row wire battery PASS with the approved pluc (15 accept/accept, 26 reject/reject, 0 disclosed; Wave 3d-2 ExecuteTx arm)

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol <exe> --unit CU-031-cardano-foundation-template-simple-walle --levels default,O1` (approved pluc)
- exit: 0
- mechanical state: 22-row wire battery PASS at default and -O1 with dflt/O1 agreement (5 accept/accept-original, 17 reject-original, 0 gap)
- diagnostic: contract CU-031-SIMPLE-WALLET compiles clean at default and -O1 with the params sidecar

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: funds/1 | clauses: 6

## karda

- Wave 3d-3 (open-world re-expression): the unit is `PlutusV3.spending[Action; funds]` with the datum-unread spending form over the source's ExecuteTx | Withdraw action; both validator parameters are instance literals. The v0.1.0 `PlutusV3.anyValidator` route no longer exists, and this artifact replaces it.
- `karda compile` exit 0 at default and -O1; `karda check` exit 0.
- command: `karda check <artifact>` (built exe _build/install/default/bin/karda)
- exit: 0
- Wave 3d-3 battery: 10-row, 5 original accepts, 5 original rejects, 10 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-031-cardano-foundation-template-simple-walle.log). Rows cover Withdraw (owner, stranger, datum-less, datum-carrying, junk redeemer, minting purpose) and ExecuteTx (owner-signed without intent, co-signed without intent, fully valid intent).

## pascard

- lane w3d2 (FAITHFUL, 2026-12-08): `pascard parse` exit 0 (`name: CardanoFoundationTemplateSimpleWallet`); `pascard check` exit 0; `pascard compile` default and `pascard compile -O 1` exit 0 with artifacts (DeepNesting/ExcessiveBuiltinApplications BE-UPLC-STRUCT-W warnings only) with `--params r37-batteries/CU-031.params.json` (owner + wallet hash). Value battery r37-batteries/CU-031.json on original-shaped ScriptContext data (pinned pluc, default and -O1 agree): 21/21 rows match (4 accepts: rows acc-withdraw-owner-signed-nodatum, acc-withdraw-owner-signed-anydatum, acc-executetx-honest-flow, acc-executetx-extra-input; 17 rejects: rows rej-withdraw-unsigned, rej-withdraw-wrong-signer, rej-executetx-no-owner, rej-executetx-no-intent, rej-executetx-no-payment, rej-executetx-no-burn, rej-redeemer-tag2, rej-redeemer-int, rej-redeemer-withdraw-payload, rej-redeemer-executetx-payload, rej-mint-purpose-twin, rej-executetx-overpayment, rej-executetx-two-intent-inputs, rej-executetx-no-inline-datum, rej-executetx-foreign-policy, rej-executetx-marker-qty-two, rej-executetx-malformed-datum). RESULT: CLAIM-VERIFIED FAITHFUL (r37-batteries/CU-031.log).
- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: CardanoFoundationTemplateSimpleWallet | params: [Context] | body: [case]
- lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- verdict battery pairs-4.json CU-031: BASE-vs-HEAD agree (pinned pluc, default and -O1, 17 contexts).

- lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-031.prefail value-proves the r22 fail-open (1 accept-of-reject rows at default and -O1); the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E005] (68:44), no artifact. R27 battery CU-031.json: CLAIM-VERIFIED RECORDED-GAP.
- lane l88 r32 (PARTIAL, ADDENDUM 16, review r31 B1): the owner spelled `owner: PaymentKeyHash` compiles; `pascard parse` and `pascard check` exit 0 (params [ctx, owner]). R32 battery r32-batteries/CU-031.json verifies 7/7 Withdraw-shaped rows (acc-withdraw-owner-signed-nodatum, acc-withdraw-owner-signed-anydatum, rej-withdraw-unsigned, rej-withdraw-wrong-signer, rej-executetx-no-intent, rej-redeemer-tag2, rej-mint-purpose-twin) plus the FAILCLOSED (FAILCLOSED-executetx-source-accept) source-accept ExecuteTx row at default and -O1 with the pinned pluc (Withdraw exact on owner-signed/nodatum/anydatum shapes; unsigned, wrong-signer, tag-2-redeemer, and mint-purpose twins reject; the source-accepted full-valid ExecuteTx claim rejects fail-closed). The r27 refusal and fail-open history stay recorded above (superseded).

## R4-P2 CU-031-cardano-foundation-template-simple-walle provenance (lane R4P2L, 2026-10-13)

- LIMITATIONS.md cardalog section only: the funds_owner/1 bullet sharpened to name the landed
  CLG-28/SUB-PARAM-1 parameter channel — which of the unit's deployment
  parameters are sidecar-bindable configuration versus identity-valued
  (key hashes stay outside the sidecar per SUB-PARAM-1/FAM-2, clauseless
  deployment-fact convention retained). The accepted artifact is byte-frozen
  (goal §0.7): no artifact change, no state change; every other file and
  section untouched.

## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("Validator parameter owner: VerificationKeyHash (funds.ak:20) has no lo...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape / dead-consumer / machinery); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.
- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("Validator parameter wallet_script_hash: ScriptHash (funds.ak:20) decla...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape / dead-consumer / machinery); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the adabasic, cabol, cardalog, karda blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-031-cardano-foundation-template-simple-walle.abas: lane `w1-cu-0031-adabasic` -> `w1-cu-031-adabasic`; CU-031-cardano-foundation-template-simple-walle.cabol: lane `w1-cu-0031-cabol` -> `w1-cu-031-cabol`; CU-031-cardano-foundation-template-simple-walle.clog: lane `w1-cu-0031-cardalog` -> `w1-cu-031-cardalog`; CU-031-cardano-foundation-template-simple-walle.karda: lane `w1-cu-0031-karda` -> `w1-cu-031-karda`; CU-031-cardano-foundation-template-simple-walle.pascard: lane `w1-cu-0031-pascard` -> `w1-cu-031-pascard`); coverage.jsonl artifact_sha256 updated for the touched artifacts; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).

## lane 90 r37 provenance

- lane 90 r37 (review r36 B4): r37 battery carries the ORIGINAL's verdict in `expect`: 10 rows, 5 original accepts, 5 original rejects, 6 MATCH + 4 disclosed DIFFs (withdraw exact, ExecuteTx fail-closed; withdraw-none-datum + valid intent + no-datum + Int datum, source ignores datum funds.ak:22, fail-closed), 0 wrong-accepts at both levels.

## lane 90 r36 provenance

- 2026-11-24 (lane 90 r36): artifact rewritten from the redeemer-blind spendingValidator form to the anyValidator + on[redeemer] dispatch form (ExecuteTx Constr 0 [] rejects fail-closed via 0b; Withdraw Constr 1 [] with owner signature; other arm rejects). Gates run by this lane: `karda check` exit 0; `karda compile` exit 0 at default and -O1; 7-row original-shaped battery via the pinned pluc (/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc): 6 MATCH, 1 source-accept/artifact-reject (datum presence) at both levels, 0 wrong-accepts. LIMITATIONS.md karda section rewritten (fix bullets + disclosed deviations); header banner rewritten.
