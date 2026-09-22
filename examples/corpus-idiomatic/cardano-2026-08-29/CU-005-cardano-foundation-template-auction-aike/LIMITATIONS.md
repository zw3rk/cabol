# LIMITATIONS — CU-005-cardano-foundation-template-auction-aike

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- Minting arm (auction START, auction.ak:43-83) not representable: non-spending purposes are unsanctioned (ABA-20 row 1); all its guards (single script output, inline datum, seller sign, no-bidder, bid >= 0, valid_before expiration, asset present) dropped with the arm.
- BID branch fails closed (REJECT): its guards need output iteration, continuing-output datum comparison, value/policy inspection, lovelace accounting, validity upper bound — none expressible (ABA-13, ABA-08, ABA-20).
- valid_before(validity_range, expiration) checks (mint and BID arms) unexpressible: no validity upper-bound spelling on the locked surface (ABA-20 full-interval row).
- Settle output checks unexpressible: asset-to-winner, exactly-one asset output, no continuing auction output, seller paid >= highest_bid, seller output existence — all need output scanning (gap).
- No-bidder sentinel test (highest_bidder == "", auction.ak:75,146,203) unexpressible: no sanctioned bytestring-literal spelling (FAM-2 open decision); replaced by unconditional REQUIRE AuctionState.Seller IN Ctx.Signers — strengthens with-bidder settle (source requires no signature there, auction.ak:396) while preserving the no-bid seller-signature case (auction.ak:214).
- Source constructor END renamed Settle: END is a case-insensitive structural keyword (END VALIDATOR/END SELECT), so CASE END would collide; BID/WITHDRAW renamed Bid/Withdraw to the fixture's PascalCase label shape.
- USES AuctionDatumV1 schema module does not exist as a resolvable product at campaign base 2c2700dcc (A6 accepted-pending-route situation, same as the fixture's own VestingDatumV1).
- CASE ELSE REJECT "unsupported redeemer" added defensively per LD-A4 totality; no source behavior maps to it.
- In-source Aiken test blocks (should_init_auction, should_accept_higher_bid, should_settle_auction, auction.ak:253-406) are host-side tests, not on-chain policy, and are not translated.
- Strict-after comparison uses '>'; only '>=' is literally attested on the locked surface (fixture:11, LD-A4), though valid_after semantics require strictness.

Lane uncertainties for the reviewer: (1) Strict '>' comparison: only '>=' appears verbatim in fixture/authority; '>' chosen because valid_after is strict (Aiken valid_before/after comments, auction.ak:77,208) and LD-A3 sanctions ordinary typed BASIC expressions. (2) USES AuctionDatumV1 mirrors the fixture's VestingDatumV1 pattern; no schema products resolve at campaign base (route rejects even the locked fixture), so field typings (Expiration PosixTime, Seller PaymentKeyHash) exist only in the future schema. (3) CASE labels assume bare constructor-label matching per LD-A4's Claim/Refund. (4) CASE ELSE added defensively; Aiken's when is statically exhaustive so it is unreachable for well-typed redeemers. (5) Parse gate not run by this lane (L-4; controller verifies).

## cabol

- Mint (START) purpose not hostable: locked LINKAGE declares one ScriptInfo constructor (LD-C3, TAG 1), so minting invocations reject at boundary decode; START's checks (exactly one script output, seller signature, highest_bidder == "", highest_bid >= 0, valid_before expiration, asset present in value) are not restated.
- BID's continuing-output checks inexpressible (output/value introspection, CBL-25): new_bid > highest_bid, new-bidder signature, seller/asset_policy/asset_name/expiration invariance, asset membership on both sides, exact refund of highest_bid to the outbid bidder, lovelace non-decreasing — only the expiration fence remains.
- END's payout checks inexpressible: exactly one asset-bearing output, no continuing auction output, lot to winner (or seller when unsold), seller payment >= highest_bid, seller signature when unsold — only the shared valid_after fence remains.
- END's unsold branch gate (highest_bidder == "") inexpressible: no empty-bytes comparison construct exists, so the two source sub-branches collapse to their common fence.
- HIGHEST-BIDDER and ASSET-NAME declared opaque USAGE DATA: no variable-length byte-string PIC on the locked surface; typed forms would reject source-valid datums (empty sentinel; token names over any fixed width).
- SELLER/ASSET-POLICY typed at fixed 28 bytes (PAYMENT-KEY-HASH / BYTE-STRING): marginally stricter than Aiken's length-untyped ByteArray decode for malformed-length values.
- VALIDATE TIME-RANGE … IS BEFORE used for Aiken valid_before: grammar-attested but not fixture-attested on the locked surface (LOCK exercises only IS AT OR AFTER).
- Nullary WHEN CONSTR n () bind form sanctioned by repo test fixtures only, not the canonical FC set or LOCK.
- Header purpose states the source's dual minting+spending while the artifact implements the spending boundary only; MINTING-POLICY-OF deliberately not declared to avoid contradicting TAG 1.
- Source imports non-vendored sidan-lab/vodka and mocktail helpers (key_signed, valid_after/valid_before, mocks) per the W0 row note; their semantics were read inline from auction.ak and the vendor sources were not consulted.
- A5/A6 parse evidence not produced: the ask forbids running the parser or any compiler; locked-surface forms are expected to be rejected by the pre-lock route (HARNESS.md) — controller verifies; accepted-pending-route applies.

Lane uncertainties for the reviewer: 1) VALIDATE TIME-RANGE … IS BEFORE is grammar-attested (docs/CABOL - Formal Grammar Specification.md §5) but exercised by no locked fixture or canonical example; I read it as 'interval ends before operand' to match Aiken valid_before (upper_bound < expiration); strict IS AFTER ≈ valid_after (FC01:41, FC06:56 attested). 2) Nullary redeemer arms WHEN CONSTR n () come from test/contracts Blaster fixtures (blaster_redeemer_tag_accepts_theorem_test.cabol:24, blaster_redeemer_field_tag_accepts_theorem_test.cabol:29), not the FC set/LOCK. 3) EVALUATE MATCHING on the untyped REDEEMER position follows CBL-15 plus that fixture; no canonical FC example dispatches a redeemer. 4) I assume opaque USAGE DATA datum children decode any Data without byte-length checks (LOCK:23 REDEEMER pattern).

