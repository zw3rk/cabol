# VERDICT: ACCEPT — CU-214-reward-governance-votes × adabasic (W5 round 1)

- reviewer: **GLM-5.3** (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning
  max — review provider per the user's 2026-09-28 fourth substitution after the Kimi allowance was
  exhausted (workspace instructions, CLAUDE.md); date 2026-09-29; campaign plan T-21, W5 review
  round 1.
- campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified a real
  commit object: `git cat-file -t` → `commit`).
- artifact under review:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-214-reward-governance-votes/CU-214-reward-governance-votes.abas`
  sha256 `cbae728a07700b6c3668736dbe5a6a1cd400d1a14b50713e6607c776eff74ead` — **verified by my own
  `shasum -a 256` this session; matches the ask's pin.**
- corpus source of record:
  `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/HarmonicLabs/reward-gov-votes/84b7c677d4c7/src/index.pebble`
  sha256 `6871382ba2efe679869e2f8d2c6036ecc1de502770898acf896ce45c3daa4a00` — **verified by my own
  `shasum -a 256`; matches the pin in the ask, the artifact header (:6), and SOURCE.md:9. Read in
  full (25 lines).**
- **a6_confirmed: true** (§6 below); recommended controller recording: **accepted-pending-route**
  (a6 true + the pre-lock route rejects with a reproduced, logged diagnostic).
- write-set law honored: my only writes are `REVIEW.md` + `SHA256SUMS` inside this dossier
  directory (`reviews/w5-r1/CU-214-reward-governance-votes-adabasic/`, created with `mkdir -p`).
  No campaign ledger, no src/test/Makefile/examples file, no corpus file was written; no corpus
  code executed; no dune build or make run.

## 1. Fidelity (blocking) — PASS, no findings

Every policy-bearing element of `src/index.pebble` is either spelled in the artifact or recorded
as a gap. Source read in full this session; line references below are to it.

| Source element | Artifact disposition | Recorded? |
|---|---|---|
| :4-6 params `govActionId: TxOutRef`, `expiry: int`, `ownerPkh: PubKeyHash` | relocated into the datum record (ABA-24(3)): banner :41-43 (`GovActionId (TxOutRef), Expiry (int) and OwnerPkh (PubKeyHash)`), `USES RewardVotesParamsV1` + `DIM VoteRecord AS RewardVotesParams = Ctx.Datum` (:86, :94) | yes — banner :36-47, LIMITATIONS.md:41 |
| :9-12 `optionalDatum: Some{ value: expectedVoter as Voter }` | folded into the typed `DIM` decode; `ExpectedVoter` carried opaque, never read | yes — banner :37-40, LIMITATIONS.md:42 |
| :14-15 votes-map double lookup `tx.votes.lookup(expectedVoter)!.lookup(this.govActionId)` + assert "missing vote" | wholly inexpressible (ABA-08: no sanctioned projection beyond `Ctx.Signers`/`Ctx.ValidityStart`); arm fails closed `REJECT "vote cannot be verified"` (:101) | yes — banner :49-55, LIMITATIONS.md:38 |
| :18-24 `spend recoverExpired()` reads only `tx` (no datum, :19) | artifact's single `DIM` makes recovery require the typed decode — stronger than source | yes — banner :43-47, LIMITATIONS.md:41 |
| :21 `validityInterval.from.boundary.finite() > this.expiry` (strict) | `REQUIRE Ctx.ValidityStart > VoteRecord.Expiry` (:106) — strict `>` preserved per ABA-21's source-decides method; open-lower-bound one-tick permissiveness (LD-A3 open t→t+1ms vs the source's raw `finite()` value) disclosed and moot under the arm's terminal REJECT | yes — banner :56-66, LIMITATIONS.md:40 |
| :22 `tx.outputs.length() === 1` | gapped (no output enumeration, ABA-20) | yes — banner :66-69, LIMITATIONS.md:39 |
| :23 `tx.outputs[0].address.payment.hash() === this.ownerPkh` | gapped (no output-payment predicate; FC05 `OUTPUT_PAID_TO` pre-lock only) | yes — LIMITATIONS.md:39 |
| two `spend` entries (:8, :18) on one validator | rendered as redeemer selection, `SELECT CASE REDEEMER` with `CASE RewardVote` / `CASE RecoverExpired` / `CASE ELSE` (:96-114) — LD-A4 shape, CU-017 (pilot, read this session) / CU-006 (W2 ACCEPT, read this session) precedent | yes — banner :31-33, header :8 |
| purpose | spending in source (both entries `spend`) and in artifact (`SPENDING CONTEXT Ctx`, :89; header `purpose: spending`) — never swapped | header :8, SOURCE.md:32 |

Net acceptance relation, required by ABA-22: stated in banner :75-82 ("this validator accepts
nothing … strictly stronger than the source") and LIMITATIONS.md:40 — and **verified true by my
own read**: every CASE arm terminates in a `REJECT` (:101, :110, :113); the artifact contains no
`ACCEPT` anywhere (grep of the code block :84-116). No silent simplification found: the source has
no policy-bearing literals beyond assert messages, and no operator/branch is inverted.

## 2. Surface legality (blocking) — PASS, no findings

Complete statement inventory of the code block (extracted with awk, :84-116), each form's sanction:

- `CONTRACT FamilyRewardVotes` / `END CONTRACT` — ABA-01/ABA-17 (fixture `family_vesting_claim.abas:1,15`).
- `TARGET PlutusV3` (:85) — ABA-03 locked spelling (fixture :2); the pre-lock route's rejection of
  it is the expected A6 evidence (§6).
- `USES RewardVotesParamsV1` (:86) — ABA-03 form (one module per line, fixture :3). Stand-in datum
  module per the accepted CU-006 precedent (`CU-006-…-scal.abas:78-83`: "campaign datum-module
  stand-in (fixture VestingDatumV1 pattern; no schema products resolve at this base)"), whose
  W2-r1 review verdict is ACCEPT (`reviews/w2-r1/CU-006-…-adabasic/REVIEW.md:1`, read this
  session). Type name `RewardVotesParams` drops the `V1` exactly as the fixture's
  `USES VestingDatumV1` → `AS VestingDatum` does.
- `VALIDATOR RewardVotes` + `SPENDING CONTEXT Ctx` (:88-89) — ABA-04 (fixture :5-6).
- `DIM VoteRecord AS RewardVotesParams = Ctx.Datum` (:94) — ABA-07 (fixture :7).
- `SELECT CASE REDEEMER` / `CASE RewardVote` / `CASE RecoverExpired` / `CASE ELSE` /
  `END SELECT` (:96-114) — ABA-12; the LD-A4 supplemental form is present verbatim in the Phase 8
  authority HTML (my grep: `SELECT CASE REDEEMER` found; `LD-A4` occurs 2×).
- `REQUIRE Ctx.ValidityStart > VoteRecord.Expiry` (:106) — ABA-14 projection + ABA-21 strict
  spelling; field access through the decoded local per ABA-09.
- `REJECT "…"` with quoted messages ×3 (:101, :110, :113) — ABA-06.
- Apostrophe comments only (:1-83, :90-93, :98-100, :103-105, :107-109, :112) — ABA-02/ABA-18.

Forbidden/foreign-token sweep (`grep -nE "WITH|MATCH|WHEN |TRANSACTION_|OUTPUT_PAID_TO|VALUE_PAID|\*>|GOTO|CONST |FOR EACH|WHILE|FUNCTION|PARAMETER|LET |IMPORT|Cardano\.|REM "`)
over the whole file: the only hit is `OUTPUT_PAID_TO` at :70 **inside a comment** that cites it as
"pre-lock only" — disclosure prose, not usage. No `WITH` nesting, no pre-lock `MATCH`/`WHEN`, no
`TRANSACTION_*` builtins, no Pascal/Prolog/C comment forms, no minting forms, no v3-pragma
composition issue (not a minting artifact). Layout hygiene: 0 tabs, 0 CRs, 0 trailing-whitespace
lines, 0 non-ASCII bytes (tr/grep counts, this session); indent columns 0/4/8/12 exactly as the
fixture + CU-006 stack (awk dump :84-116 recorded above).

The `int`-typed `Expiry` field compared against `PosixTime`-typed `Ctx.ValidityStart`: the record
is a campaign stand-in no checker resolves at this base, no locked-surface rule pins datum field
types for the comparison, and the banner declares the type choice (:42, unit-faithful to
`expiry: int`). Not a legality violation; noted as checked.

## 3. Idiomaticity (quality) — PASS, no findings

- Naming per ABA-17: `CONTRACT Family<Unit><Phrase>` = `FamilyRewardVotes`; one PascalCase
  validator `RewardVotes` (contract/validator pairing identical to accepted CU-006's
  `FamilyAuction`/`Auction`); PascalCase local `VoteRecord`; PascalCase fields; uppercase
  keywords.
- Lane id `w5-cu-0214-adabasic` (:11): matches the campaign-wide `<wave>-cu-<NNNN>-adabasic`
  convention — my survey of all 114 `.abas` artifacts shows every wave using exactly this
  (`pilot-cu-0017-`, `w1-cu-0211-`, …, `w5-cu-0143-`, `w5-cu-0230-`).
- Header keys lowercase (`unit-id:`, `base-commit:`, `date:`, `lane:`, `reviewer:`, …): identical
  spelling to accepted CU-006/CU-017/CU-211 headers (read this session) — the campaign convention;
  ABA-02's sample block is title-case but the keys are explicitly "campaign metadata convention,
  not language syntax" (style guide §A).
- Arm structure: rationale comment + statements per arm, one statement per line, REQUIRE-then-REJECT
  fail-closed posture in `RecoverExpired` is the accepted CU-006 "Settle posture" shape
  (`CU-006-…-scal.abas:107-114`, ACCEPT at w2-r1); accept-nothing with per-leg REJECT messages is
  the accepted CU-017 ladder (ABA-22 DO example).
- Long provenance banner: consistent with accepted precedent (CU-006's banner is the same length
  and style).

No non-idiomatic-but-legal construct found; no rewrite suggestions.

## 4. Honesty (blocking) — PASS, no findings

Every testable claim in the controller-assembled SOURCE.md/LIMITATIONS.md and the artifact banner
was audited; none is overstated, none contradicted by the artifact's bytes:

- LIMITATIONS.md:38 "tx-votes map access has no sanctioned projection (ABA-08/ABA-20)" — true
  (style guide §C: locked context exposes `Ctx.Signers` and `Ctx.ValidityStart` only).
- LIMITATIONS.md:39 "output enumeration and output-payment predicate are unspellable (ABA-20;
  FC05 OUTPUT_PAID_TO pre-lock only)" — true (style guide ABA-20 table rows for iteration and
  value/payment predicates).
- LIMITATIONS.md:40 net-relation sentence — verified true (no ACCEPT in the artifact).
- LIMITATIONS.md:41 trust-model change (recovery now datum-typed; source :18-19 reads no datum) —
  true (source read this session).
- LIMITATIONS.md:42 "ExpectedVoter carried opaque and never read by policy" — true (no reference
  to `ExpectedVoter` in :84-116).
- Banner :24 "the vote's kind is unconstrained, the assert requires presence only" — true: the
  source asserts the Optional from the second `lookup` (:14-15); no Vote-variant inspection.
- Banner :21-24 reading of `tx.votes` as voter→(action→vote) — the only reading the double lookup
  supports; sound.
- Banner :59-66 strict `>` by the source's own operator + the open-bound one-tick divergence
  disclosure — consistent with ABA-14/LD-A3 semantics quoted in the style guide, and correctly
  scoped as moot under the arm's terminal REJECT (:110).
- Banner citations check out: CU-006 schema-note precedent exists (`CU-006-…-scal.abas:78-83`),
  CU-006 Settle posture exists (:102-114), CU-017 ladder exists (read this session), CU-041
  relocation pattern is the style guide's own ABA-24(3) citation (CU-041 `.abas:15,19` shows the
  `USES VestingDatumV1` + typed-DIM relocation shape).
- Lane-uncertainty disclosures (LIMITATIONS.md:45) are candid: the open-bound reading is flagged
  as inferred, the module name as uncoordinated, the parse route as not lane-run.
- VERIFICATION.md data is real, not fabricated — see §6: my own reproduction matches it exactly.
- SOURCE.md:33 "Provenance verified by lane: yes" — the underlying provenance data is correct (I
  verified both sha256s myself); nothing in the unit contradicts the claim. (Whether the lane ran
  shasum itself is not independently testable, but the data it attests is verified true.)

## 5. License/provenance (blocking) — PASS, no findings

Header block (:1-12) carries every checklist-A1 field with correct values, all independently
verified: `unit-id: CU-214-reward-governance-votes` (:1), `corpus-row: CC-0214` (:2, matches the
ask's row), `source-repo: HarmonicLabs/reward-gov-votes` (:3), `source-commit:
84b7c677d4c7e31f06b0f7010519b2c656addcb2` (:4, matches ask), `source-path: src/index.pebble` (:5,
matches the file I read), `source-sha256: 6871382b…a4a00` (:6, my shasum matches), `license: MIT`
(:7, matches the corpus row's MIT), `base-commit: 2c2700dcc…` (:9, matches campaign pin; object
exists), `date: 2026-09-29` (:10), `lane: w5-cu-0214-adabasic` (:11, convention-conformant), and
`reviewer: queued` (:12) — correct for a first-round artifact per the ask (queued-plus-reviewer-id
is only for artifacts already through an earlier round). SOURCE.md repeats the same fields
(:3-12) consistently. W5 membership confirmed: `waves/W5-selection.md` references CU-214/CC-0214
(3 matches).

## 6. Parse evidence (blocking) — PASS; a6_confirmed = true

VERIFICATION.md (adabasic section, :23-28) records: command `dune exec adabasic -- parse
<artifact>` executed via `_build/install/default/bin/adabasic`, exit 1, mechanical state
`parse-rejected-route-prelock`, first diagnostic
`examples/corpus-idiomatic/cardano-2026-08-29/CU-214-reward-governance-votes/CU-214-reward-governance-votes.abas:85:1:
[ABAS-E2101] TARGET requires a dotted target name`.

My reproduction, run verbatim as the ask names it, from `/Users/angerman/Projects/zw3rk/cabol`
(no dune build or make; existing binary used as-is — it was present and functional):

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-214-reward-governance-votes/CU-214-reward-governance-votes.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-214-reward-governance-votes/CU-214-reward-governance-votes.abas:85:1: [ABAS-E2101] TARGET requires a dotted target name
exit=1
```

