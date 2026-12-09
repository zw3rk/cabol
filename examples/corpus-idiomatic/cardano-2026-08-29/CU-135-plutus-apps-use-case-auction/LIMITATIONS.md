# LIMITATIONS — CU-135-plutus-apps-use-case-auction

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- The retired v0.1.0 closed-world spelling refused with [ABAS-E2109] at CU-135-plutus-apps-use-case-auction.abas:18:1 (expected CONST, TYPE, ENUM, CHOICE, FUNCTION, SUB or VALIDATOR, found 'USES'). The checked-in program is the open-world re-expression of Auction.hs.
- Spending validator over Auction.hs through SM.mkValidator (Auction.hs:165-167). PARAMETER Machine AS Data is Constr 0 [thread currency, owner address, asset value, end] (Auction.hs:57-62, Auction.hs:158), delivered as Plutus Data CBOR hex in the --params sidecar. Datum and redeemer are strict decodes (AuctionState Auction.hs:80-82, AuctionInput Auction.hs:111-113). HighestBid is Constr 0 [Integer, Address] (Auction.hs:69-73); the amount is a bare integer.
- The spent input is the one whose out-ref is the purpose ref. Its value holds exactly one token under the thread currency, named with Ctx.OwnScriptHash, quantity one (Auction.hs:160).
- Bid from Ongoing (Auction.hs:131-142): the new amount is greater than the previous amount. A previous amount of 0 skips the refund and the Interval.lessThan (1 + end) fence (Auction.hs:132-134). Otherwise the previous bidder is repaid that amount in lovelace and Ctx.RawValidity lies below (1 + end). Continuation lovelace is input lovelace minus the previous amount plus the new amount, and every other asset of the input is locked again at the spent input's whole address, geq per asset (Auction.hs:138-140). Some output carries the next Ongoing state inline (Auction.hs:135-137). The value half and the inline-datum half are independent.
- Payout from Ongoing (Auction.hs:144-150): Ctx.RawValidity starts at end (Interval.from, Auction.hs:146), the owner is paid the bid in lovelace (Auction.hs:147), and the highest bidder is paid the asset (Auction.hs:148). A final state does not require a continuing output. Finished paired with either input rejects (Auction.hs:152-154).
- Battery `test/adabasic/corpus_batteries/CU-135-plutus-apps-use-case-auction_battery.py` at default and -O1: 30 rows, 8 accept/accept, 22 reject/reject, disclosed 0, dflt and -O1 agree. Off-chain seller and buyer clients (Auction.hs:193-368) are host code and are not translated.

## cabol

- Wave 3e-1 (FAITHFUL, ADDENDUM 16): the retired reject-all form is replaced by the whole state-machine spend entry (SM.mkValidator over mkStateMachine, Auction.hs:157-167) on the original wire shape. The pair (ThreadToken, AuctionParams) (55-60) is four CBL-41 SCRIPT-PARAMETERS (THREAD-CURRENCY, OWNER address, AUCTION-ASSET value, END-TIME) supplied from CU-135-*.params.json.
- Strict decodes: AuctionState (Ongoing Constr 0 [HighestBid] | Finished Constr 1 [HighestBid], 80-82), HighestBid Constr 0 [amount, bidder] and AuctionInput (Bid Constr 0 [amount, bidder] | Payout Constr 1 [], 111-113) are rebuilt whole (extra fields, wrong tags, non-Constr data reject); the datum is required. Embedded Address values are compared as whole Data and their internal shape is not re-validated (a malformed Address is ledger-unreachable; the sibling ports additionally fault on it).
- Thread token (160): the input with the spending out-ref must hold, under the thread currency, exactly one token named with that input's script hash, quantity one.
- Bid from Ongoing (131-142): new > previous amount; a previous amount of 0 skips the refund and the fence; otherwise the previous bidder's lovelace at its whole address (summed over outputs) must reach the previous amount and the raw validity upper bound must lie in Interval.lessThan (1 + end) (below, or equal and open; NegInf inside, PosInf outside; lower bound unread). The continuation pays, summed over the outputs at the input's whole address, input lovelace - previous + new, and every non-ada input asset again (geq per asset); some output carries the next Ongoing state as an inline datum, independent of the value half.
- Payout from Ongoing (144-150): the raw validity lower bound is Interval.from end (past end, or equal and closed; PosInf inside, NegInf outside); the owner is paid the bid in lovelace and the highest bidder every asset of the asset value (geq). Finished with any input rejects (152-154). Non-spending purposes reject at the tagged LINKAGE boundary.
- Net acceptance relation: FAITHFUL. The 30-row wire battery (8 accepts, 21 rejects, 1 wrong-purpose reject; approved pluc, default and -O1) matches the original verdict on every row; zero gap rows.

