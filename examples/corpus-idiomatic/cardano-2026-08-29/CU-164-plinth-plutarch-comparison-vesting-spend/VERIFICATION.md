# Verification — CU-164-plinth-plutarch-comparison-vesting-spend

- date: 2026-09-23 (regenerated after W1 revise round 1)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact>` (battery CU-164, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 39-row dual-verdict battery PASS with the approved pluc (13 accept/accept, 26 reject/reject, 0 disclosed; Wave 3d-3)

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol <exe> --unit CU-164-plinth-plutarch-comparison-vesting-spend --levels default,O1` (approved pluc)
- exit: 0
- mechanical state: 30-row wire battery PASS (11 accept/accept, 19 reject/reject, 0 disclosed) at default and -O1 with dflt/O1 agreement
- diagnostic: contract CU-164-VESTING compiles clean at default and -O1

## cardalog

- command: `cardalog check <artifact>`; `cardalog compile <artifact> [-O 1]` (battery CU-164, default and -O1)
- exit: 0
- mechanical state: compiled at default and -O1; 30-row wire battery PASS with the approved pluc (11 accept/accept, 19 reject/reject, 0 disclosed)


## karda

- command: `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed via the frozen w3d3c2 karda exe
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- Wave 3d-3 battery: 30-row, 11 original accepts, 19 original rejects, 30 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-164-plinth-plutarch-comparison-vesting-spend.log). Rows: 30 tested. Example accept row second release; example reject row beneficiary output short.

## pascard

- lane w3d3 (FAITHFUL, 2026-12-08): `pascard parse`, `check` and `compile` (default and -O1) exit 0. Battery r37-batteries/CU-164.json, run with scripts/test/pascard/run_battery.py and the pinned pluc: CLAIM-VERIFIED FAITHFUL, 45 rows (16 accepts, 29 rejects, e.g. rows valid-mid-schedule-release and valid-second-release and valid-full-release-after-schedule accept, rows rej-declared-one-over and rej-beneficiary-output-one-short and rej-no-continuation and rej-non-beneficiary-signs reject), default and -O1 agree on every row. Log: r37-batteries/CU-164.log.
- (retired form, superseded w3d3) command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- (retired form, superseded w3d3) exit: 0
- (retired form, superseded w3d3) mechanical state: parsed-clean
- (retired form, superseded w3d3) diagnostic: name: PlinthPlutarchComparisonVestingSpend | params: [Context] | body: [require; require; accept]
- (retired form, superseded w3d3) lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- (retired form, superseded w3d3) verdict battery pairs-3.json CU-164: BASE-vs-HEAD agree (pinned pluc, default and -O1, 11 contexts).
- (retired form, superseded w3d3) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-164.prefail value-proves the pre-r27 form refusal: honest guard inexpressible; located E008 diagnostic, no artifact ships at default and -O1; the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (128:11), no artifact. R27 battery CU-164.json: CLAIM-VERIFIED RECORDED-GAP.

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the adabasic, cabol, cardalog, karda blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-164-plinth-plutarch-comparison-vesting-spend.abas: lane `w1-cu-0164-adabasic` -> `w1-cu-164-adabasic`; CU-164-plinth-plutarch-comparison-vesting-spend.karda: lane `w1-cu-0164-karda` -> `w1-cu-164-karda`); coverage.jsonl artifact_sha256 updated for the touched artifacts; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).
