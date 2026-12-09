# LIMITATIONS — CU-027-cardano-foundation-template-price-bet-ai

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Wave 3e-1 (FAITHFUL, ADDENDUM 16): the retired fail-closed form is replaced by the whole validate_bet on the original wire shape (PriceBetDatum Constr 0 [owner, player Option, oracle_vkh, target_rate, deadline, bet_amount], Some = Constr 0 [x] / None = Constr 1 []; Join | Win | Timeout = Constr 0 | 1 | 2 []; price_bet.ak:19-32). The pinned bet.ak is the thin spend entry (bet.ak:8-18); the logic is in lib/price_bet.ak and lib/oracle_datum.ak at the same pinned commit, which are outside the fetched bet.ak bytes and read by their pinned meaning, as in the sibling ports. No validator parameters, no sidecar.
- Strict decode: a missing datum rejects (bet.ak:15); the datum, the Join continuation's datum and the redeemer are each rebuilt (`LIST-DATA` + `CONSTR-DATA`, CU-005 idiom) and compared, with typed fields (bytes owner and oracle, integer target, deadline and bet amount, a well-formed player Option), so an integer redeemer, a fourth constructor, an extra or missing field or a datum that is not a PriceBetDatum reject.
- Raw validity bounds (price_bet.ak:79-82, 124-136, 144-148): the finite endpoint of the interval is compared and the closure flag is never read, so a closed upper bound equal to the deadline (Join) or to the oracle expiry (Win) accepts and an open lower bound equal to the deadline (Timeout) rejects; a non-finite bound in the compared position rejects. The own input is the first input named by the spent out-ref in every arm (:56, :114, :152; none rejects).
- Join (:53-84): the datum has no player; exactly one output at the spent input's FULL address (staking part compared) carries an inline PriceBetDatum with a player who signed and owner, oracle, target, deadline and bet amount unchanged, at least 2 * bet_amount lovelace; the raw upper bound is finite and <= the deadline. Win (:91-138): a player has joined and signed; the FIRST reference input at the oracle SCRIPT credential named by the datum (list.find; a key credential with the same hash does not match, a later oracle is never read) carries an inline OracleDatum whose GenericData price map holds price (key 0) >= target and expiry (key 2) >= the raw upper bound (the first pair with the key; the shared or extended PriceData variant and a missing key reject, extra entries are ignored); some output at the player's stake-less key address carries at least the spent lovelace (one output must cover the pot, a staking part does not match); the raw upper bound is <= the deadline. Timeout (:143-165): the raw lower bound is finite and > the deadline, the owner signed, and some output at the owner's stake-less key address carries at least the spent lovelace; an unjoined bet may be reclaimed. Non-spending purposes reject at the tagged LINKAGE boundary (SPENDING-INFO TAG 1): the source has no other handler.
- Disclosed library reads: the Aiken stdlib helpers (list.find, pairs.get_first, from_verification_key, interval) are not in the fetched file and are read by their documented meaning; lovelace reads take the ada entry of an output Value. Malformed input, output or reference-input shapes fail closed where the source reads them lazily; no battery row feeds one.
- Not a size or cost claim: the default (-O3) compile of this three-arm contract is slow (about three minutes on a loaded host) and emits a large UPLC text (about 265 KB); no on-chain size or execution-unit result is asserted here.
- Net acceptance relation: FAITHFUL. The 70-row original-shaped wire battery (16 accepts, 54 rejects, approved pluc, default and -O1 agreeing) matches the original verdict on every row; zero gap rows. The CAP-09 probe belongs to a different unit and is untouched.

