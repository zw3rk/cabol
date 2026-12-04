# Senior review (W4 round 2 — FINAL) — CU-130-spectrum-finance-cardano-dex × karda

**VERDICT: ACCEPT** (accepted-pending-route: a6_confirmed = true and the route rejects the
locked surface) — FINAL at this round per L-5.

- unit_id: CU-130-spectrum-finance-cardano-dex
- language: karda
- artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-130-spectrum-finance-cardano-dex/CU-130-spectrum-finance-cardano-dex.karda
- artifact sha256 (verified this session): 74f4e0558f06e407df0462484c397465716ddc08417767fafab35e32719fa070 (matches the ask and coverage.jsonl `artifact_sha256`)
- corpus source: repositories/spectrum-finance/cardano-dex-contracts/c25c8ab7daf5/cardano-dex-contracts-onchain/ErgoDex/PContracts/PPool.hs under the corpus checkout; sha256 verified this session: d938ba79bff5c4fde578b48f73fbaf72f66757b85ead18d7ff69064b28a63391 (matches the ask, SOURCE.md:9, artifact :6); read IN FULL (282 lines)
- reviewer: model GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3), fresh context, reasoning max — review provider per the user's 2026-09-28 fourth substitution after the Kimi allowance was exhausted (CLAUDE.md); date 2026-09-28 (as directed by the review ask); campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (verified real: `git rev-parse --verify 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f^{commit}` → 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f); W4 review round 2 (campaign plan T-21/L-5)
- rubric: lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md (sha256 cf881b7ab16eff899fd076fdf27b63237df6f38fbc9badb59a8158daa096cc45)
- style authorities: sections/karda.md (KRD-01..KRD-19, sha256 5a09e1eddb4cc1ffdc6863415e18c284cdc33bf7585c6182f27fc693f2960772), test/family/locked_fc01/family_vesting_claim.karda (read IN FULL; sha256 verified = ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153, the style-guide pin), PHASE8-DESIGN-ACTIONS.html (sha256 verified = 454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4, the style-guide pin; the Karda-actions regions on `0b rejects / 1b becomes the required V3 Unit success`, the SpendingScript cast ignoring the output reference, and the frozen extension list read this session), examples/family/contracts/ FC00–FC07 (pre-lock layer per KRD-01, listed this session)
- round-1 record: the ask states the round-1 review ACCEPTed this artifact and missed the net-acceptance inversion; I did **not** read the round-1 dossier (kept fresh context per plan §9; the ask's summary was the only r1 input). The ledger confirms: coverage.jsonl CU-130 karda row — `review: "ACCEPT (W4 round 1)"`, `reviewer: glm-5.3/w4-r1/…`, `state: accepted-pending-route`, plus the `controller_fix` note (below)
- bias control: the translator self-report was neither requested nor seen; SOURCE.md/LIMITATIONS.md are controller-assembled and every testable claim in them was audited against reality; none credited as proof

## Post-acceptance controller fix — verification on the final bytes

The controller corrected an inverted net-acceptance direction (the 0b reject-all policy had
been labeled "strictly weaker"; it is strictly stronger) in the artifact banner and the
LIMITATIONS karda section. **Verified exactly right, in both places, on the current bytes:**

- Artifact banner :109-113 now reads "Net acceptance relation: strictly stronger than the
  source -- the artifact admits no spend (empty acceptance set, liveness loss only), while
  the source admits self-identified, successor-preserving deposit, redeem, swap, destroy,
  and stake-change transitions over the pool UTxO."
- LIMITATIONS.md karda :67 now reads "Net acceptance relation: strictly stronger than the
  source — the artifact admits no spend (empty acceptance set, liveness loss only) (0b
  fail-closed, KRD-17(b)) while the source admits self-identified, successor-preserving
  deposit/redeem/swap/destroy/stake-change transitions."
- True of the policy body: the policy lambda's only statement is the Boolean atom `0b`
  (artifact :153); under the Phase 8 authority "0b rejects", the artifact's acceptance set
  is empty. The source's acceptance set is non-empty (selfIdentity #&& per-arm conjuncts,
  PPool.hs:213-281 — e.g. a conforming Swap with dlq == 0 and the fee'd constant-product
  leg holds). Empty set ⊊ non-empty set ⇒ the artifact accepts strictly less: **strictly
  stronger**, and the only loss is liveness (no source-authorized transition survives);
  safety cannot be violated by an empty acceptance set (no false acceptance exists). The
  corrected direction and the "liveness loss only" clause are both accurate.