## cardalog

- Mint (START) validator leg untranslated: no minting-purpose constructor is attested in the locked head schema (only spending_script/2, fixture:14); purpose kept minting in header, never swapped (A9).
- Mint-leg policy checks untranslated with it: exactly-one output to script, InlineDatum, seller signed, highest_bidder == "", highest_bid >= 0, valid_before, auction asset present in value (auction.ak:47-82).
- BID: continuing-output == 1 and new-datum extraction unexpressible (no output-enumeration or output-datum relation attested); new_bid > highest_bid, new-bidder signature, and seller/asset/expiration-unchanged checks untranslated.
- BID: previous-bidder refund existence check (output to from_verification_key(highest_bidder) with lovelace == highest_bid, auction.ak:145-157) unexpressible (no tx_output/lovelace_of relation on locked surface).
- BID: asset presence in input/output values and lovelace non-decreasing check (auction.ak:131-141,172) unexpressible (no value-policy relation).
- BID: valid_before(validity_range, expiration) (auction.ak:80,160) unexpressible - no validity upper-bound relation attested; tx_validity_start covers the lower bound only (CLG-07).
- END has-bid branch: sentinel disequality unexpressible (no negation, CLG-15), so the clause is selected by the END tag alone and also admits no-bid settlements lacking the seller signature - documented weakening vs source.
- END: item-to-winner routing, seller-output existence, seller payment >= highest_bid, single-asset-output, and no-continuing-output checks (auction.ak:184-238) unexpressible (output-shape gaps).
- Redeemer dispatch uses the pre-lock tx_redeemer_constr tag idiom (CLG-08/09, FC05/FC06) - pending-route, not fixture-attested on the locked surface.
- Strict `>` comparison and empty-sentinel unification `= ""` are judged ordinary-Prolog forms, not literally attested in any canonical source.
- LD-D3 directive declarations used for local relations (authority-sanctioned supplemental; no canonical .clog uses them, CLG-12); `integer` type atom taken from pre-lock vocabulary.
- auction_datum_v1 datum module + auction_datum/6 constructor follow the fixture:3 per-contract import pattern; product schema library not resolvable at base commit (CLG-15 last row).
- Whole artifact is accepted-pending-route (A6): current cardalog route rejects locked-surface forms (CLOG-LC2-E-PARSE, HARNESS.md baseline); parse gate not run by lane per L-4 - controller verifies.
- Source test section (3 Aiken test blocks, auction.ak:250-406) untranslated - tests are outside the artifact scope.

