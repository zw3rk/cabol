# Verification — CU-214-reward-governance-votes

- date: 2026-09-29
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-214-reward-governance-votes/CU-214-reward-governance-votes.cabol | Contract: CU-214-REWARD-VOTES | Author: WAVE-CU-214-REWARD-GOVERNANCE-VOTES-CABOL

## pascard

- lane w3d3 (FAITHFUL, 2026-12-08): `pascard parse`, `check` and `compile --params r37-batteries/CU-214.params.json` (default and -O1) exit 0. Battery r37-batteries/CU-214.json, run with scripts/test/pascard/run_battery.py and the pinned pluc: CLAIM-VERIFIED FAITHFUL, 39 rows (17 accepts, 22 rejects, e.g. rows valid-reward-voter-voted and valid-recover-after-expiry and valid-recover-owner-at-script-credential accept, rows rej-reward-no-votes and rej-recover-lower-at-expiry and rej-recover-two-owner-outputs reject), default and -O1 agree on every row. Log: r37-batteries/CU-214.log.
- (retired form, superseded w3d3) command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- (retired form, superseded w3d3) exit: 0
- (retired form, superseded w3d3) mechanical state: parsed-clean
- (retired form, superseded w3d3) diagnostic: name: RewardGovernanceVotes | params: [Context] | body: [case]
- (retired form, superseded w3d3) lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- (retired form, superseded w3d3) verdict battery pairs-3.json CU-214: BASE-vs-HEAD agree (pinned pluc, default and -O1, 14 contexts).
- (retired form, superseded w3d3) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-214.prefail value-proves the pre-r27 form fail-open recoverExpired arm (no output-count or owner-output guards, one-tick fence class); located refusal, no artifact ships at default and -O1; the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (139:15), no artifact. R27 battery CU-214.json: CLAIM-VERIFIED RECORDED-GAP.

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact>` (battery CU-214, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 41-row dual-verdict battery PASS with the approved pluc (17 accept/accept, 24 reject/reject, 0 disclosed; Wave 3d-3 datum read from the spent output)

## karda

- command: `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed via `_build/install/default/bin/karda` (lane 90 r38, verified this session)
- exit: 1 (check), 1 (compile default), 1 (compile -O1)
- mechanical state: refused-located-gap
- diagnostic: KARD-E2905 line 166, column 5-line 166, column 35: unknown function `RewardVotesMapApprovesProposal`: calls apply a lambda defined in this artifact (KRD-06: no fallback to a global name)

## cardalog

- command: `dune exec cardalog -- check <artifact>` (re-gated at the L2A HEAD, residual-closure 2026-10-05)
- exit: 0
- mechanical state: accepted-locked-check (locked module surface, CLG-21; CLG-11 aggregates route-carried since the L2A landing; lowering remains accepted-pending-route per A6)
- manifest: entry reward_votes_spend/1, clauses 6, aggregates [count over tx_output/2 at 233:5]

## R1 L2A provenance

- CU-214-reward-governance-votes/CU-214-reward-governance-votes.clog: owner_pkh/1 declaration mode in -> out (the recover clause produces the deployed owner key and feeds the tx_output join; the in-mode spelling called a producer with a fresh variable — the located CLOG-E3009 class, masked until the L2A aggregate landing unblocked the count goal at line 229). Header provenance lines updated — the CLG-11 aggregate forms (count/2, sum/3) are route-carried on the locked check route since the L2A aggregate landing (residual-closure 2026-10-05); the stale pre-landing "pending-route" claims were corrected. Clause bodies unchanged. Route: `cardalog check` exit 0.
- LIMITATIONS.md: cardalog-section gap bullets updated — the CLG-11 aggregate (and locked-surface route) claims now record the route-carried status from the L2A landing; historical lane-uncertainty paragraphs left as written.
- VERIFICATION.md: cardalog section re-gated at the L2A HEAD (exit 0, manifest recorded); prior parse-rejected-route-prelock state superseded.

## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, R2 fix round): cabol LIMITATIONS bullet derived at the R2 fix round (the round-1 SS1 mesh missed this gated (a)-home bullet; review finding 2) — the "govActionId parameter is undeclared…" bullet now carries the appended R4-P2 terminal note: WS-EXPIRY/WS-OWNER-PKH named as the served external-configuration component (deployment deadline + the reward owner's payment key hash, live consumers at .cabol:267/:277; CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar, SUB-PARAM-1), govActionId named as the dead-consumer residual (undeclared; its only consumer is the gapped vote lookup — the recorded gaps, not the parameter channel). Zero artifact bytes (accepted row, goal §0.7); LIMITATIONS.md and this provenance line are the only changes in this unit.

## R4CL provenance

- 2026-10-13 (lane R4CL, census-class wave): cabol LIMITATIONS "Exactly-one-total-output…" bullet sharpened — the bullet's named missing probe (a total output-count) LANDED as the `count-tx-inputs` / `count-tx-outputs` CALL probes (list-traversal class; the list-length walk proper over txInfo.inputs/outputs, value-tested in test/test_call_cps.ml `test_r4cl_*`); the bullet now names the landed form and the row's remaining inexpressible forms (own-input-by-TxOutRef scan, Address construction from a bare pkh). Zero artifact bytes (accepted row, byte-frozen, goal §0.7); the artifact's fail-closed leg is unchanged. LIMITATIONS.md and this provenance line are the only changes in this unit.

## R4 R4MO provenance

Lane R4MO (map operations census class, 2026-10-13) appended a
`## R4-MO map-operations posture` section to this unit's LIMITATIONS.md
(no artifact bytes changed — accepted rows stay byte-frozen): the
per-bullet sharpening of the map-operations class posture against the
landed cabol keyed datum-map probes (`map-value-of-key`,
`map-contains-key`, `map-entry-count`, `data-as-integer`,
`data-as-bytestring`, src/cps/transform.ml) and the standing residuals
named per bullet (loop-bound map iteration; votes view). Value-level
evidence: the R4-MO block in test/test_call_cps.ml (13 tests, concrete V3
fixtures through the reference evaluator).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.