Exit code and diagnostic line match VERIFICATION.md byte-for-byte (the ask's quote was truncated
at "dotted targ"). Line 85 is `TARGET PlutusV3` — the locked fixture's own spelling
(`family_vesting_claim.abas:2`), which the pre-lock route rejects because it wants the dotted
`Cardano.PlutusV3`. Per the rubric's §5 surface-baseline caveat this is the sanctioned-rejection
case, not a defect.

**A6 determination:** (a) every locked-surface form the artifact uses is authority-sanctioned
(§2 inventory: fixture skeleton + LD-A4 `SELECT CASE` + ABA-06/07/14 statements, stand-in `USES`
per accepted CU-006 precedent); (b) the parse failure is reproduced by me and logged in
VERIFICATION.md. → **a6_confirmed: true**; recommended recording **accepted-pending-route**.

## Checks run (all this session, from the repo root unless noted)

1. `shasum -a 256` on the artifact and the corpus source — both match their pins.
2. `_build/install/default/bin/adabasic parse <artifact>` — exit 1, diagnostic above (§6).
3. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` →
   `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` (matches the style guide
   pin); fixture read in full.
4. Full read of `src/index.pebble`, the artifact, SOURCE.md, VERIFICATION.md, LIMITATIONS.md,
   REVIEW-RUBRIC.md, `sections/adabasic.md`, CU-006/CU-017/CU-211/CU-041 `.abas` artifacts, the
   w2-r1 CU-006 adabasic REVIEW.md.
5. Lane-id and header-key convention survey: `grep -h "^' lane:"` over all 114 `.abas` files.
6. Hygiene: tab/CR/non-ASCII/trailing-whitespace counts (`tr`, `grep`); indent-column dump
   (`awk`) of :84-116; forbidden-token `grep` sweep.
7. Phase 8 authority grep (`SELECT CASE REDEEMER`, `LD-A4`) on PHASE8-DESIGN-ACTIONS.html.
8. `git cat-file -t 2c2700dcc…` → `commit` (read-only; no branch switch, no writes to git).
9. `shasum -a 256` of SOURCE.md / LIMITATIONS.md / VERIFICATION.md (recorded in SHA256SUMS).

## What I did NOT check

- I did not run `dune build` or `make` (forbidden by the ask); the parse used the pre-existing
  `_build/install/default/bin/adabasic` binary, which was present and functional.
- I did not execute any corpus code (forbidden); the Pebble runtime semantics of
  `tx.validityInterval.from.boundary.finite()` (raw value vs open/closed normalization) were not
  executed — the artifact's disclosed one-tick open-bound divergence rests on the source text and
  the style guide's LD-A3/ABA-14 semantics, is disclosed in both banner and LIMITATIONS, and is
  moot under the arm's terminal REJECT.
- I did not verify the `Voter` wire encoding (buildooor dependency not vendored in the pinned
  repo); nothing turns on it — the artifact never reads `ExpectedVoter`.
- I did not review the unit's sibling-language artifacts (out of scope for this per-artifact
  review). Cross-lane note for the controller, not a finding against this artifact: the adabasic
  stand-in module is `RewardVotesParamsV1` while karda's LIMITATIONS (:59) names
  `RewardVotesDatumV1` — per-unit module-name reconciliation is the controller's per ABA-23/ABA-24
  remit, and CU-006's accepted precedent shows per-language stand-in naming is fine.
- I did not check whether the authoring lane literally ran its own shasum (unverifiable); the
  provenance data itself is independently verified true (§5).
- The artifact's semantic behavior on-chain was not executed (no route exists at this base);
  posture reasoning is audited textually against the authorities above.
