# LIMITATIONS — CU-020-cardano-foundation-template-factory-scal

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Seed-consumed uniqueness (SeedUtxoMustBeConsumed, Factory.scala:96) not restated: no outRef-membership spelling (INSPECT FOR projects outRefs only for SELECT UTXO-REFERENCE-bound names; the seed is redeemer-supplied) — net weaker: duplicate products possible.
- Token-name derivation blake2b_256(serialiseData(seedUtxo)) (62-63) restated (round-1 review F-1: the authoring lane had checked only the CALL dispatch table and recorded a CBL-25 gap on a false premise): FUNCTION SERIALISE-DATA (shipped FUNCTION surface, transform_expr.ml PSerialiseData, GRAMMAR §6, test/contracts/serialise_data_function_test.cabol) + CALL "blake2b" compute the expected name; computeTokenName helper inlined per CBL-25 (no user-defined functions).
- Minted quantity === 1 (107) restated (same F-1 correction): with the census pinning a single minted name (102-105), value-of-mint-asset for the computed name must return 1 — exactly WrongTokenName (106) + MustMintExactlyOneToken (107).
- Burn quantity === -1 (154) not restated: Constr 1 (Destroy) carries no seed, so the expected name is not derivable in that arm and value-of-mint-asset (needs a name operand) cannot target the burned name — Destroy cannot distinguish a -1 burn from a +1 mint of the single name.
- Product output's NFT leg quantityOf(policyId, expectedTokenName) === 1 (114) not restated — R4PI 2026-10-13 sharpen: per-output probes are no longer literal-index-only (CALL "value-of-nth-output-asset ix policy name", CBL-31/32, reads outputs[ix] at any runtime index); the leg stays unexpressible because the source's find returns the product output's INDEX from an address+datum scan, and no spelling returns an output's index or enumerates outputs with an (index, policy, name) probe (output enumeration at runtime = the named residual; count-guard needs the output-count probe at the script address, which exists, but the index itself is never produced by any carrier)
- validateSpend spending validator (172-191) dropped — CBL-29 subject choice: creator-signed (179) and product-NFT-burned-at--1 (181-190) legs unrendered; spending invocations reject at the MINTING-INFO TAG 0 boundary decode (LD-C3).
- spendingScriptHash parameter (82, 92) -> WS-PRODUCT-HASH disclosed placeholder (CBL-30(3)); per-arm corner (round-1 review F-2): placeholder unresolved => Create rejects everything (output census and read probes keyed on the placeholder find nothing — fail closed; the artifact's only strengthening); Destroy never touches WS-PRODUCT-HASH (mint census keyed on compiler-bound CURRENT-POLICY-ID only), is unaffected by the placeholder, and stays weaker on the 154 quantity leg. — R4-P2 (2026-10-13): the compile-time parameter channel now exists (CBL-41 SCRIPT-PARAMETERS SECTION, R4-P1; values from the `cabol compile --params` deployment sidecar, SUB-PARAM-1) and is the sanctioned spelling for this deployment-configuration placeholder — a sidecar value configures what the policy checks, never what the script IS — PRODUCT-HASH as a declared leading Data binder with the spending script's hash applied from the sidecar (another script's hash is deployment configuration, not owning identity); the accepted artifact keeps its placeholder posture as history (goal §0.7; accepted-row artifacts are byte-frozen this wave — no re-expression).
- Redeemer decode checks constructor tags only; payload arity beyond the bound fields is unasserted (a malformed Destroy-with-payload would enter the Destroy arm where the source's decoder rejects).
- Net acceptance relation vs the source minting policy (CBL-28): weaker on the seed-uniqueness leg (a create tx minting exactly (expectedTokenName, 1) without consuming the seed passes), the product-output NFT leg (114), and the Destroy -1 leg (154); exact on redeemer arm selection, NoTokensMinted, the single-name census in both arms, the minted (name, quantity) pair being (expectedTokenName, 1) in Create (106-107), product-output existence at the spending credential (find = at least one), the inline-datum requirement (probes fail closed), the datum-tag match (124), and the creator signature (order-independent, 118-120/125); stronger only on the Create arm's placeholder-unresolved corner; total on the spending validator (dropped subject, LD-C3 boundary decode).
- Parse gate not run by this revise lane (ask forbids parsers/builds) — controller must run it and record the A6 diagnostic (expected exit 1 at the first locked TAG form, artifact:186 after the round-1 revisions).

Lane uncertainties for the reviewer: Parse gate NOT run (ask forbids parsers/builds; controller owns verification). Expected A6 outcome: exit 1 at the first locked TAG line (artifact:186 after the round-1 F-1 body additions; was artifact:163 pre-revision), mirroring LOCK's 10:36 diagnostic. Every form is authority-pinned: LOCK; reviewed artifacts CU-201 (r2 ACCEPT: minting boundary, INSPECT ANY ASSET, MAP-OF, CURRENT-POLICY-ID), CU-019 (r2 ACCEPT: factory posture, bare EVALUATE MATCHING), CU-013/CU-016/CU-023 (W3 probe idiom, placeholder, subject disclosure), CU-011/CU-017 (zero-bind arms); parser.mly:1625/1633-1641; transform.ml CALL dispatch table read by the authoring lane; FUNCTION SERIALISE-DATA evidenced per round-1 review F-1 at the base pin (transform_expr.ml:1061-1070 base; :1334-1343 in this tree) with GRAMMAR §6 and serialise_data_function_test.cabol. Controller should reconcile CU-020's subject choice (minting rendered, spending dropped) across its five languages per CBL-29. PIC 9(2) census counter follows CU-201/CBL-21; >99-name mints untested.


## pascard

- Lane l88 r27 (batch B2, verified centrally):
- RECORDED GAP: Fail-open (any single qty-1 mint accepted: wrong name, no seed/sig); located refusal, no artifact ships
- Mint arm keeps MintsExactlyOne (single qty-1 under own policy) and adds MintedNameIsBlake2bOfConsumedSeed: seed consumed, name == blake2b_256(serialiseData(seed)), product output with datum, creator sig (Factory.scala:96-125). blake2b has no surface predicate. [CAP:HASH-BLAKE] [CAP:INPUT-ENUM]
- Destroy burns (qty -1) stay rejected by MintsExactlyOne: valid destroys are not expressible on this single-guard arm (fail-closed, disclosed).
- Battery refs: CU-020.prefail.json (fail-open/vacuous proof vs the current compiling form, runner reports CLAIM-NOT-VERIFIED) and CU-020.json (refusal battery, rows [], claim RECORDED-GAP, runner reports CLAIM-VERIFIED).

- Seed-consumption check (Factory.scala:96) dropped: seedUtxo is a redeemer payload with no binding form (PAS-15(3)/PAS-13) and no input-membership predicate; AuthoritySpent would need a fabricated pinned literal.
- Token-name derivation blake2b_256(serialiseData(seedUtxo)) (Factory.scala:62-63) dropped: blake2b/serialiseData unevidenced (PAS-13) — the one-shot global-uniqueness mechanism is unrendered and the minted token name is unpinned.
- Product-output-at-spendingScriptHash-with-NFT check (Factory.scala:110-116) dropped: no output scan (PAS-12/PAS-15(6)), no address/value introspection (PAS-15(11)/(12)); spendingScriptHash parameter unrepresentable. [CAP:OUTPUT-SCAN] [CAP:VALUE-SUM]
- Inline-datum ProductDatum decode + tag match + creator signature (Factory.scala:121-126) dropped: minted-output datum stays unreachable from a minting policy; tag: ByteString field type is unevidenced (PAS-15(10)); the tag payload binds via constr (CU-022 precedent) with uses needing output-datum traversal [CAP:OUTPUT-SCAN].
- ProductDatum declared nowhere: a minting policy has no spent datum to bind; the datum ABI (tag: ByteString, creator: PubKeyHash) is unrendered. [CAP:DATUM-ABSENT]
- FactoryAction enum and Create/Destroy case dispatch dropped: case is canonical-Spending-only (PASC-P5-E013; the minting teaching route rejects V2_case, v2_teaching_core.ml:233) — the artifact discriminates among redeemer shapes never, accepting every redeemer label where the source fails unknown labels.
- Destroy exactly-one-burn validateDestroy leg (Factory.scala:145-154) unrendered: no burn/quantity predicate (PAS-11); MintsExactlyOne demands qty +1 and would reject all source-valid burns — Destroy posture is fail-closed except a Destroy-labeled tx minting exactly one token, which passes here and fails in source (the one fail-open corner). [CAP:MINT]
- validateSpend (spending leg) dropped entirely as the disclosed purpose alternative (I-6/PAS-01; CU-005/CU-006/CU-008 pattern): its creator-sign check has no route form outside the exact [beneficiary, deadline] teaching shortcut (v2_teaching_core.ml:484-489) and its token/burn checks have no value or mint forms. [CAP:VALUE-SUM] [CAP:MINT]
- validateDestroy's cross-purpose authorization note (Destroy is effectively gated by the spending validator's creator check) stays without rendering once the spending leg is dropped.
- Source error-message strings (Factory.scala:193-204) dropped: a failed require aborts silently; no reject channel (PAS-07).
- Net acceptance relation vs the source minting policy: neither weaker nor stronger — weaker on Create evidence (arbitrary-name qty-1 mint passes without seed/name/output/datum/creator evidence) and on redeemer labels; stronger on Destroy (all source-valid burns rejected; disclosed liveness loss); all source-valid Creates pass.
- No parse/check run by this lane (forbidden by the ask): artifact is accepted-pending-controller-verification, A6 treatment applies.

Lane uncertainties for the reviewer: Parse/check NOT run (lane law; controller verifies). Expectation is route-clean: the body is a strict statement-subset of FC04 (params / purpose minting / MintsExactlyOne / accept), and I verified by reading — never executing — that Mint_one lowers under Minting with no datum legs (v2_teaching_core.ml:707-712; residual_sc_fragment.ml:1793-1797). The purpose choice is a judgment call grounded in the file's docstrings and the spending leg's nil expressibility; a reviewer could instead prefer a CU-019-style spending artifact with a 56-zero placeholder creator — rejected here as fabricating the creator identity. Program name is slug-exact PascalCase (AuctionScal/LotteryScal convention); CU-042 restored 'Scalus', so CardanoFoundationTemplateFactoryScalus is a defensible rename for the controller. Header 'minting/spending' follows CU-008's rendered/dropped order.
- Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: zero kept (accept-all). Verdict battery pairs-5.json CU-020 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 10 contexts.
## adabasic

- RECORDED GAP (lane 99 r27 B2): this unit ships no artifact; check and compile (default and -O1) refuse with [ABAS-E2279] at line 76 (`DIM MintedBurn AS Integer = Ctx.Mint`); the gap needs a source guard per the line-1 comment.
- Diagnostic-vs-capability note: the diagnostic names the unsanctioned mint projection (no checked lowering for the `Ctx.Mint` shape); the gap is the seed-consumption/one-shot mint-name and creator-sign/NFT-burn policy per the line-1 comment.
- Minting policy (validateCreate/validateDestroy, Factory.scala:88-127,145-155) has no boundary rendered in this file: MINTING CONTEXT validators spell and evaluate on this surface (probe ABA-20-minting-own.abas); owed policy recorded in comments, not executable
- Seed-UTxO-consumed one-shot check (:96) inexpressible: no transaction-input access on locked surface (probe ABA-08-ctx-inputs.abas)
- Token-name derivation blake2b_256(serialiseData(seedUtxo)) (:62-63) inexpressible: no crypto/serialisation builtins or Data spelling (probe ABA-20-blake2b-256.abas)
- Mint-map inspection (exactly one token, quantity +1/-1) (:102-107,150-154) inexpressible: no mint access and no iteration (ABA-13/ABA-20)
- Product-output scan at spendingScriptHash with NFT qty 1 and inline datum (:110-116,121-126) inexpressible: no output/value/output-datum access (probe ABA-13-foreach.abas)
- Redeemer payload binding Create(tag,seedUtxo) unattested beyond SELECT CASE selection (ABA-20); moot here since the minting side is unwritable and the spending entry takes no redeemer
- Spending-side burn leg (:182-190) inexpressible (own-input token extraction needs TxInputs, probe ABA-08-ctx-inputs.abas; exact mint pins spell only with datum operands, probe ABA-20-spend-mint-watch.abas): entry keeps its REJECT statement below the check refusal (unreached) after the live signer REQUIRE; the unit ships nothing, so the REJECT deploys no fail-closed posture and nothing is accepted, rejected, or fail-closed by it
- Factory policy id and spending script hash are validator parameters with no locked spelling and no safe datum relocation (datum must not name its own authorization policy, ABA-24(3)) — recorded gap
- USES ProductDatumV1 is a campaign datum-module stand-in (fixture VestingDatumV1 pattern; no schema products resolve at base 2c2700dc)
- Validator named ProductSpend for source validateSpend; names carry no ABI meaning (LD-A3)
- Source error constants (CreatorMustSign, ProductNFTMustBeBurned, ...) rendered as one REJECT message; diagnostics only
- Parser/compile verification not run per ask (controller owns it); artifact uses only fixture/authority forms (ABA-01..24, LD-A3/LD-A4)

Lane uncertainties for the reviewer: (1) purpose header recorded 'spending/minting' (ask's example form, CU-037 precedent) since the source defines both a minting policy and a spending validator; CU-006 used bare 'spending' for its mixed source — controller may want one convention across the unit's languages. (2) The creator-sign leg is kept as a live REQUIRE before the unconditional REJECT, following the newer W2 CU-006:107-114 precedent (expressible legs live, net relation stated); the W1 CU-037:46-51 precedent dropped it. Net acceptance is reject-all either way. (3) A parallel karda lane wrote its own .karda into the shared unit directory; I touched only the .abas. (4) Parser route not run (ask forbids running parsers); locked-surface forms expect accepted-pending-route per style guide.

## karda

- Minting endpoint unexpressed: a minting combinator is sanctioned on the locked surface (KRD-27, R3-MK lane merged 2026-10-08; KRD-15(2) minting half retired); FactoryAction dispatch, validateCreate (Factory.scala:88-127), validateDestroy (:145-155), computeTokenName (:62-63) kept as contract-in-comments, no entry registered (recorded gap stands, CU-084/CU-201 disposition) — artifact covers only the source's spending endpoint; re-derivation against the landed boundary is open, not pursued in this lane.
- computeTokenName's blake2b_256(serialiseData(...)) has no sanctioned builtin/hash view on the locked surface (KRD-15(5) class) — recorded inside the minting-endpoint gap.
- validateSpend conjunct 2 (spent product UTxO holds exactly one factory token under factoryPolicyId) dropped: no sanctioned TxInfo view exposes inputs/values (KRD-15(5)); kept as contract-in-comment, no weaker surrogate.
- validateSpend conjunct 3 (that token burned with quantity -1 via tx.mint.quantityOf) dropped: no sanctioned mint view (KRD-15(6)); kept as contract-in-comment.
- Net acceptance relation: strictly weaker than source — accepts every creator-signed spend of a Just ProductDatum input regardless of factory-NFT holding/burning; every source-accepted spend is accepted (KRD-17 disclosure, stated in-header).
- factoryPolicyId (source validator parameter of validateSpend) not relocated into the datum (KRD-19(3) default declined): relocation would change the ProductDatum shape validateCreate enforces on product outputs while its consuming legs stay inexpressible; no fabricated policy-id literal (KRD-12/KRD-15(1)). — R4-P2 sharpening (2026-10-13, lane R4P2K): the compile-time parameter channel now exists (KRD-29, R4-P1: a `params:` declaration valued from the deployment sidecar; the applied instance is the only deployable artifact; SUB-PARAM-1); this bullet's subjects are identity-valued (policy ids / key hashes / credentials / script hashes) and remain unsanctioned in source AND sidecar (KRD-12; SUB-PARAM-1; FAM-2 unchanged — identity arrives only from the script context). The recorded decision stands as history (goal §0.7); no artifact byte changes.
- tag field (source ByteString) has no byte-string type name in the artifact layer: imported ProductDatumV1 module owns the field's byte spelling (CU-040 pattern); the module file itself is library-layer, not written by this lane.
- No syntax/route check run (ask forbids parsers/compilers; controller verifies) — artifact is locked-surface per fixture forms, A6 accepted-pending-route.

Lane uncertainties for the reviewer: purpose token: source file carries BOTH endpoints (minting policy + spend validator); recorded spending for the rendered/exported endpoint, matching twin CU-019 karda — controller may reconcile across the unit's languages. ProductDatumV1's internal constrType spelling is library-layer implementation contract (only its shape is documented in-header); the controller's datum-module set may pin the byte-string spelling differently — outside this lane's one-artifact scope. Required-Just datum equivalence is inferred from validateSpend's required datum parameter and validateCreate's inline-datum enforcement; FactoryExample.scala (the split's 'variant' file) was not in the pinned scope and was not read. dune exec karda -- check NOT run: the ask forbids parsers/compilers, and the style-guide verification note records the campaign base route rejects the locked surface anyway — controller-owned A6 verification.

## cardalog

- Minting policy (validateCreate/validateDestroy) has no locked purpose entry: spending_script/2 is the only attested purpose constructor (fixture; CU-201) — no-export posture (CLG-17); that script accepts nothing here.
- validateCreate seed-consumed check tx.inputs.exists(_.outRef === seedUtxo) (Factory.scala:96) untranslated: no attested inputs-membership relation.
- validateCreate token-name derivation blake2b_256(serialiseData(seedUtxo)) (Factory.scala:62-63,99) untranslated: no hash/serialisation relation (pkh/1 validates without hashing; sha256_eq/2 is pre-lock FC06, wrong family).
- validateCreate exactly-one-mint under the policy with expected name, qty 1 (Factory.scala:102-107) untranslated: no attested mint relation.
- validateCreate product-output search at spendingScriptHash with NFT qty 1 (Factory.scala:110-116) untranslated: no output-enumeration/script-credential relation.
- validateCreate inline-datum decode + tag match (Factory.scala:121-124) untranslated: continuing-output datum unreachable.
- validateCreate creator-signs (Factory.scala:125) untranslated as written: tx_signer/2 is attested but its operand (creator from the gapped output-datum decode) is unreachable.
- validateDestroy exactly-one-burn qty -1 (Factory.scala:150-154) untranslated: no mint relation.
- validateSpend own-input exactly-one-factory-token extraction (Factory.scala:182-186) untranslated: no own-input value relation.
- validateSpend burn qty -1 of the extracted token name (Factory.scala:189-190) untranslated: no mint relation.
- factoryPolicyId/spendingScriptHash validator parameters have no locked spelling; they feed only gapped checks so they have no call site and no literal is fabricated (CU-019 precedent, CLG-19.3).
- Create redeemer payload (tag, seedUtxo) unbindable: no redeemer-pattern head on the locked surface (CLG-15); only the Constr tags are preserved as facts.
- Source require/fail message strings (Factory.scala:193-204) have no message channel; failures are ordinary clause failure (LD-D1).
- Net acceptance (CLG-17): the spending entry is weaker than the source's spending validator (strict superset — dropped own-input/burn checks only widen, nothing strengthened); the minting policy is absent (accepts nothing — strictly stronger on that script).
- LD-D3 directive declarations (:- predicate/argument/determinism) used for the local tag relations: authority-sanctioned supplemental forms not yet fixture-attested (CLG-12); pending-route with the artifact.
- Whole artifact accepted-pending-route (A6): today's check route rejects even the byte-locked fixture; no parser/build run by this lane (lane law; controller verifies).

Lane uncertainties for the reviewer: 1. The spend-validator wiring is outside the pinned file: validateSpend takes datum: ProductDatum directly, so the artifact requires a present, decoded datum via just(...); whether the real wiring demands inline vs checksum OutputDatum is unknowable from this file. 2. The spending validator's own redeemer shape is not in view; the source never reads it, so it rides as _Redeemer either way. 3. Scalus enum ToData constructor numbering assumed declaration-order (Create=Constr 0, Destroy=Constr 1) per the CU-018/CU-006 precedent. 4. product_datum_v1 is a named-but-unbuilt convention import (CU-018/CU-019 precedent); its tag field type (opaque bytes) is unresolvable at the base commit. 5. No parser/check run by this lane (lane law) — expect accepted-pending-route per A6, like the byte-locked fixture itself.


## R4-P3 CC-0238 posture (2026-10-13, lane R4P3)

Class derivation (strict callback-subject mesh, DESIGN-REVIEW.md SS1 method):
this unit's higher-order-callback (CC-0238 sub-shape (b)) bullets are:

  - cabol #2: computeTokenName helper inlined per CBL-25 (no user-defined functions).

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

Single-bullet unit; the inlining re-derivation is already applied here (FUNCTION SERIALISE-DATA + CALL "blake2b"), exactly the CBL-25/LD-C4 posture this lane records.

Unblocking condition: a FUTURE campaign's explicit surface design — a
sanctioned function-typed parameter/combinator form worked across all five
languages. Unreachable in this campaign by law: SUB-PARAM-1 fixes the
parameter channel DATA ONLY, and the goal forbids inventing the interpreter
surface. Until then the terminal state is the recorded re-derivation
posture: concrete first-order instances, per-language spellings above.

## r31 (lane 94 r31, B5)
- Class: PARTIAL (was RECORDED-GAP E3102), rows=14 accepts=3/3 rejects=11/11 dflt_o1_agree=True.
- Battery: test/cardalog/corpus_batteries/CU-020-cardano-foundation-template-factory-scal_battery.py (verify 14-row table, sidecar factory_policy).
- Change: sibling product_datum_v1 installed (E3102 retired); spend leg validateSpend exact (creator, one-pair, burn -1, Ref-isolation).
- Disclosure: Create/Destroy mint legs fail-closed (no minting-purpose head). CAP-DATUM-PRODUCT retired.
## karda r34 battery (CU-020)

- RECORDED GAP (lane 90 r31): ACCEPTED creator-signed spends the source REJECTS when the product token is absent or unburned (Factory.scala:182-190); converted to a located
  KARD-E2905 refusal (`SpentInputHoldsFactoryToken`), no artifact ships. Gap proof:
  r34-batteries/CU-020-cardano-foundation-template-factory-scal.prefail.log (CLAIM-NOT-VERIFIED default/-O1); refusal:
  r34-batteries/CU-020-cardano-foundation-template-factory-scal.log (CLAIM-VERIFIED).
