# LIMITATIONS — CU-105-opshin-example-marketplace

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- FAITHFUL (Wave 3d-2 re-expression, ADDENDUM 13(3)): the unit is open-world Structured BASIC (`VALIDATOR Marketplace SPENDING CONTEXT Ctx`) compiled through the shared `Cardano_ir` lowering; the retired v0.1.0 closed-world spelling (ABAS-E2109) is replaced. Result: 21-row dual-verdict battery (3 accept/accept, 18 reject/reject, 0 disclosed; approved pluc, default and -O1). The original is an OpShin Python validator that is not executed here: every original verdict is a source-derived oracle cited to marketplace.py lines and the contexts fed are V3 ScriptContexts.
- Stated: the datum is the original `Listing` = Constr 0 [price: Int, vendor: Address, owner: PubKeyHash] with the full `Address` (Constr 0 [Credential, Option<StakeCredential>]) (marketplace.py:4-11), the redeemer is `Buy` Constr 0 | `Unlist` Constr 1 (marketplace.py:14-26). The spending-purpose gate (marketplace.py:56-58,68-69: only `Spending` reaches the arms), `check_single_utxo_spent` (marketplace.py:39-47,61: exactly one spent input at the own input's address, the own input included; a missing own input counts 0 so `resolve_spent_utxo` fails closed), `check_paid` on Buy (marketplace.py:29-37,62-63: some single output carries at least price lovelace at exactly the whole vendor address, stake part included), and `check_owner_signed` on Unlist (marketplace.py:51-52,64-65: the owner key is among `Ctx.Signers`).
- The v0.1.0 capability-gap claims that used to be recorded here described the retired surface and are withdrawn; they are not evidence about the open-world surface.

## cabol

- check_paid inexpressible: TxInfo outputs opaque (no dynamic structured-list spelling, no value-map/lovelace introspection, no whole-address equality; CBL-25) - Buy leg fails closed (CBL-28 rung b) where source accepts a paying tx
- check_single_utxo_spent inexpressible (no runtime list count, no address equality) - guard lost on both legs; Unlist accepts multi-own-UTxO spends the source rejects
- Net acceptance relation: neither weaker nor stronger overall; Buy strictly stronger; Unlist exact modulo the lost count==1 guard
- No time policy in source, so TIME-RANGE is declared FILLER (unused), unlike LOCK/CU-112
- Banner line 6 (source-sha256) exceeds col 72 (comment-only; identical in accepted siblings CU-094:6 and CU-111:6)
- Parser/build deliberately not run by this lane; controller owns verification

Lane uncertainties for the reviewer: VENDOR is typed to the Address shape (TAG 0, two opaque children) but not to a credential alternative: the source's check_integrity checks only constructor id + exact fields and check_paid compares whole addresses, so decode-time behavior matches; if review prefers fully opaque vendor, it is a one-line change. The net-acceptance claim assumes VALIDATE SIGNATURE is exact signatory-list membership (Phase 8 LD-C3). The lost single-own-UTxO guard applies to both legs but is masked on Buy by the fail-closed reject. No parser/build was run (lane interlock); locked-surface forms are expected pending-route per style guide A6, so parse status is unverified here.

## cardalog

- check_single_utxo_spent (source 41-47, applied to both legs at line 68) approximated (r31) by the own payment credential: own_script_hash/1 plus count(tx_input_value_at_script/4) <= 1 — a spend always carries its own input, so <= 1 is == 1 here; a sibling-credential second input rejects. Exact on the battery.
- Buy's check_paid (source 32-38: some single output >= price lovelace to the whole vendor address) fail-closed (r35): the whole Buy leg is dropped — no clause selects buy_tag(0). The r31 pubkey read and the r34 script-hash read each admitted shapes the source's whole-address == rejects (battery row 9, review-r34 Z1); the whole-address comparison is inexpressible (CLG-15). Disclosed liveness loss: honest buys (battery Rows 1 and 11) reject.
- Net acceptance relation (CLG-17), r35: buy strictly stronger (rejects every context); unlist exact with the own-credential single-UTxO count — the artifact accepts nothing the source rejects (zero over-accepts).
- Redeemer tag dispatch over tx_redeemer_constr + tag facts is the FC05/FC06 idiom, pending-route on the locked surface (CLG-15); artifact is accepted-pending-route (A6).
- Datum module listing_datum_v1 is not a resolvable product at the base commit; the datum schema is carried by the import and the clause-head pattern only (CLG-15, A6).
- Vendor typed as address (whole-address equality, source line 36), not reduced to a payment key hash; the surface exposes no address-consuming relation, so Vendor stays a named ignore - no silent retyping.
- check_integrity (source 59, 61) maps to schema tag/arity/field checks over the decoded head; integrity of datum content beyond decoded fields has no counterpart (LD-D1 opaque-field residual).
- No route/parse check run by this lane (forbidden); controller verification pending - reviewer token left 'queued' per CLG-19.

Lane uncertainties for the reviewer: Provenance verified this session: `shasum -a 256` output equals the ask's value; source read in full; opshin prelude.py:72,164 and std/integrity.py:8-18 read for line cites. No parser/compiler/route check was run - forbidden for this lane (controller verifies); per the HARNESS baseline the current route rejects locked forms, so the artifact ships accepted-pending-route (A6), like CU-094/CU-112. listing_datum_v1's module/constructor spelling follows the sibling <datum>_v1 convention (vesting_params_v1, marketplace_datum_v1); the resolvable product is the controller's concern. Vendor is typed as a full address because the source compares whole-address equality (line 36); if the controller's datum product reduces addresses to payment keys, that is a trust-model change to record there.

## karda

- Redeemer dispatch (Buy/Unlist, marketplace.py:70-75) inexpressible (KRD-15(4)); the Unlist signer leg is stated redeemer-blind (CU-021/CU-011 disposition), so Buy loses its anonymity and Unlist carries no payment leg.
- check_paid dropped (marketplace.py:32-38,71): tx.outputs traversal, output-address equality, and lovelace lookup are unsanctioned views (KRD-15(5)) — net relation stronger here: no anonymous source-valid Buy can spend.
- check_single_utxo_spent dropped (marketplace.py:41-47,68): tx.inputs traversal and own-address resolution are unsanctioned views (KRD-15(5)) — net relation weaker here: an owner-signed spend unlocking multiple contract UTxOs is admitted.
- check_integrity(redeemer) (:61) and the Wrong-redeemer else (:75) dropped — no redeemer view (KRD-15(6)); malformed redeemer tags go unchecked.
- check_integrity(datum) (:59) approximated by the combinator's nominal constrType decode; opshin's recursive integrity nuance beyond tag/arity/field-type is unenforced.
- Datum-module field spellings: price as bare arbitrary-precision integer and vendor as address-union constructor have no attested locked constrType spelling; the module record owns both (CU-006/CU-011 convention) — recorded gap, not invented artifact syntax.
- require message keeps the constant prefix of check_owner_signed's f-string (:50-53); the interpolated hash echo is host formatting, not reproduced (deviation).
- Net acceptance relation against the source: neither weaker nor stronger (weaker on multi-own-UTxO owner-signed spends and datum-integrity nuance; stronger on anonymous buys; weaker additionally on unchecked malformed/unmatched redeemer tags) — stated per KRD-17.
- Route check not run: the ask forbids running parsers/compilers; per the style guide's Verification note `dune exec karda -- check` rejects the locked surface at the campaign base commit, so the artifact is accepted-pending-route (A6) — the controller verifies at the wave integration gate.

Lane uncertainties for the reviewer: ListingDatumV1 is described in the header and imported by name, resolved 'from the installed module set like the fixture's VestingDatumV1' per the adjudicated convention; whether the product datum library carries that module, and the exact spellings its record owns for the bare-integer (price) and address-union (vendor) fields, are decided at module-authoring time outside this lane. opshin's check_integrity residue beyond a nominal tag/arity/field-type decode is approximated, not proven equivalent. Soundness of the redeemer-blind render rests on the source arms sharing no contradicting fence and the Unlist path admitting every owner-signed single-UTxO spend — argued from the read source, not machine-checked (no semantic-equivalence claims made). W2 siblings cited (CU-006/CU-011/CU-018) are in-flight and unreviewed; conventions were cross-checked against accepted W1 artifacts (CU-021/CU-111/CU-112/CU-001) and the style guide.

## pascard
- Lane w3d2 (FAITHFUL, Wave 3d-2 cross-language parity): the RECORDED-GAP refusal form is retired; every source leg is now rendered over the compositional surface. The datum decodes strictly as Listing { price, vendor: Address, owner } = Constr 0 with the vendor declared as the full ledger Address (payment credential and optional staking credential, marketplace.py:6-14) and the redeemer as Buy = Constr 0 | Unlist = Constr 1 (marketplace.py:17-29), mirroring check_integrity (marketplace.py:58-61; rows rej-datum-wrong-tag, rej-datum-missing-field, rej-redeemer-tag-two, rej-no-datum); a non-spending purpose fails the Spending assert (row rej-minting-purpose-twin). check_single_utxo_spent (marketplace.py:41-47,68) resolves the own input by the ScriptInfo out-ref and counts inputs at the own WHOLE address, exactly one required, before both arms (rows rej-buy-two-contract-utxos, rej-unlist-two-contract-utxos; a key-address input and a same-script-hash input with a different staking part are not counted, rows acc-buy-extra-key-input, acc-buy-second-input-other-stake-part). Buy (check_paid, marketplace.py:32-38,70-71): some single output with >= price lovelace at the vendor whole address, no summing (rows acc-buy-honest, acc-buy-exact-price, acc-buy-overpay, acc-buy-zero-price, acc-buy-pays-vendor-among-other-outputs, acc-buy-vendor-with-stake-part, acc-buy-script-vendor, acc-buy-without-owner-signature, rej-buy-underpay-by-one, rej-buy-price-split-over-two-outputs, rej-buy-wrong-vendor-key, rej-buy-vendor-stake-part-differs, rej-buy-vendor-key-vs-script-same-hash, rej-buy-nobody-paid). Unlist (check_owner_signed, marketplace.py:50-53,72-73): the datum owner among the signatories (rows acc-unlist-honest, acc-unlist-no-payment, acc-unlist-owner-among-several-signers, rej-unlist-no-signature, rej-unlist-wrong-signer, rej-unlist-vendor-signs-not-owner). Battery r37-batteries/CU-105.json value-proves 29/29 rows at default and -O1 with the pinned pluc (13 accepts, 16 rejects, zero disclosed divergences). The assert messages (marketplace.py:38,47,53,75) have no reject channel. Disclosed out-of-battery corners: the vendor Address nested fields decode strictly with the ledger shape, and a duplicated own out-ref in the input list (ledger-unreachable) is not instantiated.
- (retired form, superseded w3d2) Lane l88 r27 (batch C6, verified centrally):
- (retired form, superseded w3d2) RECORDED GAP (lane 88 r27, C6): the unit ships no artifact. fail-open Buy arm: the corpus Buy drops the check_single_utxo_spent guard (marketplace.py:41-47,68), applied unconditionally before dispatch -- a double-satisfaction Buy the source rejects is accepted; the unit refuses instead of shipping the divergent corpus form.
- (retired form, superseded w3d2) exactly-one-contract-UTxO condition inexpressible -- no input enumeration, counting, or own-address resolution (PAS-15(6)); identical gap recorded in CU-094 [CAP:INPUT-ENUM].
- (retired form, superseded w3d2) check_paid maps to the pinned ValuePaidToAtLeast predicate on the lovelace bucket; vendor Address narrowed to PaymentKeyHash (CU-094 precedent).
- check_integrity absorbed into the typed record/enum bindings; assert message strings dropped (no reject channel).
- (retired form, superseded w3d2) Honest guard: require(SingleContractUtxoSpent(ctx.TxInfo)) in the Buy arm spells the source's exactly-one-contract-UTxO check (:41-47); no key is fabricated.
- (retired form, superseded w3d2) both Unlist-arm and Buy-arm kept requires are conjuncts of the source's own branch conditions -- nothing the source accepts is rejected on the kept legs; the Unlist arm (SignedBy owner, :50-53) is untouched.
- (retired form, superseded w3d2) parse stays exit 0 (route-sweep compatibility); no artifact is written by check or compile.
- (retired form, superseded w3d2) Net acceptance relation vs source: the unit accepts nothing (no artifact ships); the recorded cost is the unit's liveness (the source-accepted paths unreachable on the refused form). Review sets the posture (PAS-19).

- (retired form, superseded w3d2) check_single_utxo_spent — exactly one spent input at the script's own address, applied unconditionally before dispatch (marketplace.py:41-47,68) — is inexpressible: input enumeration, counting, and own-address resolution (resolve_spent_utxo :65) have no form on this surface (PAS-15(6)); identical gap recorded in CU-094 [CAP:INPUT-ENUM].
- (retired form, superseded w3d2) Net acceptance relation (PAS-19): strictly weaker than the source — the shared single-contract-UTxO guard is dropped on both branches (fail-open there); each kept require is a conjunct of the source's own branch condition, so nothing the source accepts is rejected.
- (retired form, superseded w3d2) vendor: Address narrowed to PaymentKeyHash (Address field type unevidenced, PAS-15(10); CU-094 precedent): full-address equality (payment + optional staking credential) renders as payment-credential matching via ValuePaidToAtLeast.
- (retired form, superseded w3d2) check_paid's per-output lovelace-bucket scan (value.get(b'').get(b'') >= price) maps to the pinned ValuePaidToAtLeast predicate; bucket-specificity and per-output aggregation are the predicate's pinned semantics.
- (retired form, superseded w3d2) assert message strings dropped (no reject-with-message form, PAS-15(4)/PAS-07); a failed require aborts silently.
- (retired form, superseded w3d2) check_integrity(datum)/check_integrity(redeemer) are expressed as the surface's typed record/enum decoding rather than separate statements (CU-112 precedent).

(retired form, superseded w3d2) Lane uncertainties for the reviewer: ValuePaidToAtLeast's pinned aggregation (per-output vs summed) versus the source's per-output lovelace-bucket scan is the one semantic seam; the mapping follows accepted CU-094 and is flagged for senior review. vendor-as-PaymentKeyHash matches only the payment credential of the source Address; no full-Address form exists on this surface. Parse gate not run (forbidden here — controller verifies per A5/A6); conformance rests on form-equivalence with accepted shell-2 case-dispatch artifacts (CU-012:89-119, CU-204:68-89) and FC05 vault:15-26. A sibling .cabol artifact exists in the unit directory from the parallel cabol lane; untouched by this lane.
- (retired form, superseded w3d2) Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(owner); 2-arm constr dispatch. Verdict battery pairs-4.json CU-105 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 16 contexts.
## R4-P3 CC-0238 posture (2026-10-13, lane R4P3)

Class derivation (strict callback-subject mesh, DESIGN-REVIEW.md SS1 method):
this unit's higher-order-callback (CC-0238 sub-shape (b)) bullets are:

  - adabasic #8: source helper functions are inlined as comments + single statements — no functions/loops/constants exist on the locked surface (ABA-13/16/20) and none were invented.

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

  - adabasic — flat legs of one SPENDING validator with the delegated policy carried as owed-policy comments (ABA-20 FUNCTION row; no iteration, ABA-13; posture rungs ABA-22).

Mesh-edge adjudication (explicit): this bullet is counted IN. The function
form is a leading named blocked form ("no functions/loops/constants exist
on the locked surface") and the subject is the source helper functions
inlined — the same multi-blocker shape as counted CU-208 adabasic #2
(FUNCTION named alongside trace/print) and CU-107 adabasic #9; per the
DESIGN-REVIEW SS1 precedence (b) > (c) > (a), a bullet naming the function
form among its blockers counts once as (b). The unit's other helper-bearing
cells stay out with named reasons: cabol #1/#2 (check_paid and
check_single_utxo_spent block on output introspection, runtime list count
and address equality — data-shape blockers, the function form not among
them), pascard (input enumeration PAS-15(6) and the ValuePaidToAtLeast
capability mapping — no function-form blocker), cardalog #1/#2 (no
own-address/input-enumeration/output-value relations, CLG-15), karda
(redeemer dispatch KRD-15(4) and tx.outputs/input traversal views
KRD-15(5)).

