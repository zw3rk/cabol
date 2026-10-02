# LIMITATIONS — CU-127-muesliswap-order-book-contracts

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Leg 2 (OrderValidator.hs:145-146): the source's ownInValue subtraction (104-106) has no runtime input index on this surface (value-of-input-asset takes a compile-time literal index, transform.ml:2681-2691); restated as per-asset sums over all script inputs — weaker (fail-open): the own order's contents can cover the sums where the source demands the counterparty input's.
- isOwnScriptInput's datum-hash leg (124-129) unexpressible: census/sum probes key on the script payment credential only (transform.ml:2799-2804, 3233-3239) — a datum-less output at the order address inflates the leg-2 sums (fail-open) and, as a third such input, rejects the pair census here where the source's twoParties still sees two (fail-closed).
- Script-address outputs in getsValue: the source's resolvePubKeyHash traceErrors on ANY output at a script address (113-118), failing the whole FullMatch; value-paid-to-pubkey folds PubKeyCredential outputs only (transform_v3_helpers.ml:994-1012) — a FullMatch paying a script output accepts here where the source errors (fail-open).
- Decode widths: oCreator 28 bytes (PAYMENT-KEY-HASH), oBuyCurrency 28 and oBuyToken 32 (BYTE-STRING), oBuyAmount S9(18) COMP-5 against the source's untyped decode and unbounded Integer — out-of-width datums reject at decode (fail-closed); beyond-ceiling arithmetic is out-of-spec for the surface.
- WS-OWN-HASH is the CBL-30(3) disclosed deployment placeholder (VALUE SPACES): unresolved, the census and sums read 0 and every FullMatch invocation rejects (fail-closed); CancelOrder is probe-free and unaffected.
- Encoding: the Plutus V1 source's TxInfo is declared in the locked V3 ScriptContext encoding (position is the encoding; the CU-128 stance) — the V1 datum-map/hash-witness machinery has no locked spelling and is not needed by the rendered legs.

Lane uncertainties for the reviewer: License is recorded verbatim as `unknown`; CU-127 is a W7 user-ruling promotion and this lane has no independent license verification — the controller owns the registry record. The artifact declares a Plutus V1 source in the locked V3 ScriptContext encoding (the CU-128 stance). The doubly-nested datum decode (OPTIONAL group wrapping a TAG 0 group, my `04 ORDER`) is the one shape without a byte-identical precedent: LOCK nests TAG groups only under SPENDING-INFO, and CU-128/CU-106 keep optional-datum children flat — if the route's decode reads that nesting differently, the datum legs move with it. No parse or build was run (the ask forbids it; the controller verifies) — locked forms are expected to be rejected by the pre-lock route per style-guide A6. The corner directions on the pair census and leg 2 are CBL-28(a) judgment calls for the queued senior review.

## pascard

- FullMatch branch fails closed (accepts nothing) via SignedBy(56-zero `nobody` const) — the branch's whole policy is below the surface; match liveness is lost (PAS-19(b), CU-128 mechanism; header discloses placeholder, not a source value)
- getsAtLeastValue(creator, orderedValue + 1.5 ADA) (:144) dropped: asset-class Value.singleton construction + union + geq have no surface form (PAS-15(12)); the payment predicate takes a lovelace Integer only
- Source-pinned 1500000-lovelace floor (:144, :146) recorded in header, not instantiated — it feeds only the dropped value legs (CU-128 convention)
- getsValue output scan/sum filtered by resolvePubKeyHash(toPubKeyHash(txOutAddress)) (:108-118) dropped — output-address-to-pkh resolution + list summation (PAS-15(6)/(8)/(10))
- Own-input conservation conjunct inputValueFromScript >= orderedValue <> ownInValue <> 1500000 ADA (:145-146) dropped — isOwnScriptInput datum-hash+address test (:124-129), input filtering/summation, address comparison (PAS-15(6)/(10)/(11))
- twoParties exactly-two-own-script-inputs list pattern [_,_] (:151-156) dropped — input counting has no surface form (PAS-15(6))
- Datum ABI flattened and narrowed: nested OrderDatum[Order[pkh,cs,tn,int]] becomes flat OrderDatum[creator:PaymentKeyHash]; source wire shape not carried (a source-shaped datum rejects at the typed decode — fail-closed on the ABI class); oBuyCurrency/oBuyToken have no declarable field type (PAS-15(10)); oBuyAmount is Integer-declarable but feeds only dropped legs, so undeclared per the consumed-field convention
- Trace/error strings dropped — no reject channel (PAS-07): 'signature does not match creator in datum' (:88), 'expected creator to get all of what she ordered' (:90), 'only matches of pairs of orders allowed' (:91), 'invalid public key hash' (:111)
- Net acceptance relation (header-stated per PAS-19): CancelOrder branch neither weaker nor stronger (same signature condition); FullMatch strictly stronger (accepts nothing); overall acceptance set is a subset of the source's — no class loosened
- Parse gate not run — the ask bars this lane from parsers/builds; textual conformance checks only (token order, shell order, 56-zero literal, branch order verified by script this ask)
- No validity-interval, mint, or deadline constraint exists in the source and none was added

