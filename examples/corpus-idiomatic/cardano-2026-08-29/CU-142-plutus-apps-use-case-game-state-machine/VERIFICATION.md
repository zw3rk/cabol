# Verification — CU-142-plutus-apps-use-case-game-state-machine

- date: 2026-09-28
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol _build/default/src/cabol.exe --unit CU-142-plutus-apps-use-case-game-state-machine --compile-timeout 1200` (approved pluc, `--params` sidecar CU-142-...params.json)
- exit: 0
- mechanical state: 67-row wire battery PASS (26 accept/accept, 41 reject/reject, 0 disclosed) at default and -O1, `rows: 134 failures: 0`
- diagnostic: contract CU-142-GAME-STATE-MACHINE compiles clean at default and -O1

## pascard

- lane w3d3 (FAITHFUL, 2026-12-09): `pascard parse`, `check` and `compile` (default and -O1, with --params r37-batteries/CU-142.params.json) exit 0. Battery r37-batteries/CU-142.json, run with scripts/test/pascard/run_battery.py and the pinned pluc: CLAIM-VERIFIED FAITHFUL, 67 rows (26 accepts, 41 rejects, e.g. rows acc-mint-token-relock, acc-guess-take-3M, acc-guess-finished-no-continuation and acc-forward-input-at-validator accept, rows rej-mint-token-nothing-minted, rej-guess-wrong-word, rej-guess-finished-asset-remains and rej-forward-no-input-at-validator reject), default and -O1 verdicts agree with the source verdict on every row, zero MISMATCH.
- (retired form, superseded w3d3) command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- (retired form, superseded w3d3) exit: 0
- (retired form, superseded w3d3) mechanical state: parsed-clean
- (retired form, superseded w3d3) diagnostic: name: PlutusAppsUseCaseGameStateMachine | params: [ctx] | body: [case]
- (retired form, superseded w3d3) command: `dune exec pascard -- check <artifact>` (executed via _build/install/default/bin/pascard)
- (retired form, superseded w3d3) exit: 1
- (retired form, superseded w3d3) diagnostic: CU-142-plutus-apps-use-case-game-state-machine.pascard:44:1: error: [PASC-EP-E008] the datum record holds values the legs cannot read
- (retired form, superseded w3d3) `pascard compile` default and `pascard compile -O 1` exit 1, no artifact (same 44:1 diagnostic)
- (retired form, superseded w3d3) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-142.json re-verifies the refusal (CLAIM-VERIFIED RECORDED-GAP): parse exit 0, check and compile (default, -O1) exit 1 with the same located diagnostic, no artifact.

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O 1] <artifact> --params <sidecar>` (battery CU-142, default and -O1)
- exit: 0
- mechanical state: 67-row wire battery PASS with the approved pluc at default and -O1 (26 accept/accept, 41 reject/reject, 0 disclosed)

## karda

- command: `karda check` and `karda compile` (default and `-O 1`) via `KARDA_BIN`, with `--params` `r36-batteries/CU-142-plutus-apps-use-case-game-state-machine.params.json` (`vhash` = 5c*28)
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- mechanical state: FAITHFUL
- battery: `r36-batteries/CU-142-plutus-apps-use-case-game-state-machine.log` (regen_karda_battery_logs.py). 69-row original-shaped battery, 27 original accepts, 42 original rejects, 69 MATCH, 0 disclosed DIFF, default and -O1 agree.
- diagnostic: clean check; compile warnings are backend structural notes, not errors

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: game_state_machine_spend/1 | clauses: 6

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): LIMITATIONS.md karda section only — 1 parameterization census bullet(s) sharpened in place (KRD-29 channel named; residual reason per bullet: identity values unsanctioned in source AND sidecar / non-integer Data awaiting a parameter-consuming form / integer class now served). Accepted-row protection (goal SS0.7): artifact bytes, coverage state, and all other sections untouched; route was not relied on (no artifact change).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-142-plutus-apps-use-case-game-state-machine.clog: purpose `minting+spending` -> `minting/spending`); coverage.jsonl artifact_sha256 updated for the touched artifact; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).

## Lane 88 r26 provenance

- 2026-11-24 (lane 88 r26, review r23 B2): recorded gap. The r22 defect pair — reject-all on ledger shapes (variant datum rejected at the tag/arity gate) plus the fail-open bare-accept MintToken arm — is closed by refusal: the GameState variant has no record spelling. Artifact bytes CHANGED (the rewrite refuses; no artifact ships — the r22 accepted-row bytes are history). Header, LIMITATIONS.md pascard section, and coverage.jsonl row updated to recorded-gap with the live 44:1 refusal.
