# LIMITATIONS — CU-008-cardano-foundation-template-bet-scalus

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- Mint arm (BettingValidator.scala:261-305) unexpressed: only SPENDING CONTEXT is sanctioned on the locked surface (ABA-20); its policy (player1 signs, player2 empty, oracle distinct from player1, expiration in the future, single inline-config script output) is a purpose capability gap.
- Header 'purpose: spending' records only the expressed purpose of the multipurpose spend+mint source (CU-007 sibling-consistent).
- Join leg fails closed (REJECT 'join cannot be verified'): all checks (:92-158) need continuing-output, value, address, or sentinel access; net relation: strictly stronger than source on this leg (accepts nothing where the source accepts well-formed joins).
- AnnounceWinner net relation weaker than source: expressible core is only oracle signature + strict post-expiry timing; winner-in-{p1,p2} (:168-171), joined precondition (:172-175), indexed payout output and >= bet value (:161-167, 180-184), and token burn (:193-199) are unenforced — accepts some transactions the source would reject.
- Timeout net relation weaker than source: expressible core is only strict post-expiry timing + player1-OR-player2 signature; single-bet-input guard (:215-218), burn (:219-225), and refund floors (:226-242) are unenforced.
- Redeemer payload fields (winner, payoutOutputIdx) unreadable — only constructor selection is sanctioned (LD-A4/ABA-20); AnnounceWinner's parameters are dropped.
- No bytestring emptiness test on this surface: the player2 empty-sentinel checks (:110, 173, 226, 295) are inexpressible; the sentinel is described in comments only.
- validRange.isEntirelyBefore (Join :156, mint :303) constrains the validity upper bound, which has no locked spelling (ABA-20); dropped only from legs already unexpressible.
- Inline-datum requirement (:89 'must be inline') has no distinct surface spelling; DIM enforces presence+typed decode, so a hashed-datum class the source rejects may be accepted (inline vs hashed indistinguishable here).
- player1-OR-player2 disjunction spelled as IF/ELSE with ACCEPT in both branches (CU-041 pattern) — logically exact, but both branches bypass the unenforceable remainder (disclosed in-artifact).
- Helpers betTokenName (:244-248) and totalPaidTo (:250-255) have no surface counterpart (functions and output folds unattested); their policy effect is covered by the AnnounceWinner/Timeout weakness entries.
- USES ConfigV1 is a campaign datum-module stand-in (no schema products resolve at base 2c2700d); named after the source datum type per CU-042 precedent, shape disclosed in header comments.

Lane uncertainties for the reviewer: Posture judgment: for AnnounceWinner and Timeout I took ABA-22 rung (a) — expressible-core ACCEPT with explicit in-artifact disclosure — mirroring the in-flight sibling W2 lane CU-007 (aiken Bet, same template) rather than the fail-closed CU-042 vesting pattern, because the oracle/player signatures are the design's own authorization anchors; if the controller prefers rung-(b) uniformity, the two ACCEPTs become per-leg REJECTs. The surface cannot distinguish inline from hashed datum decode (LD-A3 spells presence+decode only), so the source's 'must be inline' requirement (:89) may admit a hashed datum here. Header date 2026-09-24 was pinned by the work order (today is 2026-09-26). Parser not run per the work order — the verification route is the controller's; this artifact is accepted-pending-route (A5/A6).

## cabol

