# LIMITATIONS — CU-205-donation

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- FAITHFUL (Wave 3d-3 open-world re-expression, ADDENDUM 13(3)): the unit is open-world Structured BASIC compiled through the shared `Cardano_ir` lowering; the retired v0.1.0 closed-world spelling (refused with [ABAS-E2109]) is replaced. The Wave 3d-3 battery has 54 original-shaped rows: 20 accept/accept, 34 reject/reject, 0 disclosed, at default and -O1 (approved pluc).
- The datum is the Helios struct Datum as a bare 3-item Data list `[orderAmount, orderId, adaUsdPrce]` (donation.hl:3-7) of which only the head Integer is read (donation.hl:55, :68; row acc-spend-datum-unread-fields), through `UN_LIST_DATA` and `UN_I_DATA`; an empty list or a non-Integer head rejects on both sides. The redeemer is the enum `Spend` constr 0 | `Refund` constr 1 (donation.hl:9-12), dispatched by `SELECT CASE`; the four key hashes are the source constants (donation.hl:14-27).
- Spend (donation.hl:54-66): donationAmt is 10 percent of orderAmount by integer division, at least minAda = 1000000 (getDonationAmt, donation.hl:39-47); merchantAmt = orderAmt - donationAmt (negative for an order below minAda, which no output equals). The admin key signs (DN1) and the HEAD output sent to the merchant key holds exactly Value::lovelace(merchantAmt) (DN2) and the HEAD output sent to the donor key exactly Value::lovelace(donationAmt) (DN3). Refund (donation.hl:67-74): the admin key signs (DN4) and the HEAD output sent to the refund key holds exactly Value::lovelace(orderAmount) (DN5); Refund never reads the merchant or donor outputs.
- outputs_sent_to(key) is read as a scan for the FIRST output whose payment credential is that pubkey hash (`OUTPUT_PAYS_PKH`, in transaction order): a staking part is ignored, a script credential with the same hash does not count, later outputs to the same key are ignored (rows acc-spend-second-merchant-output-ignored, rej-spend-merchant-head-wrong-second-right) and no such output fails like head of an empty list. Value == is quantity-wise: the lovelace quantity equals the amount (`OUTPUT_LOVELACE`) and every other entry of `OUT_VALUE_DATA` is zero, so any extra token or an amount off by one rejects.
- Off-battery corner (not rowed): the Helios exhaustive switch lists only its two arms, and its last arm may act as the fallback for an out-of-range redeemer constructor tag, while the artifact decodes the redeemer strictly and rejects tags other than 0 and 1; no row asserts that wire shape. The trace labels DN1 to DN5 are cosmetic and the `version` const is unconsulted.

## cabol

- Payout legs are a disclosed proxy: CALL "value-paid-to-pubkey" reads the TOTAL lovelace paid to a key, while the source tests outputs_sent_to(key).head's whole Value — diverges when >1 output pays the same key (both directions) and leaves non-ADA tokens in payout outputs unconstrained (source's Value::lovelace equality rejects token-carrying payouts); the sum probe additionally accepts when a payout leg's amount is zero and no output pays that key — Spend with orderAmount == 1000000 (donationAmt raised to minAda, so merchantAmt == 0) and Refund with orderAmount == 0 — where the source's outputs_sent_to(key).head errors on the empty list and no on-chain output can equal Value::lovelace(0), so the source rejects; net relation: neither strictly weaker nor strictly stronger (CBL-28 sentence in banner).
- orderId and adaUsdPrce datum fields (donation.hl 5-6) are unread in the source policy; declared as opaque FILLER USAGE DATA with positions preserved instead of typed byte widths, to avoid adding a decode constraint the source lacks (CU-031 idiom). The opaque FILLERs also drop the source's ByteArray type check on datum fields 1/2 (donation.hl:5-6), so datums with non-byte-string orderId/adaUsdPrce fields decode and may be accepted here but are rejected by the source's struct decode — ABI leniency on the two unread fields, a further weaker-direction divergence; the net acceptance relation remains neither weaker nor stronger.
- Helios trace labels DN1..DN5 (donation.hl 63-73) dropped as non-policy diagnostics; they never affect acceptance.
- version = 2 const (donation.hl 37) is unconsulted in the source policy; not declared, banner-noted.
- getDonationAmt (parameterized helper, donation.hl 39-47) is inlined in the Spend arm: the locked surface has no parameterized subroutines (CBL-25); expression mirrored verbatim.
- Admin signature check hoisted above EVALUATE (source repeats it in both arms as the first && conjunct); same conjunction, rejection precedence preserved.
- TIME-RANGE typed view declared but unreferenced — the source has no time policy (CU-031 precedent).
- Parse not run per lane law (no parsers/compilers in this lane); controller verifies — style guide A6 expects locked-surface forms to be rejected by today's pre-lock route, i.e. accepted-pending-route.

