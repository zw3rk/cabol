# Verification — CU-030-cardano-foundation-template-simple-trans

- date: 2026-09-23 (regenerated after W1 revise round 1)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact> --params <sidecar>` (battery CU-030, default and -O1)
- exit: 0
- mechanical state: compiled at default and -O1; 51-row wire battery PASS with the approved pluc (13 accept/accept, 38 reject/reject, 0 disclosed)

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol _build/default/src/cabol.exe --unit CU-030-cardano-foundation-template-simple-trans` (approved pluc)
- exit: 0
- mechanical state: 51-row wire battery PASS (13 accept/accept, 38 reject/reject, 0 disclosed) at default and -O1, `failures: 0`
- diagnostic: contract CU-030-SIMPLE-TRANSFER compiles clean at default and -O1

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: simple_transfer/1 | clauses: 4

## karda

- Wave 3d-3 (FAITHFUL, 2026-12-09): command `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed with the frozen w3d3 karda executable; exit 0 (check), 0 (compile default), 0 (compile -O1); mechanical state: compiles.
- Wave 3d-3 battery: 51-row, 13 original accepts, 38 original rejects, 51 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-030-cardano-foundation-template-simple-trans.log). Every verdict was re-derived from SimpleTransferValidator.scala:48-98.
- (retired form, superseded w3d3) command: `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), built exe _build/default/src/karda/karda_main.exe (Wave 3a, run this session)
- (retired form, superseded w3d3) exit: 1 (check), 1 (compile default), 1 (compile -O1)
- (retired form, superseded w3d3) mechanical state: refused-located-gap
- (retired form, superseded w3d3) diagnostic: KARD-E1011 unbound name `ContinuingOutputConservesBalance` (located at the honest guard in the artifact; the amount legs over the redeemer Value are inexpressible on the open-world surface); no artifact is written

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: CardanoFoundationTemplateSimpleTransfer | params: [Context] | body: [case]
- (superseded w3d2) lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- (superseded w3d2) verdict battery pairs-3.json CU-030: BASE-vs-HEAD agree (pinned pluc, default and -O1, 14 contexts).

- (superseded w3d2) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-030.prefail value-proves the r22 form wrong at default and -O1 (1 accept-of-reject row plus 1 reject-of-accept row on Deposit); the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (74:23), no artifact. R27 battery CU-030.json: CLAIM-VERIFIED RECORDED-GAP.
- lane w3d2: `pascard check` exit 0, compile exit 0 at default and -O1; value battery r37-batteries/CU-030.json CLAIM-VERIFIED FAITHFUL (51/51 rows: 13 accepts, 38 rejects, 0 disclosed differences; source-shaped Value payload redeemers; pinned pluc, default and -O1 agree).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the adabasic, cabol, cardalog, karda blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-030-cardano-foundation-template-simple-trans.abas: lane `w1-cu-0030-adabasic` -> `w1-cu-030-adabasic`; CU-030-cardano-foundation-template-simple-trans.cabol: lane `w1-cu-0030-cabol` -> `w1-cu-030-cabol`; CU-030-cardano-foundation-template-simple-trans.clog: lane `w1-cu-0030-cardalog` -> `w1-cu-030-cardalog`; CU-030-cardano-foundation-template-simple-trans.karda: lane `w1-cu-0030-karda` -> `w1-cu-030-karda`; CU-030-cardano-foundation-template-simple-trans.pascard: lane `w1-cu-0030-pascard` -> `w1-cu-030-pascard`); coverage.jsonl artifact_sha256 updated for the touched artifacts; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).
