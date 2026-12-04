# REVIEW — CU-128-muesliswap-pool-contracts × cardalog (W7 round 1)

**Verdict: ACCEPT** (record accepted-pending-route per A6; a6_confirmed = true)

- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max — review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md); date 2026-09-30; W7 review round 1 (campaign plan T-21).
- Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-128-muesliswap-pool-contracts/CU-128-muesliswap-pool-contracts.clog`, sha256 `f5a3022f8f214bdcb2f5fb338e5408110bda274a802a03ad76e05423a64096c9` (recomputed this session, matches the ask).
- Source of record: `dex/src/MuesliSwapPools/ConstantProductPool/OnChain.hs` @ `MuesliSwapTeam/muesliswap-cardano-pool-contracts` pin `19f5418d385f698b5caa758b5dc9804d52e89aed`, sha256 `7879dad21ac9261398fd5c932ed511f07db67eb07037310023e5ad1aadcfcbe7` (recomputed this session, matches). Read in full (698 lines).
- Bias control honored: the translator's self-report was not in the repo and was not requested or reconstructed; SOURCE.md/LIMITATIONS.md claims were audited against reality and none credited as proof.

## Six rubric classes

### 1. Fidelity — no finding

The source is one Plutus V2 spending validator (`mkPoolScript`, OnChain.hs:89-103) with a two-constructor redeemer dispatch (ApplyPool/DirectSwap, OnChain.hs:112-119). I audited the artifact's full-leg census line by line against the pinned source and its siblings:

- DirectSwap's ten conjunctions (OnChain.hs:229-238) — all ten enumerated in the artifact header (`.clog:45-70`), each citation checked: validPoolValue (:192 → OnChainUtils.hs:29-43), NFT in==out (:230), factory coin 1/1 (:231-232), LP unchanged (:233), mint==mempty (:234), the fee-adjusted constant-product bound (checkSwap :207-224, `inX = max 0 (newX - oldX)`, feeNum = datum swapFee, feeDen = 10000 — OnChain.hs:219-224), datum==outputPoolDatum (:236), strict-after license deadline (:237), hasNoInputFromBatcher (:238).
- ApplyPool's nine conjunctions (OnChain.hs:382-390) — all nine enumerated (`.clog:70-88`): batcher signature via toPubKeyHash (:334-336, :383), license deadline (:384), NFT/factory checks (:385-387), LP mint == liquidity delta (:388), applySuccess fold (:389; user-input filter :341-350, user-output filter :352-355, pairwise fold :359-376, final-state equality :364-368), untamperedDatum (:390, :378-380).
- applyStep guards and OrderStep dispatch (OnChain.hs:419-427) and all three order validators' internals (validateDeposit :441-530, validateWithdraw :540-610, validateOneSideDeposit :625-698) — censused with accurate sub-citations (delta netting :483-490/:674-677, refund branches :504-519, ADA-sidedness branches :588-598, side selection :669-672, divides :582-584/:680, receiver+datum-hash gate :520/:599/:685).
- Sibling-file facts verified against the pinned checkout: PoolDatum tag 0 / four fields and the custom `Eq` that omits `pdSwapFee` (ConstantProductPool/Types.hs:24-32, :34-39); PoolRedeemer ApplyPool 0 / DirectSwap 1 (:41-51, declaration order :42/:46); OrderStep Deposit 0 / Withdraw 1 / OneSideDeposit 2 and OrderDatum tag 0 / eight fields and `scriptVersion = "MuesliSwap_AMM"` (BatchOrder/Types.hs:39-44, :46-58, :60-62); assertPoolValue's 4/5/6 flatten-count (OnChainUtils.hs:29-43); mustFindScriptDatum inline-or-lookup (OnChainUtils.hs:56-63); licenseDeadline's single-token-name map read + base-256 bsToInteger (OnChainUtils.hs:79-97, `acc * 256 + indexByteString` at :86); findOwnInputV2's Spending-only match (Utils.hs:94-102); hasNoInputFromBatcher's inline-datum scan (Utils.hs:76-86); calculateDepositAmount's Just guard `deltaA' > 0 && deltaB' > 0 && deltaLiquidity > 0` (Utils.hs:57-74, guard at :72); calculateSwapAmount's quadratic with calSqrt and 20000/10000 constants (Utils.hs:106-115); getAmountOut (Utils.hs:117-124); validOutDatum (Utils.hs:126-130); poolNFTOf unity-scan (ConstantProductPoolNFT/Utils.hs:14-20).
- Source quirks recorded, not normalized: the stale doc-comment order (:125-136 vs :229-238 — verified stale) and the Eq-omits-swapFee re-fee right (`.clog:46-47,60-62`; LIMITATIONS.md cardalog :101).
- No silent simplification: the artifact renders no policy legs; every leg is recorded as a gap in the header's eight-point expressibility census (`.clog:113-153`) and in LIMITATIONS.md (cardalog section :90-98). The empty-expressible-subset claim is correct on this surface: the locked fixture attests only `tx_signer/2` and `tx_validity_start/2` (family_vesting_claim.clog:18-19); every leg needs value/mint/input/output reads, derived-operand arithmetic, redeemer-payload access (unattested redeemer-pattern heads, CLG-15 row), or recursion (CLG-15 row). The one attested-relation leg (batcher signs) genuinely cannot spell its operand — the signer is `toPubKeyHash` of the redeemer Address (OnChain.hs:334-336).
- Purpose (A9) preserved, never swapped: `spending` with the structural derivation (`.clog:37-43`) — findOwnInputV2 matches only `V2.Spending` and both branches error on Nothing (OnChain.hs:172-174, :295-297). Verified.
- Posture (CLG-17 whole-policy rung (b) reject-all) and net relation "strictly stronger than the source" (`.clog:155-179`): consistent with the accepted CU-103/CU-110 same-shape precedents (whole-policy reject-all, tag-fact ladder, no entry clause) and correct in direction — the artifact's acceptance set is empty, the source's is not.

### 2. Surface legality — no finding (A3/A7)

Every form in the code block (`.clog:218-249`) is sanctioned:

- `:- module(cu128_muesliswap_pool_contracts, [muesliswap_pool/1]).` — fixture line-1 form (module/2 + export list); module name is the unit's lowercase snake identifier (CLG-02), matching the CU-103/CU-110 convention.
- `:- use_module(cardano_plutus_v3).` — fixture:2. No datum module import, justified: no clause references a datum shape (CU-103/CU-110/CU-104/CU-113 skeleton precedent; an unused import would be the defect).
- `:- plutus(v3).` / `:- export_validator(muesliswap_pool/1).` — fixture:5-6.
- LD-D3 directive triplets (`:- predicate/argument/determinism`, `.clog:230-235`) and the two tag facts (`.clog:237-238`) — authority-sanctioned supplemental forms (Phase 8 LD-D3; CLG-12), the CU-017/CU-103/CU-110 pattern; `integer`/`in`/`semidet` match CU-103:133-135 exactly.
- No entry clause for `muesliswap_pool/1` — explicitly permitted by CLG-17 ("reject-all as the entry relation with a tag-fact ladder and no satisfying clause").
- No traversal_bound — justified (no enumeration exists; unused bounds are located errors, LD-D2/CLG-13), CU-103 same.
- Scans (commands below): no cut/disjunction/if-then-else/negation/findall/once/forall/assert/call; no foreign comment markers (`/*`, `#`, `//`); percent comments only outside the code block; no tabs, no non-ASCII; parens 12/12, brackets 1/1 (the sanctioned module export list); every code line period-terminated. No cross-language leakage, no invented syntax, no fabricated literals (no hex/pkh/currency-symbol constant appears anywhere — CLG-10 clean).

Route behavior is not the legality test, and A6 applies — see class 6.

### 3. Idiomaticity — no finding

- Provenance block first, percent-only, one key per line (CLG-01); technical header models FC05's dispatch-comment pattern.
- Naming: `muesliswap_pool/1`, `apply_pool_tag/1`, `direct_swap_tag/1` — policy-descriptive snake_case, name carries no semantics (CLG-14); `<constructor>_tag/1` matches CU-103/CU-110.
- Skeleton order and comment discipline match the accepted campaign convention; the header's citation density is the campaign norm.
- One non-blocking observation (controller may echo, not a revise item): CLG-12's letter says the "authority-sanctioned supplemental forms, not fixture-attested" note belongs in LIMITATIONS.md when LD-D3 directives are used. CU-128 carries the note in the artifact header (`.clog:209-211`) but not in the cardalog section of LIMITATIONS.md. The accepted precedents split on placement: CU-017 (LIMITATIONS.md:40) and CU-103 (both header :115-117 and LIMITATIONS.md:90) versus CU-110 (header only, :119-120). CU-128 matches the accepted CU-110 branch exactly, so this is not a deviation from a consistent convention; the disclosure is present in the unit.

### 4. Honesty — no finding

Every testable claim audited:

- Both sha256 claims recomputed and matched (commands below).
- Every sibling-file line citation checked against the pinned checkout (class 1 list) — all accurate, including the three easily-missed subtleties: Eq-omits-swapFee, stale doc-comment order, single-token-name requirement in licenseDeadline.
- Constructor/tag ids (ApplyPool 0, DirectSwap 1; OrderStep 0/1/2) verified against Types.hs:51 and BatchOrder/Types.hs:39-44.
- Net-relation and posture claims are internally consistent between header and LIMITATIONS and match the precedents they cite (CU-017 RecipientDeposit pattern, CU-103/CU-110 whole-policy — all read this session).
- Parameter disposition (CLG-19.3): relocation declined with trust-model reasoning, no literals fabricated (`.clog:181-195`) — mirrors the accepted CU-150 no-call-site posture (CU-150 `.clog:130-140` read this session) and the CU-019 deployment-fact alternative; since no clause exists, there is no call site and no fact to fix.
- LIMITATIONS cardalog "checks I ran" (shasum, token-order, forbidden-form, paren balance — all OK): I cannot verify the lane ran them, but I re-ran equivalents of all four and they pass, corroborating the content.
- No overstated fidelity anywhere: the artifact claims zero rendered policy legs.

### 5. License/provenance — no finding (A1/A8)

All twelve header keys present and accurate (`.clog:1-12`): unit id, corpus row CC-0128, repo, pin, path, source sha256 (verified), license GPL-3.0, purpose spending, base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f, date 2026-09-30, lane `w7-cu-0128-cardalog` (matches coverage.jsonl's lane for this cell), reviewer `queued` — correct for a first-round artifact (the queued-plus-reviewer-id form is only for artifacts already through an earlier round). W7 license-ruling disclosure judged per the ask: the header records the ruled license verbatim; LIMITATIONS discloses the promotion and corroborates it — I confirmed the pinned checkout's LICENSE opens "GNU GENERAL PUBLIC LICENSE / Version 3, 29 June 2007" and W7-makeup-selection.md:52 records "GPLv3 — promoted 2026-09-23". Disclosure honest and accurate; the underlying ruling is the user's settled 2026-09-30 decision, not re-judged.

### 6. Parse evidence — no finding (A5/A6)

VERIFICATION.md (cardalog section, :42-47) records command, exit 1, mechanical state `parse-rejected-route-prelock`, first diagnostic `cardalog check: CLOG-LC2-E-PARSE: …CU-128-muesliswap-pool-contracts.clog:218:44-218:44`. I reproduced it byte-identically:

```
$ _build/install/default/bin/cardalog check <artifact>   (from /Users/angerman/Projects/zw3rk/cabol)
cardalog check: CLOG-LC2-E-PARSE: /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-128-muesliswap-pool-contracts/CU-128-muesliswap-pool-contracts.clog:218:44-218:44: invalid character '['
exit 1
```

Line 218 col 44 is the `[` of the module/2 export list — the locked fixture's own line-1 form. Control: the route rejects the byte-locked fixture identically (`family_vesting_claim.clog:1:33-1:33: invalid character '['`, exit 1; fixture sha256 `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5` matches the style guide's record), exactly the HARNESS.md 2026-09-22 baseline. The rejection therefore stems from the sanctioned locked surface, not from any unsanctioned construct in the artifact.

**A6 determination: confirmed.** (a) every locked-surface form used is authority-sanctioned (fixture lines 1-2, 5-6; LD-D3 per Phase 8 authority and CLG-12; facts and clauseless entry per CLG-17; percent comments per authority §cardalog); (b) the parse failure is reproduced and logged. The artifact may be recorded accepted-pending-route.

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` artifact → `f5a3022f…96c9` (matches ask).
2. `shasum -a 256` pinned OnChain.hs → `7879dad2…fcbe7` (matches corpus record); file read in full.
3. Read pinned siblings: ConstantProductPool/Types.hs, ConstantProductPool/Utils.hs, BatchOrder/Types.hs, Utils/OnChainUtils.hs, ConstantProductPoolNFT/Utils.hs — every sibling citation in header/LIMITATIONS verified.
4. `_build/install/default/bin/cardalog check <artifact>` → exit 1, `CLOG-LC2-E-PARSE … :218:44-218:44: invalid character '['`.
5. `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog` → exit 1, `CLOG-LC2-E-PARSE … :1:33-1:33: invalid character '['` (same class; fixture sha matches style guide).
6. Forbidden-form grep on the artifact (cut `!`, `;`, `->`, `\+`, `not(`, `once(`, `findall(`, `forall(`, `bagof(`, `setof(`, `assert(`, `retract(`, `call(`) → no hits.
7. Foreign-marker grep (`/*`, `*/`, `#`, `//`) → no hits; percent-only comment scan outside code block → clean.
8. Tab and non-ASCII scan (`grep -n "$(printf '\t')"`; `LC_ALL=C grep -n '[^ -~]'`) → no hits.
9. Parenthesis/bracket balance and period-termination scan (python3) → 12/12, 1/1, all code lines terminated.
10. Lane id cross-check vs `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` → `w7-cu-0128-cardalog` matches.
11. Pinned LICENSE read → GNU GPL v3 (corroborates the disclosure).
12. `waves/W7-makeup-selection.md:52` read → row 128, "GPLv3 — promoted 2026-09-23".
13. Precedent reads: CU-017 (.clog tail + LIMITATIONS:40), CU-103 (.clog full + LIMITATIONS:90), CU-110 (.clog:120-143 + LIMITATIONS cardalog section), CU-150 (.clog:30-50,130-145), CU-019 (.clog:27,62,70-72), FC05 dispatch.clog (full), locked fixture (full), REVIEW-RUBRIC.md, sections/cardalog.md, PHASE8-DESIGN-ACTIONS.html §cardalog LD-D1/LD-D2.

