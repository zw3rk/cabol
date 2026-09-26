# LIMITATIONS — CU-212-pebble-two-party-escrow

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- accept arm fails closed: upper-bound, single-input-by-credential, payment>=price, and inline-tag legs unexposed on the locked surface; net relation -- artifact accepts nothing where the source accepts (stronger)
- full validity interval (upper bound) has no locked spelling (ABA-08/ABA-20): accept's txLatest <= deadline leg is dropped with the arm
- no transaction input/output inspection, value/lovelace predicates, or output inline-datum decode (ABA-20): accept's payment and tagging legs inexpressible
- buyer/seller/price params relocated into the datum (ABA-24(3) default; no PARAMETER construct, no sanctioned key-hash const spelling per ABA-16/FAM-2): instance/trust-model change -- the script address no longer proves the counterparties
- relocated datum schema (Buyer/Seller/Price/Deadline) makes the DIM reject the source's own one-field state datums: no arm, recover included, fires on source-shaped deposits
- Price is decoded but read by no leg (its checking leg is the inexpressible payment output) -- decode-only, disclosed in header
- refund open-bound deviation: source's Finite destructure rejects an open lower bound (:80); the locked projection maps open t -> t+1 ms (LD-A3), so the artifact can accept open-bound refunds the source rejects (weaker on that class)
- recover rendered as the source's check-free accept (:95); its stated intent (malformed-datum sweep) is unreachable here because the DIM rejects malformed/missing datums first (artifact stronger on that class)
- endpoint/field names PascalCased (accept/refund/settle/recover -> Accept/Refund/Settle/Recover; deadline -> Deadline) per ABA-17 house style
- parse route not run (ask forbids parsers/builds): accepted-pending-route, controller verifies per A5/A6

Lane uncertainties for the reviewer: Endpoint-to-CASE mapping assumes Pebble dispatches spend endpoints by redeemer constructor (as CU-017/CU-211 rendered sibling sources); only index.pebble was read, not the repo's dispatcher. TwoPartyEscrowDatumV1 is a disclosed campaign stand-in; no schema products resolve at base 2c2700d. The parse route was NOT run -- the ask forbids parsers/builds; locked-surface conformance is by construction from the fixture, LD-A3/LD-A4, ABA-21 DO forms, and sibling precedents, and remains accepted-pending-route until the controller verifies per checklist A5/A6.

## cabol

- accept leg 5 (payment pinned by inline TxOutRef tag equal to the spent ref, index.pebble:61-69) is inexpressible - no attested probe reads a pubkey-credential output's datum (read-output-datum-field-* matches script credentials only, transform_v3_helpers.ml:4640-4645) - so the arm ends in a terminal keyed fail-closed REJECT (CBL-28(b)); accept always rejects after the expressible prefix
- accept leg 4 prefix divergence: source reads the FIRST seller output (find, index.pebble:61), value-paid-to-pubkey sums across outputs to the seller; subsumed by the terminal reject
- accept leg 3 needs this validator's own script credential hash; no self-hash binding on this surface -> WS-OWN-HASH deployment placeholder (CBL-30(3), CU-040 spelling); as shipped the census reads 0
- buyer/seller/price parameters relocate to WORKING-STORAGE placeholders (no per-instance parameter construct); as shipped no real signature verifies, so accept/refund/settle reject fail-closed
- time fences compare effective endpoints against the source's raw-boundary comparisons: exact under inclusive bounds (the driver's construction), at most one millisecond weaker per fence under strict bounds
- recover corner: a present-but-malformed datum rejects at the LINKAGE boundary before dispatch (LD-C3 atomic decode) where the source's recover would accept - strictly stronger; never weaker anywhere
- no parse/compile run (forbidden by the work order); textual checks only: token block order, 6/6 IF-END-IF, 1/1 EVALUATE, single END CONTRACT, line widths <=72 except the sha256 token line (CU-138 precedent)

Lane uncertainties for the reviewer: Boundary moods: the source reads the RAW IntervalBoundary and ignores isInclusive (preludeTypesSrc.ts:226-234) while the locked surface exposes effective endpoints, so both fences are exact under inclusive bounds (what the driver builds) and at most one millisecond weaker under strict bounds - quantified in the banner, not executed. Datum/redeemer encodings are taken from the pinned driver's own header (escrow.ts:4-18); I could not compile the pebble source to confirm (forbidden). tx-valid-to's runtime error on an infinite upper is assumed equivalent to the source's Finite destructure failure (both reject); grounded in CU-089:64-68 and src/cps/transform_v3_helpers.ml:2099-2113, not executed. As-shipped placeholder behavior (fail-closed) is by construction; parse/compile were not run - the controller verifies.

