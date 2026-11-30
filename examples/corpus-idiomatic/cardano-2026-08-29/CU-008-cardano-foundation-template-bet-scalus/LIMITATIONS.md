# LIMITATIONS — CU-008-cardano-foundation-template-bet-scalus

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- Mint arm (BettingValidator.scala:261-305) unexpressed: MINTING CONTEXT validators spell and evaluate on this surface (probe ABA-20-minting-own.abas) but this file renders no mint arm; its policy (player1 signs, player2 empty, oracle distinct from player1, expiration in the future, single inline-config script output) is a purpose capability gap.
- Header 'purpose: spending' records only the expressed purpose of the multipurpose spend+mint source (CU-007 sibling-consistent).
- Join leg fails closed (REJECT 'join cannot be verified'): all checks (:92-158) need continuing-output, value, address, or sentinel access; net relation: strictly stronger than source on this leg (accepts nothing where the source accepts well-formed joins).
- AnnounceWinner net relation weaker than source: expressible core is only oracle signature + strict post-expiry timing; winner-in-{p1,p2} (:168-171), joined precondition (:172-175), indexed payout output and >= bet value (:161-167, 176-179, 180-184), and token burn (:193-199) are unenforced — as written (unreached; no artifact ships) the arm would accept some transactions the source would reject; intended record, unshipped.
- Timeout net relation weaker than source: expressible core is only strict post-expiry timing + player1-OR-player2 signature; single-bet-input guard (:215-218), burn (:219-225), and refund floors (:226-242) are unenforced.
- Redeemer payload binds sanctioned (ABA-12 amendment: CASE Label (Name AS Type, ...) binds declared CONSTR fields positionally, typed and arm-scoped); AnnounceWinner's winner/payoutOutputIdx checks are still not rendered while the arm's payout/burn co-legs stay unverifiable.
- Bytestring emptiness tests spell (datum ByteString field vs CONST in a REQUIRE leg, probe ABA-16-empty-sentinel.abas); the player2 empty-sentinel checks (:110, 173, 226, 295) are unreached text under the E2218 refusal, described in comments only.
- validRange.isEntirelyBefore (Join :156, mint :303) constrains the validity upper bound, whose fence has a sanctioned spelling now (ABA-46: REQUIRE Ctx.ValidityEnd <= t); dropped only from legs already unexpressible.
- Open-bound corner on the accepting arms (AnnounceWinner, Timeout): the source's strict isEntirelyAfter reads the raw lower-bound point with closure (inclusive t': t < t'; exclusive: t <= t'), while Ctx.ValidityStart reads the effective point (closed t' -> t', open t' -> t' + 1 ms, LD-A3) — a projection of this fence would read the single extra open-bound tick the source rejects; no artifact ships (check/compile refuse with [ABAS-E2218] on the Oracle field), so the corner is unshipped analysis. In short: for a finite open lower bound, which the ledger does not produce, this translation reads t+1 per LD-A3 where the source reads t; for every ledger-built (closed) lower bound the fences agree.
- Inline-datum requirement (:89 'must be inline') rides entirely on the DIM decode (presence plus typed decode spells, probe ABA-03-zero-field-datum.abas; bare-datum shapes refuse, probe ABA-03-bare-datum.abas): a hashed-datum class the source rejects would be accepted if reached (inline vs hashed indistinguishable here) — unreached, no artifact ships.
- player1-OR-player2 disjunction spelled as IF/ELSE with ACCEPT in both branches (CU-041 pattern) — logically exact as text, but unreached (no artifact ships); both branches would bypass the unenforceable remainder (disclosed in-artifact).
- Helpers betTokenName (:244-248) and totalPaidTo (:250-255) have no surface counterpart as written (named non-recursive FUNCTIONs spell, probe ABA-20-function-ok.abas; general output folds refuse, probe ABA-13-foreach.abas); their policy effect is covered by the AnnounceWinner/Timeout weakness entries.
- USES ConfigV1 is a campaign datum-module stand-in (no schema products resolve at base 2c2700d); named after the source datum type per CU-042 precedent, shape disclosed in header comments.
- PubKeyHash -> PaymentKeyHash nominal coarsening of the datum fields (source :31-34): forced by the surface — Ctx.Signers is LIST OF PaymentKeyHash (LD-A3); sibling-recorded precedent, shape disclosed in the header schema note.

