# LIMITATIONS — CU-149-plutus-apps-use-case-sealed-bid-auction

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- Redeemer payloads (SealedBid/RevealedBid) unreadable beyond constructor selection (ABA-20); PlaceBid and RevealBid arms fail closed (ABA-22 rung b).
- No locked-surface crypto predicate: the sha2_256 seal chain packInteger/hashInteger/sealBid (:142-162) is inexpressible, so bid sealing is unverifiable on-chain.
- One-bid-per-bidder guard (:179) needs a datum-list scan; no iteration or list machinery on the locked surface (ABA-13/ABA-20).
- Upper-bound fences Interval.lessThan (apEndTime - 1) (:180) and Interval.lessThan (1 + apPayoutTime) (:217) inexpressible: LD-A3 exposes only Ctx.ValidityStart and the full validity interval has no locked spelling (ABA-20).
- RevealBid keeps no time fence: source legs fence differently per datum state (closed-lower [endTime,payoutTime] :192 vs upper-bound-only :217) and datum-state discrimination is inexpressible; flagged as a reviewer decision point.
- Payout payment legs (:204, :230-231) need output/value predicates (ABA-20); only the shared closed lower bound Ctx.ValidityStart >= PayoutTime is enforced, then the leg fails closed.
- Validator parameters apOwner/apEndTime/apPayoutTime relocated into the decoded datum (ABA-24(3) instance/trust-model change: parameter selection moves to output-datum configuration).
- apAsset (multi-asset Value, :83) has no locked-surface type; not carried, feeds only gapped payout legs.
- AuctionState sum flattened into stand-in record (no in-file type declarations, ABA-20); HighestBid/HighestBidder carried for datum-shape faithfulness but read by no expressible leg; [SealedBid] hash list not carried (no bytestring/list-of-record types).
- USES SealedBidAuctionStateV1 is a campaign datum-module stand-in (fixture VestingDatumV1 pattern); no schema products resolve at base 2c2700dcc.
- Off-chain surface (SecretArgument bid with escape_sha2_256 :66/:156-158/:289-293, reveal/payout endpoints, startAuction, seller/bidder drivers :277-310) has no on-chain counterpart on this surface.
- Source requires no signatures; none added (intentional non-addition per source :178-237).
- Parse route not run — prohibited by the ask (no parsers/builds); artifact is accepted-pending-route pending controller checklist A5/A6.
- Net acceptance relation: artifact accepts no spends at all while the source accepts well-formed PlaceBid before apEndTime, RevealBid inside the reveal windows and Payout at/after apPayoutTime — artifact strictly stronger than the source.

Lane uncertainties for the reviewer: USES SealedBidAuctionStateV1 is a lane-named stand-in (no schema products resolve at base 2c2700dcc); controller reconciles stand-in naming across the unit — chosen deliberately distinct from CU-135's AuctionStateV1 (both source states are named AuctionState). The reviewer token carries the ask's full string 'queued (a senior review is pending; you never self-accept)', matching the CU-149 PasCard sibling; trim to bare 'queued' if the acceptance census requires it. For RevealBid I kept no validity fence at all (the two source legs fence differently per datum state and state discrimination is inexpressible); a reviewer could alternatively prefer keeping the Ongoing leg's closed lower bound >= EndTime. The parse route was NOT run — the ask prohibits running parsers/builds; all forms are fixture/LD-A3/LD-A4/CU-135-sanctioned, so A5/A6 accepted-pending-route handling applies.

## cabol

