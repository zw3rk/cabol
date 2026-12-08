# LIMITATIONS — CU-028-cardano-foundation-template-price-bet-sc

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Beacon NFT leg (source :116-126, quantityOf(oracleScriptHash,"ORACLE")==1) has no reference-input value probe — lane 53 confirmed a forged datum at the probe hash ACCEPTs and fail-closed the WIN arm (CBL-28 rung b, `REJECT BECAUSE "WIN CHECKS CANNOT BE VERIFIED"`); forged datums now reject. — R5 narrowing: the folds CALL "value-spent-of-asset", CALL "sum-reference-input-value-of-asset" and CALL "value-of-input-asset" EXIST and compile, so the gap is honestly the positional single reference-input read CALL "value-of-reference-input-asset" (Unknown function; probe CAP-09), not the absence of every value probe.
- Oracle-input redeemer index (:110) unenforceable: probe selects by script hash, not index — moot, since WIN rejects every invocation regardless of index (lane 53 r2).
- Address equality (lane 53 r2): JOIN matches the whole Address (payment and staking credentials) with data-equals over the outref-identified own input's resolved address — exactly the source's :65-69 filter; the CU-008/CU-050 payment-only disclosure no longer applies to any kept arm.
- WIN's negated deadline fence corner is unreachable: every WIN rejects (lane 53 r2), so the non-finite-lower-bound corner accepts nothing.
- Fixed-width arithmetic corners: cross products and probe-read times in S9(18) COMP-5 vs source BigInt.
- Spent-datum inline-vs-hashed indistinguishable (source has no inline requirement there; continuation and oracle inline requirements ARE enforced by the probes).
- Mint/cert/other purposes: source is spending-only; non-spending invocations reject at the TAG 1 boundary.
- Net acceptance relation (CBL-28, lane 53 r4): strictly STRONGER than the source on WIN — the beacon leg (quantityOf === 1) has no value probe, so lane 53 confirmed the forgery (CU-028.mismatch-tag1: player-signed WIN, forged oracle datum at the probe hash, in-window timestamp, above-target rate, no beacon anywhere; source :116-126 rejects, artifact accepted cpu35065112/mem121368) and fail-closed the arm (`REJECT BECAUSE "WIN CHECKS CANNOT BE VERIFIED"`) — no weaker WIN path remains (no oracle-index, out-of-range-index, timestamp or rate corner accepts). Exact on JOIN for every established leg (verified: valid JOIN accepts; wrong-staking, decoy-empty-hash, unsigned, wrong-signer, player-unset, half-value and hashed-datum continuations reject; an extra same-address input still accepts, as the source does) and on TIMEOUT on every value leg and datum field kind; strictly stronger on datum tag/arity (pinned Scalus 0.18.2 derived decoder ignores the case-class tag and trailing fields while the spending boundary requires tag 0 with exactly four fields). Join and Timeout are nullary: both sides check the enum tag and both ignore trailing redeemer fields (lane vectors CU-028.sweep-join/timeout-redeemer-extra accept, as the source does) — no verdict turns on redeemer arity.

Lane uncertainties for the reviewer: one posture judgment resolved by lane 53 — rung (b) fail-closed on WIN (the CU-117 lineage) replaces the prior rung (a), since the confirmed forgery vector shows accepting would pay an unentitled player. Lane 53 r2 restores rung (a) on JOIN: the own input is identified by the spending ref (not the WS-OWN-HASH placeholder, which no arm consults anymore) and the continuation by whole-Address data-equals; the oracle-input selection deviation is unreachable behind the WIN reject. Fixed-width S9(18) COMPUTE cross multiplication can overflow where the source's BigInt cannot (CU-056 accepted the same spelling).


## pascard