## pascard
- Lane w3d2 (FAITHFUL, Wave 3d-2 zero-PARTIAL sweep, following the adabasic/cardalog FAITHFUL cells): the r27 recorded-gap refusal is retired. The unit renders the whole validate_bet with its Join, Win and Timeout arms (price_bet.ak:34-167, the library behind the thin spend entry bet.ak:8-18) as an authentic PasCard spending program on the original wire shape: PriceBetDatum is Constr 0 with six fields (owner, `option of Bytes` player with Some = Constr 0 / None = Constr 1, oracle_vkh, target_rate, deadline, bet_amount; price_bet.ak:19-26), and the redeemer Join/Win/Timeout is Constr 0/1/2 (price_bet.ak:28-32); the retired sentinel-player flattening and extra price_map field are gone. A missing or malformed spending datum rejects (bet.ak:15). The own input is the first input named by the spent out-ref in every arm. Join (price_bet.ak:53-84): no player yet; exactly one output at the spent address (full address, stake part included) with an inline PriceBetDatum whose player is set and signed, owner/oracle/target/deadline/bet unchanged, lovelace >= 2 * bet_amount, and a finite RAW upper bound <= the deadline. Win (price_bet.ak:91-138): a player joined and signed; the FIRST reference input whose payment credential is the script hash in the datum (list.find) carries an inline OracleDatum (oracle_datum.ak:10-22) whose GenericData price map (`map of Integer to Integer`, first pair per key) has price (key 0) >= target_rate and expiry (key 2) >= the raw upper bound; some output pays the player's stake-less key address at least the spent lovelace; the raw upper bound <= the deadline; SharedData/ExtendedData, a missing key or a non-inline oracle datum reject. Timeout (price_bet.ak:143-165): a finite RAW lower bound > the deadline, the owner signed, and some output pays the owner's key address at least the spent lovelace. Raw bounds are read with `Ctx.TxInfo.Validity as` an Interval record (Bound = Constr 0 [Extended, Closure]); the source compares the endpoint and ignores the closure flag, and rows pin that (an open upper bound at the deadline and an open lower bound at deadline+1 both accept; the open lower bound at the deadline rejects). Any other purpose fails. Result: FAITHFUL, 95 battery rows (29 accept/accept, 66 reject/reject, 0 disclosed; pinned pluc, default and -O1), each guard leg flipped alone (r37-batteries/CU-027.json).
- Lane w3d2 disclosures (no row diverges): the Aiken stdlib helpers (list.has, list.find, pairs.get_first, aiken/interval, from_verification_key) are not in the source cache and are read by their documented meaning (membership, first match, first pair by key, endpoint, stake-less key address). Malformed shapes in inputs, outputs and reference inputs fail closed where the source reads them lazily and are not battery rows. The lib's Aiken unit tests (price_bet_test.ak, oracle_datum.ak:117-195) are not policy.
- (retired form, superseded w3d2) Lane l88 r27 (batch B3, verified centrally):
- (retired form, superseded w3d2) RECORDED GAP (lane l88 r27, ADDENDUM 13(3)): The pre-conversion Win arm is fail-OPEN: any joined-player-signed Win is accepted regardless of oracle price, freshness, payout routing, or deadline (price_bet.ak:91-138), value-proven by r27 battery CU-027.prefail (1 accept-of-reject row at default and -O1, pinned pluc). The honest guard data is the oracle's price map `PriceMap = Pairs<Int, Int>` (oracle_datum.ak:6-7) that Win must read via get_oracle_price (price_bet.ak:109-112) to enforce current_price >= target_rate (price_bet.ak:130). The proposed replacement adds `price_map: Pairs` to PriceBetDatum; the surface has no pair-map type and no reference-input datum read, so `pascard check` and `pascard compile` (default and -O1) refuse with the located diagnostic `CU-027…pascard:147:16: error: [PASC-EP-E013] unknown type 'Pairs'`. The oracle discovery by script credential, freshness check, payout floor, and upper-bound deadline fence stay inexpressible; Join stays fail-closed (56-zero nobody) and Timeout keeps its expressible fence. `pascard parse` still exits 0. R27 battery CU-027.json verifies the refusal (CLAIM-VERIFIED RECORDED-GAP).

