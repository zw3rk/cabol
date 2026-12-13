# Verification — CU-229-scalus-merkle-patricia-forestry

- date: 2026-09-29
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

Run `scripts/test/test_cabol_cir_parity.py --section corpus --unit CU-229-scalus-merkle-patricia-forestry --require-batteries --require-lowered` with Python 3.
The runner passes the committed empty-tree parameter file to both
backends. The 26 cases at each level include empty-proof checks for all
five operations, non-empty proofs against the wrong root, malformed
arguments and a minting context. The operation expectations follow
`MerklePatriciaForestry.scala` lines 46–104 and 201–208.

Run `python3 scripts/test/test_cir_forestry.py` for a second deployment.
It uses the two-leaf root and Fork witness from `acc-fork-two-leaf` in
`corpus-idiomatic/cardano-2026-08-29/r37-batteries/CU-229.json`.
Both routes must accept membership, deletion and update and reject
wrong keys, changed values, bad skips and missing proofs. They must
also reject insertion and non-membership for the present key. These
17 cases per level are separate from the empty-tree battery. Neither
deployment exposes the returned state root.

## pascard

- command: `pascard parse <artifact>`, `pascard check <artifact>`, `pascard compile <artifact>` and `pascard compile -O 1 <artifact>` (executed via _build/default/src/pascard/pascard_main.exe, lane w4c)
- exit: 0 (parse), 0 (check), 0 (compile default), 0 (compile -O1)
- mechanical state: parsed-clean, artifacts shipped at both levels
- diagnostic: name: ScalusMerklePatriciaForestry
- lane w4c (2026-12-11): FAITHFUL. Value battery r37-batteries/CU.json: 16 rows (6 accepts, 10 rejects) match the pinned source verdicts at default and -O1 through the pinned pluc (rows acc-empty-proof, acc-fork-two-leaf, acc-leaf-step, acc-branch-step, acc-two-step-branch-fork, acc-deep-skip-fork, rej-wrong-root, rej-wrong-value, rej-fork-nibble-collision, rej-branch-neighbors-tampered, rej-leaf-value-tampered, rej-skip-tampered, rej-truncated-proof, rej-malformed-redeemer, rej-non-spending-purpose, rej-empty-proof-wrong-root); runner reports RESULT: CLAIM-VERIFIED FAITHFUL.
- superseded: the retired locked-surface refusal record is history; the live claim rests on r37-batteries/CU.json above.

## adabasic

- command: `_build/install/default/bin/adabasic compile <artifact>` (default and -O1)
- exit: 1
- mechanical state: refused (RECORDED-GAP, no artifact)
- diagnostic: CU-229-scalus-merkle-patricia-forestry.abas:21:5: error: [ABAS-E2107]

## karda

- command: `dune exec karda -- check <artifact>` (executed via _build/install/default/bin/karda)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: KARD-E2832 line 1, column 1-line 1, column 1: the locked module form applies a purpose combinator (KRD-03): name:PlutusV3.spendingValidator[Module.Type; policy]; or name:PlutusV3.rewardingValidator[Module.Type; policy]; or name:PlutusV3.mintingValidator[Module.Type; policy]; or name:PlutusV3.certifyingValidator[Module.Type; policy]; or name:PlutusV3.votingValidator[Module.Type; policy]; or name:PlutusV3.proposingValidator[Module.Type; policy]; or name:PlutusV3.validator[policy]; or name:PlutusV3.anyValidator[policy]; — this artifact applies none

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: forestry_verify/1 | clauses: 0

## R1 K1 provenance

- 2026-10-07 (lane K1, branch family/k1-res01): karda route re-run on this
  unit's artifact — the `KARD-E2832` refusal is confirmed and recorded as the
  row's terminal state (recorded-gap; artifact bytes unchanged). The karda
  residual note is sharpened in LIMITATIONS.md under
  "karda — R1 K1 residual disposition".

## R4BS provenance

- 2026-10-13 (lane R4BS, residual-closure R4 census-class wave, branch family/r4bs-res01): karda LIMITATIONS bullet(s) sharpened — appended the R4BS terminal note naming the landed karda byte views (bytes[`len/at/slice/concat/int], KRD-34 proposal) and/or the stale cabol FUNCTION-catalogue citations (SLICE-BYTES/APPEND-BYTES landed 2026-06-15, cd0eadb06), each bullet keeping its remaining blocking classes; artifact bytes untouched (accepted rows byte-frozen, recorded-gap rows stay refused at their hosts, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## R4 register numbering provenance

- 2026-10-13: draft register ids of the R4 census wave replaced by the final ids (lane of each line decided by git blame): KRD-30 → KRD-34.
