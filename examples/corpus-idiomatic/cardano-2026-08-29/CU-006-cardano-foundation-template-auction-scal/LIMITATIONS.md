# LIMITATIONS — CU-006-cardano-foundation-template-auction-scal

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- Minting arm not rendered (Start-mint + burn, Auction.scala:367-466): only SPENDING CONTEXT is sanctioned (ABA-20); the 'purpose: spending' header reflects the rendered arm only.
- Redeemer payload binding unattested (ABA-20): Action.Bid amount/bidder/indices (:77-83) unreadable, so the whole Bid leg fails closed (REJECT, ABA-22 rung b) — source accepts formed bids, artifact accepts none.
- Bid time fence isEntirelyBefore (:175-178) reads the validity upper bound (pinned copy v1 Contexts.scala:264-270); no upper-bound spelling exists (LD-A3) — not translated.
- Input-index self-guard input.outRef === txOutRef (:120) inexpressible (redeemer indices unreadable).
- Bidder-signature (:181-184) and seller-cannot-bid (:187-190) checks inexpressible (bidder unreadable).
- Bid amount-raise check (:193-196) inexpressible (amount unreadable).
- Continuing-output legs (:199-234: address pin, datum equality, NFT preserved, lovelace >= bid) inexpressible — no output/value access on surface (ABA-08).
- Refund-to-previous-bidder legs (:237-252) inexpressible (outputs unreadable).
- One-auction-NFT-per-tx fold (:273-284) inexpressible (no loop, ABA-13; no input access).
- HighestBidder Option field uninspectable: seller-signature leg (:345-348) tightened to always-required — a strengthening vs source, which requires it only when no bids exist.
- Winner != seller check (:289-292) inexpressible (field-to-field equality unattested).
- Winner output legs (:295-315) and no-bid NFT-reclaim outputs (:350-365) inexpressible (no output/value access).
- Seller payout legs (:318-340), including the scriptHash tag-datum requirement, inexpressible.
- One-shot TxOutRef validator parameter not rendered: spend() binds it unused (:109-114); it is consumed only by the inexpressible mint arm (:392-396) — no datum relocation needed.
- Script-credential requirement on the auction input (:119-130) carried only implicitly by the SPENDING purpose constraint.
- Net acceptance relation: the artifact accepts no spends at all — strictly stronger than the source (artifact comments state this in place).
- USES DatumV1 is a campaign datum-module stand-in (no schema products resolve at base 2c2700dcc); named for the source case class Datum, deliberately distinct from sibling CU-005's AuctionDatumV1 (aiken shape, auction.ak:21-30).
- CASE label renamed End→Settle: END collides with case-insensitive structural keywords (CU-005 precedent); semantic content unchanged.
- CASE Start REJECT message lowercased from the source's fail string ('start action is only valid for minting', :159-160) — textual, not semantic.

Lane uncertainties for the reviewer: CASE label End→Settle follows accepted CU-005 precedent for the case-insensitive END keyword collision (aiken source really names it END, auction.ak:35); a reviewer could re-test `CASE End` parseability, but the rename is disclosed in place. Settle keeps two REQUIREs before its REJECT (CU-042 accepted pattern); the net relation is unchanged either way. The scalus pin ea3f939bdc3b was taken from the corpus directory name and CU-042's citation; the ask forbade git commands, so I did not confirm the commit hash with git. The parse route was not run (ask forbids parsers/builds); locked-surface conformance is argued from the fixture, LD-A3/LD-A4 and the style guide only — accepted-pending-route status is the controller's call. Header date/lane/corpus-row values were fixed by the ask and used verbatim.

## cabol

