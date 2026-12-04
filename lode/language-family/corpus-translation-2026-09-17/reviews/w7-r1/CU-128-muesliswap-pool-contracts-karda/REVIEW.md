# Senior review (W7 round 1) — CU-128-muesliswap-pool-contracts × karda

**VERDICT: REVISE** — **a6_confirmed: true** (accepted-pending-route is available once the
two corrections below are applied; surface legality, idiomaticity, honesty, provenance and
parse-evidence classes pass as-is, and the 0b policy body itself is correct and must not be
weakened to please the route).

- unit_id: CU-128-muesliswap-pool-contracts
- language: karda
- artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-128-muesliswap-pool-contracts/CU-128-muesliswap-pool-contracts.karda
- artifact sha256 (verified this session): fc59b951d403bd75321ecc3acd247f063f8699910e2271c00c858b67aaeafc63 (matches the ask)
- corpus source: repositories/MuesliSwapTeam/muesliswap-cardano-pool-contracts/19f5418d385f/dex/src/MuesliSwapPools/ConstantProductPool/OnChain.hs under the corpus checkout; sha256 verified this session: 7879dad21ac9261398fd5c932ed511f07db67eb07037310023e5ad1aadcfcbe7 (matches the ask, SOURCE.md:10, artifact :6); read IN FULL (698 lines). Sibling modules read for citation audit: ConstantProductPool/Types.hs (all 83 lines), ConstantProductPool/Utils.hs (all 130), Utils/OnChainUtils.hs (all 103), BatchOrder/Types.hs (all 70), ConstantProductPoolNFT/Utils.hs (all 20), ConstantProductFactory/OnChain.hs (:100-125, the license conjunct corroborator)
- reviewer: model GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3), fresh context, reasoning max — review provider per the user's 2026-09-28 direction after the Kimi allowance was exhausted (fourth substitution, CLAUDE.md); date 2026-09-30; campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (verified real: `git rev-parse --verify 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f^{commit}` → 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f); W7 review round 1 (campaign plan T-21)
- rubric: lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md (six classes, verdict law)
- style authorities: sections/karda.md (KRD-01..KRD-19), test/family/locked_fc01/family_vesting_claim.karda (read in full; sha256 verified = ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153, the style-guide pin), PHASE8-DESIGN-ACTIONS.html (sha256 verified = 454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4, the style-guide pin; LD-K3 combinator contract, require/Boolean semantics and the frozen-extension regions read this session), examples/family/contracts/ FC00–FC07 (pre-lock per KRD-01)
- bias control: the translator self-report was neither requested nor seen; SOURCE.md/LIMITATIONS.md claims were audited against reality and none was credited as proof

## Findings (blocking, both repairable — exact corrections for the fresh revise lane)

**F1 — License-deadline fence direction inverted (class-1 fidelity-of-record error; four
occurrences in the artifact).**
- Artifact lines 54-55 (header, DirectSwap): "the whole validity range
  **is strictly after the swapper-license deadline** (after 237; …)"; line 68 (header,
  ApplyPool): "the validity range **is strictly after the batcher-license deadline** (same
  licenseDeadline scheme)"; lines 179-181 (policy comment, DirectSwap): "the whole validity
  range is strictly after the swapper-license deadline -- the big-endian integer decoded
  from the token name …; the source's `after` fence is strict, KRD-16"; lines 189-190
  (policy comment, ApplyPool): "the validity range is strictly after the batcher-license
  deadline (same scheme)".
