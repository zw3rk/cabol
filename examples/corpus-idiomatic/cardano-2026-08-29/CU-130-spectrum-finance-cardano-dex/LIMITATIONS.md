# LIMITATIONS — CU-130-spectrum-finance-cardano-dex

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- selfIdentity (PPool.hs 198, 206): dynamic list indexing has no probe; all reads census-pinned; a mis-pointed selfIx accepts where the source rejects (weaker; guards nothing further once reads are pinned)
- noMoreTokens (249-256): pValueLength has no value-entry-count probe; leg not restated on Deposit/Redeem/Swap (weaker: value reshuffles pass here)
- ChangeStakingPool (275, 177-184) + action catch-all (87): no list-head probe for stakeAdminPolicy; arm rejects all action values (fail-closed CBL-28(b); stronger vs the empty-policy runtime error, weaker on authorized changes)
- successor identification (164-175, 261): census == 1 + NFT fold == 1 replaces the whole-outputs scan; multi-pool-output txs and off-address successors reject (stronger, CU-110/CU-056 disclosure)
- input identification: census == 1 replaces redeemer-index keying; extra script inputs reject (stronger)
- input NFT unchecked on both sides (faithful to the source, which keys self by index)
- parameter relocation (CBL-30(3)): config read from the spent UTxO's inline datum; a present well-shaped inline datum now preconditions every arm including Destroy, and malformed-but-consistent config pairs reject at the decode (stronger; instance/trust-model change)
- confPreserved (246) pinned field-wise (5 data-equals + 2 int compares) — exact for the 7-field record; successor probes enforce the INLINE wrapper, matching the source's POutputDatum pmatch direction (238-239)
- arithmetic width: S9(18) COMP-5 per CBL-22; R1 CD (CU-130 defect fix, 2026-10-07): the source's 19-digit maxLqCap literal (2^63-1) exceeds the integer-literal path's sanctioned range (+/- (2^62-1), now a located refusal), so the artifact pins maxLqCap = 4611686018427387903 (2^62-1) and near-ceiling pool decodes clip one bit earlier than the source, whose unbounded ints stay exact
- not run by this lane: parser/build checks (the ask forbids compiler runs); parse status on the pre-lock route not reproduced — verification is controller-owned

Lane uncertainties for the reviewer: 1) The source's shared tlet bindings (217-233) precede the action pmatch; under strict Plutarch plet they may force findPoolOutput even for ChangeStakingPool (DCE-dependent). The artifact follows the policy-level per-arm `valid` reading; that arm rejects regardless, so no acceptance consequence. 2) The MOVE 9223372036854775807 literal (19 digits into S9(18) COMP-5) and near-ceiling lq0 behavior were not executed by this lane — controller verifies parse/arithmetic. 3) I considered and rejected a selfIx == TX-INDEX check as incomparable (inputs list position is not the outRef index component in general); the census substitution was chosen instead. 4) Sibling CU-130 languages went bare-accept; unit-level reconciliation is controller-owned.

## pascard


