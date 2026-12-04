# VERDICT: ACCEPT — CU-225-hydrozoa × adabasic (W4 review round 2 of max 2 — FINAL)

- **Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution
  (CLAUDE.md), after the Kimi allowance was exhausted. Date 2026-09-28.
- **Campaign base commit:** `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (W4, plan T-21/L-5).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-225-hydrozoa/CU-225-hydrozoa.abas`
  (sha256 `050d077269c53f7d6881a7c2ba5f9a22ebb552d8544310bc10b30e15ef6d9df5`,
  re-verified this session — matches the ask).
- **a6_confirmed:** **true** (every locked-surface form authority-sanctioned, §2; parse
  failure reproduced and logged, §6). With a6_confirmed and the pre-lock route rejecting,
  the artifact records as **accepted-pending-route** — verdict FINAL at this round per L-5.

Round-1's single blocking finding (F-1) and its non-blocking nit were both applied
exactly; no new defect was introduced by the revision. Scored afresh under all six
rubric classes with fresh eyes: zero findings. The round-1 verdict does not carry.

---

## 0. Round-1 corrections — verification on the current bytes

1. **F-1 (round-1 blocking, Abstain header wording): applied-exactly.** The correction's
   exact wording now sits at `.abas:100-103`: "requires a continuing output of equal
   value and address — first matching output, no uniqueness require, unlike Vote/Tally
   (:614-617) — no reference script (:621-623), an Abstain datum (:625-629) and
   key/link preserved (:630-631)" — verbatim modulo line wrap. All four citations
   re-verified against the source this session: `:614-616` is
   `tx.outputs.find(o => o.value === voteInput.value)` first-match existence, `:617`
   the address require; `:621-623` the reference-script rejection; `:625-629` the
   Abstain-datum match; `:630-631` key/link preservation. Vote's filter+`tail.isEmpty`
   uniqueness is correctly still attributed only to Vote (`:343-347`) and Tally
   (`:523-524`) in their own header summaries (`.abas:69-71`, `.abas:86-87`).
2. **Round-1 non-blocking nit (head-beacon token gloss): applied-exactly.** `.abas:18-19`
   now reads "each carrying the dispute's / token under the head policy as its only
   non-ADA asset" — the suggested wording, accurate to `onlyNonAdaAsset` at source
   `:174` (token name disputeId under policy headMp).

Executable body unchanged by the revision: same four-arm ladder, same REJECT messages
(`.abas:120-158`); the only delta is the header comment growing one line (TARGET moved
120 → 121), which VERIFICATION.md honestly re-gated (§6).

## 1. Fidelity (blocking) — clean

The executable policy is a four-arm fail-closed `SELECT CASE REDEEMER` (Vote / Tally /
Resolve / Abstain, each `REJECT`, plus `CASE ELSE REJECT "unsupported redeemer"`,
`.abas:126-156`). Against the pinned source (`DisputeResolutionScript.scala`, read in
full this session, 671 lines, sha256 re-verified) this is the correct ABA-22 rung-b
posture: every source accept path is gated on reference inputs (`:214-227`, `:468-481`,
`:558-572`), input/output/value inspection (`:170-186`, `:343-357`, `:405-434`,
`:517-532`, `:591-617`), iteration (`:278-333`), ed25519 + serialiseData (`:270-289`),
byte-string `take(4)` prefix tests (`:221`, `:239`, `:475`, `:567`), arithmetic
(`:512-526`), or datum-in-context reads (`:246-252`, `:438-443`, `:485-496`, `:575-584`,
`:625-631`) — every one a recorded ABA-13/ABA-20 gap. The two nominal projections
(`Ctx.Signers`, `Ctx.ValidityStart`) cannot carry any source leg: signer keys live in
`VoteStatus.AwaitingVote(pkh)` payloads (`:189-191`, `:604-610`) and both time fences
are bounded by `deadlineVoting` held in the treasury *reference* datum (`:261-265`,
`:498-505`). Refusing to substitute an unconditional signer `REQUIRE` is faithful — a
substituted check would misstate the source policy; LIMITATIONS.md records the drop.

