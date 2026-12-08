# LIMITATIONS — CU-139-plutus-apps-use-case-simple-escrow

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- Wave 3c-3 re-expression (ADDENDUM 13(3)): the unit is open-world Structured BASIC (`VALIDATOR Escrow SPENDING CONTEXT Ctx`) compiled through the shared `Cardano_ir` lowering; the recorded gap is retired. Result: PARTIAL, 42 battery rows (14 accept/accept, 26 reject/reject, 2 disclosed; approved pluc, default and -O1). The class is PARTIAL because of the two disclosed rows below, and because the original is a Plutus V2 script (SimpleEscrow.hs:33,106) whose verdicts are source-derived oracles fed on the V3 wire, not executions of the original.
- The datum is `TYPE Escrow CONSTR 0` over the four EscrowParams fields in source order (SimpleEscrow.hs:48-58, unstableMakeIsData at :184): payee as raw bytes, paying and expecting as `MAP OF Data TO MAP OF Data TO Integer` Values, deadline as `PosixTime`. The redeemer is `CHOICE Action` (Redeem Constr 0, Refund Constr 1, SimpleEscrow.hs:67-68,186): any other constructor or a non-constructor rejects, and non-spending purposes fail the SPENDING context (SimpleEscrow.hs:106).
- Redeem (SimpleEscrow.hs:112-118) is `REQUIRE VALIDITY_ENDS_BEFORE(Ctx.Validity, D.Deadline)` for `deadline `after` txInfoValidRange` (:114; plutus Interval.after, outside the pinned bytes) and `REQUIRE PaidAtLeast(Ctx.Outputs, D.Payee, D.Expecting)` for `valuePaidTo txInfo payee `geq` expecting` (:116). PaidAtLeast is a nested `FOR EACH` over the expecting Value summing `OUTPUT_LOVELACE` (the empty-name Ada entry) or `OUTPUT_ASSET` over every output paid to the payee's public-key credential, and requires each (currency, token) total to reach the expected quantity; script-credential outputs do not count. Redeem reads no signature (:112-118).
- Refund (SimpleEscrow.hs:119-126) is `REQUIRE D.Payee IN Ctx.Signers` (:121) plus `VALIDITY_STARTS_AT_OR_AFTER(Ctx.Validity, D.Deadline)` for `(deadline - 1) `before` txInfoValidRange` (:123; plutus Interval.before). The commented-out duplicate of the refund-too-early check (:125) and the traceIfFalse labels (:117-118, :124, :126) are not translated.
- Disclosed difference 1 (open lower bound, LD-A3): for a Refund range whose open lower bound is the point one before the deadline the source compares the raw point (:123) and rejects, while the artifact reads an open lower bound as t+1 and accepts; ledger-unreachable (the decided open-lower-bound ruling). The row with an open lower bound at the deadline itself agrees on both sides.
- Disclosed difference 2 (unread datum field): a datum whose `paying` field is not a Value (an integer) is rejected by the source's typed decode (:52,:184) although validate never reads paying, while the artifact never decodes the unread field and accepts (the decided decoding-strictness ruling for unread data). A non-Value `expecting` rejects on both sides because Redeem reads it.
- Not fed by any row: a datum-less spend, a datum with more than four fields (the source's TH-derived decode may ignore extra fields, which the artifact's arity-exact decode rejects), a duplicated currency or token key inside a Value, and a negative expected quantity. Off-chain endpoints lock/redeem/refund (SimpleEscrow.hs:130-182) and the EscrowError/RedeemFailReason/RefundSuccess/RedeemSuccess scaffolding are wallet host code, not on-chain policy, and are not translated.

## cabol

