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

- Lane w3d3 (FAITHFUL, Wave 3d-3, 2026-12-08): the retired refusal is replaced by the validator itself; validator(context: ScriptContext) (nft_marketplace_validator.py:29-47). Wire shape: the Tuple datum is the bare list [price, address, cancel_key] (one wire-shape assumption: an OpShin Tuple is carried as a Plutus list) and the redeemer is a data Integer, Buy = 0, Cancel = 1. Buy (has_valid_payment :14-26): some output has the datum's whole Address and a value data-equal to the price (exact: rows rej-buy-overpay, rej-buy-underpay, rej-buy-extra-token, rej-buy-missing-token) and an inline datum data-equal to the spent out-ref (rows rej-buy-no-datum-on-payment, rej-buy-datum-hash-on-payment, rej-buy-datum-other-outref-index), found by a scan that continues past non-qualifying outputs (rows acc-buy-first-candidate-lacks-link-second-has, acc-buy-payment-among-other-outputs) and never sums payments (row rej-buy-price-split-over-two-outputs); whole-address equality (rows rej-buy-vendor-stake-part-differs, acc-buy-vendor-with-stake-part). Cancel: the cancel key among the signatories (rows acc-cancel-signed, rej-cancel-unsigned, rej-cancel-vendor-signs-not-cancel-key). Other redeemers and purposes assert False (rows rej-redeemer-two, rej-minting-purpose). 39-row r37 value battery (14 accepts, 25 rejects; pinned pluc, default and -O1; r37-batteries/CU-107.json). Disclosed out-of-battery corners: the Tuple-as-list wire assumption above; the artifact requires exactly three list items and no row asserts an over-long list; price and address are raw Data on Buy and undecoded on Cancel; the V3 artifact reads the datum from the Spending ScriptInfo where the V2 source resolves it with own_datum_unsafe.
- (retired form, superseded w3d3) Lane l88 r27 (batch C6, verified centrally):
- (retired form, superseded w3d3) RECORDED GAP (lane 88 r27, C6): the unit ships no artifact. fail-open Buy arm: the exact-value conjunct (equals_data, nft_marketplace_validator.py:20) loosens to a floor and the lot-continuation conjunct (inline datum data-equal to the spent out-ref, :17-18,22-24) is dropped -- an overpaid Buy and an unlinkable Buy the source rejects are accepted; the unit refuses instead of shipping the divergent corpus form.
- (retired form, superseded w3d3) Exact-equality payment: the surface pays floors through ValuePaidToAtLeast (PAS-12), so the exact-payment conjunct loosens to a floor.
- (retired form, superseded w3d3) lot-continuation conjunct inexpressible -- no output enumeration (PAS-15(6)), no output-datum inspection with inline-vs-hash discrimination, no TxOutRef data equality (PAS-15(8) family) [CAP:OUTPUT-SCAN].
- (retired form, superseded w3d3) price is a multi-asset Value in the source, Integer lovelace reading here -- native-token prices reject at the datum binding (disclosed narrowing, CU-097/CU-105 precedent).
- (retired form, superseded w3d3) redeemer ABI deviation: source redeemer is a data Integer (0/1); the corpus enum binds Constr 0/1 -- a source-ABI Integer redeemer does not decode into the declared enum.
- (retired form, superseded w3d3) Address retyped PaymentKeyHash (CU-105/CU-094 precedent); purpose assert held structurally.
- (retired form, superseded w3d3) Honest guard: require(BuyPaymentExactAndLinked(ctx.TxInfo, D.address, D.price)) in the Buy arm spells the source's has_valid_payment check (:14-26); no key is fabricated.
- (retired form, superseded w3d3) faithful Cancel arm (SignedBy cancel_key, :43-45) kept byte-identical -- the refusal trips only on the Buy arm gate.
- (retired form, superseded w3d3) parse stays exit 0 (route-sweep compatibility); no artifact is written by check or compile.
- (retired form, superseded w3d3) Net acceptance relation vs source: the unit accepts nothing (no artifact ships); the recorded cost is the unit's liveness (the source-accepted paths unreachable on the refused form). Review sets the posture (PAS-19).