- Lane w3d3 (FAITHFUL, Wave 3d-3): the unit is open-world PasCard over the shared substrate; the r27 RECORDED GAP (unknown-predicate refusal) is retired. PoolConfig (Constr 0 [poolNft, poolX, poolY, poolLq AssetClass = Constr 0 [cs, tn], feeNum, stakeAdminPolicy list, lqBound]) and PoolRedeemer (Constr 0 [action, selfIx]) decode as nested records; action 3 is Destroy, 2 Swap, 0/1 Deposit/Redeem and every other integer ChangeStakingPool (PPool.hs:77-89). Rendered in full: inputs[selfIx] with the purpose's out-ref (:198-207); readPoolState (:141-162) with liquidity = maxLqCap - poolLq; Destroy (lq0 <= 1000, :215); findPoolOutput (first output with exactly one NFT, :165-175); inline-datum requirements (:238-239); Swap (equal value length via MapEntries counts, datum, address, lqBound <= 2*rx0, dlq = 0, two-branch fee-adjusted constant-product bound, :263-274); Deposit/Redeem proportional bounds (:276-279); ChangeStakingPool (head stake admin policy mints exactly one 746e token, :177-184, :275). Result: 87 battery rows (35 accept, 52 reject, 0 disclosed; pinned pluc, default and -O1). The source is a Plutarch V2 script that was not executed on this wire: every row verdict is read from the cited PPool.hs lines (helpers and constants from the same pinned commit) and fed through V3-shaped ScriptContexts. Disclosed corners (not in the battery): another constructor tag or extra trailing fields on the config, asset class or redeemer (the source reads PDataRecord fields by position; the artifact decodes tag 0 and exact arity); malformed lqBound, feeNum or non-head stake admin elements in arms that do not decode them. r37-batteries/CU-130.json.
- (retired form, superseded w3d3) Lane l88 r27 (batch E1, verified centrally):
- (retired form, superseded w3d3) RECORDED GAP: Fail-open (deposit/swap/destroy/stake-change arms bare-accept source-rejects); located refusal, no artifact ships
- (retired form, superseded w3d3) Deposit arm honest guard DepositPreservesPoolSuccessor: exactly-one-NFT successor preserving config datum bytes, script address, token-set size and proportional reserves (PPool.hs:165-175, :221); no successor-scan spelling. [CAP:OUTPUT-SCAN]
- (retired form, superseded w3d3) Swap arm honest guard SwapHoldsConstantProductInvariant: fee-adjusted constant-product legs feeNum feeDen zero (PPool.hs:263-274); no arithmetic/invariant spelling (PAS-15(11)). [CAP:ARITH]
- (retired form, superseded w3d3) Destroy arm honest guard DestroyBurnsAboveLockedFloor: burnLqInitial floor on outstanding liquidity with successor burn (PPool.hs:214-215); no liquidity-amount spelling.
- (retired form, superseded w3d3) Stake-change arm honest guard StakeChangeMintsAdminToken: single head-policy mint on transitions outside 0..3 (PPool.hs:77-89, :177-184, :275); no mint-name spelling on this entry. [CAP:MINT]
- (retired form, superseded w3d3) Battery refs: CU-130.prefail.json (fail-open proof vs the current compiling form, runner reports CLAIM-NOT-VERIFIED) and CU-130.json (refusal battery, rows [], claim RECORDED-GAP, runner reports CLAIM-VERIFIED).
- (retired form, superseded w3d3) Net acceptance relation vs source: the unit accepts nothing (no artifact ships); the recorded cost is liveness only. Review sets the posture (PAS-19).
- (retired form, superseded w3d3) `pascard parse` stays exit 0 (route-sweep compatibility); `pascard check` and `pascard compile` (default, -O1) refuse with the located [PASC-EP-E008] unknown-predicate diagnostic and no artifact is written.

