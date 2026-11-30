# LIMITATIONS — CU-127-muesliswap-order-book-contracts

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Leg 2 (OrderValidator.hs:145-146): the source's ownInValue subtraction (104-106) — R4PI 2026-10-13 sharpen: the runtime input index itself is no longer missing (CALL "value-of-nth-input-asset ix policy name", CBL-31/32, reads inputs[ix] at any runtime index); the accepted artifact's restatement stands as history: per-asset sums over all script inputs — weaker (fail-open): the own order's contents can cover the sums where the source demands the counterparty input's (accepted-row artifacts are byte-frozen this wave; closing the corner would re-express with the runtime-index probe plus the counterparty input's index, which the redeemer payload carries — own-input identity remains the credential-class gap)
- isOwnScriptInput's datum-hash leg (124-129) unexpressible: census/sum probes key on the script payment credential only (transform.ml:2799-2804, 3417-3423) — a datum-less output at the order address inflates the leg-2 sums (fail-open) and, as a third such input, rejects the pair census here where the source's twoParties still sees two (fail-closed).
- Script-address outputs in getsValue: the source's resolvePubKeyHash traceErrors on ANY output at a script address (113-118), failing the whole FullMatch; value-paid-to-pubkey folds PubKeyCredential outputs only (transform_v3_helpers.ml:994-1012) — a FullMatch paying a script output accepts here where the source errors (fail-open).
- Decode widths: oCreator 28 bytes (PAYMENT-KEY-HASH), oBuyCurrency 28 and oBuyToken 32 (BYTE-STRING), oBuyAmount USAGE INTEGER (the LOCK:37 spelling) against the source's untyped decode and unbounded Integer — out-of-width datums reject at decode (fail-closed); the S9(18) COMP-5 ceilings are properties of the WS scratch comparators (WS-GETS-BUY/WS-IN-BUY/WS-MIN-ADA), not of the datum decode, and beyond-ceiling arithmetic is out-of-spec for the surface.
- ADA-priced orders (oBuyCurrency = oBuyToken = ""; the source imposes no non-empty constraint on the buy asset, 48-53/100-102): the source's threshold collapses to the one summed lovelace entry oBuyAmount + 1500000 (Value Semigroup, 144/146) where the non-ADA class has two entries. Rendered exactly (W7 r1 correction): an EQUALS-BYTES empty-operand branch demands the summed total on both FullMatch value legs, so there is no residual fail-open on this class. Liveness is decode-width-contingent: under a capacity reading of the BYTE-STRING decode widths (the WORKING-STORAGE precedent, CU-106 .cabol:156-157) the class decodes and takes the summed branch; under an exact-width reading the whole class rejects at decode (fail-closed on the canonical ADA-priced order). The pending route's reading decides — disclosed, not resolved.
- WS-OWN-HASH is the CBL-30(3) disclosed deployment placeholder (VALUE SPACES): unresolved, the census and sums read 0 and every FullMatch invocation rejects (fail-closed); CancelOrder is probe-free and unaffected. — R4-P2 (2026-10-13): this placeholder is the script's OWN hash — genuinely identity, not parameterizable: SUB-PARAM-1/CBL-41 forbid the parameter channel standing in for owning-policy identity (identity arrives only from the script context, and the applied instance's hash is knowable only after apply, so no sidecar value can precede it), and the locked surface has no self-hash binding. Named residual: own-identity (FAM-2), unblocking only via a context self-hash role (queued controller decision); the accepted artifact keeps its VALUE SPACES posture as history (goal §0.7; accepted-row artifacts are byte-frozen this wave — no re-expression).
- Encoding: the Plutus V1 source's TxInfo is declared in the locked V3 ScriptContext encoding (position is the encoding; the CU-128 stance) — the V1 datum-map/hash-witness machinery has no locked spelling and is not needed by the rendered legs.
- Net acceptance relation (CBL-28): with WS-OWN-HASH resolved and in-width datums, CancelOrder is exact; leg 1 is exact on the non-ADA class (two-entry per-asset decomposition) and on the ADA-priced class (summed one-entry threshold); the pair census is exact on datum-bearing inputs and stronger at the datum-less corner; leg 2 is weaker (own contents may cover the sums); FullMatch ignores script-address outputs where the source errors. The artifact is neither uniformly weaker nor stronger than the source. While WS-OWN-HASH is unresolved every FullMatch rejects (fail-closed).

