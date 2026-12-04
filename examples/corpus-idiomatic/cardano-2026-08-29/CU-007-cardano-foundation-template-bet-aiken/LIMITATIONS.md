# LIMITATIONS — CU-007-cardano-foundation-template-bet-aiken

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- RECORDED GAP (lane 99 r27 B2): this unit ships no artifact; check and compile (default and -O1) refuse with [ABAS-E2279] at line 52 (`DIM BetInputs AS Integer = Ctx.Inputs`); the gap needs a source guard per the line-1 comment.
- Diagnostic-vs-capability note: the diagnostic is a shape refusal (only `DIM <name> AS <type> = <Ctx>.Datum` as the first body item of a SPENDING validator is sanctioned); the gap is the JOIN bet-token-value/output-datum and ANNOUNCE_WINNER payout-shape projection per the line-1 comment (the upper-bound fence spells in isolation per probe ABA-21-validity-end-fence.abas but is unreached below the DIM refusal).
- Mint arm (CREATE) unreachable: locked surface has no MINTING CONTEXT (ABA-20 row 1); its checks (one script output with inline BetDatum, player1 signature, empty player2 sentinel, oracle != player1, valid_before(expiration)) are stated in the header comment but unenforced; header purpose records spending per the CU-005 precedent.
- JOIN arm has no sufficient verifying condition (REJECT "join cannot be verified" kept below the check refusal, unreached): fence and signer legs spell singly (probes ABA-21-validity-end-fence.abas, ABA-08-redeemer-key-view.abas) but the ten conditions do not compose into a verifying JOIN (value/output co-legs missing, probe ABA-08-ctx-outputs.abas); the unit ships nothing, so the REJECT deploys no fail-closed posture and nothing is accepted, rejected, or fail-closed by it.
- Empty-bytes sentinel comparisons (player2 == "" / != "") inexpressible: no bytestring literal spelling on the locked surface (ABA-16/FAM-2).
- JOIN has_bet_token (spent-value mint-policy membership) inexpressible: spent-input inspection needs TxInputs (probe ABA-08-ctx-inputs.abas); minimum-amount predicates spell (probe ABA-20-value-predicate.abas) but policy membership over the spent value does not.
- JOIN updated-datum conditions (joiner signature, oracle/player1/expiration unchanged, joiner != player1/oracle) inexpressible: no continuing-output or output-datum access (probe ABA-08-ctx-outputs.abas).
- JOIN exact-double lovelace check (lovelace_of(output) == 2 * lovelace_of(input)) inexpressible: minimum-amount predicates spell (probe ABA-20-value-predicate.abas) but exact doubling with input/output lovelace operands does not; dropped.
- JOIN valid_before(validity_range, expiration) inexpressible: validity upper bound has no locked spelling (ABA-20) even though the strict helper mapping is pinned by ABA-21.
- ANNOUNCE_WINNER redeemer field (winner) inaccessible: redeemer-field access beyond bare SELECT CASE is unattested (ABA-20) and boolean OR is unattested, so the winner-is-player1-or-player2 disjunction is dropped.
- ANNOUNCE_WINNER joined-bet precondition (player2 != "") dropped: same sentinel-literal gap.
- ANNOUNCE_WINNER payout-shape checks dropped (exactly one output, NoDatum on payout, payout address == from_verification_key(winner)): no transaction-output inspection. The arm keeps its REJECT statement below the check refusal (unreached) rather than spelling a signature-and-time check. Recorded gap: the unit ships no artifact; nothing is accepted, rejected, or fail-closed by it. (probe ABA-16-empty-sentinel.abas)
- Action labels renamed JOIN -> Join, ANNOUNCE_WINNER -> AnnounceWinner (PascalCase per ABA-17); mapping documented in the artifact comments.
- Source's embedded Aiken test blocks (bet.ak:154-312) are host-side harness code, not policy; not translated.
- Parse route dune exec adabasic -- parse NOT run — prohibited by this lane's work order; controller verifies per checklist A5/A6.

