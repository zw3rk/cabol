# W7 round-1 senior review — CU-128-muesliswap-pool-contracts x pascard

**Verdict: ACCEPT** (a6_confirmed = true)

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-128-muesliswap-pool-contracts/CU-128-muesliswap-pool-contracts.pascard`
- Artifact sha256 (verified by me, `shasum -a 256`): `e6537e1bf1e5eb90103e030afe906a1473d8055554b5dbb16178f5ff23f243ba` — matches the ask and the coverage row (`corpus-idiomatic/cardano-2026-08-29/coverage.jsonl:712`, `artifact_sha256` field).
- Corpus source of record: `repositories/MuesliSwapTeam/muesliswap-cardano-pool-contracts/19f5418d385f/dex/src/MuesliSwapPools/ConstantProductPool/OnChain.hs`, sha256 verified by me: `7879dad21ac9261398fd5c932ed511f07db67eb07037310023e5ad1aadcfcbe7` — matches the expected pin. Read in full (698 lines).
- Supporting source files read to audit the banner's citations: `ConstantProductPool/Types.hs`, `ConstantProductPool/Utils.hs` (full), `Utils/OnChainUtils.hs` (full), `ConstantProductPoolNFT/Utils.hs` (full), `BatchOrder/Types.hs` (redeemer/order area), `LICENSE` (head).
- Reviewer identity: model **GLM-5.3** (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max — review provider per the user's 2026-09-28 fourth substitution direction (CLAUDE.md); date 2026-09-30 (review executed 2026-10-02 session); campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W7 review round 1 (campaign T-21). Reviewer is not the author lane (`w7-cu-0128-pascard`).
- Zero blocking findings in all six rubric classes. Non-blocking observations listed at the end.

---

## Class 1 — Fidelity (blocking): PASS

The source is a dual-leg Plutus V2 spend validator (`mkPoolScript` :89-103; `mkPoolValidator` :105-123) whose entire per-branch policy is below the locked PasCard surface. Every policy-bearing element is either expressed structurally or recorded as a gap with an accurate citation; I checked the citations against my own full read of the source and its helper modules.

Expressed:

- **Spending purpose preserved** — the source resolves its own input via `findOwnInputV2`, which pattern-matches `V2.Spending txOutRef` and yields `Nothing` otherwise (verified: `ConstantProductPool/Utils.hs:94-102`), and both branches turn `Nothing` into `error ()` (OnChain.hs:172-174, :295-297). The artifact's `purpose spending` clause (.pascard:184) plus the banner's structural argument (:38-49) carry this leg; the purpose is not swapped.
- **Redeemer dispatch** — source `case redeemer of ApplyPool … / DirectSwap …` with else-`error ()` (:113-119) → artifact `case Context.Redeemer of ApplyPool/DirectSwap` (.pascard:188-197), exhaustive over the declared enum; an undeclared redeemer matches no arm, the recorded structural counterpart of `unsafeFromBuiltinData @PoolRedeemer` (:122) plus the else-error arm.
- **Redeemer ABI, no shift** — source `PlutusTx.makeIsDataIndexed ''PoolRedeemer [('ApplyPool, 0), ('DirectSwap, 1)]` (verified: `Types.hs:51`) → artifact `type PoolRedeemer = (ApplyPool, DirectSwap);` (.pascard:186) in the same order. PAS-18 satisfied; the banner's "exact wire match … no shift" claim (:137-139) is true.
- **Fail-closed posture on both legs** — every accepting path is guarded by `require Context.Tx.SignedBy(nobody);` (.pascard:190, :194) with the disclosed 56-zero placeholder const (.pascard:185). Verified the literal is exactly 56 hex zeros (extracted and counted). The banner's disclosure (:150-156) — PAS-21(3) instantiation placeholder, not a source value; the source pins no literal key hash (verified by my read: the batcher signer is the redeemer's `apBatcherAddress` payload, :334-336; no PKH literal occurs in the file) — is accurate.

Dropped legs, each recorded in the header AND `LIMITATIONS.md` pascard section (:26-41) with rule citations; I verified the underlying source claims:

- **DirectSwap's ten implemented conjunctions** (:229-238) — all ten itemized in the banner (:52-85) with line citations I verified: `assertPoolValue` value-length classification (OnChainUtils.hs:29-43 — read: 4/5/6-entry flatten-count logic confirmed at those lines); pool-NFT identity via `poolNFTOf` (PoolNFT/Utils.hs:14-20 — read: errors unless exactly one quantity-1 token under the policy, exactly as the banner states); factory-coin quantity 1 in/out (:194, :198); LP unchanged (:195-197); `txInfoMint == mempty` (:234); the fee-adjusted constant-product bound `checkSwap` (:207-227) with `feeNum = pdSwapFee`, `feeDen = 10000` (:223-224 — verified, incl. the `max 0 (new - old)` clamps at :219-220 and the Uniswap Eq (11) citation at :222); datum continuity (:190, :236); the strict license fence `after (POSIXTime $ licenseDeadline …)` (:237) with `bsToInteger`'s byte-accumulating base-256 decode (OnChainUtils.hs:79-97 — read: `acc * 256 + indexByteString …`, confirmed); `hasNoInputFromBatcher` (:238; Utils.hs:76-86 — read: inline-datum decode with `odScriptVersion == scriptVersion`, and `scriptVersion = "MuesliSwap_AMM"` verified at BatchOrder/Types.hs:60-62).
- **ApplyPool's nine conjunctions** (:382-390) — all nine itemized (banner :87-119): batcher signature (:334-336, :383 — the signer is `toPubKeyHash` of the redeemer Address payload, verified; PAS-13/PAS-08 correctly bar carrying it, and PAS-21(3) bars fabricating a datum field); batcher-license fence (:338-339, :384); NFT identity + factory quantities (:314-315, :385-386); LP mint == liquidity delta (:317, :326, :388); `untamperedDatum` (:378-380, :390); `applySuccess` fold (:328-332, :359-376) with the `applyStep` dispatch (:392-427) into `validateDeposit` (:441-530), `validateWithdraw` (:540-610), `validateOneSideDeposit` (:625-698) — I read all three validators in full; the banner's summary of their arithmetic (proportional rebalance via `calculateDepositAmount` Utils.hs:57-74, ADA fee adjustments :483-490/:504-519, proportional divides :582-584, one-side closed form over `calSqrt` Utils.hs:33-46 + `calculateSwapAmount`/`getAmountOut` :106-124, receiver/datum-hash gates :520/:599/:685 via `validOutDatum` Utils.hs:126-130, minimum floors :523/:602/:691) matches the code line-for-line.
- **Datum ABI uncarried** — no datum record declared; recorded with reasoning (banner :121-135, LIMITATIONS :40). The reasoning holds: `PoolDatum`'s fields are asset-class pairs and Integers (verified Types.hs:24-29), the evidenced datum field types on this surface are `PaymentKeyHash`/`Integer` only (PAS-04/PAS-15(10)), and no expressible guard would consume any field; the decode-reject of malformed datums (:121) is recorded as not carried.
- **Source quirks recorded, not repaired** — all three verified true: (a) the docstring numbering drift (:125-136 vs :229-238 — confirmed: docstring #8 "orderbook V2" is implemented as conjunction 10, #9/#10 swap accordingly; the banner's reading that the implemented conjunction is ground truth is the correct one); (b) the hand-written `Eq PoolDatum` omits `pdSwapFee` (Types.hs:34-40 — confirmed: compares coinA/coinB/totalLiquidity only), so DirectSwap's continuity leg does not pin the fee while ApplyPool's `untamperedDatum` checks it explicitly — the asymmetry is faithfully recorded; (c) dead imports `fromJust` (:15), `calSqrt` (:53), `hasSwapperLicense` (:56) never called in this file — confirmed by my full read (each occurs only in its import list).
- **Net acceptance relation** — the artifact accepts nothing (both branches guarded by an unsignable 56-zero hash; no other accept path exists in the file — verified by reading the whole artifact), so it is strictly stronger than the source with total pool-liveness loss disclosed (banner :158-165, LIMITATIONS :41). The claim is verifiably true from the artifact bytes.

No fabricated literals: the only constant in the artifact is the disclosed placeholder; the source's numeric literals (feeDen 10000, quantity-1 factory checks) appear only in banner prose describing the source, never as artifact consts. No policy literal, branch, or operator is silently simplified — every drop has a LIMITATIONS entry.

---

## Class 2 — Surface legality (blocking): PASS

Audited against the locked fixture `test/family/locked_fc01/family_vesting_claim.pascard` (read in full), the FC00–FC07 canonical examples (via the style guide's verbatim quotes with line pins, plus on-disk precedent artifacts), and `sections/pascard.md`.

- **Shell: PAS-17 shell 2** — `program MuesliswapPoolContracts;` / `params Context` / `purpose spending` / `const` / `type` / `begin … end.` (.pascard:182-198). Clause order exact: params before purpose, no era clause, no `uses`. This is the shell of accepted exemplars CU-019/CU-029/CU-041/CU-112 (guide PAS-17(2)) and of the W4-final-accepted CU-103 pascard (on-disk `CU-103-…pascard`, identical `params Context` / `purpose spending` / `const nobody` / enum / case layout).
- **Enum** — `type PoolRedeemer = (ApplyPool, DirectSwap);` is the PAS-04 action-enum form (FC06:14 `type HashlockAction = (Claim, Refund);`).
- **Case** — PAS-06 punctuation verified exact: non-final branch closes `end;`, final branch closes bare `end`, case closes bare `end`, program closes `end.` (.pascard:189-198); labels are bare constructors; one `begin … end` per branch; no `otherwise` arm.
- **Guards** — `require …;` one per line + final bare `accept` (PAS-07 route register).
- **Signer** — `Context.Tx.SignedBy(nobody)` against a declared typed hex const (PAS-08 route register, FC02/FC01-refund const form; PAS-21(3) disclosed-placeholder alternative).
- **Code-section scan clean** — I scanned the code section (.pascard:180-198) for every PAS-15 forbidden form (`reject`, `if`, `while`, `for`, `function`, `procedure`, `uses`, `validator`, `Option`, `PosixTime`, `and`, `or`): none present. File hygiene: no tabs, no CR, no non-ASCII (LC_ALL=C `[^ -~]` scan empty), exactly one `program`, exactly one `*)` comment terminator at the banner end (:179). No cross-language leakage, no invented syntax.

**Controller gate fix audited on the final bytes (as the ask directs):** the 12-key provenance block sits at the file top (:1-13) in canonical order — unit-id, corpus-row, source-repo, source-commit, source-path, source-sha256, license, purpose, base-commit, date, lane, reviewer — byte-layout identical to the post-fix W7 sibling CU-114 header (`.pascard:1-14`, read and compared). Every value checks against the record of record: `units.jsonl` CU-128 row (CC-0128, repo/pin/path/sha256, GPL-3.0, promotion reason field dated 2026-09-23 directive 'all') and `coverage.jsonl:712` (lane `w7-cu-0128-pascard`, sha256, controller_fix field). The edit is comment-position only as disclosed: the code section is untouched by it, the prose banner content reads coherently after the terminator relocation, the parse re-gate is consistent (I re-ran it), and no finding in this review is introduced or masked by the move — the pre-fix convention is visible on the W4-accepted CU-103 (key block after the prose, at its :120-131), confirming the disclosed history.

---

## Class 3 — Idiomaticity (quality): PASS

The artifact is a faithful application of the accepted CU-103 mechanism (const `nobody` + source-named action enum + case dispatch + per-branch `require Context.Tx.SignedBy(nobody); accept`) to a two-constructor union — byte-shape consistent with CU-103 (W4 round-2 FINAL ACCEPT; on-disk identical form) and the W7 siblings CU-114/CU-062 (read; same form). Program name `MuesliswapPoolContracts` is slug-derived PascalCase per PAS-14 and follows the CU-116 "Muesliswap" spelling (on-disk CU-116 `program MuesliswapOnChainTokenVerification`, verified at :85). Type name `PoolRedeemer` kept from the source (the CU-103 `PoolAction` convention). Const `nobody` is the lowercase-const convention (PAS-14). No non-idiomatic-but-legal constructs found; no unjustified deviation from accepted precedent — the one deliberate deviation candidate (bare-accept posture, as CU-115/CU-110/CU-130 took) is the posture question, adjudicated below, and the lane disclosed it rather than silently following either side.

**Posture (PAS-19) judged correct:** both branches are load-bearing — DirectSwap authorizes reserve movement, ApplyPool authorizes batched deposits/withdrawals/one-side deposits with LP mint and burn — so documented fail-open (rung c) is barred, and rung (b) fail-closed is the spelling. This exact adjudication was already made and endorsed by the w4-r1 CU-103-pascard senior review (read: `reviews/w4-r1/CU-103-opshin-example-liquidity-pool-pascard/REVIEW.md:121-135`, class 3 — "the posture judgment … is endorsed by this review", CU-106 mechanism named as the in-precedent spelling), and CU-103 went on to W4 round-2 FINAL ACCEPT (coverage row verified). CU-128 follows the endorsed line; the unit's other four languages also fail closed (cabol arm-level, adabasic ABA-22(b), karda 0b, cardalog CLG-17(b) — per their LIMITATIONS sections), so there is no unit-level posture divergence to reconcile.

---

## Class 4 — Honesty (blocking): PASS

Every testable claim in SOURCE.md, LIMITATIONS.md (pascard section) and VERIFICATION.md was audited; none is overstated, none fabricated:

- Both sha256 pins verified by me (commands above). LICENSE verified GPL-3.0 from the pinned checkout (`LICENSE` head: "GNU GENERAL PUBLIC LICENSE / Version 3, 29 June 2007") — the LIMITATIONS corroboration claim (:44) is true.
- The GPL-3.0 record is a disclosed W7 user-ruling promotion (units.jsonl reason field records the 2026-09-23 user directive 'all'; `waves/W7-makeup-selection.md:52` lists CU-128 as "GPLv3 — promoted 2026-09-23"). Per the ask, I judged the disclosure, not the underlying license question the user settled — the disclosure is complete and honest in both the header and LIMITATIONS.
- Banner/limitations source-semantics claims verified one by one (see Class 1): all line citations accurate (helper signatures spot-checked by grep: `calSqrt` Utils.hs:34, `calculateDepositAmount` :58, `hasNoInputFromBatcher` :77, `findOwnInputV2` :94, `calculateSwapAmount` :107, `getAmountOut` :118, `validOutDatum` :127; OnChainUtils `assertPoolValue` :30, `mustFindScriptDatum` :57, `bsToInteger` :80, `licenseDeadline` :89 — all within the banner's cited ranges, pragma-to-end); the Eq quirk, the docstring drift, the dead imports, the wire indices, and `scriptVersion = "MuesliSwap_AMM"` all confirmed against the corpus bytes.
- Precedent citations verified: "w4-r1 CU-103-pascard review class 3" exists and says what the lane claims (read, quoted above); "W7 CU-114/CU-062 siblings" are real same-posture pending rows (coverage: `authored-pending-review`, queued W7 r1 — the lane claims them as siblings, not as accepted, so no overstatement); CU-115/CU-110/CU-130 are indeed bare-accept pascard artifacts (read all three code sections).
- The lane's own uncertainty disclosures (license not independently re-derived by the lane beyond the LICENSE read; posture submitted for senior adjudication; parse gate not run by the lane, controller-owned) are honest and match what I independently reproduced.

---

## Class 5 — License/provenance (blocking): PASS

All 12 header keys present, each verified against the record of record (`units.jsonl` CU-128 row + `coverage.jsonl:712`): unit-id CU-128-muesliswap-pool-contracts, corpus-row CC-0128, source-repo MuesliSwapTeam/muesliswap-cardano-pool-contracts, source-commit 19f5418d385f…, source-path dex/src/MuesliSwapPools/ConstantProductPool/OnChain.hs, source-sha256 7879dad2… (verified against the actual file), license GPL-3.0 (verified against the checkout's LICENSE; user ruling recorded in units.jsonl), purpose spending (matches the source's only purpose), base-commit 2c2700dcc…, date 2026-09-30, lane w7-cu-0128-pascard (matches coverage.jsonl exactly), reviewer `queued` — correct for a first-round artifact per the ask (queued-plus-reviewer-id is only for artifacts already through an earlier round; the parenthetical "you never self-accept" is the campaign-wide convention, identical on CU-114 and the W4 CU-103). SOURCE.md carries the same fields and the five-language artifact inventory; nothing in it contradicts the disk.

---

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md records: command via `_build/install/default/bin/pascard`, exit 0, mechanical state parsed-clean (controller re-gate 2026-09-30), first diagnostic `name: MuesliswapPoolContracts`, plus the disclosed controller r1-gate header fix. I reproduced the gate myself, at the ask's scale, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/pascard parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-128-muesliswap-pool-contracts/CU-128-muesliswap-pool-contracts.pascard
name: MuesliswapPoolContracts
params: [Context]
body: [case]
$ echo $?
0
```

