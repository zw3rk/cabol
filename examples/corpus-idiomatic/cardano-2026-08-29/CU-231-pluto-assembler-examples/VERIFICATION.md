# Verification — CU-231-pluto-assembler-examples

- date: 2026-09-30
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-231-pluto-assembler-examples/CU-231-pluto-assembler-examples.cabol | Contract: CU-231-PLUTO-SAMPLE-VALIDATOR | Author: WAVE-CU-231-PLUTO-ASSEMBLER-EXAMPLES-CABOL

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: PlutoAssemblerExamples | params: [Context] | body: [require-cardano; accept]
- lane l88 port (2026-11-13): `pascard check` exit 0 on the rewritten artifact.
- verdict battery pairs-2.json CU-231-pluto-assembler-examples: BASE-vs-HEAD VERDICTS-AGREE at default and -O1 with the pinned pluc (11 contexts; verdict-2-20261113.txt).
- lane l88 r27 (FAITHFUL, ADDENDUM 13(3)): superseded — r27 battery CU-231.json verified 6/6 rows at default and -O1 on the ARTIFACT's Constr-0 datum shape, not the source's bare key-hash wire shape, so the "on the pinned original" claim is withdrawn with the FAITHFUL classification.
- lane l88 r30 (RECORDED GAP, superseded w3d2): r30 refusal battery corpus-idiomatic/cardano-2026-08-29/r30-batteries/CU-231.json — `pascard parse` exits 0, `pascard check` and `pascard compile` (default, -O1) refuse with the located [PASC-EP-E008] unknown predicate 'DatumIsBareKeyHash' and no artifact is written (CLAIM-VERIFIED RECORDED-GAP). Retired-form gap proof: r30 wire probes corpus-idiomatic/cardano-2026-08-29/r30-batteries/cu231_235_bare.r30.log (bare datum accepts per source / rejects on the retired form; Constr-0 datum rejects per source / accepts on the retired form, both levels).
- lane w3d2 (FAITHFUL): `pascard check` exit 0, `pascard compile` exit 0 at default and -O1; value battery r37-batteries/CU-231.json CLAIM-VERIFIED FAITHFUL (15/15 rows: 5 accepts, 10 rejects) with the pinned pluc on original-shaped ScriptContexts.

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact>` (battery CU-231, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 15-row original-shaped wire battery PASS with the approved pluc (5 accept/accept, 10 reject/reject, 0 disclosed); every row is cited to validator.pluto lines and carries the original's verdict.

## karda

- command: `karda check <artifact>` (built exe _build/install/default/bin/karda)
- exit: 0
- Wave 3a battery: 7-row, 2 original accepts, 5 original rejects, 7 MATCH, default and -O1 agree under the pinned pluc (r36-batteries/CU-231-pluto-assembler-examples.log).

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: beneficiary_grab/1 | clauses: 1

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## lane 90 r37 provenance

- lane 90 r37: battery schema migrated to ORIGINAL-verdict expects (no verdict change); r37 battery: 7 rows, 2/5, all MATCH, 0 wrong-accepts at both levels.

## lane 90 r36 provenance

- 2026-11-24 (lane 90 r36): artifact rewritten from the spendingValidator record-datum form (decoder rejected the bare-key source-accept, prior RECORDED-GAP) to the anyValidator + Spending-cast + Maybe-peel + membership form with no redeemer gate (redeemer-blind on both sides). Gates run by this lane: `karda check` exit 0; `karda compile` exit 0 at default and -O1; 7-row original-shaped battery via pluc: 7 MATCH at both levels, 0 wrong-accepts. LIMITATIONS.md karda section and battery section updated; header banner rewritten. Claim: FAITHFUL.