Lane uncertainties for the reviewer: License is recorded verbatim as `unknown`; CU-127 is a W7 user-ruling promotion and this lane has no independent license verification — the controller owns the registry record. The artifact declares a Plutus V1 source in the locked V3 ScriptContext encoding (the CU-128 stance). The doubly-nested datum decode (OPTIONAL group wrapping a TAG 0 group, my `04 ORDER`) is the one shape without a byte-identical precedent: LOCK nests TAG groups only under SPENDING-INFO, and CU-128/CU-106 keep optional-datum children flat — if the route's decode reads that nesting differently, the datum legs move with it. No parse or build was run (the ask forbids it; the controller verifies) — locked forms are expected to be rejected by the pre-lock route per style-guide A6. The corner directions on the pair census and leg 2 are CBL-28(a) judgment calls for the queued senior review.

## pascard

- RECORDED GAP (lane 88 r31, review r30 B1): no artifact ships. The source datum is nested (OrderDatum = Constr 0 [Order], Order = Constr 0 [oCreator, oBuyCurrency, oBuyToken, oBuyAmount]); the surface has no nested-datum read (deep paths refuse E008, field recasts refuse E009 — lane r31 probes). The honest `DatumHasNestedOrder` guard trips the located [PASC-EP-E008] refusal; r31 refusal battery r31-batteries/CU-127.json. Retired r27 form: flat [creator] ABI that rejected every source-shaped datum (review r30 B1) — superseded, described below as history.
- (Retired form) FullMatch branch failed closed via SignedBy(56-zero `nobody` const) — match liveness lost (PAS-19(b), CU-128 mechanism).
- (Retired form) getsAtLeastValue(creator, orderedValue + 1.5 ADA) (:144) dropped: asset-class Value.singleton construction + union + geq have no surface form (PAS-15(12)); the payment predicate takes a lovelace Integer only.
- (Retired form) Source-pinned 1500000-lovelace floor (:144, :146) recorded in header, not instantiated — it fed only the dropped value legs (CU-128 convention).
- (Retired form) getsValue output scan/sum filtered by resolvePubKeyHash(toPubKeyHash(txOutAddress)) (:108-118) dropped — output-address-to-pkh resolution + list summation (PAS-15(6)/(8)/(10)).
- (Retired form) Own-input conservation conjunct inputValueFromScript >= orderedValue <> ownInValue <> 1500000 ADA (:145-146) dropped — isOwnScriptInput datum-hash+address test (:124-129), input filtering/summation, address comparison (PAS-15(6)/(10)/(11)).
- (Retired form) twoParties exactly-two-own-script-inputs list pattern [_,_] (:151-156) dropped — input counting has no surface form (PAS-15(6)).
- (Retired form) Datum ABI flattened and narrowed: nested OrderDatum[Order[pkh,cs,tn,int]] became flat OrderDatum[creator:PaymentKeyHash]; oBuyCurrency/oBuyToken have no declarable field type (PAS-15(10)); oBuyAmount fed only dropped legs, so undeclared per the consumed-field convention. The flat ABI rejected every source-shaped datum.
- (Retired form) Trace/error strings dropped — no reject channel (PAS-07).
- (Retired form) Net acceptance relation was: CancelOrder branch neither weaker nor stronger; FullMatch strictly stronger (accepted nothing); overall acceptance set a subset of the source's.
- No validity-interval, mint, or deadline constraint exists in the source and none was added.

Lane uncertainties for the reviewer: none open — the nested-datum refusal is located and the retired wire-shape gap is review-proven (r30 B1). License recorded exactly `unknown` as the ask pins (W7 user-ruling promotion, corpus license record empty). `ValuePaidToAtLeast` was deliberately NOT used for FullMatch (retired form): its Integer operand is a lovelace amount while the source demands an asset-class singleton plus lovelace floor.
- Lane l88 r2 item-4 port (retired form): artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Verdict battery pairs-3.json CU-127 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 14 contexts.
- Lane l88 r31 (2026-11-25): converted to RECORDED GAP — honest DatumHasNestedOrder guard, located refusal, no artifact; r31 refusal battery r31-batteries/CU-127.json.