Lane uncertainties for the reviewer: Three reviewer-facing judgment calls: (1) unread byte datum fields declared as opaque FILLER (CU-031 reasoning: a typed width would reject shapes the source accepts) rather than typed BYTE-STRING; (2) 56-hex-digit VALUE literals continue at column 12 to stay inside Area B — CU-023's attested literal was shorter, so the exact continuation placement is unexercised; (3) Spend arm runs the signature check before the (pure) split arithmetic while the source computes first inside its && chain — accepted set unchanged, order of rejectable legs preserved. Parse/compile not run by lane law (interlock; controller verifies); locked-surface forms fall under the style guide's A6 accepted-pending-route caveat.

## cardalog

- Spend arm fail-closed (CLG-17(b)): both amount legs need arithmetic construction (orderAmount*(100-SPLIT)/100, subtraction, max vs minAda; donation.hl:39-57) — unattested on the locked surface (CLG-07/CLG-15); spend_tag(0) fact kept, no clause selects it, every Spend redeem rejects; net strictly STRONGER on this arm (CU-017 RecipientDeposit model)
- Refund weakening (i): source checks the HEAD of outputs_sent_to (donation.hl:70,73; helios.js:25363 __core__headList, errors on empty = reject) -> tx_output/2 any-output; txs whose first refund output differs but a later one matches pass here
- Refund weakening (ii): source compares whole output Value against pure-lovelace Value (donation.hl:69,73; helios.js:27350-27377, ZERO when 0) -> tx_output/2 integer lovelace amount; outputs carrying orderAmount plus other tokens pass here
- Net acceptance relation (CLG-17): Spend arm strictly stronger (all rejects), Refund arm weaker (superset) — per-arm directions, neither uniform
- Pending-route forms: schema module donation_datum_v1, tx_redeemer_constr/1, tx_output/2, LD-D3 directive declarations, pkh/1 constants — accepted-pending-route (A6; CLG-11/12/15); not run through any compiler per the ask (controller verifies the route)
- Entry predicate named donation/1; source declares `spending vesting` (donation.hl:1) — names carry no semantics (CLG-03), mapping disclosed in header
- SPLIT=90 and minAda=1000000 (donation.hl:31-34) appear in no clause — their only consumers are the gapped amount legs; values recorded in header only, no fabricated use
- version=2 (donation.hl:37) is never read by the source policy — dropped, no counterpart (CU-208 treatment)
- Five .trace("DN...") wrappers (donation.hl:63-73) dropped — instrumentation returning their Bool unchanged (CU-204 treatment)
- Third datum field kept with the source's spelling adaUsdPrce (sic, donation.hl:6); source typo preserved for field-order fidelity
- merchant_key/donor_key facts kept with no consuming clause — recorded targets of the fail-closed Spend arm; unused-predicate disclosure