Lane uncertainties for the reviewer: Posture judgment: for AnnounceWinner and Timeout I took ABA-22 rung (a) — expressible-core ACCEPT with explicit in-artifact disclosure — mirroring the in-flight sibling W2 lane CU-007 (aiken Bet, same template) rather than the fail-closed CU-042 vesting pattern, because the oracle/player signatures are the design's own authorization anchors; if the controller prefers rung-(b) uniformity, the two ACCEPTs become per-leg REJECTs. The surface cannot distinguish inline from hashed datum decode (LD-A3 spells presence+decode only), so the source's 'must be inline' requirement (:89) may admit a hashed datum here. Header date and lane id corrected in the W2-r1 revise (2026-09-24 -> 2026-09-26; w2-cu-0008-adabasic -> w2-cu-008-adabasic) to match coverage.jsonl / SOURCE.md (ABA-24(2), reviewer findings F-1/F-2); the earlier work-order-pin justification for 2026-09-24 is superseded. Parser not run per the work order — the verification route is the controller's; no artifact ships (check/compile refuse with [ABAS-E2218] on the Oracle field, ledger diagnostic), so nothing is pending route.

## cabol

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-008-cardano-foundation-template-bet-scalus/CU-008-cardano-foundation-template-bet-scalus.cabol
- Purpose (source): spending+minting (source declares spend at BettingValidator.scala:71 and mint at :261; the artifact realizes the spending purpose — LD-C3 allows one purpose per LINKAGE — and the whole mint arm is a recorded capability gap)
- Provenance verified by lane: yes
- Mint purpose dropped (LD-C3 one-purpose LINKAGE): minting invocations reject at the boundary decode; the entire mint arm — exactly one token type, qty +1/-1 (V003/V011), single inline-config script output, player1 signature, player2 empty, oracle != player1, future expiration — is a capability gap. (w2-r1: unchanged; accurate.)
- Join's single continuing script output (:97-108) is expressed as CALL "count-tx-outputs-at-script" == 1, and the continuing output's inline updated Config is read back via read-output-datum-field-bytes/-int (joiner field 1, unchanged player1 field 0, unchanged oracle field 2, unchanged expiration field 3 — source :96-104, 127-138, 151-154); the read probes fail closed on a missing script output or missing inline datum. (w2-r1 revision: replaces the earlier 'no output introspection' record, which was false at the base pin — the V3 ScriptContext probe CALL table ships in src/cps/transform.ml at 2c2700dcc.)
- Join's player2 empty-bytes sentinel test (:109-112) is expressed via CALL "data-equals" against a zero-length bytestring operand; PLAYER-2 stays opaque USAGE DATA (no variable-length PIC) — the probe compares it as raw Data. (w2-r1 revision: replaces the earlier 'no emptiness test' record.)
- Join's joiner signature (:127-130) is the field-1 read + VALIDATE SIGNATURE of the read-back; joiner != player1 and != oracle (:139-146) are data-equals == 1 rejects; the exact pot doubling (:147-150) is sum-input/sum-output-value-at-script + COMPUTE ... * 2. (w2-r1 revision.)
- Bet-token identity and burn (V002 :113-121; V003/V011 :193-199, :219-225) remain gaps for a corrected reason: the probes read per-(policy, name) quantities only (value-of-mint-asset is itself a typed mint view), and the source derives the single token NAME under the own policy (betTokenName :244-248, with policyIds.contains(scriptHash)) — enumerating the source-chosen name is the missing primitive, not value introspection at large.
- Join's output-address match including staking credential (V016, :122-126) remains a gap: no address-equality probe exists on the surface; full input/output address equality is unenforced.
- AnnounceWinner winner-in-{player1,player2} (:168-171) is expressed as two data-equals legs OR-ed via a flag; the both-players-joined guard (:172-175) as the sentinel data-equals == 1 reject; AW-WINNER now feeds policy (the earlier 'decoded for arm arity but never consulted' record is superseded).
- AnnounceWinner payout legs (:176-184 — indexed output to Address.fromPubKeyHash(winner), value >= bet value) are spelled as the CU-007-style disclosed proxy value-paid-to-pubkey(winner, lovelace) > 0: the indexed-output shape and the >= bet-value floor are unenforced, a payout to the winner among several outputs accepts, and the staking credential is not compared — weaker than the source on this row.
- Timeout exactly-one-bet-input (:215-218) is expressed as CALL "count-tx-inputs-at-script" == 1 (making the input sum the single bet UTxO's lovelace); refund floors (:226-242) are expressed as value-paid-to-pubkey(pkh, lovelace) >= floor, split on the sentinel test — full pot to player1 unjoined, stake (pot / 2, truncated integer division) to each player joined — aggregated by payment credential, so a differing staking credential is not distinguished. (w2-r1 revision: refunds and the input census are no longer gaps.)
- Inline-vs-hashed datum: the source rejects hash-datum bet inputs ('Initial bet datum must be inline', :84-89); the artifact's IF CONFIG-DATUM IS NOT OMITTED accepts any resolved datum, so a hashed-datum class the source rejects may be accepted (inline vs hashed indistinguishable on this surface; same record as the adabasic and pascard sections).
- Timeout signer leg tightened fail-closed (CBL-28b) to VALIDATE SIGNATURE OF PLAYER-1: player2-only reclaims now reject; stands unchanged in w2-r1.
- Join time fence: the continuing output's newExpiration is now read (field 3) and pinned equal to this datum's EXPIRATION (source :151-154), so the IS BEFORE fence spelled on this datum's EXPIRATION is backed by the enforced pin; the earlier disclosed-substitution record is superseded. Strictness (IS BEFORE per CBL-27; scalus ea3f939bdc3b Contexts.scala:253-267) is unchanged.
- AW-PAYOUT-IDX binds PIC S9(18) COMP-5 (FC05 numeric-bind convention) where the source uses arbitrary BigInt.
- WS-OWN-HASH (the script's own policy id) is the CBL-30(3) disclosed placeholder (VALUE SPACES; CU-084/CU-007/CU-040 precedent): if unresolved at deployment, JOIN and TIMEOUT fail closed (censuses read 0, output reads find no continuing output); ANNOUNCE-WINNER's expressed legs do not consult it. — R4-P2 (2026-10-13): this placeholder is the script's OWN identity (hash/policy id) — genuinely identity, not parameterizable: SUB-PARAM-1/CBL-41 forbid the parameter channel standing in for owning-policy identity (identity arrives only from the script context, and the applied instance's hash is knowable only after apply, so no sidecar value can precede it), and the locked surface has no self-hash binding. Named residual: own-identity (FAM-2), unblocking only via a context self-hash role (queued controller decision); the accepted artifact keeps its placeholder posture as history (goal §0.7; accepted-row artifacts are byte-frozen this wave — no re-expression).
- Net acceptance relation (CBL-28, restated after the w2-r1 re-expression): weaker than the source on the token legs, the AnnounceWinner payout-proxy row, address equality (no staking-credential comparison), and datum inline-ness; exact on the sentinel, membership, unchanged-field, doubling, census, signature and fence legs and on the refund-floor amounts; stronger than the source only on the TIMEOUT signer leg and when extra script inputs feed JOIN's doubling sums (the source doubles the spent input's value, the probes the aggregate); non-spending purposes, malformed datum/redeemer shapes reject at the boundary or WHEN OTHER.