Lane uncertainties for the reviewer: License recorded exactly `unknown` as the ask pins; this row is a W7 user-ruling promotion whose corpus license record is empty — nothing invented, upgraded, or omitted. Reviewer stays `queued`; no self-acceptance. The parse gate (`dune exec pascard -- parse`) was NOT run: the ask bars this lane from parsers/builds, so route acceptance is unverified here and rests with the controller. During this ask a sibling `CU-127-...-.abas` artifact (AdaBasic lane, same unit tokens) appeared in the shared unit directory; I did not create or touch it. `ValuePaidToAtLeast` was deliberately NOT used for FullMatch: its Integer operand is a lovelace amount while the source demands an asset-class singleton plus lovelace floor — a lovelace-only fragment would have authorized consuming orders for a 1.5-ADA pittance, so the branch is held fail-closed instead (CU-128 sibling posture).

## adabasic

- FullMatch arm fails closed: correctFull's creator-payout leg (getsValue output sum, :113-118, :138-139) and own-input-value leg (:124-136, :141-146) plus twoParties (:151-156) need output iteration, address projection, input scanning, value algebra and counting -- none sanctioned (ABA-08/13/20); net relation: strictly stronger than source, every source-acceptable FullMatch rejected
- The 1500000-lovelace value floors (:141-146) need a value literal; no constant-literal spelling exists (ABA-16/FAM-2), so they are unparsable policy data recorded in the header only
- Source nests Order inside OrderDatum (:72-74); no nested-record spelling on this surface, so the four Order fields are flattened into the DIM record with PascalCase renames -- datum-shape deviation, disclosed in the header schema note; shape-only since FullMatch fails closed and CancelOrder reads Creator alone
- USES OrderDatumV1 is a campaign datum-module stand-in (no schema products resolve at base 2c2700d) following the fixture/CU-128 pattern
- CASE ELSE 'unsupported redeemer' arm is unreachable in the source's total two-variant match; kept for explicit totality per ABA-12/CU-097 precedent
- REJECT message 'full match cannot be verified' is a posture message; the source's own trace strings are preserved verbatim in the header comments (:88-91)
- Parse route not run -- prohibited by this ask; route verification and the A5/A6 accepted-pending-route record are controller-owned
- No semantic-equivalence claim is made; the header states the net acceptance relation (strictly stronger) instead

Lane uncertainties for the reviewer: License recorded exactly as given: 'unknown' -- the corpus license record is empty for this W7 user-ruling promotion row; disclosed per the ask, never invented or upgraded. No parser/route was run (the ask prohibits builds/parsers; the controller verifies): the artifact uses only fixture/authority-sanctioned forms (locked fixture, ABA-01..24, v1.1) and stands accepted-pending-route pending the queued senior review. Datum flattening (Order nested inside OrderDatum) is the one shape deviation; it is shape-only because no flattened field beyond Creator is consumed. Reviewer left 'queued'; never self-accepted. SHA256 of the source was verified this session and matched the controller's pre-verified value exactly.

## karda

- Redeemer OrderAction (CancelOrder/FullMatch) has no policy carrier — no redeemer reaches the locked policy (KRD-15(4),(6)); the stated guard is sound because it is exactly the CancelOrder arm (CU-212/CU-138 rule)
- FullMatch correctFull (OrderValidator.hs:141-146) unstated: needs outputs traversal + toPubKeyHash address resolution (113-118,117), value construction orderedValue (100-102), and lovelaceValueOf thresholds (144-146) — all KRD-15(5)/(6) gaps; net relation strictly stronger, liveness loss on the match path
- FullMatch twoParties (151-156) unstated: needs the own-script-input scan (isOwnScriptInput 124-129: txOutDatumHash + own-address reads, scriptAddress 120-122) — KRD-15(5)
- ownInValue via findOwnInput (104-106) belongs to the unstated FullMatch value threshold — recorded, not instantiated
- 1500000-lovelace match threshold and trace messages 'expected creator to get all of what she ordered' (90), 'only matches of pairs of orders allowed' (91), 'invalid public key hash' (111) recorded in comments, not instantiated (they belong to unstated legs)
- Datum shape flattened: OrderDatum{odOrder::Order} wrapper + nested Order (72-74, 48-53) collapsed to one 4-field constrType record, leaf order preserved — structural module-owned deviation, disclosed (no nested datum read on this surface, KRD-06)
- buyCurrency/buyToken (byte strings) and buyAmount (integer) field spellings unattested on the locked contract (KRD-12, KRD-15(1)) — module-owned; declared unread, shape fidelity only
- txSignedBy mapped to signatories-membership per KRD-10 (complete checked list traversal) — sanctioned mapping, not a deviation
- Syntax route not run (lane forbids builds/parsers); locked-form verification is A6 accepted-pending-route, controller re-verifies at the wave gate
- License value 'unknown' taken verbatim from the ask; never upgraded or invented

Lane uncertainties for the reviewer: License recorded exactly as supplied: unknown; CU-127 is a W7 user-ruling promotion row with an empty corpus license record — promotion disclosed here per the ask. Reviewer field is queued; no self-acceptance. Two judgment calls flagged for the queued senior review: (1) the datum wrapper flattening — the alternative (keep OrderDatum{odOrder::Order} nested) leaves the creator unreachable (single-key lookups only, KRD-06) and would force the CU-128 reject-all posture, losing the exactly-faithful cancel leg; (2) the soundness of the signature-only body rests on the source's CancelOrder arm being exactly the signature check (OrderValidator.hs:88,148-149) under the CU-212/CU-138 redeemer-blind soundness rule. Syntax route not run: the lane interlock forbids builds/parsers/compilers, so `dune exec karda -- check` was not executed; locked forms follow the fixture and accepted prior-wave shapes and are verified per A6 accepted-pending-route at the wave's integration gate.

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
