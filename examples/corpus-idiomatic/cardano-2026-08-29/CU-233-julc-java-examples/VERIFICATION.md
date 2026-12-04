# Verification — CU-233-julc-java-examples

- date: 2026-09-30
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-233-julc-java-examples/CU-233-julc-java-examples.cabol | Contract: CU-233-JULC-VESTING | Author: W6-CU-0233-CABOL

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: JulcJavaExamples | params: [ctx] | body: [require-cardano; accept]
- lane l88 port (2026-11-13): `pascard check` exit 0 on the rewritten artifact.
- verdict battery pairs-2.json CU-233-julc-java-examples: BASE-vs-HEAD VERDICTS-AGREE at default and -O1 with the pinned pluc (11 contexts; verdict-2-20261113.txt).
- lane l88 r27 (FAITHFUL, ADDENDUM 13(3)): r27 battery CU-233.json verifies 6/6 rows at default and -O1 (2 accepts + 4 rejects) on the pinned original (bloxbean/julc:julc-playground/src/main/resources/examples/VestingValidator.java). R27 CLAIM-VERIFIED FAITHFUL.
- lane l88 r31 (FAITHFUL, ADDENDUM 16, review r30 B1 audit): the 6 battery rows are original-shaped (2-field VestingDatum, beneficiary signature gate; no deadline gate on either side — the past-deadline accept row accept-beneficiary-signed-past-deadline is original-shaped); no rebuild. Oracle note fixed: the original is on disk at the pin (sha256 == SOURCE.md), not "fetch failed" (review r30 N4). See unit header + LIMITATIONS.md pascard section (lane l88 r31).

## adabasic

- command: `dune exec adabasic -- parse <artifact>` (executed via _build/install/default/bin/adabasic)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: contract: FamilyJulcVesting | target: PlutusV3 | validators: 1 | validator 1: Vesting (purpose: SPENDING, body items: 3)

## karda

- command: `dune exec karda -- check <artifact>` (executed via _build/install/default/bin/karda)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: ok: examples/corpus-idiomatic/cardano-2026-08-29/CU-233-julc-java-examples/CU-233-julc-java-examples.karda
- lane 90 r37 (review r36 B4): record corrected — the unit no longer claims identical accept sets. r37 battery carries the ORIGINAL's verdict in `expect`: 12 rows (11 carried + 1 new deadline-list row), 5 original accepts, 7 original rejects, 9 MATCH + 3 disclosed DIFFs (deadline bytes/Constr/List, fail-closed), 0 wrong-accepts at both levels. Claim: PARTIAL.

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: vesting_claim/1 | clauses: 1

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.