- Redeem arm fails closed keyed to "escrow-not-paid": valuePaidTo/geq over the datum's multi-asset runtime Value has no attested construct (CBL-25 data-introspection bullet); net acceptance: redeem strictly stronger (rejects all), refund neither weaker nor stronger (decision-exact). — R6 narrowing: the pubkey payee aggregation CALL "value-paid-to-pubkey" EXISTS and compiles, so the r5 "generic script valuePaidTo" story is retracted; the honest gap is the multi-asset geq against the datum Value CALL "value-geq" (Unknown function; probe CAP-07), since no shipped construct reads asset classes or quantities out of a datum Value.
- PAYING and EXPECTING datum leaves declared opaque USAGE DATA - no VALUE usage exists on the locked surface for a variable multi-asset map.
- PAYING is declared but never used on-chain - mirrors the source, where validate never reads `paying` (wallet-driver-only field).
- Off-chain code not translated: endpoint schema (62-65), lock/redeem/refund drivers (130-182), client-side time pre-check (157), modifiesUtxoSet guard (176), error/success types - wallet-client/tooling code, not on-chain policy.
- Source's dead commented-out duplicate of the refund-too-early check (SimpleEscrow.hs:125) not carried over (comment, not policy).
- Source's inline refund comment says "person that locked value" while the code checks the payee (121) - artifact translates the code, disclosed in banner; no policy deviation.
- Parse/compile checks not run per ask (no builds/parsers); layout checks only (tabs, columns, width, token order) all passed this session.

Lane uncertainties for the reviewer: 1) Posture on the paid leg: I took CBL-28(b) keyed fail-closed (CU-138 script-target-arm precedent) because the alternative - relocating `expecting` to WS deployment constants to feed CALL "value-paid-to-pubkey" (transform.ml:3570) - moves the locker's per-lock price choice to the deployer and still accepts underpaying redeems; a reviewer could instead prefer that disclosed-narrowing route. 2) The IS BEFORE effective-upper reading is pinned by corpus reviews (CU-005 r1-ACCEPT; CU-022 r2 R-1 prescribed it over the tx-valid-to CALL) plus TIME_VALIDATION_GUIDE:70-71; LOCK/Phase 8 text pins only lower-bound readings - bound-mood exactness (open u -> u-1) is attested, not LOCK-text-quoted. 3) `cabol parse` NOT run (ask forbids parsers/builds; controller verifies); per A6 the locked LINKAGE is expected to be rejected by today's pre-lock route.

## cardalog

- Redeem leg fail-closed (CLG-17 b): the deadline fence `after` txInfoValidRange (114) is an upper-bound validity read (plutus Interval.after = upperBound h > t, pinned Interval.hs:430-431); the locked surface attests only tx_validity_start/2 (CLG-07), so the conjunct is carried by clauseless redeem_window_before_deadline_honoured/2
- Redeem payment check valuePaidTo payee >= expecting (116) is a multi-asset Value partial order over tx outputs with no attested locked relation; a lovelace-only tx_output/sum partial spelling was declined (CU-123/CU-138 precedent) and the conjunct is carried by clauseless redeem_payment_honoured/3
- Net acceptance relation (recorded in header per CLG-17): weaker than the source - accepts exactly the source's admissible Refund contexts and rejects every Redeem context including source-accepted time-valid, properly-paying redeems
- Datum schema module escrow_params_v1 is lane-declared; schema products are not resolvable at the base commit (A6 accepted-pending-route, CLG-15)
- Redeemer tag dispatch over tx_redeemer_constr/1 is pre-lock attested (FC05/FC06) and pending-route
- LD-D3 predicate/argument/determinism directive forms are authority-sanctioned supplemental, not fixture-attested (CLG-12)
- LD-D3 argument type atom `value` (for the Value-typed expecting field) is lane-declared and outside the corpus inventory to date (integer/tx_info/payment_key_hash); disclosed in header, pending schema products
- traceIfFalse message strings (117-118, 124, 126) have no message channel on this surface; every rejection is ordinary clause failure
- No compile/parse/check run: per work order the lane runs no builds, parsers, or compilers; today's check route rejects the locked fixture surface anyway (HARNESS.md baseline 2026-09-22) - the controller verifies