- Lane w3d2 (FAITHFUL, Wave 3d-2 zero-PARTIAL sweep, following the adabasic FAITHFUL cell): the r27 recorded-gap refusal is retired. The unit renders the whole PricebetValidator.spend (PricebetValidator.scala:47-154) as an authentic PasCard spending program on the original wire shape. The validator parameter is the Data PricebetConfig (Constr 0 [oracleScriptHash], :14-17,56), passed as a `Data` script parameter through the sidecar r37-batteries/CU-028.params.json (script hash 55..55) and decoded in the body; the spending datum PricebetState is Constr 0 [owner, `option of Bytes` player, deadline, Rational Constr 0 [num, den]] (:30-36), a missing or malformed datum rejects (:54); the redeemer is Join = Constr 0, Win(oracleOut) = Constr 1, Timeout = Constr 2 (:39-42). The own input is the first input named by the spent out-ref (:57). Join (:60-99): no player yet; exactly one output at the spent address (full address, stake included) with exactly twice the spent lovelace and an inline PricebetState whose player is set and signed, owner and deadline unchanged and the rate equal by cross-multiplication. Win (:101-145): a player joined and signed; `not StartsAfter(Validity, deadline)` (!isEntirelyAfter); the reference input at the redeemer's index (a counted loop over the reference inputs; negative or out-of-range selects nothing and rejects) is at the oracle script credential from the parameter, holds the ORACLE beacon at quantity one under that policy, carries an inline OracleState whose timestamp the range lies strictly after and whose rate exceeds the bet rate by cross-multiplication. Timeout (:147-152): the owner signed and the range starts strictly after the deadline. Any other purpose fails. Result: FAITHFUL, 88 battery rows (26 accept/accept, 62 reject/reject, 0 disclosed; pinned pluc, default and -O1), each guard leg flipped alone (r37-batteries/CU-028.json).
- Lane w3d2 disclosures (no row diverges): `OracleState` is declared outside the pinned file (:129 names pricebet.OracleState; the sibling OracleValidator.scala is not in the cache) and the Scalus `Rational` Eq/Ord (:96-99,141-145) are library code: the artifact reads the oracle datum as Constr 0 [timestamp, Rational] and compares rates by cross-multiplication, and rows keep denominators positive and feed no zero denominator. `isEntirelyAfter` is Scalus library code (scalus ea3f939bdc3b, v1 Contexts.scala) reproduced exactly by `StartsAfter` (closed, open and infinite lower bounds are rows). The artifact decodes no input other than the spent one and the indexed reference input. The source overrides only spend (:45), so the other purposes reject through the cast.
- (retired form, superseded w3d2) Lane l88 r27 (batch B3, verified centrally):
- (retired form, superseded w3d2) RECORDED GAP (lane l88 r27, ADDENDUM 13(3)): The pre-conversion Win arm is fail-OPEN: any player-signed Win is accepted at any time with no oracle evidence (PricebetValidator.scala:101-145), value-proven by r27 battery CU-028.prefail (1 accept-of-reject row at default and -O1, pinned pluc). The honest guard is the source's validator parameter `PricebetConfig(oracleScriptHash: ByteString)` (PricebetValidator.scala:14-17, consumed at :56 and :114): the trusted oracle's script hash that authenticates the reference input (:110-126). The proposed replacement declares `oracleScriptHash: ByteString` as a script parameter; the surface admits only PaymentKeyHash, Integer, or Data parameters, so `pascard check` and `pascard compile` (default and -O1) refuse with the located diagnostic `CU-028…pascard:144:55: error: [PASC-EP-E005] unknown script parameter type 'ByteString'`. The reference-input read, beacon check, oracle datum read, timestamp fence, and cross-multiplied rate comparison stay inexpressible; Join stays fail-closed (56-zero nobody). `pascard parse` still exits 0. R27 battery CU-028.json verifies the refusal (CLAIM-VERIFIED RECORDED-GAP).

