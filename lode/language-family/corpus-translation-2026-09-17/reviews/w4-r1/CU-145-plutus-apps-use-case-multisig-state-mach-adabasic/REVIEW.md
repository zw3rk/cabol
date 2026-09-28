# REVIEW — CU-145-plutus-apps-use-case-multisig-state-mach × adabasic (W4 r1)

- **Verdict: ACCEPT** — recorded **accepted-pending-route** per the verdict law (a6_confirmed is true and the route rejects).
- **a6_confirmed: true.**
- Reviewer identity: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution direction
  (CLAUDE.md), date 2026-09-28. Campaign base `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`;
  W4 review round 1 (campaign plan T-21).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-145-plutus-apps-use-case-multisig-state-mach/CU-145-plutus-apps-use-case-multisig-state-mach.abas`
  (sha256 `1c4e449b420be4f654b1aa1b3a2370a7296373b478053cc8d310c859870a138a`, verified this session)
- Source of record: `IntersectMBO/plutus-apps @ dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a`,
  `plutus-use-cases/src/Plutus/Contracts/MultiSigStateMachine.hs` — read in full this session
  (284 lines); its sha256 `880bd40f879da21d39881f5ff9152ff61f2f462a7ed75d74673b54a9e6c76b85`
  verified myself with `shasum -a 256` against the pinned corpus copy and against the ask's
  expected hash.

## Verdict header line

`unit_id=CU-145-plutus-apps-use-case-multisig-state-mach, language=adabasic, verdict=ACCEPT (accepted-pending-route), a6_confirmed=true`

## Six scored classes

### 1. Fidelity (blocking) — PASS

The source's on-chain policy is the generic state-machine runner over `transition`
(source `MultiSigStateMachine.hs:194-238`): four guarded/matched legs plus the `_ -> Nothing`
catch-all. Every leg is present in the artifact as its own `CASE` arm with a per-leg
rationale comment and a `REJECT`:

- `CASE ProposePayment` ↔ `(Holding, ProposePayment pmt) | isValidProposal currentValue pmt`
  (:197-204; `Value.leq` at :164-165) — artifact `.abas:108-113`; gap recorded (LIMITATIONS.md
  adabasic §bullet 2: value predicates pre-lock ABA-20, payload binding unattested ABA-20).
- `CASE AddSignature` ↔ `(CollectingSignatures pmt pks, AddSignature pk) | isSignatory pk
  params && not (containsPk pk pks)` (:205-213; helpers :151-154, :156-159; `mustBeSignedBy`
  :207; `pk:pks` :210) — artifact `.abas:114-118`; gap recorded (no AND/OR ABA-20, no
  traversal ABA-13).
- `CASE Cancel` ↔ `(CollectingSignatures payment _, Cancel)` with
  `mustValidateInTimeRange (ValidityInterval.from (paymentDeadline payment))` (:214-221, fence
  :215) — artifact `.abas:119-123`; gap recorded (datum-borne deadline unreadable — no USES/no
  DIM; full validity interval unspelled ABA-20). The artifact correctly does NOT accept this
  unguarded-but-fenced leg without its fence.
- `CASE Pay` ↔ `(CollectingSignatures payment pkh, Pay) | proposalAccepted params pkh`
  (:222-237; threshold :176-179; `lessThan (deadline-1)` :225; `mustPayToAddress` :228;
  value subtraction :229; ada zero-test :232-235) — artifact `.abas:124-128`; gap recorded.
- `CASE ELSE` ↔ the catch-all `_ -> Nothing` (:238) plus Input-decode failure (:114-127) —
  artifact `.abas:129-132`.

Constructor names mirror the source `Input` sum verbatim (`ProposePayment | AddSignature |
Cancel | Pay`, :114-127) — no leg dropped, no leg invented, no operator inverted. The
dead-helper claim is true: `grep -n "proposalExpired\|valuePreserved\|valuePaid"` over the
pinned source returns only the definition sites (:167-171, :181-186, :188-192) — no call sites
in the module, exactly as LIMITATIONS.md records. The no-minting-policy claim is true:
`grep -in "minting\|forwarding\|currencySymbol\|Policy"` over the source returns nothing, so
`purpose: spending` is correct (this is not a dual-purpose source, unlike sibling CU-142).
Posture is ABA-22 rung (b) fail-closed, one message per inexpressible leg, and the net
acceptance relation is stated in both the artifact's provenance comment (`.abas:91-99`:
"this validator accepts nothing … strictly stronger than the source") and LIMITATIONS.md
(ada section: "strictly stronger than the source") — accurate, since the source's acceptance
set is non-empty and the artifact's is empty.

### 2. Surface legality (blocking) — PASS

The entire code surface is 18 lines (enumerated by script this session; `.abas:101-135`), and
every form on it is sanctioned:

- `CONTRACT FamilyMultiSigStateMachine` / `TARGET PlutusV3` / `VALIDATOR Machine` /
  `SPENDING CONTEXT Ctx` / `END VALIDATOR` / `END CONTRACT` — the locked fixture
  `test/family/locked_fc01/family_vesting_claim.abas:1-2,5-6,14-15` (fixture sha256
  `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` re-verified this
  session, matches the style-guide pin).
- `SELECT CASE REDEEMER` / `CASE <Constr>` / `CASE ELSE` / `END SELECT` / `REJECT "…"` —
  the Phase 8 authority LD-A4 supplemental example, extracted verbatim this session from
  `PHASE8-DESIGN-ACTIONS.html` ("SELECT CASE REDEEMER / CASE Claim / ACCEPT / CASE Refund /
  REJECT \"refund is unavailable\" / CASE ELSE / REJECT \"unsupported redeemer\" / END SELECT";
  "SELECT CASE keeps an explicit CASE ELSE when totality requires it").
- Apostrophe comments — LD-A3 ("AdaBasic comments start with apostrophe or REM").
- No `USES` — sanctioned omission: LD-A3's DON'T is "importing a module no schema provides";
  no schema module for `MSState` resolves at this base, recorded in the artifact comment
  (`.abas:31-39`) and LIMITATIONS.md; identical posture in accepted precedent CU-144 (W1,
  `.abas` has no USES/DIM) and same-wave CU-142 (accepted-pending-route this round).

Token scan for pre-lock/foreign syntax (`WITH|MATCH|WHEN |TRANSACTION_|CONST|TYPE |ENUM|
CHOICE|FOR |WHILE|DO |FUNCTION|IMPORT|PARAMETER|LET |RANGE|*>|%|//` etc.) over the artifact:
zero hits. No cross-language leakage, no invented syntax, no pre-lock/locked mixing (ABA-19),
no embedded UPLC, no pseudo-imports (A7). The FC04 minting-shell caveat in the ask is not
triggered: this artifact contains no mint forms at all.

