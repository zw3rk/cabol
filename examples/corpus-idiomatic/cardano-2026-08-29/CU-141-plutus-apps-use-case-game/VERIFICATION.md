# Verification — CU-141-plutus-apps-use-case-game

- date: 2026-09-28
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol <exe> --unit CU-141-plutus-apps-use-case-game` (approved pluc)
- exit: 0
- mechanical state: 15-row wire battery PASS (3 accept/accept, 12 reject/reject, 0 disclosed), 30 runner rows at default and -O1, failures 0
- diagnostic: contract CU-141-GUESSING-GAME compiles clean at default and -O1

## pascard

- lane w3d3 (FAITHFUL, 2026-12-08): `pascard parse`, `check` and `compile` (default and -O1) exit 0. Battery r37-batteries/CU-141.json, run with scripts/test/pascard/run_battery.py and the pinned pluc: CLAIM-VERIFIED FAITHFUL, 17 rows (4 accepts, 13 rejects, e.g. rows valid-good-guess and valid-empty-guess accept, rows rej-wrong-guess and rej-datum-is-an-integer and rej-spending-datum-absent reject), default and -O1 agree on every row. Log: r37-batteries/CU-141.log.
- (retired form, superseded w3d3) command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- (retired form, superseded w3d3) exit: 0
- (retired form, superseded w3d3) mechanical state: parsed-clean
- (retired form, superseded w3d3) diagnostic: name: PlutusAppsUseCaseGame | params: [ctx] | body: [require-cardano; accept]
- (retired form, superseded w3d3) command: `dune exec pascard -- check <artifact>` (executed via _build/install/default/bin/pascard)
- (retired form, superseded w3d3) exit: 1
- (retired form, superseded w3d3) diagnostic: CU-141-plutus-apps-use-case-game.pascard:48:6: error: [PASC-EP-E005] unknown type 'Bytes': the locked surface knows PaymentKeyHash and PosixTime
- (retired form, superseded w3d3) `pascard compile` default and `pascard compile -O 1` exit 1, no artifact (same 48:6 diagnostic)
- (retired form, superseded w3d3) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-141.json re-verifies the refusal (CLAIM-VERIFIED RECORDED-GAP): parse exit 0, check and compile (default, -O1) exit 1 with the same located diagnostic, no artifact.

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact>` (battery CU-141, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 15-row dual-verdict battery PASS with the approved pluc (3 accept/accept, 12 reject/reject, 0 disclosed; Wave 3d-3)

## karda

- command: `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed via the frozen `karda_main.exe`
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- Wave 3d-3 continuation 2 battery: 14-row, 4 original accepts, 10 original rejects, 14 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-141-plutus-apps-use-case-game.log). Rows: 14 tested. Example accept row acc-guess-correct; example reject row rej-guess-wrong.
- (retired form, superseded w3d3c2) The prior located refusal gap is retired.

## cardalog

- command: `cardalog check <artifact>`; `cardalog compile <artifact> [-O 1]` (battery CU-141, default and -O1)
- exit: 0
- mechanical state: compiled at default and -O1; 12-row wire battery PASS with the approved pluc (3 accept/accept, 9 reject/reject, 0 disclosed)


## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): LIMITATIONS.md karda section only — 1 parameterization census bullet(s) sharpened in place (KRD-29 channel named; residual reason per bullet: identity values unsanctioned in source AND sidecar / non-integer Data awaiting a parameter-consuming form / integer class now served). Accepted-row protection (goal SS0.7): artifact bytes, coverage state, and all other sections untouched; route was not relied on (no artifact change).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## Lane 88 r26 provenance

- 2026-11-24 (lane 88 r26, review r23 B2): recorded gap. The r22 rewrite's reject-all (bare-bytes datum rejected at the tag-strict record cast, every source-shaped accept rejected including the correct-guess spend) is closed by refusal: a bare-bytes datum has no binding form on the locked surface. Artifact bytes CHANGED (the rewrite refuses; no artifact ships — the r22 accepted-row bytes are history). Header, LIMITATIONS.md pascard section, and coverage.jsonl row updated to recorded-gap with the live 48:6 refusal.