- (retired form, superseded w3d2) Join branch fails closed via SignedBy(56-zero const nobody): zero expressible legs and a load-bearing policy (PAS-19(b)); strictly stronger - rejects all, including source-valid joins (liveness loss, disclosed)
- (retired form, superseded w3d2) Join: joined-state guard datum.player == None (price_bet.ak:54) — the joined/unjoined distinction stays outside the artifact’s datum envelope (PAS-15(8))
- (retired form, superseded w3d2) Join: single continuing script output with inline updated datum (56-64) - no output scan or continuing-output datum access (PAS-12, PAS-15(6)/(8)) [CAP:OUTPUT-SCAN]
- (retired form, superseded w3d2) Join: joiner signature reads the CONTINUING datum option.or_else(updated_datum.player,...) (66-70) - not a guard from the spent datum (CU-007 adjudication)
- (retired form, superseded w3d2) Join: unchanged-field checks owner/oracle_vkh/target_rate/deadline/bet_amount (71-75) - new datum inaccessible (PAS-15(8))
- (retired form, superseded w3d2) Join: pot doubling lovelace >= 2 * bet_amount (76) - no value arithmetic or aggregation (PAS-15(11)/(12)) [CAP:ARITH] [CAP:VALUE-SUM]
- (retired form, superseded w3d2) Join/Win: upper-bound fence tx_upper <= deadline (79-82, 133-136) - the upper-bound spelling ships (EndsBefore, CU-136); the Join/Win arms stay dropped on their oracle-datum/price-map legs, so the fence is not instantiated
- (retired form, superseded w3d2) Win: oracle UTxO discovery among REFERENCE inputs by script payment credential == oracle_vkh (96-106) - no reference-input access; gap beyond the PAS-15 register [CAP:REF-INPUT]
- (retired form, superseded w3d2) Win: oracle inline datum decode + price-map read get_oracle_price (109-112; oracle_datum.ak:32-41) - no other-output datum access, no map traversal [CAP:OUTPUT-SCAN] [CAP:LOOPS]
- (retired form, superseded w3d2) Win: settlement condition current_price >= target_rate (130) — the compared price values arrive only through the dropped oracle read above
- (retired form, superseded w3d2) Win: oracle freshness is_oracle_valid(oracle, tx_upper) (124-127; oracle_datum.ak:78-80) - needs the upper-bound endpoint and the oracle datum
- (retired form, superseded w3d2) Win: payout to from_verification_key(player) covering the whole pot (114-122) - no output scan; the pot is the spent value, not a datum field, so ValuePaidToAtLeast has no operand (PAS-12, PAS-15(6)) [CAP:OUTPUT-SCAN] [CAP:VALUE-SUM]
- (retired form, superseded w3d2) Timeout: payout to owner covering the whole pot (152-158) - same spent-value operand gap
- (retired form, superseded w3d2) Option<VerificationKeyHash> player flattened to a plain field + 56-zero unjoined sentinel - datum-ABI change vs the source wire datum, disclosed (PAS-15(8), PAS-21(3))
- (retired form, superseded w3d2) VerificationKeyHash and ScriptHash -> PaymentKeyHash nominal coarsening (only evidenced key-hash type; CU-007/CU-008/CU-029/CU-037 precedent); oracleVkh/targetRate/betAmount declared but never dereferenced
- (retired form, superseded w3d2) snake_case source fields renamed camelCase (PAS-14 ban; CU-031/CU-038/CU-132/CU-210 precedent)
- (retired form, superseded w3d2) Timeout StartsAfter: open-lower-bound arm one tick weaker than the source's raw tx_lower > deadline comparison; closed and non-finite arms exact (PHASE8 validity-view semantics)
- (retired form, superseded w3d2) Aiken test blocks (price_bet_test.ak, oracle_datum.ak:117-195) are host-side harness code; not translated (A7)
- (retired form, superseded w3d2) Net acceptance relation: neither weaker nor stronger overall - Join strictly stronger; Win strictly weaker (player-signed wins accepted regardless of price/freshness/deadline/payout); Timeout strictly weaker (owner-signed post-deadline reclaims accepted without the pot-return floor)
- (retired form, superseded w3d2) Parse gate not run (dune exec pascard -- parse): forbidden for this lane; controller verifies per A5/A6

