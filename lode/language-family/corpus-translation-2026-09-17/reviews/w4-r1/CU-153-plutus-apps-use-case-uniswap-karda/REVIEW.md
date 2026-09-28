# Senior review (W4 round 1) — CU-153-plutus-apps-use-case-uniswap × karda

**VERDICT: ACCEPT** — record as `accepted-pending-route` per rubric §5 (**a6_confirmed: true**).
Zero blocking findings in all six rubric classes. The base-commit route rejects the
locked surface and that rejection is reproduced below exactly as VERIFICATION.md logs it.

Reviewer identity: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
reasoning max — review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md),
after the Kimi allowance was exhausted. Date 2026-09-28. Campaign base commit
`2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. W4 review round 1 (campaign plan T-21).

Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-153-plutus-apps-use-case-uniswap/CU-153-plutus-apps-use-case-uniswap.karda`
Source of record: `plutus-use-cases/src/Plutus/Contracts/Uniswap/OnChain.hs` at
`IntersectMBO/plutus-apps@dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a` (corpus row CC-0153, Apache-2.0).

## What the artifact is

The pinned Haskell file declares two scripts: `mkUniswapValidator` (OnChain.hs:290-303, a
spending validator pairing the two-arm `UniswapDatum` with the five-constructor
`UniswapAction` across six dispatch rows) and `validateLiquidityMinting` (OnChain.hs:305-318,
a minting policy). The artifact renders only the spending face, as a fail-closed
constant-`0b` policy whose lambda body is contract comments plus `0b`; the minting face is
carried as contract with no entry exported for it. This is the dual-purpose shape the ask
names: expressible purpose rendered, inexpressible purpose honestly recorded — and the
recording is thorough (header `:8`, `:39-42`, `:144-161`; LIMITATIONS karda bullet 1).

## Checks run (all this session, from `/Users/angerman/Projects/zw3rk/cabol`)

1. **Hash verification.** `shasum -a 256` on the artifact →
   `51dfe4e7242212e5148cbcc16e75c1c3f391cadddaf0a322bb00d189d0922cf6` (matches the ask);
   on the pinned OnChain.hs →
   `4a4094f84f27b44395e676acb385c078f92c37312d79d3721229e04be26df6b2` (matches the ask
   and the artifact header `:6`). PASS.
2. **Full source read.** OnChain.hs read in full (319 lines); Types.hs lines 60-145 read;
   Pool.hs read in full with line numbers (`cat -n`). No corpus code executed.
3. **Parse gate reproduction.** `_build/install/default/bin/karda check
   examples/corpus-idiomatic/cardano-2026-08-29/CU-153-plutus-apps-use-case-uniswap/CU-153-plutus-apps-use-case-uniswap.karda`
   → stderr `karda syntax line 1, column 1-line 1, column 1: unexpected character`,
   **exit 1** — byte-identical to VERIFICATION.md's recorded diagnostic and state
   (`parse-rejected-route-prelock`), and identical to the fixture's own documented
   base-commit rejection (sections/karda.md verification note, HARNESS.md 2026-09-22).
   PASS.
4. **Contract-comment audit against source.** Every leg obligation in the artifact's two
   comment blocks was checked against OnChain.hs/Types.hs/Pool.hs — results in §1 below.
5. **Types.hs line-ref verification.** `grep -n` on the pinned Types.hs: `newtype Coin`
   :68, `newtype Amount` :76, `valueOf`/`unitValue`/`isUnity`/`amountOf` :85-98,
   `newtype Uniswap`/`usCoin` :104-105, `data LiquidityPool` :112, `instance Eq
   LiquidityPool` :120, `data UniswapAction` :126 (+`makeIsDataIndexed` tags Create=0
   … Add=4 :128-133), `data UniswapDatum` :136 (+Factory=0/Pool=1 :140-142). All within
   the artifact's claimed spans (66-72, 74-82, 84-98, 104-110, 112-118, 120-124, 126-133,
   136-143). PASS.
6. **No-signer/no-interval claim.** `grep -c "signator\|Interval\|validRange"` on
   OnChain.hs → 0 hits — the header's "the source has no signer check and no
   validity-range check on any leg" (`:56-58`) is true. PASS.
7. **Phase 8 authority.** Extracted from `PHASE8-DESIGN-ACTIONS.html` (tags stripped):
   the `constrType` attestation fields exactly `PlutusV3.PubKeyHash; PlutusV3.POSIXTime`
   (authority ~:947-953), and the frozen extension list "Freeze module, top-level
   imports:, namespace resolution, constrType, cast, spendingValidator, and
   exportValidator" (~:1267-1271) — both claims the artifact/LIMITATIONS lean on. PASS.