Lane uncertainties for the reviewer: Three judgment calls for the senior reviewer: (1) entry named donation/1 while the source declares `spending vesting` (donation.hl:1) — CLG-03 says the name should describe the policy and entry selection is name-independent; CU-208 kept its source name because it matched the policy, here it does not. (2) tx_output/2's integer is read as the lovelace amount per FC05 usage; whether it is lovelace-only or whole-value is the pre-lock module's business — the two refund weakenings are stated against the lovelace reading. (3) merchant_key/donor_key facts are kept although no clause consumes them (the Spend arm is fail-closed), as the recorded payment targets of that arm; dropping them would also be defensible. Helios outputs_sent_to matches outputs whose payment credential is the pubkey hash (grounded helios.js:26883-26900); stake-credential subtleties are below tx_output/2's granularity.

## karda

- Wave 3d-3 continuation 2 (FAITHFUL, 2026-12-08): `PlutusV3.spending[Datum; Act; donation]` over both redeemer branches of main (donation.hl:49-76); the retired recorded gap (no output/value view) is replaced by the validator itself. The Helios struct Datum is a bare list [orderAmount, orderId, adaUsdPrce]; only the head is read. The redeemer is Spend = Constr 0 or Refund = Constr 1; the four key hashes are the source's constants.
- Spend: donationAmt is 10 percent of orderAmount by integer division, at least minAda (donation.hl:39-47); merchantAmt is the remainder. The admin key signs (DN1) and the output sent to the merchant key holds exactly lovelace(merchantAmt) and the output sent to the donor key exactly lovelace(donationAmt) (DN2, DN3; exact Value equality, an output at a script credential with the key hash does not count). Refund: the admin key signs (DN4) and the output sent to the refund key holds exactly lovelace(orderAmount) (DN5).
- Lovelace-only equality is stated on canonical ledger values (one policy entry, the lovelace quantity equal to the amount, an empty value for 0); a value with zero-quantity entries is ledger-unreachable and not rowed.
- Head semantics: the source compares the HEAD of outputs_sent_to(key) and ignores later outputs to the same key. The artifact reads the element at the least index of the key's mask (`*&`), so a later output is ignored (rows acc-spend-second-merchant-output-ignored, acc-spend-second-donor-output-ignored, acc-refund-second-refund-output-ignored accept) and a wrong first output rejects even when a later one is right (rows rej-spend-merchant-head-wrong-second-right, rej-spend-donor-head-wrong-second-right, rej-refund-head-wrong-second-right); no output to the key fails like head of an empty list.
- Off-wire corner (not rowed): the Helios exhaustive switch has no else arm and may treat an out-of-range redeemer tag as its last arm, where this artifact rejects.
- Net acceptance relation: 48-row original-shaped battery, 19 original accepts, 29 original rejects, 48 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc. Rows: 48 tested.

## pascard