## adabasic

- RECORDED GAP (lane 99 r30 B3): the source nests the order inside the datum (odOrder :: Order, OrderValidator.hs:72-74; OrderValidator.hs:48-53). The locked DIM decodes only tag-0 Constr records through USES modules; the source-declared nested declaration plus DIM are refused with [ABAS-E2279] at the DIM line (recorded in the ledger diagnostic with the live file:line:col; probe ABA-03-nested-datum.abas). The r29 flattened relocation is withdrawn: it decoded flat datums the source rejects and rejected every nested datum the source accepts.
- CancelOrder owes the datum creator signature (checkSig, :148-149), FullMatch owes the correctFull/twoParties output/value/counting legs (none sanctioned, ABA-08/13/20) — all unreached.
- The 1500000-lovelace value floors (:141-146) need a value literal; no constant-literal spelling exists (ABA-16/FAM-2).
- License recorded exactly as given: unknown (corpus license record empty for this W7 promotion row).
## karda

- Lane 90 r37 PARTIAL rewrite (ADDENDUM-16 route): the r36 RECORDED-GAP (KRD-06 no nested datum read) is closed by reading the nest positionally — OrderDatum wrapper unwrapped by constrFields/first, Order tag + arity>=4 gated by constrTag/count, creator key gating signatories membership, unread Order fields kind-forced (bytes, bytes, integer; OrderValidator.hs:48-53). No nominal nested import needed.
- CancelOrder leg exact (OrderValidator.hs:88,148-149): creator-signed original-shaped nested spends accept; wrong-signer, unsigned, malformed-datum/tag/arity/kinds, and flat-datum spends reject. Redeemer tag read only (any arity), matching unsafeFromBuiltinData for nullary constructors (OrderValidator.hs:67-69).
- FullMatch leg fail-closed (disclosed liveness loss): correctFull (OrderValidator.hs:90,141-146) and twoParties (OrderValidator.hs:89-91,151-156) need payment outputs, value views, and a second order input outside the locked contract (KRD-15(5),(6)). Proven by the fullmatch-proper row (V1-reasoned source-accept, artifact-reject).
- V1-in-V3 stance: the source is a Plutus V1 validator; battery rows carry the V3 ScriptContext encoding (own input inline datum read as Just, OrderValidator.hs:124-129); the fullmatch-proper verdict is V1-reasoned, marked as such.
- The r36 gap record below is superseded by this PARTIAL form except the prefail triple, which is kept as history of the pre-gap flat form (still listed in NOT-FOR-RELEASE.md). The r36 refusal stub (KARD-E2905) is replaced by the shipping artifact; the ledger KARD-E2826 cite is corrected to KARD-E2905 for the historical refusal.
- Net acceptance relation: PARTIAL. Claim: PARTIAL.
- Nested/flat probe shapes Constr 0 [Constr, int], Constr 1 [Constr], and Constr 0 [bytes, bytes, bytes, int] match their stated verdicts (battery rows nested-cancel-od-extra-field, nested-od-tag1, flat-cancel-creator-signs, flat-cancel-other-signs).
## cardalog

- FullMatch leg fail-closed (CLG-17 rung b, CU-017 RecipientDeposit mechanism): full_match_tag(1) fact kept, no clause selects it — net acceptance strictly stronger than source; the order book's match liveness is unreachable while cancels work exactly as the source states.
- Creator-payout leg inexpressible: no attested relation iterates tx outputs with address→pkh projection and multi-asset value sums (pre-lock tx_output/2 reaches only lovelace to a payment-key payee, FC05 dispatch.clog:22; CU-116/CU-113 records).
- Own-input conservation leg inexpressible: no relation reads tx inputs — isOwnScriptInput's datum-hash presence, own-address equality (:124-129) and the ownInValue read (:104-106) have no spelling (CU-026/CU-097/CU-110/CU-113 no-inputs census).
- twoParties' exactly-two own-script-input count (:151-156) inexpressible — input counting has no attested aggregate over inputs.
- Value algebra absent: Value.singleton/union/geq (orderedValue :100-102, thresholds :142-146) have no locked-surface construction.
- toPubKeyHash address projection with traceError "invalid public key hash" (:108-111) unexposed (CU-018/CU-050 address/credential sweeps).
- The 1500000-lovelace floor (:144, :146) is recorded in the header census only; no literal fabricated (CLG-10) since its only consumers are gapped legs.
- Trace/error strings dropped (no trace channel attested): :88, :90, :91, :111 — cited verbatim in header.
- Redeemer tag dispatch rides tx_redeemer_constr — pre-lock attested only, pending-route on the locked surface (CLG-15).
- order_datum_v1 and cardano_plutus_v3 are locked-surface imports but not yet resolvable schema products at the campaign base — whole artifact is A6 accepted-pending-route; this lane ran no builds/parsers/compilers (controller verifies).
- Source states no validity-interval constraint; none added (faithful, noted to preempt apparent-omission review).