- Mint purpose untranslatable: the locked LINKAGE declares exactly one ScriptInfo constructor (LD-C3, TAG 1), so the source's mint handler (Auction.scala:367-466) rejects at the boundary decode — all minting invocations reject where the source accepts some.
- Mint Start checks dropped with that boundary: one-shot UTxO spent (:393-396), seller signature (:399-402), exactly one token named itemId qty 1 (:405-414), end time in future (:417-420), startingBid > 0 (:423-426), exactly one script output carrying the NFT (:429-439), initial inline datum equality (:442-455).
- Mint burn arm dropped: all policy-token amounts negative for Bid/End redeemers (:457-466).
- One-shot TxOutRef validator parameter has no locked construct (CBL-25/30): unused in spend, used only by the dropped mint arm — per-instance policyId uniqueness by parameterization is not restated.
- Redeemer Bid payload decoded (lane 53 r2 rung a): amount, bidder, inputIdx, outputIdx, refundOutputIdx bind positionally; bidder signature, bidder ≠ seller, bidAmount > highestBid and all index-driven checks restated in PLACE-BID (verified per leg).
- Input-introspection (lane 53 r2): inputs.at(inputIdx).outRef === txOutRef via the outref walk plus 0-based position check; the script-credential half via credential destructuring (any staking, as the source); the inline input datum must decode (5-field Constr-0 match).
- Output/value introspection (spend, lane 53 r2): outputs.at(outputIdx) via positional walk; continuing-output enterprise address (payment credential data-equals the own script credential, no staking); new-datum equality field-wise (seller, Some bidder, bid, expiration, itemId); NFT preservation via value-of-nth-output-asset == 1; bid-backed lovelace via nth lovelace read.
- Output/value introspection gap (end): totalAuctionNftsSpent === 1 double-satisfaction guard (:275-284), winnerOutputIdx >= 0 (:295-298), winner output address/qty/itemId (:299-315), seller output >= bid tagged with scriptHash datum (:318-340), unsold reclaim output checks (:350-365) — the token-name-folding sums have no key-enumeration construct; lane 53 keeps the END arm fail-closed (CBL-28 rung b).
- Seller signature is expressed only inside the Maybe-None END branch (faithful branch scoping); an unconditional gate would have strengthened the source, so the sold branch carries none — matches source.
- Deviation disclosed: auction state is read from the ScriptInfo datum view instead of the spent input's inline datum (same content for inline-datum spending; the input datum decode is still enforced).
- Net acceptance relation (CBL-28, lane 53 r2): exact on BID; END strictly stronger; lane vectors CU-006.mismatch-tag1/tag1-finite/tag1-signed still reject. Across purposes neither weaker nor stronger — every minting invocation and every non-Action redeemer rejects where the source accepts some mints/burns.
- Lane findings: value-probe policy/name operands must be Data-kind (a USAGE BYTE-STRING var filled by field-bytes mistraps — bind policy hashes via field-data into USAGE DATA); whole credentials compare with data-equals (payment equality across script hashes).

Lane uncertainties for the reviewer: Three compositions are grammar-legal but unexercised in the canonical set — flagged in the banner for the senior reviewer: EVALUATE MATCHING on the declared sub-field HIGHEST-BIDDER (FC05 attests the form on a whole datum), an EVALUATE nested in a WHEN branch, and comparing PAYMENT-KEY-HASH-typed SELLER with plain X(28) WS-WINNER (FC05 compares plain X(32)s). isEntirelyBefore/After semantics were read from the vendored scalus snapshot scalus3/scalus@ea3f939bdc3b (Contexts.scala:253-270); the template pins scalus 0.18.2 and I could not byte-verify the snapshot equals 0.18.2. Enum tag order rests on Option.scala:14-17 ('order of cases matters') plus declaration order; no compiler was run (lane forbids builds), so tags are grounded by reading, not execution. The ask pins fullstack Auction.scala while W2-selection notes an onchain variant as canonical; the ask governs and the onchain variant uses the same helpers/arms.

## cardalog

