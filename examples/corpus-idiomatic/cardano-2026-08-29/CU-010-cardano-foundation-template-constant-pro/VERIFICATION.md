# Verification — CU-010-cardano-foundation-template-constant-pro

- date: 2026-09-28
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol _build/default/src/cabol.exe --unit CU-010-cardano-foundation-template-constant-pro --workdir <workdir>` (approved pluc; `--params` from CU-010-cardano-foundation-template-constant-pro.params.json)
- exit: 0
- mechanical state: 30-row wire battery PASS (9 accept/accept, 21 reject/reject, 0 gap) at default and -O1, 60 runs, 0 failures
- diagnostic: contract CU-010-AMM compiles clean at default and -O1

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: CardanoFoundationTemplateConstantPro | params: [Context] | body: [case]
- (superseded w3d2) lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- (superseded w3d2) verdict battery pairs-3.json CU-010: BASE-vs-HEAD agree (pinned pluc, default and -O1, 13 contexts).

- (superseded w3d2) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-010.prefail value-proves the r22 fail-open (3 accept-of-reject rows at default and -O1); the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (101:15), no artifact. R27 battery CU-010.json: CLAIM-VERIFIED RECORDED-GAP.
- lane w3d2: `pascard check` exit 0, compile exit 0 at default and -O1 (`--params corpus-idiomatic/cardano-2026-08-29/r37-batteries/CU-010.params.json`); value battery r37-batteries/CU-010.json CLAIM-VERIFIED FAITHFUL (53/53 rows: 13 accepts, 40 rejects, 0 disclosed differences; both endpoints, spend :87-208 and LP mint :65-86; pinned pluc, default and -O1 agree).

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact> --params <sidecar>` (battery CU-010, default and -O1)
- exit: 0
- mechanical state: compiled at default and -O1; 30-row wire battery PASS with the approved pluc (9 accept/accept, 21 reject/reject, 0 disclosed: the LP mint leg, AmmValidator.scala:66-86, is a CASE MINTING arm)

## karda

- command: `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`) via `_build/default/src/karda/karda_main.exe`
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- mechanical state: compiled-clean
- diagnostic: clean (the open-world route replaces the v0.1.0 reject-all gap)
- battery: 31-row original-shaped battery via the pinned pluc, 12 original accepts, 19 original rejects, 31 MATCH + 0 disclosed DIFFs, 0 wrong-accepts, default and -O1 agree (r36-batteries/CU-010-cardano-foundation-template-constant-pro.log). Claim: FAITHFUL.

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: amm_pool/1 | clauses: 0

## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("AmmParams (t0/t1 policy+name, feeN, feeD) -> six disclosed placeholder...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape / dead-consumer / machinery); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): LIMITATIONS.md karda section only — 1 parameterization census bullet(s) sharpened in place (KRD-29 channel named; residual reason per bullet: identity values unsanctioned in source AND sidecar / non-integer Data awaiting a parameter-consuming form / integer class now served). Accepted-row protection (goal SS0.7): artifact bytes, coverage state, and all other sections untouched; route was not relied on (no artifact change).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-010-cardano-foundation-template-constant-pro.cabol: purpose `spending+minting` -> `spending/minting`; CU-010-cardano-foundation-template-constant-pro.clog: purpose `minting+spending` -> `minting/spending`); coverage.jsonl artifact_sha256 updated for the touched artifacts; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).