- (retired form, superseded w3d3) Whole per-branch pool policy inexpressible: reserve/mint readings need Value operations (PAS-15(12)); artifact adds no value constraint (net relation vs source: weaker) [CAP:VALUE-SUM] [CAP:MINT].
- (retired form, superseded w3d3) Integer arithmetic and <= comparisons (liquidity = maxLqCap - negLq :156, dx/dy/dlq :231-233, swap bounds :267-273, deposit/redeem bounds :278, lqBound floor :247, destroy lq0<=burnLqInitial :215) below the surface - arithmetic and strict/order comparisons beyond the evidenced >= and = (CU-022/CU-058, PAS-15(11)).
- (retired form, superseded w3d3) findPoolOutput successor scan with early return (:165-175) and selfIx input indexing (:198) need loops/functions/partial lookups (PAS-15(6)/(7)/(8)).
- (retired form, superseded w3d3) Datum/address/token-set-size preservation equalities (:246,:256,:261): the surface spells = over comparable Integers and key hashes (CU-022/CU-058), while these legs compare whole datums, full addresses, and token sets outside the evidenced comparable forms (PAS-15(11)), dropped.
- (retired form, superseded w3d3) No datum record declared: PoolConfig fields are asset classes / a currency-symbol list / integers; evidenced datum field types are PaymentKeyHash and Integer only, no nested-record or list form (PAS-04/PAS-15(10)); config-preservation leg drops with the policy. [CAP:DATUM-NESTED] [CAP:DATUM-LIST]
- (retired form, superseded w3d3) Constants maxLqCap (0x7fffffffffffffff), burnLqInitial (1000), feeDen (1000), stake-change token name '746e' feed only inexpressible legs - described in header, not declared (PAS-21(3), no fabricated constants).
- (retired form, superseded w3d3) Redeemer wire-shape deviation: source 2-field record (action:int, selfIx:int) -> artifact bare Constr 0..4 preserving source action order (PAS-18); source-ABI record does not decode into the declared enum; fail direction set by senior review.
- (retired form, superseded w3d3) Source action decode defaults every integer outside 0..3 to ChangeStakingPool (pmatch' PPool.hs:77-89); artifact rejects those values (stricter on that sub-domain; net relation still weaker).
- (retired form, superseded w3d3) Posture: bare accept in every branch, documented fail-open (PAS-19(c), CU-084/CU-104/CU-110 precedent); net acceptance relation vs source: weaker.
- (retired form, superseded w3d3) selfIx indirection of selfIdentity dropped; only the structural own-input binding of the purpose clause is kept.
- (retired form, superseded w3d3) Assert/error message strings have no counterpart (no reject channel, PAS-07).
- (retired form, superseded w3d3) Parse gate (dune exec pascard -- parse) NOT run - ask forbids parsers/builds for this lane; artifact mirrors CU-110's accepted PAS-17 shell-2 clause order and is expected to be route-clean, controller verifies.

(retired form, superseded w3d3) Lane uncertainties for the reviewer: Redeemer wire shape: the source redeemer is a two-field Constr record (action:int, selfIx:int); the artifact binds bare constructors to Constr 0..4 by action order, so a source-ABI record does not decode into the declared enum - recorded ABI deviation whose fail direction is set by senior review (CU-110's precedent wording). The source's action decode defaults every integer outside 0..3 to ChangeStakingPool (pmatch' :77-89); the artifact rejects those values, so it is stricter on that sub-domain while weaker overall - a reviewer could weigh that differently. Constant values (maxLqCap, burnLqInitial, feeDen, '746e') were read from PConstants.hs/PApi.hs in the same pinned checkout and appear only in the header narrative. Parse gate not run (ask forbids parsers/builds; controller verifies).
- (retired form, superseded w3d3) Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: none (accept-all); 5-arm constr dispatch. Verdict battery pairs-3.json CU-130 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 14 contexts.

## adabasic

- Wave 3d-3 state: FAITHFUL. 87-row dual-verdict battery at default and -O1 (approved pluc, default and -O1 agree): 35 accept/accept, 52 reject/reject, 0 disclosed. Open-world Structured BASIC (`VALIDATOR Pool SPENDING CONTEXT Ctx`) through the shared `Cardano_ir` lowering, with no per-contract recognizer.
- Datum and redeemer: `PoolConfig` is the spending datum, Constr 0 [poolNft, poolX, poolY, poolLq (AssetClass = Constr 0 [currency symbol, token name]), feeNum, stakeAdminPolicy (a list of currency symbols), lqBound] (PPool.hs:34-48), and `PoolRedeemer` is Constr 0 [action, selfIx] (PPool.hs:91-100) with Deposit 0, Redeem 1, Swap 2, Destroy 3 and every other integer, negative ones included, read as ChangeStakingPool (PPool.hs:77-89). The records are declared OPEN: positional reads, trailing fields tolerated.
- The own input is `inputs[selfIx]` and its out-ref must equal the Spending purpose's (PPool.hs:198-207); readPoolState reads the poolX, poolY and poolLq quantities with liquidity = maxLqCap - the poolLq quantity (PPool.hs:141-162). Destroy accepts when that liquidity is at most 1000 and reads nothing else (PPool.hs:215). Every other action finds the first output holding exactly one pool NFT (PPool.hs:165-175), requires both outputs to carry inline datums (PPool.hs:238-239) and then checks: Swap (equal value length, datum and address, lqBound <= 2 * reservesX, liquidity unchanged, the fee-adjusted constant-product bound, PPool.hs:263-274), ChangeStakingPool (the head stake admin policy mints exactly one token named 746e, PPool.hs:177-184, 275) or Deposit/Redeem (equal value length, datum and address, and the two proportionality bounds, PPool.hs:276-279). Other purposes reject.
- Disclosed differences: none (0 rows). Not battery-witnessed and not claimed: a config, asset class or redeemer with another constructor tag (the source examines no tag, the artifact requires tag 0); a malformed lqBound, feeNum or stakeAdminPolicy field in an arm that does not decode it (lqBound and feeNum are read only in Swap here); poolNft decoded as an asset class only outside Destroy. The original is a Plutarch script compiled for a V2 context, so every original verdict is a source-derived oracle fed through V3 contexts; the constants (Contracts/Pool.hs:68,72, PApi.hs:42, PConstants.hs:33) and the helpers assetClassValueOf, pValueLength and pelemAt (PExtra/API.hs, PExtra/List.hs) are read from the same pinned commit.

## karda

Wave 3d-3: PlutusV3.spending of PoolConfig and PoolRedeemer is poolValidatorT (PPool.hs:186-282). The datum is the PoolConfig newtype (PPool.hs:34-48), the same record as the off-chain data PoolConfig (Contracts/Pool.hs:17-26, tag 0). The redeemer is Constr 0 [action, selfIx] (PPool.hs:91-100). Action 0 is Deposit, 1 Redeem, 2 Swap, 3 Destroy, and every other integer, negatives included, is ChangeStakingPool (PPool.hs:77-89).

The own input is the input at selfIx (PPool.hs:198). Its out-ref must equal the spending purpose out-ref (PPool.hs:201-207). A non-spending purpose fails that match (PPool.hs:201). readPoolState (PPool.hs:141-162) reads poolX and poolY quantities and liquidity = 9223372036854775807 minus the poolLq quantity. Destroy (PPool.hs:215) accepts when that liquidity is <= 1000 and reads nothing else. Every other action finds the first output whose pool NFT quantity is exactly 1 (PPool.hs:165-175), requires inline datums on the spent output and that successor (PPool.hs:238-239), and reads lqBound as an integer (PPool.hs:241). Swap (PPool.hs:263-274) also requires equal value-entry counts, equal inline datums, equal addresses, lqBound <= 2 * reservesX, unchanged liquidity, and the fee-adjusted constant-product bound (denominator 1000; a non-positive dx takes the second branch). Deposit and Redeem (PPool.hs:276-279) require that preservation plus dlq * rx0 <= dx * lq0 and dlq * ry0 <= dy * lq0. ChangeStakingPool (PPool.hs:177-184 and PPool.hs:275) mints exactly 1 of (head of stakeAdminPolicy, token name 0x746e) and does not compare datums, addresses, entry counts, or reserves.

Off-wire datums both match the source verdicts. Constr 0 [Constr, Constr, Constr, Constr, I, List, B] matches Destroy, which never reads lqBound. bare B matches a non-record datum (both reject). Constr 0 [Constr, Constr, I, Constr, I, List, I] matches an integer poolY (both reject).

FAITHFUL (87-row battery, 35 original accepts, 52 original rejects, 87 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc). Rows: 87 tested.

## cardalog

- Whole-policy reject-all posture (CLG-17 rung b): no entry clause; net acceptance relation strictly stronger than the source — nothing accepted anywhere the source conditionally accepts.
- Redeemer payload matching ({action, selfIx} record, PPool.hs:91-100, 188-191) unexpressible: redeemer-pattern clause heads unattested (CLG-15).
- Index-based input read pelemAt selfIx + selfIdentity purpose-ref equality (PPool.hs:198-207) unexpressible: no tx-input relation (CU-026/CU-113).
- Successor-output scan for exactly 1 pool NFT (findPoolOutput, PPool.hs:165-175, 221) unexpressible: no script-output relation (FC05 dispatch.clog:22 idiom; CU-113).
- Per-asset value reads assetClassValueOf in readPoolState (PPool.hs:153-156) unexpressible: no value algebra (CU-050/CU-026).
- pValueLength equality noMoreTokens (PPool.hs:252-256) unexpressible: no value-size construct.
- Liquidity decode maxLqCap - negLq and delta arithmetic dx/dy/dlq (PPool.hs:156, 231-233) unexpressible: no arithmetic construction beyond ground comparisons (CU-025/CU-026/CU-205).
- Destroy locked-floor bound lq0 <= burnLqInitial (PPool.hs:215) unexpressible: consumes the gapped liquidity decode.
- swapAllowed lqBound <= rx0*2 (PPool.hs:247) unexpressible: arithmetic.
- Swap fee inequality, two-branch, with dxf/dyf fee scaling and the dlq == 0 conjunct (PPool.hs:263-274) unexpressible: arithmetic.
- Deposit/redeem proportionality dlq*rx0 <= dx*lq0 && dlq*ry0 <= dy*lq0 (PPool.hs:278) unexpressible: arithmetic.
- confPreserved output-datum equality via POutputDatum unwraps (PPool.hs:235-246) unexpressible: no output-datum relation (CU-018/CU-050).
- scriptPreserved address equality (PPool.hs:258-261) unexpressible: addresses unexposed on this surface.
- Stake-change mint check (PPool.hs:177-184, 275) unexpressible: tx mint field unexposed (CU-084/CU-104/CU-108/CU-113 disposition).
- Applied parameter PoolConfig (PPool.hs:34-48) not relocated: deployment-fixed disclosure, no hex literal fabricated (CLG-10, CLG-19.3); source constants maxLqCap/burnLqInitial/feeDen/'746e' recorded in header facts-free.
- Accepted-pending-route per A6: locked forms uncheckable by today's pre-lock route (HARNESS.md baseline 2026-09-22); controller verifies.
- No datum module imported (no clause references datum shape; CU-104/CU-113 skeleton precedent); no traversal_bound (source reads no signatories or validity interval).

Lane uncertainties for the reviewer: Posture follows the same-day W4 sibling precedents CU-103/CU-110 (same AMM family, reviewer queued, not yet accepted) rather than an accepted reviewed artifact; the controller reconciles per unit. The ChangeStakingPool arm deliberately carries no confPreserved/scriptPreserved conjunct in the source itself (migration is its purpose; only the findPoolOutput preamble binds it) — stated as the source states it. Source module constants (maxLqCap 0x7fffffffffffffff, burnLqInitial 1000, feeDen 1000, token name 746e) were read from sibling files of the pinned checkout (Contracts/Pool.hs:68,72; PApi.hs:42; PConstants.hs:34) — same commit, but only PPool.hs itself was hash-verified (shasum -a 256 matched d938ba79...63391 this session). The check route was not run (forbidden for this lane); the controller verifies.

- Lane 90 r31 (ADDENDUM 13(3) corpus ledger): RECORDED GAP. The DESTROY liquidity bound and every SWAP/STAKE-CHANGE/DEPOSIT/REDEEM output, value and mint traversal (PPool.hs). Value-proven by r31
  battery CU-130-spectrum-finance-cardano-dex.prefail (the pre-gap artifact REJECTS the source-accept-shaped accept-destroy-self-liquid
  row, CLAIM-NOT-VERIFIED at default and -O1, pinned pluc). Input, output, value and mint traversal cannot be restored on
  the locked surface, so the artifact now refuses: the honest guard PoolDestroyMeetsLiquidityBound[tx;datum]
  spells the source check with an inexpressible operand, and `karda check` / `karda compile`
  refuse with the located KARD-E2905 diagnostic (converted examples/corpus-idiomatic/cardano-2026-08-29/CU-130-spectrum-finance-cardano-dex/CU-130-spectrum-finance-cardano-dex.karda line 164); no artifact
  ships. Battery CU-130-spectrum-finance-cardano-dex.json re-verifies the refusal (CLAIM-VERIFIED). The PARTIAL
  rejection-subset reading of this unit is superseded.