- Minting purpose has no clauses: the locked head schema attests only spending_script/2 (fixture:14; CU-201) - handleMint (383-455: one-shot spend, seller sign, exactly-one-NFT mint, future end, positive start bid, single script output, initial datum) and handleBurn (457-466) are uncovered; source-accepted mints/burns are rejected here.
- One-shot TxOutRef validator parameter not relocated to the datum (CLG-19.3): the consuming mint leg is uncovered, and datum relocation would change the parameter/trust model.
- Bid leg fail-closed (CLG-17b, CU-040 posture): its expressible subset beyond head+tag is empty; every source-accepted Bid is rejected - accepting would authorize unverified escrow drains.
- Bid deadline reads the validity UPPER bound (isEntirelyBefore, 175-178); no upper-bound validity relation is attested on any surface (gap also recorded by CU-005/CU-040).
- Bid's bidder-signature (181-184), seller-cannot-bid (187-190) and strictly-higher-bid (193-196) checks read redeemer payload or require negation - both inexpressible (tag-only redeemer dispatch; CLG-15).
- Bid's continuing-output checks (script address, new-datum equality, NFT preserved x1, lovelace >= bid, 199-234) and exact previous-bidder refund from the datum option (237-255) have no attested output-shape/datum-equality/option-constructor constructs.
- End leg: Some(winner)/None branch discrimination is inexpressible, so the no-bid branch's seller signature (345-348) is carried unconditionally - a fail-closed tightening rejecting source-accepted winner-branch Ends lacking the seller's signature (CU-005 collapse).
- End leg not carried: exactly-one-NFT-spent input aggregation (273-284), winner!=seller (289-292), winner output routing/no-bundling (294-315), seller payment >= highest bid (317-326), seller-output datum==scriptHash tag (327-340) - no attested relations; the payment is expressible in isolation but branch-unguarded and omitted rather than invented.
- Datum schema module auction_datum_v1 is named-but-unresolvable at the base commit (A6 accepted-pending-route, CLG-15); it coincides with sibling CU-005's six-field module while this Scalus datum is five-field - controller reconciliation when schema products land.
- Net acceptance relation vs source: neither weaker nor stronger - all Bids and Start-on-spend rejected, winner Ends without seller signature rejected (tightening), while seller-signed strictly-after Ends pass with outputs unverified (weakening); neither acceptance set contains the other.
- Inline error-string constants (e.g. 120, 130, 160) have no message channel; every rejection is ordinary clause failure (LD-D1).
- Locked-form artifact is accepted-pending-route: today's check route rejects the locked fixture surface itself (HARNESS.md baseline 2026-09-22); no parser/build was run per the ask - the controller verifies.

Lane uncertainties for the reviewer: 1. Action tag ordinals (Start=0, Bid=1, End=2) derive from Scalus enum declaration order, following CU-040's accepted treatment of Scalus enums; not runtime-verified (builds/parsers forbidden by the ask). 2. Some/None handling follows accepted sibling CU-005 (collapse + unconditional seller signature) over a some/1 head pattern no campaign artifact attests; if a reviewer sanctions option-constructor patterns, the End leg could split into two branch-faithful clauses. 3. The End seller-payment check (317-326) is expressible via tx_output/2+sum/3 in isolation but branch-unguarded; omitted rather than tighten the no-bid branch - a reviewer could prefer inclusion. 4. The check route was not run (forbidden by the ask; A6 accepted-pending-route applies regardless per HARNESS.md baseline).

## karda

