# Verification — CU-232-purus-example-contracts

- date: 2026-09-30
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol _build/default/src/cabol.exe --unit CU-232-purus-example-contracts --workdir <dir>` (approved pluc, default and -O1)
- exit: 0 (`rows: 50 failures: 0`, 25 battery rows x 2 levels)
- mechanical state: 25-row wire battery PASS (10 accept/accept, 15 reject/reject, 0 disclosed, 0 gap) at default and -O1
- diagnostic: contract CU-232-PURUS-SIGNED-BY compiles clean at default and -O1 (Wave 3e-1)

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: PurusExampleContracts | params: [ctx] | body: [require-cardano; accept]
- lane l88 port (2026-11-13): `pascard check` exit 0 on the rewritten artifact.
- verdict battery pairs-2.json CU-232-purus-example-contracts: BASE-vs-HEAD VERDICTS-AGREE at default and -O1 with the pinned pluc (11 contexts; verdict-2-20261113.txt).
- lane l88 r27 (FAITHFUL, ADDENDUM 13(3)): r27 battery CU-232.json verifies 6/6 rows at default and -O1 (2 accepts + 4 rejects) on the pinned original (mlabs-haskell/purus:tests/purus/passing/CoreFn/Validator/Validator.purs). R27 CLAIM-VERIFIED FAITHFUL. Folded into the r31 rebuild below (same 6 args).
- lane l88 r31 (FAITHFUL, ADDENDUM 16, review r30 N4 + r29 N6): r31 battery r31-batteries/CU-232.json verifies 6/6 rows at default and -O1 (2 accepts + 4 rejects). Accept-row why labels state the source rejection honestly (zero-signed rows; dual-signing value-proven impossible); oracle note cites the on-disk original (sha256 == SOURCE.md); header states the original is unsatisfiable on the ledger (N6 demand). See unit header + LIMITATIONS.md pascard section (lane l88 r31).

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact>` (battery CU-232, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 25-row original-shaped wire battery PASS with the approved pluc (10 accept/accept, 15 reject/reject, 0 disclosed); every row is cited to Validator.purs lines and carries the original's verdict.

## karda

- command: `karda check <artifact>` (built exe _build/install/default/bin/karda)
- exit: 0
- Wave 3a battery: 12-row, 3 original accepts, 9 original rejects, 12 MATCH, default and -O1 agree under the pinned pluc (r36-batteries/CU-232-purus-example-contracts.log).

## cardalog

- command: `cardalog check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: checked-clean
- diagnostic: CU-232-purus-example-contracts.clog: ok (multi:Spending+Minting+Rewarding+Voting+Certifying+Proposing, 2 predicate(s))
- command: `cardalog compile <artifact> [-O 1]` (default and -O1, same sidecar: none)
- exit: 0 (both levels)
- mechanical state: compiled-clean
- battery: test/cardalog/corpus_batteries/CU-232-purus-example-contracts_battery.py, 13 rows (4 accept/accept, 9 reject/reject, 0 disclosed), approved pluc, default and -O1 agree

## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("Source constant "woop" is 4 bytes (x"776F6F70") and cannot occupy the ...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape / dead-consumer / machinery); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.
