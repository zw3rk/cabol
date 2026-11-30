# LIMITATIONS — CU-135-plutus-apps-use-case-auction

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- Bid leg fails closed (ABA-22 rung b): guard newBid > highestBid (Auction.hs:131) needs redeemer payload binding, unattested beyond constructor selection (ABA-20); artifact rejects all bids where the source accepts well-formed higher bids inside the deadline.
- Bid refund is conditional on highestBid == 0 (Auction.hs:132): the zero-test spells over a readable Int (ABA-20-int-mod.abas) but the refund outputs need output access (ABA-08-ctx-outputs.abas), so the leg stays inexpressible.
- Bid deadline fence Interval.lessThan (1 + apEndTime) (Auction.hs:134) rides the validity upper bound; the surface exposes only Ctx.ValidityStart and the full-interval spelling is itself an unspelled gap (ABA-20).
- Payout leg fails closed after its expressible time gate: owner payout (Auction.hs:147), winner asset payout (:148) and empty-value finish (:149) are output/value legs with no locked spelling; net acceptance relation - artifact accepts no spends, strictly stronger than source (stated in artifact comments). (probe ABA-08-ctx-outputs.abas)
- Source Payout constraints require no signature, so none was added; the CU-005/CU-006 seller-signature tightening does not apply to this source.
- Thread-token continuity (SM.mkStateMachine (Just threadToken), Auction.hs:160) has no token/value spelling on this surface - recorded gap. (probe ABA-08-ctx-outputs.abas)
- Validator parameters relocated to the datum (ABA-24(3)): Owner and EndTime flattened into the datum record (instance/trust-model change, disclosed in artifact); apAsset and ThreadToken not carried (untypeable Values).
- AuctionState Ongoing/Finished constructor discrimination flattened into the flat datum record (in-file TYPE declarations are a gap); finality (isFinal Finished) holds only via the all-legs-reject net relation, not as an expressible check.
- Off-chain clients (auctionSeller :218-238, buyer promise loop and bid endpoint :277-368) are not rendered - off-chain contract code with no on-chain counterpart on this surface.
- Parse route not run by this lane (ask forbids parsers/compilers); artifact is accepted-pending-route pending controller verification (A5/A6).

Lane uncertainties for the reviewer: Parse route not run: the ask forbids running parsers/compilers; verification is controller-owned, so the artifact is accepted-pending-route pending `dune exec adabasic -- parse`. Every form used is fixture/authority-sanctioned and matches accepted-wave precedents CU-005/CU-006/CU-154 on this same surface. USES AuctionStateV1 is a campaign datum-module stand-in (no schema products resolve at base 2c2700d); the reviewer should confirm the flat field set (HighestBid, HighestBidder, Owner, EndTime) against sibling dossiers. Reviewer token left 'queued' per ABA-24(1). The unit directory also holds a .pascard artifact from a sibling pascard lane; untouched per interlock I-6.

- Check and compile (default and -O1) refuse with [ABAS-E2288] at CU-135-plutus-apps-use-case-auction.abas:88:25 (ledger diagnostic; r29 B4 record).

## cabol

