# Verification — CU-084-transaction-level-minting

- date: 2026-09-23 (regenerated after pilot revise round 1)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `_build/install/default/bin/adabasic compile <artifact>` (default and -O1)
- exit: 1
- mechanical state: refused (RECORDED-GAP, no artifact)
- diagnostic: CU-084-transaction-level-minting.abas:21:5: error: [ABAS-E2107]

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-084-transaction-level-minting/CU-084-transaction-level-minting.cabol | Contract: CU-084-TX-LEVEL-MINTING | Author: PILOT-CU-0084-CABOL

- Wave-3f Stage-A (2026-12-09, cluster B): re-expressed with CBL-41 SCRIPT-PARAMETERS (COUPLED-POLICY) + CU-084-*.params.json sidecar.
- command: `_build/default/src/cabol.exe compile <artifact> -o <workdir>/cu084.<level>.uplc --params <sidecar>` (levels default, -O1)
- exit: 0 both levels
- uplc_sha256 default: b83206a74a5245e56e6b23ff6ac3437bc9b434b8faeb0f1ee5fb6868c12f
- uplc_sha256 O1: 990f2c35dc15e525ff25aa80ad7dfdcc10bcfed2e029be2db5ff58e4c
- battery: /tmp/w3f-B/batteries_CU084.py (5 rows) via /tmp/w3f-B/verify_CU084.py (mirrors run_cabol_corpus_batteries.py): coupled-mint-present ACCEPT/ACCEPT wire, coupled-burn-present ACCEPT/ACCEPT wire, no-coupled-mint REJECT/REJECT wire, empty-mint REJECT/REJECT wire, minting-purpose REJECT/REJECT purpose — verifier PASS default and -O1 (10/10 rows)
- class: FAITHFUL (2 wire ACCEPTs + 3 wire REJECTs, zero gap rows)

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: checked-clean, compiled default + -O1 with the sidecar, 8-row battery PASS (4 accept / 4 reject; dflt/-O1 agree)
- diagnostic: ok (Spending, 1 predicate(s))

## karda

- command: `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed with the frozen w3f karda executable
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- Wave 3f battery: 37-row, 8 original accepts, 29 original rejects, 34 MATCH + 3 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-084-transaction-level-minting.log). Rows: 37 tested. Example accept row spend-mint-one; example reject row spend-mint-qty-two; disclosed DIFF rows are DIFF-redeemer-index-* (the surface has no positional redeemers access). Verdicts were derived from tx-level-minter.ak:24-40 and the consumer validators/examples/tx-level-minter.ak at the same pin.
- (retired form, superseded w3f) the earlier KARD-E2832 refusal record is withdrawn.

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: TransactionLevelMinting | params: [Ctx, MintScriptHash] | body: [spending dispatch, redeemer-selected validate_mint / validate_mint_minimal]
- lane w3f (2026-12-09): `pascard check` exit 0; `pascard compile` (default and -O1) exit 0 with artifacts shipped; value battery r37-batteries/CU-084.json CLAIM-VERIFIED PARTIAL (23 rows: 8 original accepts, 15 original rejects, 4 disclosed div- rows (div-mint-index-points-at-spend, div-mint-index-out-of-range) where the source rejects a wrong redeemer index and the artifact accepts; rejects hold (rej-minimal-empty-mint, rej-minimal-other-policy-only)) at default and -O1 through the pinned pluc; script parameter r37-batteries/CU-084.params.json.
- superseded: the r27 refusal record and the r27 prefail probe are retired history (superseded_by pointers in r27-batteries/); the live claim rests on r37-batteries/CU-084.json.
- (retired form, superseded w3f) lane l88 port (2026-11-13): `pascard check` exit 0 on the rewritten artifact.
- (retired form, superseded w3f) verdict battery pairs-2.json CU-084-transaction-level-minting: BASE-vs-HEAD VERDICTS-AGREE at default and -O1 with the pinned pluc (9 contexts; verdict-2-20261113.txt).

- (retired form, superseded w3f) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-084.prefail value-proves the r22 form wrong at default and -O1 (2 accept-of-reject rows: empty-mint and foreign-policy-mint spends accepted); the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (74:11), no artifact. R27 battery CU-084.json: CLAIM-VERIFIED RECORDED-GAP.

## R1 K1 provenance

- 2026-10-07 (lane K1, branch family/k1-res01): karda route re-run on this
  unit's artifact — the `KARD-E2832` refusal is confirmed and recorded as the
  row's terminal state (recorded-gap; artifact bytes unchanged). The karda
  residual note is sharpened in LIMITATIONS.md under
  "karda — R1 K1 residual disposition".


## R4-P3 R4P3 provenance

- 2026-10-13 (lane R4P3, branch family/r4p3-res01): docs-only posture record —
  LIMITATIONS.md gained the "R4-P3 CC-0238 posture" section (re-derivation
  posture for this unit's CC-0238 higher-order-callback bullets: why no locked
  surface carries the function-typed form, the closest sanctioned spelling per
  language with register citations, the future-campaign unblocking condition).
  No artifact, test, ledger, or register byte was touched by this lane.
  

## R4 R4MO provenance

Lane R4MO (map operations census class, 2026-10-13) appended a
`## R4-MO map-operations posture` section to this unit's LIMITATIONS.md
(no artifact bytes changed — accepted rows stay byte-frozen): the
per-bullet sharpening of the map-operations class posture against the
landed cabol keyed datum-map probes (`map-value-of-key`,
`map-contains-key`, `map-entry-count`, `data-as-integer`,
`data-as-bytestring`, src/cps/transform.ml) and the standing residuals
named per bullet (loop-bound map iteration; votes view). Value-level
evidence: the R4-MO block in test/test_call_cps.ml (13 tests, concrete V3
fixtures through the reference evaluator).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the adabasic, cabol, cardalog, karda blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-084-transaction-level-minting.abas: lane `pilot-cu-0084-adabasic` -> `pilot-cu-084-adabasic`; CU-084-transaction-level-minting.cabol: lane `pilot-cu-0084-cabol` -> `pilot-cu-084-cabol`; CU-084-transaction-level-minting.clog: purpose `minting+spending` -> `minting/spending`, lane `pilot-cu-0084-cardalog` -> `pilot-cu-084-cardalog`; CU-084-transaction-level-minting.karda: lane `pilot-cu-0084-karda` -> `pilot-cu-084-karda`; CU-084-transaction-level-minting.pascard: lane `pilot-cu-0084-pascard` -> `pilot-cu-084-pascard`); coverage.jsonl artifact_sha256 updated for the touched artifacts; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).