- (retired form, superseded w3d2) Join accepts nothing (strictly stronger, liveness loss): 56-zero nobody signature placeholder plus unjoined-datum decode failure (PAS-19(b)/PAS-21(3), CU-007/CU-008 precedent)
- (retired form, superseded w3d2) Win strictly weaker on the refused body's ABI datum class (evidenced by r27-batteries/CU-028.prefail.json rows accept-Win-valid, reject-Win-low-rate, accept-Join-valid); no artifact ships: any player-signed tx accepted at any time; deadline fence (negated isEntirelyAfter), reference-input view [CAP:REF-INPUT], credential equality, beacon-NFT quantityOf [CAP:VALUE-SUM], oracle inline datum [CAP:OUTPUT-SCAN], oracle-timestamp fence, and Rational cross-multiplication [CAP:ARITH] all stay unrendered (two gaps beyond the PAS-15 register: negated lower-bound validity spelling; reference-input access).
- (retired form, superseded w3d2) Timeout exact on joined datums (SignedBy(owner) + STRICT StartsAfter); strictly stronger on unjoined datums (None-shaped player fails decode, killing the source-accepted unjoined reclaim)
- (retired form, superseded w3d2) Win redeemer payload (oracle input index): fields bind via constr (CU-022 precedent); the index use needs reference-input reads [CAP:REF-INPUT]
- (retired form, superseded w3d2) Validator parameter PricebetConfig(oracleScriptHash) stays unmapped - both consumption sites need reference-input reads and beacon value checks [CAP:REF-INPUT] [CAP:VALUE-SUM], so neither PAS-21(3) relocation nor placeholder has any use.
- (retired form, superseded w3d2) Rational exchange_rate declared but never dereferenced; Option[PubKeyHash] player flattened (PAS-15(8)); PosixTime->Integer (PAS-15(10)); PubKeyHash->PaymentKeyHash nominal coarsening
- (retired form, superseded w3d2) Inline-vs-hashed datum distinction not expressible (CU-040 record); source require(<msg>) error strings dropped (PAS-07); OracleBeaconName/error vals unrendered (PAS-15(7))
- (retired form, superseded w3d2) Whole-artifact net acceptance relation: neither weaker nor stronger (stronger on Join and unjoined decode classes, weaker on Win)
- (retired form, superseded w3d2) Parse gate not run by the lane (L-4: lanes never run parsers/builds); controller owns A5/A6 verification

(retired form, superseded w3d2) Lane uncertainties for the reviewer: 1) The Option-flattening of player is the judgment call a reviewer should adjudicate: CU-006 flattened highestBidder without discussing decode, but here I explicitly disclose that source-wire Option-shaped datums (Constr payloads at field 1, both Some and None) fail the typed decode, so against source-wire datums the artifact rejects where the source accepts; the alternative (dropping the field) would shift later datum positions. Per-branch net relations in the header account for both comparison classes. 2) Win posture is rung (a) expressible-subset (signature only) with the deadline+oracle legs dropped-weaker, mirroring CU-008 AnnounceWinner rather than rung (b); the player signature is the branch's own authorization anchor. 3) Timeout guard order follows source order (signature then fence), unlike CU-008's reversed order - conjunction is order-insensitive. 4) Program name CardanoFoundationTemplatePriceBetSc derives from the truncated unit slug per PAS-14 (no work-order pin existed). 5) exchange_rate uses the accepted corpus snake_case convention for multiword fields (highest_bidder x5, end_time x3). Parse gate not run (L-4) - controller verifies; locked forms accepted-pending-route per A6.
- (retired form, superseded w3d2) Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(nobody), SignedBy(player), SignedBy(owner), StartsAfter(deadline); 3-arm constr dispatch. Verdict battery pairs-3.json CU-028 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 17 contexts.
## adabasic