- Mint purpose dropped (LD-C3 one-purpose LINKAGE): minting invocations reject at the boundary decode; the entire mint arm — exactly one token type, qty +1/-1 (V003/V011), single inline-config script output, player1 signature, player2 empty, oracle != player1, future expiration — is a capability gap.
- Join's single continuing script output with inline updated Config is inexpressible (no output introspection); joiner identity, unchanged player1/oracle/expiration, joiner != player1, joiner != oracle are therefore unexpressed.
- Join's bet-token presence in input and output values (V002) and the doubled lovelace check are inexpressible (no value introspection).
- Join's output-address match including staking credential (V016) is inexpressible.
- PLAYER-2 declared opaque USAGE DATA: the empty-bytes sentinel tests (no player2 yet for Join; both joined for AnnounceWinner) are not expressible.
- AnnounceWinner winner-in-{player1,player2} disjunction: player2 half inexpressible (opaque sentinel); expressing only the player1 half would strengthen the source, so the whole check is a gap; AW-WINNER is decoded for arm arity but no policy consults it.
- AnnounceWinner payout legs — output paid to the winner's pkh address and payout >= bet value (V005 double-satisfaction fix) — need output introspection: gap.
- Bet-token burn of -1 in AnnounceWinner and Timeout (one-shot NFT) needs a typed mint view: gap.
- Timeout exactly-one-bet-input count (findOwnInputsByCredential = 1) needs inputs introspection: gap.
- Timeout refund accounting (full pot to player1 unjoined; stake = value/2 each joined) needs output scans by address: gap — refunds are not enforced.
- Timeout signer leg tightened fail-closed (CBL-28b) to VALIDATE SIGNATURE OF PLAYER-1: player2-only reclaims now reject; net acceptance relation is weaker than the source on all gapped legs and stronger only on this leg.
- Join time fence uses the current datum's EXPIRATION because newExpiration is unreadable; the source pins newExpiration = expiration, so strictness (IS BEFORE) is preserved but the compared datum is a disclosed substitution.
- AW-PAYOUT-IDX binds PIC S9(18) COMP-5 (FC05 numeric-bind convention) where the source uses arbitrary BigInt.
- Net acceptance relation (CBL-28): weaker than the source overall (all gapped legs); stronger than the source only on the TIMEOUT signer leg; non-spending purposes, malformed datum/redeemer shapes reject at the boundary or WHEN OTHER.

