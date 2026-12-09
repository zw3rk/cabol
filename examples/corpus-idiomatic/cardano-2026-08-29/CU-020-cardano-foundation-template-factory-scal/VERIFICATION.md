# Verification — CU-020-cardano-foundation-template-factory-scal

- date: 2026-09-27
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol _build/default/src/cabol.exe --unit CU-020-cardano-foundation-template-factory-scal --workdir <workdir>` (compiles with `--params` from the unit sidecar at default -O3 and -O1; approved pluc)
- exit: 0 (`rows: 60 failures: 0`)
- mechanical state: 30-row original-wire battery PASS (10 accept/accept, 20 reject/reject, 0 disclosed gap) at default and -O1, expect_cabol == expect_original on every row
- diagnostic: contract CU-020-FACTORY compiles clean at default and -O1 with the params sidecar applied

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: CardanoFoundationTemplateFactoryScal | params: [Context] | body: [require; accept]
- lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- verdict battery pairs-5.json CU-020: BASE-vs-HEAD agree (pinned pluc, default and -O1, 10 contexts).

- lane l88 r27 (RECORDED GAP, ADDENDUM 13(3); retired form, superseded w3c): r27 battery CU-020.prefail value-proved the r22 form wrong (an accept-of-reject row and a reject-of-accept row on Destroy) and the unit was refused at that time. Wave 3c FAITHFUL (2026-12-08): the compositional surface renders Create, Destroy and validateSpend, so row rej-destroy-burn-two and row rej-create-wrong-name of r37-batteries/CU-020.json now reject and row acc-destroy-burn-one and row acc-spend-burn-creator-signed accept (CLAIM-VERIFIED FAITHFUL at default and -O1).

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact> --params <sidecar>` (battery CU-020, default and -O1)
- exit: 0
- mechanical state: compiled at default and -O1; 29-row wire battery PASS with the approved pluc (10 accept/accept, 19 reject/reject, 0 disclosed: validateCreate, Factory.scala:88-127, and validateDestroy, Factory.scala:145-155, are CASE MINTING arms)

## karda

- command: `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed via the frozen `karda` exe
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- Wave 3d-3 battery: 35-row, 8 original accepts, 27 original rejects, 35 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-020-cardano-foundation-template-factory-scal.log).

## cardalog

- command: `cardalog check <artifact>`; `cardalog compile <artifact> [-O 1] --params <sidecar>` (battery CU-020, default and -O1)
- exit: 0
- mechanical state: compiled at default and -O1; 48-row wire battery PASS with the approved pluc (14 accept/accept, 34 reject/reject, 0 disclosed)

## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("spendingScriptHash parameter (82, 92) -> WS-PRODUCT-HASH disclosed pla...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape / dead-consumer / machinery); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): LIMITATIONS.md karda section only — 1 parameterization census bullet(s) sharpened in place (KRD-29 channel named; residual reason per bullet: identity values unsanctioned in source AND sidecar / non-integer Data awaiting a parameter-consuming form / integer class now served). Accepted-row protection (goal SS0.7): artifact bytes, coverage state, and all other sections untouched; route was not relied on (no artifact change).


## R4-P3 R4P3 provenance

- 2026-10-13 (lane R4P3, branch family/r4p3-res01): docs-only posture record —
  LIMITATIONS.md gained the "R4-P3 CC-0238 posture" section (re-derivation
  posture for this unit's CC-0238 higher-order-callback bullets: why no locked
  surface carries the function-typed form, the closest sanctioned spelling per
  language with register citations, the future-campaign unblocking condition).
  No artifact, test, ledger, or register byte was touched by this lane.

## R4PI provenance

- 2026-10-13 (lane R4PI, branch family/r4pi-res01, residual-closure R4 positional-io census class): cabol LIMITATIONS bullet sharpened in place (1): 'Product output's NFT leg' — the stale 'compile-time integer-literal index (value-of-output-asset N policy name)' claim updated to name the landed runtime-index carrier (CALL "value-of-nth-output-asset", CBL-31/32); the leg stays unexpressible (no carrier returns an output's index or enumerates outputs with an (index, policy, name) probe). Artifact bytes untouched (accepted row, goal §0.7).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-020-cardano-foundation-template-factory-scal.cabol: purpose `minting+spending` -> `minting/spending`); coverage.jsonl artifact_sha256 updated for the touched artifact; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).
