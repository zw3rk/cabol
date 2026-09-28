# VERDICT: REVISE — CU-225-hydrozoa × adabasic (W4 review round 1 of max 2)

- **Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution
  (CLAUDE.md), after the Kimi allowance was exhausted. Date 2026-09-28.
- **Campaign base commit:** `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (W4, plan T-21).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-225-hydrozoa/CU-225-hydrozoa.abas`
  (sha256 `a69b46bd52c6da7c9c1fef5f0ccc3ada8dbc5f756be278a7495abd2fbb2ec95b`,
  re-verified this session — matches the ask).
- **a6_confirmed:** **true** (all forms authority-sanctioned; parse failure reproduced
  and logged — see §6). With a REVISE verdict the accepted-pending-route recording is
  not yet conferred; it applies to the revised artifact after re-review.

One blocking finding (F-1, class 1/4 record accuracy, exact one-line correction). No
fabricated or dishonest evidence; the executable translation, its surface, provenance,
and parse evidence are all clean. Verdict is **REVISE**, not REJECT.

---

## 1. Fidelity (blocking) — one finding

The artifact's policy body is a four-arm fail-closed `SELECT CASE REDEEMER` (Vote /
Tally / Resolve / Abstain, each `REJECT`, plus `CASE ELSE REJECT "unsupported redeemer"`,
`.abas:125-155`), i.e. it accepts nothing. Against the pinned source
(`DisputeResolutionScript.scala`, read in full this session, 671 lines) this is the
correct ABA-22 rung-b posture: every accept path in the source is gated on reference
inputs, input/output/value inspection, iteration, ed25519 + serialiseData, byte-string
`take(4)` prefix tests, or datum-in-context reads — every one a recorded ABA-20 gap
(style guide `sections/adabasic.md:284-299`), and even the two nominal projections
(`Ctx.Signers`, `Ctx.ValidityStart`) cannot carry any source leg here because the signer
keys live in `VoteStatus.AwaitingVote(pkh)` payloads (`:189-191`, `:604-610`) and both
time fences are bounded by `deadlineVoting` held in the treasury *reference* datum
(`:261-265`, `:498-505`). The lane's refusal to substitute an unconditional signer
`REQUIRE` is faithful, not a gap: a substituted check would misstate the source policy.

Every line citation in the header block was checked against the source and is accurate,
including: spend entry `:151-156`, redeemer family `:30-56`, posture ladder `:188-206`
(reserved peer signs `:191`; ratchet strictly-increasing versionMinor `:195-198`;
Abstain ratchet `versionMinor > 0` `:202-205`), treasury beacon singleton `:214-243`,
regime disputeId `:256-257`, ed25519 head multisig `:270-289`, coil quorum `:292-333`,
Vote continuing output `:343-376`, Tally contraction `:378-548` (asset-class match
`:432-434`, `removed.key > continuing.key == continuing.link` `:438-443`, no-other-inputs
`:448-456`, lower fence `:498-505`, residual ADA `:512-526`, maxVote `:536-542` +
`:633-650`, link/key `:545,:548`), Resolve `:550-584` (treasury-validator re-check note
`:574`), Abstain bound `:591-601`, and the PlutusV3 compile `:654-659`.

**F-1 (blocking, class 1 — altered source-policy detail in the fidelity record, no
limitations entry).** The header's Abstain summary states the source "requires exactly
one continuing output of equal value and address, no reference script, an Abstain datum
and key/link preserved (:614-631)" (`.abas:100-102`). The source's Abstain output check
is

```scala
val voteOutput = tx.outputs.find(o => o.value === voteInput.value) match
    case Some(o) => o
    case None    => fail(AbstainVoteOutputExists)
```

