# W7 r1 senior review — CU-128-muesliswap-pool-contracts × adabasic

**Verdict: ACCEPT** (accepted-pending-route per A6 — the artifact is fully
authority-sanctioned and the pre-lock route rejection is reproduced and logged).

**a6_confirmed: true.**

- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution
  (CLAUDE.md), after the Kimi allowance was exhausted. Date of review: 2026-09-30
  (session date 2026-10-02). Campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. W7 review round 1 (campaign plan T-21).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-128-muesliswap-pool-contracts/CU-128-muesliswap-pool-contracts.abas`
  (sha256 `1fd787fd8d5b0448235bb593fcd3557684ccc969e6d40441cb78468546f46418`,
  verified by me with `shasum -a 256`).
- Corpus source of record:
  `…/repositories/MuesliSwapTeam/muesliswap-cardano-pool-contracts/19f5418d385f/dex/src/MuesliSwapPools/ConstantProductPool/OnChain.hs`
  (sha256 `7879dad21ac9261398fd5c932ed511f07db67eb07037310023e5ad1aadcfcbe7`,
  verified by me — matches the expected hash). Read in full (698 lines).

Zero findings in all six rubric classes. No revise round required.

## 1. Fidelity (blocking) — PASS

Every policy-bearing literal, branch, operator, and state transition of the source
is either traceable in the artifact or recorded in `LIMITATIONS.md`. I audited the
banner's claims line-by-line against the pinned checkout:

- Redeeemer discrimination `ApplyPool{batcherAddress, licenseIndex}` (tag 0) /
  `DirectSwap{licenseIndex}` (tag 1): source `OnChain.hs:113-117`, tag order
  confirmed by `makeIsDataIndexed ''PoolRedeemer [('ApplyPool, 0), ('DirectSwap, 1)]`
  at `ConstantProductPool/Types.hs:51`. Carried as the `SELECT CASE REDEEMER` arms;
  the `CASE ELSE` arm honestly mirrors the source's redeemer decode failure
  (`OnChain.hs:122`).
- Typed datum decode mirror: `DIM PoolState AS PoolDatum = Ctx.Datum` mirrors
  `unsafeFromBuiltinData @PoolDatum` (`OnChain.hs:121`) — a missing/malformed datum
  rejects before policy, in every action. The `DIM` local is unread downstream
  because no datum-field leg is expressible; that is the recorded expressible
  subset, not a silent drop.
- All ten `validateDirectSwap` conjuncts (`OnChain.hs:229-238`) are enumerated in
  the banner with correct line cites and correct semantics; spot-verified each:
  pool-value shape (`assertPoolValue` entry count 4/5/6, `Utils/OnChainUtils.hs:29-43`
  — verified: 5 if LP+ADA, 4 if no-LP+ADA, 6 if LP+no-ADA, 5 otherwise);
  NFT identity (:230); factory 1/1 (:231-232); LP continuity with LP name taken
  from the NFT (:195, :233); empty mint (:234); the constant-product invariant
  (:207-227) — the banner's formula
  `(newA*feeDen - inA*feeNum)*(newB*feeDen - inB*feeNum) >= feeDen*feeDen*oldA*oldB`,
  `feeNum = swapFee`, `feeDen = 10000`, `inX = max 0 (new - old)`, four positives,
  Uniswap Eq (11) — is an exact transcription of `checkSwap` (:208-224, whitepaper
  cite at :222-223); datum equality (:190, :236) including the subtle and correct
  note that the source `PoolDatum` Eq compares coinA/coinB/totalLiquidity but NOT
  swapFee (`Types.hs:34-40`, verified); swapper license deadline (:204-205, :237;
  `licenseDeadline` decodes the sole token name under the policy via `bsToInteger`,
  `Utils/OnChainUtils.hs:79-97`, verified); `hasNoInputFromBatcher`
  (`ConstantProductPool/Utils.hs:76-86`, verified) with inline-datum decode against
  `scriptVersion = "MuesliSwap_AMM"` (`BatchOrder/Types.hs:60-62`, verified).
- All nine `validateApplyPool` conjuncts (`OnChain.hs:382-390`): verified against
  the source, including the batcher-signature leg's honest note that the identity
  comes from the redeemer's `apBatcherAddress` (`:334-336`), so `Ctx.Signers`
  membership (ABA-15) has no expressible operand; minted-LP == liquidity delta
  (:317, :326, :388); `applyOrders` fold (:328-376); `untamperedDatum` where
  swapFee IS compared explicitly (:378-380) — correct, and the banner correctly
  contrasts it with the Eq quirk on the DirectSwap side.
- `applyStep` (:392-427) and the Deposit/Withdraw/OneSideDeposit math
  (:441-530, :540-610, :625-698): the banner's descriptions match the source
  (batcher-fee/output-ADA subtraction, `calculateDepositAmount` rebalancing
  `ConstantProductPool/Utils.hs:57-74`, pro-rata divides :583-584,
  `calculateSwapAmount` with `calSqrt` :33-46/106-115, `getAmountOut` :117-124,
  `deltaLiquidity = out * totalLiquidity divide (reserveOut - out)` :680,
  `validOutDatum` :126-130).
- Compile-time `PoolParams` (:97-103; `Types.hs:53-62`) not carried — recorded in
  LIMITATIONS with the ABA-16 no-constant-literal ground and the ABA-24(3)
  relocation set-aside reasoned (no leg could consume a bound parameter). The two
  hardcoded license policy ids are recorded verbatim and match the source exactly:
  batcher `b686e45c9181618e20e26cf0e2fc1e9f336bb0df914e645b5adad5bd`, swapper
  `f94fd008635cf307663aadd995ed69d5fbbfd65f84679fc38254d664`
  (`ConstantProductFactory/OnChain.hs:72-76`, verified); factory token name hex
  `4d7565736c69537761705f414d4d` = "MuesliSwap_AMM" (`:64-70`, verified — hex
  decodes to exactly that ASCII); NFT/LP symbol provenance cites
  (`ConstantProductPoolNFT/OnChain.hs:41-43`,
  `ConstantProductLiquidity/OnChain.hs:40-42`) verified.
- Posture: both arms fail closed (`ABA-22` rung b); the required net-relation
  sentence is present and correct — "this validator accepts nothing … strictly
  stronger (it accepts strictly fewer transactions than the source) and must not
  be deployed in the source's place" (banner :126-132).
- Purpose preserved: spending — the pinned file's only script is `mkPoolScript`,
  a V2 Validator (`OnChain.hs:89-103`); SOURCE.md's claim verified. No swap.

## 2. Surface legality (blocking) — PASS

The artifact's entire code surface is 16 lines (extracted by stripping `'`
comments), every one sanctioned:

| Form | Sanction |
|---|---|
| `CONTRACT FamilyMuesliSwapPool` … `END CONTRACT` | ABA-01/17; fixture :1,15 |
| `TARGET PlutusV3` | ABA-03; fixture :2 (the locked spelling the pre-lock route rejects) |
| `USES PoolDatumV1` | ABA-03 (one module per line); fixture :3 |
| `VALIDATOR Pool` | ABA-04/17; fixture :5 |
| `    SPENDING CONTEXT Ctx` | ABA-04; fixture :6 |
| `    DIM PoolState AS PoolDatum = Ctx.Datum` | ABA-07; fixture :7 |
| `SELECT CASE REDEEMER` / `CASE <Constr>` / `CASE ELSE` / `END SELECT` | ABA-12; Phase 8 authority LD-A4 supplemental example (PHASE8-DESIGN-ACTIONS.html:753-760) |
| `REJECT "…"` (quoted message) | ABA-06; LD-A4 |
| `END VALIDATOR` | ABA-04; fixture :14 |

No invented syntax, no cross-language leakage: tab count 0, CR count 0, indent
ladder 4/8/12 only, no `*>`/`WITH`/`MATCH`/`CONST`/`IMPORT`/`TRANSACTION_*`/loop
forms in code lines (grep scans above; `{`,`}` and `--` occur only inside
apostrophe comments as prose describing Haskell record syntax). W7 license
disclosure: header records `license: GPL-3.0` verbatim, LIMITATIONS discloses the
user-ruling promotion; the pinned checkout's LICENSE is GNU GPL v3 (corroborated
by me). Subject selection: the corpus row's pinned path is the pool validator
itself — no lane-invented subject; sibling-file mentions are provenance for the
lifted parameters, correctly cited.

## 3. Idiomaticity (quality) — PASS

Reads like the campaign's canonical artifacts. Matches the accepted precedent set
exactly: `USES PoolDatumV1` / `DIM PoolState AS PoolDatum` / `VALIDATOR Pool` is
the accepted CU-110 shape verbatim; the per-arm rationale-comment + one-`REJECT`
-per-inexpressible-leg ladder + `CASE ELSE REJECT "unsupported redeemer"` is the
ABA-22 DO example (CU-017, r1 ACCEPT). Naming per ABA-17, header key set and
lowercase spelling match every accepted artifact I inspected (CU-017/103/110),
one statement per line, apostrophe comments, four-space indents. No deviation
from accepted precedent found.

## 4. Honesty (blocking) — PASS

Every testable claim in SOURCE.md / LIMITATIONS.md (adabasic sections) audited:
provenance hashes (verified by me), purpose claim (`OnChain.hs:89-103`, verified),
each inexpressibility claim cross-checked against the source and the ABA-08/13/16/20
gap tables (the surface indeed exposes no value/mint/input/output-datum/iteration/
arithmetic access; redeemer access beyond constructor selection is unattested),
the Eq-omits-swapFee nuance (verified, and correctly distinguished from
ApplyPool's explicit swapFee compare), the ABA-21 non-exercise note (no deadline
REQUIRE exists — true), the license promotion disclosure, and the lane's honest
"parse route not run by the lane; controller owns the parse gate" statement —
the controller's VERIFICATION.md parse data is genuine (reproduced by me, below).
No overstated fidelity anywhere; the banner explicitly states the validator is
strictly stronger and undeployable in the source's place.