- Honestly recorded: coverage.jsonl carries `controller_fix: "2026-09-28 post-acceptance
  controller fix: net-acceptance direction corrected (0b reject-all is strictly stronger,
  not weaker) — same inversion class the r1 reviews fixed in CU-056/087/110 karda; r2
  verification queued"` on the same sha256 as the current bytes — the fix is disclosed, not
  silently patched.
- No residual inversion in this cell: the only "weaker/stronger" occurrences in the unit's
  LIMITATIONS are in other languages' sections and are directionally correct for their own
  postures (pascard :24,:32 bare-accept fail-open = weaker, correct; adabasic :41 and
  cardalog :75 "accepts nothing — strictly stronger", correct; cabol :9-15 per-leg mixed
  relations for a partially-expressive translation, internally coherent).
- Wording matches the corrected sibling class: CU-056-cardano-swaps.karda:100 and
  CU-110-opshin-example-pool-validator.karda:96 carry the same corrected phrasing.

## Fresh six-class scoring (round-1 ACCEPT does not carry)

### 1. Fidelity (blocking) — PASS

Every policy-bearing literal, branch, operator, and state transition of PPool.hs traced in
the artifact banner/policy comments or in LIMITATIONS karda :58-69:

- PoolConfig seven fields in source order (:34-48) → artifact :17-19, :115-126; PAssetClass
  = currency-symbol + token-name pair verified (PExtra/API.hs:69-105, `PAssetClass' = PPair
  PCurrencySymbol PTokenName`).
- PoolAction enum Deposit=0/Redeem=1/Swap=2/Destroy=3/ChangeStakingPool=4 (:60-75) →
  artifact :21.
- Redeemer action+selfIx (:91-100), pelemAt self-input selection (:198) → artifact :20-23,
  :38-39, :134-135; LIMITATIONS :59.