- Lane w3d3 (FAITHFUL, Wave 3d-3, 2026-12-08): the retired fail-open refusal is replaced by the donation validator itself, both redeemer branches (donation.hl:49-74). Wire shape: the Helios struct Datum is a bare list [orderAmount, orderId, adaUsdPrce] of which only the head Integer is read (row acc-spend-datum-unread-fields); Redeemer Spend = Constr 0, Refund = Constr 1; the four key hashes are the source constants. Spend: donation = max(minAda, 10 percent by integer division), merchant = order - donation (rows acc-spend-order-exactly-at-min, acc-spend-small-order-min-donation, rej-spend-minimum-donation-not-applied, rej-spend-order-below-min-donation-merchant-negative); the admin signs (rows rej-spend-no-admin-signature, rej-spend-merchant-signs-not-admin); the HEAD sender output of the merchant and of the donor holds exactly lovelace(merchantAmt) / lovelace(donationAmt) (rows rej-spend-merchant-short-by-one, rej-spend-donor-over-by-one, rej-spend-merchant-output-carries-token, rej-spend-merchant-head-wrong-second-right, rej-spend-no-merchant-output, rej-spend-merchant-hash-at-script-credential). Refund: admin signs and the head refund output holds exactly lovelace(orderAmount) (rows acc-refund-honest, rej-refund-over-by-one, rej-refund-no-refund-output, rej-refund-head-wrong-second-right). Value == is exact (quantity-wise, absent = 0), reproduced over Out.ValueData. 46-row r37 value battery (17 accepts, 29 rejects; pinned pluc, default and -O1; r37-batteries/CU-205.json). Disclosed out-of-battery corners: the Helios exhaustive switch's last arm may be the fallback for an out-of-range redeemer tag while the artifact rejects tags other than 0 and 1 and no row asserts that wire shape; the source never inspects the purpose while the V3 artifact requires Spending to read the datum; duplicate-key Value maps (ledger unreachable) are not instantiated.
- Datum encoding (donation.hl:3-7): the Helios struct Datum travels on the wire as a bare list of three items [orderAmount, orderId, adaUsdPrce], not as a constructor; the battery rows carry that same bare list, so it is the original's own shape and not a relocated or stand-in record.
- (retired form, superseded w3d3) Lane l88 r27 (batch E4, verified centrally):
- (retired form, superseded w3d3) RECORDED GAP: Fail-open (wrong-split and merchant-less spends pass the AtLeast subset); located refusal, no artifact ships
- (retired form, superseded w3d3) Spend honest guard MerchantRemainderAndDonorExactHeadOutputs: DN2/DN3 exact head equality (donation.hl:64-65); the AtLeast subset admits wrong splits.
- (retired form, superseded w3d3) Refund honest guard RefundHeadOutputEqualsOrderAmountExactly: exact-amount leg inexpressible; head-of-empty merchant leg (donation.hl:61-64) inexpressible. [CAP:VALUE-SUM] [CAP:OUTPUT-SCAN] [CAP:LOOPS]
- (retired form, superseded w3d3) Admin signature leg DN1 (donation.hl:63) stays expressible.
- (retired form, superseded w3d3) Battery refs: CU-205.prefail.json (fail-open proof vs the current compiling form, runner reports CLAIM-NOT-VERIFIED) and CU-205.json (refusal battery, rows [], claim RECORDED-GAP, runner reports CLAIM-VERIFIED).
- (retired form, superseded w3d3) Net acceptance relation vs source: the unit accepts nothing (no artifact ships); the recorded cost is liveness only. Review sets the posture (PAS-19).
- (retired form, superseded w3d3) `pascard parse` stays exit 0 (route-sweep compatibility); `pascard check` and `pascard compile` (default, -O1) refuse with the located [PASC-EP-E008] unknown-predicate diagnostic and no artifact is written.

- (retired form, superseded w3d3) Split arithmetic dropped: getDonationAmt orderAmount*(100-SPLIT)/100 (donation.hl:39-40) inexpressible - no arithmetic operators (PAS-15(11)), no function declarations (PAS-15(7)) [CAP:ARITH].
- (retired form, superseded w3d3) Conditional min-Ada floor (if/then/else, donation.hl:42-46) dropped as a branch (PAS-15(5)); its guaranteed consequence survives as the donor >= minAda lower bound.
- (retired form, superseded w3d3) Merchant exact-amount output leg (donation.hl:64) dropped - depends on the dropped arithmetic; no sound expressible lower bound exists for the merchant remainder. [CAP:ARITH] [CAP:OUTPUT-SCAN]
- (retired form, superseded w3d3) Both exact-equality value checks (donation.hl:65,73) weakened to AtLeast lower bounds - no value-equality form on this surface; net acceptance relation strictly weaker (stated in header, PAS-19). [CAP:VALUE-SUM]
- (retired form, superseded w3d3). TxOutput outputs_sent_to outputs (donation.hl:60-61,70). Head-of-outputs selection outputs_sent_to(pkh).head dropped - no output enumeration or collection head on this surface (PAS-15(6)/(8)); AtLeast is recipient-level, not a first-output exact check. [CAP:OUTPUT-SCAN] [CAP:LOOPS]
- (retired form, superseded w3d3) merchantPkh const (donation.hl:15) omitted - its only use is the dropped merchant leg (CU-011 goal precedent); the value remains recoverable from the pinned source at donation.hl:15.
- (retired form, superseded w3d3). Source SPLIT=90 Int (donation.hl:31), and const version (donation.hl:37). Not carried - SPLIT feeds only the dropped arithmetic; version is never read in the source.
- (retired form, superseded w3d3) Datum ABI deviation: orderId and adaUsdPrce (ByteArray) fields dropped (ByteArray stays outside the evidenced field-type register, PAS-15(10); CU-005/CU-207 precedent) - record has 1 field where the source has 3.
- (retired form, superseded w3d3) Trace labels DN1..DN5 (donation.hl:63-73) dropped - no trace form on this surface; a failed require aborts silently.