Lane uncertainties for the reviewer: purpose token 'spending+minting' follows source declaration order; CU-005 wrote 'minting+spending' and sibling CU-007-adabasic just 'spending' — controller may normalize across the unit. Join-arm posture: I expressed the time fence (cabol precedent CU-005) rather than the CU-007 adabasic whole-arm REJECT; net relation disclosed. reviewer token written bare 'queued' (CU-005 form; CU-022 used 'queued (a senior review is pending)'). No parse run by the revise lane — forbidden by the ask; artifact needs the controller's route check (A6: locked forms reject on the pre-lock route). [w2-r1 revision note: the probe-based re-expression (CU-007/CU-040 idiom) supersedes the under-translation the authoring lane described; AW-WINNER is now consulted by the winner-membership leg, and the entries above restate the remaining gaps with corrected reasons.]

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

- Mint half untranslated: a minting combinator is sanctioned in the locked extension list (KRD-27, R3-MK lane merged 2026-10-08; KRD-15(2) minting half retired); no mint entry stated or exported (recorded gap stands); CREATE/burn obligations recorded header-only as contract-not-code (BettingValidator.scala:261-305) — re-derivation against the landed boundary is open, not pursued in this lane.
- Redeemer dispatch (Join/AnnounceWinner/Timeout) inexpressible - the locked combinator passes no redeemer (KRD-15(4)); one body serves all three paths.
- Join path fully unstated: continuing-output datum read (:98-108), sentinel test (:109-112), token presence (:113-121), address match (:122-126), joiner signature (:127-130), invariance and conflict checks (:131-146), exact doubling (:147-150), and the isEntirelyBefore fence (:155-158) which needs a finite upper-bound validity view (unsanctioned, per CU-006).
- AnnounceWinner core unstated: winner identity is redeemer-carried (:168-171), indexed payout output read (:161-167), payout address/amount (:176-184), and bet-token burn quantity (:193-199) have no sanctioned views.
- Timeout path unstated: player1-or-player2 signature (:208-211) has no attested disjunction idiom on the locked surface (grep of all 35 accepted karda artifacts found none); one-input count (:212-218), burn (:219-225), and totalPaidTo per-address refunds (:226-242) are unsanctioned ledger traversals.
- Empty-sentinel byte-length tests (:110, :173, :226) have no sanctioned byte-length view on PubKeyHash. — R4BS sharpening (2026-10-13, lane R4BS, fix round 1): the byte-length view EXISTS now: bytes[`len(datum`player2)] = 0 is spellable over a pub_key_hash datum field (KRD-34 proposal; probe bytes[`len(datum`highest_bidder)] = 0 on AuctionDatumV1, whose highest_bidder is a pub_key_hash field, checks green, exit 0), so "no sanctioned byte-length view on PubKeyHash" is stale. The accepted artifact keeps the sentinel legs as recorded gaps (byte-frozen). Stale-corpus decision (2026-10-17, lane family/stale-corpus-text): NO re-expression — value-level finding: the required-Just Config decode enforces Shape_bytes28 on player2 (src/karda/locked_ast.ml:390), so non-28-byte sentinels never reach policy code; a bytes[`len(datum`player2)]<>0 candidate guard compiles (karda check exit 0) but evaluates identically to the shipped body on 28/27/1/0-byte player2 spending contexts with the fixed evaluator (ACCEPT only on 28 bytes; scratch eval-cu008.log). The KRD-34 view cannot discriminate the sentinel, and :110/:226 stay unstated (single-body contradiction, KRD-15(4)). The recorded decision stands as history (goal §0.7); no artifact byte changes.
- Net acceptance relation: neither weaker nor stronger - all source-accepted Joins reject and every source-accepted Timeout spend signed only by a player rejects (one co-signed by the oracle satisfies both stated guards and is accepted); oracle-signed post-expiration spends without payout/burn/player checks accept; stated in the artifact header.
- Strict > pin for isEntirelyAfter verified against the vendored Scalus library source: repositories/scalus3/scalus/ea3f939bdc3b/scalus-core/shared/src/main/scala/scalus/cardano/onchain/plutus/v1/Contexts.scala:253-259 (isEntirelyAfter: Finite lower bound - inclusive => accept iff time < fromTime, exclusive => accept iff time <= fromTime, case _ => false on non-finite bounds) and :261-267 (isEntirelyBefore, mirror on the upper bound); the v3 surface the source imports re-exports the v1 Interval (v3/Contexts.scala:30-32) and declares validRange: Interval (v3/Contexts.scala:881), so these are the definitions BettingValidator.scala:190,204,303 compile against. Open/closed-arm behavior is now verified against library source: closed b => accept iff expiration < b; open b => expiration <= b; non-finite => false - equivalent to tx[`validity;`from] > datum`expiration under the checked view, confirming the artifact's strict > spelling exactly. Per-helper pin recorded per KRD-16's per-helper law: Scalus isEntirelyAfter => STRICT > over the effective view; isEntirelyBefore => STRICT upper-bound mirror.
- Datum module BettingConfigV1.Config is an implementation-contract declaration (EscrowDatumV1 pattern); it is not compiled or verified in this lane.
- Syntax route not run: dune exec karda -- check is prohibited by this lane's work order (controller verifies); locked-form artifact is A6 accepted-pending-route and re-verified at the wave integration gate.
- Posture choice (guards, not 0b) follows the same-contract sibling CU-007 karda and the CU-022 expressible-leg precedent over the CU-006/CU-040 Scalus-source fail-closed lineage; flagged for reviewer reconciliation.

Lane uncertainties for the reviewer: The Scalus prelude's isEntirelyAfter/isEntirelyBefore definitions are vendored in the corpus checkout - repositories/scalus3/scalus/ea3f939bdc3b/scalus-core/shared/src/main/scala/scalus/cardano/onchain/plutus/v1/Contexts.scala:253-259 (isEntirelyAfter: Finite lower bound - inclusive => accept iff time < fromTime, exclusive => accept iff time <= fromTime, case _ => false on non-finite bounds) and :261-267 (isEntirelyBefore, mirror on the upper bound), with the v3 re-export (v3/Contexts.scala:30-32) and validRange: Interval (v3/Contexts.scala:881); open/closed-arm behavior is verified against library source (closed b => accept iff expiration < b; open b => expiration <= b; non-finite => false; equivalent to tx[`validity;`from] > datum`expiration under the checked view), confirming the strict > spelling exactly - the former hedge that an inclusive helper would flip the fence to >= (CU-112 pattern) is struck as resolved. Per-helper pin (KRD-16 law): Scalus isEntirelyAfter => STRICT > over the effective view; isEntirelyBefore => STRICT upper-bound mirror. Corpus posture precedent is split: CU-005/CU-007/CU-022 state expressible settlement guards, CU-006/CU-040/CU-042 fail closed (0b). I followed the same-contract sibling CU-007 karda plus CU-022's net-relation rigor; a reviewer preferring the Scalus-source 0b lineage can flip the body with CU-040 wording. Sibling-lane CU-008 artifacts in other languages sat in the same directory; I did not read them - cross-language reconciliation is controller-owned (KRD-18).