(`DisputeResolutionScript.scala:614-616`) — **first-match existence, with no uniqueness
requirement**; only the found output's address is then checked (`:617`). Uniqueness
(`require(tail.isEmpty, …)`) is enforced by the Vote leg (`:343-347`) and the Tally leg
(`:523-524`) only. The artifact's record therefore mis-states a policy-bearing operator
of the source (existence vs exactly-one) in the one place the leg's policy is preserved.
The unit's own cardalog limitations entry records the distinction correctly ("The
Abstain output check uses find (first match) vs Vote's filter+uniqueness",
`examples/corpus-idiomatic/cardano-2026-08-29/CU-225-hydrozoa/LIMITATIONS.md:96`), so
the adabasic record is inconsistent with the unit's own record. Executable policy is
unaffected — the arm rejects unconditionally and the net-relation claim ("accepts
nothing, strictly stronger than the source", `.abas:110-117`) stays true either way —
so this is repairable, not structural. Precedent for blocking on record accuracy even
when the bytes under-claim: t17-r3 B-1 (style guide ABA-21 note).

**Exact correction (F-1):** in the header comment, replace "requires exactly one
continuing output of equal value and address, no reference script, an Abstain datum and
key/link preserved (:614-631)" with wording that mirrors the source, e.g. "requires a
continuing output of equal value and address — first matching output, no uniqueness
require, unlike Vote/Tally (:614-617) — no reference script (:621-623), an Abstain
datum (:625-629) and key/link preserved (:630-631)". No executable line changes.

Non-blocking precision nit (may be fixed in the same edit): the preamble gloss "each
carrying the dispute's head-beacon token as its only non-ADA asset" (`.abas:19-20`)
loosely calls the ballot-box token a head-beacon token; per the source the box's only
non-ADA asset is the disputeId-named token under the head policy (`:174`, `:257`,
`:493-495`), while the head beacon proper is the treasury's CIP-67-prefixed token equal
to `sec.headId` (`:232-243`) — which the same header states correctly at `.abas:60-63`.
Suggest "the dispute's token under the head policy".

## 2. Surface legality (blocking) — clean

Every form is sanctioned; no invented syntax, no cross-language leakage, no
pseudo-imports, no embedded UPLC:

- `CONTRACT FamilyHydrozoaDisputeResolution` / `TARGET PlutusV3` / `VALIDATOR` /
  `SPENDING CONTEXT Ctx` / `END VALIDATOR` / `END CONTRACT` — locked fixture
  `test/family/locked_fc01/family_vesting_claim.abas:1-2,5-6,14-15` (ABA-01/03/04);
  fixture sha re-verified this session `964b9604…f649d9`, matching the style-guide pin.
- `SELECT CASE REDEEMER` / `CASE <Name>` / `CASE ELSE` / `END SELECT` — LD-A4
  supplemental form (ABA-12, `sections/adabasic.md:190-199`); accepted-pilot CU-017
  uses the identical shape (`CU-017-…-escrow-aiken.abas:37-66`, r1 ACCEPT per ABA-22).
- `REJECT "…"` per arm (ABA-06), apostrophe comments only (ABA-02/LD-A3), no `*>`,
  no `WITH`, no `MATCH`, no builtins, no constants.
- No `USES`/`DIM` is legal here: ABA-01's skeleton carries `USES*`; ABA-03 forbids
  importing a module no schema provides; accepted pilot artifacts without `USES` exist
  (CU-032/CU-084/CU-201, all outside W4). VoteStatus's constructor payloads cannot be
  carried by a stand-in record, exactly as the header argues (`.abas:41-52`).
- Reviewer answer to the lane's question (LIMITATIONS.md:57): **do not split the Tally
  arm into nested CASE.** ABA-20's table row "Redeemer binding beyond LD-A4's bare
  `REDEEMER` in `SELECT CASE`" marks payload binding unattested; LD-A4's form is flat
  bare-constructor selection only. The single Tally `REJECT` is the sanctioned choice.

## 3. Idiomaticity (quality) — clean modulo the F-1 nit

Naming and layout follow the fixture and CU-017: `Family<Unit><Phrase>` contract name,
PascalCase validator, `Ctx`, UPPERCASE keywords, one statement per line, 4/8/12-space
indent (verified with `cat -A`; no tabs), rationale comment per arm, lowercase
"… cannot be verified" reject messages matching CU-017's convention, `CASE ELSE REJECT
"unsupported redeemer"` verbatim per ABA-12. The provenance comment block is long but
within campaign convention (CU-142 sibling, same wave).

## 4. Honesty (blocking) — no REJECT-level finding

Every testable claim in SOURCE.md / LIMITATIONS.md (adabasic section) was audited:

- "All four redeemer legs fail closed … net relation: artifact accepts nothing,
  strictly stronger than source" — verified against artifact and source.
- SEC field-read citations `:196/:242/:337/:364/:368` (LIMITATIONS.md:57 uncertainty) —
  all five verified at those exact lines.
- Imported-helper disclosure (`:7`) — verified: line 7 imports
  `cip67BeaconTokenPrefix` and `findRegimeReference` from `RuleBasedTreasuryValidator`.
- "Ctx.ValidityStart deliberately unused rather than inventing a restated policy" —
  sound: both fences' bound lives in the treasury reference datum, unreachable.
- CU-089 precedent citation — valid: CU-089-adabasic is a W1 accepted artifact
  (`reviews/w1-r2/CU-089-validity-range-handling-adabasic/REVIEW.md`, verdict ACCEPT).
  The "CU-142/CU-145 precedent" citations (`.abas:46,49`; LIMITATIONS.md:49-50) point
  at same-wave W4 siblings not yet through review — loose use of "precedent" (the
  convention itself is grounded in accepted pilot artifacts), noted as a nit only;
  the substantive ABA-03/ABA-20 grounding cited alongside is correct.
- F-1 above is the only record-accuracy defect: a mis-description of the *source's*
  Abstain uniqueness semantics, not an overstatement of what the artifact enforces,
  and not fabricated verification data → REVISE, not REJECT.

## 5. License / provenance (blocking) — clean

Header `.abas:1-12` carries row id (CC-0225), repo, pin `c75b9d7c…`, source path,
source sha256 `ae9623a3…` (I re-ran `shasum -a 256` on the pinned source file myself —
match), license Apache-2.0 (permissive; matches the corpus row — no A8 issue), base
commit `2c2700dcc…`, date 2026-09-28, lane `w4-cu-0225-adabasic`, `reviewer: queued (…)`
— correct for a round-1 artifact (queued-plus-reviewer-id is for artifacts already
through an earlier round). SOURCE.md mirrors all fields; purpose `spending` matches the
source entry point `spend` (`:151-156`).

## 6. Parse evidence (blocking) — reproduced; A6 confirmed

- VERIFICATION.md (unit dir) records: command
  `dune exec adabasic -- parse <artifact>` (via `_build/install/default/bin/adabasic`),
  exit 1, mechanical state `parse-rejected-route-prelock`, first diagnostic
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-225-hydrozoa/CU-225-hydrozoa.abas:120:1:
  [ABAS-E2101] TARGET requires a dotted target name`.
- **Reproduced this session** from `/Users/angerman/Projects/zw3rk/cabol`:
  `_build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-225-hydrozoa/CU-225-hydrozoa.abas`
  → exit 1, identical diagnostic at 120:1 (line 120 is `TARGET PlutusV3`).
- **Route, not artifact:** the locked fixture itself fails the same way —
  `_build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas`
  → exit 1, `test/family/locked_fc01/family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET
  requires a dotted target name`. The pre-lock route wants a dotted target name
  (ABA-03's DON'T `Cardano.PlutusV3`); the locked spelling is `PlutusV3`. Line 120 of
  the artifact is inside the file only because of the 118-line provenance comment block.
- **A6:** every locked-surface form the artifact uses is authority-sanctioned (§2) and
  the parse failure is reproduced and logged (above) → `a6_confirmed = true`.

## Checks run (this session, from the repo root)

1. `shasum -a 256` on the artifact and the pinned corpus source — both match the ask
   (`a69b46bd…`, `ae9623a3…`).
2. Full read of `DisputeResolutionScript.scala` (671 lines) + line-by-line citation
   audit of the artifact header and LIMITATIONS adabasic section.
3. `_build/install/default/bin/adabasic parse <artifact>` → exit 1, E2101 at 120:1
   (matches VERIFICATION.md exactly).
4. Same parse on the locked fixture → exit 1, E2101 at 2:1; fixture sha re-verified.
5. Style-authority reads: `sections/adabasic.md` (all rules), locked fixture,
   Phase 8 authority HTML (LD-A3/LD-A4/FAM-1/FAM-2), CU-017 / CU-142 / CU-145 / CU-089
   / CU-144 artifacts and the w1-r2 CU-089/CU-144 review dossiers.
6. Hygiene: no tabs (`grep -n $'\t'` empty), 4/8/12-space indents (`cat -A`).

## What I did NOT check

- The other four language artifacts of the unit (cabol/pascard/karda/cardalog) — out of
  scope; their LIMITATIONS sections were read only as records, one of which (cardalog)
  supplied the F-1 cross-evidence.
- SOURCE.md's "90/90 provenance_ok" claim beyond this unit's own source hash.
- `VoteState.scala` / `RuleBasedTreasuryValidator.scala` (outside the pinned source
  file). The artifact's claims about them are explicitly hedged as in-file-read inferences
  (LIMITATIONS.md:57); I verified those in-file reads, not the external modules.
- Any corpus-code execution (forbidden); no dune build/make (forbidden) — the existing
  `_build/install/default/bin/adabasic` binary was used as the ask's command specifies.
- The translator self-report (not in the repo; not requested, per bias control §9).
