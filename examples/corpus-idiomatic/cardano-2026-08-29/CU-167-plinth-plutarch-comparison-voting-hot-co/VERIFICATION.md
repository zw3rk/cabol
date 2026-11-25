# Verification — CU-167-plinth-plutarch-comparison-voting-hot-co

- date: 2026-09-29
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-167-plinth-plutarch-comparison-voting-hot-co/CU-167-plinth-plutarch-comparison-voting-hot-co.cabol | Contract: CU-167-VOTING | Author: W5-CU-0167-CABOL

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: PlinthPlutarchComparisonVotingHotCo | params: [Context] | body: [require; accept]
- controller r1 gate fix (2026-09-29): 2026-09-29 r1 gate: controller header-layout fix — unwrapped the wrapped purpose value onto one line; normalized the lane id to zero-padded form; pins unchanged (verified from the fixed header); purpose continuation joined (pascard plain-indent variant)
- lane l88 port (2026-11-13): `pascard check` exit 0 on the rewritten artifact.
- verdict battery pairs-2d.json CU-167-plinth-plutarch-comparison-voting-hot-co: BASE-vs-HEAD VERDICTS-AGREE at default and -O1 with the pinned pluc (11 contexts; verdict-2d-20261113.txt).
- lane l88 r32 (PARTIAL, ADDENDUM 16, review r31 B1): rewritten artifact — `pascard check` exit 0; `pascard compile` (default and -O1) exit 0 with sidecar r32-batteries/CU-167.params.json, artifacts to /tmp. Battery r32-batteries/CU-167.json: 9 rows (incl. 1 FC two-inputs-1-and-5). The r27 refusal and vacuity history stays recorded below (superseded).
- lane l88 r27 (RECORDED GAP, ADDENDUM 13(3), superseded r32): r27 battery CU-167.prefail value-proves the pre-r27 form refusal: honest guard inexpressible; located E008 diagnostic, no artifact ships at default and -O1; the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (123:11), no artifact. R27 battery CU-167.json: CLAIM-VERIFIED RECORDED-GAP.

## adabasic

- command: `dune exec adabasic -- parse <artifact>` (executed via _build/install/default/bin/adabasic)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: contract: FamilyHotCommitteeVoting | target: PlutusV3 | validators: 1 | validator 1: Voting (purpose: SPENDING, body items: 1)
- controller r1 gate fix (2026-09-29): 2026-09-29 r1 gate: controller header-layout fix — unwrapped the wrapped purpose value onto one line; normalized the lane id to zero-padded form; pins unchanged (verified from the fixed header)

## karda

- command: `dune exec karda -- check <artifact>` (executed via _build/install/default/bin/karda)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: KARD-E2832 line 1, column 1-line 1, column 1: the locked module form applies a purpose combinator (KRD-03): name:PlutusV3.spendingValidator[Module.Type; policy]; or name:PlutusV3.rewardingValidator[Module.Type; policy]; or name:PlutusV3.mintingValidator[Module.Type; policy]; or name:PlutusV3.certifyingValidator[Module.Type; policy]; or name:PlutusV3.votingValidator[Module.Type; policy]; or name:PlutusV3.proposingValidator[Module.Type; policy]; or name:PlutusV3.validator[policy]; or name:PlutusV3.anyValidator[policy]; — this artifact applies none

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: hot_committee_vote/1 | clauses: 0
- controller r1 gate fix (2026-09-29): 2026-09-29 r1 gate: controller header-layout fix — unwrapped the wrapped purpose value onto one line; normalized the lane id to zero-padded form; pins unchanged (verified from the fixed header)

## R1 K1 provenance

- 2026-10-07 (lane K1, branch family/k1-res01): karda route re-run on this
  unit's artifact — the `KARD-E2832` refusal is confirmed and recorded as the
  row's terminal state (recorded-gap; artifact bytes unchanged). The karda
  residual note is sharpened in LIMITATIONS.md under
  "karda — R1 K1 residual disposition".

## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("csData/tnData (Voting.hs 90) are applied-validator parameters with no ...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape / dead-consumer / machinery); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): karda route re-run on this unit's artifact — exit 1 (KARD-E2832 at the module span (this artifact applies none)); refusal confirmed as the row's terminal state (recorded-gap; artifact bytes unchanged). LIMITATIONS.md gained the 'karda — R4-P2 R4P2K residual disposition' section (note refreshed with the R4-P2 parameterization finding: why the landed KRD-29 params channel does not flip this row). No artifact, ledger, or sibling-language file was touched.

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.
