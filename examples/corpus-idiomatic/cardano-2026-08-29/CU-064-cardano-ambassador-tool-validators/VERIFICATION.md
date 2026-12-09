# Verification — CU-064-cardano-ambassador-tool-validators

- date: 2026-09-29
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol <exe> --unit CU-064-cardano-ambassador-tool-validators --levels default,O1` (approved pluc, sidecar `--params`)
- exit: 0
- mechanical state: 32-row wire battery PASS (8 accept/accept, 24 reject/reject, 0 disclosed) at default and -O1
- diagnostic: contract CU-064-PROPOSAL-SPEND compiles clean at default and -O1

## pascard

- lane w3d3 (FAITHFUL, 2026-12-08): `pascard parse`, `check` and `compile` (default and -O1, with the oracleNft sidecar) exit 0. Battery r37-batteries/CU-064.json, run with scripts/test/pascard/run_battery.py and the pinned pluc: CLAIM-VERIFIED FAITHFUL, 43 rows (13 accepts, 30 rejects, e.g. rows acc-burn-proposal-token and acc-oracle-first-candidate-valid-second-bogus accept, rows rej-no-burn and rej-oracle-datum-hash and rej-minting-purpose reject), default and -O1 agree on every row. Log: r37-batteries/CU-064.log.
- (retired form, superseded w3d3) command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- (retired form, superseded w3d3) exit: 0
- (retired form, superseded w3d3) mechanical state: parsed-clean
- (retired form, superseded w3d3) diagnostic: name: CardanoAmbassadorToolValidators | params: [Context] | body: [accept]
- (retired form, superseded w3d3) lane l88 port (2026-11-13): `pascard check` exit 0 on the rewritten artifact.
- (retired form, superseded w3d3) verdict battery pairs-2.json CU-064-cardano-ambassador-tool-validators: BASE-vs-HEAD VERDICTS-AGREE at default and -O1 with the pinned pluc (9 contexts; verdict-2-20261113.txt).
- (retired form, superseded w3d3) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-064.prefail value-proves the r22 fail-open (accept row matches, 2 reject rows accept-of-reject at default and -O1); the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located `[PASC-EP-E008] unknown predicate 'ProposalTokenBurnt'`, no artifact. R27 battery CU-064.json: CLAIM-VERIFIED RECORDED-GAP.

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact> --params <sidecar>` (battery CU-064, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 32-row dual-verdict battery PASS with the approved pluc (8 accept/accept, 24 reject/reject, 0 disclosed; Wave 3d-3 open-world re-expression)

## karda

- command: `karda check <artifact>` and `karda compile <artifact> --params <sidecar>` (default and `-O 1`), executed with the frozen w3d3c2 karda executable
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- Wave 3d-3c2 battery: 35-row, 11 original accepts, 24 original rejects, 35 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-064-cardano-ambassador-tool-validators.log). Rows: 35 tested. Example accept row acc-burn-proposal-token; example reject row rej-no-burn. Every verdict was re-derived from spend.ak and utils.ak and agrees with an independent Python model of the handler on all 35 rows.
- (retired form, superseded w3d3c2) the former located refusal (KARD-E1013 unknown PlutusV3 entry) is gone.

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: proposal/1 | clauses: 0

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