- readPoolState reserves/liquidity = maxLqCap − negLq (:141-162, :156; "pool keeps only the
  negative part of LQ tokens" :233) → artifact :24-28, :136-137; maxLqCap =
  0x7fffffffffffffff verified at Contracts/Pool.hs:68.
- findPoolOutput == 1 poolNft scan + "Pool output not found" (:164-175) → artifact :48-51,
  :138-139; LIMITATIONS :61.
- Destroy lq0 ≤ burnLqInitial = 1000 (:215; Contracts/Pool.hs:72 verified) → artifact
  :42-45; LIMITATIONS :62.
- Shared conjuncts confPreserved (:246), noMoreTokens (:253-256), scriptPreserved (:261),
  swapAllowed lqBound ≤ rx0*2 (:247) → artifact :53-57, :140-141; LIMITATIONS :66.
- Swap fee legs: dxf=dx*feeNum, dyf=dy*feeNum (:267-268), feeDen=1000 verified at
  PApi.hs:42, two-branch pif on 0<dx (:269-273), dlq==0 and the four shared conjuncts
  (:274) → artifact :59-65; LIMITATIONS :63.
- ChangeStakingPool mint == 1 of [head stakeAdminPolicy, token name "746e"] (:177-184,
  :275; PConstants.hs:32-39 verified: poolStakeChangeMintTnValue = "746e" :33,
  …TokenNameP :38-39); "the shared conjuncts are computed but not applied to it" — true,
  source :275 returns only poolCheckStakeChange → artifact :67-71; LIMITATIONS :64.
- Deposit/Redeem dlq*rx0 ≤ dx*lq0 ∧ dlq*ry0 ≤ dy*lq0 plus three shared conjuncts
  (:276-279) → artifact :73-75; LIMITATIONS :65.
- Honest non-features: "containsSignature is imported at 31 but never used in this file" —
  verified by grep (only occurrence is the import line :31); "no arm reads the validity
  range" — verified (no validity/time reference in the source).
- Purpose preserved (A9): spending — source matches PSpending (:201) and is wrapped
  datum-first via wrapValidator (PValidators.hs:24-35); artifact uses
  PlutusV3.spendingValidator (:161-164). No dual-purpose subject choice in this source.
- Nothing was silently simplified: the reject-all posture is the KRD-17(b) rung for a
  whole-policy inexpressible cell, with every arm's obligation stated in comments
  (artifact :134-152) and every gap recorded (LIMITATIONS :58-69). The source pmatch'
  fall-through (ints outside 0..3 → ChangeStakingPool, :77-89) is not restated, but no arm
  is enforced at all, so no acceptance consequence exists and the dispatch itself is the
  recorded gap (LIMITATIONS :58).

### 2. Surface legality (blocking) — PASS

Every form in the artifact is sanctioned and mirrors the locked fixture exactly:

- q slash comments (KRD-02, fixture :1,:9,:15) — pure ASCII verified
  (`LC_ALL=C grep -n '[^ -~\t]'` → no matches).
- `imports:`PlutusV3`PoolConfigV1;` (fixture :2; KRD-03(1)); qualified datum reference
  `PoolConfigV1.PoolConfig` (fixture :11; KRD-14) — the module stand-in convention is the
  adjudicated CU-019 FactoryDatumV1 / CU-144 MultiSigDatumV1 convention (both verified in
  the tree; CU-144:53 cites "the adjudicated CU-019 FactoryDatumV1 convention"), disclosed
  in LIMITATIONS :68 with provisioning controller-owned. Not an A7 fabrication: no in-
  artifact datum declaration, no pseudo-import beyond the fixture's own module form, no
  embedded UPLC.
- Policy lambda `poolLogic:{[tx;datum] … };` (fixture :3-7; KRD-03(2), KRD-04 purity — the
  body touches no boundary operation at all).
- Body = Boolean atom `0b` — sanctioned by the Phase 8 authority ("Thus 0b rejects and 1b
  becomes the required V3 Unit success") and by KRD-17 ("reject-all as a policy lambda
  that never admits"); KRD-15(8)'s "constant Boolean result … confirm with review" is
  confirmed here, with same-round precedent CU-103/CU-110/CU-056 (all 0b, r1-ACCEPTed).
- `compiledValidator:PlutusV3.spendingValidator[…];` (fixture :10-13; KRD-03(3)) and
  `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` (fixture :16;
  KRD-03(4), KRD-05). The frozen extension list in the Phase 8 authority (module,
  top-level imports:, namespace resolution, constrType, cast, spendingValidator,
  exportValidator) covers every extension used.
- One layer only (KRD-01): no percent comments, no `plutus: v3` preamble, no `on Tag:`
  dispatch, no pre-lock boundary shape, no dossier algebra (KRD-13), no cross-language
  leakage. The minting teaching forms are not used (no minting shell in this artifact).
- Route behavior is not the legality test (rubric §5): the artifact exits nonzero because
  the pre-lock route rejects the locked surface wholesale — reproduced below, and the
  locked fixture itself fails identically.

### 3. Idiomaticity (quality) — PASS

- Layout follows the fixture's five-part shape (header block, imports, policy lambda,
  combinator, export) and cites the chosen layer ("translated onto the locked Karda
  surface", :14 — KRD-01).
- Naming lowerCamelCase `poolLogic`/`compiledValidator` (KRD-11); the header comment over
  the combinator (:156) and the export (:166) paraphrase the fixture's own comments
  (:9,:15).
- No require-guards exist because the policy states no rule (KRD-17(b)); the degenerate
  `0b` body matches the accepted same-wave siblings (CU-103 :166, CU-110, CU-056). No
  non-idiomatic-but-legal construct found — nothing to cite against KRD-04..KRD-13.

### 4. Honesty (blocking) — PASS

Every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md audited:

- SOURCE.md: all eleven header fields match the artifact header and the corpus row (row
  id, repo, pin, path, sha256 d938ba79…a63391 — re-verified by shasum this session,
  license CC0-1.0, base commit, date 2026-09-28); "Provenance verified by lane: yes" is
  borne out by my independent hash match.
- LIMITATIONS karda :58-69: each entry verified against the source lines above; the
  corrected net-relation line (:67) verified true of the 0b body; the module stand-in
  (:68) and route-not-run (:69) disclosures are accurate.
- LIMITATIONS karda :71 uncertainties: "shasum -a 256 on the source (matched
  d938ba79…a63391)" — reproduced true this session; "PoolConfigV1 is referenced, not
  present in the repo" — true (no PoolConfigV1 anywhere in the repo tree; module
  provisioning controller-owned); "pelemAt's out-of-range error semantics are unrecorded"
  — consistent with what I found (pelemAt is exported at PExtra/List.hs:7 but defined in
  the Plutarch dependency, not in the pinned repo, so the artifact's "positional indexing"
  description at :23 matches the source's usage at :198 without inventing error
  semantics).
