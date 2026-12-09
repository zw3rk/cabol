# Verification — CU-124-plinth-faucet-validator

- date: 2026-09-27
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol _build/default/src/cabol.exe --unit CU-124-plinth-faucet-validator` (compiles with `--params` from the unit sidecar; approved pluc)
- exit: 0
- mechanical state: 36-row wire battery PASS (10 accept/accept, 26 reject/reject, 0 disclosed) at default and -O1, `failures: 0`
- diagnostic: contract CU-124-PLINTH-FAUCET-VALIDATOR compiles clean at default and -O1 with the params sidecar applied

## pascard

- lane w3d3 (FAITHFUL, 2026-12-08): `pascard parse`, `check` and `compile` (default and -O1, with --params r37-batteries/CU-124.params.json) exit 0. Battery r37-batteries/CU-124.json, run with scripts/test/pascard/run_battery.py and the pinned pluc: CLAIM-VERIFIED FAITHFUL, 37 rows (12 accepts, 25 rejects, e.g. rows acc-withdraw-honest and acc-withdraw-everything accept, rows rej-remaining-short and rej-no-continuing-output reject), default and -O1 agree on every row. Log: r37-batteries/CU-124.log.
- (retired form, superseded w3d3) command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- (retired form, superseded w3d3) exit: 0
- (retired form, superseded w3d3) mechanical state: parsed-clean
- (retired form, superseded w3d3) diagnostic: name: PlinthFaucetValidator | params: [Context] | body: [accept]
- (retired form, superseded w3d3) lane l88 port (2026-11-13): `pascard check` exit 0 on the rewritten artifact.
- (retired form, superseded w3d3) verdict battery pairs-2.json CU-124-plinth-faucet-validator: BASE-vs-HEAD VERDICTS-AGREE at default and -O1 with the pinned pluc (9 contexts; verdict-2-20261113.txt).
- (retired form, superseded w3d3) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-124.prefail value-proves the pre-r27 form fail-open (bare accept admits token-less/no-return/datum-changing drips the source rejects); located refusal, no artifact ships at default and -O1; the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (117:11), no artifact. R27 battery CU-124.json: CLAIM-VERIFIED RECORDED-GAP.

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact> --params <sidecar>` (battery CU-124, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 36-row wire battery PASS with the approved pluc (10 accept/accept, 26 reject/reject, 0 disclosed; Wave 3d-3 re-expression)

## karda

- command: `karda check <artifact>` and `karda compile <artifact> --params <sidecar>` (default and `-O 1`), executed via the frozen `karda_main.exe`
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- Wave 3d-3 continuation 2 battery: 37-row, 12 original accepts, 25 original rejects, 37 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-124-plinth-faucet-validator.log). Rows: 37 tested. Example accept row acc-withdraw-honest; example reject row rej-remaining-short.
- (retired form, superseded w3d3c2) The prior located refusal was KARD-E2905 on `FaucetPaysWithdrawalAmount`; that guard is gone.

## cardalog

- command: `cardalog check <artifact>`; `cardalog compile <artifact> [-O 1] --params <sidecar>` (battery CU-124, default and -O1)
- exit: 0
- mechanical state: compiled at default and -O1; 30-row wire battery PASS with the approved pluc (9 accept/accept, 21 reject/reject, 0 disclosed)


## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("WS-OWN-HASH is the CBL-30(3) disclosed placeholder for the script's ow...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): LIMITATIONS.md karda section only — 2 parameterization census bullet(s) sharpened in place (KRD-29 channel named; residual reason per bullet: identity values unsanctioned in source AND sidecar / non-integer Data awaiting a parameter-consuming form / integer class now served). Accepted-row protection (goal SS0.7): artifact bytes, coverage state, and all other sections untouched; route was not relied on (no artifact change).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.