## pascard
- Lane l88 r27 (batch B2, verified centrally):
- RECORDED GAP: Fail-open (announcewinner/timeout accept source-rejects: diverted/noburn/norefund); located refusal, no artifact ships
- Join arm honest guard JoinRebuildsContinuingDatumWithDoubledPot (BettingValidator.scala:88-158) — replaces the invented nobody key.
- AnnounceWinner arm keeps oracle-sig/expiry and adds AnnounceWinnerPaysSingleOutputToWinnerAndBurns: payout index/routing/amount, joined-state, bet-token burn (BettingValidator.scala:155-199).
- Timeout arm keeps player1 arm and adds TimeoutRefundsStakesAndBurnsBetToken: single input, refunds, burn (BettingValidator.scala:200-232); the player2-solo arm stays collapsed fail-closed.
- Battery refs: CU-008.prefail.json (fail-open/vacuous proof vs the current compiling form, runner reports CLAIM-NOT-VERIFIED) and CU-008.json (refusal battery, rows [], claim RECORDED-GAP, runner reports CLAIM-VERIFIED).

- Minting entry (bet-token CREATE/BURN mint policy, BettingValidator.scala:261-305) dropped entirely - single-purpose artifact, disclosed alternative under I-6/PAS-01 (CU-005/CU-006/CU-007 precedent)
- Join branch fails closed via 56-zero const nobody signature placeholder (PAS-19(b)/PAS-21(3)) - rejects all joins including source-valid ones (liveness loss)
- Join continuing-output leg (single script output with inline new config, 97-108) inexpressible - no output scan or continuing-datum read (PAS-12/PAS-15(6)/(8)) [CAP:OUTPUT-SCAN]
- Join player2-empty sentinel check (109-112): the sentinel tests the stored hash against the empty-hash literal, which lies outside the evidenced literal forms (PAS-15(11))
- Join input/output bet-token checks (113-121, V002 fix) inexpressible - no token inspection or own-policy accessor (PAS-15(12)/PAS-11) [CAP:MINT]
- Join full-address equality incl. staking credential (123-126, V016 fix): the surface spells = over Integers and key hashes (CU-022/CU-058), while the full Address with staking credential lies outside the evidenced comparable forms (PAS-15(11))
- Join joiner signature (127-130) reads the continuing output's datum - SignedBy(Datum.player2) not spelled as a guard: it names the pre-join sentinel, leaving already-joined bets unguarded
- Join unchanged-field equalities oracle/player1/expiration (131-138, 151-154) dropped: field equality spells with = (CU-022/CU-058), while the continuing-output datum those fields live in is outside surface addressing (PAS-12/PAS-15(6)/(8))
- Join conflict-of-interest inequalities (139-146): the source separates self-dealing identities with !=; the evidenced comparison covers >= and = (CU-022/CU-058), excluding the != spelling (PAS-15(11))
- Join exact pot doubling (147-150) inexpressible - no arithmetic or value operations (PAS-15(11)/(12)) [CAP:ARITH] [CAP:VALUE-SUM]
- Join fence isEntirelyBefore(newExpiration) (155-158): the upper-bound spelling ships (EndsBefore, CU-136); the fence is not instantiated because the continuing-output datum carrying newExpiration is outside surface addressing (PAS-12/PAS-15(6)/(8))
- AnnounceWinner redeemer payload (winner, payoutOutputIdx): fields bind via constr (CU-022 precedent) and payload predicates ship (Sha256Of precedent); idx>=0 and winner-identity spell over the bound values (>=, =); the arm stays dropped with the payout-routing leg (no output scan [CAP:OUTPUT-SCAN])
- AnnounceWinner joined-state guard (172-175): the evidenced comparison covers >= and = (CU-022/CU-058), excluding the != spelling over the empty-hash sentinel literal (PAS-15(11))
- AnnounceWinner indexed payout lookup (166-167, V005 double-satisfaction fix) inexpressible - no output indexing [CAP:OUTPUT-SCAN]
- AnnounceWinner payout routing to Address.fromPubKeyHash(winner) (176-179) inexpressible - output scan plus key-to-address construction [CAP:OUTPUT-SCAN]
- AnnounceWinner payout floor >= pot (180-184) inexpressible - amount is the spent value, no datum constant for ValuePaidToAtLeast [CAP:VALUE-SUM]
- AnnounceWinner/Timeout NFT burn (193-199, 219-225) plus exactly-one-token sub-check (244-248) inexpressible - no mint or token inspection [CAP:MINT]
- Timeout signature disjunction (207-211) -> player1 arm kept, player2-solo arm dropped fail-closed (CU-208 one-arm idiom; CU-017 both-signers idiom rejected because sentinel player2 would vacuously kill the unjoined refund arm)
- Timeout single-input rule (215-218) inexpressible - no input enumeration [CAP:INPUT-ENUM]
- Timeout refund split (226-242) dropped with the refund-accounting legs (PAS-15(5)); the Timeout arm keeps the expiry fence and the player1 reclaim path
- Timeout totalPaidTo output aggregation (251-255) inexpressible - no loops or aggregation (PAS-15(6)/(7)) [CAP:LOOPS]
- Timeout refund floors (229, 234-242) inexpressible - reference the spent value (pot or /2 stake), no datum constant to name [CAP:VALUE-SUM]
- PubKeyHash -> PaymentKeyHash nominal coarsening (CU-007/CU-029/CU-037 precedent)
- Time fields are carried as Integer (PAS-15(10)); the artifact applies no unit conversion
- Inline-datum requirement (84-89) absorbed into typed Datum binding; inline-vs-hashed distinction not expressible (CU-040 record)
- Source require(<msg>) error strings dropped - no reject channel; failed require aborts (PAS-07)
- betTokenName/totalPaidTo helpers are unrendered (function declarations are PAS-15(7)); their policy legs are the dropped legs above
- player2 datum field declared but never dereferenced (its only source uses are the inexpressible sentinel checks) [CAP:ARITH]
- Parse gate not run per lane constraints (ask forbids running parsers/compilers) - controller verifies