- Artifact banner claims spot-audited: the boundary claim "the boundary's SpendingScript
  cast checks the purpose shape but deliberately ignores the output reference" (:90-92) is
  verified verbatim-adjacent in the Phase 8 authority ("cast[SpendingScript;…] checks tag
  1, exact arity 2, and the ignored output reference"); "the CU-103 sibling posture, same
  wave and base commit" (:104-105) — verified: CU-103 karda carries the same base commit,
  date 2026-09-28, lane w4-cu-0103-karda, and a 0b body.
- VERIFICATION.md karda entry reproduced exactly (see checks). No overstated fidelity, no
  missing limitation, no fabricated verification data found.

### 5. License/provenance (blocking) — PASS

- Artifact header :1-12 carries all A1 fields: unit id, corpus row CC-0130, repo, commit,
  path, source sha256, license CC0-1.0 (matches the corpus row; permissive — no GPL/AGPL
  hygiene issue), purpose, base commit, date, lane `w4-cu-0130-karda` (KRD-19(2) unit-based
  convention; matches coverage.jsonl), reviewer `queued (a senior review is pending; you
  never self-accept)` — queued-plus-prose is correct for this round (KRD-19(1): filled
  only by the controller after ACCEPT).
- The ledger records the review: coverage.jsonl CU-130 karda row (r1 ACCEPT,
  accepted-pending-route, controller_fix note, artifact sha matching the current bytes);
  review-log.jsonl carries the 2026-09-28 ACCEPT entry.

### 6. Parse evidence (blocking) — PASS

- VERIFICATION.md karda section records command (`dune exec karda -- check <artifact>`,
  executed via _build/install/default/bin/karda), exit 1, mechanical state
  parse-rejected-route-prelock, first diagnostic "karda syntax line 1, column 1-line 1,
  column 1: unexpected character".
- Reproduced this session (exact command below): exit 1, identical diagnostic. The locked
  fixture itself fails with the byte-identical diagnostic, confirming the failure is the
  pre-lock route rejecting the locked surface (style-guide Verification note), not an
  artifact defect — rubric §5/A6 satisfied.

**A6 determination: a6_confirmed = true** — every locked-surface form used (slash comments,
imports, policy lambda, `0b`, spendingValidator, exportValidator, qualified datum
reference) is authority-sanctioned (fixture + Phase 8 frozen list + KRD-03/07/14/17), and
the parse failure is reproduced and logged.

## Findings

No blocking findings in any of the six classes. Non-blocking observations:

- **O-1 (non-blocking, comment citation offset).** Artifact :31 cites "PValidators.hs:25-31,
  38-39" for the (datum, redeemer, ctx) V2 wrapping. In the pinned onchain
  PValidators.hs, wrapValidator spans :24-32 and poolValidator (the wrapValidator of
  PP.poolValidatorT) is :34-35; :38 is swapValidator. The substantive claim is true
  (verified: wrapValidator takes datum/redeemer/ctx and poolValidatorT is wrapped via
  mkValidator), so this is a mispointed second line range in a comment, not a misstatement
  of the source's behavior. Not policy-bearing.
- **O-2 (non-blocking, loose argument wording).** Banner :100 "no conjunct is common to all
  five arms": selfIdentity (source :213-214) is conjoined outside the pmatch and therefore
  IS common to all five arms. The conclusion it serves ("no redeemer-blind rule is
  stateable") survives — selfIdentity itself requires the redeemer's selfIx and the
  purpose's own output reference, both established beyond the policy's reach in the
  immediately preceding sentences (:87-92), and the four ledger conjuncts do belong to
  Swap and Deposit/Redeem only (Destroy :215 and ChangeStakingPool :275 apply only their
  own bounds). Wording is loose; the engineering conclusion is correct.
- **O-3 (non-blocking, compressed summary adjective).** The corrected net-relation sentence
  (:109-113, LIMITATIONS :67) distributes "successor-preserving" over all five arms, but
  Destroy (:215) and ChangeStakingPool (:275) carry no successor conjunct in the source
  (the artifact states the per-arm obligations correctly at :42-46 and :67-71, and the
  cardalog section :93 records the ChangeStakingPool nuance explicitly). Summary
  compression only; the direction and substance of the corrected sentence are unaffected.
- **O-4 (out-of-cell observation, controller attention).** CU-103-opshin-example-liquidity-pool
  karda — the sibling this artifact cites for its posture (:104-105) — still carries the
  UNCORRECTED inversion: its :107-110 reads "Net acceptance relation: strictly weaker than
  the source -- the artifact admits no spend, while the source admits licensed, correctly
  balanced add-liquidity, remove-liquidity, swap, and upgrade spends over a pool UTxO"
  over a 0b policy body (:166). coverage.jsonl shows `controller_fix: none` for that cell,
  and no w4-r2 dossier exists for CU-103 karda (only its cabol and pascard cells have
  r2 dossiers). The fix sweep that corrected CU-130/CU-056/087/110 appears to have missed
  CU-103 karda. This does not affect CU-130's verdict; flagged for the controller.

## Checks run (exact commands and outcomes)

1. `shasum -a 256 <artifact>` → `74f4e0558f06e407df0462484c397465716ddc08417767fafab35e32719fa070` (matches ask + coverage.jsonl).
2. `shasum -a 256 <corpus PPool.hs>` → `d938ba79bff5c4fde578b48f73fbaf72f66757b85ead18d7ff69064b28a63391` (matches ask, SOURCE.md:9, artifact :6).
3. `_build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-130-spectrum-finance-cardano-dex/CU-130-spectrum-finance-cardano-dex.karda` (from repo root) → exit 1, `karda syntax line 1, column 1-line 1, column 1: unexpected character` — reproduces VERIFICATION.md karda exactly.
4. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda` → exit 1, byte-identical diagnostic (route rejects the locked fixture itself; style-guide Verification note reproduced).
5. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.karda` → `ad279f33…5d0b6153` (style-guide pin); PHASE8-DESIGN-ACTIONS.html → `454ed2ab…f9bf4` (pin); rubric and karda.md hashed for the record.
6. `grep -n "containsSignature" PPool.hs` → only :31 (import, unused) — banner :76-77 verified.
7. Constants: `grep`/`sed` of PApi.hs (feeDen = 1000 at :42), Contracts/Pool.hs (maxLqCap = 0x7fffffffffffffff at :68, burnLqInitial = 1000 at :72), PConstants.hs (:32-39, "746e") — all banner constants verified.
8. `grep -n` PValidators.hs → wrapValidator :24-32, poolValidator :34-35 (basis of O-1).
9. PExtra/API.hs :69-105 (PAssetClass = CS/TN pair) and PExtra/List.hs (pelemAt exported :7, defined in the Plutarch dependency).
10. `git rev-parse --verify 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f^{commit}` → resolves.
11. Phase 8 authority regions read (HTML, tags stripped): `0b rejects / 1b … V3 Unit success`; `cast[SpendingScript;…] … ignored output reference`; frozen extension list — the artifact's sanction and its :90-92 boundary claim verified.
12. `LC_ALL=C grep -n '[^ -~\t]' <artifact>` → no matches (pure ASCII).
13. Ledger reads (read-only): coverage.jsonl + review-log.jsonl CU-130 karda rows (r1 ACCEPT, controller_fix note, state accepted-pending-route).
14. Full reads: PPool.hs (282 lines), artifact (168 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/karda.md, locked fixture; sibling spot-reads CU-103/CU-056/CU-087/CU-110 karda, CU-019/CU-144 karda module convention.

## What I did NOT check

- Did not run `dune build` / `make` (forbidden by the ask); the prebuilt
  `_build/install/default/bin/karda` was used as found (it ran; no staleness observed
  relative to the recorded diagnostic).
- Did not read this cell's round-1 dossier (fresh-context choice; the ask's summary of the
  r1 verdict and its miss was the only r1 input). Hence its findings are not re-verified
  here — my scoring is independent and afresh.
- Did not review the sibling-language artifacts (.cabol/.pascard/.abas/.clog) of this
  unit; their LIMITATIONS sections were read only for net-relation consistency.
- Did not verify PoolConfigV1 against an installed module set — none exists in the repo
  (grep found no VestingDatumV1 definition in src/ either); module provisioning is
  controller-owned and the stand-in is disclosed (LIMITATIONS :68). The wave integration
  gate re-verification remains controller-owned.
- Could not verify pelemAt's out-of-range error semantics (definition lives in the
  Plutarch dependency outside the pinned repo); the artifact claims none, which is the
  honest posture.
- Did not execute any corpus code; corpus checkout treated as read-only throughout.
- Did not check campaign.lock.json / catalogue-map.jsonl / units.jsonl (not needed for
  this verdict; coverage.jsonl and review-log.jsonl were the recording evidence).

## Verdict

**ACCEPT — accepted-pending-route** (a6_confirmed = true; route rejects the locked
surface, reproduced and logged). The controller's net-acceptance correction is exactly
right in both places and true of the 0b policy body; the artifact passes all six rubric
classes afresh with only non-blocking observations (O-1..O-3). O-4 is an out-of-cell flag
for the controller: CU-103 karda still carries the same uncorrected inversion. FINAL at
this round per L-5.