- Seal verification unexpressible: sha2_256 over packInteger's sign-byte little-endian packing of an arbitrary-precision integer — the integer-encoding half HAS a builtin (FUNCTION INTEGER-TO-BYTES, alias of INTEGER-TO-BYTESTRING for UPLC integerToByteString per src/cps/transform_expr.ml:1579-1582; sanctioned by CBL-34 as bytes_big_from_unsigned_int with argument order (big-endian, width, value)); the 'no builtin' bar on the encoding is retired, but the sign-prefixed arbitrary-precision composition as a whole is not re-derived, and both reveal arms fail closed after their expressible prefix (CBL-25, CBL-28(b)) — re-deriving the encoding leg with the builtin is an open improvement, not pursued in this lane (artifact untouched).
- No list iteration or structural equality over the bound opaque sealed-bid payload: the PlaceBid bidder-once guard (source 179) is unexpressible and keyed fail-closed.
- Continuation-datum construction unexpressible (OnChain.hs 137 inline-datum equality; new payloads nest lists/records): PlaceBid and both reveal arms keyed fail-closed.
- Runtime-Address payments unexpressible (no probe accepts an opaque Address): outbid refund (219) and winner asset delivery (231) keyed fail-closed; owner legs use the disclosed Address-to-pkh narrowing (CU-017 reading).
- Validator parameters (apOwner, apAsset, apEndTime, apPayoutTime) relocate to WORKING-STORAGE placeholders (CBL-30(3)); as shipped the payout arm admits any transaction and the other arms reject at their keyed legs; exact once deployment constants are substituted. — R4-P2 (2026-10-13): the compile-time parameter channel now exists (CBL-41 SCRIPT-PARAMETERS SECTION, R4-P1; values from the `cabol compile --params` deployment sidecar, SUB-PARAM-1) and is the sanctioned spelling for this deployment-configuration placeholder — a sidecar value configures what the policy checks, never what the script IS — the four as declared leading Data binders with sidecar values; the accepted artifact keeps its placeholder posture as history (goal §0.7; accepted-row artifacts are byte-frozen this wave — no re-expression).
- apAsset narrowed to a single (policy, name) asset of deployed quantity; the source type is an arbitrary Value (disclosed narrowing, CU-135/CU-138 convention).
- Value probes sum all UTxOs at the script address where the source reads only the spent validation input (findOwnInput) - recorded strengthening when more than one state UTxO exists.
- Off-chain scope not translated: startAuction/bid/reveal/payout endpoints, seller/bidder contract loops (283-310), SecretArgument/escape_sha2_256 bid hiding (66, 290-293), and the source's brute-force disclaimer (53-64).
- No signature checks translated - the source performs none (bid authentication is the seal hash; payouts are permissionless but payment-constrained); banner states this explicitly.
- Header lines 5, 6, and 12 exceed COBOL's col-72 edge because the A1 token values are mandated verbatim one per line (same as accepted siblings: CU-135's source-sha256 line is 86 cols, CU-136's reviewer line is 76).
- No parse/compile evidence: running the compiler was forbidden for this lane; locked-surface forms (USAGE DATA TAG, OPTIONAL, EVALUATE MATCHING) remain expected-pending-route per the style guide's A6 caveat.

Lane uncertainties for the reviewer: Constructor tags derive from unstableMakeIsData declaration order (standard, and the convention accepted for siblings CU-135/136/138); not independently machine-verified. The no-bid payout arm accepts under CBL-28(a): every leg is decision-exact modulo disclosed narrowings, and I deliberately did not key it to a token tail because the source's S2 is vacuous (mkStateMachine Nothing, verified at OnChain.hs 121 and ThreadToken.hs); a reviewer preferring reject-all must cite a source leg I missed. PosInf-bound containment edges follow the probe-errors-reject reading recorded for CU-089/CU-136; I did not re-derive plutus `contains` from ledger source. As-shipped placeholder arithmetic (fence 0, blank probe scopes) is disclosed in the banner; the reviewer may prefer different shipped values. No parse or compile was run - the ask forbids it; the controller verifies (locked forms are expected to fail the pre-lock route per A6).

## cardalog