- Wave 3a re-expression (ADDENDUM 13(3)): the unit is open-world Structured BASIC (`VALIDATOR Pricebet SPENDING CONTEXT Ctx`), compiled through the shared `Cardano_ir` lowering. The v0.1.0 closed-world spelling and its recorded gap are retired. Class: FAITHFUL on the battery (59 rows: 14 accept/accept, 45 reject/reject, 0 disclosed; approved pluc, default and -O1). The premises below bound that claim.
- The validator parameter `PricebetConfig(oracleScriptHash)` (PricebetValidator.scala:14-17, :56) is `PARAMETER OracleScriptHash AS ByteString`: the instance hash travels in the `--params` deployment sidecar and the compiled instance takes a bare ScriptContext. The source applies the same hash as the Data parameter `Constr 0 [B hash]`; that is a deployment-side difference and appears in no row.
- Datum and redeemer are user schemas: `PricebetState` (owner, `Option` player, deadline, `Rate` = Rational as `Constr 0 [num, den]`; PricebetValidator.scala:30-36) read from the ScriptInfo datum (PricebetValidator.scala:54, missing datum rejects), and `Action` (Join = Constr 0 spelled `PlayerJoins` because JOIN is a refused SQL word on this surface, Win(oracleOut) = Constr 1, Timeout = Constr 2; PricebetValidator.scala:39-42). Rates compare by cross-multiplication (PricebetValidator.scala:96, :142), so 6/4 equals 3/2.
- Join (PricebetValidator.scala:60-99): the player slot is empty, exactly one output sits at the spent address (stake part included), doubles the lovelace, carries an inline new state whose player is defined and signed and whose owner, deadline and rate are unchanged. Win (PricebetValidator.scala:101-145): the player is defined and signed, the validity range does not start after the deadline, and the reference input selected by `OracleOut` (`FOR EACH RefIn AT Ix`) sits at the parameter script hash, holds quantity 1 of the `ORACLE` beacon under that policy, has an inline `OracleState`, a timestamp the validity range lies strictly after, and a rate strictly above the bet rate. Timeout (PricebetValidator.scala:147-152): the owner signed and the validity range starts strictly after the deadline. The own input is looked up before the action dispatch (PricebetValidator.scala:57).
- Premise 1: `OracleState` is declared outside the pinned file (PricebetValidator.scala:129 names `pricebet.OracleState`; the sibling OracleValidator.scala holds it). The artifact and the battery read it as `Constr 0 [timestamp, Constr 0 [num, den]]`, the shape the unit's other artifacts record; the Win verdicts rest on that shape.
- Premise 2: the source overrides only spend (PricebetValidator.scala:45); the minting, rewarding, certifying and proposing rows record the Scalus base behaviour (reject), which lives outside the pinned file. The artifact rejects those purposes through its SPENDING purpose constraint.
- Decoding strictness (stated here, not exercised by the battery): the artifact decodes every input of the transaction as a `TxInInfo` while looking for the spent one; only the reference input selected by the index is decoded. The source compares out-refs and reads values lazily. Ledger-built transactions are well formed, so the verdicts agree on every ledger-reachable shape.
- The battery keeps denominators positive and does not feed a negative oracle index (PricebetValidator.scala:110 `at`), and does not feed a missing own input to Win or Timeout.
- Validity fences use the exact Plutus V3 integral semantics of `VALIDITY_STARTS_AFTER`; boundary battery rows use closed finite bounds, where the fence coincides with `isEntirelyAfter`. The source's `!isEntirelyAfter` on an infinite lower bound is `NOT VALIDITY_STARTS_AFTER` here (true on both sides).

## karda

- Wave 3d-3 (open-world re-expression): the unit is `PlutusV3.spending[Bet; Action; bet]` with user codecs for PricebetState (Constr 0 [owner, player, deadline, exchangeRate], PricebetValidator.scala:30-36; the Option player as the variant Some = Constr 0 [pkh] / None = Constr 1 [] and the Rational as Constr 0 [num, den]) and Action (Join = Constr 0 [], Win(oracleOut) = Constr 1 [I], Timeout = Constr 2 [], scala:39-42). The oracle script hash (the PricebetConfig parameter, scala:14-17) and the beacon name ORACLE (scala:159) are instance literals.
- Join (scala:60-99): the input datum has no player; the spent input is the input whose out-ref is the ScriptInfo's spent out-ref (`tx.spent`, exactly the source's findOwnInputOrFail, scala:56); exactly one output at the input's full address (`tx.out.addr = tx.in.addr @ ii`); output lovelace exactly twice the input lovelace; the new datum is an inline PricebetState with a player who signs, the same owner and deadline, and an exchange rate equal by cross-multiplication (RationalEq). A second input at the same script matches (row join-two-own-inputs).
- Win (scala:101-145): a player is set and signs; `~(tx.valid.from > deadline)` (not entirely after the deadline; an infinite lower bound passes this leg as in the source); the oracle is the reference input the redeemer index names, read with the positional index `tx.ref.datum @ ri` (`.at(index)`, scala:111; an index out of range or negative fails the script as the source does, row win-index-out-of-range); that input must sit at a script credential equal to the oracle script hash (`(tx.ref.script @ ri) = oracleHash`, scala:112-116; a key address or another script rejects, rows win-oracle-key-address, win-oracle-wrong-script) and hold the beacon token exactly once (`PlutusV3.valueOf[tx.ref.val @ ri; oracleHash; beacon] = 1`, scala:123-127); its inline OracleState timestamp lies strictly before the validity start (`tx.valid.from > timestamp`, the Scalus isEntirelyAfter) and its rate exceeds the bet rate by cross-multiplication. Two genuine beacon oracles are decided by the index like the source (rows win-valid-two-beacon-oracles, win-valid-second-index, win-valid-beaconless-twin-indexed, win-index-names-decoy).
- Timeout (scala:147-152): owner signs and `tx.valid.from > deadline`.
- Net acceptance relation: the artifact decides all three arms; 64-row original-shaped battery, 18 original accepts, 46 original rejects, 64 MATCH + 0 disclosed DIFFs at default and -O1. Claim: FAITHFUL.

