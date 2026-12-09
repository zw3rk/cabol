# Verification — CU-081-cardano-ctf-aiken-challenges

- date: 2026-09-30
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol _build/default/src/cabol.exe --unit CU-081-cardano-ctf-aiken-challenges` (approved pluc, `--params` from the sidecar)
- exit: 0
- mechanical state: 74-row wire battery PASS at default and -O1 (148 results, 0 failures, 0 disclosed gaps)
- diagnostic: contract CU-081-CTF-BANK compiles clean at default and -O1

## pascard

- lane w3d3 (FAITHFUL, 2026-12-08): `pascard parse`, `check` and `compile` (default and -O1, with --params r37-batteries/CU-081.params.json) exit 0. Battery r37-batteries/CU-081.json, run with scripts/test/pascard/run_battery.py and the pinned pluc: CLAIM-VERIFIED FAITHFUL, 60 rows (14 accepts, 46 rejects, e.g. rows acc-deposit-existing-account and acc-open-account-deposit accept, rows rej-withdraw-below-zero and rej-two-bank-outputs reject), default and -O1 agree on every row. Log: r37-batteries/CU-081.log.
- (retired form, superseded w3d3) command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- (retired form, superseded w3d3) exit: 0
- (retired form, superseded w3d3) mechanical state: parsed-clean (controller re-gate 2026-09-30)
- (retired form, superseded w3d3) diagnostic: name: CardanoCtfBank | params: [Context] | body: [accept]
- (retired form, superseded w3d3) controller r1 gate note (corrected 2026-09-30 after the W7 r1 review of CU-133 pascard flagged the stale wording): this artifact's A1 header passed the r1 gate AS AUTHORED — no key-block move was performed on this file (an earlier version of this note wrongly claimed one).
- (retired form, superseded w3d3) lane l88 port (2026-11-13): `pascard check` exit 0 on the rewritten artifact.
- (retired form, superseded w3d3) verdict battery pairs-2.json CU-081-cardano-ctf-aiken-challenges: BASE-vs-HEAD VERDICTS-AGREE at default and -O1 with the pinned pluc (9 contexts; verdict-2-20261113.txt).
- (retired form, superseded w3d3) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-081.prefail value-proves the r22 form wrong at default and -O1 (2 accept-of-reject rows: drained-bank and empty-transaction spends accepted); the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (84:11), no artifact. R27 battery CU-081.json: CLAIM-VERIFIED RECORDED-GAP.

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact> --params <sidecar>` (battery CU-081, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 74-row dual-verdict battery PASS with the approved pluc (23 accept/accept, 51 reject/reject, 0 disclosed; Wave 3d-3)

## karda

- command: `karda check <artifact>` and `karda compile <artifact> --params <sidecar>` (default and `-O 1`), executed via the refrozen Wave 3d-3 compiler
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- Wave 3d-3 battery: 60-row, 14 original accepts, 46 original rejects, 60 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-081-cardano-ctf-aiken-challenges.log). Rows: 60 tested. Example accept row acc-deposit-existing-account; example reject row rej-three-account-inputs.

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: ok (Spending, 7 predicate(s)) (w3d3 pass 3, open-world re-expression; battery CU-081-cardano-ctf-aiken-challenges_battery.py PASS 68 rows at default and -O1)

## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("config_policy_id validator parameter (bank.ak:14) has no locked constr...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape / dead-consumer / machinery); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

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