Lane uncertainties for the reviewer: purpose token 'spending+minting' follows source declaration order; CU-005 wrote 'minting+spending' and sibling CU-007-adabasic just 'spending' — controller may normalize across the unit. Join-arm posture: I expressed the time fence (cabol precedent CU-005) rather than the CU-007 adabasic whole-arm REJECT; net relation disclosed. AW-WINNER is bound but unused for arm-arity parity (FC05's only attested binds are full-arm; subset binds are sanctioned by its comment). reviewer token written bare 'queued' (CU-005 form; CU-022 used 'queued (a senior review is pending)'). No parse run — forbidden by this ask; artifact needs the controller's route check (A6: locked forms reject on the pre-lock route).

## cardalog

- Minting purpose (source lines 261-305) has no clause: only spending_script/2 is attested on the locked head schema (CU-006 posture) - one-token mint/burn rule (266-280), inline initial-Config output (281-289), player1 signature (290-293), empty player2 (294-297), oracle!=player1 (298-301), expiration-in-future (302-305) all recorded as gaps (CLG-15/A6).
- Join leg (92-158) fail-closed: entire condition set inexpressible (continuing-output datum 93-108, empty-player2 byte-length 109-112, token presence in/out 113-121, staking-credential address 122-126, joiningPlayer signature from output datum 127-130, field preservation 131-138+151-154, != exclusions needing negation 139-146, pot doubling 147-150, upper-bound isEntirelyBefore 155-158) - tag fact kept, no clause.
- Timeout leg (201-242) fail-closed per CLG-17b (CU-040 Cancel posture): expressible subset is only either-player signature (207-211) + strict-after range (203-206); exactly-one-bet-input (212-218), NFT burn (219-225), player2-empty branch (226), and refund amounts (227-242) inexpressible.
- AnnounceWinner on expressible subset - net weaker on this leg: redeemer payload (162-167), winner membership (168-171), joined check (172-175), indexed payout to winner's address (176-179), payout>=bet (180-184), one-shot NFT burn (193-199) unverified.
- player2 empty-bytes 'not joined' sentinel has no emptiness/byte-length predicate on this surface - gap at every source test site (110-112, 172-175, 226, 294-297).
- tx_output/2+sum/3 refund rendering impossible even weakened: thresholds derive from the input's own lovelace (totalPaidTo helper 250-255), no own-input value relation attested.
- Inline error-string constants dropped - no message channel; every rejection is ordinary clause failure (LD-D1).
- LD-D3 directive forms used for tag/selected helpers - authority-sanctioned supplemental, not fixture-attested (CLG-12).
- Accepted-pending-route (A6): locked-surface forms (datum module product, tx_redeemer_constr/1, tx_validity_strict_after/1) unresolvable/route-rejected at base commit; no parse/check run by this lane (forbidden; controller verifies).
- Net acceptance relation (CLG-17): neither weaker nor stronger overall - Join/Timeout legs reject-all (stronger), AnnounceWinner leg accepts a superset of source-accepted announces (weaker).

Lane uncertainties for the reviewer: Scalus enum Constr indices (Join=0, AnnounceWinner=1, Timeout=2) follow declaration order, the same convention CU-006 used for Scalus enums; no pinned driver contradicts it. bet_datum_v1 is not a resolvable product at the base commit (like CU-006's auction_datum_v1); the constructor spelling bet_config/4 is this lane's choice, controller reconciles when schema products land (module may coincide with Aiken sibling CU-007's BetDatum - field-compatible, but the Scalus Action adds Timeout). The Timeout fail-closed call is a judgment: its expressible subset (either-player signature + strict-after range) is authorization alone; rung (b) taken because the signer is an adversarial player and the refund substance is unverifiable - the CU-040 Cancel posture. Reviewer queued; route parse/check not run (forbidden to this lane).

## karda

- Mint half untranslated: no minting combinator in the frozen locked extension list (KRD-15(2)); no mint entry stated or exported; CREATE/burn obligations recorded header-only as contract-not-code (BettingValidator.scala:261-305).
- Redeemer dispatch (Join/AnnounceWinner/Timeout) inexpressible - the locked combinator passes no redeemer (KRD-15(4)); one body serves all three paths.
- Join path fully unstated: continuing-output datum read (:98-108), sentinel test (:109-112), token presence (:113-121), address match (:122-126), joiner signature (:127-130), invariance and conflict checks (:131-146), exact doubling (:147-150), and the isEntirelyBefore fence (:155-158) which needs a finite upper-bound validity view (unsanctioned, per CU-006).
- AnnounceWinner core unstated: winner identity is redeemer-carried (:168-171), indexed payout output read (:161-167), payout address/amount (:176-184), and bet-token burn quantity (:193-199) have no sanctioned views.
- Timeout path unstated: player1-or-player2 signature (:208-211) has no attested disjunction idiom on the locked surface (grep of all 35 accepted karda artifacts found none); one-input count (:212-218), burn (:219-225), and totalPaidTo per-address refunds (:226-242) are unsanctioned ledger traversals.
- Empty-sentinel byte-length tests (:110, :173, :226) have no sanctioned byte-length view on PubKeyHash.
- Net acceptance relation: neither weaker nor stronger - all source-accepted Joins and Timeouts reject; oracle-signed post-expiration spends without payout/burn/player checks accept; stated in the artifact header.
- Strict > pin for isEntirelyAfter is grounded in the helper name, KRD-16, and the Aiken sibling's explicit valid_after comment; the Scalus library definition is absent from the corpus checkout, so exact open/closed-arm behavior is unverified against library source.
- Datum module BettingConfigV1.Config is an implementation-contract declaration (EscrowDatumV1 pattern); it is not compiled or verified in this lane.
- Syntax route not run: dune exec karda -- check is prohibited by this lane's work order (controller verifies); locked-form artifact is A6 accepted-pending-route and re-verified at the wave integration gate.
- Posture choice (guards, not 0b) follows the same-contract sibling CU-007 karda and the CU-022 expressible-leg precedent over the CU-006/CU-040 Scalus-source fail-closed lineage; flagged for reviewer reconciliation.

Lane uncertainties for the reviewer: The Scalus prelude's isEntirelyAfter/isEntirelyBefore definitions are not vendored in the corpus checkout (only usages); the strict > spelling rests on the helper's entirely-after name, KRD-16's pinned strict family, and the Aiken sibling's explicit comment for the same fence (valid_after <=> lower_bound > point). If the Scalus helper were inclusive, the fence would flip to >= (CU-112 pattern). Corpus posture precedent is split: CU-005/CU-007/CU-022 state expressible settlement guards, CU-006/CU-040/CU-042 fail closed (0b). I followed the same-contract sibling CU-007 karda plus CU-022's net-relation rigor; a reviewer preferring the Scalus-source 0b lineage can flip the body with CU-040 wording. Sibling-lane CU-008 artifacts in other languages sat in the same directory; I did not read them - cross-language reconciliation is controller-owned (KRD-18).

## pascard

- Minting entry (bet-token CREATE/BURN policy, BettingValidator.scala:261-305) dropped entirely - single-purpose artifact, disclosed alternative under I-6/PAS-01 (CU-005/CU-006/CU-007 precedent)
- Join branch fails closed via 56-zero const nobody signature placeholder (PAS-19(b)/PAS-21(3)) - rejects all joins including source-valid ones (liveness loss)
- Join continuing-output leg (single script output with inline new config, 97-108) inexpressible - no output scan or continuing-datum read (PAS-12/PAS-15(6)/(8))
- Join player2-empty sentinel check (109-112) inexpressible - no equality/length, no empty-hash literal (PAS-15(11))
- Join input/output bet-token checks (113-121, V002 fix) inexpressible - no token inspection or own-policy accessor (PAS-15(12)/PAS-11)
- Join full-address equality incl. staking credential (123-126, V016 fix) inexpressible - no equality (PAS-15(11))
- Join joiner signature (127-130) reads the continuing output's datum - SignedBy(Datum.player2) would name the pre-join sentinel and fail open on already-joined bets, so not spelled
- Join unchanged-field equalities oracle/player1/expiration (131-138, 151-154) inexpressible - no equality operator
- Join conflict-of-interest inequalities (139-146) inexpressible - no inequality operator
- Join exact pot doubling (147-150) inexpressible - no arithmetic or value operations (PAS-15(11)/(12))
- Join fence isEntirelyBefore(newExpiration) (155-158) inexpressible - upper-bound validity helper (Contexts.scala:264-270) with no surface spelling; new capability gap beyond the PAS-15 register (CU-007 valid_before record)
- AnnounceWinner redeemer payload (winner, payoutOutputIdx) unbound - no constructor payloads (PAS-15(3)), no payload predicates (PAS-13); idx>=0 (163-165) and winner-identity (168-171) unenforceable
- AnnounceWinner joined-state guard (172-175) inexpressible - inequality plus empty-hash sentinel literal
- AnnounceWinner indexed payout lookup (166-167, V005 double-satisfaction fix) inexpressible - no output indexing
- AnnounceWinner payout routing to Address.fromPubKeyHash(winner) (176-179) inexpressible - output scan plus key-to-address construction
- AnnounceWinner payout floor >= pot (180-184) inexpressible - amount is the spent value, no datum constant for ValuePaidToAtLeast
- AnnounceWinner/Timeout NFT burn (193-199, 219-225) plus exactly-one-token sub-check (244-248) inexpressible - no mint or token inspection
- Timeout signature disjunction (207-211) -> player1 arm kept, player2-solo arm dropped fail-closed (CU-208 one-arm idiom; CU-017 both-signers idiom rejected because sentinel player2 would vacuously kill the unjoined refund arm)
- Timeout single-input rule (215-218) inexpressible - no input enumeration
- Timeout refund if/else split (226-242) inexpressible - PAS-15(5)
- Timeout totalPaidTo output aggregation (251-255) inexpressible - no loops or aggregation (PAS-15(6)/(7))
- Timeout refund floors (229, 234-242) inexpressible - reference the spent value (pot or /2 stake), no datum constant to name
- PubKeyHash -> PaymentKeyHash nominal coarsening (CU-007/CU-029/CU-037 precedent)
- PosixTime -> Integer (PAS-15(10)), no unit conversion
- Inline-datum requirement (84-89) absorbed into typed Datum binding; inline-vs-hashed distinction not expressible (CU-040 record)
- Source require(<msg>) error strings dropped - no reject channel; failed require aborts (PAS-07)
- betTokenName/totalPaidTo helpers unrendered - no function declarations (PAS-15(7)); their policy legs are the dropped legs above
- player2 datum field declared but never dereferenced (its only source uses are the inexpressible sentinel checks)
- Parse gate not run per lane constraints (ask forbids running parsers/compilers) - controller verifies

Lane uncertainties for the reviewer: Provenance verified: I ran shasum -a 256 on the local source; it printed exactly 1f4d9ab4...a7322. The parse gate (dune exec pascard -- parse) was NOT run - the ask forbids running parsers/compilers; controller verifies. Senior-review open questions: (1) the Timeout OR-signature leg keeps the player1 arm and drops player2-solo (CU-208 one-arm idiom) rather than CU-017's both-signers idiom - reasoning (empty-hash sentinel would vacuously kill the unjoined full-refund arm) is in the header for review to adjudicate; (2) net relation per branch stated in header: Join strictly stronger (liveness loss), AnnounceWinner strictly weaker, Timeout neither weaker nor stronger, whole spend entry neither weaker nor stronger. A parallel CardaLog lane wrote a .clog sibling in the unit dir; I did not touch it.