Lane uncertainties for the reviewer: Three judgment calls flagged for the reviewer. (1) USES BetDatumV1 / type BetDatum follows the campaign convention (AuctionDatumV1, EscrowDatumV1, FactoryDatumV1, VestingDatumV1); no schema registry exists in-repo at base to confirm the exported name. (2) Header date 2026-09-26 and lane w2-cu-007-adabasic now match SOURCE.md, VERIFICATION.md, and the coverage.jsonl row — the W2 round-1 review corrected the initially mis-copied date 2026-09-24 and four-digit lane w2-cu-0007-adabasic; the earlier "work order wins" justification is superseded (ABA-24(2) makes the ledger the authoritative lane convention). (3) AnnounceWinner arm revised r4 A1 from ladder rung (a) to rung (b) — the CU-005 Settle precedent it followed was itself revised in r4 B2, and payout routing is unverifiable here, so the one-line REJECT swap is applied; the REJECT sits below the check refusal (unreached) and deploys no posture since the unit ships nothing. Parse route not run (prohibited here); A5/A6 accepted-pending-route verification is the controller's step.

## cabol

- Source mint arm (CREATE, bet.ak:38-61) unrepresentable: one tagged LINKAGE declares one purpose (LD-C3); minting invocations reject at the TAG 1 boundary — recorded purpose narrowing (CU-005 precedent).
- has_bet_token identity leg (bet.ak:82-86) not restated: needs Value asset-map enumeration; probes read per-(policy,name) quantities only (CBL-26/CBL-28a; CU-040's recorded gap).
- ANNOUNCE_WINNER exactly-one-output census (bet.ak:130) has no total-outputs probe; spelled as its implied corollary count-tx-outputs-at-script==0 — a recorded strengthening.
- Payout-address leg (bet.ak:139) spelled as proxy value-paid-to-pubkey(winner,lovelace)>0: rejects a 0-lovelace payout the source accepts; accepts a winner-paying output among several outputs the source rejects.
- payout_output.datum == NoDatum (bet.ak:138) not restated: no probe tests datum presence (read probes fail closed on a MISSING inline datum — opposite direction).
- ==1 own-input census strengthens the source when several bet UTxOs are spent in one transaction (source resolves ownRef per input; CU-040's recorded corner).
- player2's "" sentinel forces opaque USAGE DATA for that datum slot (no variable-length PIC), leaving PLAYER2 untyped at the boundary (CU-005 idiom).
- WS-OWN-HASH is a disclosed deployment placeholder (CBL-30(3)); unresolved placeholder means every arm rejects (CU-084 r2 / CU-040 caveat). — R4-P2 (2026-10-13): this placeholder is the script's OWN hash — genuinely identity, not parameterizable: SUB-PARAM-1/CBL-41 forbid the parameter channel standing in for owning-policy identity (identity arrives only from the script context, and the applied instance's hash is knowable only after apply, so no sidecar value can precede it), and the locked surface has no self-hash binding. Named residual: own-identity (FAM-2), unblocking only via a context self-hash role (queued controller decision); the accepted artifact keeps its VALUE SPACES posture as history (goal §0.7; accepted-row artifacts are byte-frozen this wave — no re-expression).
- Net acceptance relation (CBL-28): JOIN weaker only on the token-identity leg, stronger under multi-own-input transactions; ANNOUNCE_WINNER weaker on output-shape legs, stronger at the 0-lovelace-payout corner; signature, deadline, unchanged-field and doubled-pot legs exact; non-spending purposes reject where the source's mint conditionally accepts.
- Source's embedded Aiken tests (bet.ak:154-312) are test-harness code, not policy; not translated (A7 — no expected-answer tables).

Lane uncertainties for the reviewer: First use of data-equals with a plain WS bytes operand (x"" and PIC X(28) bind targets lifted via PBData, transform_expr.ml:1508-1560): mechanically covered by CU-040's attested sum-probe operand lifts, but the exact (Data field, bytes var) pairing is not itself attested in an accepted artifact — the sentinel, conflict, and winner-membership legs rest on it. Positive word relationals (IS EQUAL TO 1, IS GREATER THAN 0) attested via CU-084:99/CU-040 NOT-forms; low risk. Whether the compiler resolves the WS-OWN-HASH VALUE SPACES placeholder for a spending validator at this base is unverified (CU-040's recorded caveat): if unresolved, all censuses read 0 and every arm rejects. No parse/compile was run — forbidden by the work order; controller verifies.

