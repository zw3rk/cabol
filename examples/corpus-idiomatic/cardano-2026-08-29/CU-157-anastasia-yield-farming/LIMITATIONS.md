# LIMITATIONS — CU-157-anastasia-yield-farming

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Whole-Value strict-less ownInput.value < ownOutput.value (YieldFarming.hs:172) has no locked spelling; AddRewards restates only the lovelace subset and then fails closed (CBL-28(b)) - the AddRewards branch accepts nothing.
- pcountOfUniqueTokens <= 5 (YieldFarming.hs:37-47,172) not restated: no Value-map enumeration or list-length intrinsic on the locked surface (CBL-25); rides the AddRewards fail-closed tail.
- ownIndex/authTokenIndex (145,164,169,173) are redeemer-driven and every indexed read intrinsic takes integer literals (transform.ml dispatch); indexes are bound but never validated (CU-103 index-plumbing posture).
- correctIdx (171) is boundary-subsumed via SPENDING-REF; own input/output selection replaced by census pinning - stronger: a second farm input or output at the script rejects where the source indexes past it.
- Batcher auth approximated as value-spent-of-asset == 1 across ALL spent inputs - a strict subset of the source's exists-an-index reading (a tx spending two batcher tokens can pass the source, rejects here).
- Inline-only decode: hash-witnessed farm datums reject 'SPENDING DATUM IS REQUIRED' where the source's PTryFrom decode accepts - weaker.
- Hash==hash OutputDatum continuation corner (153,172) accepts in the source, rejects here because the continuity probes assert inline datums - weaker.
- Harvest accepts a continuation datum with extra trailing fields when the three probed fields match; the source's whole-datum equality rejects - weaker corner (input-datum arity IS pinned exactly at the boundary decode).
- Address continuity rides the census pinning, which matches the payment credential only: the source's ownOutput.address #== ownInput.address (153,172) compares the full Address including the staking credential, so a Harvest continuation paid to the same script payment credential with a changed staking credential accepts here and rejects in the source - weaker corner.
- EVALUATE MATCHING pins the redeemer tag only, not same-tag arity: a same-tag surplus-arity redeemer (e.g. Constr 1 [ownIndex, junk], or Constr 0 with surplus fields) enters the matching arm here where the source's per-arm PTryFrom decode (104; PDataRecord shapes 94-97) raises a decode error - weaker corner (WHEN OTHER still rejects other tags).
- Boundary datum decode pins tag+arity but not field types: OWNER-ADDR/LP-CS/LP-TN decode as raw Data (USAGE DATA), so a mistyped (non-bytestring) lpCS/lpTN passes the Terminate/Harvest legs here where the source's PTryFrom field typing (75-78) fails the decode - weaker corner.
- batcherCS/batcherTN validator parameters (183-189) relocate to WS placeholders substituted at deployment (CBL-30(3)); datum relocation was rejected as policy-changing; unresolved placeholders fail closed. — R4-P2 (2026-10-13): the compile-time parameter channel now exists (CBL-41 SCRIPT-PARAMETERS SECTION, R4-P1; values from the `cabol compile --params` deployment sidecar, SUB-PARAM-1) and is the sanctioned spelling for this deployment-configuration placeholder — a sidecar value configures what the policy checks, never what the script IS — exactly the policy-change-refusal case (datum relocation was rejected as policy-changing); BATCHER-CS/BATCHER-TN as declared leading Data binders with sidecar values; the accepted artifact keeps its placeholder posture as history (goal §0.7; accepted-row artifacts are byte-frozen this wave — no re-expression).
- WS-OWN-HASH (this validator's own script hash) is a deployment placeholder; unresolved, the censuses read 0 and the census-gated arms (Harvest, AddRewards) reject; Terminate needs no hash and remains live, as in the source.
- Staking credential of the owner address ignored - exact (the source reads only the payment credential), disclosed.
- lpCS/lpTN are dead fields in the source logic (only datum.owner is read, 146-147); kept opaque and still probed for datum continuity.
- Rejection precedence differs from the source's && fold order (diagnostic only; acceptance unchanged, CU-103 idiom).
- S9(18) COMP-5 guards vs the source's unbounded ints (compare-only legs; beyond-18-digit quantities out-of-spec, recorded).
- Parse/build not run by this lane (forbidden; controller verifies) - textual self-checks only: token order, columns, EVALUATE/IF balance, PERFORM targets, CALL spellings vs the shipped dispatch table.

Lane uncertainties for the reviewer: Parser conformance NOT run: the ask forbids builds/parsers for this lane; the controller verifies. Per style-guide A6 the locked-surface lines (USAGE DATA TAG, OPTIONAL, typed usages) are expected to be rejected by the pre-lock route, like all W4 siblings. Exact-arity enforcement of the LINKAGE decode was read from transform_v3_helpers.ml validate_exact_list (lines 26-36), not exercised. value-spent-of-asset folding all spent inputs and read-output-datum-field-* probing the FIRST output at the script hash are read from the transform.ml doc comments (2758-2762, 3273-3278), not executed; census == 1 makes that output THE farm output. The lovelace-implies-value-order argument assumes both Value maps carry the ada entry (disclosed in banner). Reviewer token left 'queued' per CBL-30(1).


## pascard
- Lane l88 r27 (batch E2, verified centrally):
- RECORDED GAP: Fail-open Harvest arm (sig-only admits redirected harvests) plus vacuous AddRewards arm; continuation + auth-token/value gates inexpressible; located refusal, no artifact ships
- Honest guards: HarvestContinuesAddressAndDatum (correctOutput: output keeps input address and datum, :146-155) and AddRewardsGrowsValueWithAuthToken (ownIndex/authIndex/value-growth/token-count gates, :158-175); the kept Terminate/Harvest SignedBy legs are the expressible conjuncts.
- Datum coarsened to {owner} (lpCS/lpTN dropped; owner Address coarsened to PaymentKeyHash); redeemer tags Terminate 0 / HarvestRewards 1 / AddRewards 2 (:86-92) kept.
- Battery refs: CU-157.prefail.json (gap proof vs the current compiling form, runner reports CLAIM-NOT-VERIFIED) and CU-157.json (refusal battery, rows [], claim RECORDED-GAP, runner reports CLAIM-VERIFIED).

- Validator parameters batcherCS/batcherTN (PAsData PCurrencySymbol/PTokenName, :183-189) have no surface form (no parameterized validators; CU-152 finding); dropped, neither fabricated as hex literals nor misrepresented as PaymentKeyHash (PAS-21(3)).
- Redeemer payloads ownIndex/authIndex dropped — the surface reads constructor fields (PAS-33 IntField), yet index selection from the redeemer stays dropped: the carried indices drive input/output positions outside surface addressing (PAS-15(6)/(8)).
- HarvestRewards correctOutput (:144-145,:153) dropped — no output-by-index accessor and no cross-output address/datum equality form (PAS-12/PAS-15(6)/(8)); branch is residual fail-open on exactly this gap, a recorded weakening vs source-Harvest(1) tags bounded by the source's own Terminate class. [CAP:OUTPUT-SCAN]
- AddRewards branch fully fail-closed on the 56-zero nobody placeholder (PAS-19(b); CU-103/CU-106 mechanism): correctIdx TxOutRef equality (:164,:171), hasAuth valueOf==1 of (batcherCS,batcherTN) (:173), datum equality, strict value growth input<output, and countOfUniqueTokens<=5 (:172,:37-47) are all inexpressible (PAS-15(11)/(12)) — disclosed liveness loss for reward adds; net relation per branch stated in the header (Terminate equal on the surface's datum domain, Harvest weaker by the dropped continuation, AddRewards strictly stronger). [CAP:INPUT-ENUM] [CAP:VALUE-SUM] [CAP:ARITH] [CAP:LOOPS] [CAP:OUTPUT-SCAN]
- Datum owner coarsened Address -> PaymentKeyHash (CU-145 precedent); the source's PScriptCredential->perror leg (:133,:152) stays without a carrier on the surface's datum domain — semantics coincide for every datum the surface can carry.
- Datum fields lpCS/lpTN dropped: no declarable field type (PAS-15(10)) and never read on-chain (grep-verified: bound :146, zero dereferences) — no policy operand lost, nothing fabricated.
- No reject channel on this surface: assert/perror failure strings dropped (PAS-07/PAS-15(4)); a failed require aborts.
- Dead source helper pheadSingleton (:124-127, defined never used) and never-read txInfo validRange/referenceInputs binding (:161) not translated; the source states no validity fence and none was invented (PAS-10).
- Parse gate not run by this lane (ask forbids running parsers/builds); artifact uses route-register shell 2 (PAS-17(2), CU-103/CU-106/CU-145 arrangement) and is expected to parse — controller verifies.

Lane uncertainties for the reviewer: Harvest posture is a judgment call: I kept rung PAS-19(a) (expressible owner-signature leg plus recorded residual fail-open) per the CU-145 Cancel precedent, rather than full fail-closed; a reviewer could prefer (b) since harvest-without-continuation admits owner-signed drains — though that class coincides with the class the source's own Terminate branch admits for the same signer (terminate's only demand is the signature, :129-134). The lpCS/lpTN drop rests on my grep-verified finding that the validator never dereferences them (field-bound at :146, never read); no CurrencySymbol/TokenName field type is declarable anyway (PAS-15(10)). Parse gate not run — forbidden to this lane; shell 2 is route-register so the artifact is expected to parse; controller verifies.
- Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(owner), SignedBy(nobody); 3-arm constr dispatch. Verdict battery pairs-3.json CU-157 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 16 contexts.
## adabasic

- RECORDED GAP (lane 99 r27): this unit ships no adabasic artifact. `adabasic check` and `adabasic compile` (default and -O 1) refuse `CU-157-anastasia-yield-farming.abas` with [ABAS-E2279] at line 106 (the `DIM FarmInputs AS Integer = Ctx.Inputs` projection; the sanctioned datum DIM above it is kept); the refusal line is kept (ledger pins it).
- Diagnostic vs capability: [ABAS-E2279] is a shape refusal ("initialized DIM has no checked lowering for this shape"); the gap is the Terminate/Harvest owner-credential plus input/output/datum legs per the line-1 header guard, which the DIM line itself names.
- Validator parameters batcherCS/batcherTN are not rendered; PARAMETER declarations exist in the legacy shell (probe ABA-13-foreach-ok.abas declares PARAMETERs) but cannot be consumed in a SPENDING CONTEXT body (probe ABA-20-param-select.abas); not relocated into the datum (ABA-24) since every consuming leg is inexpressible; key CONSTs spell as values (probe ABA-16-const-key.abas) but no const literal is invented for the pins (FAM-2) — per-instance parameterization dropped, disclosed in artifact
- Address->credential projection (PPubKeyCredential/PScriptCredential match, :133,:150-152) unexpressible; Owner kept Address-typed; Terminate/Harvest signer legs are unshipped REJECT records (record only; nothing ships)
- Transaction input/output access, redeemer-indexed lookup (inputs[ownIndex], outputs[ownIndex], inputs[authTokenIndex]) and the ptryOwnInput scan unexpressible (ABA-08/ABA-13)
- Out-ref projection from the script purpose (correctIdx, :171) unexpressible
- Value predicates unexpressible: pvalueOf batcher token ==1 (:173), strict Value ordering (:172), pcountOfUniqueTokens <= 5 (:37-47,:172)
- Raw input/output datum equality (:153,:172) unexpressible
- Eager DIM datum decode before dispatch: for AddRewards the source never reads the datum (:156-157, :180-181) — the file's eager DIM text would reject malformed datums there where the source would not (intended record; the file does not check)
- Redeemer payload fields ownIndex/authIndex not bindable — bare SELECT CASE variant selection only (ABA-20)
- Source acceptance (record, not a claim; this unit ships no artifact): the source's accepted set is exactly the branch-guarded spends (recorded gap, ABA-22 rung b)
- Source dead code pheadSingleton (:124-127) carries no policy and is not translated

Lane uncertainties for the reviewer: Disclosed judgment call: Owner is kept Address-typed rather than flattened to PaymentKeyHash, because the source pattern-matches the address's credential and fails on script credentials (:133, :150-152); CU-147's key-hash flattening precedent applied only to a genuinely PaymentPubKeyHash-typed source field (Prism StateMachine.hs:51 ucAddress :: PaymentPubKeyHash, verified). A reviewer preferring maximal expression could flatten, at the cost of dropping the script-credential-rejects leg and changing the datum shape. lpCS/lpTN are decoded but never read by any source branch; kept in the stand-in schema for faithfulness. Parse route (dune exec adabasic -- parse) NOT run by this lane per lane law (controller owns verification); every form used is fixture/authority-sanctioned (LD-A3/LD-A4) and matches same-wave precedent CU-110 (textually checked only).


## karda

- Redeemer dispatch (Terminate 0 / HarvestRewards 1 / AddRewards 2, source :80-91, :177-182) has no locked carrier (KRD-15(4)); the three legs survive as comments only.
- Redeemer-carried ownIndex/authTokenIndex input/output selection (source :145, :164, :169) unexpressible — no TxInfo indexing view (KRD-15(5)/(6)).
- Raw-datum equality between spent input and continuing output (source :153, :172) unexpressible on this surface.
- Whole-Value strict-increase check (source :172, PValue #<) unexpressible — no Value view or ordering.
- pcountOfUniqueTokens <=5 distinct-asset cap (source :37-47, :172) unexpressible — no whole-value counting view.
- Batcher-token auth hasAuth==1 (source :173) unexpressible — no per-asset value lookup; tx-input value reads are unsanctioned (KRD-15(6)).
- Net acceptance relation: strictly stronger — the artifact rejects every spend (KRD-17(b) fail-closed, 0b) and admits nothing the source admits.
- Validator parameters batcherCS/batcherTN relocated into the datum module record (KRD-19(3)): instance/trust-model change — batcher selection moves to output-datum configuration; the deployment-fixed batcher identity does not survive.
- Datum field spellings owner (Address), lpCS/lpTN (CurrencySymbol/TokenName), and the two relocated batcher fields are unattested on the locked contract (only PubKeyHash/POSIXTime attested); module-owned spellings, recorded gaps (CU-110 module convention).
- Datums whose owner address carries a script payment credential are representable in the source (AddRewards never reads owner) and carry only a module-owned Address record here; no expressible leg distinguishes them, so no acceptance turns on it.
- Wrapper punsafeCoerce plumbing (:186-188) replaced by the combinator's required-Just decode (KRD-15(3)); malformed datums reject at decode instead of at field projection (:133/:150) — boundary deviation, no acceptance change.
- pheadSingleton (source :124-127) is a helper unused by the validator body, no policy content — not translated.
- lpCS/lpTN are carried in the source datum but never consumed by validation (:146-147); declared for datum-shape fidelity only.
- No syntax route run: the campaign base-commit karda route rejects the locked surface (style-guide verification note); artifact follows accepted-pending-route (A6) pending the controller's integration gate.

Lane uncertainties for the reviewer: Posture: the owner-signature conjunct is the only leg content near the sanctioned surface; I read CU-142's criterion (a redeemer-blind rule must hold for every redeemer) as barring it, since an owner-signed tx carrying the AddRewards redeemer without batcher auth is source-refused — hence 0b rather than a partial signer rule. The unit's .abas sibling also fails closed per-arm. Parameter relocation followed KRD-19(3)'s default plus CU-154 (used parameters) over CU-142's unused-at-boundary exception, since hasAuth consumes the batcher identity; controller reconciles per unit. The datum module itself is controller-owned (described in comments, not authored here). No parse/check route was run: per the style guide's verification note the base-commit karda route rejects locked forms, so the artifact stands accepted-pending-route (A6) for the controller's integration gate; I ran no substitute check.

## cardalog

- HarvestRewards leg (src 136-154) fail-closed (r35): the whole leg is dropped — no clause selects harvest_tag(1), so every Harvest context rejects. The r34 tx_output_datum/2 coupling over-accepted (a pubkey output to the owner carrying an inline tag-0 datum with no continuation at the script address accepted here while the source's whole-address equality at 153 rejects) and under-accepted (the honest continuation at the script address with the byte-identical datum rejected); the ownIndex selection (145) and datum byte-equality (153) are inexpressible (no inputs walk, no output-datum equality; CU-103 census gaps 2/3/8; CLG-15). Disclosed liveness loss for harvests.
- AddRewards leg fail-closed: every conjunct gapped (input-by-index + outRef equality src 164,171; batcher token pvalueOf==1 src 173; datum/address equality, strict value growth, unique-token count <= 5 src 172) — no entry clause (r29 restructure of the repo clauseless-carrier clause, identical verdicts); strictly stronger than the source, a disclosed liveness loss for depositors
- Redeemer payloads ownIndex/authIndex unbindable: no redeemer-pattern clause heads on the locked surface (CLG-15); tag-only dispatch
- Validator parameters batcherCS/batcherTN (src 183-184) have no locked construct; not relocated into the datum (would change the byte-compared datum contract), no deployment relation declared, no hex literal fabricated (CLG-19.3 no-expressible-consumer posture)
- Owner Address coarsened to payment_key_hash in the datum module (CU-017 Address convention); the PScriptCredential -> perror leg (src 133,150-152) has no separate carrier
- pcountOfUniqueTokens (src 37-47, per-symbol token-name count sum over the value map) untranslatable: no aggregate over value internals on the locked surface (count/2 is pre-lock and walks helper relations only, CLG-11 caveat)
- Tag dispatch over tx_redeemer_constr/1 is pre-lock idiom pending-route on the locked surface (CLG-15); LD-D3 predicate/argument/determinism directives are authority-sanctioned supplemental, not fixture-attested (CLG-12); artifact is accepted-pending-route per A6 — no parse/check was run (forbidden for this lane)
- lpCS/lpTN datum fields are never dereferenced on-chain (field-bound src 146 only); kept as named ignores and shape-only datum-module fields (CLG-05)
- pheadSingleton (src 124-127) is defined but never called — dead source code, not translated
- No validity fence exists in the source (validRange bound at src 161, never read); none added, no CLG-16 time-fence mapping applies
- ptryOwnInput (src 109-117) not translated: every call site sits in a gapped leg
- Net acceptance relation vs source (r35): Terminate equal on the surface's datum domain; HarvestRewards and AddRewards strictly stronger (every Harvest/AddRewards context rejects while the source admits owner-signed harvests with the continuing output and batcher-authorized top-ups) — the artifact accepts nothing the source rejects (zero over-accepts)

Lane uncertainties for the reviewer: r35: the Harvest posture below is SUPERSEDED — the signer-only clause is dropped fail-closed (review-r34 B1: the r34 coupling over-accepted P1/P2 and under-accepted P3/P4). Original note: Harvest posture: this lane took CLG-17(a) — signer-only clause, the ladder default, matching the PasCard sibling; the AdaBasic sibling failed closed ALL legs because its surface lacks the address-credential projection, which cardalog has via the CU-017 datum-typing convention — the controller reconciles cross-language (CLG-18). The datum module and tx_redeemer_constr/1 are pending-route (A6/CLG-15); today's check route rejects the locked surface, and this lane was forbidden to run builds/parsers, so no parse was runnable — the controller verifies the route. Source reads the datum via punsafeCoerce on the raw V3 datum argument; rendered as the just(...) envelope per sibling convention (missing/malformed datum rejects at the head). Net acceptance relation is stated per-leg in the header; no semantic-equivalence claim is made.

## r29 (lane 94, ADDENDUM 16)
- Class: PARTIAL, rows=6 accepts=1/1 rejects=4/5 dflt_o1_agree=True.
- Battery: test/cardalog/corpus_batteries/CU-157-anastasia-yield-farming_battery.py.
- Disclosure: Terminate faithful; Harvest drops continuation equality (disclosed); AddRewards clauseless restructured to clause-absence, identical verdicts.

## r31 (lane 94 r31, B5)
- Class: PARTIAL stands, battery PASS rows=6.
- Re-verified on the locked compiler (agent-verify-w1w3 12-row table): Harvest H3/C1/C2 continuation-equality over-accept disclosed; AddRewards fail-closed.

## r34 (lane 94 r34, SUPERSEDED by r35)
- Class: FAITHFUL, rows=6 accepts=1/1 rejects=5/5 dflt_o1_agree=True (no LIMITATIONS entry was recorded at the time).
- Battery: test/cardalog/corpus_batteries/CU-157-anastasia-yield-farming_battery.py (rows 1-6 unchanged).
- Change: Terminate kept; HarvestRewards coupled to a tag-0 inline-datum output to the owner (tx_output_datum/2). Review-r34 B1 showed the coupling over-accepted pubkey-output harvests (P1/P2) and under-accepted the honest continuation (P3/P4) — superseded by the r35 fail-closed drop.

## r35 (lane 94 r35, review-r34 B1)
- Class: PARTIAL, rows=10 accepts=1/3 rejects=7/7 dflt_o1_agree=True.
- Battery: test/cardalog/corpus_batteries/CU-157-anastasia-yield-farming_battery.py (review-r34 probe rows P1-P4 added as rows 7-10).
- Change: HarvestRewards clause dropped fail-closed (the r34 coupling over-accepted P1/P2 and under-accepted P3/P4; ownIndex/datum-equality conjuncts inexpressible) — no clause selects harvest_tag(1).
- Disclosure: HarvestRewards and AddRewards reject every context (honest harvests Rows 9-10 and batcher-authorized topups are disclosed under-accepts); Terminate (Row 1) is the honored accept; the artifact accepts nothing the source rejects.
Lane uncertainties for the reviewer: Harvest posture: this lane took CLG-17(a) — signer-only clause, the ladder default, matching the PasCard sibling; the AdaBasic sibling failed closed ALL legs because its surface lacks the address-credential projection, which cardalog has via the CU-017 datum-typing convention — the controller reconciles cross-language (CLG-18). The datum module and tx_redeemer_constr/1 are pending-route (A6/CLG-15); today's check route rejects the locked surface, and this lane was forbidden to run builds/parsers, so no parse was runnable — the controller verifies the route. Source reads the datum via punsafeCoerce on the raw V3 datum argument; rendered as the just(...) envelope per sibling convention (missing/malformed datum rejects at the head). Net acceptance relation is stated per-leg in the header; no semantic-equivalence claim is made.
- Lane 90 r31 (ADDENDUM 13(3) corpus ledger): RECORDED GAP. HarvestRewards and AddRewards hinge on purpose outRef matching, ownIndex input/output traversal, inline raw-datum preservation, whole-Value ordering and asset counting, and the batcher-token input -- all outside the sanctioned views; Terminate alone is expressible but admitting it would admit refused AddRewards-class spends, so the artifact is replaced by a refusal. Battery CU-157-anastasia-yield-farming.prefail proves the gap against the pre-gap form (CLAIM-NOT-VERIFIED, default and -O1, pinned pluc); battery CU-157-anastasia-yield-farming.json re-verifies the refusal (CLAIM-VERIFIED, KARD-E2905 YieldFarmAddRewardsGrowsValue).