Lane uncertainties for the reviewer: Judged forms needing reviewer eyes: (1) strict comparison `From > Expiration` - `>` is not literally attested (fixture `>=` fixture:20, FC03 `<=`); judged in-surface arithmetic; pre-lock tx_validity_strict_after deliberately not used (CLG-07 restricts locked surface to tx_validity_start). (2) `HighestBidder = ""` - unification `=/2` is presupposed by LD-D4's wrong-example discussion; empty-string literal unattested. (3) tx_redeemer_constr dispatch is pre-lock attested only, composed here with the locked skeleton; ambient m8-style mode. (4) LD-D3 directive block and `integer` type atom: authority-sanctioned, canonical-unattested. (5) auction_datum_v1/auction_datum/6 follow the fixture:3 import pattern; product schema library unresolvable at base commit. Whole artifact is an A6 accepted-pending-route candidate; parse gate not run by lane (L-4, controller verifies).

## karda

- Mint purpose (START: one script output, seller signed, highest_bid >= 0, expiration in future via upper bound, auction asset present) untranslated: the locked surface sanctions exactly one purpose combinator, spendingValidator; no minting combinator exists (KRD-15 item 2); header purpose preserves spending/minting.
- Redeemer dispatch (when redeemer is BID/WITHDRAW/END) untranslated: the locked policy ABI is [tx;datum] with no redeemer argument and no in-policy constructor dispatch (KRD-15 item 4); the FC06 per-decision-path artifact idiom is unavailable under the one-file interlock I-6.
- Seller signature applied unconditionally: the source requires it only on the no-bid reclaim path while the with-bids settlement requires no signature - deliberate documented narrowing of the with-bids path, not a silent drop.
- BID guards untranslated: valid_before needs an upper-bound validity view (only the lower-bound view tx[`validity;`from] is documented), and new-bid>highest_bid, new-bidder signature, and seller/asset/expiration unchanged all read the continuing output's datum - no locked-surface access.
- END traversal guards untranslated: no continuing output, exactly one asset output, item to winner/seller (from_verification_key addresses), seller payment >= highest_bid - outputs/policies/lovelace_of traversal has no locked-surface form (KRD-15 item 5).
- Previous-bidder refund check (BID) untranslated: needs output traversal plus lovelace_of.
- Empty-bytes sentinel highest_bidder == "" inexpressible: no frozen byte-string literal spelling under the locked surface (KRD-12, KRD-15 item 1) and no cross-type comparison to PubKeyHash.
- AuctionDatumV1 datum module absent from the product library; artifact imports it per the locked KRD-14 convention (as the fixture imports VestingDatumV1); creating the module is library-layer work outside this one-file lane.
- Source's non-vendored sidan-lab cocktail/vodka helpers (key_signed, valid_after, valid_before) and mocktail test mocks are declared deps, not vendored; expressible checks restated with locked-surface forms, the rest recorded above.
- Source's inline Aiken tests (should_init_auction, should_accept_higher_bid, should_settle_auction) are test-layer code with no locked-surface karda test form; untranslated.
- Artifact's reduced guard set accepts post-expiration spends that violate END's traversal guards and rejects seller-unsigned with-bids settlements the source accepts; WITHDRAW's always-fail is not expressible without dispatch.