Matching off-wire datum shapes: the bare Int datum I 5 is rejected on both sides (verdicts match). The other malformed rows (no datum, redeemer Constr 3 [], Win without its index, bare Int redeemer, minting ScriptInfo) match because both sides reject. No row claims what the source does with extra-field or fewer-field datums, other Option or Rational shapes, or zero and negative rational denominators: the pinned Scalus library source is not in the cache and the artifact decodes them strictly and rejects.

- Validity rows cover closed and open lower bounds and NegInf lower bounds; the comparisons match the Scalus isEntirelyAfter definition (closed t < L, open t <= L), which is the Karda `tx.valid.from >` fence.
- The source's inline error strings, the Scalus test file and the off-chain transaction builders are host-side code with no on-chain representation.
- `karda compile` exit 0 at default and -O1; `karda check` exit 0.
- (retired form, superseded w3d3c2) The earlier form required the oracle to be the unique beacon-carrying oracle-script reference input and rejected a Win with two genuine beacon oracles (row win-valid-two-beacon-oracles, then a disclosed fail-closed DIFF); the positional index removes that difference.

## cardalog

- Wave 3d-3 open-world re-expression (FAITHFUL, 62 rows: 14 accept, 48 reject, 0 disclosed; default and -O1). The v0.1.0 recorded gap (CAP-REFINPUTS, CAP-DATUM-PRODUCT, unwritten `pricebet_state_v1`) is retired.
- The oracle script hash (PricebetConfig, PricebetValidator.scala:14-17, :56) is `:- param(oracle_script_hash, script_hash)` in the `--params` sidecar. PricebetState, Action, Rational, Option[PubKeyHash] and OracleState are `:- data` schemas; the datum and redeemer decode strictly.
- The spent input is bound with `own_out_ref/3` + `tx_input/3` for every action (:57). Join counts outputs at the spent full address with `count_all` over `tx_output/3` (exactly one; every output counts) and compares lovelace, owner, deadline and rate (cross multiplication) as in :60-99.
- Win reads the oracle with `tx_ref_input/3` at the redeemer index (:110), `out_script_hash/2` (:111-115), `out_asset/4` for the ORACLE beacon at quantity one (:122-126) and an inline `oracle_state` (:128-131). Timeout and Win use `validity_starts_after/2` for `isEntirelyAfter` (strict lower > t for closed finite bounds; open or unbounded lower bounds follow the family open-lower-bound ruling).
- `OracleState` is declared outside the pinned file (:129 names pricebet.OracleState); it is read as Constr 0 [timestamp, Rational] with positive denominators. Other purposes have no clause (only spend is overridden, :45).

## R4RI reference-input census record (2026-10-13, lane R4RI)
The unit's reference-input-access bullets (the goal SS0.4 class;
census: 135 class bullets across 26 units this wave — seed patterns
plus the 13 hand-verified loose-spelling INs, all adjudications in the
lane report):

- cabol #1: - Beacon NFT leg (source :116-126, quantityOf(oracleScriptHash,"ORACLE")==1) has no reference-input value probe — dropped, disclosed in banner; forged datums at the oracle address become acceptable.
- pascard #2: - Win strictly weaker on the artifact-ABI datum class: any player-signed tx accepted at any time; deadline fence (negated isEntirelyAfter), reference-input view, credential equality, beacon-NFT quantityOf, oracle inline datum, oracle-timestamp fence, and Rational cross-multiplication all inexpressible (two new gaps beyond the PAS-15 register: negated lower-bound validity spelling; reference-input access)
- adabasic #2: - Win oracle authentication entirely unexpressed: reference-input access (:110), Win index payload (ABA-20), script-credential match vs oracleScriptHash (:111-115), beacon NFT quantity (:117-126), 'ORACLE' constant literal (ABA-16), oracle datum read (:128-131, OracleState), timestamp-in-range (:133-138), cross-multiplied rational comparison (:140-145); net weaker on this leg
- karda #4: - Win remaining legs need unsanctioned views: Option-typed player authorization (:103-105), redeemer-indexed reference input (:110), script-credential match against the parameter (:111-115), beacon-NFT quantityOf (:117-126, OracleBeaconName constant kept as contract, not code), inline oracle datum (:128-131), oracle-timestamp entirely-after fence (:133-138), cross-multiplied Rational comparison (:140-145) (KRD-15(5)/(6)).
- cardalog #2: - Win leg fail-closed (CLG-17(b)): reference-input selection by index, script-credential check, beacon-NFT quantityOf, oracle OracleState decode, oracle-timestamp fence and cross-multiplied rate comparison inexpressible; player-isDefined guard unattested (Some/None field discrimination, CU-006).
- cardalog #4: - Win redeemer payload oracleOut (reference-input index) unreachable - tag-only redeemer decode on this surface (CU-008 record).

