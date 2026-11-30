# Verification — CU-048-nebula

- date: 2026-09-27
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-048-nebula/CU-048-nebula.cabol | Contract: CU-048-NEBULA | Author: W3-CU-0048-CABOL

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: Nebula | params: [Context] | body: [case]
- lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- verdict battery pairs-4.json CU-048: BASE-vs-HEAD agree (pinned pluc, default and -O1, 17 contexts).

- lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-048.prefail value-proves the r22 form wrong at default and -O1 (2 accept-of-reject rows: beacon-less Sell and fee-less Buy accepted); the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (135:15), no artifact. R27 battery CU-048.json: CLAIM-VERIFIED RECORDED-GAP.

## adabasic

- command: `dune exec adabasic -- parse <artifact>` (executed via _build/install/default/bin/adabasic)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: contract: FamilyNebulaTrade | target: PlutusV3 | validators: 1 | validator 1: Trade (purpose: SPENDING, body items: 2)

## karda

- command: `karda compile <artifact> -o <artifact>.uplc` (executed via _build/install/default/bin/karda) and
  `karda compile <artifact> -O 1 -o <artifact>.o1.uplc`
- exit: 0 at default and -O 1
- mechanical state: parsed-clean
- diagnostic: stamp=[RESIDUAL-SC] ok (warnings: BE-UPLC-STRUCT-W informational only)
- lane 90 r36: full 9-row original-wire battery run through the pinned pluc at both levels (spec.json +
  verdict.md in T/l90-karda/r36/CU-048-nebula/): 8/9 MATCH, 0 wrong-accepts; the 1 mismatch is the disclosed
  script-credential-owner reject.
- lane 90 r37 (review r36 B4): record corrected — the r36 battery missed the 6 old-Aiken decoder-leniency shapes the source accepts (Constr-3/extra-field redeemers, tag-2/over-arity datums; verdict.md). r37 battery carries the ORIGINAL's verdict in `expect`: 15 rows (9 carried + 6 new), 8 original accepts, 7 original rejects, 9 MATCH + 6 disclosed DIFFs (all fail-closed), 0 wrong-accepts at both levels.
## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: nebula_spend/1 | clauses: 6

## R1 K3 provenance

- CU-048-nebula.karda: import swapped TradeDatumV1 -> NebulaTradeDatumV1 and reference retargeted to NebulaTradeDatumV1.NebulaTradeDatum (the module declaring tag 0 with the single owner field the Cancel guard reads; the two-constructor listing/bid sum stays owned by sibling TradeDatumV1); datum-module paragraph and policy comment updated to name the resolved module/type; karda check now exits 0 (was KARD-E2830 at line 145).

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): LIMITATIONS.md karda section only — 1 parameterization census bullet(s) sharpened in place (KRD-29 channel named; residual reason per bullet: identity values unsanctioned in source AND sidecar / non-integer Data awaiting a parameter-consuming form / integer class now served). Accepted-row protection (goal SS0.7): artifact bytes, coverage state, and all other sections untouched; route was not relied on (no artifact change).

## R4 R4RI provenance

Docs-only record (lane R4RI, 2026-10-13): LIMITATIONS.md gained the
`## R4RI reference-input census record` section (the unit's class
bullets + the per-language ship-or-record terminal). No artifact
bytes touched — accepted rows stay byte-frozen; recorded rows stay
refused (the shipped census forms do not re-express frozen
artifacts this wave).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## R4 register numbering provenance

- 2026-10-13: draft register ids of the R4 census wave replaced by the final ids (lane of each line decided by git blame): CBL-42 → CBL-44, KRD-30 → KRD-31.