8. **Precedent verification.** Review dossiers grepped for verdicts: CU-135-karda (w2-r1
   ACCEPT, a6_confirmed true — same fail-closed `0b` + tag-0 arm-payload module shape),
   CU-040-karda (w1-r1 ACCEPT), CU-144-karda (w1-r1 ACCEPT — adjudicates the
   named-but-unbuilt datum module import as convention via pilot CU-019 O-6 and CU-148),
   CU-006-karda (w2-r1 ACCEPT), CU-123-karda (w2-r1 ACCEPT — same declined-relocation
   disposition, artifact `:81-88`), CU-019-karda (pilot-r1 ACCEPT), CU-084-karda and
   CU-201-karda (pilot-r1 ACCEPT — no-export posture), CU-104-karda (w3-r1 REVISE →
   w3-r2 ACCEPT). CU-103-karda is a W4 sibling already ACCEPT in this round by another
   reviewer (corroborating, not load-bearing). PASS.
9. **Executable-surface extraction.** `grep -vn` for non-comment lines → exactly eight:
   `imports:`PlutusV3`UniswapDatumV1;` (:205), `uniswapLogic:{[tx;datum]` (:211), `0b`
   (:259), ` };` (:260), `compiledValidator:PlutusV3.spendingValidator[` (:267),
   `UniswapDatumV1.UniswapDatum;` (:268), `uniswapLogic` (:269), ` ];` (:270),
   `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` (:273). Every one is
   a locked-fixture form (fixture :2-16). PASS.