Lane uncertainties for the reviewer: The pinned corpus plutus checkout (c3077e3665ff) is not provably the exact commit plutus-apps dbafa0d builds against: no Plutus.V1.Ledger.* shim modules exist there (Ledger.Interval resolves via plutus-apps Ledger.hs:22 re-export). The before/after definitions I rely on are textually identical in both PlutusLedgerApi/V1/Interval.hs:425-431 and V1/Data/Interval.hs:546-558 of that checkout, and same-wave sibling CU-138 (W2; itself queued, w2-r1 review pending, no verdict recorded) cites the same lines - but the build-time plutus pin was not resolvable in the corpus this session. unstableMakeIsData constructor indexing (Redeem=0/Refund=1, EscrowParams=Constr 0 four fields) follows the reading used at same-wave CU-135/CU-138 (W2; themselves queued, w2-r1 review pending), not re-derived from TH output. The clauseless-carrier framing (vs CU-135's tag-fact-only posture) yields the identical acceptance set; either spelling should pass, senior review to confirm.

## karda

- Action redeemer dispatch (Redeem|Refund, SimpleEscrow.hs:67-68) dropped — no redeemer reaches the locked policy (KRD-15(4),(6)); the kept guards are the Refund arm applied to every spend.
- Redeem notLapsed (deadline `after` validRange, :114) dropped — needs a finite upper-bound validity projection; only tx[`validity;`from] is a documented checked view (KRD-15(5),(6); vendored plutus PlutusLedgerApi/V1/Data/Interval.hs:557).
- Redeem paid (valuePaidTo payee `geq` expecting, :116) dropped — output/value traversal with multi-asset comparison is unsanctioned (KRD-15(5)); no surrogate stands in.
- Net acceptance relation vs source: neither weaker nor stronger — rejects on-time third-party redeems the source accepts; admits payee-signed at-or-after-deadline spends under any redeemer label; every admitted tx is source-admissible with the spender-chosen Refund redeemer.
- EscrowParamsV1 owns unattested multi-asset Value association-type field spellings for paying/expecting (only PubKeyHash and POSIXTime field types are attested on the locked contract).
- paying datum field declared for datum-shape fidelity; no policy leg reads it (its only read is the off-chain lock endpoint, :133).
- Endpoints lock/redeem/refund (:130-182) are off-chain Contract-monad host code — no locked-surface representation; the on-chain validator subset is translated faithfully.
- Syntax route not run: `dune exec karda -- check` forbidden by this work order; artifact is A6 accepted-pending-route, pending the wave integration gate.

Lane uncertainties for the reviewer: Posture choice flagged for senior review: the Refund arm's two expressible guards are kept redeemer-blind (CU-097 accepted precedent) rather than CU-135's fail-closed — defensible because the redeemer label is spender-chosen and every admitted tx is source-admissible under Refund, but the sibling precedents diverge and this unit sits between them (CU-135 had zero expressible legs; CU-139 has two). EscrowParamsV1's paying/expecting Value field spelling is unattested on the locked contract (adjudicated module-record convention, CU-144/CU-097). Degenerate never-range: source `before` is vacuously true while the checked view aborts on infinite bounds — unreachable on-chain, not recorded as a deviation. Syntax route not run: the work order forbids parser runs; A6 accepted-pending-route per the style guide's verification note (base route rejects locked forms), re-verified at the wave gate.

## pascard

- Lane l88 r32 (PARTIAL, ADDENDUM 16, review r31 B1): the Refund arm is exact (SignedBy payee with StartsAtOrAfter the deadline; rows acc-refund-at-deadline, acc-refund-after-deadline-bounded, rej-refund-one-tick-early, rej-refund-no-lower, rej-refund-wrong-signer, rej-redeem-unpaid, rej-redeemer-constr2, rej-mint-purpose-twin agree with the source); the Redeem arm is dropped fail-closed (no case branch; row FAILCLOSED-redeem-paid-before-deadline: source accepts, artifact rejects) for its multi-asset valuePaidTo geq leg. Battery r32-batteries/CU-139.json (pinned pluc, default and -O1). Disclosure: Redeem dropped; the unread Value fields accept malformed data (DISCLOSED-DIFF row DISCLOSED-refund-malformed-unread-paying: original reject, artifact accept).
- (retired form, superseded r32) Lane l88 r27 (batch E1, verified centrally):
- (retired form, superseded r32) RECORDED GAP: Fail-open (late redeem accepts on payment alone); located refusal, no artifact ships
- (retired form, superseded r32) Redeem honest guard RedeemBeforeDeadline: escrow-deadline-lapsed plus escrow-not-paid expecting 1000. The legs (SimpleEscrow.hs:117-118). No deadline/amount spelling was claimed on this entry — (retired premise, superseded r32) the premise was false (StartsAtOrAfter/EndsBefore with Integer datum-field bounds compile). Refund keeps payee signature with the disclosed StartsAtOrAfter lower fence.
- (retired refs, superseded r32) Battery refs: CU-139.prefail.json (fail-open proof vs the current compiling form, runner reports CLAIM-NOT-VERIFIED) and CU-139.json (refusal battery, rows [], claim RECORDED-GAP, runner reports CLAIM-VERIFIED).
- (retired verdict, superseded r32) Net acceptance relation vs source: the unit accepts nothing (no artifact ships); the recorded cost is liveness only. Review sets the posture (PAS-19).
- (retired verdict, superseded r32) `pascard parse` stays exit 0 (route-sweep compatibility); `pascard check` and `pascard compile` (default, -O1) refuse with the located [PASC-EP-E008] unknown-predicate diagnostic and no artifact is written.

- (retired form, superseded r32) Redeem leg. notLapsed deadline txInfoValidRange (SimpleEscrow.hs:114; whole validity range strictly before deadline per vendored plutus Interval.hs:430-431) was dropped: no upper-bound Validity predicate was claimed to exist on this surface (only Starts* evidenced, PAS-10) — (retired premise, superseded r32) the premise was false (EndsBefore with an Integer datum-field bound compiles); the r32 form still drops Redeem fail-closed, for the multi-asset valuePaidTo geq leg, not the deadline leg.
- (retired form, superseded r32) Net acceptance relation (PAS-19): the retired artifact was strictly weaker than the source — Redeem lost the deadline upper bound; Refund was neither weaker nor stronger (both legs exact).
- Source Value-typed datum fields paying and expecting are modeled as Integer amounts (no Value type on surface, PAS-15(10)/(12)); valuePaidTo geq becomes a single-amount ValuePaidToAtLeast, so full multi-asset Value comparison is not carried; exact only for the lovelace-only instantiation.
- Datum field paying is kept in position 1 purely for datum-ABI fidelity; the on-chain policy never reads it (same as source).
- Off-chain endpoints lock/redeem/refund (SimpleEscrow.hs:130-182) and EscrowError/RedeemFailReason/RefundSuccess/RedeemSuccess scaffolding not translated: no procedures-as-effects on this surface (PAS-15(14)).
- traceIfFalse failure labels (escrow-deadline-lapsed, escrow-not-paid, escrow-not-signed, refund-too-early) dropped: no validator diagnostic channel on this surface.
- Source era is Plutus V2. wrap ScriptContextV2 typed validator (SimpleEscrow.hs:33,106); the clauseless shell carries no era clause by design, so no era equivalence is claimed.
- Parse gate not run: lane law forbids running the parser; shell 1 is a route-register shell expected to parse per the style guide parse-gate note; controller verifies.

Lane uncertainties for the reviewer: The before/after boundary ground comes from the vendored plutus snapshot (c3077e3665ff, PlutusLedgerApi/V1/Interval.hs:425-431), which plutus-apps re-exports as Ledger.Interval (plutus-ledger/src/Ledger.hs:22); the corpus pins that snapshot, so the readings should hold, but a reviewer could recheck against the exact plutus revision plutus-apps builds with. Whether ValuePaidToAtLeast on this surface compares lovelace only or a full value is a surface-semantics assumption; with Integer datum fields the translation is exact only for lovelace-only instantiation. Sibling CU-138 ordered its Refund requires validity-first while I kept source order (signature-first) — purely stylistic, but the controller may want per-family consistency.
- Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(payee), StartsAtOrAfter(deadline); 2-arm constr dispatch. Verdict battery pairs-4.json CU-139 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 17 contexts.

## r31 recorded-gap appendix (lane 90 r31 batch-07)

Redeem arm (deadline fence plus multi-asset paid leg): value battery CU-139-plutus-apps-use-case-simple-escrow.prefail (CLAIM-NOT-VERIFIED at default
and -O1) proves the gap against the pre-gap form; the converted form
refuses with the located KARD-E2905 unknown-function `EscrowRedeemTermsPaid` at
check/compile (default and -O1) with no artifact shipped (battery
CU-139-plutus-apps-use-case-simple-escrow.json, CLAIM-VERIFIED). No expressible subset admits a transaction
without authorizing an unverified state transition, so no accept path is
retained.