- The source conjunct is `after (POSIXTime $ licenseDeadline licenseInput
  ppSwapperLicenseSymbol) validTimeRange` (OnChain.hs:237; the batcher twin at :384). The
  authoritative semantics of Plutus `Interval.after` is "Check if a value is later than the
  end of an 'Interval'": `after h (Interval _ t) = upperBound h > t`
  (corpus checkout repositories/IntersectMBO/plutus/c3077e3665ff/plutus-ledger-api/src/PlutusLedgerApi/V1/Interval.hs:429-431,
  read this session). With h = the license deadline (a point) and the interval = the tx
  validity range, the conjunct holds iff **the deadline is strictly later than the end of
  the validity window** — i.e. the whole validity window lies strictly *before* the license
  expiry, the license being *not expired* throughout. This is corroborated three ways in the
  pinned tree: the source's own doc comments "Swapper license token must be present and
  **not be expired**" (OnChain.hs:136) and "The license of batcher is **not expired**"
  (OnChain.hs:245), and the identically-shaped factory conjunct documented "Validate that
  **non-expired creator license** is provided" (ConstantProductFactory/OnChain.hs doc item
  10, conjunct at :119). The artifact's wording states the opposite relation (validity
  range after deadline = license expired), inverting the recorded semantics of conjunct 9
  of DirectSwap and conjunct 3 of ApplyPool.
- Direction contrast inside this very unit confirms the inversion is an error, not a
  convention: the cabol LIMITATIONS section records the same dropped legs with the correct
  direction ("fail-open (expired-license txs accept)", LIMITATIONS.md:10), while the
  karda text (and, contextually, the pascard "StartsAfter" gloss at LIMITATIONS.md:31 and
  the cardalog "strict-after … validity legs" wording at :94) read the fence the expired
  way.
- Standard: CU-110 × karda w4-r1 F2 (reviews/w4-r1/CU-110-opshin-example-pool-validator-karda/REVIEW.md:60-85)
  — "a recorded description contradicting the source's actual semantics is a
  fidelity-of-record error"; REVISE-level, not REJECT. Not a REJECT trigger here either: the
  adjacent operative facts are true and verified (the `after` citation :237/:384, the
  deadline derivation bsToInteger OnChainUtils.hs:79-86 + licenseDeadline :88-97 + the
  redeemer-index input :205/:339, the strictness of the fence, the big-endian base-256
  decode), the whole policy is constant 0b so no acceptance behavior depends on the gloss,
  and no verification datum is fabricated.
- **Correction (revise lane):** in all four places, invert the relation and keep the rest.
  Suggested wording — "the license deadline (the big-endian integer decoded from the token
  name of the single token under the swapper-license symbol on the input at redeemer index
  licenseIndex) is strictly later than the end of the validity range — the whole validity
  window lies strictly before the deadline, so the license is unexpired throughout (after
  237; OnChainUtils.hs:79-97)" and the batcher twin "(same licenseDeadline scheme)". The
  karda LIMITATIONS entry (:77) states no direction and needs no change.

**F2 — "No common conjunct" misstates the two legs' overlap (class-1 recording error; two
occurrences).**
- Artifact lines 109-110 (header): "The legs have disjoint obligations with **no common
  conjunct beyond what the boundary already owns**"; lines 164-165 (policy comment): "The
  source's two redeemer legs have disjoint obligations with **no common conjunct**, so no
  rule is stated and every spend rejects."
- Verified against the source: DirectSwap (OnChain.hs:229-238) and ApplyPool (:382-390)
  share four conjuncts — `validPoolValue` (assertPoolValue value-shape census, :229/:382),
  `nftCoinInInput == nftCoinInOutput` (:230/:385), `factoryCoinIn == 1` (:231/:386) and
  `factoryCoinOut == 1` (:232/:387) — and none of these is boundary work: the boundary
  owns purpose, spent-input identity and datum decode (the artifact's own Mapping
  paragraph, :101-105). The accepted CU-110 precedent stated this correctly ("disjoint
  obligations **beyond the shared prefix**", CU-110 .karda:79-80).
- The conclusion is unaffected — the very next sentence (:111-114) correctly records that
  every leg, the shared conjuncts included, needs the unsanctioned value-traversal views
  (KRD-15(5)) — so the 0b posture stands; but the "no common conjunct" clause is false as
  a record of the source's policy structure.
- **Correction (revise lane):** replace both occurrences with the true statement, e.g.
  "The two legs share the value-shape, NFT-continuity and factory-1/1 conjuncts, and every
  such shared conjunct needs the unsanctioned input/output/value-traversal views
  (KRD-15(5)); beyond them the legs' obligations are disjoint, and no expressible
  [tx;datum] leg states any of the source's rules, so no rule is stated and every spend
  rejects."

## Non-blocking observations (no correction required; recorded for the revise lane's option)

- O-1 — KRD-16 cited for a helper it does not pin (artifact :181). KRD-16 pins vodka
  `valid_after`/`valid_before` and opshin `contains(make_from(...))` only; the Plutus
  `Interval.after` helper has no KRD-16 entry. The pinned-by-helper *principle* is
  KRD-16's, and the strictness claim itself is true (verified from Interval.hs:431,
  `upperBound h > t` is strict for a closed window end), but the citation reads as if a
  Plutus-after pin existed. Suggest citing the helper definition instead.