Unblocking condition: a FUTURE campaign's explicit surface design — a
sanctioned function-typed parameter/combinator form worked across all five
languages. Unreachable in this campaign by law: SUB-PARAM-1 fixes the
parameter channel DATA ONLY, and the goal forbids inventing the interpreter
surface. Until then the terminal state is the recorded re-derivation
posture: concrete first-order instances, per-language spellings above.

## r35 (lane 94 r35, review-r34 B2)
- Class: PARTIAL, rows=12 accepts=1/3 rejects=9/9 dflt_o1_agree=True.
- Battery: test/cardalog/corpus_batteries/CU-105-opshin-example-marketplace_battery.py (review-r34 probe rows Z1-Z3 added as rows 10-12).
- Change: whole Buy leg dropped fail-closed (the r34 script-hash leg read only the 28-byte hash, so a payout to the vendor script hash without its staking credential accepted here while the source's whole-Address == rejects, Z1; whole-address comparison inexpressible) — no clause selects buy_tag(0).
- Disclosure: honest buys Rows 1 (pubkey-vendor) and 11 (script-vendor whole address) are disclosed under-accepts; Rows 2, 3, 5-10 and 12 match and Row 4 (owner unlist) is the honored accept.
## Lane 90 r31 RECORDED-GAP conversion appendix
- Lane 90 r31 (corpus ledger): RECORDED-GAP. Fail-open Buy/Unlist path (guard-free on the Buy payment leg and the single-contract-UTxO leg (marketplace.py:32-47); the pre-gap form ACCEPTED an owner-signed teaching spend paying no vendor and spending no contract UTxO, which the source REJECTS; pre-gap form ACCEPTED a source-shaped spend the source REJECTS, value-proven r34-batteries/CU-105-opshin-example-marketplace.prefail.log CLAIM-NOT-VERIFIED default/-O1); the guard has no locked-surface form, so the converted form states the honest vendor paid at least datum price guard with the inexpressible VendorPaidAtLeastPrice operand and refuses with located KARD-E2905 instead of shipping (no artifact at check/compile default/-O1; r34-batteries/CU-105-opshin-example-marketplace.log CLAIM-VERIFIED).