## cardalog

- Open-world port is FAITHFUL (Wave 3d-3). The retired closed-world dialect gap is closed: Bid, Payout, the thread-token check, and both time fences compile and match the pinned Auction.hs under pluc at default and -O1 (30 rows, 8 accept / 22 reject, zero disclosed).
- Ada encodes as a bare integer (newtype ToData). Address is the Plutus Constr 0 [Credential, Maybe StakingCredential]. The spend sidecar carries the thread-token currency, owner, asset and end; ttOutRef is read only by the minting policy, which is not this unit's spend.
- The state-machine wrapper (thread token on the spent input, non-final continuation as two independent halves, final state with no continuation) is the family reading of the library the transition is compiled through. It is not inlined in Auction.hs.
- Off-chain seller and buyer clients (Auction.hs:181-368) are not on-chain policy. The thread-token minting policy is a separate script.

## karda

- Wave 3e (FAITHFUL; the RECORDED-GAP refusal is retired 2026-12-09): `PlutusV3.spending[State; Input; auction]` over the original wire shape: datum AuctionState, Ongoing = Constr 0 [HighestBid] | Finished = Constr 1 [HighestBid] with HighestBid = Constr 0 [Ada, Address] (Auction.hs:69-73, :80-82; Ada is a bare integer), redeemer AuctionInput, Bid = Constr 0 [Ada, Address] | Payout = Constr 1 [] (:111-113), the full ledger Address decoded strictly. The validator is the state machine validator (:157-167); the thread currency, the owner Address, the asset Value and the end time are one Data deployment parameter `machine` = Constr 0 [currency, owner, asset, end] (:56-62, :158-160). An absent datum, a malformed datum or redeemer and any other purpose reject.
- State machine wrapper (outside the pin, read from the family oracle shared with the AdaBasic and CardaLog siblings): the spent input is found by the spending out-ref (`tx.spent`) and holds exactly one token under the thread currency, named with the validator hash, quantity one (:160). A Bid is a non-final transition, so the continuation is required: per asset at the whole spent address and some output carrying the next state inline, as independent halves.
- Bid (:131-142): newBid > highestBid; a zero highestBid has neither refund nor time fence (:132-134); otherwise the previous bidder is paid the standing bid in lovelace (per-asset sum at the whole bidder address, `tx.out.asset . (pol; tok)` masked by `tx.out.addr`) and the raw validity upper bound is below 1 + apEndTime (Interval.lessThan: NegInf passes, Finite e when e < 1 + end or equal and open, PosInf fails). The continuation holds at least input lovelace - highestBid + newBid and, for every other asset of the spent value, its input quantity (:138-140); the next Ongoing (HighestBid newBid newBidder) is compared as serialised Data against the inline datum of each output decoded through a non-aborting output record, so unrelated inline datums are skipped (:135-137).
- Payout from Ongoing (:144-150): the raw validity lower bound at least apEndTime (Interval.from: PosInf passes, Finite e when e > end or equal and closed, NegInf fails), the owner paid the highest bid in lovelace and the highest bidder the whole apAsset (per-asset sums at the whole address). Bid or Payout from Finished and every other pair reject (:152-154).
- Net acceptance relation: equal to the source on every battery row. 30-row original-shaped battery, 8 original accepts, 22 original rejects, 30 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc. Claim: FAITHFUL.
- Out-of-battery corners: the deployment encoding of the parameter tuple (the thread-token out-ref and the mint belong to the minting side) is the sidecar's Constr 0 [currency, owner, asset, end]; Value maps are read with distinct policy and token keys; one instance (end 1000) is battery-tested; the state machine wrapper rules are the family oracle, not an executed original; error trace strings are not carried; the off-chain clients (:218-368) are not translated.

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
