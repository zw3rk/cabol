# Verification — CU-235-imperator-proof-of-concept-contracts

- date: 2026-09-30
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol _build/default/src/cabol.exe --unit CU-235-imperator-proof-of-concept-contracts` (approved pluc)
- exit: 0
- mechanical state: 16-row wire battery PASS (6 accept/accept, 10 reject/reject, 0 disclosed) at default and -O1, `failures: 0`
- diagnostic: contract CU-235-IMPERATOR-VALIDATOR compiles clean at default and -O1

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean (controller re-gate 2026-09-30)
- diagnostic: name: ImperatorProofOfConceptContracts | params: [Context] | body: [require-cardano; accept]

- controller r1 gate note (corrected 2026-09-30 after the W7 r1 review of CU-133 pascard flagged the
  stale wording): this artifact's A1 header passed the r1 gate AS AUTHORED — no key-block move was
  performed on this file (an earlier version of this note wrongly claimed one).
- lane l88 port (2026-11-13): `pascard check` exit 0 on the rewritten artifact.
- verdict battery pairs-2.json CU-235-imperator-proof-of-concept-contracts: BASE-vs-HEAD VERDICTS-AGREE at default and -O1 with the pinned pluc (11 contexts; verdict-2-20261113.txt).
- lane l88 r27 (FAITHFUL, ADDENDUM 13(3)): superseded — r27 battery CU-235.json verified 6/6 rows at default and -O1 on the ARTIFACT's Constr-0 datum shape, not the source's bare key-hash wire shape, and its oracle recorded a fetch failure at a mangled commit; the "on the pinned original" claim is withdrawn with the FAITHFUL classification.
- lane l88 r30 (RECORDED GAP, superseded w3d2): r30 refusal battery corpus-idiomatic/cardano-2026-08-29/r30-batteries/CU-235.json — `pascard parse` exits 0, `pascard check` and `pascard compile` (default, -O1) refuse with the located [PASC-EP-E008] unknown predicate 'DatumIsBareKeyHash' and no artifact is written (CLAIM-VERIFIED RECORDED-GAP). Retired-form gap proof: r30 wire probes corpus-idiomatic/cardano-2026-08-29/r30-batteries/cu231_235_bare.r30.log (bare datum accepts per source / rejects on the retired form; Constr-0 datum rejects per source / accepts on the retired form, both levels), run against the original fetched at the pinned commit (r30/fetch/ORIGINALS.md, sha256 == SOURCE.md).
- lane w3d2 (FAITHFUL): `pascard check` exit 0, `pascard compile` exit 0 at default and -O1; value battery r37-batteries/CU-235.json CLAIM-VERIFIED FAITHFUL (15/15 rows: 6 accepts, 9 rejects) with the pinned pluc on original-shaped ScriptContexts.

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact>` (battery CU-235, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 13-row original-shaped wire battery PASS with the approved pluc (6 accept/accept, 7 reject/reject, 0 disclosed); every row is cited to validator.pluto:1 (readable twin validator.imp) and carries the original's verdict.

## karda

- command: `karda check <artifact>` (built exe _build/install/default/bin/karda)
- exit: 0
- Wave 3a battery: 7-row, 2 original accepts, 5 original rejects, 7 MATCH, default and -O1 agree under the pinned pluc (r36-batteries/CU-235-imperator-proof-of-concept-contracts.log).

## cardalog

- command: `cardalog check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: checked-clean
- diagnostic: CU-235-imperator-proof-of-concept-contracts.clog: ok (Spending, 1 predicate(s))
- command: `cardalog compile <artifact> [-O 1]` (default and -O1, no sidecar)
- exit: 0 (both levels)
- mechanical state: compiled-clean
- battery: test/cardalog/corpus_batteries/CU-235-imperator-proof-of-concept-contracts_battery.py, 8 rows (3 accept/accept, 5 reject/reject, 0 disclosed), approved pluc, default and -O1 agree

## R1 K4 provenance

- 2026-10-07 (lane K4, residual-closure R1): `.karda` datum read `datum`pkh` renamed to the imported record's declared (and only) field `datum`beneficiary` (same position-0 PubKeyHash slot; the installed BeneficiaryDatumV1 record's shape_source cites this unit's record for the field name `beneficiary`) — fixes KARD-E2826 at line 81; banner deviation paragraph updated; `karda check` now exits 0.

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## lane 90 r37 provenance

- lane 90 r37: battery schema migrated to ORIGINAL-verdict expects (no verdict change); r37 battery: 7 rows, 2/5, all MATCH, 0 wrong-accepts at both levels.