(retired form, superseded w3d2) Lane uncertainties for the reviewer: Three judgment calls flagged for the queued senior review. (1) Win posture is ladder rung (a) - the expressible player signature renders, per the CU-008 Timeout/Settle precedent - though the oracle settlement legs are load-bearing; a reviewer could prefer rung (b) fail-closed (one-line SignedBy(nobody) swap, CU-007 Join shape). (2) The Timeout source compares the RAW lower bound (tx_lower > deadline; no vodka import in this project, unlike CU-007/008): the surface's effective-bound StartsAfter matches closed and non-finite arms exactly and is one tick weaker only on open lower bounds - disclosed in the header. (3) Lane id w5-cu-0027-pascard derived from the coverage.jsonl convention (w4-cu-0141-pascard shape); controller should reconcile. Parse gate NOT run - forbidden for this lane; controller verifies per A5/A6 (shell 2 should route like CU-007/CU-008). Unit dir created fresh; SOURCE.md/VERIFICATION.md/LIMITATIONS.md are controller-owned and not written by this lane.
- (retired form, superseded w3d2) Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(nobody), SignedBy(player), StartsAfter(deadline), SignedBy(owner); 3-arm constr dispatch. Verdict battery pairs-3.json CU-027 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 17 contexts.
## adabasic

- FAITHFUL (Wave 3d-2, raw validity bounds): the unit is open-world Structured BASIC (`VALIDATOR Bet SPENDING CONTEXT Ctx`) compiled through the shared `Cardano_ir` lowering. The pinned bet.ak is a thin entry (bet.ak:8-18) that rejects a missing datum (bet.ak:15) and calls `validate_bet` (bet.ak:16), whose body is in lib/price_bet.ak and lib/oracle_datum.ak at the same pinned commit. Result: 70-row dual-verdict battery, 16 accept/accept, 54 reject/reject, 0 disclosed, at default and -O1 (approved pluc).
- Schemas: `TYPE PriceBetDatum CONSTR 0` (owner, `OPTION OF ByteString` player, oracle script hash, target rate, deadline, bet amount) decoded with `DIM Datum AS PriceBetDatum = Ctx.Datum`; `CHOICE Action` with `JoinBet`, `WinBet`, `TimeoutBet` (CONSTR 0, 1, 2; the surface refuses the word JOIN, so the three redeemers are spelled with a Bet suffix, the wire tags are the source's). The oracle datum is `TYPE OracleDatum` over `CHOICE PriceData` (SharedData 0, ExtendedData 1, GenericData 2 with a `MAP OF Integer TO Integer`).
- Own input (price_bet.ak:56, :114, :152): each input is decoded as the TxInInfo wire record and matched against `Ctx.OwnRef`; its address and lovelace feed the Join continuation test and the Win/Timeout pot. A missing input rejects, as `expect Some` does.
- Join (price_bet.ak:53-84): the spent datum must be unjoined (player None); exactly one output at the spent address (full address equality); its inline datum decodes as `PriceBetDatum` with a player who signs, unchanged owner, oracle, target rate, deadline and bet amount, at least twice the bet amount in lovelace; the raw upper bound is finite and at most the deadline.
- Win (price_bet.ak:91-138): the player signs; the first reference input whose payment credential is the script hash in the datum is the oracle (a `FOR EACH Ctx.RefInputs` fold, first match kept); its inline datum must be a GenericData OracleDatum with price at least the target rate and an expiry that the raw upper bound does not exceed; `PaysAtLeast` finds one output at the player's key address (no staking part) holding at least the pot; the raw upper bound is at most the deadline. Timeout (price_bet.ak:143-165): the raw lower bound is finite and strictly above the deadline, the owner signs, and some output pays the owner's key address at least the pot.
- Raw validity bounds (new in Wave 3d-2): `DIM Iv AS Span = Ctx.RawValidity` decodes the raw Interval (`Constr 0 [LowerBound, UpperBound]`, each `Constr 0 [Extended, closure]`, Extended = NegInf 0 | Finite t 1 | PosInf 2). price_bet.ak compares the raw finite value (`tx_upper <= limit`, `tx_lower > deadline`) and never reads the closure flag; the artifact does the same, so the former three disclosed one-tick rows (closed upper bound equal to the deadline in Join, closed upper bound equal to the oracle expiry in Win, open lower bound equal to the deadline in Timeout) now match, including the open-lower-bound row the source rejects. A non-finite bound in the compared position fails the finite match and rejects.
- A missing datum or any other purpose rejects (bet.ak:15, no else). Decoding is strict where the source reads fields lazily: an input or output address that is not of the TxInInfo/TxOut/Address wire shape rejects here, and the oracle price map is decoded as integer pairs; ledger-built transactions never carry such shapes and no battery row feeds one.

## karda

- Wave 3d-3 (open-world re-expression): the unit is `PlutusV3.spending[Bet; Action; bet]` with user codecs for PriceBetDatum (Constr 0 [owner, player, oracle_vkh, target_rate, deadline, bet_amount], price_bet.ak:19-26; the Option player as the variant Some = Constr 0 [pkh] / None = Constr 1 []) and PriceBetRedeemer (Join, Win, Timeout = Constr 0..2 [], price_bet.ak:28-32), plus the OracleDatum codec (Constr 0 [price_data] with the PriceData variant and the Int-keyed price map, oracle_datum.ak:10-23). The thin entry (bet.ak:3-16) forwards to validate_bet.
- Raw validity bounds: the source compares the RAW value of a Finite bound regardless of its closure flag (price_bet.ak:78-82,124-127,133-136,144-148), so the artifact decodes `tx.validity` as Data with the Interval/Bound/Extended record codecs and reads `iv.hi.ext` / `iv.lo.ext` (`ub.t`, `lb.t`) directly; an infinite bound rejects. This replaces the closed-integral fence reading (`tx.valid.before` / `tx.valid.from`), which shifted an open bound by one and wrongly accepted open bounds one step beyond the deadline.
- Join (price_bet.ak:53-86): the input datum has no player; the spent input is the input at the ScriptInfo out-ref (`tx.spent`, exactly `find_input`); exactly one output at the input's full address (`tx.out.addr = tx.in.addr @ ii`) with an inline PriceBetDatum that names a player who signs and keeps owner, oracle, target rate, deadline and bet amount; output lovelace at least twice the bet amount; raw upper bound `ub.t <= deadline`. A second input at the same script matches (rows join-two-own-inputs, timeout-two-own-inputs).
- Timeout (price_bet.ak:143-163): raw lower bound `lb.t > deadline`; the owner signs; some output at the owner's bare key address (`tx.out.addr = oa`, the Address record with a KeyCred payment and NoStake) carries at least the input's lovelace (`(tx.out.lovelace >= tx.in.lovelace @ ii)` as a mask, one qualifying output is enough).
- Win (price_bet.ak:91-141): the player is set and signs; the oracle is the FIRST reference input at the oracle script hash, read with the first-match index `tx.ref.datum @ *& (tx.ref.script = d.oracle)` exactly as `list.find` (price_bet.ak:96-107): a later oracle-script reference input is never read (row win-valid-two-oracle-reference-inputs) and an absent one fails the script; its inline OracleDatum decodes; the Generic price map is read by key (0 price, 2 expiry) with per-key option refinement; the price clears the target, the raw upper bound is finite and within both the expiry and the deadline, and an output pays the player at least the pot (rows win-valid, win-valid-price-eq-target).
- Net acceptance relation: the artifact decides all three arms; 62-row original-shaped battery, 19 original accepts, 43 original rejects, 62 MATCH + 0 disclosed DIFFs, 0 wrong-accepts at default and -O1. Claim: FAITHFUL.

Matching off-wire datum shapes: the bare Int datum I 5 is rejected on both sides (verdicts match). The other malformed rows (no datum, redeemer Constr 3 [], bare Int redeemer, minting ScriptInfo) match because both sides reject. No row claims what the source does with extra-field or fewer-field datums or other Option shapes: the artifact decodes them strictly and rejects.

- Validity rows cover closed and open bounds and an infinite upper or lower bound; infinite bounds reject on both sides.
- The source's three Aiken test blocks, oracle_datum.ak helpers and the mocktail imports are host-side code with no on-chain representation.
- `karda compile` exit 0 at default and -O1; `karda check` exit 0.
- (retired form, superseded w3d3c2) The earlier form required a unique oracle-script reference input and rejected a Win with two (row win-valid-two-oracle-reference-inputs, then a disclosed fail-closed DIFF); the first-match index removes that difference.

## cardalog

- Join leg fail-closed (CLG-17 b, CU-007 JOIN posture): player==None sentinel (price_bet.ak:54), continuing-output exact-one at script address (59-61), new-datum inline decode (63-64), updated-player + joining-signer (67,70), five-field preservation (71-75), pot doubling (76), tx-upper<=deadline (79-82) — no output/new-datum/value/upper-bound constructs; join_tag(0) kept, no clause selects it.
- Win leg fail-closed (CLG-17 b, CU-008 Timeout posture): oracle reference-input selection by script-hash credential (96-108), oracle inline datum + nested PriceData/price-map extraction (109-112; oracle_datum.ak:10-17,32-41), price>=target (130), oracle validity at tx upper (124-127), payout>=pot to player (117-122), tx-upper<=deadline (133-136); expressible residue is the player signature alone, which would authorize an adversarial drain — win_tag(1) kept, no clause selects it.
- Timeout payout check gapped: output to from_verification_key(owner) with lovelace>=spent value (price_bet.ak:152-158) — no output enumeration, value, address-derivation or lovelace-of relation; leg is strictly wider than source on payout routing/amount.
- Timeout lower-bound fence one tick wider on the open-finite corner: the source compares the RAW lower bound (`tx_lower > deadline`, price_bet.ak:144-148, ignoring the Bound inclusivity flag) while `From > Deadline` reads the closure-normalized effective bound — tx_validity_start maps an open bound L to L+1 (Phase 8 closed `t` / open `t + 1` rules; CLG-16), so an open lower bound at exactly the deadline passes here and is rejected by the source's raw comparison; closed finite and non-finite arms exact (relation failure = the source's `_ -> False`); the locked surface exposes no closed/open distinction (CLG-07, CLG-15) — the same 1 ms boundary-slack class CU-042/CU-112 record, mirroring the cabol/pascard/karda entries for this unit.
- No upper-bound validity relation on the locked surface (CLG-07/CLG-15): Join/Win `tx_upper <= deadline` and oracle-validity-at-tx-upper unspellable (CU-007/CU-008 mirror gaps recorded).
- No reference-input, output-enumeration, own-input-address, output-datum, value/lovelace-of, from_verification_key, or map-lookup relations attested (LD-D1; the CU-084/CU-088 sweep) — the oracle verdict path is fully gapped; oracle_datum.ak never imported (no clause consumes it).
- Datum schema modules (cardano_plutus_v3, price_bet_datum_v1) are lane-declared, not yet resolvable products (A6 accepted-pending-route, CLG-15).
- Redeemer tag dispatch over tx_redeemer_constr/1 is pre-lock attested only (FC05/FC06 dispatch), pending-route; artifact is locked-form accepted-pending-route per A6.
- Scalus twin CU-028 state is not field-compatible (PricebetState(owner,player,deadline,exchangeRate), oracleScriptHash a validator param, Win(oracleOut) redeemer — PricebetValidator.scala:14-42); controller reconciliation noted in header.