### 3. Idiomaticity (quality) — PASS

- Ladder shape and per-leg messages match the campaign's ABA-22 DO precedent CU-017
  (`.abas:37-65`: `SELECT CASE REDEEMER` / per-leg `REJECT "… cannot be verified"` /
  `CASE ELSE REJECT "unsupported redeemer"`) — verified against
  `CU-017-…-escrow-aiken.abas` this session; identical indentation ladder (SELECT at 4,
  CASE at 8, REJECT/comments at 12 — four-space indent per level, ABA-18).
- Naming follows ABA-17 and the family convention: `FamilyMultiSigStateMachine`
  (fixture `FamilyVestingClaim`; CU-142 `FamilyPlutusAppsGameStateMachine`; CU-144
  `FamilyMultiSig` — distinct, no collision), one PascalCase validator name `Machine`
  (fixture `Claim`, CU-142 `Game`, CU-144 `Unlock`), context `Ctx`.
- Rationale comments per arm citing source lines — the fixture's comment idiom (`.abas:9`)
  and ABA-10's spirit; one statement per line; byte scan: no tabs, no CR, no trailing
  whitespace, ASCII-only, 135 lines.
- No deviation from accepted precedent without justification: the only structural difference
  from CU-144 (SELECT CASE present vs absent) is forced by the source (CU-144's datum and
  redeemer are unit — its own comment records "no CASE to spell"; here `Input` is a
  four-constructor sum).

### 4. Honesty (blocking) — PASS

Every testable claim in SOURCE.md / LIMITATIONS.md (adabasic section) and the artifact's own
comment block was audited against reality; none credited as proof:

- Both sha256 pins verify (source and artifact) — commands and outputs below.
- Every line citation in the artifact comment block was checked against the source read:
  :56-68 module doc, :71-78 Payment, :87-92 Params, :95-103 MSState, :114-127 Input,
  :151-154/:156-159/:164-165 helpers, :169-171/:185-186/:191-192 dead helpers, :197-204 /
  :205-213 / :214-221 / :222-237 / :238 the five transition outcomes, :242-246 machine and
  isFinal, :244 `Nothing` thread token, :248-250 mkValidator, :252-257 typedValidator,
  :259-275 client/contract, :270-275 endpoints, :274 lock-seeds-Holding — all accurate.
- "No forwarding policy anywhere in the file" — grep-verified (zero hits).
- Dead helpers — grep-verified (definition sites only).
- Net-relation sentence present and correct in both LIMITATIONS.md and the artifact.
- LIMITATIONS.md exists with a substantive adabasic section (A10); no missing limitation I
  could find: each unexpressed source capability (value predicates, redeemer payload binding,
  AND/threshold logic, traversal, datum decode, validity interval, output-payment predicates,
  value arithmetic, ada zero-test, off-chain endpoints, runner continuity machinery, Params
  relocation declined with ABA-24(3) reasoning matching accepted CU-144) has an entry.
- VERIFICATION.md's adabasic diagnostic reproduces exactly (see class 6).

One imprecision, recorded as a non-blocking observation (F-1 below): the adabasic
lane-uncertainties note calls CU-142/CU-144 "W4 precedents" — CU-144 is a W1 precedent
(header `date: 2026-09-23`, `lane: w1-cu-144-adabasic`, verified this session). The citation
substance is accurate (CU-144 `.abas:36-44` records the identical Params dead-end; CU-142
records the identical undecodable-state no-USES/DIM posture), so this is a wave-label slip
in a controller-assembled companion note, not an overstated fidelity claim, missing
limitation, or fabricated verification datum. It does not meet the REJECT bar of rubric
class 4.

### 5. License/provenance (blocking) — PASS

Artifact header (`.abas:1-12`) carries all twelve A1 fields with correct values, verified
against SOURCE.md, the ask's corpus row, and my own hashes: unit-id CU-145-…, corpus-row
CC-0145, source-repo IntersectMBO/plutus-apps, source-commit dbafa0ffd…021a9a, source-path
plutus-use-cases/src/Plutus/Contracts/MultiSigStateMachine.hs, source-sha256 880bd4…6b85
(matched), license Apache-2.0 (matches the row; permissive — no GPL/AGPL hygiene issue,
A8), purpose spending (correct — single-purpose source, grep-verified no minting policy),
base-commit 2c2700dcc…c36f (matches the campaign pin), date 2026-09-28 (matches SOURCE.md),
lane w4-cu-0145-adabasic (unit-based lane id per ABA-24(2), same form as accepted CU-144's
`w1-cu-144-adabasic`). Reviewer field reads `queued (a senior review is pending; you never
self-accept)` — correct for a round-1 artifact per the ask (queued-plus-reviewer-id is only
for artifacts already through an earlier round; never self-filled per ABA-24(1)). Key
spellings are the campaign's established lowercase convention, identical to accepted CU-144
and same-wave CU-142; the style guide's ABA-02 block is illustrative and states the keys are
campaign metadata convention, not language syntax. SOURCE.md mirrors every field.

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md (adabasic section) records the command, exit 1, mechanical state
`parse-rejected-route-prelock`, and the first diagnostic at `…abas:102:1: [ABAS-E2101]
TARGET requires a dotted target na…` (fixed-width truncation; location, code, and exit all
match the full text). I reproduced the gate myself:

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-145-plutus-apps-use-case-multisig-state-mach/CU-145-plutus-apps-use-case-multisig-state-mach.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-145-plutus-apps-use-case-multisig-state-mach/CU-145-plutus-apps-use-case-multisig-state-mach.abas:102:1: [ABAS-E2101] TARGET requires a dotted target name
exit=1
```

Line 102:1 is `TARGET PlutusV3`. Control: the locked fixture itself fails identically on its
own TARGET line — `_build/install/default/bin/adabasic parse
test/family/locked_fc01/family_vesting_claim.abas` →
`family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires a dotted target name`, exit 1 —
so the rejection is the pre-lock route rejecting the locked-surface TARGET spelling (the
class of rejection the style guide's surface-baseline caveat describes), not an artifact
defect. Per A6 both conditions hold: every locked-surface form used is authority-sanctioned
(class 2 above), and the parse failure is reproduced and logged. a6_confirmed = true;
verdict recorded accepted-pending-route per the verdict law.

## Findings

- **F-1 (non-blocking, honesty-adjacent observation):** LIMITATIONS.md adabasic
  lane-uncertainties paragraph labels "W4 precedents CU-142/CU-144"; CU-144 is a W1 artifact
  (`CU-144-…-multisig.abas:9-11`: `date: 2026-09-23`, `lane: w1-cu-144-adabasic`). The
  precedents' cited content is accurate (CU-144 `.abas:36-44` Params dead-end; CU-142
  `.abas:33-42` undecodable-datum posture), so nothing is overstated about fidelity or
  verification; the wave label alone is imprecise. No artifact change required; recorded for
  the ledger.
- No blocking findings in any of the six classes.

## Checks run

1. `shasum -a 256` on the artifact (→ `1c4e449b…138a`, matches the ask) and on the pinned
   corpus source (→ `880bd40f…6b85`, matches the ask and SOURCE.md).
2. Full read of `MultiSigStateMachine.hs` (284 lines) — every header/LIMITATIONS/artifact
   line cite verified; `grep -n "proposalExpired\|valuePreserved\|valuePaid"` (definition
   sites only); `grep -in "minting\|forwarding\|currencySymbol\|Policy"` (zero hits).
3. `_build/install/default/bin/adabasic parse <artifact>` from the repo root — exit 1,
   `[ABAS-E2101] TARGET requires a dotted target name` at 102:1 (matches VERIFICATION.md).
4. Same route on the locked fixture `test/family/locked_fc01/family_vesting_claim.abas` —
   identical diagnostic class at its own TARGET line (2:1), exit 1; fixture sha256 re-verified
   against the style-guide pin.
5. Token scan of the artifact for pre-lock/foreign syntax (WITH/MATCH/WHEN/TRANSACTION_/
   CONST/TYPE/ENUM/CHOICE/FOR/WHILE/DO/FUNCTION/IMPORT/PARAMETER/LET/RANGE/`*>`/`%`/`//`/
   `(*`): zero hits. Byte scan (python): 7420 bytes, 135 lines, no tabs, no CR, no trailing
   whitespace, ASCII-only; code-surface enumeration (18 statements).