- PlaceBid leg (178-187) fail-closed (CLG-17b): bidder-uniqueness notElem (negation), redeemer-payload sealed hash, upper-bound fence Interval.lessThan (apEndTime - 1), and unchanged-value continuation all inexpressible; place_bid_tag(0) kept, no clause - head+tag-only acceptance would be an unconstrained spend of the asset-bearing state UTxO.
- RevealBid-from-Ongoing seal proof inexpressible: sha2_256 . packInteger over the revealed integer vs the opaque datum bid list (191) has no locked relation (FC06 sha256_eq is pre-lock only); carried by clauseless reveal_seal_proven/1.
- RevealBid-from-Ongoing bid deposit stateValue <> valueOfBid (197) and AwaitingPayout continuation (196) inexpressible: no value/output/continuation relations; same carrier.
- Interval.interval upper half (apPayoutTime, 192) inexpressible: no upper-bound validity relation attested (CU-005/CU-135 upper-bound gap); only the closed lower half spelled From >= EndTime (CLG-16 inclusive chain, CU-112:92-93 verified this session).
- RevealBid-from-AwaitingPayout leg (214-225) fail-closed, no clause: strictly-higher redeemer-vs-datum test (215), seal membership (216), previous-bidder refund (219), three-way value rebalance (223), upper-bound fence (217) all inexpressible - a drain if head+tag-only.
- Payout-from-Ongoing owner payment mustPayToAddress apOwner apAsset (204) inexpressible: exact-amount output check; carried by clauseless owner_asset_refund_honoured/1.
- Payout-from-AwaitingPayout settlements (230-231: owner paid winning bid, winner paid asset) inexpressible; carried by clauseless winner_settlement_honoured/1.
- Validator parameters (CLG-19.3): datum relocation declined (state datum carries no times; added fields would be state-rewritable); apEndTime/apPayoutTime -> clauseless deployment relations auction_end_time/1, auction_payout_time/1 (no fabricated literals, always false today); apOwner/apAsset no call site (gapped settlements only). R4-P2 sharpening (CLG-28/SUB-PARAM-1 landed, 2026-10-13): both time relations are declarable as `:- param(auction_end_time/1).` / `:- param(auction_payout_time/1).` with their integer values bound at compile from the deployment sidecar (the locked-module compile publication stays the recorded A6/CLG-25 boundary); apOwner/apAsset keep the no-call-site posture (identity-class values, outside the sidecar channel). This accepted artifact stays byte-frozen (goal §0.7).
- Thread-token state-thread integrity (mkStateMachine 245) untranslated: no attested token/currency relation.
- [SealedBid] lists are opaque schema-checked positions (no locked list form); seal membership and once-per-bidder uniqueness are unreachable over them.
- Off-chain scope: disclaimer note (53-64), SecretArgument sealing (66, 156-158, 289-293), and PAB endpoints/clients (277-310) have no on-chain counterpart (commentary/clients, not policy).
- Net acceptance relation (CLG-17): stronger than the source - every admissible context is rejected, including every context the source accepts; all three clauses carry no-clause carriers and two legs have no clause.
- Locked-form artifact accepted-pending-route (A6): lane ran no builds/parsers/compilers per work order; only text-level self-checks were run - the controller verifies.

Lane uncertainties for the reviewer: 1) Redemer encoding: the logical AuctionInput is treated as the redeemer in unstableMakeIsData declaration order, mirroring sibling CU-135 (same repo/framework, review queued); the real on-chain redeemer may carry the state-machine wrapper (thread-token check arm), which the corpus abstraction does not represent - consistent with CU-135's queued treatment. 2) Deployment relations declared out/semidet (CU-011 producer spelling); sibling CU-135 declared its auction_end_time/1 as in/semidet for the same concept - my choice follows CU-011's rationale (yields exactly one deployment value, not an enumeration; in-mode would be an unbound-input call) but the wave may want harmonizing. 3) sealed_bid_auction_state_v1 is lane-declared pending resolvable schema products (A6). 4) Constr indices assume unstableMakeIsData preserves declaration order; no compiler run per work order.

## karda

