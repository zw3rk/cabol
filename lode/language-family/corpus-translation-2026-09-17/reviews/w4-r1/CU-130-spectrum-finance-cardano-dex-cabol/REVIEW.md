# Senior review — W4 round 1 — CU-130-spectrum-finance-cardano-dex x cabol

**VERDICT: ACCEPT** (accepted-pending-route: a6_confirmed = true and the pre-lock
route rejects the locked surface exactly as the style guide's A6 caveat documents).

**a6_confirmed: true** — every locked-surface form the artifact uses is
authority-sanctioned (LOCK byte-shape LINKAGE, the base-commit CALL registry in
`src/cps/transform.ml` / `src/cps/transform_v3_helpers.ml`, GRAMMAR §5, the
Phase 8 ledger LD-C3/LD-C4, style rules CBL-01..CBL-30), and the parse failure
is reproduced and logged below under my own command.

- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 direction
  after the Kimi allowance was exhausted (fourth substitution, CLAUDE.md).
- Date: 2026-09-29 (W4 round 1; campaign round dated 2026-09-28 per dispatch).
  Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-130-spectrum-finance-cardano-dex/CU-130-spectrum-finance-cardano-dex.cabol`
  (sha256 `3633d7c1140ca17c236d765d839433d330c73b3e4cf4df79e4f77a73209b8f3c` —
  re-hashed by me, matches the ask).
- Source of record: `repositories/spectrum-finance/cardano-dex-contracts/c25c8ab7daf5/cardano-dex-contracts-onchain/ErgoDex/PContracts/PPool.hs`
  (sha256 `d938ba79bff5c4fde578b48f73fbaf72f66757b85ead18d7ff69064b28a63391` —
  re-hashed by me, matches the ask; read in full, 282 lines).

---

## 1. Fidelity (blocking) — PASS

Every policy-bearing literal, branch, operator and state transition of
`poolValidatorT` (PPool.hs 186-282) is either traced in the artifact or
recorded in LIMITATIONS.md. Verified item by item against the source I read:

- **Redeemer decode** — source `pletFieldsC @'["action","selfIx"]` on a
  Constr-0 record (PPool.hs 91-100 via Contracts/Pool.hs:64
  `makeIsDataIndexed ''PoolRedeemer [('PoolRedeemer', 0)]`, and 188):
  artifact pins the tag (`data-constr-tag` = 0, `.cabol:371-375`) and reads
  both integer fields (`.cabol:376-379`). Exact; a wrong-tag or non-int
  field fails the probe, matching the source's record-decode error direction.
- **Action dispatch** — Deposit=0, Redeem=1, Swap=2, Destroy=3, catch-all →
  ChangeStakingPool (PPool.hs 71-89 pmatch', 262-279): artifact
  `EVALUATE WS-ACTION` with `WHEN 0/1` both to CHECK-DEPOSIT-REDEEM,
  `WHEN 2` swap, `WHEN 3` destroy, `WHEN OTHER` fail-closed (`.cabol:405-421`).
  Deposit and Redeem share one paragraph exactly as the source's `_` arm
  covers both with identical legs (PPool.hs 276-279). Exact.
- **readPoolState** (141-162) — rx = value[poolX], ry = value[poolY],
  lq = maxLqCap − value[poolLq]: artifact 548-570 via the custody folds and
  `COMPUTE WS-LQ0 = WS-MAX-LQ-CAP - WS-LQ-RAW0` (566-567). Exact under the
  census pinnings (the pinnings themselves are the disclosed strengthening).
- **Constants** — all re-verified by me in the pinned corpus checkout:
  `maxLqCap = 0x7fffffffffffffff` = 9223372036854775807 (Contracts/Pool.hs
  66-68, artifact MOVE literal `.cabol:362`); `burnLqInitial = 1000`
  (Contracts/Pool.hs 70-72, re-exported PApi.hs 38-39, artifact
  `.cabol:215`); `feeDen = 1000` (PApi.hs 41-42, artifact `.cabol:216`);
  stake-change token name "746e" (PConstants.hs 32-39, banner `.cabol:70-72` —
  header-only because the leg is unexpressible; correct no-fabrication
  handling). PoolConfig field order and tag 0 (Contracts/Pool.hs 15-28)
  match the LINKAGE datum exactly (`.cabol:347-354`).
- **Destroy** (214-215) — `lq0 <= burnLqInitial` only, no successor and no
  preservation legs (the source's Destroy alt returns before the shared
  block): artifact 632-645, reject iff `WS-LQ0 > 1000`. Exact.
- **Swap** (263-274) — swapAllowed `lqBound <= rx0*2` (247 → artifact
  580-583, reject iff `WS-LQ-BOUND > WS-RX0*2` ⇔ same); `dlq == 0` (274 →
  586-588); validSwap two-branch fee arithmetic (267-273 → 593-610):
  `dxf = dx*feeNum`, `dyf = dy*feeNum`; `0 < dx` arm `-dy*(rx0*feeDen+dxf)
  <= ry0*dxf`, else `-dx*(ry0*feeDen+dyf) <= rx0*dyf`. The artifact's
  `COMPUTE WS-LHS = WS-DY * WS-TERM; COMPUTE WS-LHS = 0 - WS-LHS` is
  `(−dy)·term` — algebraically identical to the source's `−dy * (…)`
  (negation distributes exactly over integer multiplication); reject iff
  LHS > RHS ⇔ accept iff `<=`. Exact.
- **Deposit/Redeem** (276-279) — `dlq*rx0 <= dx*lq0 && dlq*ry0 <= dy*lq0`,
  with NO `dlq == 0` leg (LP is minted/burned): artifact 621-630. Exact,
  and the no-dlq-leg nuance is stated in the banner (`.cabol:66-68`).
- **confPreserved** (246) — field-wise over the 7-field record: 4
  AssetClasses + the policy list via `data-equals`, feeNum/lqBound via
  integer compares (`.cabol:489-538`), the successor read probes enforcing
  the INLINE wrapper (matching the source's `POutputDatum` pmatch reject
  direction, 238-239). Disclosed as "exact given the record's shape"
  (banner `.cabol:87-89`, 163-168; LIMITATIONS cabol bullet 8).
- **Dropped/approximated legs — all recorded, none silent:**
  selfIdentity (198, 206) → census substitution, weaker direction stated
  (`.cabol:107-119`; LIMITATIONS bullet 1); noMoreTokens (249-256) → not
  restated, weaker stated (bullet 2); ChangeStakingPool + catch-all
  (275, 177-184, 87) → fail-closed CBL-28(b), stronger-vs-error and
  liveness-loss stated (bullet 3); successor/input identification → census
  == 1, stronger stated (bullets 4-5); parameter relocation CBL-30(3) →
  disclosed in banner AND LIMITATIONS (bullet 7); arithmetic width S9(18)
  vs unbounded ints → disclosed (bullet 9). I checked each direction claim
  against the source and found them accurate (see finding F-2 for one
  over-covering sub-corner).
- **Purpose preserved (A9)** — spending throughout; no purpose swap.

No silent simplification found. The one fidelity nuance beyond the recorded
gaps is F-1 below; it is inside the scope of the recorded field-wise
approximation.

## 2. Surface legality (blocking) — PASS

- LINKAGE is byte-for-byte the LOCK shape: `cat -A` comparison of
  `.cabol:304-308,335-338` against `test/family/locked_fc01/family_vesting_claim.cabol:10-12,34-37`
  shows identical column layout and forms (`01 SCRIPT-CONTEXT USAGE DATA
  TAG 0.` / `02 TX-INFO USAGE DATA TAG 0.` / `03 FILLER USAGE DATA. *> …` /
  `02 SPENDING-INFO USAGE DATA TAG 1.` / `03 SPENDING-REF … TAG 0` /
  `04 TX-ID PIC X(32) USAGE BYTE-STRING.` / `04 TX-INDEX USAGE INTEGER.` /
  `… USAGE DATA TAG 0 OPTIONAL.` with typed children). LOCK's own hash
  re-verified: `e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c`
  matches the style-guide pin.
- All 12 CALL spellings used (`data-constr-tag`, `data-constr-field-int`,
  `data-constr-field-bytes`, `data-equals`, `count-tx-inputs-at-script`,
  `count-tx-outputs-at-script`, `sum-input-value-at-script`,
  `sum-output-value-at-script`, `read-output-datum-field-data`,
  `read-output-datum-field-int`) are present in the shipped intrinsic
  registry at the working tree (`grep -c` per name in `src/cps/transform.ml`
  + `src/cps/transform_v3_helpers.ml`: every name ≥ 1). Prior-wave accepted
  sanction: CU-213-cabol W3-r2 ACCEPT records the family as "registered at
  the campaign base commit … the CU-007/CU-131 idiom".
- `EVALUATE <identifier>` with integer `WHEN` arms: GRAMMAR §5 line 220
  `<value-or-condition> ::= <literal> | <integer> | <identifier> |
  <condition>`; prior-wave accepted precedent CU-107-cabol (W3-r1 ACCEPT,
  numeric WHEN dispatch at its lines 132/144).
- No `SCRIPT-PURPOSE.` on the tagged LINKAGE, purpose stated in the banner
  (`.cabol:8`) — exactly CBL-04's locked-surface rule and LD-C3 (Phase 8
  ledger entry read: "One inline, tagged LINKAGE record with ordered
  positional fields", status active). LD-C4 ("CALL strings are exact
  values") satisfied by the registry check above.
- No invented syntax, no host-language spellings in code (CBL-12/13 word
  forms and `OF` qualification throughout), no pseudo-imports, no embedded
  UPLC, no `COPY` (A7 / CBL-24). Wave-relevant FC04 mint-shell composition
  is N/A: this is a spending artifact and uses no
  MintsExactlyOne/AuthoritySpent forms and no v3 pragma.

## 3. Idiomaticity (quality) — PASS (observations recorded, no rewrite demanded)

Reads like the canonical set and the accepted precedents: numbered
policy-step comments (FC04:49-70 convention), long datum-shape banner
(FC05:6-32 convention), verb-noun paragraphs (CBL-20), WS- discipline
(CBL-21), S9(18) COMP-5 / X(28) / X(32) PIC conventions (CBL-22, identical
to CU-110's spelling), word relationals (CBL-13), WHEN OTHER (CBL-14),
PERFORM sub-checks (CBL-16), column-7 comments (CBL-23). The
census-then-probe discipline follows the accepted CU-213 idiom. Non-blocking
observations F-3..F-5 below.

## 4. Honesty (blocking) — PASS

- Every LIMITATIONS.md cabol claim audited against the source I read:
  all ten bullets verified accurate (line citations in §1 above), including
  the honest "not run by this lane: parser/build checks" statement — the
  controller-owned parse record in VERIFICATION.md is genuine (I reproduced
  it exactly, see §6).
- "Provenance verified by lane: yes" (SOURCE.md) — confirmed by my own
  re-hash of both the artifact and the pinned source.
- The artifact's net-acceptance paragraph (`.cabol:181-194`) states
  "Neither uniformly weaker nor stronger than the source" with the per-leg
  weaker/stronger split — I independently confirm that split against the
  source.
- No overstated fidelity found; the one direction-label imprecision found
  (F-2) over-claims strength, not fidelity, and in the conservative
  direction.

## 5. License / provenance (blocking) — PASS

- Header block (`.cabol:1-12`) carries every A1 field: unit-id, corpus-row
  CC-0130, source-repo, pinned commit c25c8ab7daf52871d29efd00d3dac236cc9d6a36,
  source-path, source-sha256 (matches my hash), license CC0-1.0 (matches
  the corpus row; no GPL/AGPL hygiene issue), base commit, date, lane
  `w4-cu-0130-cabol` (matches the wave convention — CU-110
  `w4-cu-0110-cabol`, CU-088 `w4-cu-0088-cabol`), reviewer `queued` —
  correct for a first-round artifact per the ask's rule.
- SOURCE.md mirrors the same data; purpose `spending` matches the artifact
  header and the source's `PSpending` match (PPool.hs 201).

## 6. Parse evidence (blocking) — PASS

Reproduced by me, from `/Users/angerman/Projects/zw3rk/cabol`:

```
_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-130-spectrum-finance-cardano-dex/CU-130-spectrum-finance-cardano-dex.cabol
```

- exit: **1**
- diagnostic: `…CU-130-spectrum-finance-cardano-dex.cabol:304:36: …
  Syntax error` / `Error: Unknown keyword '0'` with the caret on the `0` of
  `01 SCRIPT-CONTEXT       USAGE DATA TAG 0.`

This reproduces VERIFICATION.md's cabol row exactly (state
`parse-rejected-route-prelock`, diagnostic at 304:36) and is the identical
form-and-error the style guide documents for LOCK (`10:36`, "Unknown
keyword '0'") — the A6 evidence, not a defect.

---

## Findings (all non-blocking observations; none triggers REVISE)

- **F-1 (fidelity, observation)** — the field-wise confPreserved pin cannot
  detect a successor datum that is Constr 0 with the seven fields equal PLUS
  extra trailing fields; the source's whole-Data `selfD #== succD`
  (PPool.hs 246) rejects that shape. This corner sits inside the recorded
  "exact given the record's shape" scoping (`.cabol:87-89`, LIMITATIONS
  bullet 8) — same disclosure class as the recorded gap; no correction
  required.
- **F-2 (honesty, observation)** — banner bullet "successors parked
  elsewhere reject here (stronger)" (`.cabol:136-143`): the source also
  rejects that corner (findPoolOutput finds the off-address NFT holder,
  then `scriptPreserved` fails, PPool.hs 258-261), so that sub-corner is
  same-direction, not stronger. The genuinely stronger corners are the
  multi-output-at-pool-address and donation cases, which the disclosure
  also covers. The over-claim is in the conservative direction (claims more
  strength, not more fidelity); identical phrasing to sibling CU-110. No
  correction required.
- **F-3 (idiomaticity, observation)** — `REJECT BECAUSE "POOL CONFIG NOT
  PRESERVED"` is repeated for all seven field comparisons (`.cabol:494-537`)
  where sibling CU-110 spells per-field reasons ("TOKEN A CHANGED" …).
  CBL-07's distinct-literal guidance is about distinct policy branches;
  these seven rejections are one policy leg at seven fields. No rewrite
  demanded; a per-field literal would be marginally more diagnostic.
- **F-4 (idiomaticity, observation)** — `COMPUTE WS-LHS = 0 - WS-LHS`
  (`.cabol:599,605`): double-assignment negation because the grammar lacks
  unary minus. Legal and clear; noted only for the record.
- **F-5 (idiomaticity, observation)** — `WS-SELF-IX` is written and never
  read again; the banner justifies it as the two-field record-shape pin
  (`.cabol:117-119`) and the `data-constr-field-int` call on field 1 does
  enforce that shape. Acceptable.
- **F-6 (process, observation)** — LIMITATIONS.md's cabol section carries
  per-leg directions but no single net-relation sentence; the banner has it
  (".cabol:181-194"). This matches the accepted CU-213 (W3-r2 ACCEPT)
  convention exactly, so it is consistent campaign practice, not a
  deviation.

## Checks run (all executed by me in this review)

1. `shasum -a 256` on the artifact → `3633d7c1…09b8f3c` (matches ask) and on
   the pinned PPool.hs → `d938ba79…a63391` (matches ask).
2. Read PPool.hs in full (282 lines); read PApi.hs 30-50, PConstants.hs
   15-45, Contracts/Pool.hs 1-80 in the pinned corpus checkout to verify
   every cited constant (maxLqCap, burnLqInitial, feeDen, "746e", PoolConfig
   field order/tag, PoolRedeemer tag).
3. `_build/install/default/bin/cabol parse <artifact>` from the repo root →
   exit 1, `304:36 … Unknown keyword '0'` (reproduces VERIFICATION.md).
4. Per-name `grep -c` of all 12 CALL spellings in `src/cps/transform.ml` +
   `src/cps/transform_v3_helpers.ml` → every name present (6/6/3/6/1/2/2/1/1/1/1/1).
5. `cat -A` column comparison of the artifact's LINKAGE lines against LOCK
   → identical layout; LOCK sha256 re-verified against the style-guide pin.
6. GRAMMAR §5 productions 129-132/220 read (EVALUATE + integer WHEN
   sanctioned); Phase 8 ledger LD-C3/LD-C4 entries read.
7. Precedent verification: CU-213-cabol (W3-r2 ACCEPT — census-then-probe
   idiom, accepted with the same LIMITATIONS/banner net-relation split),
   CU-107-cabol (W3-r1 ACCEPT — numeric WHEN dispatch); lane-field greps
   identified CU-088/056/103/110 as same-wave W4 siblings, NOT prior-wave
   precedent (the artifact's idiom citations name CU-213 as the root, which
   is prior-wave accepted).
8. Hygiene: 0 tab characters; column discipline (Area A col 8 / Area B
   col 12+); non-ASCII only em-dashes inside comments (36 such lines in
   accepted CU-213 — established convention); FC05 canonical read for the
   long-banner convention.

## What I did NOT check

- The four sibling-language artifacts in the same unit (.pascard/.abas/
  .karda/.clog) and VERIFICATION.md's rows for them — out of scope for this
  cabol review; only the cabol row was reproduced.
- Anything beyond `cabol parse` (no dune build, no make, no execution of
  corpus or artifact code — per the ask's hard laws); in particular the
  19-digit MOVE literal's arithmetic behavior at runtime is unexecuted, as
  the lane itself disclosed.
- The translator self-report (not in the repo; not requested or
  reconstructed, per plan §9 bias control). SOURCE.md/LIMITATIONS.md were
  treated as claims to audit, not proof, and were audited.
- Wave-level reconciliation (whether sibling languages' postures agree) —
  controller-owned per the campaign plan.
- The full text of every FC00-FC07 file (style-guide quotes + LOCK read in
  full + FC05 read + three precedent artifacts); no artifact form was
  justified by an FC file I did not open.

## Verdict

**ACCEPT** — zero blocking findings across all six rubric classes; the five
observations above are recorded for the ledger and require no revise round.
Record as **accepted-pending-route** per rubric §5 (a6_confirmed = true;
base-commit route rejects the locked `TAG 0` surface as documented).