Per-language terminal state of the class in this unit (ship-or-record,
WO-R4C-RI; the class = presence/count/fold over the reference-input set):

- cabol — census form LANDED this wave: presence/count
  `count-tx-reference-inputs` / `count-tx-reference-inputs-at-script`
  join the existing fold (`sum-reference-input-value-of-asset`), reads
  (`read-reference-input-datum-field-{int,bytes,data}`) and the
  token-keyed `SELECT ... REFERENCE-INPUT ... CONTAINING ASSET`
  selection (CBL-44 proposal; value-level tests in
  test/test_call_cps.ml). This artifact keeps its recorded posture and
  its bytes; the reference-input census legs of the bullets above are
  surface-expressible as of this landing, and every other named
  co-blocker stands as recorded.
- karda — census form LANDED this wave: the `reference_inputs`
  checked-view domain (KRD-31 proposal) —
  ``tx[`reference_inputs;`count_at(party)]``,
  ``tx[`reference_inputs;`lovelace_at(party)]``,
  ``tx[`reference_inputs;`asset_at(party;cs;tn)]``, and the party-less
  fold ``tx[`reference_inputs;`asset(cs;tn)]`` (read, never spent).
  Reference-input DATUM reads stay recorded (the datum views are
  outputs-only; unblocking: the datum-view extension over the
  reference side). This artifact keeps its recorded posture and its
  bytes; other named co-blockers stand as recorded.
- pascard — RECORDED: the missing form is a `Context.Tx.`
  reference-inputs guard on the PAS-24 value-predicate idiom (e.g.
  `ReferencesScriptAtLeast(cred, n)`); the teaching fixture hard-codes
  the reference-input side empty (field 1 of
  `Sc_fixture.data_txinfo_stub`, src/kernel/sc_fixture.ml) and the
  shared kernel builder is outside a lane's ACL, so the form cannot be
  value-verified this wave. Unblocking: the fixture parameter
  (substrate item) plus the predicate-family extension.
- adabasic — RECORDED: ABA-08 pins context access to
  `Ctx.Signers`/`Ctx.ValidityStart`; the missing form is an ABA-25-family
  REQUIRE predicate over reference inputs (e.g.
  `REFERENCE_INPUTS_AT_SCRIPT_AT_LEAST(cred, n)`); the same shared
  Sc_fixture unblocking as pascard applies.
- cardalog — RECORDED: the missing form is the reference-input relation
  family on the XR/ML reserved-relation idiom
  (`tx_reference_input(script_hash::out)` semidet +
  `reference_input_count(integer::out)` det) with the
  `?reference_inputs` analyze-fixture threading — a carrier design at
  the ML/XL relation-lane scale. Unblocking: a future relation-family
  lane.

- Lane 90 r31 (ADDENDUM 13(3) corpus ledger): RECORDED GAP. The Join legs (continuation-output filtering, lovelace doubling, inline updated datum, Option-player reads) and the Win legs (oracle UTxO selection, credential match, beacon NFT, timestamp, cross-multiplied rate) need output/reference-input/value traversal and Option reads (KRD-15(5)/(6)); the Timeout guard stays verbatim in the converted body but the unit refuses as a whole. Battery CU-028-cardano-foundation-template-price-bet-sc.prefail proves the gap against the pre-gap form (CLAIM-NOT-VERIFIED, default and -O1, pinned pluc); battery CU-028-cardano-foundation-template-price-bet-sc.json re-verifies the refusal (CLAIM-VERIFIED, KARD-E2905 PricebetJoinLocksDoubledPot).
