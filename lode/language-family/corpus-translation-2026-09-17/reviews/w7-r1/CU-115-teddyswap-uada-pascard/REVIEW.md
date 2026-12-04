# REVIEW — CU-115-teddyswap-uada x pascard (W7 round 1)

**Verdict: ACCEPT** (a6_confirmed: true; parsed-clean route-register artifact — plain
accept, not accepted-pending-route, since the route parses it and every form used is
authority-sanctioned)

- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution direction after the Kimi allowance was exhausted (CLAUDE.md). Date of
  review: 2026-09-30 (session date 2026-10-02). Campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. W7 review round 1 (campaign plan T-21).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-115-teddyswap-uada/CU-115-teddyswap-uada.pascard`
  (122 lines), sha256 `b17265dfb00fe05ab30405dfaa3602c142f32e9bba7959aedb18ea7f11b8b02c`
  — verified by me, matches the ask and coverage.jsonl.
- **Source of record:** `uada/onchain/uada.py` @ `teddy-swap/uada-contracts`
  `b961f5e9b2516d8aff3956af0bdb610c6e33a5a8`, read in full (216 lines); sha256
  `2045e5ea34cd48842308f7c4b1b4cd5a729a32d88f5ef0035a9ad2189ed8791a` — verified by me,
  matches the ask. Sibling `uada/onchain/util.py` read in full (helper verification);
  `build/uada/blueprint.json` read (provenance-grounding verification).

## Checks run (all executed this session, read-only)

1. `shasum -a 256` on the artifact and the pinned source — both match the ask's
   expected values exactly (outputs above / in SHA256SUMS).
2. **Parse gate reproduced** from `/Users/angerman/Projects/zw3rk/cabol`:
   `_build/install/default/bin/pascard parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-115-teddyswap-uada/CU-115-teddyswap-uada.pascard`
   → output `name: TeddySwapUada` / `params: [Context]` / `body: [case]`, **exit 0**.
   Matches VERIFICATION.md's pascard entry (exit 0, parsed-clean, first diagnostic
   `name: TeddySwapUada`) and coverage.jsonl's row verbatim.
3. Source `uada.py` read in full; every uada.py line citation in the artifact header and
   LIMITATIONS checked: :7 CONSTR_ID=1 ✓, :14 CONSTR_ID=2 ✓, :34 redeemer union ✓,
   :37-67 lovelace sums ✓, :70-80 check_withdrawal_invoked ✓, :83-96 compute_fee ✓,
   :99-116 treasury payout ✓, :110 1_000_000 threshold ✓, :119-215 validator ✓,
   :138-145 minting arm ✓, :147-162 spending arm ✓, :163-213 rewarding arm ✓,
   :184-189 auth-NFT check ✓, :190-193 resolve_datum_unsafe ✓, :19-31 UAdaFeeParams ✓,
   :214-215 final assert False ✓. **All accurate.**
4. `build/uada/blueprint.json` (pinned checkout) extracted with python3 json:
   `validators[0].datum.purpose == "spend"`; datum anyOf = UAdaStakingPosition index 1
   (bytes policy_id, bytes token_name) + Nothing index 6; redeemer anyOf indices
   1 (Withdraw, one int field) / 6 (Nothing) / 2 (ContractInteraction, two int fields);
   `parameters[0]` = parameter_auth_nft_policy_id, purpose "spend". **Every
   blueprint-grounding claim in the header, SOURCE.md and LIMITATIONS verifies** —
   including the "lane uncertainties" disclosure that Nothing's CONSTR_ID=6 comes from
   the blueprint, not the pinned .py (the .py imports Nothing from opshin.prelude).
5. `util.py` read in full: `UAdaStakingPosition` (util.py:36-46, CONSTR_ID=1, fields
   policy_id: PolicyId, token_name: TokenName — matches the header's datum-ABI claim);
   `token_present_in_output` and `check_mint_exactly_n_with_name` semantics match the
   header's descriptions (value lookup `> 0`; mint == n with len==1). Two line-range
   citations are wrong — see findings.
6. Style authorities read: `sections/pascard.md` (all PAS-01..PAS-21),
   `test/family/locked_fc01/family_vesting_claim.pascard` (locked register),
   FC00/FC04/FC05/FC06/FC07 pascard examples read in full, REVIEW-RUBRIC.md,
   `PHASE8-DESIGN-ACTIONS.html` grepped for pascard rulings (nothing contradicting
   the route register / PAS-17 shells).
7. Precedents verified: CU-084/CU-104/CU-110 pascard artifacts read (headers + bodies);
   CU-110 read in full — it is the exact structural precedent (PAS-17 shell 2,
   three-arm `case Context.Redeemer`, bare accept per branch, same PAS-19(c) posture
   wording, no datum record per the CU-016 convention). review-log.jsonl (read-only)
   confirms **all four cited precedents ACCEPT**: CU-084 (pilot-r1, a6 true), CU-016
   (w3-r1, a6 true), CU-104 (w3-r1, a6 true), CU-110 (w4-r1, a6 true). CU-115 has no
   review-log row yet (correct — this is r1).
8. Lane-id convention survey: accepted wave artifacts carry `w3-cu-0016-pascard`,
   `w3-cu-0104-pascard`, `w4-cu-0110-pascard` (pilot: `pilot-cu-NNNN-pascard`) — the
   artifact's `w7-cu-0115-pascard` matches the accepted wave convention and
   coverage.jsonl.
9. coverage.jsonl CU-115 pascard row (read-only): artifact sha, lane, parse_exit 0,
   parse_state parsed-clean, diagnostic `name: TeddySwapUada`, state
   authored-pending-review, reviewer queued — all consistent with what I observed.
10. Corpus code never executed; only JSON parsed with python3 json and files read.

## Class scoring

### 1. Fidelity — PASS
The source validator is tri-purpose by dispatch (Minting :138-145 / Spending+datum+Withdraw
:147-162 / Rewarding+ContractInteraction :163-213 / else assert False :214-215). One
program per file and one purpose clause (PAS-01/PAS-17) force a single-purpose artifact;
the ask rules this judging the recording, not the gap. The recording is exemplary:
- Subject selection (spending) is grounded in the pinned checkout's own build module —
  I verified `validators[0]` datum purpose "spend" and the parameter purpose "spend" in
  `build/uada/blueprint.json`. The dropped minting leg and the unspellable rewarding leg
  (PAS-15(13) — `rewarding` is not an exercisable purpose on this surface, style guide
  :367) are both disclosed in header (lines 18-35) and LIMITATIONS (lines 27-28), with
  the rewarding core itemized line-by-line (LIMITATIONS line 35). Purpose preserved, not
  swapped.
- Structural counterparts: `purpose spending` ↔ isinstance(purpose, Spending); the
  exhaustive three-arm case with no default ↔ "an undeclared redeemer matches no arm and
  rejects, the structural counterpart of the final assert False (:214-215)" — a correct
  reading of this surface's semantics.
- Every dropped element of the spending leg is recorded with the blocking rule:
  check_withdrawal_invoked (:155, :70-80) — PAS-15(10); unique-NFT presence (:159-162) —
  input indexing + PAS-15(6)/(12); datum isinstance guard — datum-union/bytes-field gap
  PAS-15(3)/(8)/(10), "datum-malformed transactions accept"; redeemer integer operands —
  PAS-13; assert message strings — PAS-15(4)/PAS-07. Nothing policy-bearing is silently
  simplified.
- Redeemer ABI: no constructor dropped (all three kept, PAS-18); the forced 1/2/6 → 0/1/2
  shift is recorded with the fail direction of **every** mismatched case, and I
  independently recomputed each: Constr 1 (source Withdraw) → surface arm 1 → accept
  (source-accepted path stays accepting); Constr 2 (source ContractInteraction) → arm 2
  → accept (fail-open, disclosed); Constr 6 (source Nothing) → no arm → reject (aligned);
  Constr 0 → arm 0 → accept (fail-open, disclosed); Constr 3/4/5 → reject (aligned).
  All five statements in header lines 51-58 and LIMITATIONS lines 29-30 are correct.
  The declared order is wire-rank order (W@1, C@2, N@6), explained as "wire order
  (PAS-18)" — defensible: opshin wire position is CONSTR_ID, not union order, so this
  preserves the source's relative wire ordering; the acceptance relation is identical
  under the alternative (union) order since every arm accepts.
- Posture: bare accept per branch, documented fail-open, net relation "weaker" stated
  (LIMITATIONS line 27). PAS-19 makes the reviewer the posture setter when the whole
  policy is inexpressible — rung (a) is empty here (no withdrawal-map accessor, no input
  indexing, no value lookup, no datum form; the only evidenced predicates — SignedBy,
  Starts(A)tOrAfter, ValuePaidToAtLeast, AuthoritySpent, MintsExactlyOne,
  Redeemer.Sha256/Message — map to nothing this leg demands), and rung (b) fail-closed is
  not spellable without a fabricated guard (no reject statement, PAS-15(4); an invented
  always-false predicate would violate A7/PAS-21(3)). The documented fail-open is the
  accepted campaign line for exactly this shape: CU-084 (pilot ACCEPT), CU-104 (w3
  ACCEPT), CU-110 (w4 ACCEPT), CU-016 (w3 ACCEPT). **I confirm the fail-open posture.**
- No fabrication: parameter_auth_nft_policy_id stays unconsumed (it feeds only the
  inexpressible rewarding leg) per PAS-21(3) — no const, no datum field invented; no
  datum record declared per the CU-016/CU-110 convention (no field would be consumed by
  any expressible guard, and PolicyId/TokenName bytes fields have no evidenced form,
  PAS-15(10)).

### 2. Surface legality — PASS
PAS-17 shell 2 exactly: `program TeddySwapUada;` / `params Context` /
`purpose spending` / `type UAdaRedeemer = (…);` / `begin … end.`
(artifact:106-110,122) — shell 2 is sanctioned with DO examples CU-019/CU-029/CU-041/
CU-112 (style guide :442-446); `params`-before-`purpose` without an era clause is
evidenced by FC04 (`port.pascard:2-3`). The enum form is PAS-04 (FC05:13, FC06:14); the
case dispatch is PAS-06 with exact FC05/FC06 punctuation (non-final branches `end;`,
final branch bare `end`, case bare `end`, program `end.` — artifact:111-122 vs
FC05 vault.pascard:15-27). Bare `accept` without semicolon is PAS-07. Comment is the
PAS-02 `(** … *)` leading block. No era clause, no `uses`, no `var … as` (so no
locked-register-only forms), no dossier-only syntax, no cross-language leakage, no
invented helpers. One `program` per file (PAS-01).

### 3. Idiomaticity — PASS
Reads exactly like the accepted CU-110 arrangement (same shell, same three-arm vacuous
dispatch used as the PAS-18 ABI-preservation device, same posture paragraph structure).
Naming per PAS-14: program `TeddySwapUada` from the unit slug; `UAdaRedeemer` mirrors
the source's own alias (uada.py:34); labels keep the source constructor names verbatim
(PascalCase). No rewrite suggestions.

### 4. Honesty — PASS
Every testable claim audited and confirmed: hashes (both), all uada.py line citations,
both CONSTR_IDs, the blueprint grounding (datum/redeemer/parameter purposes and indices),
the Nothing@6 provenance nuance (blueprint, not the .py — disclosed unprompted), the
parse claim (reproduced: exit 0, `name: TeddySwapUada`), the lane-id and reviewer-token
conventions, the net-relation statement, and the fail-open enumeration of exactly which
source-rejected transactions pass (wrong-arm redeemers incl. Constr 0, missing
withdrawal invocation, missing NFT, missing/malformed datum — header lines 96-103).
LIMITATIONS exists and is granular (A2/A10). The two citation slips below are precision
defects, not overstatements: the functions are correctly named, correctly described, and
their call-site citations are correct, so nothing is overstated or fabricated. The
controller's comment-position edit (key block moved to file top) is disclosed in
VERIFICATION.md with its scope ("comment-position edit only") — consistent with the file
on disk (keys at :1-13, prose :15-103, single terminator :104).

### 5. License/provenance — PASS
The 12-key header block is complete and correct: unit-id, corpus-row CC-0115, repo,
pin `b961f5e9…`, path, source-sha256 (verified), license `unknown` — recorded verbatim
per the W7 user-ruling promotion (empty corpus license record; the user settled the
license question 2026-09-30; I judge the disclosure, which neither invents nor upgrades),
purpose spending (matching SOURCE.md), base-commit, date 2026-09-30, lane
`w7-cu-0115-pascard` (matches coverage.jsonl and the accepted `wN-cu-NNNN-pascard` wave
convention), reviewer `queued` — correct for a first-round artifact (never self-filled,
PAS-21(1)).

### 6. Parse evidence — PASS
VERIFICATION.md records command, exit 0, mechanical state parsed-clean, first diagnostic
`name: TeddySwapUada`, plus the controller re-gate note. I reproduced the gate with the
exact command the ask names and got the same exit (0) and the same first diagnostic line.
A route-register artifact parsing clean is the expected outcome per the style guide's
parse-gate note (:383-384); VERIFICATION.md's own preamble correctly states that
parsed-clean artifacts get their A3 sanction judged by review, which I did (class 2
above).

## A6 determination
a6_confirmed = **true**: every form the artifact uses is authority-sanctioned (PAS-17
shell 2 + PAS-04/PAS-06/PAS-07 route-register forms, all evidenced in FC00–FC07 or the
style guide's DO examples), and there is no parse failure to reproduce — the parse
succeeds and I reproduced the success. Since the route accepts the artifact, this is a
plain ACCEPT (not the accepted-pending-route variant).

## Findings

1. **Non-blocking (documentation precision):** header line 64 and LIMITATIONS line 33
   cite `token_present_in_output` as `util.py:170-180`; the function is at
   `util.py:158-167` (170-180 lands on `only_one_input_from_address` /
   `only_one_output_to_address`). Function name, semantics and the uada.py call-site
   (:159-162) are correct, so traceability and the policy judgment are unaffected.
2. **Non-blocking (documentation precision):** header line 71 and LIMITATIONS line 35
   cite `check_mint_exactly_n_with_name` as `util.py:106-116`; the function is at
   `util.py:137-146` (106-116 lands inside `_add_token_names`/`add_value`). Same
   assessment. Both belong to the wholesale-dropped rewarding leg. The cardalog section
   of the same LIMITATIONS file cites 158-167 correctly, so this is inconsistent
   precision, not fabrication. Recommended for a controller correction pass; neither
   rises to a rubric blocking class (no policy loss, no unsanctioned form, no header-block
   field wrong, no parse-data inaccuracy).
3. **Reconciliation item for the controller (per the ask, not a per-cell defect):** the
   unit's five languages declare divergent subjects/postures — cabol renders the
   rewarding arm, adabasic is fail-closed built-as-spending, karda registers no entry,
   cardalog carries the tri-purpose header; this pascard cell is spending fail-open.
   Each is individually disclosed; PAS-20 asks the controller to reconcile per unit.
4. **Examined and accepted without finding:** the enum order (wire-rank vs union order) —
   immaterial to the acceptance relation here and fully disclosed; the vacuous three-arm
   dispatch — the PAS-18 ABI device, CU-110 precedent; the datum non-declaration —
   CU-016/CU-110 convention.

## What I did NOT check
- I did not run dune build / make (forbidden); the parse used the existing
  `_build/install/default/bin/pascard` binary, which was present and ran.
- I did not review the unit's other four language artifacts (out of scope for this
  dossier) beyond SOURCE.md/LIMITATIONS consistency for the pascard section.
- I did not execute any corpus code (read-only; only python3 json parsing of
  blueprint.json).
- I did not verify the campaign's W7 selection bookkeeping (waves/W7-makeup-selection.md,
  units.jsonl) beyond the coverage.jsonl row for this cell.
- I did not re-adjudicate the underlying license question (user-settled 2026-09-30); I
  judged only the disclosure, per the ask.