Exit 0, first diagnostic line `name: MuesliswapPoolContracts` — matches the recorded gate exactly. Note: this cell is a route-register artifact that parses clean, so per the ask A3 is judged by sanction, not by route acceptance — done in Class 2 (every form authority-sanctioned). No unlogged failures; no build was needed or run (the binary was present; the ask forbids building).

**A6 determination: a6_confirmed = true.** Every form the artifact uses is authority-sanctioned (PAS-17 shell 2; PAS-04 enum; PAS-06 case; PAS-07 guards; PAS-08 const signer; PAS-21(3) disclosed placeholder — all evidenced in the locked fixture/FC00–FC07 register or the accepted precedent line), and the parse result is reproduced and logged above. Since the route accepts the artifact, this is a plain ACCEPT, not accepted-pending-route.

---

## Non-blocking observations (no action required)

1. LIMITATIONS.md pascard section (:44) calls CU-115/CU-110/CU-130 "same-wave … bare accepts": only CU-115 is W7; CU-110/CU-130 are W4-accepted artifacts (coverage lanes `w4-cu-0110/0130-pascard`). The substantive characterization — all three are bare-accept pascard artifacts — is accurate (I read all three), the sentence sits in an advisory uncertainty note, and it neither overstates this artifact's fidelity nor masks a limitation. Citation-precision nit only.
2. The banner's OrderDatum field list (:129-131) names sender/receiver/Maybe-datum-hash/step/NFT-name/script-version and omits the two Integer fields `odBatcherFee`/`odOutputADA` from that one sentence; those fields are otherwise covered in the banner (:110-111) and LIMITATIONS. No fidelity consequence — the whole order-datum leg is recorded as inexpressible either way.

## What I did NOT check

- The other four languages of this unit (cabol/adabasic/karda/cardalog artifacts and their gates) — out of scope for this cell; their coverage rows and VERIFICATION.md entries were read only where needed to confirm unit-level posture consistency and the controller-fix narrative.
- The internal content of every precedent artifact cited in the banner for shape conventions (CU-106, CU-104/113, CU-016, CU-010, CU-116's banner text): I verified the load-bearing citations (w4-r1 CU-103 review endorsement; CU-114/CU-062/CU-115/CU-110/CU-130 postures; CU-116 program-name spelling; CU-019 shell) and left the remainder as untested shape references — none of them bears on this artifact's policy fidelity.
- The W7 selection decision itself (user-owned, settled 2026-09-30); I verified only that the promotion is recorded where the artifact claims it is.
- No dune build / make was run (forbidden by the ask); the parse gate used the existing `_build/install/default/bin/pascard` binary as-is.
- The translator's self-report is not in the repo and was neither requested nor reconstructed (plan §9 bias control); SOURCE.md/LIMITATIONS.md controller assemblies were audited claim-by-claim instead, as the ask directs, and none of their claims was credited as proof without independent verification.