- No redeemer carrier (KRD-15(4)/(6)): PlaceBid/RevealBid/Payout dispatch and the redeemer-carried SealedBid/RevealedBid payloads have no representation; one redeemer-blind body serves all inputs.
- Fail-closed posture (KRD-17(b)): the policy returns 0b and admits nothing; net acceptance relation strictly stronger than the source — it accepts nothing the source accepts and nothing it rejects.
- Contradicting parameter-relative fences unexpressible: PlaceBid before apEndTime-1 (:180) vs reveals inside/before (:192,:217) vs Payout from apPayoutTime (:203,:229); upper-bound views unsanctioned (KRD-15(5)/(6)); the Interval.from fence would spell >= over tx[`validity;`from] (KRD-16) but has no datum carrier.
- Sealed-bid core unspellable: sha2_256 over the sign-prefixed little-endian packing (packInteger/hashInteger :146-154), the reveal equality (:191,:216) and one-bid-per-bidder guard (:179) — hashing has no sanctioned locked spelling and both operands (redeemer value, datum list) are carrierless.
- Output/value obligations unspellable (KRD-15(5)): lock-the-bid (:197), owner asset payout (:204), outbid refund (:219), value relock (:223), final payout legs (:230-231).
- Validator parameters dropped as a recorded gap (KRD-19(3)): AuctionParams (apOwner Address, apAsset Value, apEndTime, apPayoutTime) not relocated into the datum — relocation would reshape the source datum and buy no enforceable check; no identity-literal alternative exists (KRD-12). — R4-P2 sharpening (2026-10-13, lane R4P2K): the compile-time parameter channel now exists (KRD-29, R4-P1: a `params:` declaration valued from the deployment sidecar; the applied instance is the only deployable artifact; SUB-PARAM-1); this bullet's identity-valued members remain unsanctioned in source AND sidecar (KRD-12; SUB-PARAM-1; FAM-2 unchanged), its non-integer Data members await a parameter-consuming form (the channel reads integer bounds through unIData), and any integer-valued member is now declarable. The recorded decision stands as history (goal §0.7); no artifact byte changes.
- Datum module disposition: AuctionStateV1.AuctionState is constrType tag 0 with one field; the source's three-constructor sum has no single-tag constrType spelling (module owns the tag distinction and the list-of-(hash,address) element), and spends now require a Just datum where the state machine always carried one anyway (KRD-15(3) boundary unchanged).
- Off-chain machinery not translated: startAuction, bid/reveal/payout endpoints, SecretArgument/escape_sha2_256 secret sealing, seller/bidder contracts (:66,:157-158,:283-310) — Contract-monad host code with no on-chain representation.
- Source's brute-force disclaimer (:53-64) preserved as artifact comment only; it is a source note, not a policy leg.
- Syntax route not run (prohibited by the ask); locked-form conformance rests on the fixture/authority forms cited, verification deferred to the controller's wave integration gate.

Lane uncertainties for the reviewer: (1) The AuctionStateV1 field choice — single `sealedBids` mirroring the initial Ongoing [] payload (:127-128) — is a disposition call following the CU-135/CU-123 sibling pattern; no artifact attests a fieldless constrType, so an empty record was avoided as unattested form; a reviewer may prefer a different minimal carrier. (2) The reveal-vs-payout fences overlap only at the single closed range [apPayoutTime, apPayoutTime]; the artifact states this and the fail-closed posture does not depend on the edge (no state check is verifiable even there). (3) Syntax route NOT run — the ask prohibits running parsers/compilers; verification is the controller's, per A6 accepted-pending-route (the style guide's verification note records the route rejects locked forms at this base commit). (4) The unit directory also holds sibling-lane .pascard/.abas artifacts; I wrote only the .karda.

## pascard

