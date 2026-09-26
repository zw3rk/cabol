# LIMITATIONS — CU-123-plinth-template-auction

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- NewBid branch fails closed (REJECT): all four source conditions inexpressible; net acceptance relation strictly stronger - the artifact accepts no spends (stated in header).
- sufficientBid (:132-135) untranslated: the new bid's amount rides the redeemer payload; bare constructor selection is the only sanctioned redeemer access (ABA-20).
- apMinBid first-bid arm (:133-135) untranslated with sufficientBid; the parameter is consumed by no expressible leg and is not relocated.
- validBidTime (:136-137) untranslated: containment of the validity range in `to endTime` checks the range's UPPER bound; no upper-bound spelling on the locked surface (ABA-20 full-interval row).
- refundsPreviousHighestBid (:138-149) untranslated: needs output iteration/scanning (ABA-13) and output address/value access (ABA-08, ABA-20 value row).
- correctOutput (:156-184) untranslated: exactly-one continuing output, its inline-datum decode (bid == bid' with the Eq that ignores bAddr, :54-60), lovelace == bid amount and exactly-one auction token all need output/value/datum-of-output access.
- sellerGetsHighestBid (:188-199) untranslated: an output to the seller with lovelace == highest-bid amount needs output/value access.
- highestBidderGetsAsset (:201-214) untranslated: an output to the winner (highest bidder, or seller when no bid) with exactly one auction token; the no-bid fallback additionally needs the Maybe datum state.
- Payout fails closed after its fence (CU-006 settle posture): the kept leg bounds no payout, so REQUIRE is followed by REJECT; net relation strictly stronger (accepts nothing).
- Maybe Bid datum (:65) unrepresentable: no optional/sum construct on the locked surface; the stand-in schema flattens to HighestBidder/HighestBidAmount, so the no-bid state (first-bid >= min-bid arm, refund skip, asset-to-seller fallback) is inexpressible.
- Bid.bAddr (:41) dropped from the stand-in schema: never read by the policy; the source's own Eq ignores it (:54-60).
- apSeller/apCurrencySymbol/apTokenName (:21-27) relocate nowhere: consumed only by inexpressible legs; no sanctioned key-hash or token-identifier literal spelling exists either (FAM-2 open decision).
- apEndTime relocated into the datum as EndTime (ABA-24(3)): instance/trust-model change - parameter selection moves to output-datum configuration.
- USES AuctionDatumV1 is a campaign stand-in module (fixture VestingDatumV1 pattern); no schema product resolves at base 2c2700dcc (A6 accepted-pending-route situation).
- CASE ELSE REJECT "unsupported redeemer" added defensively per LD-A4 totality; maps the source's redeemer decode failure (:98-100), unreachable for well-typed redeemers.
- Source's asData demo block Bid'/AuctionRedeemer' (:235-256) is template-internal duplicate declarations, not validator policy; untranslated.
- Ctx.ValidityStart rejects infinite/malformed lower bounds (LD-A3) where the source's raw interval arithmetic merely fails containment - same non-acceptance outcome, different mechanism; moot under the fail-closed payout.
- Parse gate not run by this lane (L-4; the ask forbids parsers/builds); locked-surface forms are expected to be rejected by the pre-lock route - controller verifies.

Lane uncertainties for the reviewer: 1) from/to/contains semantics are the standard PlutusLedgerApi.V1.Interval reading; no pinned Interval.hs exists locally (corpus checkout vendors no plutus-ledger-api), so grounding is the source's own comments (:32 bid deadline / earliest close) plus ABA-21's pinned contains-family mapping; reviewer may re-derive. 2) CASE labels assume bare constructor-label matching per LD-A4's Claim/Refund shape (CU-005/CU-006 precedent). 3) USES AuctionDatumV1 reuses CU-005's module name for a different (plinth, Maybe-flattened) shape; shapes are recorded per unit. 4) Stand-in schema field typings (PaymentKeyHash/Int) exist only in the future schema, as for the fixture's own VestingDatumV1. 5) Parse gate NOT run: the ask and L-4 forbid lanes running parsers/builds; expect A5/A6 accepted-pending-route per HARNESS.md baseline - controller verifies.

## cabol