## What I did NOT check

- No dune/make builds (forbidden by the ask); the parse gate used the pre-existing `_build/install/default/bin/cardalog` binary as the ask directed. Had it been missing or stale, that would have been recorded as a finding; it ran.
- The four sibling-language artifacts of this unit (cabol/pascard/adabasic/karda) were not reviewed here. Unit-level reconciliation item for the controller (per the ask, not a per-cell defect): the cabol lane rendered an expressible subset with several disclosed fail-open drops (LIMITATIONS.md cabol section :10-13) while cardalog/pascard/adabasic/karda are whole-policy fail-closed — the unit's languages tell consistent leg inventories but divergent postures.
- The lane's self-reported internal checks (shasum/scans) cannot be verified as having been run by the lane; I corroborated their content by re-running equivalents.
- The corpus row's own license metadata record was not re-derived (user settled the ruling 2026-09-30; disclosure judged only); the pinned LICENSE file was checked instead.
- The GPL-3.0 text compatibility of the artifact was not legally analyzed — out of scope; the rubric requires the recorded user decision, which W7-makeup-selection.md documents.
- Forms after line 218 were not mechanically validated by the route (the parser stops at the first error, line 218 being the first code line) — inherent to the pre-lock route and identical for the locked fixture; the A3 judgment was made by sanction review of the full text instead.
- Campaign ledgers (units.jsonl structure beyond the lane grep, review-log.jsonl, STATUS.md) were not audited; not needed for this verdict and read-only for me.