- Action redeemer dispatch (Bid/End/Start) inexpressible: the combinator passes no redeemer; one body serves all paths (KRD-15(4)-class gap).
- Fail-closed posture (KRD-17(b)): the policy rejects every transaction; net acceptance relation against the source strictly stronger — it accepts nothing the source accepts and nothing it rejects.
- Bid fence isEntirelyBefore(auctionEndTime) (:175-178) unspellable: needs a finite upper-bound validity projection; only tx[`validity;`from] is a documented checked view.
- End fence isEntirelyAfter (:268-271) spellable as strict > over the effective lower bound but unenforced: the two fences contradict, so enforcing either alone admits source-rejected spends under the other redeemer.
- No-bid-reclaim seller signature (:345-348) spellable as signatory membership but unenforced: its guarded payout checks are output-traversal views.
- All output/value-traversal guards inexpressible (KRD-15(5)): continuing-output address/datum/NFT/lovelace floor, previous-bidder refund, one-NFT-spent input count, winner-output NFT accounting, seller payout with scriptHash-tagged output datum.
- Redeemer-carried parameters (bidder, bidAmount, inputIdx/outputIdx/refundOutputIdx, sellerOutputIdx/winnerOutputIdx) have no surface spelling (KRD-15(6)-class).
- Minting endpoint (Start mint / burn) has no locked combinator (KRD-15(2)): no minting entry registered or exported; obligations kept in prose only (CU-084/CU-201 disposition).
- One-shot TxOutRef validator parameter: no locked parameter construct; KRD-19 datum relocation declined (would reshape the datum; its only consumer is mint-side, :393-396); recorded as gap, not left an unresolved symbol. — R4-P2 sharpening (2026-10-13, lane R4P2K): the compile-time parameter channel now exists (KRD-29, R4-P1: a `params:` declaration valued from the deployment sidecar; the applied instance is the only deployable artifact; SUB-PARAM-1); this bullet's value is non-integer Data (TxOutRef/ByteArray/Value/list), and the landed channel consumes declared parameters as integer bounds (unIData) — a parameter-consuming form for non-integer Data is the named unblocking stage. The recorded decision stands as history (goal §0.7); no artifact byte changes.
- Datum field highestBidder: Option[PubKeyHash] has no single-tag constrType spelling; the module owns that field's spelling (CU-040 Status precedent); the policy reads no datum field.
- Source's off-chain half (AuctionFactory/AuctionInstance tx builders, :509-863) is host driver code, not translated (A7); the on-chain AuctionValidator is the subject.