- Datum relocation: all five AuctionParams moved into the spending datum (Constr 0, six fields) - disclosed instance/trust-model change; source-encoded bare Maybe-Bid datums reject at the boundary decode (CBL-30(3), CU-154 precedent).
- Refund/seller-payout/winner-asset legs read the TOTAL paid to a key (value-paid-to-pubkey) instead of the source's single-output List.find: payments split across several outputs to the same key pass here that the source rejects; totals exact, pubkey-credential outputs only (matches toPubKeyHash == Just _).
- Continuing-output legs key on WS-OWN-HASH, the CU-084/CU-040 disclosed placeholder (no self-hash binding on this surface); unresolved, the census reads 0 and every arm rejects (fail-closed).
- Relocation mutation vector closed on the checkable fields: the continuing output's inline datum must restate the spending datum's SELLER and CURRENCY-SYMBOL (read-output-datum-field-bytes + EQUALS-BYTES) and MIN-BID and END-TIME (read-output-datum-field-int + word relationals) - the source holds AuctionParams script-immutable (liftCode application, AuctionValidator.hs:228-233) while a bidder constructs the continuing datum; TOKEN-NAME (field 2, declared USAGE DATA) has no sanctioned equality spelling on the locked surface (no DATA-EQUALS FUNCTION entry in the grammar catalogue) and is UNCHECKED (recorded gap, CBL-25/CBL-26).
- The continuing output's field-5 HIGHEST-BID is the relocated Maybe Bid: read as Data (read-output-datum-field-data), tag-gated Constr 0 = Just (Nothing = Constr 1 rejects - the source's "expected Just Bid, got Nothing" traceError, :165-166), unwrapped (data-constr-field-data field 0) and compared field-wise to the new bid (pkh + amount, the source's Bid Eq exactly, address ignored); an OutputDatumHash or missing inline datum aborts the probe (the source's :169-172 traceError paths, same fail-closed direction).
- Redeemer and datum Bid payloads decode as opaque Data with field types enforced only at the probe (tag/type mismatches abort = the source's fromBuiltinData failures); byte widths are unenforced, so a wider-than-28-byte pkh compares on its X(28) prefix.
- CALL "tx-valid-to" errors at runtime on a non-finite upper bound; the source's contains rejects those same shapes (fail-closed, recorded).
- Net acceptance relation (CBL-28): neither weaker nor stronger - on the relocated datum configuration the artifact accepts the expressible-leg conjunction strengthened by reject-only probes (census, placeholder, runtime aborts) and by the continuing datum's parameter-equality probes (fields 0, 1, 3, 4; the source holds these script-immutable) and weakened only by the total-paid proxies, the untyped-payload corner, and the unchecked TOKEN-NAME field of the continuing datum; every source-encoded datum rejects at the boundary.
- Haskell scaffolding carries no validator policy and is untranslated: the untyped wrapper + compiled-code application (AuctionValidator.hs:216-233) and the trailing PlutusTx.asData demo block (Bid'/AuctionRedeemer', :235-256).
- No compiler/parser run by this lane (prohibition); parse, lane gate and semantic verification are controller-owned.

Lane uncertainties for the reviewer: WS-OWN-HASH placeholder resolution at this base is unverified by me (CU-040 records the same): unresolved, the census reads 0 and every arm rejects - fail-closed either way. Two surface compositions are CU-006-flagged, awaiting wave review: binding a constructor payload into a USAGE DATA WHEN CONSTR target, and EVALUATE MATCHING on the declared datum sub-field HIGHEST-BID; every token individually attested. I did not run the parser or compiler (lane prohibition) - the controller verifies; locked-surface forms are expected to parse on the post-lock route (A6). I verified probe semantics against src/cps/transform_v3_helpers.ml (value-paid-to-pubkey ~993, count ~1669/2891, tx-valid-from/to ~2099, read-output-datum-field ~4553) but did not verify data-constr-field-bytes X(28) width behavior (exact fill vs truncate) from source.

## cardalog

- NewBid leg fail-closed (CLG-17 b): tag fact only, no selecting/policy clause - its expressible subset beyond head+tag is empty; head+tag acceptance would authorize a drain of the escrowed bid and asset (CU-006 Bid posture).
- Redeemer payload (Bid addr/pkh/amount) unreachable - no redeemer-pattern clause head on the locked surface (CLG-15); sufficientBid (132-135) strictly-higher/min-bid rule uncarried.
- Datum Maybe Bid content has no attested head spelling (no some/none; CU-006) - bound as named ignore _HighestBid; every bid-derived check uncarried.
- validBidTime (136-137) reads the validity UPPER bound (`to endTime` contains) - no upper-bound validity relation attested; uncarried.
- refundsPreviousHighestBid (138-149) exact-lovelace refund output uncarried - operands unavailable; a partial tx_output spelling would not carry the source's exact-amount semantics (CU-006 declined-partial precedent).
- correctOutput (156-184) uncarried: exactly-one-continuing-output, inline-datum decode + Bid equality (Eq compares pkh+amount only, 54-60), lovelace and token-quantity-1 value reads have no attested relations.
- sellerGetsHighestBid (188-199) and highestBidderGetsAsset (201-214) uncarried, incl. the Nothing->seller fallback branch; carried by clauseless payout_settlement_honoured/1 (CU-164 carrier).
- Validator parameters have no locked syntax: apEndTime -> clauseless deployment relation auction_end_time/1 (no fabricated literal, CLG-19.3; datum relocation rejected as a policy change); apSeller/apCurrencySymbol/apTokenName/apMinBid have no call site (CU-019 convention).
- Net acceptance relation (CLG-17): stronger than the source - every admissible context is rejected, including every context the source accepts.
- Tag dispatch over tx_redeemer_constr/1 is pre-lock attested (FC05/FC06 dispatch.clog), pending-route; LD-D3 directive forms are authority-sanctioned supplemental, not fixture-attested (CLG-12).
- Datum module auction_datum_v1 is not a resolvable product at the base commit and its name collides with CU-005/CU-006 siblings of different arities - accepted-pending-route (A6); controller reconciliation when schema products land.
- Source checks no signature anywhere (grep returned nothing) - no tx_signer/2 goal; the fixture's traversal_bound/2 line is omitted (unused bound = located error, LD-D2; CU-040 precedent).
- Source's trailing PlutusTx.asData demo types (Bid' without the address field, AuctionRedeemer', 235-256) not carried - no validator code references them.
- traceError/traceIfFalse message strings have no channel on this surface; every rejection is ordinary clause failure (LD-D1).
- Route check not run (work order forbids builds/parsers/compilers) - locked-form artifact is accepted-pending-route per A6; the controller verifies.
- No semantic-equivalence claim made; capability gaps recorded, never silenced (CLG-15, A2).

Lane uncertainties for the reviewer: No locked spelling exists for a datum-internal Maybe, so auction_datum_v1 is authored as auction_datum/1 with the option opaque; when schema products land the controller may pin a some/none spelling that would let bid-derived legs bind (header notes the sibling name collision with CU-005/CU-006 auction_datum_v1 of different arities). The from-contains -> >= mapping is grounded in CLG-16's opshin pin (CU-112), not a Plinth-specific driver; Plutus `from`'s closed lower bound is the same inclusive family and CU-112's closed/open boundary analysis carries over. The route check (dune exec cardalog -- check) was NOT run - the work order forbids builds/parsers/compilers; accepted-pending-route per A6 like all sibling locked-form artifacts. Whether the controller prefers datum relocation over the deployment relation for apEndTime is a policy call flagged for senior review.

## karda

- Redeemer dispatch NewBid Bid / Payout (AuctionValidator.hs:74-82, :111-131) has no carrier - the locked combinator passes no redeemer (KRD-15(4), KRD-15(6)); both paths' guards are kept as contract comments only.
- sufficientBid (:132-135) untranslatable: compares the redeemer-carried bid amount against the standing datum bid or the apMinBid parameter; neither reaches the policy.
- validBidTime to-fence (:136-137) needs a finite upper-bound validity projection; only tx[`validity;`from] (lower bound) is a documented checked view (KRD-15(5)-(6)).
- validPayoutTime from-fence (:185-186) would spell as inclusive >= over the effective lower-bound view (closed from-bound), but endTime is a compile-time parameter with no datum carrier.
- Output-traversal legs - refundsPreviousHighestBid (:138-149), sellerGetsHighestBid (:188-199), highestBidderGetsAsset (:201-214) - need unsanctioned output address/lovelace/token-quantity views (KRD-15(5)).
- correctOutput (:156-184) needs continuing-output counting, output inline-datum decode and Bid-Eq datum equality, and output-value reads - unsanctioned continuation-output inspection (KRD-15(5)).
- AuctionParams (:20-33, applied :228-233): no locked validator-parameter construct (KRD-19(3)); recorded as a gap, not relocated (all five consumers sit in inexpressible legs; CU-006 disposition); no identity-literal alternative exists (KRD-12).
- Datum Maybe Bid (:62-65) has no single-tag constrType spelling; AuctionDatumV1 owns the field spelling (Just constr 0 with addr/pkh/amount, Nothing constr 1); the policy reads no datum field (CU-040 Status precedent).
- Net posture (KRD-17(b)): policy body is constant 0b - strictly stronger than the source; it accepts nothing the source accepts and nothing it rejects.
- Source traceError/traceIfFalse messages (:99, :108-109, :149, :162-172, :181-184, :199, :214) are not carried; this surface's diagnostics are combinator require messages only.
- PlutusTx.asData Bid'/AuctionRedeemer' alternates (:235-256) are host-side Data encodings with no policy content; not separately translated.
- Syntax check not run: the ask forbids running the parser, and at the campaign base `dune exec karda -- check` rejects the locked surface (style-guide verification note); artifact is accepted-pending-route per A6.

Lane uncertainties for the reviewer: Posture verified against the four accepted redeemer-dispatch karda precedents (CU-006/CU-017/CU-040/CU-042, all 0b) and contrasted with CU-164, which kept one sound signature leg - this source has none, since no signature is required on either path. CU-005's pilot-era partial rendering of the sibling Aiken auction was deliberately not followed. One precision point differs from CU-006's wording: this source's fences are both closed (Interval to/from), so they coincide at the single-point range exactly at endTime rather than never; the artifact states this and why even that intersection is unsound. Date (2026-09-24) and reviewer token taken verbatim from the ask, matching the pascard sibling. Syntax route not run: the ask forbids builds/parsers, and the campaign-base route rejects the locked surface (style-guide verification note) - accepted-pending-route per A6; the controller verifies.

## pascard

- Datum Maybe dropped: source datum AuctionDatum{adHighestBid :: Maybe Bid} (AuctionValidator.hs:65) flattens to an always-present with-bid record; Option is PAS-15(8), so the no-bids-yet state (first bid vs apMinBid, no-bid close) is outside the artifact's datum envelope.
- Redeemer payload dropped: NewBid Bid (:78) becomes a payload-less enum member; PAS-13 forbids constructor payload binding, so the new bid's pkh/amount are unreadable (wire order NewBid=0/Payout=1 preserved per PAS-18).
- NewBid branch is a documented fail-open bare accept (PAS-19(c), CU-005 posture): all four source conditions (:114-123) need the redeemer payload, the validity upper bound, output scans, or continuing-output datum/value checks — none expressible; the artifact accepts any NewBid tx.
- validBidTime inexpressible: contains (to apEndTime) validRange (:137) bounds the validity UPPER bound; the surface has only lower-bound predicates (StartsAtOrAfter/StartsAfter), no upper-bound spelling.
- refundsPreviousHighestBid inexpressible: needs an output scan (PAS-15(6)) for a payment to the previous bidder with exact lovelace equality (:139-149); dropped.
- correctOutput inexpressible: exactly-one-continuing-output count, output-datum decode + Bid equality, and value checks lovelace==amount and token quantity==1 (:157-184) have no surface form (PAS-15(6)/(12)); the state-carryover invariant is dropped.
- sellerGetsHighestBid weakened: exact lovelace equality (:194-195) spelled ValuePaidToAtLeast (the only payment predicate on the surface), strictly weaker — accepts overpayments; applied unconditionally, which on the always-bid datum envelope matches the source's with-bid case.
- highestBidderGetsAsset dropped: requires an output to the highest bidder (or seller when no bids) carrying exactly 1 of (apCurrencySymbol, apTokenName) (:201-214) — Value/token-quantity checks unexpressible (PAS-15(12)); token identity types also have no evidenced field type (PAS-15(10)).
- Parameter relocation (PAS-21(3)): apSeller→datum seller, apEndTime→datum end_time — instance/trust-model change from validator configuration to output-datum configuration; apMinBid, apCurrencySymbol, apTokenName are dropped, not relocated, since they gate only inexpressible legs and would be dead datum fields.
- Bid.bAddr (bidder wallet address, BuiltinByteString, :41) dropped: byte-string field type not evidenced (PAS-15(10)); unused by source policy (source Eq at :54-60 compares only bPkh and bAmount).
- Net acceptance relation (PAS-19): the artifact is strictly weaker than the source (fail-open) on its own datum ABI — every source-accepted with-bid tx is accepted; NewBid accepts everything; Payout drops the asset leg and weakens exact payment to AtLeast; the no-bid datum state is unrepresentable.
- Haskell scaffolding not translated (no policy content): makeLift/makeIsDataSchemaIndexed/deriveShow instances, the untyped wrapper + compiled-code application (:216-233), and the trailing PlutusTx.asData demo block (:235-256).
- Parse gate not run: the ask forbids running parsers/builds; `dune exec pascard -- parse` verification is controller-owned.

Lane uncertainties for the reviewer: validPayoutTime spelling: I read Plutus from/contains as closed at the finite end, so contains(from t, r) ⇔ r's lower bound ≥ t inclusive → StartsAtOrAfter; if a reviewer reads `from` as open at t, the exact spelling would be StartsAfter. Grounding: V1 Interval definitions and PAS-16's pinned inclusive-contains mapping; the source comment 'The payout is not too early' (:125) is consistent. Flagged for senior review. highest_bidder is declared in the datum but read by no require (asset/refund legs inexpressible); kept for state fidelity per the CU-005 datum precedent. Shell choice (PAS-17 shell 1) follows the CU-005 same-domain precedent; the work order pinned no shell. Parse gate not run: the ask forbids running parsers/builds; the controller verifies.