## 5. License / provenance (blocking) — PASS

Header carries all twelve A1 keys with correct values: unit-id, corpus-row
(CC-0128), source-repo, source-commit (19f5418d…), source-path, source-sha256
(matches my `shasum`), license (GPL-3.0, matches units.jsonl and the pinned
LICENSE), purpose (spending), base-commit (matches the campaign pin), date
(2026-09-30), lane (`w7-cu-0128-adabasic` — matches coverage.jsonl exactly),
reviewer (`queued` — correct for a first-round artifact; this is W7 r1).

## 6. Parse evidence (blocking) — PASS

VERIFICATION.md records the adabasic gate: command, exit 1, mechanical state
`parse-rejected-route-prelock`, first diagnostic
`…/CU-128-muesliswap-pool-contracts.abas:142:1: [ABAS-E2101] TARGET requires a dotted ta…`.
I reproduced it myself from the repo root:

```
$ _build/install/default/bin/adabasic parse \
    examples/corpus-idiomatic/cardano-2026-08-29/CU-128-muesliswap-pool-contracts/CU-128-muesliswap-pool-contracts.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-128-muesliswap-pool-contracts/CU-128-muesliswap-pool-contracts.abas:142:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

Identical first diagnostic (full text "…dotted target name"; the ledger truncates
at "dotted ta" — same diagnostic), identical exit. Line 142:1 is `TARGET PlutusV3`,
byte-identical to the locked fixture's line 2 — i.e. the route rejects the locked
spelling itself, which is A6 evidence, not a defect.

**A6 determination:** every locked-surface form in the artifact is
fixture/Phase-8/style-guide sanctioned (class 2 table above) AND the parse failure
is reproduced and logged → `a6_confirmed = true`; the artifact qualifies for
`accepted-pending-route`.

## Checks run (all executed in this session)

1. `shasum -a 256` on the artifact and the corpus source — both match the ask
   (artifact `1fd787fd…`, source `7879dad2…`).
2. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` →
   `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` — matches
   the style guide's tier-1 pin.
3. `_build/install/default/bin/adabasic parse <artifact>` from the repo root →
   exit 1, diagnostic above (reproduces VERIFICATION.md).
4. Full read of the 698-line pinned `OnChain.hs` plus the seven cross-file claim
   targets: `ConstantProductPool/Types.hs` (all), `Utils/OnChainUtils.hs` (all),
   `ConstantProductPool/Utils.hs` (all), `ConstantProductFactory/OnChain.hs`
   (through :165), `ConstantProductPoolNFT/OnChain.hs` (:1-50),
   `ConstantProductLiquidity/OnChain.hs` (:1-50), `BatchOrder/Types.hs` (all).
5. Tab/CR scan (`awk`) → 0/0; foreign-token grep over code lines → clean;
   indentation census → {4, 8, 12}; code-line extraction → the 16-line surface in
   class 2.
6. Read-only ledger reads: `coverage.jsonl` CU-128 rows (lane, sha, diagnostic,
   state) and `units.jsonl` CC-0128 (license GPL-3.0, promotion record, pin).
7. LICENSE corroboration: pinned checkout `LICENSE` opens "GNU GENERAL PUBLIC
   LICENSE Version 3, 29 June 2007".
8. Phase 8 authority greps: LD-A4 supplemental `SELECT CASE REDEEMER` block
   (PHASE8-DESIGN-ACTIONS.html:753-760) and the AdaBasic surface inventory (:699).
9. Precedent comparison: CU-017, CU-103, CU-110 `.abas` (REJECT-ladder shape,
   USES/DIM naming, header key convention, reviewer fields).

## What I did NOT check

- The unit's other four language artifacts (cabol/pascard/karda/cardalog) — out of
  scope for this per-artifact review; their LIMITATIONS sections were read for
  context only. Unit-level posture divergence (cabol's partial fail-open drops vs
  this artifact's reject-all) is a controller reconciliation item per the ask, not
  a per-cell defect.
- No dune build/make/test runs (forbidden by the ask); no corpus code executed;
  nothing outside my dossier written.
- The W7 selection bookkeeping (`waves/W7-makeup-selection.md`) and the
  units.jsonl "W1-candidate" wave label — controller-owned, not scored here.
- The underlying GPL-3.0 suitability question — settled by the user on 2026-09-30
  per the ask; I judged the disclosure only (which is proper and verbatim).
- The `PoolDatumV1` campaign datum-module's field spellings cannot be resolved at
  this base (no schema product); the artifact's schema note is consistent with the
  fixture `VestingDatumV1` pattern and the accepted CU-110 precedent, which is all
  the surface-baseline caveat permits a reviewer to confirm.
