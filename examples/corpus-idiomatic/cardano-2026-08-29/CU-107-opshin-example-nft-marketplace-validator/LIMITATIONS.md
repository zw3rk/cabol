# LIMITATIONS — CU-107-opshin-example-nft-marketplace-validator

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Buy leg fail-closed: has_valid_payment (source:14-26) is untranslatable — no locked-surface spelling for a dynamic list of structured outputs, whole-Value/whole-Address Data equality (equals_data), SomeOutputDatum introspection, or runtime list length (all CBL-25); redeemer 0 now always REJECTs (CBL-28 rung b).
- Net acceptance relation: strictly stronger than source — every tx this artifact accepts the source accepts (Cancel leg exact; same purpose/datum-shape/unknown-redeemer rejections); every source-valid Buy is rejected here; never fail-open.
- Datum price/Address fields carried as opaque USAGE DATA (no VALUE/ADDRESS typed usage on the locked surface); decode checks tag 0 + arity 3 + 28-byte cancel key only.
- TxInfo decoded only at signatories (field 8); outputs (field 2) stays FILLER (same CBL-25 gap), so outputs get no decode checks beyond 'some Data'.
- SPENDING-REF (own input TxOutRef) decoded per locked FC01 profile but policy-unused; its equals_data use inside has_valid_payment is part of the Buy-leg gap.
- Non-Spending purpose rejects atomically at the TAG 1 LINKAGE decode instead of the source's isinstance assert — same accept/reject outcome, different failure site.
- Integer-redeemer dispatch via EVALUATE REDEEMER WHEN 0/1/OTHER is grammar-composable (CBL-09/CBL-14) but unexercised by LOCK/FC00-07/siblings; flagged for reviewer confirmation.
- No parser/build run in this lane (ask forbids it): parse conformance not verified here; textual checks run instead were shasum -a 256 (matched fe7c23ba...), header-token order, tab scan (0), 72-col scan (code area clean), forbidden-token scan.

Lane uncertainties for the reviewer: 1. Numeric WHEN spell: EVALUATE REDEEMER WHEN 0 / WHEN 1 composes documented EVALUATE/WHEN (CBL-14; FC06:45 string form) with a USAGE INTEGER subject (LOCK:37 TX-INDEX usage) — unexercised by LOCK, FC00-FC07 and every sibling corpus artifact (those use EVALUATE MATCHING for Constr-union redeemers; an int is not a Constr). The lane may not run the parser (ask forbids it), so the reviewer should confirm the WHEN literal slot accepts numeric literals. 2. REJECT literals ("SALE PAYMENT CHECK NOT EXPRESSIBLE", "INVALID REDEEMER", "SPENDING DATUM IS REQUIRED") are lane-chosen; source texts are assert "Invalid redeemer", a message-less signature assert, and the own_datum_unsafe raise. 3. Whole-artifact parse conformance not verified in-lane (forbidden); controller verifies.

## pascard
- Lane l88 r27 (batch C6, verified centrally):
- RECORDED GAP (lane 88 r27, C6): the unit ships no artifact. fail-open Buy arm: the exact-value conjunct (equals_data, nft_marketplace_validator.py:20) loosens to a floor and the lot-continuation conjunct (inline datum data-equal to the spent out-ref, :17-18,22-24) is dropped -- an overpaid Buy and an unlinkable Buy the source rejects are accepted; the unit refuses instead of shipping the divergent corpus form.
- Exact-equality payment: the surface pays floors through ValuePaidToAtLeast (PAS-12), so the exact-payment conjunct loosens to a floor.
- lot-continuation conjunct inexpressible -- no output enumeration (PAS-15(6)), no output-datum inspection with inline-vs-hash discrimination, no TxOutRef data equality (PAS-15(8) family) [CAP:OUTPUT-SCAN].
- price is a multi-asset Value in the source, Integer lovelace reading here -- native-token prices reject at the datum binding (disclosed narrowing, CU-097/CU-105 precedent).
- redeemer ABI deviation: source redeemer is a data Integer (0/1); the corpus enum binds Constr 0/1 -- a source-ABI Integer redeemer does not decode into the declared enum.
- Address retyped PaymentKeyHash (CU-105/CU-094 precedent); purpose assert held structurally.
- Honest guard: require(BuyPaymentExactAndLinked(ctx.TxInfo, D.address, D.price)) in the Buy arm spells the source's has_valid_payment check (:14-26); no key is fabricated.
- faithful Cancel arm (SignedBy cancel_key, :43-45) kept byte-identical -- the refusal trips only on the Buy arm gate.
- parse stays exit 0 (route-sweep compatibility); no artifact is written by check or compile.
- Net acceptance relation vs source: the unit accepts nothing (no artifact ships); the recorded cost is the unit's liveness (the source-accepted paths unreachable on the refused form). Review sets the posture (PAS-19).

