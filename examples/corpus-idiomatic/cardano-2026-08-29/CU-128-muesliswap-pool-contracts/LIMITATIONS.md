# LIMITATIONS — CU-128-muesliswap-pool-contracts

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- ApplyPool arm (OnChain.hs:254-390) fails closed at dispatch: the pairwise order walk (applyOrders 359-376, applyStep 392-427) has no locked spelling (no input/output enumeration or runtime list indexing); its batcher-signature (383), batcher-license (384), mint-delta (388) and datum-immutability (378-380) legs are recorded in the banner, not rendered
- License-deadline legs (DirectSwap 237; ApplyPool 384) dropped: licenseDeadline (OnChainUtils.hs:88-97) needs runtime-index input selection, single-token-name enumeration and base-256 name decode; fail-open (expired-license txs accept); strict-after reading pinned per CBL-27
- hasNoInputFromBatcher (238; Utils.hs:76-86) dropped: any-input inline-datum shape scan inexpressible; fail-open (batcher-order inputs pass)
- assertPoolValue leg 1 (229; OnChainUtils.hs:29-43) dropped: distinct-value-entry census has no probe; fail-open (extra assets in the pool output pass); no LP-presence leg invented since the source permits no-LP pools
- mint == mempty (234) only partially restated: mint==0 enforced on LP/NFT/factory assets via value-of-mint-asset; minting any other asset passes (fail-open) — R4MV (2026-10-13): the exact form is count-mint-assets = 0 (CBL-31/CBL-42, the whole-mint census); the accepted artifact is byte-frozen this wave (goal §0.7) and keeps the per-asset restatement as history.
- poolNFTOf unity-scan (NFT/Utils.hs:14-20) replaced by a disclosed placeholder name (CBL-30(3)); a value with two distinct quantity-1 tokens under the NFT policy passes where the source errors (fail-open); LP name pinned = NFT name (OnChain.hs:195) — R4-P2 (2026-10-13): the compile-time parameter channel now exists (CBL-41 SCRIPT-PARAMETERS SECTION, R4-P1; values from the `cabol compile --params` deployment sidecar, SUB-PARAM-1) and is the sanctioned spelling for this deployment-configuration placeholder — a sidecar value configures what the policy checks, never what the script IS — the LP token name as a declared leading Data binder applied from the sidecar; the fail-open two-token deviation stands as recorded history (goal §0.7).
- Own input/output identification keyed by script-credential census==1 instead of the purpose TxOutRef (findOwnInputV2, Utils.hs:94-102) and the NFT-holding output filter (181-186): outputs at the credential without the NFT reject here (stronger); staking-credential variants admitted (CU-116 corner)
- mustFindScriptDatum also resolves hash-witnessed datums (OnChainUtils.hs:56-63); the artifact reads INLINE only (fail-closed); continuation-datum arity beyond field 2 is not re-asserted
- PoolDatum Eq instance excludes pdSwapFee (Types.hs:34-39): DirectSwap continuity deliberately leaves swapFee unchecked — a source-faithful re-fee right, not an omission
- S9(18) COMP-5 arithmetic is surface-bounded: feeDen^2*oldA*oldB and the LHS product exceed 18 digits on large pools where the source's unbounded Integer stays exact
- ADA-side pools: a datum coin carrying the V2 adaCoin ('','lovelace') keys the custody folds unlike the V3 lovelace entry ('','') the probes special-case (transform.ml:2662-2666) — such swaps reject (fail-closed corner)
- OneSideDeposit's calculateSwapAmount needs calSqrt (Utils.hs:33-46, 106-115) — no sqrt intrinsic (the CU-010 gap shape); already subsumed by the arm-level reject