(retired form, superseded w3d3) Lane uncertainties for the reviewer: Parse not run: the work order forbids running parsers/compilers; the controller verifies. The artifact is route-register shell 2, which the style-guide parse-gate note expects to parse. Unknown whether the route's implicit Datum binding accepts the source's 3-field datum against this 1-field record (decode behavior recorded as unknown, CU-207 precedent); if it rejects, source-accepted transactions fail here and the net relation changes from strictly-weaker to incompatible. ValuePaidToAtLeast is assumed to bound total payments per recipient; under a single-output reading the donor/refund lower bounds still hold for every source-accepted transaction (donation == donationAmt >= minAda; refund == orderAmount).


- (retired form, superseded w3d3) Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(admin); 2-arm constr dispatch. Verdict battery pairs-6.json CU-205 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 20 contexts.

## R4-P3 CC-0238 posture (2026-10-13, lane R4P3)

Class derivation (strict callback-subject mesh, DESIGN-REVIEW.md SS1 method):
this unit's higher-order-callback (CC-0238 sub-shape (b)) bullets are:

  - cabol #5: getDonationAmt (parameterized helper) inlined in the Spend arm — no parameterized subroutines (CBL-25).
  - adabasic #2: no FUNCTION/constant/arithmetic statements exist (ABA-20); policy recorded in comments.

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

  - cabol — inline the callee body as named paragraphs under PERFORM (passes nothing, CBL-25) plus CALL builtin probes for the intrinsic parts (LD-C4 catalogue); what cannot inline records the gap (CBL-26, citing CBL-25).
  - adabasic — flat legs of one SPENDING validator with the delegated policy carried as owed-policy comments (ABA-20 FUNCTION row; no iteration, ABA-13; posture rungs ABA-22).

Single-bullet unit at the dossier's mesh (the CBL-25 inlining disclosure); the pascard/karda cells' getDonationAmt bullets block on arithmetic — their own classes.

Unblocking condition: a FUTURE campaign's explicit surface design — a
sanctioned function-typed parameter/combinator form worked across all five
languages. Unreachable in this campaign by law: SUB-PARAM-1 fixes the
parameter channel DATA ONLY, and the goal forbids inventing the interpreter
surface. Until then the terminal state is the recorded re-derivation
posture: concrete first-order instances, per-language spellings above.

- Lane 90 r31 (ADDENDUM 13(3) corpus ledger): RECORDED GAP. The exact merchant/donor/refund payment legs (donation.hl:64-65,73) are fail-open, value-proven by r34 battery CU-205-donation.prefail (artifact ACCEPTS a source-shaped spend the source REJECTS; default and -O1, pinned pluc). The guard cannot be restored on the locked surface (the exact-payment legs (donation.hl:64-65,73) need output and value traversal), so the artifact now refuses: the honest guard ExactSplitPaymentsMade[tx;datum] spells the source check with an inexpressible operand and `karda check` / `karda compile` refuse with the located KARD-E2905 diagnostic (line 111), no artifact ships. Battery CU-205-donation.json re-verifies the refusal (CLAIM-VERIFIED).