- Exact-value payment conjunct (equals_data(output.value, price), :20) loosens to the ValuePaidToAtLeast floor — no exact-equality payment predicate is evidenced (PAS-12); fail-open on this conjunct (over/extra-token payment now satisfies Buy). [CAP:VALUE-SUM]
- Lot-continuation conjunct dropped fail-open: paying output must carry an inline datum (SomeOutputDatum, :22-24) data-equal to the spent input's own TxOutRef (:17-18,:23-24) — needs output enumeration (PAS-15(6)) and output-datum inspection with inline-vs-hash discrimination plus TxOutRef data equality (PAS-15(8) family); this conjunct is what consumes a lot exactly once.
- has_valid_payment helper (:14-26) inlined into the Buy guard — function declarations are a gap (PAS-15(7)); its early-return exists-shape dies with the two gaps above.
- Datum ABI narrowing: source price is a multi-asset Value, artifact price is Integer (lovelace reading; PAS-15(10)/(12)) — native-token prices have no representation and reject at the datum binding where the source accepts them; net acceptance relation is neither weaker nor stronger on the full source datum domain, strictly weaker on the artifact's decodable domain. [CAP:VALUE-SUM]
- Address coarsening: source full Address (payment + optional staking credential) -> PaymentKeyHash field; full-address equality becomes payment-credential matching through the payment predicate (PAS-15(10); CU-105/CU-094 precedent).
- Redeemer ABI deviation: source redeemer is a data Integer (0/1); artifact enum binds Buy/Cancel to Constr 0/1 preserving source constant order (PAS-18) — the wire shape changes, and a source-ABI Integer redeemer does not decode into the declared enum; fail direction flagged for senior review.
- Purpose assert with 'Invalid purpose' (:32-35) becomes the purpose spending clause (no reject channel; PAS-15(4)); assert message strings dropped (PAS-07).
- Datum fields keep source names verbatim including cancel_key (snake_case; the CU-106:104 'keep source names and order' corpus convention, against PAS-14's naming DON'T — recorded as the deliberate convention choice).
- No validity-interval or mint constraint exists in the source and none was added; opshin.prelude/opshin.std.builtins/typing imports treated as library plumbing, not translated.

Lane uncertainties for the reviewer: 1) ValuePaidToAtLeast's matching semantics (payment-credential vs full address; lovelace bucket) is taken from the CU-105/CU-094 header readings, not verified against the compiler — this lane is barred from running parsers/compilers, so the parse gate (dune exec pascard -- parse) was NOT run; shell 2 matches byte-level accepted siblings (CU-105:73-93, CU-106:109-135) so parse is expected but unverified here. 2) What happens when a source-ABI Integer redeemer meets the Constr-enum dispatch (reject vs accept) is not derivable from the surface evidence; the header flags it for senior review. 3) Net relation 'neither weaker nor stronger on the full source datum domain' rests on Integer price fields rejecting non-lovelace Value prices at the datum binding — the same ABI reading CU-097/CU-105 use.
- Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(cancel_key); 2-arm constr dispatch. Verdict battery pairs-4.json CU-107 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 16 contexts.

## adabasic

- Buy leg fail-closed: artifact rejects all buys (REJECT "buy payment cannot be verified"); source accepts ones meeting has_valid_payment (:14-26, :42) — strictly stronger on this leg.
- has_valid_payment's output scan inexpressible: general per-output iteration refuses (probe ABA-13-foreach.abas) while the bounded paid-to+SUM scan spells (probe ABA-13-foreach-ok.abas) but cannot carry the payment check.
- Output-address equality, equals_data(output.value, price), and inline SomeOutputDatum datum==own_input identity (:20-24) inexpressible: no output/value/datum projections or data-equality predicate (ABA-08, ABA-20).
- Int redeemer spelled as named CASE labels (Buy=0, Cancel=1, source constants :8-9); no attested numeric CASE label on the locked surface; CASE ELSE rejects all other values, mirroring the source's assert False (:46-47).
- USES NftListingDatumV1 is a campaign datum-module stand-in; no schema product resolves at this base (fixture VestingDatumV1 parity; schema provisioning is controller-owned).
- Datum fields Price and Address are decoded but never read — their only consumer, has_valid_payment, is the fail-closed leg.
- Non-Spending-purpose rejection moved from the source's assert False "Invalid purpose" (:34-35) to SPENDING CONTEXT (LD-A3) — same outcome, different rejection site.
- Source message "Invalid redeemer" rendered as the house spelling "unsupported redeemer" (LD-A4 supplemental form; CU-105 precedent).
- Helper has_valid_payment is inlined as rationale comments plus the fail-closed REJECT: named FUNCTIONs and CONSTs spell (probes ABA-20-function-ok.abas, ABA-16-const-bytes.abas) but cannot carry the helper's operands; no syntax invented.
- Parse route not run by this lane (forbidden by the work order); controller owns verification per checklist A5/A6.
- Net acceptance relation as text (unreached — the unit refuses with [ABAS-E2288] at CU-107-opshin-example-nft-marketplace-validator.abas:74:20 and ships no artifact): strictly stronger overall — Buy reject-all; Cancel neither weaker nor stronger modulo the stand-in datum decode as written; purposes and unknown redeemers aligned. Intended record, unshipped. (r29 B4: earlier drafts cited E2218 at 46:23 from a superseded DIM spelling; the ledger diagnostic above is the live refusal.)

