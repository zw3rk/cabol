# Verification — CU-112-opshin-example-vesting

- date: 2026-09-23 (regenerated after pilot revise round 1)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- RECORDED GAP (lane 99 r32 B5): the unit ships no artifact. `adabasic check`
  and `adabasic compile` (default and -O1) refuse with the ledger diagnostic
  ([ABAS-E2279] at the DIM line: the encoder tag 1441327542 has no checked
  lowering); no artifact is written.
- (r30-r31 PARTIAL record withdrawn: the tag-0 twin's parsed-clean state and
  battery evidence below are history, not current claims.)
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
- diagnostic: name: OpshinExampleVesting | params: [ctx] | body: [require-cardano; require-cardano; accept]
- lane l88 port (2026-11-13): `pascard check` exit 0 on the rewritten artifact.
- verdict battery pairs-2.json CU-112-opshin-example-vesting: BASE-vs-HEAD VERDICTS-AGREE at default and -O1 with the pinned pluc (12 contexts; verdict-2-20261113.txt).
- lane l88 r27 (PARTIAL, ADDENDUM 13(3)): r27 battery CU-112.json verifies the subset on the fetched pinned original (vesting.py): 8/8 rows match at default and -O1 (3 accepts + 5 rejects; closed bounds tick-exact, open b>=deadline agree, datum/purpose rejections agree). Disclosed difference, outside the battery: open lower bound deadline-1 accepted here (route +1 grain) and rejected by the source's tie-break (header + LIMITATIONS.md). SUPERSEDED by the r31 rebuild below (tag-0 artifact datum shape; off-tag row mis-scored).
- lane l88 r31 (PARTIAL, ADDENDUM 16, review r30 B1): r31 battery r31-batteries/CU-112.json verifies 10/10 rows at default and -O1 (4 accepts + 6 rejects), every row built in the original's wire shape (datum Constr 1441327542 [beneficiary, deadline]). Disclosure: off-tag datums accepted by the source (index reads) are rejected here (decided datum-shape strictness); the open-lower-bound deadline-1 corner is now pinned as row accept-open-corner-999. See unit header + LIMITATIONS.md pascard section (lane l88 r31).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the adabasic, cabol, cardalog, karda blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-112-opshin-example-vesting.abas: lane `pilot-cu-0112-adabasic` -> `pilot-cu-112-adabasic`; CU-112-opshin-example-vesting.cabol: lane `pilot-cu-0112-cabol` -> `pilot-cu-112-cabol`; CU-112-opshin-example-vesting.clog: lane `pilot-cu-0112-cardalog` -> `pilot-cu-112-cardalog`; CU-112-opshin-example-vesting.karda: lane `pilot-cu-0112-karda` -> `pilot-cu-112-karda`; CU-112-opshin-example-vesting.pascard: lane `pilot-cu-0112-pascard` -> `pilot-cu-112-pascard`); coverage.jsonl artifact_sha256 updated for the touched artifacts; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).