Lane uncertainties for the reviewer: License recorded as GPL-3.0 exactly as the controller's row gives it (W7 user-ruling promotion; I did not independently verify the repo's license file — disclosure per the ask's caveat). The ADA-corner limitation rests on the probes treating empty policy+name as lovelace (transform.ml:2662-2666); if the route normalizes V2 ('','lovelace') datums that corner is void. The CU-213 citation in my banner is second-hand (taken from CU-110's accepted banner), not verified in-tree. No parse/compile was run — the ask forbids it; locked forms are expected to be route-rejected (A6). The ApplyPool arm-level fail-closed posture is my CBL-28(b) judgment call (without the walk, leg 7's mint==declared-delta tie lets the batcher mint arbitrary LP); a reviewer could instead prefer rendering its expressible legs before rejection — the banner records the full leg inventory either way.

## pascard

- Whole DirectSwap policy inexpressible: value-length classification assertPoolValue (OnChainUtils.hs:29-43) needs Value algebra (PAS-15(12))
- Pool-NFT identity, factory-coin quantity 1, LP-unchanged checks: asset-class value lookups (PAS-15(12)); NFT/factory/license symbols are compile-time params left unconsumed (PAS-21(3))
- Mint-empty check (OnChain.hs:234): no mints-nothing form evidenced; MintsExactlyOne/AuthoritySpent would fabricate conditions (PAS-11)
- Fee-adjusted constant-product bound (checkSwap :207-227, feeDen=10000): multiplication/subtraction/max/if-then-else (PAS-15(5)/(11))
- Output-datum continuity datum==outputPoolDatum (:190,:236): mustFindScriptDatum partial lookup (PAS-15(8)) + record equality (PAS-15(11))
- License-deadline validity fence (:237,:384): strict after would spell StartsAfter (PAS-16) but operand needs input-by-index via redeemer payload, value lookup, byte decode — inexpressible; no deadline const fabricated
- hasNoInputFromBatcher orderbook-V2 isolation (Utils.hs:76-86): list scan, inline-datum decode, bytes comparison (PAS-15(6)/(8)/(10)/(11))
- Batcher signature (:334-336,:383): signer is a redeemer Address payload — PAS-13/PAS-08 bar carrying it; datum relocation barred as fabricating a field the source never reads (PAS-21(3))
- LP-mint==liquidity-delta (:317,:326,:388) and untamperedDatum (:378-380): value lookup + arithmetic + output-datum read
- applySuccess fold over user inputs/outputs (:341-376): loops/recursion (PAS-15(6)/(7)), OrderDatum decode with Address/Maybe/variant/TokenName/ByteString fields (PAS-15(3)/(8)/(10))
- validateDeposit/validateWithdraw/validateOneSideDeposit (:441-698): proportional rebalance, ADA fee adjustments, divides, calSqrt Newton iteration, minimum floors, receiver+datum-hash gates — all arithmetic/Option/if-else gaps
- PoolDatum Eq quirk recorded: hand-written Eq omits pdSwapFee (Types.hs:34-40) so DirectSwap's continuity leg does not pin the fee while ApplyPool's does; inexpressible either way
- Docstring numbering drift recorded: validateDirectSwap doc (:125-136) orders the ten demands differently than the implemented conjunction (:229-238); implemented conjunction taken as ground truth
- Dead imports recorded as plumbing: fromJust (:15), calSqrt (:53), hasSwapperLicense (:56) never called in this file
- Datum decode-rejects (unsafeFromBuiltinData, OnChain.hs:121-123) not carried — no datum binding declared; undeclared-redeemer rejection carried structurally by the exhaustive case
- Assert/error strings dropped (no reject channel, PAS-07); net acceptance relation vs source: strictly stronger — accepts nothing, disclosed total pool-liveness loss
- Parse gate not run (forbidden by ask): controller owns parser verification

Lane uncertainties for the reviewer: License: GPL-3.0 recorded exactly as the ask gives it and corroborated against the pinned checkout (LICENSE opens "GNU GENERAL PUBLIC LICENSE Version 3, 29 June 2007"); CU-128 is a W7 user-ruling promotion row, disclosed here per the ask, with license reconciliation owned by the controller. Posture: I took fail-closed PAS-19(b) (branches authorize reserve movement and LP mint/burn), the review-endorsed accepted line (w4-r1 CU-103-pascard review class 3; W7 CU-114/CU-062 siblings) over same-wave CU-115/CU-110/CU-130 bare accepts — senior review adjudicates. Parse gate NOT run (ask forbids parsers/builds; controller verifies) — pure route-register shell-2 artifact, expected to parse. Program name MuesliswapPoolContracts is slug-derived per PAS-14 (CU-116 spelling).

## adabasic

- Expressible shell only: SPENDING boundary + typed PoolDatum DIM + ApplyPool/DirectSwap SELECT CASE; every policy leg fails closed (ABA-22 rung b) -- this validator accepts nothing (net relation: strictly stronger than the source).
- DirectSwap pool-value shape (assertPoolValue entry count 4/5/6, Utils/OnChainUtils.hs:29-43) inexpressible -- no value access.
- DirectSwap pool-NFT continuity between spent input and the unique NFT-carrying output at the own address (OnChain.hs:171-193, :230) inexpressible -- no output access/iteration/value lookup.
- DirectSwap factory-coin ==1 on both sides (:231-232) inexpressible -- no value lookup.
- DirectSwap LP continuity, LP token name taken from the pool NFT (:195, :233) inexpressible -- no value lookup.
- DirectSwap empty-mint check (:234) inexpressible -- no mint access.
- DirectSwap fee-adjusted constant-product invariant, feeNum=swapFee feeDen=10000, Uniswap Eq (11) (:207-227) inexpressible -- operands unreadable, no arithmetic.
- DirectSwap datum-equality leg (:190, :236) inexpressible -- no output-datum resolution or datum equality; source PoolDatum Eq compares coinA/coinB/totalLiquidity but not swapFee (Types.hs:34-39).
- DirectSwap swapper-license expiry leg (:204-205, :237; OnChainUtils.hs:79-97) inexpressible -- indexed input access, license token-name-to-integer decode, and the deadline comparison; no ABA-21 >/>= spelling pinned since no deadline REQUIRE exists.
- DirectSwap hasNoInputFromBatcher (:238; ConstantProductPool/Utils.hs:76-86) inexpressible -- input iteration + input-datum decode + "MuesliSwap_AMM" bytestring equality.
- ApplyPool batcher-signature leg (:334-336, :383) inexpressible -- the identity lives in redeemer field apBatcherAddress, not the datum, so Ctx.Signers membership has no expressible operand (ABA-15/ABA-20).
- ApplyPool batcher-license expiry leg (:338-339, :384) inexpressible (same missing machinery as the swapper leg).
- ApplyPool minted-LP == total-liquidity delta (:317, :326, :388) inexpressible -- no mint access or arithmetic.
- ApplyPool applyOrders fold over user inputs/outputs (:328-376) inexpressible -- no iteration (ABA-13), no second-UTxO OrderDatum decode.
- ApplyPool Deposit/Withdraw/OneSideDeposit step math (:441-530, :540-610, :625-698) inexpressible -- rebalance/pro-rata/sqrt arithmetic, value and address checks, and validOutDatum datum-hash matching all unsupported.
- ApplyPool untamperedDatum coinA/coinB/swapFee pin (:378-380, :390) inexpressible -- no datum equality.
- PoolParams (NFT/LP/factory symbols, hardcoded license policy ids b686e45c.../f94fd008..., Factory/OnChain.hs:72-87) not carried: no sanctioned constant-literal spelling (ABA-16); ABA-24(3) datum relocation set aside (CU-010 posture) as no leg could consume them.
- Redeemer fields (batcherAddress, licenseIndex) readable only as constructor selection (ABA-12/ABA-20); CASE ELSE covers the source's redeemer decode failure (:122).
- License recorded as GPL-3.0 exactly as the work order gives (W7 user-ruling promotion; disclosed in uncertainties).
- Parse route not run per the ask's no-parser/no-build rule; verification here is the structural self-check (header key order, skeleton, indentation, foreign-token and tab scans via grep) -- the controller owns the parse gate.

Lane uncertainties for the reviewer: License: GPL-3.0 recorded verbatim from the work order -- a W7 user-ruling promotion; the corpus row's own license record is controller-owned and I could not inspect it, so the promotion is disclosed here as required. The `after`-based license-expiry legs are inexpressible, so ABA-21's strict-vs-inclusive pin was never exercised: no >/>= deadline spelling exists in the artifact. Source nuance recorded, no claim made: PoolDatum's Eq omits swapFee (Types.hs:34-39) while ApplyPool's untamperedDatum compares swapFee explicitly (:378-380). PoolDatumV1 is a campaign stand-in (no schema products at base 2c2700dcc); per the guide this route parses accepted-pending-route, but I did not run the parse route -- the ask forbids parsers/builds; the controller verifies. Reviewer: queued, never self-accepted.

## karda

- Redeemer dispatch (ApplyPool/DirectSwap, OnChain.hs:112-119) is boundary-invisible on the locked surface (KRD-15(4)/(6)); neither leg's policy is rendered and the artifact fails closed (0b) — net acceptance relation strictly stronger: it rejects every spend the source admits.
- DirectSwap pool-value-shape, NFT/factory/LP quantity, own-output scan, and output-datum reads (OnChain.hs:181-236; OnChainUtils.hs:29-63; PoolNFT Utils) need the input/output/value traversal views — KRD-15(5) gap.
- DirectSwap no-mint leg (txInfoMint == mempty, OnChain.hs:234) needs the unsanctioned tx mint view — KRD-15(6) gap.
- Constant-product fee inequality (checkSwap, OnChain.hs:207-224) needs scalar *, -, and max-0 clamps — arithmetic unattested on this surface, with both reserves on the unreachable value side of [tx;datum].
- License-deadline fence (OnChain.hs:237,384; OnChainUtils.hs:79-97) needs input indexing by the redeemer-carried licenseIndex, a per-value token-name map read, and the big-endian bsToInteger decode; the source's `after` fence is strict (KRD-16) but unspellable here. — R4BS sharpening (2026-10-13, lane R4BS, fix round 1): the big-endian decode has a spelling now (bytes[`int(x)]; KRD-34 proposal) but its operand here is a token name read from a per-value map, not an admissible byte operand (declared bytes-shaped datum field, quoted string, or byte-view result), so the fence stays unspellable. The recorded decision stands as history (goal §0.7); no artifact byte changes.
- DirectSwap datum-unchanged leg (OnChain.hs:236) and ApplyPool untampered coinA/coinB/swapFee legs (OnChain.hs:378-380) need output-datum reads (mustFindScriptDatum, OnChainUtils.hs:56-63) — KRD-15(5) gap.
- ApplyPool batcher-signer gate (OnChain.hs:334-336,383) needs the redeemer-carried batcher Address via toPubKeyHash — the redeemer never reaches the policy.
- ApplyPool LP-mint == liquidity-delta leg (OnChain.hs:326,388) needs the mint view plus the output datum's totalLiquidity.
- applyOrders/applyStep order-application fold (OnChain.hs:341-376,393-427) and the Deposit/Withdraw/OneSideDeposit arithmetic incl. calculateDepositAmount, calculateSwapAmount (integer square root), getAmountOut, divide (ConstantProductPool/Utils.hs:57-124) are unexpressible; obligations recorded as comments only.
- Five PoolParams lifted currency symbols (OnChain.hs:97-103; Types.hs:53-62) have no locked construct: not relocatable into the datum record without reshaping the source's four-field PoolDatum; no placeholder literals exist (KRD-12) — recorded as a gap, not instantiated, not left unresolved symbols (KRD-19(3), CU-010 posture). — R4-P2 sharpening (2026-10-13, lane R4P2K): the compile-time parameter channel now exists (KRD-29, R4-P1: a `params:` declaration valued from the deployment sidecar; the applied instance is the only deployable artifact; SUB-PARAM-1); this bullet's subjects are identity-valued (policy ids / key hashes / credentials / script hashes) and remain unsanctioned in source AND sidecar (KRD-12; SUB-PARAM-1; FAM-2 unchanged — identity arrives only from the script context). The recorded decision stands as history (goal §0.7); no artifact byte changes.
- PoolDatum's asset-class-pair and integer field spellings exceed the attested PubKeyHash/POSIXTime locked set — owned by the PoolDatumV1 module record, gap recorded (module convention); fields declared for datum-shape fidelity, read by no leg.
- Not run: the karda syntax route (dune exec karda -- check) — the ask forbids parsers/builds; the controller owns the A6 accepted-pending-route verification at the integration gate.

Lane uncertainties for the reviewer: CU-128 is a W7 user-ruling promotion (post-acceptance follow-up; rulings of 2026-09-30): its corpus license record is empty or copyleft; the header records license GPL-3.0 verbatim as the work order directs, corroborated against the pinned tree's LICENSE (GNU GPL v3) but not independently re-derived. Senior review is queued; per the 2026-09-24/28 substitutions it may land on Kimi or GLM-5.3 — the header honestly says 'queued'. CU-115-teddyswap-uada (sibling AMM row) had no karda artifact at write time, so precedents are CU-110/CU-103/CU-010 (pool fail-closed posture) and CU-116 (same-org conventions). PoolDatumV1 is resolved from the karda checker's installed module set (fixture pattern; no module file in-repo). Syntax route NOT run — the ask forbids parsers/builds/compilers; locked-form verification is the controller's A6 accepted-pending-route check at the integration gate.

## cardalog

- D1-D5/A1/A4-A6: all value-token reads (assertPoolValue flatten-count OnChainUtils.hs:29-43, poolNFTOf, factory/LP assetClassValueOf) unexpressible — no value algebra on the locked surface.
- D6/A7: the tx mint field is unexposed — the no-mint check (OnChain.hs:234) and minted-LP==liquidity-delta check (:388) are gapped.
- D7: the constant-product fee inequality with inX = max 0 (newX - oldX) (OnChain.hs:207-224) needs arithmetic construction beyond ground comparisons — unattested.
- D8/A9: output-datum resolution and equality (mustFindScriptDatum OnChainUtils.hs:56-63) and the coinA/coinB/swapFee tamper checks are unexpressible — no output-datum/address relations.
- D9/A3: the strict-after license-deadline validity legs are unexpressible — positional txInputs !! licenseIndex, the value-map lookup and bsToInteger byte decode (OnChainUtils.hs:79-97) have no constructs; the deadline is derived, not a ground constant.
- D10: hasNoInputFromBatcher (Utils.hs:76-86) — the tx-inputs walk with per-input OrderDatum decode has no attested relation.
- A2: the batcher-signature check is unexpressible — the required signer is toPubKeyHash of the redeemer payload's Address (OnChain.hs:334-336); payload unreachable (no redeemer-pattern heads) and address destructuring unexposed, so no tx_signer goal is spelled.
- A8: the whole batch-order engine (user input/output filtering OnChain.hs:341-355, applyOrders fold :359-376, applyStep guard/dispatch :393-427, Deposit/Withdraw/OneSideDeposit validation :441-698) is unexpressible — recursion plus the gaps above.
- Posture: whole-policy CLG-17(b) reject-all — net acceptance strictly stronger than the source; both branches reject everywhere, never fail-open.
- PoolParams' five deployment symbols (Types.hs:53-62) have no cardalog call site; datum relocation declined, no currency-symbol/token-name/hash literals fabricated (CLG-19.3/CLG-10).
- Accepted-pending-route (A6): locked forms not checkable on today's route; this lane ran no builds, parsers, or compilers (controller verifies).
- Source Eq quirk preserved as record: datum==outputPoolDatum (D8) uses the custom PoolDatum Eq that omits swapFee (Types.hs:34-39).

Lane uncertainties for the reviewer: License: W7 user-ruling promotion row — recorded exactly GPL-3.0 per the work order; the pinned checkout's LICENSE (read this session) is GNU GPL v3, consistent. Source quirks recorded, never normalized: the OnChain.hs:125-136 doc-comment list is stale vs the :229-238 code order, and the PoolDatum Eq used by datum==outputPoolDatum (D8) omits swapFee (Types.hs:34-39). Posture follows CU-103/CU-110 (same single-constructor-datum AMM shape) and matches this unit's pascard/abas siblings (both branches load-bearing, net strictly stronger). Accepted-pending-route (A6): no check route run — the lane ran no builds/parsers/compilers per the work order; the controller verifies. Checks I ran: shasum -a 256 (match), header token-order scan, code-only forbidden-form scan, paren balance — all OK.
