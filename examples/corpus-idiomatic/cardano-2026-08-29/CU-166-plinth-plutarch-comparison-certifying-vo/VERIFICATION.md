# Verification — CU-166-plinth-plutarch-comparison-certifying-vo

- date: 2026-09-29
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-166-plinth-plutarch-comparison-certifying-vo/CU-166-plinth-plutarch-comparison-certifying-vo.cabol | Contract: CU-166-CERTIFYING | Author: W5-CU-0166-CABOL

## pascard

- command: `_build/default/src/pascard/pascard_main.exe parse <artifact>`
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: PlinthPlutarchComparisonCertifyingVo | uses: [PlutusV3]
- lane w3d2: `pascard check` exit 0; `pascard compile --params r37-batteries/CU-166.params.json` exit 0 at default and -O1; value battery r37-batteries/CU-166.json CLAIM-VERIFIED FAITHFUL (30/30 rows: 11 accepts, 19 rejects; raw lower-bound deregistration leg and ScriptInfo certificate read).
- (superseded w3d2) lane w3a (Wave 3A PARTIAL, 2026-12-07): `pascard check` exit 0; `pascard compile --params r37-batteries/CU-166.params.json` exit 0 at default and -O1. Live battery r37-batteries/CU-166.json: CLAIM-VERIFIED PARTIAL, 22 rows through the pinned pluc at both levels (6 accepts matched, e.g. row acc-deleg-vote-abstain; 15 rejects matched, e.g. row rej-deleg-stake-only; row FAILCLOSED-unreg-lower-bound-posinf is the one disclosed fail-closed difference, the source accepts and the artifact rejects).
- (retired form, superseded w3a) lane l88 r27/r32: the r27 refusal and the r32 PARTIAL form targeted the pre-Wave-2 surface; r27 battery CU-166.prefail.json keeps the retired-form proof.

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact> --params <sidecar>` (battery CU-166, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 56-row wire battery PASS with the approved pluc (21 accept/accept, 35 reject/reject, 0 disclosed; certificate read as raw Data with positional fields); every row is cited to Certifying.hs lines and carries a source-derived original verdict.

## karda

- command: `karda check <artifact>` and `karda compile <artifact> --params <sidecar>` (default and `-O 1`, one compile per deployment sidecar), executed via the frozen w3d3c2 karda exe
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- Wave 3d-3 battery: 39-row, 17 original accepts, 22 original rejects, 39 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-166-plinth-plutarch-comparison-certifying-vo.log). Rows: 39 tested. Example accept row acc-cert-deleg-extra-cert-field; example reject row rej-cert-deleg-missing-second-field.
- Deployment sidecars: r36-batteries/CU-166.params.json (expiration 1000), CU-166-exp500.params.json (500), CU-166-expneg.params.json (-5).

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: certifying_policy/1 | clauses: 0

## R1 K1 provenance

- 2026-10-07 (lane K1, branch family/k1-res01): karda route re-run on this
  unit's artifact — the `KARD-E2832` refusal is confirmed and recorded as the
  row's terminal state (recorded-gap; artifact bytes unchanged). The karda
  residual note is sharpened in LIMITATIONS.md under
  "karda — R1 K1 residual disposition".

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): karda route re-run on this unit's artifact — exit 1 (KARD-E2832 at the module span (this artifact applies none)); refusal confirmed as the row's terminal state (recorded-gap; artifact bytes unchanged). LIMITATIONS.md gained the 'karda — R4-P2 R4P2K residual disposition' section (note refreshed with the R4-P2 parameterization finding: why the landed KRD-29 params channel does not flip this row). No artifact, ledger, or sibling-language file was touched.

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.