## cardalog

- CREATE mint leg unrepresentable: no attested minting purpose constructor in the locked head schema (CU-005/CU-084 precedent) — whole arm absent from the exported entry
- CREATE sub-checks recorded as gaps: single output to script address (bet.ak:41-47), inline BetDatum decode (51-52), player1 signature (55), player2=="" sentinel (56), oracle!=player1 disequality (58), valid_before (59)
- JOIN leg fail-closed (CLG-17(b)): join_tag fact kept, no clause selects it — every source-acceptable JOIN now rejects; strictly narrower than source
- JOIN inexpressible checks: player2=="" sentinel (bet.ak:106; no bytestring literal in a PaymentKeyHash position, FAM-2/LD-D4), bet-token identity in input value (82-86, no value/policy relation), joining-player signature read from new output datum (101-104,108, unreachable), unchanged oracle/player1/expiration (109-110,116), joining!=player1/oracle (112-113, disequality unattested), lovelace doubling (115, no lovelace-of relation), valid_before (117, no upper-bound validity relation — repo-wide .clog grep: none exists)
- ANNOUNCE leg strictly wider: exactly-one-output (bet.ak:130), winner in {player1,player2} (133-136, redeemer-payload gap CLG-15), player2!="" (137), payout NoDatum (138), payout address==from_verification_key(winner) (139) all dropped — accepts oracle-signed post-expiry tag-1 spends regardless of routing/join state
- Net acceptance relation: neither weaker nor stronger than the source overall (ANNOUNCE wider; JOIN/CREATE narrower) — stated in artifact per CLG-17
- Tag dispatch over tx_redeemer_constr, LD-D3 directive forms, and imported schema modules are pending-route; artifact is accepted-pending-route per A6 (locked fixture itself fails today's check route, HARNESS.md baseline 2026-09-22)
- No semantic-equivalence claim made; no parser/compiler route run (forbidden for this lane; controller verifies)

Lane uncertainties for the reviewer: Aiken constructor tags assumed from declaration order (JOIN=0, ANNOUNCE_WINNER=1), standard Aiken encoding, same treatment as accepted CU-005/CU-017/CU-021. The STRICT valid_after reading rests on CLG-16's pinned vodka 0.1.23 semantics; I verified the pin in bet/onchain/aiken/aiken.toml but did not execute vodka source (corpus code is read/hash only). bet_datum_v1/bet_datum/4 follows the campaign's datum-module convention (auction_datum_v1/htlc_datum_v1 precedents); whether the controller's schema product ships exactly this constructor is unverified — pending-route regardless. No parse/check route was run: forbidden by the ask (controller verifies), and the locked surface fails today's route per HARNESS.md baseline, so the artifact is disclosed accepted-pending-route (A6).

## karda

- Mint purpose (CREATE: one script output, inline datum, player1 signs, player2 empty, oracle≠player1, valid_before(expiration), bet.ak:38-61) has no locked-surface entry — a minting combinator is sanctioned since KRD-27 (R3-MK lane, merged 2026-10-08), so the purpose wiring is hostable; no mint entry is registered (recorded gap stands, CU-084/CU-201 posture) and the output-side legs still need the unsanctioned output views; re-derivation open, not pursued in this lane.
- Redeemer dispatch (JOIN vs ANNOUNCE_WINNER) is inexpressible — the locked combinator passes no redeemer (KRD-15(4)); only the ANNOUNCE_WINNER settlement path's expressible legs are rendered (CU-005/CU-041 precedent).
- JOIN path entirely unrendered: its guards are stated on the output datum/value — single continuing output, inline updated datum, bet-token policy identity, joining-player signature, joining≠player1/oracle, exact-double lovelace, oracle/player1/expiration invariances (bet.ak:79-118).
- JOIN's valid_before targets the OUTPUT datum's expiration (bet.ak:117); translating it against the input datum would be a surrogate the source does not state, and stating both paths' time legs would contradict into reject-all — so it is dropped, not weakened.
- Winner membership in {player1,player2}, player2≠empty, single-payout-output, NoDatum payout, and payout-to-winner's-key-address (bet.ak:125-144) need redeemer/output/address views the locked surface does not sanction.
- Empty-sentinel comparisons (player2 == "", bet.ak:56,106,137) need a byte-string literal spelling that is an open decision outside the locked fixtures (PHASE8-DESIGN-ACTIONS.html lines 185-192).
- Net acceptance relation: neither weaker nor stronger — the artifact rejects every source-accepted before-expiry JOIN and accepts some after-expiry oracle-signed spends the source rejects (those without the redeemer/output discipline).
- Source's three Aiken test blocks (bet.ak:157-312) are host-side test code with no locked-surface counterpart.
- Not machine-verified here: parser/compiler runs are forbidden to this lane by the work order; the baseline `dune exec karda -- check` route rejects the locked surface anyway (karda.md verification note) — A6 accepted-pending-route.

Lane uncertainties for the reviewer: Lane id spelled exactly as the work order pins it (w2-cu-0007-karda); KRD-19(2)'s canonical form is wave-<unit-slug>-karda — controller should reconcile against coverage.jsonl. purpose spelled spending/minting following accepted sibling CU-005 (same dual-handler repo shape); source handler order is mint-then-spend. BetDatumV1 (constrType 0; player1/player2/oracle: PubKeyHash; expiration: POSIXTime) is referenced per campaign convention but is controller/library-owned — this lane wrote only the .karda artifact, so the module file's existence/shape is assumed from the CU-005/CU-041 precedent, not verified here. Syntax route not run: the ask forbids parsers/compilers, and the campaign baseline route rejects the locked fixture anyway (karda.md verification note) — A6 accepted-pending-route, to be re-verified at the W2 integration gate.

## pascard
- Lane l88 r27 (batch B2, verified centrally):
- RECORDED GAP: Fail-open (announcewinner accepts sourcerejects: unpaid/diverted settlements); located refusal, no artifact ships
- Join arm honest guard JoinRebuildsContinuingDatumWithDoubledPot: single continuing output with doubled pot, bet-token identity, joiner sig, exact double (bet.ak:88-117) — replaces the invented nobody key (PAS-21(3) cleanup).
- AnnounceWinner arm keeps oracle-sig/expiry and adds AnnounceWinnerPaysSingleOutputToWinnerFromJoinedState: winner in {player1,player2}, joined-state, single NoDatum payout to winner (bet.ak:130-139).
- Battery refs: CU-007.prefail.json (fail-open/vacuous proof vs the current compiling form, runner reports CLAIM-NOT-VERIFIED) and CU-007.json (refusal battery, rows [], claim RECORDED-GAP, runner reports CLAIM-VERIFIED).

- Minting CREATE mint policy outputs key_signed player1 oracle (bet.ak:38-61) not rendered: single-purpose spending artifact; its one-output/inline-datum/player1-signed/no-opponent/oracle!=player1 checks are unexpressible (I-6, PAS-01; CU-005/CU-037 dual-purpose precedent) [CAP:OUTPUT-SCAN] [CAP:MINT]
- Join branch fails closed via SignedBy(56-zero const nobody): zero expressible legs and a load-bearing policy, so documented fail-open barred (PAS-19(b)); rejects all, including source-valid joins — a liveness loss, disclosed
- Join: exactly-one-continuing-output with inline updated BetDatum (bet.ak:88-102) — no output scan or continuing-output datum access (PAS-12, PAS-15(6)/(8)) [CAP:OUTPUT-SCAN]
- Join: joining player's signature key_signed(new_datum.player2) (bet.ak:108) reads the NEW datum — inaccessible; SignedBy(Datum.player2) was rejected as a guard because it names the pre-join empty sentinel and would fail open on already-joined bets
- Join: unchanged oracle/player1/expiration in the new datum (bet.ak:109-110, 116) — new datum inaccessible (PAS-15(8))
- Join: player2=="" sentinel test and joining_player!=player1/!=oracle conflict-of-interest inequalities (bet.ak:106, 112-113) — equality and disequality ship (=, not (x = y)); the guard needs an empty-bytes literal and none of the evidenced literal forms covers one
- Join: exact pot doubling lovelace_of(output)==2*lovelace_of(input) (bet.ak:115) — no value arithmetic or aggregation (PAS-15(11)/(12)) [CAP:ARITH] [CAP:VALUE-SUM]
- Join/CREATE: valid_before(expiration) (bet.ak:59, 117) — the retired wording denied an upper-bound endpoint (retired form, superseded r32); the EndsBefore upper-bound endpoint is evidenced (CU-136 precedent); the Join arm renders no legs (fail-closed via SignedBy(nobody)), so the bound choice is moot on this arm
- Join: bet-token identity check, input value carries a token under the script's own policy (bet.ak:82-86) — no token inspection, no own-policy accessor (PAS-15(12); PAS-11 DON'T) [CAP:VALUE-SUM]
- ANNOUNCE_WINNER { winner } (bet.ak:125). Redeemer payload winner dropped; winner in {player1, player2} (bet.ak:133-135) unenforceable — the retired wording denied constructor-payload binding (retired form, superseded r32); payload binding is evidenced (CU-022 precedent) but this artifact binds no payload operands in its constr arms; the winner-membership leg stays unrendered for lack of output scan and payout routing (PAS-12)
- AnnounceWinner: joined-state guard player2!="" (bet.ak:137) — the retired wording denied an equality operator (retired form, superseded r32); `=` is evidenced (CU-022/CU-058 precedent) and the artifact renders no joined-state guard; the empty-bytes sentinel literal stays unspellable on this surface
- AnnounceWinner: payout routing — exactly one output, NoDatum, to from_verification_key(winner) (bet.ak:130-131, 138-139) — no output scan (PAS-12, PAS-15(6)); pot size is the spent value, not a datum field, so ValuePaidToAtLeast has no amount operand [CAP:OUTPUT-SCAN]
- VerificationKeyHash -> PaymentKeyHash nominal coarsening (only evidenced key-hash field type; CU-037/CU-029 precedent)
- Three Aiken test blocks and mocktail/vodka/cocktail harness imports not translated (host-language code, A7)
- Net acceptance relation vs source spend entry: neither weaker nor stronger overall — Join strictly stronger (rejects all), AnnounceWinner strictly weaker in the refused pre-conversion body (accepts any oracle-signed settlement with lower bound after datum expiration, regardless of winner identity/joined state/payout routing — evidenced by r27-batteries/CU-007.prefail.json rows accept-announce-valid, reject-announce-diverted-unpaid, accept-join-valid, reject-announce-early, reject-announce-unsigned; no artifact ships); minting entry unrendered