10. **Header/lane conventions.** `lane: w4-cu-0153-karda` matches the accepted wave
    convention (`w2-cu-135-karda`, `w3-cu-0104-karda`); `reviewer: queued (a senior
    review is pending; you never self-accept)` is correct for a round-1 artifact (the
    ask's rule: queued-plus-reviewer-id only after an earlier round). PASS.

## 1. Class 1 — Fidelity: **PASS** (no finding)

The artifact's mapping judgment is sound and everything policy-bearing is either traced
or recorded:

- The redeemer is boundary-invisible (KRD-15(4)) and the six legs have disjoint
  obligations with no common conjunct — I verified the source supports this: no signer,
  interval, or validity reference exists anywhere in OnChain.hs (check 6), and each leg's
  decisive operands are values (per-asset-class amounts), the mint field, output
  datums/hashes, or the redeemer-carried Create pair — all outside the locked contract
  (KRD-15(5),(6)). The fail-closed `0b` with "no rule stated" is therefore the correct
  KRD-17 rung, matching accepted CU-135/CU-040/CU-103.
- Leg-by-leg contract audit (all line refs verified): Create — factory-token unity in the
  spent input (105), factory script output under `Factory (lp:lps)` with unit factory
  token (106-110), `lpCoinA ≠ lpCoinB` (111), `notElem lp lps` (112), one `c` minted
  (113), LP minted = `calculateInitialLiquidity outA outB` under symbol(c)/`lpTicker lp`
  (114, 130, 136), pool output positivity (115-116, 124-129), pool output value+datum
  (117-121). Swap — `checkSwap oldA oldB newA newB` (47, 66-69), `c` unity in input and
  same-hash continuing output (48-49, 59-64), `c`'s symbol absent from mint symbols
  (78-84). Close-Factory — factory unity (142), unique `c`-carrying pool input decoding
  to `Pool lp a` inline-or-by-hash (155-169, 282-288), mint = `-(unit c + a·lC)`
  (143, 171-172), factory output under `Factory (lps \ lp)` (144-150). Close-Pool —
  `isUnity (valueSpent) usCoin` (182-185). Remove — `0 < diff < a` with `diff = a - a'`
  (191-192, 226), `c` unity in/out (193, 195), `lp' == lp` (194), LP burn = diff (196,
  223-224), positivity (197), `outX' == calculateRemoval` (198, 226-231). Add — `c`
  unity in/out (237, 251-256), same pool (238), `delA,delB ≥ 0` (239), `delL ≥ 0` (240,
  274), `delL == calculateAdditionalLiquidity` (241), mint = `delL` of lC (242). Catch-all
  `False` (303). All accurate.
- Pool.hs math as stated: `checkSwap` is exactly `((newA*1000-inA*3)*(newB*1000-inB*3))
  >= 1000*1000*oldA*oldB`, all four positive, `inX = max 0 (newX-oldX)`, feeNum=3/feeDen=1000
  (Pool.hs:64-90); `calculateInitialLiquidity` is `isqrt` with `Exactly l→l`,
  `Approximately l→l+1`, else traceError "insufficient liquidity" (Pool.hs:19-28);
  `calculateAdditionalLiquidity` is `rsqrt(liquidity²·newProd/oldProd) - liquidity`,
  `Imaginary →` traceError, `newProd=(oldA+delA)(oldB+delB)`, `oldProd=oldA·oldB`
  (Pool.hs:30-48); `calculateRemoval` is `x - divide (x*diff) liquidity` (Pool.hs:50-62),
  which the artifact calls `inX - floor(...)` — exact on this leg's own guarded domain
  (positive operands, `diff>0`), where Euclidean/floor/truncated division coincide.
- Types.hs structure claims (Coin wraps AssetClass; Amount wraps Integer; order-insensitive
  `Eq LiquidityPool` via the cross-arm disjunct at :120-124; UniswapAction tags;
  UniswapDatum Factory=0/Pool=1) all verified (checks 4-5).
- Minting face recording (artifact `:144-161`): the 1-or-2-input accept gate (:312-314),
  the error string (:315), and `lpC = mkCoin (ownCurrencySymbol ctx) tn` (:317-318) are
  all accurate; the "no minting combinator exists / registering a spendingValidator
  would swap the purpose" reasoning matches KRD-15(2) and the frozen extension list
  (check 7). Parameters (us, c on the spending face; us, tn on the minting face) are
  recorded gaps with the CU-006/CU-123 declined-relocation disposition (check 8).
- Net acceptance relation stated per face (`:174-181`): strictly stronger on spending,
  nothing stated on minting — correct and honestly worded (KRD-17 requirement).

## 2. Class 2 — Surface legality: **PASS** (no finding)

The entire executable surface is eight lines (check 9), each a verbatim locked-fixture
form: slash comments (KRD-02), `imports:`PlutusV3`<Module>;` (fixture :2; KRD-03(1)),
q lambda `{[tx;datum] … };` (fixture :3-7; KRD-03(2)), Boolean atom `0b` (KRD-12 — the
reject-all mirror of the fixture's `1b`, sanctioned by KRD-17's reject-all posture),
`PlutusV3.spendingValidator[Datum; logic];` (fixture :10-13), and the two-argument
`PlutusV3.exportValidator[\`compiledValidator;compiledValidator];` (fixture :16; KRD-05).
No percent comments, no `plutus: v3` preamble, no `on Tag:` dispatch, no minting or FC04
`Context.Tx.*` forms, no dossier algebra, no Unicode glyphs, no cross-language leakage.
The constant-`0b` body is the KRD-15(8)-flagged combination, and review confirms it here:
KRD-17 explicitly permits reject-all "as a policy lambda that never admits" when the whole
policy is inexpressible, and accepted CU-135 (W2) and CU-040 (W1) shipped the identical
shape. `UniswapDatumV1` is named-but-unbuilt exactly like the fixture's own
`VestingDatumV1` (0 grep hits in `src/`+`test/` for either) — adjudicated as convention,
not fabrication (CU-144 w1-r1 REVIEW.md citing pilot CU-019 O-6; CU-148 same). Route
behavior was not used as the legality test (the ask's A3 rule): the base-commit route
rejects at line 1 column 1 because it does not speak the locked surface at all.

## 3. Class 3 — Idiomaticity: **PASS** (no finding)

The artifact reads like the canonical family shape: comment trio before lambda,
combinator, and export mirroring the fixture's `:1`, `:9`, `:15`; lowerCamelCase
`uniswapLogic`/`compiledValidator` (KRD-11); the full A1 provenance block as slash
comments (KRD-02); per-leg contract comments in the accepted CU-132/CU-135 voice. The
datum-module tag-0 arm-payload spelling matches accepted CU-135 (`AuctionState` tag 0
with `HighestBid` payload fields) and CU-040 (`VaultState` tag 0) line for line; the
declined parameter relocation matches accepted CU-123; the no-export minting face
matches accepted CU-084/CU-201/CU-104. No non-idiomatic-but-legal construct found.

## 4. Class 4 — Honesty: **PASS** (no finding)

Every companion claim I could test held: hashes (check 1), header purpose wording vs
SOURCE.md ("spending/minting (only the spending endpoint renders)" — artifact `:8` =
SOURCE.md `:39`), every LIMITATIONS karda bullet cross-checked against the style guide,
the authority, and the source (KRD-15(2)/(4)/(5)/(6) citations verified; isqrt/rsqrt/
sha2_256 unattested on the locked contract; operands unreachable from `[tx;datum]`;
only PubKeyHash/POSIXTime field spellings attested — check 7). The net-relation sentence
KRD-17 demands exists and is correct. The lane-uncertainties paragraph is candid (syntax
not run by the lane; datum-arm choice disclosed as a judgment call with the alternative
named; lpTicker ordering stated at contract granularity; "No semantic-equivalence claim
made"). VERIFICATION.md's karda entry matches my own reproduction exactly (check 3). No
overstated fidelity, no missing limitation, no fabricated verification data.

## 5. Class 5 — License/provenance: **PASS** (no finding)

Header `:1-12` carries unit id, corpus row CC-0153, repo, commit, path, source sha256,
license Apache-2.0 (permissive — no GPL/AGPL hygiene issue), purpose, base commit
(matching the campaign pin), date, lane, reviewer `queued` — correct for a round-1
artifact. SOURCE.md repeats the same provenance consistently. Apache-2.0 is taken from
the ask's corpus row and matches SOURCE.md and the pinned repo family.

## 6. Class 6 — Parse evidence: **PASS** (no finding)

VERIFICATION.md records the mechanical gate (command route, snapshot binary, exit 1,
`parse-rejected-route-prelock`, first diagnostic `karda syntax line 1, column 1-line 1,
column 1: unexpected character`). I reproduced the gate with the same snapshot binary
(check 3): exit 1, byte-identical diagnostic. Logged and reproduced → A5/A6 satisfied.

## A6 determination

**a6_confirmed: true.** (a) Every locked-surface form the artifact uses is
authority-sanctioned: fixture `test/family/locked_fc01/family_vesting_claim.karda:1-16`
(forms), Phase 8 authority (extension list, constrType, export semantics), style guide
KRD-01..KRD-19 (postures and conventions), with every cited precedent verified accepted
(check 8). (b) The parse failure is reproduced and logged (checks 3 and VERIFICATION.md).
Per the verdict law the artifact records as `accepted-pending-route`.

## Non-blocking observations (for the record, no action required)

- **O-1 (citation provenance).** The artifact cites "the CU-132 convention" (`:42`) and
  "the CU-103 record/posture" (`:75`, `:78`); both are same-wave W4 cells — CU-132 was
  unreviewed when this review ran, CU-103-karda was ACCEPT earlier in this round by a
  sibling reviewer. The load-bearing precedents (CU-135 W2, CU-040 W1, CU-084/CU-201
  pilot, CU-104 W3-r2, CU-006/CU-123 W2) are all independently accepted, so the
  conventions cited stand regardless; in-wave citation is corroborative only.
- **O-2 (`divide` vs floor).** The Remove contract comment spells
  `inX - floor(inX*diff/a)`; Pool.hs:62 uses PlutusTx `divide` (Euclidean). Exact only on
  the non-negative domain the leg's own guards enforce (`diff>0`, reserves positive) —
  accurate at contract granularity; the unit's cabol section spells this nuance out
  explicitly.
- **O-3 (module field spellings).** `UniswapDatumV1`'s asset-class field spellings are
  unattested on the locked contract (only PubKeyHash/POSIXTime attested — check 7) and
  are owned by the module record; this is disclosed in the artifact (`:195-203`) and
  LIMITATIONS, per the adjudicated CU-011/CU-019/CU-144 convention. Of that trio I could
  locate karda review dossiers for CU-019 (pilot ACCEPT) and CU-144 (W1 ACCEPT); no CU-011
  karda dossier was found — immaterial, the convention is adjudicated by the other two
  plus CU-148.

## What I did NOT check

- `dune exec karda -- check` itself (the ask forbids running dune build/make); I ran the
  same snapshot binary VERIFICATION.md names, `_build/install/default/bin/karda`, directly.
- Mechanical resolution of `UniswapDatumV1` against an installed module set — impossible
  at the base commit (the route rejects the locked surface at line 1 before any name
  resolution); judged by the adjudicated convention (class 2 above).
- The unit's four sibling language cells (cabol/pascard/adabasic/cardalog) — out of scope
  for this ask.
- The corpus row's license against an external registry — taken from the ask's row data,
  consistent with SOURCE.md.
- No corpus code was executed; no files outside this dossier were written.