Lane uncertainties for the reviewer: Provenance verified: I ran shasum -a 256 on the local source; it printed exactly 1f4d9ab4...a7322. The parse gate (dune exec pascard -- parse) was NOT run - the ask forbids running parsers/compilers; controller verifies. Senior-review open questions: (1) the Timeout OR-signature leg keeps the player1 arm and drops player2-solo (CU-208 one-arm idiom) rather than CU-017's both-signers idiom - reasoning (empty-hash sentinel would vacuously kill the unjoined full-refund arm) is in the header for review to adjudicate; (2) net relation per branch stated in header: Join strictly stronger (liveness loss), AnnounceWinner strictly weaker, Timeout neither weaker nor stronger, whole spend entry neither weaker nor stronger. A parallel CardaLog lane wrote a .clog sibling in the unit dir; I did not touch it.

- Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(nobody), SignedBy(oracle), StartsAfter(expiration), SignedBy(player1); 3-arm constr dispatch. Verdict battery pairs-3.json CU-008 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 18 contexts.
## R4-P3 CC-0238 posture (2026-10-13, lane R4P3)

Class derivation (strict callback-subject mesh, DESIGN-REVIEW.md SS1 method):
this unit's higher-order-callback (CC-0238 sub-shape (b)) bullets are:

  - adabasic #11: betTokenName/totalPaidTo helpers have no surface counterpart (functions unattested).
  - pascard #27: helpers unrendered — no function declarations (PAS-15(7)).

