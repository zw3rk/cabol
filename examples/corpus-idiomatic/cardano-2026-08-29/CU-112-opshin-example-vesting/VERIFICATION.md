# Verification — CU-112-opshin-example-vesting

- date: 2026-09-23 (regenerated after pilot revise round 1)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `dune exec adabasic -- parse <artifact>` (executed via _build/install/default/bin/adabasic)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: contract: FamilyOpshinVesting | target: PlutusV3 | validators: 1 | validator 1: Claim (purpose: SPENDING, body items: 4)

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-112-opshin-example-vesting/CU-112-opshin-example-vesting.cabol | Contract: CU-112-VESTING | Author: PILOT-CU-0112-CABOL

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: vesting_claim/1 | clauses: 1

## karda

- command: `karda compile <artifact> -o <artifact>.uplc` (executed via _build/install/default/bin/karda) and
  `karda compile <artifact> -O 1 -o <artifact>.o1.uplc`
- exit: 0 at default and -O 1
- mechanical state: parsed-clean
- diagnostic: stamp=[RESIDUAL-SC] ok (warnings: BE-UPLC-STRUCT-W informational only)
- lane 90 r36: full 14-row original-wire battery run through the pinned pluc at both levels (spec.json +
  verdict.md in T/l90-karda/r36/CU-112-opshin-example-vesting/): 10 source-matching rows hold plus the 4
  specified disclosed corners; no undisclosed path remains.
- lane 90 r39 (review r38 N9, ADDENDUM 16): artifact rewritten to the positional route (no tag/arity check, vesting.py:35). r39 battery: 50 rows, 29 original accepts, 21 original rejects, 45 MATCH + 5 disclosed DIFFs, 0 ledger-reachable wrong-accepts at both levels.
- lane 90 r37 (review r36 B4): record corrected — the source's positional cast accepts any datum tag (vesting.py:35), so the 3 other-tag spends are disclosed DIFFs, and the open-lower-at-deadline-1 row is a source-reject the artifact accepts (ledger-unreachable disclosed wrong-accept). r37 battery carries the ORIGINAL's verdict in `expect`: 17 rows, 9 original accepts, 8 original rejects, 13 MATCH + 3 disclosed DIFFs + 1 disclosed wrong-accept, 0 ledger-reachable wrong-accepts at both levels.
- lane 90 r39 (review r38 N9, ADDENDUM 16): artifact rewritten to the positional route (no tag/arity check, vesting.py:35). r39 battery carries the ORIGINAL's verdict in `expect`: 50 rows, 29 original accepts, 21 original rejects, 45 MATCH + 5 disclosed DIFFs (2 unreachable one-tick wrong-accepts, 3 degenerate +inf-lower fail-closed), 0 ledger-reachable wrong-accepts at both levels.
## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: OpshinExampleVesting | params: [Context] | body: [require; require; accept]
- lane l88 port (2026-11-13): `pascard check` exit 0 on the rewritten artifact.
- verdict battery pairs-2.json CU-112-opshin-example-vesting: BASE-vs-HEAD VERDICTS-AGREE at default and -O1 with the pinned pluc (12 contexts; verdict-2-20261113.txt).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the adabasic, cabol, cardalog, karda blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-112-opshin-example-vesting.abas: lane `pilot-cu-0112-adabasic` -> `pilot-cu-112-adabasic`; CU-112-opshin-example-vesting.cabol: lane `pilot-cu-0112-cabol` -> `pilot-cu-112-cabol`; CU-112-opshin-example-vesting.clog: lane `pilot-cu-0112-cardalog` -> `pilot-cu-112-cardalog`; CU-112-opshin-example-vesting.karda: lane `pilot-cu-0112-karda` -> `pilot-cu-112-karda`; CU-112-opshin-example-vesting.pascard: lane `pilot-cu-0112-pascard` -> `pilot-cu-112-pascard`); coverage.jsonl artifact_sha256 updated for the touched artifacts; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).
