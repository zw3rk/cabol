# REVIEW — CU-130-spectrum-finance-cardano-dex × adabasic (W4, round 1)

**Verdict: REVISE** — one exact correction (F-1: the artifact's header narrative
mis-attributes the continuity conjuncts to the source's ChangeStakingPool leg);
the artifact's enforced content (fail-closed ladder), surface, provenance and
parse evidence all stand.
**A6 determination: CONFIRMED** — every locked-surface form used is
fixture/authority-sanctioned, and the pre-lock parse rejection is reproduced by
me and logged in VERIFICATION.md (§6 below).

- Unit: CU-130-spectrum-finance-cardano-dex (corpus row CC-0130, AMM / DEX, CC0-1.0)
- Language: adabasic
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-130-spectrum-finance-cardano-dex/CU-130-spectrum-finance-cardano-dex.abas`
- Reviewer: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 direction
  after the Kimi allowance was exhausted (fourth substitution, CLAUDE.md); not
  the author lane
- Review date: 2026-09-28; campaign plan T-21, W4 review round 1
- Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`
  (six classes; verdict law ACCEPT | REVISE | REJECT; ≤2 revise rounds — this is
  round 1)
- Translator self-report: not seen, not requested, not reconstructed (bias
  control, plan §9). SOURCE.md / LIMITATIONS.md / VERIFICATION.md were audited
  against reality; nothing in them was credited as proof.

---

## 0. Hashes (verified by me, this session)

```
$ shasum -a 256 \
    examples/corpus-idiomatic/cardano-2026-08-29/CU-130-spectrum-finance-cardano-dex/CU-130-spectrum-finance-cardano-dex.abas \
    /Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/spectrum-finance/cardano-dex-contracts/c25c8ab7daf5/cardano-dex-contracts-onchain/ErgoDex/PContracts/PPool.hs
3c6cdd37703e3c12752f1337fec888104cbefd4831965cc650745cb2cbdf06cf  …CU-130-….abas
d938ba79bff5c4fde578b48f73fbaf72f66757b85ead18d7ff69064b28a63391  …PPool.hs
```

Both match the pins in the ask, the artifact header (:6) and SOURCE.md:9.
Locked fixture re-verified:
`964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9
test/family/locked_fc01/family_vesting_claim.abas` — matches the style-guide
pin (sections/adabasic.md:9). Source of record read in full (PPool.hs, 282
lines).

---

## 1. Fidelity (blocking) — PASS

The source (PPool.hs) is a Plutarch pool validator: PoolConfig record
(:34-48), PoolRedeemer {action, selfIx} (:91-100), action integers
Deposit=0/Redeem=1/Swap=2/Destroy=3/ChangeStakingPool=4 (:60, :71-75), total
action match (:77-89), selfIdentity = purpose ref == pelemAt-selfIx input ref
(:188-206), state from the spent output's value via readPoolState
(:141-162, liquidity = maxLqCap − negLq), Destroy when lq0 ≤ burnLqInitial
(:214-215), shared non-Destroy preamble forcing findPoolOutput (:216-233,
:238-239), and per-arm conjuncts Swap (:263-274), ChangeStakingPool (:275),
Deposit/Redeem (:276-279).

Traceability of every policy-bearing element:

| Source element | Disposition | Evidence |
|---|---|---|
| Datum-slot decode of PoolConfig (:186-188 first arg; PTryFrom :58) | SPELLED — `DIM PoolConfig AS PoolConfigDatum = Ctx.Datum` | artifact:109 |
| Redeemer action ladder (:60, :71-75, :214, :262-279) | SPELLED — `SELECT CASE REDEEMER` with five arms + `CASE ELSE` | artifact:111-148 |
| selfIdentity / selfIx input selection (:188-206) | GAP, recorded + disclosed in-file as shell deviation (1) | artifact:54-58; LIMITATIONS.md:42 |
| readPoolState reserves/liquidity (:141-162) | GAP, recorded | LIMITATIONS.md:44 |
| Destroy lq0 ≤ burnLqInitial = 1000 (:214-215; Contracts/Pool.hs:72) | GAP, recorded (constant spelling ABA-16/FAM-2) | LIMITATIONS.md:45 |
| findPoolOutput NFT==1 scan (:165-175, :221) | GAP, recorded | LIMITATIONS.md:46 |
| confPreserved / noMoreTokens / scriptPreserved (:246, :256, :261) | GAP, recorded (scoping defect → F-1) | LIMITATIONS.md:46 |
| swapAllowed lqBound ≤ rx0*2 (:247) | GAP, recorded | LIMITATIONS.md:46 |
| Swap invariant, feeNum·feeDen form, dlq==0 (:263-274) | GAP, recorded; header transcribes the inequality operators exactly | artifact:34-38; LIMITATIONS.md:47 |
| ChangeStakingPool mint check, head policy + "746e" (:177-184, :275) | GAP, recorded | LIMITATIONS.md:48 |
| Deposit/Redeem dlq·rx0 ≤ dx·lq0 ∧ dlq·ry0 ≤ dy·lq0 (:276-279) | GAP, recorded | LIMITATIONS.md:49 |
| Source fall-through (any int outside 0..3 → ChangeStakingPool, :77-89) | Deviation (CASE ELSE REJECT), disclosed in-file + LIMITATIONS, net acceptance unchanged (both reject) | artifact:59-62,143-147; LIMITATIONS.md:43 |
| Purpose spending (PSpending :201) | Preserved: `SPENDING CONTEXT Ctx` + header `purpose: spending` | artifact:8,104 |

Posture: ABA-22 rung (b) fail-closed, one REJECT message per inexpressible
leg — the exact CU-017 DO shape (`reviews/…` precedent artifact read this
session). Net-relation sentence present and directionally correct: "this
validator accepts nothing -- strictly stronger than the source"
(LIMITATIONS.md:41; accepts-∅ ⊂ source-acceptance ⇒ stronger under the
campaign convention, cf. ABA-22 CU-084 fail-open = weaker).

Constants verified against the pinned checkout (read-only):
`feeDen = 1000` at PApi.hs:42 (grep output shown §5); `maxLqCap =
0x7fffffffffffffff` at Contracts/Pool.hs:68; `burnLqInitial = 1000` at
Contracts/Pool.hs:72; `poolStakeChangeMintTnValue = "746e"` at PConstants.hs:33
(inside the cited :32-39). Every citation in the artifact's header checks out.

Datum-slot mapping (the lane's recorded uncertainty, LIMITATIONS.md:53) is
**resolved in the artifact's favor by the pinned repo itself**:
`cardano-dex-contracts-onchain/test/Tests/Pool.hs:82` —
`evalWithArgs (wrapValidator PPool.poolValidatorT) [pcfg, poolRedeemToData,
cxtToData]` — the PoolConfig rides the wrapped validator's first (datum)
argument; `ErgoDex/PContracts/PValidators.hs:35` applies `wrapValidator`
without a config parameter. The header's claim "whose first argument
(PoolConfig) occupies the spent UTxO's datum slot" (artifact:46-48) is
correct; the honestly-recorded uncertainty costs nothing.

## 2. Surface legality (blocking) — PASS

Every syntactic form in the file, with sanction:

| Form (artifact line) | Sanction |
|---|---|
| apostrophe comments throughout | fixture:9; ABA-02/LD-A3 |
| `CONTRACT FamilySpectrumPool` (:99) | fixture:1; ABA-01, ABA-17 |
| `TARGET PlutusV3` (:100) | fixture:2; ABA-03 |
| `USES PoolConfigDatumV1` (:101) | fixture:3 shape; ABA-03 one-module-per-line |
| `VALIDATOR Pool` (:103) | fixture:5; ABA-04 |
| `SPENDING CONTEXT Ctx` (:104) | fixture:6; ABA-04 |
| `DIM PoolConfig AS PoolConfigDatum = Ctx.Datum` (:109) | fixture:7; ABA-07 |
| `SELECT CASE REDEEMER` / `CASE <Ident>` / `CASE ELSE` / `END SELECT` (:111-148) | LD-A4 supplemental shape; ABA-12 |
| `REJECT "…"` (×6) | LD-A4 / ABA-06 quoted message |
| `END VALIDATOR` / `END CONTRACT` (:149-150) | fixture:14-15; ABA-01 |

No `WITH`, no `MATCH/WHEN`, no builtins, no `CONST`, no loops, no invented
context fields; the only context projection used is `Ctx.Datum` (fixture:7).
Not the known FC04 mint-form pitfall — this is the canonical spending shell.
Naming follows ABA-17 (`Family<Unit><Phrase>`, PascalCase role, `Ctx`);
header keys are lowercase, the universal accepted-campaign spelling (all 90+
`.abas` artifacts surveyed, incl. accepted CU-017; ABA-02's capitalized DO
block is superseded by that precedent, not deviated from).

## 3. Idiomaticity (quality) — ONE FINDING (F-1)

Structure, layout (4/8/12-space ladder), message style
("deposit cannot be verified" etc.) and stand-in `USES PoolConfigDatumV1`
match the accepted CU-017 reject-ladder precedent and the campaign's
`<Name>DatumV1` module-stand-in convention (surveyed: VestingDatumV1,
EscrowDatumV1, ConfigV1, …). F-1 below is a record-precision defect in the
narrative comments, with an exact rewrite.

## 4. Honesty (blocking) — PASS

Every testable claim audited: sha pins true (§0); purpose spending true;
"accepts nothing" true (every arm + CASE ELSE is REJECT); all six ABA-20 gap
citations true against PPool.hs and the sibling constant files; "parse route
not run by the lane … reported as not run" (LIMITATIONS.md:51) is honest and
matches the controller-owned VERIFICATION.md; the datum-slot uncertainty was
recorded rather than asserted, and resolves in the artifact's favor (§1).
No overstated fidelity, no missing limitations, no fabricated verification
data. The one inaccuracy found (F-1) over-states the *source's* conjunct
structure for one leg — it does not over-state the artifact's own fidelity
(nothing is claimed to be enforced), so it is not a class-4 REJECT; it is a
repairable record defect, consistent with how W3 handled citation-accuracy
defects (REVISE with exact correction; `reviews/w3-r1/CU-013-…-adabasic/`).

## 5. License/provenance (blocking) — PASS

Header carries all A1 fields: unit-id, corpus-row CC-0130, source-repo,
source-commit c25c8ab7daf52871d29efd00d3dac236cc9d6a36, source-path,
source-sha256 (verified), license CC0-1.0 (row license; CC0 poses no hygiene
issue), base-commit 2c2700dcc…, date 2026-09-28, lane `w4-cu-0130-adabasic`,
`reviewer: queued` — correct for a first-round artifact (ABA-24(1): filled
only by the controller after ACCEPT). SOURCE.md consistent with the header.

## 6. Parse evidence (blocking) — PASS (A6 confirmed)

Command run by me from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/adabasic parse \
    examples/corpus-idiomatic/cardano-2026-08-29/CU-130-spectrum-finance-cardano-dex/CU-130-spectrum-finance-cardano-dex.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-130-spectrum-finance-cardano-dex/CU-130-spectrum-finance-cardano-dex.abas:100:1: [ABAS-E2101] TARGET requires a dotted target name
$ echo $?
1
```

Exit 1, diagnostic at 100:1 (`TARGET PlutusV3` — the locked spelling the
pre-lock route rejects, exactly as the style guide's verification protocol
predicts for locked-surface artifacts at this base). VERIFICATION.md:23-28
records exit 1, mechanical state `parse-rejected-route-prelock`, and this
same diagnostic line — **my reproduction matches the on-disk record
byte-for-byte**. (Note for the controller: the ask's paraphrase of the first
diagnostic line read "TARGET requires a )"; the actual tool output — mine and
VERIFICATION.md's — is "TARGET requires a dotted target name". The on-disk
record is the faithful one; no artifact defect.) Since every form is
sanctioned (§2) and the rejection is reproduced and logged, A6 is confirmed:
`accepted-pending-route` is in order once F-1 is corrected.

---

## Findings

### F-1 (REVISE, class 3 record precision; rubric classes 1/4 unaffected) — continuity conjuncts mis-attributed to the ChangeStakingPool leg

Artifact header lines 28-33:

> "Every other leg must find a successor output holding exactly one pool NFT
> (findPoolOutput, :165-175), preserve the config datum (:235-246) and the
> script address (:258-261), keep the token count of the value (:249-256) and,
> for swaps only, stay above the floor lqBound <= reservesX * 2 (:247)."

In the source, the ChangeStakingPool arm's `valid` is **only**
`poolCheckStakeChange # conf # txinfo'` (PPool.hs:275). `confPreserved`
(:246), `noMoreTokens` (:256) and `scriptPreserved` (:261) are computed in the
shared non-Destroy preamble (:216-261) but are **not conjuncts** of that arm's
result. What does bind for ChangeStakingPool: `selfIdentity` (:206), the
forced `findPoolOutput` NFT scan (:221, error-traced "Pool output not found"),
and the `POutputDatum` pmatchC forcings (:238-239). So of the four claims in
the quoted sentence, only the NFT-scan one holds for that leg; three are
false for it. The summary at artifact lines 83-85 ("The source accepts a
spending execution exactly when the self-identity check, the successor
continuity checks and the selected leg's invariant all hold") repeats the
over-inclusion, and LIMITATIONS.md:46's successor-continuity bullet is
unscoped the same way. The sibling cardalog lane recorded the correct
structure in the same LIMITATIONS.md (:92: "The ChangeStakingPool arm
deliberately carries no confPreserved/scriptPreserved conjunct in the source
itself (migration is its purpose; only the findPoolOutput preamble binds
it)") — the adabasic record should match it. This is a future-port hazard
(whoever later gains output-datum comparison would over-constrain a stake
change) and, by the campaign's record-accuracy law (ABA-21 closing sentence;
t17-r3 B-1 analogy), review-blocking; it is not dishonesty — the per-leg
sentence in the same header states the correct ChangeStakingPool requirement.

**Exact correction** (one sentence rewritten, one summary clause scoped, one
LIMITATIONS bullet scoped; no enforced-content change):

1. Artifact lines 28-33, replace with e.g.:
   `' burnLqInitial (1000, Contracts/Pool.hs:72). Every other leg runs a`
   `' shared preamble that forces a successor output holding exactly one`
   `' pool NFT (findPoolOutput, :165-175, :221; error-traced) and`
   `' hash-carried output datums on both sides (:238-239); Swap and`
   `' Deposit/Redeem additionally require the config datum preserved`
   `' (:235-246), the script address (:258-261) and the value token count`
   `' (:249-256), with the lqBound <= reservesX * 2 floor for swaps only`
   `' (:247). ChangeStakingPool's only result conjunct is the mint check`
   `' (:275) -- migration is its purpose.`
2. Artifact lines 83-85, scope the summary, e.g. append: `'(for
   ChangeStakingPool, only the forced successor scan and the mint check)`.
3. LIMITATIONS.md:46, scope the bullet: the config-datum/script-address/
   token-count equalities bind Swap and Deposit/Redeem (:246, :256, :261,
   :274, :279); ChangeStakingPool's conjunct is only the mint check (:275)
   with the preamble's forced NFT scan and datum matches.

### F-2 (observation, non-blocking, controller data hygiene)

The ask's quoted first diagnostic line ("TARGET requires a )") does not match
the tool's actual output; VERIFICATION.md matches my reproduction exactly
(§6). No artifact defect; recorded so the gate data is exact.

### F-3 (observation, non-blocking, out of scope for this artifact)

In the same LIMITATIONS.md, the karda section (:66) writes "Net acceptance
relation: strictly weaker than the source" while describing an admits-no-spend
fail-closed posture — the direction word is inconsistent with the adabasic
(:41) and cardalog (:74) sections ("stronger") for the same relation. A
controller cross-lane reconciliation item; not scored against this artifact.

### F-4 (observation, non-blocking, resolves a recorded uncertainty)

The lane's datum-slot uncertainty (LIMITATIONS.md:53) is resolved by
`test/Tests/Pool.hs:82` (`[pcfg, poolRedeemToData, cxtToData]` to
`wrapValidator PPool.poolValidatorT`) and `PValidators.hs:35`: the
PoolConfig does ride the datum argument; no ABA-24(3) relocation was needed,
as the artifact already states.

---

## Checks run (this session, all by me)

1. `shasum -a 256` on the artifact and PPool.hs — both match pins (§0).
2. `_build/install/default/bin/adabasic parse <artifact>` from the repo root —
   exit 1, `[ABAS-E2101] TARGET requires a dotted target name` at 100:1 (§6).
3. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` —
   matches style-guide pin 964b9604….
4. Read in full: PPool.hs (282 lines), the artifact (151 lines), SOURCE.md,
   LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/adabasic.md,
   the locked fixture, the CU-017 adabasic precedent artifact.
5. Corpus constant verification (grep/sed, read-only): PApi.hs:42 feeDen=1000;
   Contracts/Pool.hs:68 maxLqCap=0x7fffffffffffffff, :72 burnLqInitial=1000;
   PConstants.hs:33 "746e" (within cited :32-39).
6. Corpus repo grep `poolValidatorT` → Tests/Pool.hs:82 arg order,
   PValidators.hs:35 wrap (§1, F-4).
7. Convention survey across all 100 `.abas` artifacts: lowercase header keys
   universal; `<Name>DatumV1` stand-in modules; 66 files use `CASE ELSE`;
   CU-017 ladder layout identical to this artifact's.
8. Hygiene (perl scan): no tabs, pure ASCII, no trailing whitespace, final
   newline present; `wc -l` = 150 + final line.

## What I did NOT check

- The unit's four sibling-language artifacts (cabol/pascard/karda/cardalog):
  per-artifact review; their LIMITATIONS sections were read only as context.
- Any compilation beyond the named parse command (no dune build/make, per the
  ask); I did not verify that `_build/install/default/bin/adabasic` (symlink
  to the default build, dated Sep 28 17:32) was itself built at the campaign
  base commit — VERIFICATION.md calls it a snapshot copy and my output
  matches its record, which is the evidence A5/A6 require.
- sha256 of the sibling constant files (PApi.hs, PConstants.hs,
  Contracts/Pool.hs): only PPool.hs is the hash-pinned source of record; the
  constants were read from the same pinned checkout path (same caveat the
  cardalog lane recorded at LIMITATIONS.md:92).
- The FC00-FC07 example files individually (the style guide quotes them; the
  fixture + LD-A4 shapes are the legality test for a locked-surface
  artifact).
- No campaign ledger (campaign.lock.json, catalogue-map.jsonl, units.jsonl,
  coverage.jsonl, review-log.jsonl, STATUS.md) was read or touched.

## Verdict record

REVISE — round 1 of ≤2. Exact corrections: F-1 items 1-3. On application of
F-1 (comment/record wording only; enforced content, surface, provenance and
parse evidence unchanged), the artifact is ACCEPT-eligible as
`accepted-pending-route` (A6 confirmed).