6. Phase 8 authority grep/extraction (`PHASE8-DESIGN-ACTIONS.html`): LD-A4 SELECT CASE
   supplemental example verbatim (SELECT CASE REDEEMER / CASE / REJECT "…" / CASE ELSE /
   END SELECT; "keeps an explicit CASE ELSE when totality requires it"); LD-A3 apostrophe/REM
   comment law.
7. Precedent reads: accepted CU-144 (W1) and CU-017 (pilot) `.abas` artifacts; same-wave
   CU-142 `.abas` and its w4-r1 review dossier (verdict header only, for convention
   consistency — this review's conclusions are independently derived from the rubric and
   authorities); `sections/adabasic.md` ABA-01..ABA-24; `REVIEW-RUBRIC.md`.
8. Companion hashes for the dossier SHA256SUMS (SOURCE.md, LIMITATIONS.md, VERIFICATION.md,
   artifact, corpus source).

## What I did NOT check

- Did not run `dune build`/`make` (forbidden by the ask); the prebuilt
  `_build/install/default/bin/adabasic` symlink was present and reproduced the recorded
  diagnostic exactly. Staleness of that binary relative to HEAD is untested and immaterial:
  the campaign judges the artifact against the base pin `2c2700dcc`, and the route's
  rejection of the locked surface is itself the documented A6 regime.
- Did not verify SOURCE.md's wave-level "90/90 provenance_ok" claim beyond this unit's two
  hashes (artifact + source), which do verify.
- Did not review the sibling-language artifacts (.cabol/.pascard/.karda/.clog) or their
  SOURCE.md/LIMITATIONS sections — out of scope for this adabasic dossier.
- Did not adjudicate the polarity of plutus `ValidityInterval.from`/`lessThan` beyond the
  source's own wording (their definitions live outside the pinned file); the artifact
  describes both fences in the source's terms and rejects both legs regardless, so no
  policy-bearing output depends on the reading.
- Did not credit any translator self-report: the controller-assembled SOURCE.md and
  LIMITATIONS.md claims were audited against reality as required, not taken as proof.