Every line citation in the header block was re-checked afresh and is accurate,
including: spend entry `:151-156`, PlutusV3 compile `:654-659`, redeemer family
`:30-56`, posture ladder `:188-206` (reserved peer `:191`; ratchet strictly-increasing
versionMinor `:195-198`; Abstain `versionMinor > 0` `:202-205`), treasury beacon
singleton `:214-243`, regime disputeId `:256-257`, ed25519 head multisig `:270-289`,
coil quorum `:292-333`, Vote continuing output `:343-376`, Tally contraction `:378-548`
(asset-class match `:432-434`, key/link ordering `:438-443`, no-other-inputs
`:448-456`, lower fence `:498-505`, residual ADA `:512-526`, maxVote `:536-542` +
`:633-650`, link/key `:545`,`:548`), Resolve `:550-584` (treasury re-check note `:574`),
Abstain `:591-631` (corrected wording verified above), and the net-relation summary
(`.abas:111-118`), which I re-derived from the source: the artifact accepts nothing,
strictly stronger than the source. No silent simplification; purpose not swapped
(spending entry point `spend` `:151-156` ↔ `SPENDING CONTEXT Ctx`).

## 2. Surface legality (blocking) — clean

Every form is sanctioned; no invented syntax, no cross-language leakage, no
pseudo-imports, no embedded UPLC:

- `CONTRACT FamilyHydrozoaDisputeResolution` / `TARGET PlutusV3` / `VALIDATOR` /
  `SPENDING CONTEXT Ctx` / `END VALIDATOR` / `END CONTRACT` — locked fixture
  `test/family/locked_fc01/family_vesting_claim.abas:1-2,5-6,14-15` (ABA-01/03/04);
  fixture sha re-verified this session `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9`,
  matching the style-guide pin (`sections/adabasic.md:8-9`).
- `SELECT CASE REDEEMER` / `CASE <Name>` / `CASE ELSE` / `END SELECT` — LD-A4
  supplemental example, read directly in the Phase 8 authority this session
  (`PHASE8-DESIGN-ACTIONS.html`, `<h3 id="ld-a4">` block: `SELECT CASE REDEEMER /
  CASE Claim … CASE Refund / REJECT "refund is unavailable" / CASE ELSE /
  REJECT "unsupported redeemer" / END SELECT`, with "SELECT CASE keeps an explicit
  CASE ELSE when totality requires it"); ABA-12 mirrors it.
- `REJECT "…"` per arm (ABA-06); apostrophe comments only (ABA-02/LD-A3). Grep for
  `*>`, `//`, `%`, `{`, `(*`, `MATCH`, `WITH`, `CONST`, `FUNCTION`, `FOR EACH`,
  `WHILE`, `GOTO`, `USES`, `DIM`, `TRANSACTION_` matched only `.abas:45` — prose
  inside a comment ("the artifact has no USES and no DIM"), not a syntactic form.
- No `USES`/`DIM` is legal here: ABA-01's skeleton carries `USES*`; ABA-03's DON'T is
  importing a module no schema provides. Verified this session that no VoteDatum /
  VoteState schema module exists anywhere under `src/` (grep clean), so the header's
  no-schema argument (`.abas:40-46`) stands. VoteStatus constructor payloads cannot
  be carried by a stand-in record.
- Round-1's reviewer answer stands and is re-affirmed: do **not** split the Tally arm
  into nested CASE. ABA-20's table row marks "Redeemer binding beyond LD-A4's bare
  `REDEEMER`" unattested; LD-A4's form is flat bare-constructor selection. The single
  Tally `REJECT` is the sanctioned choice.

## 3. Idiomaticity (quality) — clean

Naming and layout follow the fixture and the accepted-pilot idiom: `Family<Unit><Phrase>`
contract name, PascalCase validator, `Ctx`, UPPERCASE keywords, one statement per line,
4/8/12-space indent, no tabs and no trailing whitespace (grep this session), rationale
comment per arm, lowercase "… cannot be verified" reject messages matching accepted
CU-017's convention (`CU-017-…-escrow-aiken.abas:48,57,63` — re-read this session,
identical ladder shape), `CASE ELSE REJECT "unsupported redeemer"` verbatim per
LD-A4/ABA-12. The provenance comment block is long but within campaign convention.
Non-ASCII is confined to two em-dashes inside the corrected comment wording
(`.abas:100,102`) — comment-only, consumed by the lexer without complaint (the parse
diagnostic is at 121:1, past both), and the em-dashes were part of round-1's prescribed
correction wording itself. No rule-id citable defect.