Lane uncertainties for the reviewer: 1) Timeout fence `From > Deadline` boundary semantics vs the source's raw `tx_lower > deadline`: closed finite and non-finite arms exact (Phase 8 fc01-cardalog: tx_validity_start/2 fails on infinite/malformed lower bounds = the source's non-Finite -> False arm); the open-finite arm is one tick wider at exactly the deadline (open L -> L+1, CLG-16) — disclosed in the artifact header and the entry above (round-1 review F-1 correction); residual: whether the product relation implements the authority's closed-t/open-t+1 rules exactly (both arms) is a controller post-lock verification matter (A6). 2) Timeout posture is rung (a) expressible-subset (the signer is the source leg's own payee, CU-041 clawback treatment), deliberately contrasted with Win's fail-closed (adversarial player, CU-008 Timeout posture); a reviewer preferring CU-008's stricter Timeout posture would flip one leg. 3) The `nothing` spelling for the player option is cited from CU-088's header record, not exercised in any clause. 4) Lane id w5-cu-027-cardalog follows the W4 spelling convention (w4-cu-0146-cardalog); no W5 cardalog artifact existed yet to copy. 5) No builds/parsers/compilers were run in-lane (work-order law); accepted-pending-route per A6 — the controller verifies the route.


## R4RI reference-input census record (2026-10-13, lane R4RI)
The unit's reference-input-access bullets (the goal SS0.4 class;
census: 135 class bullets across 26 units this wave — seed patterns
plus the 13 hand-verified loose-spelling INs, all adjudications in the
lane report):