- O-2 — Unit-level direction divergence for the controller's reconciliation: the inversion
  corrected in F1 also appears in the sibling lanes' LIMITATIONS glosses (pascard :31
  "strict after would spell StartsAfter"; cardalog :94 "strict-after license-deadline
  validity legs") while the cabol section (:10) has the correct direction. Out of scope for
  this karda cell; flagged per the ask's unit-reconciliation rule.
- O-3 — The PoolDatum `Eq` quirk (the hand-written instance omits `pdSwapFee`,
  Types.hs:34-39, so the source's `datum == outputPoolDatum` at :236 does not pin the fee)
  is recorded by all four sibling LIMITATIONS sections but not by the karda section; the
  artifact's DirectSwap gloss says "equals the input datum unchanged" (:52-53, :178)
  without the fee caveat. Immaterial here — the leg is gapped as inexpressible and nothing
  is claimed to enforce it — but one line in the revise would make the unit's records
  uniform.
- O-4 — "CU-115-teddyswap-uada … had no karda artifact at write time" (LIMITATIONS.md:86)
  was true when written; a CU-115 karda artifact exists now (same wave, later lane). Not a
  misstatement; no action.

## Class-by-class result

1. **Fidelity — FAIL (repairable):** F1 and F2. Otherwise complete: all ten DirectSwap
   conjuncts and all nine ApplyPool conjuncts are recorded in implemented order with
   correct citations (OnChain.hs:229-238, :382-390 → artifact :39-80, :167-198); the
   checkSwap fee inequality is recorded exactly — all four reserves positive,
   ((newA·feeDen − inA·feeNum)·(newB·feeDen − inB·feeNum)) ≥ feeDen²·oldA·oldB, inA/inB =
   max 0 (new−old), feeNum = swapFee, feeDen = 10000 (OnChain.hs:207-224 → artifact
   :48-52, :174-178 — no CU-110-F2-style fee-direction inversion here); own-output scan
   (:181-186), LP coin = (liquidity symbol, NFT token name) (:195), no-mint (:234),
   datum-unchanged (:236), hasNoInputFromBatcher inline-OrderDatum "MuesliSwap_AMM" scan
   (:238; Utils.hs:76-86; BatchOrder/Types.hs:60-62); batcher key-hash signer gate
   (:334-336, :383); totalDeltaLiquidity mint tie (:326, :388); applyOrders fold over user
   inputs/outputs with the exact initial/final 4-tuples and unequal-length error
   (:328-376, :341-355); applyStep guards odBatcherFee > 0, odOutputADA > 0, LP name ==
   odPoolNftTokenName and the three OrderStep dispatches (:393-427, tags 0/1/2 at
   BatchOrder/Types.hs:25-44); Deposit/Withdraw/OneSideDeposit economics with
   calculateDepositAmount (Utils.hs:57-74), pro-rata divide legs (:583-584), the sqrt
   calculateSwapAmount (Utils.hs:106-115), getAmountOut (Utils.hs:117-124), the
   deltaLiquidity formula (:680), validOutDatum (Utils.hs:126-130) — every one of the
   ~25 source line-range citations in the artifact was opened and verified true. Datum
   shape faithful: constrType tag 0, four fields in source order (Types.hs:24-32), the
   asset-class-pair/integer spellings owned by the module record per the adjudicated
   CU-019/CU-103/CU-144 convention (applied identically by accepted CU-110); redeemer tags
   0/1 (Types.hs:41-51). PoolParams: five lifted parameters recorded as a gap — not
   relocated (relocation would reshape the four-field datum the DirectSwap continuity leg
   must carry), not instantiated, no fabricated literals — matching the CU-010 karda
   posture verified in-tree (CU-010 .karda:75-84 and its LIMITATIONS karda entry). Purpose
   never swapped: spending is the file's only entry (OnChain.hs:89-103), and the row-level
   "Spending + minting" divergence is disclosed in the header with the subject selection
   (the NFT/LP/factory/license policies are separate scripts; no minting combinator exists
   on this surface, KRD-15(2)). Net acceptance relation stated with the correct direction
   ("strictly stronger … admits no spend", artifact :129-133, LIMITATIONS.md:73 — the
   CU-110 w4-r1 F1 lesson applied).
2. **Surface legality — PASS:** the 14 code lines are exactly the locked skeleton —
   ``imports:`PlutusV3`PoolDatumV1;`` (fixture:2 byte-shape; KRD-03(1)/KRD-14; the
   named-but-unbuilt datum module is the adjudicated CU-019 convention, pilot-r1 §7
   O-6/O-7, applied identically by accepted CU-110 and CU-103), ``poolLogic:{[tx;datum] …
   0b };`` (KRD-03(2)/KRD-07; the constant-0b reject-all body is KRD-17 rung (b), the
   adjudicated CU-019/CU-103/CU-110 pool posture; unused [tx;datum] params adjudicated
   CU-019 review C-3), the multi-line ``PlutusV3.spendingValidator[PoolDatumV1.PoolDatum;
   poolLogic];`` (fixture:10-13 byte-shape; KRD-03(3)), and
   ``PlutusV3.exportValidator[`compiledValidator;compiledValidator];`` (fixture:16;
   KRD-05). 167 slash-comment lines, zero percent comments (KRD-02), zero non-ASCII bytes
   and zero tabs (KRD-13), one layer only (KRD-01), no dossier algebra, no pre-lock
   vocabulary, no cross-language leakage, nothing outside the frozen extension list
   (authority: "Freeze module, top-level imports:, namespace resolution, constrType, cast,
   spendingValidator, and exportValidator" — read this session). The route's nonzero exit
   is the pre-lock baseline rejecting the sanctioned locked surface (identical rejection
   on the fixture itself), i.e. A6 evidence, not a defect.
3. **Idiomaticity — PASS:** the file reads like the locked fixture and the accepted
   same-posture artifacts — lowerCamelCase poolLogic/compiledValidator (KRD-11), the
   four-part skeleton in fixture order (KRD-03), comments-inside-lambda matching accepted
   CU-110/CU-019 shapes, the datum-module banner with "declared for datum-shape fidelity
   only" (the CU-019/CU-103/CU-144/CU-110 convention), datum fields in true source order,
   unit-based lane id w7-cu-0128-karda and reviewer `queued` per KRD-19(1)/(2), net
   acceptance sentence present (KRD-17). F1/F2 are recording errors in prose, not idiom
   breaks; no style-rule violation found.
4. **Honesty — PASS:** every testable claim audited true — both sha256 pins re-verified;
   all sibling-module line-range citations opened and confirmed (listed under class 1);
   the GPL-3.0 corroboration claim verified (pinned tree LICENSE opens "GNU GENERAL PUBLIC
   LICENSE Version 3, 29 June 2007") with the W7 user-ruling promotion disclosed
   (LIMITATIONS.md:86) per the ask's disclosure standard; the parse gate reproduced
   byte-identically (check 8); the unattested-arithmetic claim ("the corpus code record
   does not attest … scalar multiplication, subtraction, integer division, max-0 clamps,
   and integer square root", artifact :118-120) verified by a fresh sweep — zero
   occurrences of scalar `*`, binary `-`, `divide`, `max` or `sqrt` in any
   examples/corpus-idiomatic/*/*.karda code line (check 9); "Not run: the karda syntax
   route" (LIMITATIONS.md:84) is honest and consistent with the controller-owned
   mechanical gate that VERIFICATION.md records. F1/F2 are wrong statements about the
   source adjacent to true operative facts, not overstated fidelity, missing limitations
   or fabricated data — not a REJECT trigger (CU-110 w4-r1 standard).
5. **License/provenance — PASS:** the artifact header carries all required fields —
   unit-id, corpus-row CC-0128, repo MuesliSwapTeam/muesliswap-cardano-pool-contracts,
   pin 19f5418d385f698b5caa758b5dc9804d52e89aed, path
   dex/src/MuesliSwapPools/ConstantProductPool/OnChain.hs, source sha256 (verified),
   license GPL-3.0 recorded verbatim per the 2026-09-30 user ruling with the pinned-tree
   corroboration disclosed, purpose spending, base commit (verified real), date 2026-09-30,
   lane w7-cu-0128-karda, reviewer `queued` — correct for a first-round artifact
   (KRD-19(1)). Catalogue row CC-0128 confirms identity and category AMM / DEX
   (catalogue/tables/contract_catalogue.csv:129). SOURCE.md's karda section matches the
   artifact (purpose spending, provenance verified). All five languages of the unit state
   purpose spending — consistent unit posture.
6. **Parse evidence — PASS:** VERIFICATION.md's karda entry records the route command,
   exit 1, mechanical state parse-rejected-route-prelock and first diagnostic "karda
   syntax line 1, column 1-line 1, column 1: unexpected character" — reproduced this
   session byte-identically (check 8), and the locked fixture rejects identically
   (check 8b), confirming the failure is the pre-lock route rejecting the sanctioned
   locked surface (line 1 column 1 is the `/` comment opener).

## A6 determination

**a6_confirmed: true.** (a) Every locked-surface form the artifact uses is sanctioned by
the locked fixture (byte-shapes compared above), the Phase 8 authority (LD-K3 combinator
contract, require/Boolean semantics, frozen extension list — regions read this session,
sha256 pin verified) and the style guide (KRD-01..KRD-19); the constant-0b posture is the
adjudicated reject-all convention (KRD-17 rung b; CU-019/CU-103/CU-110). (b) The parse
failure is reproduced and logged (VERIFICATION.md + checks 8/8b). The route must not be
pleased by rewriting into pre-lock spelling (HARNESS.md §Surface-baseline caveat).

## Checks run (this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256 <artifact>` → fc59b951d403bd75321ecc3acd247f063f8699910e2271c00c858b67aaeafc63 (matches ask). PASS.
2. `shasum -a 256 <corpus source OnChain.hs>` → 7879dad21ac9261398fd5c932ed511f07db67eb07037310023e5ad1aadcfcbe7 (matches ask, SOURCE.md:10, artifact :6). PASS.
3. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.karda` → ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153 (matches style-guide pin). PASS.
4. `shasum -a 256 lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` → 454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4 (matches style-guide pin); LD-K3 / require / frozen-extension regions read. PASS.
5. `git rev-parse --verify 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f^{commit}` → 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f. PASS.
6. Read OnChain.hs IN FULL (698 lines) and the six sibling modules listed in the header
   (Types.hs, Utils.hs, OnChainUtils.hs, BatchOrder/Types.hs, PoolNFT/Utils.hs in full;
   Factory/OnChain.hs :100-125); every artifact line-range citation audited true (class 1
   list). PASS (F1/F2 excepted).
7. Plutus `Interval.after` semantics read from the corpus's own Plutus checkout
   (plutus-ledger-api/src/PlutusLedgerApi/V1/Interval.hs:429-431) + the pinned repo's
   doc-comment corroborations (OnChain.hs:136/:245; Factory OnChain.hs item 10/:119).
   Grounds F1.
8. `_build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-128-muesliswap-pool-contracts/CU-128-muesliswap-pool-contracts.karda`
   → stdout `karda syntax line 1, column 1-line 1, column 1: unexpected character`,
   **exit 1** — matches VERIFICATION.md karda byte-identically. PASS.
8b. Same command on the locked fixture → identical diagnostic, exit 1 (baseline). PASS.
9. Arithmetic-attestation sweep: `for f in examples/corpus-idiomatic/cardano-2026-08-29/*/*.karda; do sed -n '/^[[:space:]]*\//d;p' "$f" | grep -nE '…' …` over all karda code lines → zero hits for scalar `*`, binary `-`, `divide`, `max`, `sqrt`. Supports the artifact's unattested-arithmetic claim. PASS.
10. Surface scans on the artifact: `LC_ALL=C grep -c '[^ -~]'` → 0; tab count 0; percent-comment lines 0; 167 comment / 14 code lines, the code lines exactly the four-part locked skeleton. PASS.
11. Precedent reads (read-only): reviews/w4-r1/CU-110-…-karda/REVIEW.md (REVISE; F1/F2
    standards applied here), CU-110 artifact (identical skeleton/posture/module
    convention), CU-103 and CU-056 artifacts (0b pool posture confirmed), CU-019 artifact
    (:36, :61 — 0b posture), CU-010 artifact :75-84 + its LIMITATIONS karda entry
    (PoolParams recorded-gap posture confirmed), CU-115 unit listing (karda artifact now
    present; LIMITATIONS statement was time-qualified). PASS.
12. Licence corroboration: pinned checkout LICENSE opens "GNU GENERAL PUBLIC LICENSE
    Version 3, 29 June 2007"; catalogue row CC-0128 (catalogue/tables/contract_catalogue.csv:129
    and .jsonl:128) confirms unit identity, AMM / DEX, repo URL. PASS.

## What I did NOT check

- No dune build / make was run (forbidden by the ask); the karda binary pre-existed
  (`_build/install/default/bin/karda` → src/karda/karda_main.exe, symlink dated Sep 30). I
  did not verify the binary was built at the campaign base commit — only that its behavior
  matches the recorded baseline on the fixture (check 8b).
- Whether `PoolDatumV1` is actually resolvable in the checker's installed module set —
  unverifiable at the base commit (the pre-lock route rejects at line 1 before module
  resolution, and no module file exists in-repo for the fixture's `VestingDatumV1` either);
  rests on the adjudicated CU-019 module convention applied identically by accepted
  CU-110/CU-103.
- The other four languages of this unit (cabol/pascard/adabasic/cardalog) — out of scope;
  their direction glosses are noted only as O-2 context for the controller's
  reconciliation.
- The muesliswap off-chain license minting code (the expiry reading is established from
  the on-chain doc comments, the Plutus `after` definition and the factory twin; the
  off-chain builders were not read).
- SOURCE.md's whole-wave "5/5 provenance_ok" claim — controller-assembled; I verified only
  the karda slice (sha256, header fields, purpose, license, catalogue row).
- No static type-check of the policy — impossible at the base commit (route pre-lock);
  rests on the LD-K3 type contract per the CU-019 adjudication.
- The campaign ledgers were not read or touched; precedent verdicts were taken from the
  review dossiers themselves, cited above.

## Verdict law application

Two repairable class-1 recording errors (F1 fence-direction inversion, ×4 occurrences;
F2 false "no common conjunct" claim, ×2) → **REVISE** with exact corrections, to a fresh
revise lane (plan L-5; round 1 of at most 2). Not REJECT: no honesty-class breach — the
operative facts adjacent to both errors are true, the gap inventory is complete and
correct, and no evidence is fabricated. On a clean revise, this artifact is an ACCEPT
candidate as accepted-pending-route (a6_confirmed true).
