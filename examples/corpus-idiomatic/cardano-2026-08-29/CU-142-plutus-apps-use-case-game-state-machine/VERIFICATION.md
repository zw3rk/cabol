# Verification — CU-142-plutus-apps-use-case-game-state-machine

- date: 2026-09-28
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-142-plutus-apps-use-case-game-state-machine/CU-142-plutus-apps-use-case-game-state-machine.cabol | Contract: CU-142-GAME-STATE-MACHINE | Author: W4-CU-0142-CABOL

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: PlutusAppsUseCaseGameStateMachine | params: [ctx] | body: [case]
- command: `dune exec pascard -- check <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 1
- diagnostic: CU-142-plutus-apps-use-case-game-state-machine.pascard:44:1: error: [PASC-EP-E008] the datum record holds values the legs cannot read
- `pascard compile` default and `pascard compile -O 1` exit 1, no artifact (same 44:1 diagnostic)
- lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-142.json re-verifies the refusal (CLAIM-VERIFIED RECORDED-GAP): parse exit 0, check and compile (default, -O1) exit 1 with the same located diagnostic, no artifact.

## adabasic

- command: `dune exec adabasic -- parse <artifact>` (executed via _build/install/default/bin/adabasic)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: contract: FamilyPlutusAppsGameStateMachine | target: PlutusV3 | validators: 1 | validator 1: Game (purpose: SPENDING, body items: 1)

## karda

- command: `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed via `_build/install/default/bin/karda` (lane 90 r38, verified this session)
- exit: 1 (check), 1 (compile default), 1 (compile -O1)
- mechanical state: refused-located-gap
- diagnostic: KARD-E2905 line 192, column 136-line 192, column 163: unknown function `StateMachineTransitionHolds`: calls apply a lambda defined in this artifact (KRD-06: no fallback to a global name)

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
