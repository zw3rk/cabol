# Verification — CU-047-jpg-store-contracts-v3

- date: 2026-09-26 (regenerated after W2 revise round 1)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact>` (battery CU-047, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 48-row dual-verdict battery PASS with the approved pluc (16 accept/accept, 32 reject/reject, 0 disclosed; Wave 3d-3 open-world re-expression)

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol _build/default/src/cabol.exe --unit CU-047-jpg-store-contracts-v3 --workdir <workdir>` (approved pluc)
- exit: 0
- mechanical state: 48-row wire battery PASS (16 accept/accept, 30 reject/reject, 2 purpose reject/reject, 0 gap) at default and -O1, 96 runs, 0 failures
- diagnostic: contract CU-047-JPG-ASK compiles clean at default and -O1

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: ask_spend/1 | clauses: 4

## karda

- command: `KARDA_BIN=<karda> python3 scripts/test/family/regen_karda_battery_logs.py CU-047-jpg-store-contracts-v3` (compile default and `-O 1`, pluc on every row)
- exit: 0 (compile default), 0 (compile -O1)
- mechanical state: FAITHFUL
- battery: r36-batteries/CU-047-jpg-store-contracts-v3.json — 75-row, 22 original accepts, 53 original rejects, 75 MATCH, 0 disclosed DIFFs
- A datum Constr 5 [I] matches the source reject and is the only off-wire datum row.

## pascard

- lane w3d3 (FAITHFUL, 2026-12-08): `pascard parse`, `check` and `compile` (default and -O1) exit 0. Battery r37-batteries/CU-047.json, run with scripts/test/pascard/run_battery.py and the pinned pluc: CLAIM-VERIFIED FAITHFUL, 75 rows (22 accepts, 53 rejects, e.g. rows acc-wou-owner-signs and acc-discount-two-payouts and acc-fee-exact accept, rows rej-wou-stranger-signs and rej-discount-wrong-tag and rej-fee-market-no-stake reject), default and -O1 agree on every row. Log: r37-batteries/CU-047.log.
- (retired form, superseded w3d3) command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- (retired form, superseded w3d3) exit: 0
- (retired form, superseded w3d3) mechanical state: parsed-clean
- (retired form, superseded w3d3) diagnostic: name: JpgStoreContractsV3 | params: [Context] | body: [case]
- (retired form, superseded w3d3) lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- (retired form, superseded w3d3) verdict battery pairs-3.json CU-047: BASE-vs-HEAD agree (pinned pluc, default and -O1, 13 contexts).

- (retired form, superseded w3d3) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-047.prefail value-proves the r22 form wrong at default and -O1 (1 accept-of-reject row: payout-less Buy accepted); the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (113:15), no artifact. R27 battery CU-047.json: CLAIM-VERIFIED RECORDED-GAP.

## R1 K3 provenance

- CU-047-jpg-store-contracts-v3.karda: combinator datum reference retargeted ListingDatumV1.ListingDatum -> ListingDatumV1.Listing (the module's declared tag-0 record; the stated guard reads only the declared owner field); karda check now exits 0 (was KARD-E2830 at line 61).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the adabasic, cabol, cardalog, karda blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.