Lane uncertainties for the reviewer: Two judgment calls flagged for the senior review. (1) Purpose token: source is genuinely dual-purpose; I recorded `purpose: spending/minting` (ask's own example; CU-037/CU-061 precedent) rather than CU-005's bare `spending` for the same repo shape — controller may want per-unit consistency across the five languages. (2) AnnounceWinner posture: kept at rung (a) partial expression (oracle signature + strict post-expiry bound) on the CU-005 Settle/CU-041 precedent that expressible legs render; a reviewer could prefer rung (b) fail-closed since the payout-routing legs are load-bearing — header states postures are for the queued senior review. Parse gate not run (lane law L-4/ask: controller verifies); shell 2 carries no era clause so it should route like CU-037/CU-039, unverified here.
- Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(nobody), SignedBy(oracle), StartsAfter(expiration); 2-arm constr dispatch. Verdict battery pairs-3.json CU-007 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 15 contexts.

## lane-90-r31 (ADDENDUM 13(3) corpus ledger)

- RECORDED GAP. The ANNOUNCE_WINNER payout/output guards (bet.ak:125-144:
  single output, NoDatum payout to the winner's key address, winner in
  {player1,player2}, joined bet) are fail-open, value-proven by r31 battery
  CU-007.prefail (artifact ACCEPTS an oracle-signed post-expiry settlement
  whose teaching outputs satisfy none of the source's winner payout checks;
  source REJECTS; default and -O1, pinned pluc). The guard cannot be
  restored on the locked surface (no redeemer, output or value traversal),
  so the artifact now refuses: the honest guard
  AnnounceWinnerPaysWinnerNoDatum[tx;datum] spells the source check with an
  inexpressible operand and `karda check` / `karda compile` refuse with the
  located KARD-E2905 diagnostic; no artifact ships. Battery CU-007-cardano-foundation-template-bet-aiken.json
  re-verifies the refusal (CLAIM-VERIFIED).