- pascard #8: - Win: oracle UTxO discovery among REFERENCE inputs by script payment credential == oracle_vkh (96-106) - no reference-input access; gap beyond the PAS-15 register
- adabasic #1: - Reference-input enumeration, transaction-output/value inspection, address-to-key resolution, Option operations, and validity upper-bound views are unexpressible on the locked surface (ABA-08/13/20); the oracle read (oracle_datum.ak), both payout-routing legs, and Join's continuing-output/updated-datum discipline are recorded gaps.
- karda #4: - Win price leg (reference-input find by oracle script-hash credential, inline OracleDatum decode, price-map key 0, price >= target_rate, price_bet.ak:96-112,130) inexpressible: no reference-input, credential, or output views (KRD-15(6)).
- cardalog #2: - Win leg fail-closed (CLG-17 b, CU-008 Timeout posture): oracle reference-input selection by script-hash credential (96-108), oracle inline datum + nested PriceData/price-map extraction (109-112; oracle_datum.ak:10-17,32-41), price>=target (130), oracle validity at tx upper (124-127), payout>=pot to player (117-122), tx-upper<=deadline (133-136); expressible residue is the player signature alone, which would authorize an adversarial drain — win_tag(1) kept, no clause selects it.
- cardalog #6: - No reference-input, output-enumeration, own-input-address, output-datum, value/lovelace-of, from_verification_key, or map-lookup relations attested (LD-D1; the CU-084/CU-088 sweep) — the oracle verdict path is fully gapped; oracle_datum.ak never imported (no clause consumes it).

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