The class closes as a RECORDED RE-DERIVATION POSTURE; the terminal state is
the goal's own law: "Higher-order callbacks close by recorded posture (CC-0238) — do not invent interpreter surfaces" (RESIDUAL-CLOSURE-2026-10-05.goal:131-132).

Why no locked surface can carry the shape: every blocked form above is a
FUNCTION-TYPED value — a caller-supplied callback or a source-defined
subroutine. No language in the family has a function-typed datum field, a
function literal, or a function-declaration form on the locked surface
(cabol CBL-25 — "no user-defined FUNCTION/PROCEDURE definition"; pascard
PAS-15(7); adabasic ABA-20 FUNCTION row; karda KRD-15 sanctions q lambdas
only as local binders, never function-valued parameters; cardalog CLG-15
excludes call/1 and closure forms), and the landed R4-P1 deployment-sidecar
parameter channel cannot host one — "Parameter values are DATA ONLY: the
channel must not carry functions (CC-0238 posture)" (SUB-PARAM-1,
STYLE-GUIDE.md). No interpreter surface exists or will be invented to
evaluate a stored function (goal law above).

Closest sanctioned spelling (what re-derivation does today, per language
carrying (b) bullets in this unit):

  - adabasic — flat legs of one SPENDING validator with the delegated policy carried as owed-policy comments (ABA-20 FUNCTION row; no iteration, ABA-13; posture rungs ABA-22).
  - pascard — flat legs in the PAS-17 shell (guard comparisons; no function declarations, PAS-15(7)); the callback's per-case policy restates flat or drops disclosed (PAS-19 posture rungs).

Single-bullet user-defined-subroutine unit: two source helpers cannot ship as functions; their policy effect is covered by the recorded weakness entries.

Unblocking condition: a FUTURE campaign's explicit surface design — a
sanctioned function-typed parameter/combinator form worked across all five
languages. Unreachable in this campaign by law: SUB-PARAM-1 fixes the
parameter channel DATA ONLY, and the goal forbids inventing the interpreter
surface. Until then the terminal state is the recorded re-derivation
posture: concrete first-order instances, per-language spellings above.

## karda r34 battery (CU-008)

- RECORDED GAP (lane 90 r31): ACCEPTED oracle-signed post-expiry settlements the source REJECTS on payout/burn checks (BettingValidator.scala:176-184,194-199); converted to a located
  KARD-E2905 refusal (`PayoutPaysWinnerBetAmount`), no artifact ships. Gap proof:
  r34-batteries/CU-008-cardano-foundation-template-bet-scalus.prefail.log (CLAIM-NOT-VERIFIED default/-O1); refusal:
  r34-batteries/CU-008-cardano-foundation-template-bet-scalus.log (CLAIM-VERIFIED).