## 4. Honesty (blocking) — clean

Every testable claim in SOURCE.md / LIMITATIONS.md (adabasic section) was audited
afresh:

- "All four redeemer legs fail closed … net relation: artifact accepts nothing,
  strictly stronger than source" — verified against artifact and source.
- SEC field-read citations `:196/:242/:337/:364/:368` (LIMITATIONS.md:57 uncertainty) —
  all five re-verified at those exact lines.
- Imported-helper disclosure (`:7`) — verified in the source and in the companion
  `RuleBasedTreasuryScript.scala` (read this session, corpus, read-only):
  `cip67BeaconTokenPrefix = hex"01349900"` at `:135`, `findRegimeReference` docstring
  at `:141-144` matches the header's description. The header's "CIP-67 label-4937"
  gloss is accurate under the repo's own tag convention (`:137` calls `hex"012be4e0"`
  "tag 4798" = 0x12BE; the same extraction on `01349900` gives 0x1349 = 4937).
- "Ctx.ValidityStart deliberately unused rather than inventing a restated policy" —
  sound: both fences' bound lives in the treasury reference datum, unreachable;
  ABA-20 keeps full validity-interval access a gap until spelled.
- CU-089 precedent citation — re-verified: the W1 round-2 dossier
  `reviews/w1-r2/CU-089-validity-range-handling-adabasic/REVIEW.md` exists and opens
  `**VERDICT: ACCEPT** — record as **accepted-pending-route**`. The "CU-142/CU-145
  precedent" wording (`.abas:45,49`; LIMITATIONS.md:49) still loosely names same-wave
  W4 siblings as precedent — the round-1 nit, carried unchanged; non-blocking since
  the substantive ABA-03/ABA-20 grounding cited alongside is correct and the
  convention itself is grounded in accepted artifacts (CU-017/CU-089/CU-144).
- VERIFICATION.md's adabasic entry ("re-gated post w4-r1-revise 2026-09-28", exit 1,
  `:121:1` diagnostic) — reproduced byte-identically this session (§6).
- No overstated fidelity, no missing limitation, no fabricated verification data.

## 5. License / provenance (blocking) — clean

Header `.abas:1-12` carries row id (CC-0225), repo, pin `c75b9d7c…`, source path,
source sha256 `ae9623a3…` (I re-ran `shasum -a 256` on the pinned source file myself —
match), license Apache-2.0 (permissive; matches the corpus row — no A8 issue), base
commit `2c2700dcc…`, date 2026-09-28, lane `w4-cu-0225-adabasic` (unit-based per
ABA-24(2)), `reviewer: queued (a senior review is pending; you never self-accept)` —
correct for an unaccepted artifact at round 2 (queued-plus-prose; the ledger records
this review). SOURCE.md mirrors all fields; purpose `spending` matches the source entry
point `spend` (`:151-156`).

## 6. Parse evidence (blocking) — reproduced; A6 confirmed