## R4-MO map-operations posture (2026-10-13, lane R4MO)

- The two cabol map-entry bullets' named missing form is LANDED (R4-MO
  census-class ship): `CALL "map-value-of-key"` reads an entry by key Data
  from a Plutus Map operand (strict — an absent key fails the transaction),
  `map-contains-key` / `map-entry-count` are the checked membership / size
  probes, and `data-as-integer` / `data-as-bytestring` unwrap raw Data
  values. The WIN arm's price leg (entry key 0) and freshness leg (entry
  key 2) are expressible as keyed reads of the datum-carried price map
  (declared `MAP-OF INTEGER TO INTEGER` at the datum field, or a raw-Data
  operand + `data-as-integer`).
- Value-level evidence: `test/test_call_cps.ml`
  `test_mo_price_map_accepts_concrete_entries` / `_rejects_below_floor` /
  `_rejects_stale_timestamp` / `_strict_lookup_fails_closed_on_missing_key`
  exercise exactly the key-0/key-2 reads on concrete V3 maps through the
  reference evaluator (branch family/r4mo-res01; suite green 2026-10-13).
- The artifact stays byte-frozen (accepted row). The WIN arm's remaining
  legs (reference-input selection by script-hash credential, inline
  OracleDatum decode) belong to the reference-input census class and stay
  recorded there.
- No artifact byte change — correct posture: the record sharpens the
  bullets' named missing form ("no map-entry probe exists") to the landed
  probes.