Lane uncertainties for the reviewer: Module name AuctionStateV1 chosen over reusing AuctionDatumV1 (CU-005's differently-shaped Aiken module) to avoid a same-name/different-shape collision; controller reconciles naming across twins. The Option[PubKeyHash] datum field has no sanctioned constrType spelling (CU-040 Status precedent) — the module owns it; no canonical decision exists yet. Whether a policy may call library unwrapJust on datum fields is unattested in any locked source; treated as unsanctioned (moot under the 0b policy). Scalus isEntirelyAfter/Before are not pinned helpers in KRD-16; mapped from the helpers' own exclusive semantics with source-line citations. The syntax route was not run — the ask forbids compilers/parsers; locked-surface A6 accepted-pending-route applies per the style guide's verification note.

## pascard

- Dual-purpose source (spend+mint in one DataParameterizedValidator, Auction.scala:105-467): one purpose per single-file program, so the entire minting policy is unmapped — handleMint checks 1-8 (one-shot UTxO spent, seller signature, single token name = itemId minted exactly 1, end time in future, positive starting bid, exactly one script output carrying the NFT, exact initial inline datum; Auction.scala:383-455) and handleBurn all-negative quantities (Auction.scala:457-466)
- Header purpose: spending chosen; the mint policy is the dropped alternative (PAS-20-style subject disclosure; controller reconciles across the unit's languages)
- One-shot TxOutRef validator parameter unmapped with the mint policy; the spend leg binds but never uses it (Auction.scala:114), so no datum relocation was needed
- Source constructor End renamed Settle as case label: `end` is a case-insensitive structural keyword in the pascard lexer (src/pascard/lexer.mll keyword table, ("end", END_KW); CU-005 round-1 precedent); enum order Start=0/Bid=1/End=2 preserved as wire positions (PAS-18)
- Start spend branch accepts, but the source unconditionally fails Start spends (Auction.scala:159-160): no reject statement on this surface (PAS-07, PAS-15(4)); branch kept in source order for wire position (PAS-18); fail-open — a Start-redeemed spend could drain the auction UTxO
- Bid branch guard-free (Auction.scala:163-255): every condition needs the continuing output's new datum, tx values, redeemer payloads, or the validity upper bound — none addressable (PAS-15(6)/(8)/(12), PAS-13, PAS-10); fail-open
- Bid validity upper bound isEntirelyBefore(auctionEndTime) (Auction.scala:175-178) unexpressible: only lower-bound StartsAtOrAfter/StartsAfter evidenced (PAS-10, PAS-16)
- Bidder-must-sign (Auction.scala:181-184) unmapped: bidder is redeemer payload and constructor payload binding is forbidden (PAS-13); binding the spent datum's highest_bidder would wrongly restrict bidding to the previous bidder
- Seller-cannot-bid (Auction.scala:186-190) and winner-cannot-be-seller (Auction.scala:288-292) unexpressible: no inequality comparison evidenced (PAS-15(11))
- Strict raise bidAmount > highestBid (Auction.scala:192-196) unexpressible: no `>` operator (only `>=` evidenced, PAS-15(11)) and bidAmount is redeemer payload (PAS-13)
- Continuing-output checks — same script address (201-205), new-datum equality (207-222), NFT preserved quantity 1 (224-228), lovelace >= bid (230-234) — unexpressible: no output scan or FindOutput-style lookup, no value operations (PAS-15(6)/(8)/(12))
- Previous-bidder refund at exact lovelace equality (Auction.scala:236-255) unexpressible: conditional on Option highestBidder (PAS-15(5) if/then/else; PAS-15(8) Option), source exact-equality while only AtLeast payment exists (PAS-12), refundOutputIdx is redeemer payload
- End double-satisfaction guard totalAuctionNftsSpent === 1 (Auction.scala:273-284) unexpressible: input iteration plus token-quantity sums (PAS-15(6)/(12))
- Settle flattening 1 (fail-closed tightening): seller signature required for every settlement; source requires it only for no-bid reclaim (Auction.scala:342-348)
- Settle flattening 2 (fail-closed tightening): seller paid >= highest_bid required for every settlement; source requires it only for won auctions (Auction.scala:317-326)
- Winner payout leg (Auction.scala:294-315: output addressed to winner, exactly one NFT, this auction's itemId) and the seller-output id tag (Auction.scala:327-340: output datum == scriptHash) unexpressible: no output/value/output-datum access
- Datum highestBidder Option[PubKeyHash] flattened to plain highest_bidder: PaymentKeyHash (PAS-15(8)); the empty-highest-bidder sentinel convention is unenforceable (CU-005 precedent)
- Datum auctionEndTime PosixTime -> Integer (PAS-15(10), PAS-10); itemId ByteString omitted from the record (PAS-15(10): only PaymentKeyHash and Integer field types evidenced; CU-005 ByteArray precedent)
- Redeemer payloads carry no operands (Bid amount/bidder/indices, End indices, Auction.scala:77-93): constructor payload binding forbidden (PAS-13); the O(1) indexed-UTxO index plumbing has no surface meaning
- Off-chain AuctionFactory/AuctionInstance tx-builder classes (Auction.scala:509-863) not carried: no host-language or off-chain form exists (A7)
- Net acceptance relation vs source: neither weaker nor stronger — strictly weaker on the Start and Bid legs (accepts txs the source rejects), strictly stronger on the two flattened Settle guards (PAS-19)
- Parse gate not run (lane law; the ask forbids running parsers) — controller verifies

Lane uncertainties for the reviewer: Purpose token `spending` chosen over `minting`: the source couples both purposes in one DataParameterizedValidator; the W2 wave pins stateful spending and the CU-005 sibling made the same choice — controller may correct the token. Start-branch posture is bare accept per CU-005's accepted WITHDRAW precedent (source unconditional-fail leg; PAS-19 leaves posture to review when the whole policy is inexpressible); a fail-closed alternative `require 1 >= 2;` is grammar-grounded (src/pascard/parser.mly:1978,2002; FC03:6 `>=` in require) but has no register precedent, so it was not written — reviewer may prefer it. Guard-free branch bodies have no FC-route precedent (all FC branches carry >=1 require); CU-005's passed round 1. snake_case datum fields follow CU-005's accepted record (PAS-17 cites those lines as DO). isEntirelyAfter->StartsAfter strictness grounded in PAS-16's strict-helper rule and the source's own off-chain driver (validFrom end+1000ms, Auction.scala:810). Parse gate NOT run (ask/lane law forbids lanes running parsers) — controller verifies.
