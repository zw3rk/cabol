# Verification — CU-097-mesh-swap

- date: 2026-09-26 (W2 authoring gate)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact>` (battery CU-097, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 30-row dual-verdict battery PASS with the approved pluc (11 accept/accept, 19 reject/reject, 0 disclosed; Wave 3d-3 open-world re-expression)

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol <exe> --unit CU-097-mesh-swap` (approved pluc)
- exit: 0
- mechanical state: 30-row wire battery PASS (11 accept/accept, 19 reject/reject, 0 disclosed), 60 runner rows at default and -O1, failures 0
- diagnostic: contract CU-097-MESH-SWAP compiles clean at default and -O1

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: swap/1 | clauses: 6

## karda

- command: `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed via the refrozen Wave 3d-3 continuation 2 compiler
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- Wave 3d-3 battery: 46-row, 14 original accepts, 32 original rejects, 46 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-097-mesh-swap.log). Rows: 46 tested. Example accept row acc-swap-paid-in-two-outputs; example reject row rej-swap-receive-names-descending.

## pascard

- lane w3d3 (FAITHFUL, 2026-12-08): `pascard parse`, `check` and `compile` (default and -O1) exit 0. Battery r37-batteries/CU-097.json, run with scripts/test/pascard/run_battery.py and the pinned pluc: CLAIM-VERIFIED FAITHFUL, 46 rows (14 accepts, 32 rejects, e.g. rows acc-swap-exact and acc-cancel-initiator-signed accept, rows rej-swap-unpaid and rej-swap-double-script-input reject), default and -O1 agree on every row. Log: r37-batteries/CU-097.log.
- (retired form, superseded w3d3) command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- (retired form, superseded w3d3) exit: 0
- (retired form, superseded w3d3) mechanical state: parsed-clean
- (retired form, superseded w3d3) diagnostic: name: MeshSwap | params: [Context] | body: [case]
- (retired form, superseded w3d3) lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- (retired form, superseded w3d3) verdict battery pairs-4.json CU-097: BASE-vs-HEAD agree (pinned pluc, default and -O1, 16 contexts).
- (retired form, superseded w3d3) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-097.prefail value-proves the r22 form wrong at default and -O1 (2 accept-of-reject rows: lovelace-only floor and double-swap accepted); the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (107:15), no artifact. R27 battery CU-097.json: CLAIM-VERIFIED RECORDED-GAP.

## R1 K4 provenance

- 2026-10-07 (lane K4, residual-closure R1): no artifact change — correct posture. The Cancel guard's datum key `initiator` is outside the installed SwapDatumV1 declared set (the mined CU-056 12-field shape; the mesh shape is recorded only as an alternate with no field list pinned); no declared field can carry the signer-key slot, so the row is recorded-gap: KRD-06's located refusal stands, LIMITATIONS.md karda section sharpened with the blocking form and the unblocking controller decision.

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the adabasic, cabol, cardalog, karda blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.