- (retired form, superseded w3d3) Exact-value payment conjunct (equals_data(output.value, price), :20) loosens to the ValuePaidToAtLeast floor — no exact-equality payment predicate is evidenced (PAS-12); fail-open on this conjunct (over/extra-token payment now satisfies Buy). [CAP:VALUE-SUM]
- (retired form, superseded w3d3) Lot-continuation conjunct dropped fail-open: paying output must carry an inline datum (SomeOutputDatum, :22-24) data-equal to the spent input's own TxOutRef (:17-18,:23-24) — needs output enumeration (PAS-15(6)) and output-datum inspection with inline-vs-hash discrimination plus TxOutRef data equality (PAS-15(8) family); this conjunct is what consumes a lot exactly once.
- (retired form, superseded w3d3) has_valid_payment helper (:14-26) inlined into the Buy guard — function declarations are a gap (PAS-15(7)); its early-return exists-shape dies with the two gaps above.
- (retired form, superseded w3d3) Datum ABI narrowing: source price is a multi-asset Value, artifact price is Integer (lovelace reading; PAS-15(10)/(12)) — native-token prices have no representation and reject at the datum binding where the source accepts them; net acceptance relation is neither weaker nor stronger on the full source datum domain, strictly weaker on the artifact's decodable domain. [CAP:VALUE-SUM]
- (retired form, superseded w3d3) Address coarsening: source full Address (payment + optional staking credential) -> PaymentKeyHash field; full-address equality becomes payment-credential matching through the payment predicate (PAS-15(10); CU-105/CU-094 precedent).
- (retired form, superseded w3d3) Redeemer ABI deviation: source redeemer is a data Integer (0/1); artifact enum binds Buy/Cancel to Constr 0/1 preserving source constant order (PAS-18) — the wire shape changes, and a source-ABI Integer redeemer does not decode into the declared enum; fail direction flagged for senior review.
- (retired form, superseded w3d3) Purpose assert with 'Invalid purpose' (:32-35) becomes the purpose spending clause (no reject channel; PAS-15(4)); assert message strings dropped (PAS-07).
- (retired form, superseded w3d3) Datum fields keep source names verbatim including cancel_key (snake_case; the CU-106:104 'keep source names and order' corpus convention, against PAS-14's naming DON'T — recorded as the deliberate convention choice).
- (retired form, superseded w3d3) No validity-interval or mint constraint exists in the source and none was added; opshin.prelude/opshin.std.builtins/typing imports treated as library plumbing, not translated.

(retired form, superseded w3d3) Lane uncertainties for the reviewer: 1) ValuePaidToAtLeast's matching semantics (payment-credential vs full address; lovelace bucket) is taken from the CU-105/CU-094 header readings, not verified against the compiler — this lane is barred from running parsers/compilers, so the parse gate (dune exec pascard -- parse) was NOT run; shell 2 matches byte-level accepted siblings (CU-105:73-93, CU-106:109-135) so parse is expected but unverified here. 2) What happens when a source-ABI Integer redeemer meets the Constr-enum dispatch (reject vs accept) is not derivable from the surface evidence; the header flags it for senior review. 3) Net relation 'neither weaker nor stronger on the full source datum domain' rests on Integer price fields rejecting non-lovelace Value prices at the datum binding — the same ABI reading CU-097/CU-105 use.
- (retired form, superseded w3d3) Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(cancel_key); 2-arm constr dispatch. Verdict battery pairs-4.json CU-107 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 16 contexts.

## adabasic

