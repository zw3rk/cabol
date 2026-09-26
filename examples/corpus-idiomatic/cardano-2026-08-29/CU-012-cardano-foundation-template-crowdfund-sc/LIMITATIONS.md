# LIMITATIONS — CU-012-cardano-foundation-template-crowdfund-sc

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- Mint purpose of CrowdfundingValidator (campaign-NFT create/burn, Crowdfunding.scala:674-684, :686-766, :768-776) not rendered — only SPENDING CONTEXT is sanctioned (ABA-20); recorded purpose gap.
- DonationMintingPolicy script (:144-245), the campaign-parameterized donation-token mint/burn policy, not rendered — same non-spending purpose gap (ABA-20).
- Redeemer payload fields (amount, campaignInputIdx, campaignOutputIdx, donationOutputIdx, recipientOutputIdx, donationInputIndices, reclaimerOutputIndices, and Create's goal/recipient/deadline) unreadable beyond constructor selection (ABA-20).
- All input/output/value/mint/address legs dropped (ABA-08 sanctions only Signers/ValidityStart/Datum): outRef self-guards :263-264/:291-294/:330-333, campaign-NFT presence :612-618, continuation-datum equality :385-399/:490-505/:589-605, donation output :402-431, recipient payout :470-478, per-donor refunds :551-578, burns :481/:581/:652-672.
- Iteration gaps (ABA-13): requireStrictlyAscending :625-632, requireDistinct :640-645, lovelace fold :464-467, donation/reclaimer zip fold :551-578.
- Donation time fence isEntirelyBefore (:376-379, also inside both mint surfaces) reads the validity upper bound (pinned copy v1 Contexts.scala:264-270) — no surface spelling; full-interval access remains a gap.
- Datum arithmetic (totalSum+amount :392, withdrawn+total :484/:584) unattested on this surface — dropped; needed only inside already-dropped legs.
- Recipient field type coarsened: the source datum declares Recipient PubKeyHash (:36); the artifact's schema note and signer leg spell PaymentKeyHash, the surface's signer type (Ctx.Signers is LIST OF PaymentKeyHash, LD-A3) — nominal coarsening per the CU-008 sibling precedent, disclosed in the artifact header schema note (review N-1, W2-r1).
- Donation-UTxO validator runs reject at the DIM where the source accepts membership-holding runs (:317-322, :356-361) — instance/trust deviation disclosed in the artifact comments; net relation unchanged.
- Net acceptance relation: the artifact accepts no spends — strictly stronger than the source; the spelled Withdraw/Reclaim legs still end in fail-closed REJECT (ABA-22 rung b) because neither pair bounds a payout.

Lane uncertainties for the reviewer: 1. Field-vs-field compare (TotalSum >= Goal) judged expressible from the fixture's typed-expression REQUIRE (ABA-14/ABA-21 spell >=/> against datum fields); no sibling spells a field-vs-field compare, so the reviewer may want to confirm. No arithmetic (+) is used anywhere. 2. The DIM decodes CampaignDatum although Withdraw/Reclaim also run on donation UTxOs holding DonationDatum; the source accepts those runs (membership-only, :317-322/:356-361) while the artifact rejects them at the decode — subsumed by the strictly-stronger relation but a reviewer-visible posture call (CU-006/CU-008 had no analog). 3. USES CampaignDatumV1 is a stand-in; no schema products resolve at the campaign base. 4. Parse route not run — the lane ask forbids running parsers; the controller verifies, so the artifact is accepted-pending-route pending A5/A6.

## cabol

- Whole minting surface outside the boundary: CrowdfundingValidator.mint (campaign-NFT Create flow 686-766, incl. blake2b_256 campaign id over the serialized first input ref 713-716, one-NFT and one-token-type censuses, initial-datum checks; burn arm 768-776) and the parameterized DonationMintingPolicy (144-245) reject at the TAG 1 boundary (LD-C3; CBL-26; CU-008 precedent) — no campaign creation, donation mint or burn exists under this artifact alone.
- DONATE fails closed (CBL-28(b), CU-040 DEPOSIT shape): the continuing campaign output datum equality (385-399, whole-record equality over six fields incl. totalSum+amount), donation-output address/lovelace/token/DonationDatum legs (402-431) and the input-index-to-ownRef match (264) are inexpressible (per-index probes take compile-time literal indices, transform.ml 2610/2645; no whole-record equality); the arm spells the time fence, amount>0 and mint==1 diagnostics, then rejects every Donate.
- WITHDRAW gapped legs (CBL-25/CBL-26): strictly-ascending donationInputIndices guard (461), per-input lovelace fold (464-467), exact donation-token burn count (652-672), recipient payout output address/amount (470-477), campaign-NFT presence (304, 612-618) and the withdrawn-field continuation (484-505); the arm accepts exactly the after-deadline + goal-reached + recipient-signature conjunction.
- RECLAIM fails closed (CBL-28(b); CU-011 RECLAIM posture): the source has no signer gate — its anti-theft property lives in the per-donation donor-lookup/exact-lovelace fold (551-578, V009), the list length/distinctness guards (544-548), burn count and continuation legs (584-605), all inexpressible; the arm spells the after-deadline and goal-not-reached diagnostics, then rejects every Reclaim.
- Donation-instance spends (source 317-322, 356-361: accept iff the spent input is listed in donationInputIndices) fail closed: the 2-field DonationDatum rejects the six-field campaign decode at the boundary, and the membership test is a list traversal (CBL-25); donation UTxOs are therefore immovable under this artifact (net-relation consequence stated in the banner).
- Mint-exclusivity flatten/length censuses (207-213, 725-731) and the campaign-id NFT quantityOf leg (719-722) are minting-surface constructs, untranslated as part of the minting gap (no mint enumeration probe exists either).
- CREATE redeemer binds (CR-GOAL, CR-RECIPIENT, CR-DEADLINE) are arity-parity only; the spend arm rejects before consulting them, exactly as the source does (363-364).

Lane uncertainties for the reviewer: I did not run the parser or compiler (lane rule; controller verifies) — locked-surface forms are expected pending-route per the style guide's A6 caveat. (1) List-typed redeemer fields (donationInputIndices etc.) are bound as opaque USAGE DATA leaves; CU-017 attests USAGE DATA binds, but whether the checker wants OCCURS DYNAMIC groups for list fields is unverified. (2) The donation-instance fail-closed posture is load-bearing on the checked decode rejecting a 2-field DonationDatum against the 6-field CAMPAIGN-DATUM (Phase 8: extra/wrong-type shapes reject) — not executable here. (3) CALL "value-of-mint-asset" with bare LINKAGE field operand DONATION-POLICY mirrors CU-040's bare OWNER-PKH; not executed. (4) CR-DEADLINE binds a POSIX-time Data into a PIC S9(18) COMP-5 target (CBL-22 scalar convention); unused parity bind. (5) purpose token spending+minting follows CU-008; reviewer should confirm it against the controller's unit reconciliation with the sibling Aiken row (CU-011, purpose spending).

## cardalog

- Minting purpose of CrowdfundingValidator (campaign-NFT Create, source lines 674-684, 686-766; burn arm 768-776) uncovered: locked head attests spending_script/2 only; no minting_script invented (CLG-15; CU-006 posture).
- DonationMintingPolicy script (source lines 143-245) entirely uncovered: second script + minting purpose; one module per file (CLG-02).
- DonationMintingPolicy's campaignId parameter has no call site; no deployment fact fabricated (CLG-19.3, CU-025 treatment).
- blake2b_256(serialiseData(firstInput.outRef)) campaign-id derivation inexpressible (no hash builtin relation; CLG-15).
- Redeemer payloads (amount, three O(1) indices, donationInputIndices/reclaimerOutputIndices lists) unreachable - tag-only dispatch (CLG-15 redeemer-payload gap).
- Donate leg fail-closed (CLG-17b): continuing-output, donation-output, mint, DonationDatum and upper-bound-clock checks all inexpressible; a tag-only clause would let anyone drain the campaign pot.
- Reclaim leg fail-closed (CLG-17b): clock+goal expressible but authority (token custody) and destination checks inexpressible; a clause would authorize unverified pot drains by any party.
- Withdraw leg strictly wider: dropped input/ref equality (line 294), NFT presence (303, 607-618), ascending-index guard (460, 620-632), donation-lovelace sum (463-467), recipient-output routing (469-478), burn verification (480, 647-672), partial-withdrawal datum rebuild + NFT preservation (483-505).
- Donation-input else-branches of Withdraw/Reclaim (source lines 317-322, 356-361) always reject: payload-list membership inexpressible and spent DonationDatum fails the six-field head (recorded tightening).
- Donate's isEntirelyBefore(deadline) upper-bound clock inexpressible (no upper-bound relation; CU-006 Bid gap) - moot within the fail-closed leg.
- Source inline error-string constants have no message channel; every rejection is ordinary clause failure (LD-D1).
- Schema modules cardano_plutus_v3/crowdfunding_datum_v1 are not yet resolvable products and today's check route rejects locked forms - accepted-pending-route (A6); compile/plan verification not run by this lane, controller owns it.
- tx_redeemer_constr/1 and tx_validity_strict_after/1 are pre-lock attested, pending-route forms (CLG-08/09, CLG-16).
- LD-D3 Prolog-shaped directive forms are authority-sanctioned supplemental, not fixture-attested (CLG-12).
- Net acceptance relation (CLG-17): neither weaker nor stronger than the source - Withdraw campaign branch strictly wider; Donate, Reclaim, Create-on-spend, donation-input else-branches, and both minting purposes strictly narrower.

Lane uncertainties for the reviewer: 1. Scalus grounding: the corpus-vendored scalus Contexts.scala (ea3f939bdc3b) is Scalus 1.1.0 while the templates pin 0.18.2 (crowdfund/fullstack/scalus/build.sbt:6); the strict mapping rests primarily on the r1/r2-accepted CU-006/CU-040 precedent plus the unit driver's deadline+1000ms scheduling (CrowdfundingEmulatorTest.scala:462), with the vendored definition as corroboration. 2. TotalSum >= Goal compares two head-bound datum fields; no canonical artifact shows that exact shape (precedents compare a relation-bound var against a head-bound var) - judged within CLG-07's both-sides-ground law; reviewer attention invited. 3. Module/entry/datum-module names are lane choices per CLG-02/CLG-14; controller reconciles. 4. Checks not run by this lane: no compiler/parser invocation (forbidden here); locked forms are accepted-pending-route per A6 regardless.

## karda

- No minting combinator on the locked surface (KRD-15(2)): the campaign-NFT mint (Crowdfunding.scala:674-766) and the donation-token mint/burn policy (:153-244) are unrendered; obligations kept as contract prose, no minting entry exported (CU-084/CU-201 disposition).
- No redeemer reaches the locked policy (KRD-15(4)): the Action dispatch Donate/Withdraw/Reclaim/Create is inexpressible; one body serves all three spending paths and only the Withdraw settlement guards are stated (:443-458).
- isEntirelyBefore(deadline) fences (Donate :376-379, donation mint :195-198, create :703-706) need an upper-bound interval view with no sanctioned spelling; the Donate path is therefore unstated and the before-fences survive only as contract prose.
- Input/output/value traversals dropped (KRD-15(5)): donation-UTxO lovelace sums (:464-467), recipient/donor payout address and exact-value checks (:470-478, :551-578), campaign/donation datum-update equality (:391-399, :495-503, :595-603), donation-UTxO creation (:402-431), campaign-NFT presence (:612-618).
- Mint/burn inspection dropped (KRD-15(6)): token quantity and one-token-type checks (:201-213, :652-672), burn-only rules (:768-776), and the blake2b_256(serialiseData(first-input outref)) campaign id (:709-716).
- Redeemer-carried lists (donationInputIndices strictly-ascending :461, reclaimerOutputIndices length/distinct :544-548) are redeemer data this surface never sees; dropped.
- Identity-literal gap (KRD-15(1)/KRD-12): the campaign-id blake2b hash and policy-id bytes have no frozen literal spelling on the locked surface.
- Datum module owns unattested spellings (CU-019/CU-144 convention): arbitrary-precision integers (totalSum, goal, withdrawn) and a 28-byte policy-id byte vector (donationPolicyId); only PubKeyHash and POSIXTime are attested.
- DonationDatum (:60-64) has no locked statement; donation-UTxO spends reject on the required-Just CampaignDatum decode (KRD-15(3)) - stronger than source on that class.
- Net acceptance relation: neither weaker nor stronger than the source (stronger: source-accepted Donate, Reclaim, and donation-UTxO spends reject here; weaker: a passing spend is admitted regardless of payouts, burns, mint, or continuing datum - full statement in the artifact header).
- Not run: dune exec karda -- check (builds/parsers prohibited for this lane); artifact is accepted-pending-route per A6, pending controller integration-gate re-parse and the queued senior review.

Lane uncertainties for the reviewer: purpose token spelled 'spending/minting' per the CU-008 sibling precedent for a Scalus object carrying both spend and mint handlers; the source additionally declares a second minting policy object. Withdraw-arm selection follows the CU-008/CU-011 wave convention (settlement arm with expressible signer+time legs); no sibling language has landed for CU-012 yet, so KRD-18 row-subject reconciliation is the controller's. The strict > pin for Scalus isEntirelyAfter is taken from CU-008's adjudicated reading of the same helper at the same source commit; I did not independently read Scalus Interval sources. The datum-datum goal guard is new relative to both siblings (plain comparison of two datum fields) — reviewer to confirm. dune exec karda -- check was NOT run (prohibited for this lane); artifact is accepted-pending-route per A6, controller re-verifies at the integration gate.

## pascard

- Create-as-spend branch accepts; source unconditionally fails it (:363-364) — no reject statement on surface (PAS-15(4)); recorded deviation, CU-006 Start precedent
- Donate branch is fail-open bare accept: all source legs (:376-431) inexpressible — upper time fence, redeemer amount, output-index datum equality, lovelace, mint quantity, token placement, DonationDatum
- isEntirelyBefore before-deadline fence (:377) unexpressible — no upper-bound validity helper evidenced (PAS-10; only StartsAfter/StartsAtOrAfter lower-bound forms)
- Reclaim goal-not-reached gate totalSum<goal (:524) dropped — < not evidenced, only >= (PAS-15(11))
- Withdraw dropped legs: strictly-ascending index check (:461), donation-input lovelace fold (:464-467), recipient payout >= computed sum (:470-478), token-burn check (:481), continuing-output datum/NFT preservation (:484-505) and the Reclaim continuation NFT check (:605), plus the input-side campaign-NFT presence guards (:304, :343; helper :612-618)
- Mint-quantity legs not approximated with MintsExactlyOne() — would silently tighten beyond source (forbids source-legal co-minting under other policies)
- CampaignDatum.donationPolicyId (source PolicyId, Crowdfunding.scala:33-40) kept as PaymentKeyHash — nominal byte-hash coarsening (a PolicyId is a 28-byte script hash; no byte-string field type beyond the evidenced hash types, PAS-04); never dereferenced; preserves source field order and the Constr-0 arity 6 the real campaign datum carries (create path writes all six, :752-759) (CU-040 field-position precedent; W2 r1 review correction — was omitted pre-review)
- PosixTime -> Integer (PAS-15(10)); Scalus PubKeyHash -> PaymentKeyHash nominal coarsening (CU-008 precedent)
- Inline-OutputDatum requirement (:184-186) absorbed into typed Datum binding; inline-vs-hashed distinction inexpressible (CU-040 record)
- require(<msg>) error strings dropped — failed require aborts silently, no reject channel (PAS-07)
- Campaign-NFT mint entry (:674-776) unmapped — separate purpose; one program per file (PAS-01) and one artifact per lane
- DonationMintingPolicy script (:143-245) unmapped — same scope; campaign-id script parameter has no surface form (PAS-21)
- blake2b_256 campaign-id derivation (:714) unexpressible — hash family not evidenced (PAS-13)
- Redeemer payload fields (amount, indices, Create's goal/recipient/deadline) unreadable — operands only via predicate checks (PAS-13)
- Off-chain Contract/blueprint scaffolding (:784-817) not translated — no host-language code (A7)
- Donation-UTxO spend class stronger than source: donation UTxOs carry a 2-field DonationDatum (:60-64); spends of them carrying Withdraw/Reclaim redeemers fail the 6-field CampaignDatum decode and reject, where the source accepts them when the spent input is membership-listed in donationInputIndices (:317-322, :356-361)
- Net acceptance relation: weaker than source (fail-open on the dropped legs) on every campaign-UTxO branch (Create/Donate/Withdraw/Reclaim); stronger (decode fail-closed) on the donation-UTxO spend class; neither weaker nor stronger overall
- Parse gate not run — controller-owned per ask (dune exec pascard -- parse)

Lane uncertainties for the reviewer: 1) require Datum.totalSum >= Datum.goal: >= is the one evidenced comparison (FC03:6, PAS-15(11)) but no register example compares two datum fields; disclosed in header — W2 r1 review confirmed the composition sanctioned (a6_confirmed: true), line kept. 2) isEntirelyAfter->StartsAfter follows CU-006's mapping of the same Scalus helper plus PAS-16's strict-family reasoning (whole range after t iff effective lower bound > t), but PAS-16's pinned citations name vodka/opshin helpers, not Scalus — reviewer may want Scalus semantics re-grounded. 3) Shell 2 (PAS-17) chosen to match siblings CU-011/CU-008; the ask pinned no shell. 4) Parse gate (dune exec pascard -- parse) not run — forbidden to lanes by the ask; controller verifies.