## cardalog

- accept: finite upper-bound assert txLatest <= deadline (index.pebble:49-50) is a recorded gap - no upper-bound validity relation exists on the locked surface (CU-089 census: only tx_validity_start/2 attested, other views pre-lock lower-only); accept is weaker (txs may land after the deadline).
- accept: exactly-one-input-at-own-payment-credential (:54-56) is a recorded gap - no attested relation reads tx inputs (CU-018/CU-026 census); bundled sibling-escrow spends pass.
- accept: seller-payment inline-datum tag == spent TxOutRef (:66-69) is a recorded gap - no output-datum relation and no construct compares the head's _TxOutRef; the double-satisfaction pin is unenforceable.
- accept datum deadline carried as named ignore _Deadline: its only source consumer is the gapped upper-bound check (CLG-05; the schema still checks the position).
- recover leg fail-closed (CLG-17(b)): the surface cannot require an absent datum (residual_sc_narrowing.ml:461-466) nor a malformed present one (no negation); recover_tag(0) kept, no selecting clause - datum-less/malformed spends the source accepts always reject here.
- buyer/seller/price params -> clauseless deployment relations escrow_buyer/1, escrow_seller/1, escrow_price/1 (CLG-19.3; datum relocation declined because the source documents params-as-address-proof, :17-19 and examples/README.md:99-100); as-shipped the clauses are unsatisfiable until deployment instantiates them; no hex fabricated despite the recorded evidence deployment (onchain-evidence/two-party-escrow.json).
- Parameter-story divergence from the pascard sibling of this unit (which relocated the params into the datum, PAS-21(3)) - flagged for controller reconciliation (CLG-18/CLG-19.3).
- Tag dispatch (tx_redeemer_constr/1), tx_output/2, and the LD-D3 directive declarations are pre-lock/authority-sanctioned pending-route forms (CLG-11/CLG-12/CLG-15); the locked-form artifact is accepted-pending-route (A6) - no check route run (forbidden by the work order; controller verifies).
- Refund clock spelled From > Deadline (the source's own strict operator on the raw lower boundary, :80-81): exact for finite closed bounds; the surface's open-bound +1 normalization gives a disclosed 1 ms slack whose direction against Pebble is not determinable from the pinned sources.

Lane uncertainties for the reviewer: Pebble's dispatch under a malformed datum with a non-0 redeemer tag is not determinable from the pinned sources (driver shows only recover=Constr(0,[]), escrow.ts:16-17); the fail-closed recover posture and the per-endpoint tag gates assume the driver's parsed-state dispatch reading. Pebble's boundary type exposes no closed/open distinction, so the direction of the locked surface's 1 ms open-lower-bound slack against the source's txEarliest > deadline is disclosed but unresolved. Datum module escrow_v1/escrow(1) follows the sibling <class>_v1 convention and is not yet a resolvable product (A6). The pascard sibling relocated buyer/seller/price into the datum while this artifact deploys them as clauseless relations - a per-language parameter-story divergence left for controller reconciliation (CLG-18/CLG-19.3). No parser/check route was run - forbidden by the work order; the controller verifies (accepted-pending-route, A6).

## karda

- Redeemer dispatch accept=0/refund=1/settle=2 (escrow.ts:12-17) unrenderable — no redeemer reaches the locked policy (KRD-15(4)); one body serves all paths and states the settle arm exactly
- accept upper-bound fence Finite{validityInterval.to.boundary}, txLatest<=deadline (index.pebble:49-50) — no upper-bound validity view on the locked surface (KRD-15(5)-(6)); unstated
- accept exactly-one-input-by-payment-credential double-satisfaction guard (index.pebble:54-56) — no input-filter/count view; unstated
- accept seller payment >= price found over outputs (index.pebble:61-64) — no output/value/lovelace view (KRD-15(5)); unstated
- accept inline-datum TxOutRef payment tag (index.pebble:66-69) — no output-datum inspection; unstated
- refund buyer-signature leg and strict lower-bound fence txEarliest>deadline (index.pebble:76,80-81) expressible in form but unstated — stated redeemer-blind they fabricate guards no source arm makes for settle (CU-018 objection; the two fences contradict, CU-138 rule)
- recover unconditional malformed-datum fallback (index.pebble:92-95) has no carrier — required-Just datum decode (KRD-15(3)), no datum-less endpoint, unconditional accept unattested (KRD-15(8)); artifact rejects that class where the source accepts
- Params buyer/seller/price relocate into the datum record (KRD-19(3)) — instance/trust-model change: the address no longer proves the counterparties; pair and price are per-output datum configuration
- deadline and price are declared for datum-shape fidelity and read by no stated leg (settle reads no time; no value view exists)
- Net acceptance relation vs source: strictly stronger — accepts only settle-shaped well-formed-datum spends; refuses accept-valid seller-only txs, refund-valid buyer-only txs, and all recover-class spends

Lane uncertainties for the reviewer: Main judgment: rendering the settle arm exactly instead of CU-211/CU-138-style fail-closed 0b. Grounding: settle (index.pebble:85-89) is fully expressible, and every body-admitted tx (well-formed datum, both signatures) is settle-valid in the source, so nothing unsanctioned is admitted — KRD-17(a) is the highest viable rung; the sibling pascard artifact likewise kept per-arm expressible legs. Integer datum field spellings (deadline, price) rest on the datum module's implementation contract (no locked literal form; CU-011/CU-008 gap, CU-018 module note). Syntax check NOT run: the ask forbids running parsers/compilers (controller verifies per A6 accepted-pending-route; style guide Verification note records the base-commit route rejects the locked surface). Reviewer left queued per KRD-19(1).

## pascard

- buyer/seller/price validator params (index.pebble:33-35) relocate into the datum (PAS-21(3)) - instance/trust-model change: one address no longer pins one pair (source counterparty-proof-by-address, index.pebble:17-19); datum extends Constr 0 [deadline] to four fields, deadline kept at position 0
- accept upper-bound leg - Finite{to.boundary} with txLatest <= deadline (index.pebble:49-50) - dropped: no upper-bound Validity predicate evidenced anywhere on this surface (grep census of 12 examples + all corpus artifacts shows only StartsAfter/StartsAtOrAfter); accept residual is fail-open in time
- accept exactly-one-input-by-payment-credential double-satisfaction guard (index.pebble:54-56) dropped: input filtering/counting has no surface form (PAS-15(6))
- accept payment pinning - output InlineDatum TxOutRef equal to the spent ref (index.pebble:66-69) - dropped: no output-datum inspection or TxOutRef equality; ValuePaidToAtLeast keeps only the payee + at-least-price leg (index.pebble:61-64), so nothing binds a payment to this escrow
- source checks only the FIRST seller-paying output (find, index.pebble:61); first-match selection has no surface spelling, so a split payment the source rejects (first seller output short of price) can satisfy ValuePaidToAtLeast
- refund lower bound compares the RAW Finite n > deadline (index.pebble:80-81) while the surface view exposes the EFFECTIVE bound (open n -> n+1 ms): one-tick fail-open on the open-lower-bound-at-exactly-deadline class; infinite/malformed lower bounds still reject via the checked-bound evaluation (CU-211 precedent)
- recover (index.pebble:95, unconditional accept on malformed datums) shares redeemer Constr 0 with accept per the source ABI (escrow.ts:16-17) and is given no fourth constructor: malformed datums reject at the typed decode, so on the malformed-datum + Constr 0 class the artifact is stronger than the source (rejects where the source recovers)
- offchain drivers buildDeposit/buildAccept/buildRefund/buildSettle (escrow.ts:59-175) have no form on this surface (no procedures-as-effects) and are not translated

Lane uncertainties for the reviewer: Redeemer ABI (accept=0/refund=1/settle=2, recover shares 0) is taken from the repo's own pinned offchain driver comment (escrow.ts:12-17,45-47), not from compiled UPLC I inspected. ValuePaidToAtLeast aggregation semantics (first-match vs total-per-recipient) are not pinned by the style guide; the recorded split-payment divergence holds under any reading because first-match selection is inexpressible. The effective-bound normalization (open n -> n+1 ms) follows the Phase 8 locked text and the CU-211 sibling's pinned reading; I re-verified preludeTypesSrc.ts:220-233 (Finite/boundary shapes, isInclusive present) but did not execute anything. Net acceptance relation (neither weaker nor stronger; per-branch directions in the header) is stated, not machine-checked. Parse gate NOT run: the ask forbids running parsers/builds; shell 1 is a parse-expected route-register form per the style guide's parse-gate note.