- Bid arm fails closed after its expressible prefix (CBL-28(b), CU-040 DEPOSIT pattern): continuation inline-datum equality Ongoing(newBid,newBidder) (OnChain.hs 137) is inexpressible — state payload nested two constructors deep, no nested-field or Data-construction probe.
- Bid refund leg (source 132-134, refund outbid bidder when highestBid /= 0) inexpressible: pays a runtime Address; no address-typed field, and value-paid-to-pubkey takes a pkh so the opaque Address bind cannot feed it.
- Payout arm fails closed keyed to asset delivery to the highest bidder (source 148, runtime Address); the owner leg (147) IS expressed as value-paid-to-pubkey >= highestBid.
- Validator parameters relocated to deployment placeholders (CBL-30(3)): WS-AUCTION-END (apEndTime, VALUE 0 numeric skew disclosed), WS-OWNER-PKH (apOwner narrowed Address→pkh, CU-017 reading), WS-ASSET-POL/WS-ASSET-NAME (apAsset narrowed to a single asset), WS-TT-POLICY (thread-token currency), WS-OWN-HASH (no self-hash binding; doubles as token name per ThreadToken.hs 76). — R4-P2 (2026-10-13): WS-AUCTION-END/WS-OWNER-PKH/WS-ASSET-POL/WS-ASSET-NAME/WS-TT-POLICY are external configuration — the compile-time parameter channel now exists (CBL-41 SCRIPT-PARAMETERS SECTION, R4-P1; values from the `cabol compile --params` deployment sidecar, SUB-PARAM-1) and is the sanctioned spelling for this deployment-configuration placeholder — a sidecar value configures what the policy checks, never what the script IS; WS-OWN-HASH (which doubles as the thread-token name) — this placeholder is the script's OWN identity (hash/policy id) — genuinely identity, not parameterizable: SUB-PARAM-1/CBL-41 forbid the parameter channel standing in for owning-policy identity (identity arrives only from the script context, and the applied instance's hash is knowable only after apply, so no sidecar value can precede it), and the locked surface has no self-hash binding. Named residual: own-identity (FAM-2), unblocking only via a context self-hash role (queued controller decision); the VALUE 0 numeric skew and the Address→pkh narrowing stand as recorded deviations; the accepted artifact keeps its placeholder posture as history (goal §0.7; accepted-row artifacts are byte-frozen this wave — no re-expression).
- checkThreadTokenInner tail (ThreadToken.hs 94-101) unexpressed: 'no other token under the thread-token policy' — probes read one asset class; the quantity==1 leg is spelled.
- MustPayToAddress on-chain check is sum-over-outputs (valuePaidTo >= required, V2.hs 109-125); spelled with matching >= probes, not exact-single-output equality.
- General Value equality for multi-asset apAsset not expressible (no asset-map enumeration probe, CU-040's analogous gap); continuation enforced at lovelace + thread-token + single-asset granularity.
- count-tx-inputs-at-script == 1 census is a recorded strengthening (source resolves its own input without a census; multiple state UTxOs in one tx reject here).
- Final-state branch: source S3 zero-value check is vacuous (stateValue = mempty literal) and no no-continuation census is imposed on final transitions; none added (no strengthening).
- IS BEFORE rejected for the bid fence: source is Interval.lessThan(apEndTime+1) ≡ effective upper ≤ endTime; IS BEFORE would strengthen by 1 ms — tx-valid-to probe + IS GREATER THAN used (CU-089 idiom).
- Net acceptance relation (CBL-28): strictly stronger than source — both arms enforce decision-exact expressible prefixes then reject on keyed gaps, so nothing accepts where the source conditionally accepts; as shipped, placeholders read zero and all invocations reject.
- Off-chain surface (auctionSeller/auctionBuyer, endpoint schemas, buyer event loop, SM.getThreadToken minting) is wallet driver code outside the on-chain translation; purpose preserved as spending.

Lane uncertainties for the reviewer: Three flagged-for-review compositions: (1) EVALUATE MATCHING on a WS bind target (WS-STATE-PAYLOAD) is unattested (CU-006 used a LINKAGE sub-field) but is the only way to reach the nested HighestBid payload; (2) WS-level USAGE INTEGER bind targets (LINKAGE-level precedent only); (3) numeric VALUE 0 placeholder for WS-AUCTION-END — no SPACES trick exists for numerics, so as shipped the bid fence rejects all finite upper bounds and the payout fence admits all finite lower bounds; deployment substitution makes both exact. Posture tension disclosed: CU-005/CU-006 (auction siblings) record value introspection as a gap and accept on time fences, while accepted CU-040 (round-1 F-1 ruling) makes the shipped probe registry expressible; I followed CU-040 + CBL-28(b) keyed fail-closed. Parser not run (controller-owned; locked forms expected rejected pre-route, A6).

## cardalog

- Bid leg fail-closed (CLG-17 b): redeemer payload (newBid, newBidder) unreachable - no redeemer-pattern clause head (CLG-15) - so the strict newBid > highestBid monotonicity (Auction.hs:131) is inexpressible; bid_tag(0) fact kept, no selecting/policy clause.
- Bid-leg time fence Interval.lessThan (1+apEndTime) (:134) is an upper-bound validity read; no attested upper-bound relation on the locked surface (CLG-07) - subsumed by the leg's fail-closed posture.
- Bid-leg refund-previous-bidder output (:133), its highestBid == 0 conditional (:132), and the continuation-value accounting (:138-140) have no attested output/value relations - carried by the fail-closed posture, not spelled.
- Payout settlement legs - owner paid highestBid (:147), highest bidder paid apAsset (:148), empty continuation value (:149) - have no attested output/value relations; carried by declared-clauseless payout_settlement_honoured/1 (CU-123 carrier precedent), making the net relation stronger than the source (every admissible context rejected; stated in header per CLG-17).
- Validator parameters (ThreadToken, AuctionParams) have no locked-surface parameter syntax: apEndTime relocated to deployment relation auction_end_time/1 (CLG-19.3, clauseless, no fabricated literal); apOwner/apAsset have no call site (gapped settlement feeds); the thread token's on-chain presence check has no attested token/currency relation. R4-P2 sharpening (CLG-28/SUB-PARAM-1 landed, 2026-10-13): auction_end_time/1 is declarable as `:- param(auction_end_time/1).` with its integer value bound at compile from the deployment sidecar (the locked-module compile publication stays the recorded A6/CLG-25 boundary); apOwner (key hash) and apAsset (asset class) are identity-class values that SUB-PARAM-1 keeps out of the sidecar channel, and their no-call-site posture is unchanged. This accepted artifact stays byte-frozen (goal §0.7).
- No traversal_bound/2 declared: the source checks no signature (grep returned zero signer hits); an unused bound is a located error (LD-D2; CU-123/CU-040 precedent).
- Datum module auction_state_v1 is lane-declared shape (state-over-bid nesting); per-contract schema modules are not resolvable products at the campaign base commit - accepted-pending-route (A6, CLG-15).
- Redeemer tag dispatch over tx_redeemer_constr/1 is pre-lock attested (FC05/FC06) and pending-route; LD-D3 directive forms are authority-sanctioned supplemental, not fixture-attested (CLG-12).
- Off-chain remainder (machineClient :181-188, seller/buyer clients :217-368, initialState :105-106 seeding, covIdx) has no on-chain locked-surface counterpart - disclosed, not translated (CU-148 convention).
- No route check run: per the work order this lane ran no builds, parsers, or compilers; today's check route rejects the locked fixture surface anyway (style guide read-first item 1, HARNESS baseline 2026-09-22) - the controller verifies.

Lane uncertainties for the reviewer: Inline-datum assumption: the head uses the fixture's just/1 wrapper (CU-123 same choice); the V2 state-machine library stores the state datum inline on the state UTXO. Ada's and Address's exact wire encodings inside HighestBid live in plutus-ledger, not this source file; the lane-declared auction_state_v1 module spells HighestBid as (lovelace integer, bidder address) at the granularity the source defines, with the state-over-bid nesting mirroring the source types (AuctionState :80-84 over HighestBid :69-77) - controller reconciliation when schema products land. The Finished constructor never represents an on-chain UTXO (empty continuation value :149); declared for type faithfulness, never matched. Posture tension: sibling CU-005 carried its BID leg as a tag-accepting clause while CU-123 (same wave, escrow-drain rationale) and this unit fail-closed the bid leg; the controller may want cross-unit consistency review.

## karda

- Redeemer dispatch (AuctionInput Bid/Payout, Auction.hs:111-117) has no locked carrier (KRD-15(4)/(6)); one redeemer-blind body serves both paths.
- Bid fence validity-before-deadline (Interval.lessThan $ 1+apEndTime, :134) needs an unsanctioned finite upper-bound validity projection (KRD-15(5)-(6)) and a parameter deadline — unspellable.
- Payout fence validity-from-deadline (Interval.from apEndTime, :146) would spell as inclusive >= over tx[`validity;`from] (KRD-16) but the apEndTime parameter has no policy carrier — unspellable.
- Validator parameters (ThreadToken, AuctionParams :57-62/:158) have no locked construct (KRD-19(3)): not relocated (would reshape AuctionState, which carries no end time, and buy no enforceable check), not left an unresolved symbol; recorded gap. — R4-P2 sharpening (2026-10-13, lane R4P2K): the compile-time parameter channel now exists (KRD-29, R4-P1: a `params:` declaration valued from the deployment sidecar; the applied instance is the only deployable artifact; SUB-PARAM-1); this bullet's identity-valued members remain unsanctioned in source AND sidecar (KRD-12; SUB-PARAM-1; FAM-2 unchanged), its non-integer Data members await a parameter-consuming form (the channel reads integer bounds through unIData), and any integer-valued member is now declarable. The recorded decision stands as history (goal §0.7); no artifact byte changes.
- apOwner is a full Address identity — no sanctioned constant-literal spelling on this surface (KRD-12/KRD-19); apAsset is a whole multi-asset Value with no carrier.
- Refund leg with its highestBid=0 suppression (:132-133), owner payout (:147) and asset payout (:148) are mustPayToAddress output/value obligations — output/value traversal unsanctioned (KRD-15(5)).
- Bid state-value Ada accounting noAdaValue/fromValue/newBid (:138-140) needs unsanctioned value views (KRD-15(5)).
- Guard newBid > highestBid (:131) compares a redeemer-carried amount against a module-owned datum field — no carrier for either side in policy.
- Thread-token instance uniqueness (SM.mkStateMachine (Just threadToken), :160) is unsanctioned mint/value inspection (KRD-15(6)); no expressible equivalent.
- AuctionState two-constructor sum (:81-82) has no single-tag constrType spelling; the module owns the Ongoing/Finished distinction and the policy reads no datum field (CU-040 precedent).
- HighestBid field types (lovelace integer for Ada; full credential Address, not a 28-byte PKH) are the product datum library's implementation contract; gap recorded.
- Posture fail-closed 0b (KRD-17(b)); net acceptance relation strictly stronger — the artifact rejects every transaction; it accepts nothing the source accepts and nothing it rejects.
- Off-chain seller/buyer clients, schemas, logging and covIdx (:190-371) are host Contract-monad code — untranslated by design, not policy.

Lane uncertainties for the reviewer: Purpose recorded as spending: the source's declared subject is the state machine spending validator (V2 typed validator via SM.mkValidator); the thread token's one-shot mint lives in the state-machine library (SM.getThreadToken), not this file, so no minting purpose is declared in CU-135's source — if the corpus counts that implicit mint as a unit purpose, it belongs to the library, not this row. Datum-module field types (lovelace integer for Ada.Ada; full credential Address for highestBidder) follow the CU-123/CU-006 product-datum-library precedent since sanctioned constrType field types are attested only for PubKeyHash/POSIXTime. Syntax route not run (ask forbids parser/compiler runs; controller verifies) — accepted-pending-route per A6/HARNESS.md, matching every locked-form sibling.

## pascard
- Lane l88 r27 (batch E1, verified centrally):
- RECORDED GAP: Fail-open (low/late bids accept on payback alone); located refusal, no artifact ships
- Bid honest guard BidOutbidsWithContinuingRelock: strictly higher bid, payback of highestBid 1000, validity inside the window (Auction.hs:131-134); no bid-comparison/relock spelling.
- Payout honest guard PayoutDeliversAssetToHighestBidder: late payout of owner 1000 plus stipulated apAsset to bidder (Auction.hs:146-148); no asset-delivery spelling on this entry.
- Battery refs: CU-135.prefail.json (fail-open proof vs the current compiling form, runner reports CLAIM-NOT-VERIFIED) and CU-135.json (refusal battery, rows [], claim RECORDED-GAP, runner reports CLAIM-VERIFIED).
- Net acceptance relation vs source: the unit accepts nothing (no artifact ships); the recorded cost is liveness only. Review sets the posture (PAS-19).
- `pascard parse` stays exit 0 (route-sweep compatibility); `pascard check` and `pascard compile` (default, -O1) refuse with the located [PASC-EP-E008] unknown-predicate diagnostic and no artifact is written.

- Bid redeemer payload (newBid :: Ada, newBidder :: Address) binds via constr (CU-022 precedent); the new bid amount/bidder operands stay unread because every use needs output-datum/value access [CAP:OUTPUT-SCAN] [CAP:VALUE-SUM] (PAS-13 noted for the payload ride).
- Strict guard newBid > highestBid (Auction.hs:131) inexpressible: comparison > is unevidenced (PAS-15(11), verified no artifact uses it) — no bid-amount guard rendered
- Bid-window upper bound lessThan (1 + apEndTime) (Auction.hs:134; ValidityInterval.hs:78-82, exclusive at apEndTime+1): the EndsBefore view ships over per-instance literals (CU-136 precedent) with the computed bound (apEndTime+1) unaddressable [CAP:ARITH]; Bid stays time-unconstrained on this arm, fail-open, with the arm rendering a validity fence never.
- highestBid == 0 (Auction.hs:132). Payback conditional flattened unconditionally (no if/else, PAS-15(5)) — CU-005 posture; fails closed on first bids (demands a >= 0 payment to the initial highestBidder)
- Payback spelled ValuePaidToAtLeast — a weakening of the source's exact mustPayToAddress payment
- Continuing-output checks absent: new state datum Ongoing{newBid, newBidder} and value relock (noAdaValue / Ada arithmetic, Auction.hs:135-141) unverifiable (PAS-15(12); output scans prohibited, PAS-12)
- Thread-token authentication of the state UTXO (mkStateMachine (Just threadToken), Auction.hs:160) inexpressible (Value/asset-identity gap) — any well-formed state UTXO is spendable, fail-open [CAP:MINT]
- Payout asset leg mustPayToAddress highestBidder apAsset (Auction.hs:148) inexpressible (apAsset is a Value; no Value field type) — the auction can close without delivering the asset, fail-open [CAP:VALUE-SUM]
- apOwner and apEndTime relocate from validator parameters to the datum (PAS-21(3)) — instance/trust-model change; initial state (highestBid=0, highestBidder=owner) is datum-provisioned by the initializer
- apAsset drops from the datum entirely (no surface field type for Value; PAS-15(10)/15(12)) [CAP:VALUE-SUM]
- AuctionState Ongoing/Finished variant flattened into a record (PAS-15(3)) — unobservable on-chain for Finished, which produces no continuing output (isFinal, Auction.hs:162-163) [CAP:DATUM-NESTED]
- Address narrowed to PaymentKeyHash for owner/highest_bidder (evidenced field types are PaymentKeyHash and Integer only, PAS-15(10)) — script-address owners/bidders unrepresentable
- Net acceptance relation: artifact is strictly weaker than the source (fail-open residuals on Bid and the asset payout); recorded in the artifact header
- Off-chain seller/buyer clients, endpoints, logging, error/log types (Auction.hs:193-368) are outside the single on-chain artifact; no on-chain policy was dropped with them

Lane uncertainties for the reviewer: Parse gate NOT run (ask forbids parsers/compilers); shell-1 form is the byte-shape of accepted CU-005 (r1 ACCEPT) and same-wave CU-123, expected to parse per the style-gate note — controller verifies. ValuePaidToAtLeast semantics at amount 0 (first-bid flatten) were not exercised: if vacuous, the flatten is a no-op on first bids; if it requires an output to Datum.highest_bidder, it fails closed as recorded. The work order did not pin a shell; I chose PAS-17(1) over shell 2 for sibling consistency — reviewer may prefer otherwise. Datum field names are snake_case mirroring the source ABI (highest_bid, end_time), following accepted CU-005/CU-123 against PAS-14's single-word lowercase DON'T — flagged for reviewer adjudication. Semantics grounded by reading, not executing, ValidityInterval.hs and Auction.hs.
- Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: StartsAtOrAfter(end_time); 2-arm constr dispatch. Verdict battery pairs-4.json CU-135 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 19 contexts.

## karda r34 battery (CU-135)

- RECORDED GAP (lane 90 r31): REJECTED valid Bids and Payouts the source ACCEPTS (Auction.hs); converted to a located
  KARD-E2905 refusal (`PayoutPaysHighestBid`), no artifact ships. Gap proof:
  r34-batteries/CU-135-plutus-apps-use-case-auction.prefail.log (CLAIM-NOT-VERIFIED default/-O1); refusal:
  r34-batteries/CU-135-plutus-apps-use-case-auction.log (CLAIM-VERIFIED).