- Wave 3d-3 re-expression (ADDENDUM 13(3)): the unit is open-world Structured BASIC (`VALIDATOR Marketplace SPENDING CONTEXT Ctx`) compiled through the shared `Cardano_ir` lowering; the retired v0.1.0 closed-world spelling and its recorded refusal are replaced. Result: FAITHFUL, 40 battery rows (14 accept/accept, 26 reject/reject, 0 disclosed; approved pluc, default and -O1 agree).
- Datum and redeemer: `NftMarketplaceDatum = Tuple[Value, Address, PubKeyHash]` (nft_marketplace_validator.py:11) is an OpShin Tuple carried as a bare Plutus list, read with `UN_LIST_DATA` and unpacked by position through a counting `FOR EACH` (the list must hold exactly three items; an over-long list is not exercised by any row). The price and address stay raw Data because the source compares them whole; the cancel key is decoded with `UN_B_DATA` only on the Cancel leg. The redeemer is `DIM Act AS Integer = Ctx.Redeemer` (Buy 0, Cancel 1, :7-9,41-47): any other integer is the Invalid redeemer assert and a non-integer redeemer fails the integer decode.
- Buy (nft_marketplace_validator.py:14-26,41-42): `HasValidPayment` scans every output (no deduplication, payments are not summed): the whole `Address` and the whole `Value` are compared as Data (the `equals_data` of :20, exact), and the output datum, decoded through the ledger `OutputDatum` CHOICE, must be `Inline` (SomeOutputDatum) and equal as Data to `Ctx.OwnRef` (:22-24). The scan continues past an output that fails a later test, as the source loop does. Cancel (:43-45): the cancel key is a member of `Ctx.Signers`. Other purposes reject (:32-35); a datum-less spend rejects (own_datum_unsafe, :37).
- Stated limits, none battery-witnessed: (1) an OpShin Tuple datum being a bare list is the one wire-shape assumption every row rests on (the external pluthon/opshin type implementation is outside the pinned bytes). (2) The price and the vendor address are not decoded on Cancel and the cancel key is not decoded on Buy, as the source's lazy unpack; no row asserts an ill-typed field on the unused leg. (3) The pinned original is a V2-style script resolving its datum with own_datum_unsafe; the artifact reads the datum from the V3 Spending ScriptInfo and every row is fed through the V3 ScriptContext. Fail-open audit: no battery row where the original rejects and the artifact accepts.

## karda

- Wave 3d-3 continuation 2: `PlutusV3.spending[`data; `int; market]`. The datum is the source's `Tuple[Value, Address, PubKeyHash]` (nft_marketplace_validator.py:11), a bare three-item list on the wire, read as raw Data by position (`PlutusV3.unList`, then `@ 0`, `@ 1`, `@ 2`) with the price decoded as a map and the cancel key as bytes (the tuple unpack at :39). The redeemer is the source's int (:7, :38).
- BUY (redeemer 0, :41-42), the payment leg that blocked the earlier release: `has_valid_payment` (:14-26) holds when some output pays the datum address (the whole Address, staking part included), carries a Value Data-equal to the price (`equals_data`, :20) and an inline datum Data-equal to the spent out-ref (:22-24). The artifact counts the outputs with `tx.out.addr ~ address`, `tx.out.val ~ price`, `tx.out.dkind = 2` (inline datum only: a hash or absent datum never qualifies) and `tx.out.datum ~ tx.spent`, all in one masked count; each output is compared whole, so a price split over two outputs rejects (row rej-buy-price-split-over-two-outputs). No signature is read on Buy (row acc-buy-no-signature-needed), and the cancel key signing cannot stand in for the payment (row rej-buy-cancel-key-signs-but-no-payment).
- CANCEL (redeemer 1, :43-45): the cancel key is among the signatories. Any other redeemer integer rejects (:46-47, rows rej-redeemer-two, rej-redeemer-negative), as does a non-integer redeemer (rows rej-redeemer-constr-not-int, rej-redeemer-bytes), a datum with fewer than three items (row rej-datum-two-items), a Constr datum (row rej-datum-constr-not-list) and any purpose other than spending (row rej-minting-purpose, :32-35). The datum is read from the ScriptInfo; the source resolves it from the own input (`own_datum_unsafe`, prelude.py:164-172); the ledger fixes both to the same datum.
- Not battery-witnessed and not claimed: a datum list with more than three items (whether the source's tuple unpack rejects it depends on the compiler's trace setting) and the exact shape of a price that is not a map on the Cancel path.
- Claim: FAITHFUL (39-row battery: 14 original accepts, 25 original rejects, 39 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc). Rows: 39 tested. The earlier RECORDED-GAP form (a refusal on a locked-surface `HasValidPayment` helper) is retired.

Off-wire datum shape Constr 0 [Map, Constr, B] (tag-0): rejected on both sides (verdicts match); rows rej-datum-constr-not-list.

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