Lane uncertainties for the reviewer: AuctionDatumV1 does not exist in the product library; I followed the fixture's import convention (fixture imports VestingDatumV1). The controller must own the module (seller, highest_bidder: PubKeyHash; highest_bid: Int; expiration: POSIXTime; asset_policy, asset_name: ByteArray) or re-pin the import name. Boundary: for an open lower bound t the locked view's documented t+1 normalization accepts t==expiration where the source's raw-bound > rejects; closed bounds match exactly. Reviewer may prefer dropping the seller-signature guard (it narrows the with-bids settlement, which needs no signature in the source); kept as the spend handler's only expressible authorization, path-coherent with the no-bid reclaim. Parse gate not run (L-4; lanes do not run builds/parsers; expect A6 accepted-pending-route per HARNESS.md baseline evidence).

## pascard

- Minting START branch untranslated: source is dual-purpose (mint+spend, auction.ak:43-83); the locked surface admits one purpose per single-file program and this lane is one file, so all START conditions (exactly one script output, seller signed, empty highest_bidder, bid >= 0, expiration in the future, auction asset present) are unmapped
- BID branch is guard-free (accepts any Bid redeemer): every BID condition needs the continuing output's datum, which the surface cannot address (no output scan or FindOutput-style lookup, PAS-15(6)/(8)) — strict raise, new-bidder signature, and seller/asset/expiration preservation all unmapped; fail-open, flagged in header
- BID validity upper bound (valid_before: range upper bound < expiration, auction.ak:77,80) unexpressible: only lower-bound checks StartsAtOrAfter/StartsAfter are evidenced (PAS-10)
- BID conditional refund of the previous bidder (auction.ak:145-157) unexpressible: requires if/then/else (PAS-15(5)); ValuePaidToAtLeast exists but the source uses exact lovelace equality applied only for non-sentinel highest_bidder
- BID asset-presence in input/output values and non-decreasing lovelace (auction.ak:131-141,172) unmapped: no value or lovelace operations on the surface (PAS-15(12))
- WITHDRAW branch is guard-free though the source is unconditional fail (auction.ak:179): the surface has no reject/fail statement (PAS-07, PAS-15(4)); omission of the constructor would shift wire positions and cross-bind Bid to the End policy, so the branch was kept with the inversion flagged in header — fail-open
- END seller-signature flattening: source requires it only for no-bid settlement (auction.ak:214); the artifact requires it for all settlements (fail-closed tightening)
- END seller-payment flattening: source requires seller paid >= highest_bid only for won-auction settlement (auction.ak:227-228); the artifact requires it always (fail-closed tightening)
- END unexpressible checks: item NFT output addressed to winner or seller (auction.ak:204-205,225-226), exactly one asset-bearing output (auction.ak:201), and no continuing output at the script address (auction.ak:200) — output scans/iteration absent (PAS-15(6)/(8))
- Datum fields asset_policy and asset_name (ByteArray) omitted from the record: only PaymentKeyHash and Integer field types are evidenced (PAS-15(10)); the empty-highest_bidder sentinel convention is therefore also unenforceable
- Source's three Aiken test blocks (auction.ak:253-406) not carried: no test form exists in either sanctioned pascard register
- Source's non-vendored cocktail/vodka helper imports (key_signed, valid_after, valid_before; sidan-lab/vodka-derived per the units.jsonl row note) have no pascard counterpart; their semantics were read from the source's own comments
- Source's else(_) -> fail rejection of other script purposes (auction.ak:245-247) is only implicit here: a single-purpose spending program never runs at other purposes on this surface

Lane uncertainties for the reviewer: Header `purpose: spending` chosen because units.jsonl CC-0005 pins no single purpose ('on-chain spending+minting'); if the registry intends minting, the token needs controller correction. Clause order program/plutus v3/purpose/params/type follows the locked fixture and FC05; FC07 orders type before params — the parse gate must confirm my ordering. Guard-free `begin accept end` branch bodies have no route-register precedent (all FC branches carry >=1 require); legality must be confirmed at the gate. Positional Constr 0/1/2 encoding for (Bid, Withdraw, End) is asserted from Pascal enum positionality (Phase 8: 'positional field order remains meaningful'), not verified. Parse gate NOT run — lane law L-4 and the ask forbid lanes running parsers; the controller verifies. Artifact sha256: 05392df95f0a6235e0dffc5fe5e82214b00d366fddbb376c05dda519854ccd00.
