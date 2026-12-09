# Verification — CU-157-anastasia-yield-farming

- date: 2026-09-28
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol _build/default/src/cabol.exe --unit CU-157-anastasia-yield-farming` (approved pluc, `--params` from the sidecar)
- exit: 0
- mechanical state: 59-row wire battery PASS at default and -O1 (118 results, 0 failures, 0 disclosed gaps)
- diagnostic: contract CU-157-YIELD-FARMING compiles clean at default and -O1

## pascard

- lane w3d2 (FAITHFUL, 2026-12-08): `pascard check` exit 0, compile exit 0 at default and -O1 (with sidecar r37-batteries/CU-157.params.json); value battery r37-batteries/CU-157.json CLAIM-VERIFIED FAITHFUL (39/39 rows: 10 accepts, 29 rejects; pinned pluc, default and -O1 agree; r37-batteries/CU-157.log).
- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: AnastasiaYieldFarming | uses: [PlutusV3] | types: 8 | routines: 5 | statements: 3
- (superseded w3d2) lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- (superseded w3d2) verdict battery pairs-3.json CU-157: BASE-vs-HEAD agree (pinned pluc, default and -O1, 16 contexts).
- (superseded w3d2) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-157.prefail value-proves the pre-r27 form fail-open Harvest arm (sig-only admits redirected harvests) + vacuous AddRewards arm; continuation gates inexpressible; located refusal, no artifact ships at default and -O1; the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (173:15), no artifact. R27 battery CU-157.json: CLAIM-VERIFIED RECORDED-GAP.

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O 1] <artifact> --params <sidecar>` (battery CU-157, default and -O1)
- exit: 0
- mechanical state: 59-row wire battery PASS with the approved pluc at default and -O1 (17 accept/accept, 42 reject/reject, 0 disclosed)

## karda

- command: `karda check <artifact>` and `karda compile <artifact> --params <sidecar>` (default and `-O 1`), executed via the frozen w3d3c2 karda exe
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- Wave 3d-3 battery: 39-row, 10 original accepts, 29 original rejects, 39 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-157-anastasia-yield-farming.log). Rows: 39 tested. Example accept row acc-add-new-token-appears; example reject row rej-add-ada-only-growth.
- Deployment sidecar: r36-batteries/CU-157.params.json (batcher policy 0xba x28, token name CBTN).

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: yield_farm/1 | clauses: 9

## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("batcherCS/batcherTN validator parameters (183-189) relocate to WS plac...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape / dead-consumer / machinery); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.