Lane uncertainties for the reviewer: License is recorded EXACTLY "unknown" per the work order: this row's corpus license record is empty and CU-127 is a W7 user-ruling promotion, disclosed here as instructed — not invented or upgraded (contrast same-repo CU-128, GPL-3.0). CU-128's .clog (same repo, pool validator) is a same-wave unaccepted artifact; I used it only as a stylistic census reference — all forms and postures are grounded in accepted prior-wave artifacts (locked fixture, FC05, CU-017/CU-097/CU-116) and the Phase 8 authority. The checker route was NOT run: the work order forbids builds/parsers/compilers, so accepted-pending-route status (A6) rests on the style guide's recorded HARNESS.md 2026-09-22 baseline, for the controller to verify. Provenance check run: shasum -a 256 on the local source file returned 96677cc0...c68748, matching the controller-pinned value (run twice, first and last step).

## karda-r34 battery (CU-127-muesliswap-order-book-contracts)

- Proven subset: CancelOrder-arm subset: creator-signed spends accept (exactly the source CancelOrder-valid set); non-creator-signed spends reject.
- Rows: 3 tested (default and -O1, pinned pluc); all match at both levels (CLAIM-VERIFIED, r34-batteries/CU-127-muesliswap-order-book-contracts.log).
- Unmodeled: FullMatch arm unmodeled: output traversal, address-to-key-hash resolution, value construction, lovelace projection, own-input scan (KRD-15(5),(6)); creator-paid matches without creator signature are source-accepts this artifact rejects (liveness loss on the match path).

## karda-r36 battery (CU-127-muesliswap-order-book-contracts)

- Lane 90 r36 converts the unit to RECORDED-GAP: the r34 PARTIAL claim rested on flat artifact-shaped datums, but the source wire shape is nested Constr 0 [Constr 0 [creator, buyCurrency, buyToken, buyAmount]] (OrderValidator.hs:48-76), and flat datums are source-rejected (OrderValidator.hs:76,160-165). No nested datum read exists on the locked surface (KRD-06), and nominal nested fields have no importable constrType spelling (KRD-14).
- Prefail proof: r36-batteries/CU-127-muesliswap-order-book-contracts.prefail.{karda,json} — 4 original-shaped rows (source rejects, pre-gap form admits) from the reviewer group-C value battery (FLAT/* WRONG-ACCEPT rows), re-verified this session with the pinned karda exe and pluc. Expect CLAIM-NOT-VERIFIED.
- The shipped unit refuses: `karda check` / `karda compile` (default and -O1) exit 1 with the located KARD-E2905 (`NestedOrderCreatorSigns`) diagnostic; no artifact ships. Pre-gap karda-section subset claims describe the pre-gap form only and are superseded by this record.

## karda-r37 battery (CU-127-muesliswap-order-book-contracts)

- Supersedes the karda-r36 gap record: the r37 form ships the CancelOrder leg on original-shaped nested datums (no relocation, no flattening).
- Proven: CancelOrder subset (6 accepts incl. extra-field datums and any-arity redeemer; 13 rejects incl. wrong-signer, malformed tags/arities/kinds, flat datums, 27-byte creator); FullMatch nopay rejects.
- Disclosed DIFF (fail-closed liveness loss): fullmatch-proper — V1-reasoned source-accept, artifact rejects (FullMatch leg unstated).
- Rows: 21 tested (default and -O1, pinned pluc); 7 original accepts, 14 original rejects, 1 disclosed DIFF, 0 wrong-accepts.