- VERIFICATION.md (unit dir) records: command
  `dune exec adabasic -- parse <artifact>` (via `_build/install/default/bin/adabasic`),
  exit 1, mechanical state `parse-rejected-route-prelock`, first diagnostic
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-225-hydrozoa/CU-225-hydrozoa.abas:121:1:
  [ABAS-E2101] TARGET requires a dotted target name`, honestly re-gated after the
  round-1 revision.
- **Reproduced this session** from `/Users/angerman/Projects/zw3rk/cabol`:
  `_build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-225-hydrozoa/CU-225-hydrozoa.abas`
  → exit 1, identical diagnostic at 121:1 (line 121 is `TARGET PlutusV3`).
- **Route, not artifact:** the locked fixture itself fails the same way —
  `_build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas`
  → exit 1, `test/family/locked_fc01/family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET
  requires a dotted target name`. The pre-lock route wants a dotted target name
  (ABA-03's DON'T `Cardano.PlutusV3`); the locked spelling is `PlutusV3`. Line 121 is
  inside the file only because of the 117-line provenance comment block.
- Informational (no action): the ask's stated expectation quotes the pre-revision
  diagnostic (`:120:1`); the revised header grew one line, TARGET now sits at 121, and
  VERIFICATION.md's `:121:1` record is the accurate one for the current bytes.
- **A6:** every locked-surface form the artifact uses is authority-sanctioned (§2) and
  the parse failure is reproduced and logged (above) → `a6_confirmed = true` →
  **accepted-pending-route**.

## Checks run (this session, from the repo root)

1. `shasum -a 256` on the artifact, the pinned corpus source, and the locked fixture —
   `050d0772…` / `ae9623a3…` / `964b9604…`, all matching the ask / style-guide pins.
2. Full read of `DisputeResolutionScript.scala` (671 lines) + line-by-line citation
   audit of the artifact header and LIMITATIONS adabasic section, afresh.
3. Read of the companion `RuleBasedTreasuryScript.scala:125-145` in the corpus
   (read-only) to test the helper/label-4937 gloss.
4. `_build/install/default/bin/adabasic parse <artifact>` → exit 1, E2101 at 121:1
   (matches VERIFICATION.md exactly).
5. Same parse on the locked fixture → exit 1, E2101 at 2:1 (route rejects the locked
   surface itself).
6. Style-authority reads: `sections/adabasic.md` (all rules incl. v1.1 ABA-21..24),
   locked fixture, Phase 8 authority HTML LD-A4 block, accepted-pilot CU-017 adabasic
   artifact (ladder idiom), W1-r2 CU-089 ACCEPT dossier (precedent validity).
7. Hygiene: no tabs, no trailing whitespace (`grep -n $'\t'`, `grep -n '[[:blank:]]$'`
   both empty); forbidden-form grep clean except comment prose at `.abas:45`;
   non-ASCII confined to two comment em-dashes (`LC_ALL=C grep -n '[^ -~]'`).
8. Schema check: `grep -rn "VoteDatum|VoteState" --include="*.ml" src/adabasic/` —
   empty; no `VestingDatumV1` in `src/*.ml` either (module resolution is a
   product-library contract; nothing provides a VoteDatum schema).

## What I did NOT check

- The other four language artifacts of the unit (cabol/pascard/karda/cardalog) — out of
  scope; their LIMITATIONS sections were read only as records.
- SOURCE.md's "90/90 provenance_ok" claim beyond this unit's own source hash.
- `VoteState.scala` / `StandaloneEvacuationCommitmentOnchain`'s defining module
  (outside the pinned source file). The artifact's claims about them are explicitly
  hedged as in-file-read inferences (LIMITATIONS.md:57); I verified those in-file
  reads, not the external modules (the companion treasury script read in §4 was to
  test the helper gloss only).
- Any corpus-code execution (forbidden); no dune build/make (forbidden) — the existing
  `_build/install/default/bin/adabasic` binary was used as the ask's command specifies.
- The translator self-report (not in the repo; not requested, per bias control §9).