- AuctionState sum (Ongoing [SealedBid] / AwaitingPayout / Finished, SealedBidAuction.hs:117-121) flattened to one record - no variant datums on this surface (PAS-15(3)); state discrimination unrepresentable.
- [SealedBid] hash+bidder state list (:93-97) unrepresentable - no list field types (PAS-15(9)).
- Sealed-bid hash sha2_256(packInteger n) with sign byte (:142-154) unrepresentable - no byte-string datum field or hash-of-integer construct (PAS-04/PAS-13).
- PlaceBid branch is bare accept (documented fail-open, PAS-19(c), CU-005 Bid precedent).
- Per-bidder uniqueness (:179) dropped - list membership/distinctness inexpressible (PAS-15(6)).
- Bid-window upper fence lessThan (apEndTime - 1) (:180) dropped - no upper-bound Validity predicate evidenced (PAS-10); the +-1 arithmetic unevidenced (PAS-15(11)).
- Reveal sealed-hash membership (:191,:216) dropped - requires the redeemer-revealed integer, which has no payload binding on this surface (PAS-13).
- Re-reveal gate revealed > highest (:214-215) dropped - strict > unevidenced (PAS-15(11)) plus the PAS-13 payload gap.
- RevealBid StartsAtOrAfter(end_time) over-requires the AwaitingPayout re-reveal arm whose source range lessThan (1 + apPayoutTime) (:217) is upper-bounded only - flattening deviation, fail-closed there.
- Re-reveal payback (:219) weakened from exact payment to ValuePaidToAtLeast on old-state datum fields; vacuous on a first reveal under the 0/owner sentinel (no if/else, PAS-15(5)).
- Reveal lovelace relocks into the state value (:197,:223) dropped - value arithmetic/relock inexpressible (PAS-15(12)).
- Re-reveal upper fence lessThan (1 + apPayoutTime) (:217) dropped (PAS-10).
- apAsset (Value, :83) unrepresentable (PAS-15(12)) - dropped from the datum; the owner asset payout (:204) and winner asset payout (:231) legs fail open.
- Payout owner payment (:230) weakened exact-to-AtLeast; vacuous on the no-reveal payout under the 0 sentinel.
- State-machine continuing-output datum/value relock and state-UTxO authentication (mkValidator :250-252; no thread token, :245) inexpressible - the flat datum ABI is advisory; no branch verifies a transition against the recorded sealed-bid list.
- Source Addresses (apOwner :82, sealedBidBidder :96, revealedBidBidder :109) mapped to PaymentKeyHash - recorded nominal coarsening (CU-012 precedent).
- POSIXTime -> Integer (:84-85) per PAS-15(10).
- AuctionParams relocate from compile-time validator parameters to datum fields (PAS-21(3)) - instance/trust-model change.
- Off-chain endpoints/SecretArgument client (:66-77, :283-310) and the brute-force/salt disclaimer (:53-64) out of scope - no host-language code (A7).
- Net acceptance relation vs source: strictly weaker on every branch (dropped legs fail-open, payments exact-to-AtLeast, relock absent), except RevealBid's lower fence, which over-requires the re-reveal arm (fail-closed there).

Lane uncertainties for the reviewer: Posture choice: I kept the re-reveal payback as a flattened AtLeast guard (CU-135 Bid precedent) rather than dropping it; a reviewer could prefer dropping it since it is vacuous on first reveals and the datum ABI is advisory. Inclusive spelling (StartsAtOrAfter) follows plutus Interval.interval/from closed bounds under PAS-16. The initial-state sentinel (highest_bid=0, highest_bidder=owner) is the CU-135-inherited convention, not source-derived (the source uses sum-type states, no sentinels). The source's own hashing asymmetry (escape_sha2_256 :156-158 vs sha2_256 :152-154) was observed but not resolved - the membership check is a gap either way. Parse gate NOT run: the ask forbids lanes running parsers; shell 1 is the accepted route-register shape (CU-005:37-46, CU-135:46-54).
- Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: StartsAtOrAfter(end_time), StartsAtOrAfter(payout_time); 3-arm constr dispatch. Verdict battery pairs-4.json CU-149 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 21 contexts.

## r31 (lane 94 r31, B5)
- Class: RECORDED-GAP (CLOG-E3013 refusal at :268 stands), rows=0.
- Re-verified on the locked compiler (agent-verify-w1w3 7-row table): seal needs int packing, bid-list membership, upper-bound time math, exact-amount outputs — all unspellable.