Lane uncertainties for the reviewer: Numeric CASE labels for the source's int redeemer stay a reviewer-confirm item; I used the source's own constant names (Buy=0, Cancel=1) as CASE labels with the mapping disclosed in the header comments - reviewer may prefer another presentation. USES NftListingDatumV1 is the campaign datum-module stand-in (schema provisioning is controller-owned at base 2c2700d; fixture VestingDatumV1 parity, CU-105 precedent); its 'Price Value' field mirrors the opshin type name - the field is never read, so its Value spelling stays controller-owned. Parse route NOT run: the work order forbids this lane from running parsers/builds/compilers; per the style guide the current route rejects locked-surface forms at this base anyway, so the artifact is accepted-pending-route (A5/A6, controller-owned). Net acceptance relation (stated in header comments): strictly stronger overall - reject-all Buy; Cancel aligned modulo the stand-in decode.

## karda

- Redeemer dispatch (Buy=0 :8, Cancel=1 :9, dispatch :41-45, "Invalid redeemer" else :46-47) inexpressible under KRD-15(4); artifact is redeemer-blind, stating only the Cancel signer guard (CU-021/CU-011/CU-105 disposition).
- Buy leg has_valid_payment (:14-26) unrendered: needs tx.outputs traversal, output-address equality, equals_data value-vs-price (:20), SomeOutputDatum inline-datum inspection (opshin/ledger/api_v3.py:271-278), and equals_data datum-vs-own-outref (:22-24) - KRD-15(5)/(6) gaps; contract kept as comment, not code.
- Net acceptance relation: neither weaker nor stronger - weaker: cancel_key-signed txs admitted for any redeemer incl. out-of-range {0,1}; stronger: source-valid Buys without the cancel signature reject.
- Datum module NftMarketplaceDatumV1 is a lane-declared module record (locked installed set carries only VestingDatumV1); price's Value and address's Address spellings are module-record gaps; cancel_key uses the attested PubKeyHash spelling.
- opshin Tuple->Data constr-tag encoding unverified from the snapshot (external pluthon dependency); artifact makes no tag claim - module-record decision.
- Source asserts are message-less (:42,:45); require text "cancel key did not sign" is lane-chosen diagnostic, not policy.
- No syntax-route check run (lane forbids compiler runs; base route rejects the locked surface) - artifact verified per A6 accepted-pending-route, pending controller wave-gate re-verification.

Lane uncertainties for the reviewer: 1) The on-chain constr-tag encoding of opshin's Tuple datum could not be verified from the corpus snapshot: TupleType lowers via plt.FunctionalTupleAccess (opshin/type_impls.py:1042-1094), defined in the external pluthon dependency, which is not vendored in the snapshot. The artifact therefore makes no tag claim; the module record owns it. 2) Route check not run: lane law forbids running parsers/compilers, and the base-commit route rejects the locked surface outright (style guide verification note, A6 accepted-pending-route) - controller re-verifies at the wave gate. 3) The redeemer-blind single-arm render follows the CU-105 sibling; if review prefers reject-all for this unit, the artifact needs one-line amendment.

## cardalog

- Buy-leg payment precondition fully gapped: tx.outputs enumeration has no attested locked-surface relation (CLG-15; CU-094/CU-105/CU-106 precedent) - the Buy clause keeps the tag + present-datum expressible subset.
- Whole-Address equality output.address == datum address (source:20) gapped - no output-address relation; Address stays a named ignore typed as an address (no pkh reduction in source).
- equals_data(output.value, price) whole-Value Data equality (source:20) gapped - no data-equality or value relation; Price is a full multi-asset Value, not lovelace-only.
- Inline-datum presence requirement (SomeOutputDatum, source:22) gapped - no output-datum relation.
- Inline-datum payload == own input TxOutRef-as-Data (source:17,22-24) gapped - no TxOutRef-to-Data coercion or opaque-Data equality; _TxOutRef stays a schema-checked named ignore whose only on-chain use is gapped.
- Source redeemer is integer Data I(0)/I(1), not a constructor; attested dispatch relation tx_redeemer_constr/1 spells constructor tags - surface mismatch disclosed; tag values 0/1 coincide with source constants Buy=0/Cancel=1.
- Tag dispatch over tx_redeemer_constr is pre-lock attested only (FC05/FC06 dispatch) - pending-route on the locked surface (CLG-15).
- Datum module nft_marketplace_datum_v1 is named per the <datum>_v1 convention but not a resolvable product at base commit 2c2700dcc4 - accepted-pending-route (A6).
- Net acceptance relation (CLG-17): weaker than the source - Buy is a strict superset (accepts with no payment guarantee), Cancel is equal (cancel_key must sign), and non-Spending purposes, missing datums, and non-0/1 redeemers reject in both.

Lane uncertainties for the reviewer: 1. Datum field types (Value/Address/PubKeyHash) live in imported nft_marketplace_datum_v1, a convention module not resolvable at the base commit; if the product module later types Price as lovelace-only, only the typing note changes (the field feeds only a gapped check). 2. Integer redeemer: no attested integer-redeemer relation exists on the locked surface, so I used the sibling-attested tx_redeemer_constr tag idiom with the constr/int mismatch disclosed; if a tx_redeemer_integer/1 is later pinned, the selectors should migrate. 3. Buy-leg posture: expressible-subset (CLG-17 rung (a)) per the queued CU-094/CU-105 precedents, not fail-closed rung (b); the controller reconciles the posture across the unit's languages. 4. cardalog check/plan NOT run: the ask prohibits running parsers/compilers; route status is inherited from the style guide's HARNESS baseline (pre-lock checker), so the artifact is accepted-pending-route (A6).

## R4-P3 CC-0238 posture (2026-10-13, lane R4P3)

Class derivation (strict callback-subject mesh, DESIGN-REVIEW.md SS1 method):
this unit's higher-order-callback (CC-0238 sub-shape (b)) bullets are:

  - pascard #3: has_valid_payment helper (:14-26) inlined into the Buy guard — function declarations are a gap (PAS-15(7)).
  - adabasic #9: no functions/constants on the locked surface — helper has_valid_payment is inlined as rationale comments plus the fail-closed REJECT (ABA-13/16/20); no syntax invented.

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

  - pascard — flat legs in the PAS-17 shell (guard comparisons; no function declarations, PAS-15(7)); the callback's per-case policy restates flat or drops disclosed (PAS-19 posture rungs).
  - adabasic — flat legs of one SPENDING validator with the delegated policy carried as owed-policy comments (ABA-20 FUNCTION row; no iteration, ABA-13; posture rungs ABA-22).

Same inlining-disclosure shape as the counted CU-058 (must_be_signed_by)
and CU-208 (traceIfFalse) units: a first-order source helper re-derived by
inlining. The unit's other has_valid_payment-bearing cells stay out of the
strict mesh with named reasons: cabol #1 (its named blockers are all
data-shape — dynamic structured-output list, whole-Value/whole-Address data
equality, SomeOutputDatum introspection, runtime list length, all CBL-25;
the function form is not among the named blocked forms, unlike the two
counted cells which name the declaration gap directly), adabasic #2 (no
loop — the iteration class), karda #2 (tx.outputs traversal and view gaps
KRD-15(5)/(6)), cardalog #1 (outputs enumeration has no attested relation,
CLG-15).

Unblocking condition: a FUTURE campaign's explicit surface design — a
sanctioned function-typed parameter/combinator form worked across all five
languages. Unreachable in this campaign by law: SUB-PARAM-1 fixes the
parameter channel DATA ONLY, and the goal forbids inventing the interpreter
surface. Until then the terminal state is the recorded re-derivation
posture: concrete first-order instances, per-language spellings above.

- Lane 90 r31 (ADDENDUM 13(3) corpus ledger): RECORDED GAP. The Buy payment leg (has_valid_payment, nft_marketplace_validator.py:14-26, applied :42) is inexpressible on the locked surface (no redeemer view, no tx.outputs traversal, no output-address/value/inline-datum equality), so the pre-gap form ACCEPTED a Buy-redeemer spend signed by the cancel key with no seller-price output that the source REJECTS (value-proven: r34 battery CU-107-opshin-example-nft-marketplace-validator.prefail, CLAIM-NOT-VERIFIED, default and -O1, pinned pluc). The leg cannot be restored on the locked surface (KRD-15(4)/(5)/(6)); converted to the located KARD-E2905 refusal (HasValidPayment[tx;datum]), no artifact ships. Battery CU-107-opshin-example-nft-marketplace-validator.prefail value-proves the gap (CLAIM-NOT-VERIFIED, default and -O1, pinned pluc) and battery CU-107-opshin-example-nft-marketplace-validator.json re-verifies the refusal (CLAIM-VERIFIED). The r31 PARTIAL classification (Cancel-redeemer subset) is superseded.
