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

- Lane w3c (2026-12-08): Wave 3c-2 FAITHFUL re-expression over the compositional surface (dual-purpose `case Ctx.ScriptInfo of Spending: ...; Minting: ... end` dispatch over the original wire ABI; any other purpose fails closed at the dispatch tag, row rej-rewarding-purpose). The retired r27 RECORDED-GAP refusal form is superseded.
- validateCreate (Factory.scala:88-127) renders every source leg: the seed UTxO must be consumed via the TxInputs scan `In.OutRef = Seed` (Factory.scala:96; rows acc-create-valid, rej-create-seed-not-consumed); the expected name `Blake2b_256(Serialise(Seed))` (Factory.scala:62-63) is pinned by MintsExactlyOne plus `MintQty(Ctx.TxInfo, Mnt.Policy, Expected) = 1` for the minted quantity (Factory.scala:101-107; rows acc-create-valid, rej-create-wrong-name, rej-create-wrong-qty, rej-create-second-token, rej-create-zero-mint); the first product output at `ScriptAddress(SpendingHash)` carrying the NFT (Factory.scala:110-116; rows acc-create-valid, acc-create-first-output-skipped, rej-create-no-product-output, rej-create-product-missing-nft); its inline ProductDatum tag must match the redeemer tag (Factory.scala:121-124; rows acc-create-valid, rej-create-wrong-tag, rej-create-no-inline-datum) and the datum creator must sign (Factory.scala:125; rows acc-create-valid, rej-create-unsigned, rej-create-wrong-signer). The spending validator hash rides a typed deployment-sidecar parameter (SpendingHash, r37-batteries/CU-020.params.json); the own policy is Mnt.Policy.
- Destroy (Factory.scala:145-155) renders exactly: one mint entry under the own policy with quantity -1, the name ignored like the source (rows acc-destroy-burn-one, acc-destroy-ignores-other-policy, rej-destroy-burn-two, rej-destroy-mint-one, rej-destroy-no-mint, rej-destroy-two-names, rej-destroy-wrong-policy-only).
- validateSpend Spending endpoint (Factory.scala:172-191) renders exactly: the datum creator must sign (Factory.scala:179), then ownInputValue toSortedMap get factoryPolicyId with a Cons pair Nil match (Factory.scala:182-186), then burnQty of tx.mint.quantityOf factoryPolicyId tokenName is -1 (Factory.scala:189-190); the factory policy is the typed script parameter FactoryPolicy valued by the sidecar (rows acc-spend-burn-creator-signed, acc-spend-extra-input-and-tokens and acc-spend-burn-with-foreign-mint accept; rows rej-spend-unsigned, rej-spend-wrong-signer, rej-spend-not-burned, rej-spend-burn-qty-two, rej-spend-mint-plus-one, rej-spend-burn-other-name, rej-spend-burn-foreign-policy, rej-spend-no-factory-token, rej-spend-two-factory-tokens and rej-spend-factory-token-other-policy reject). No disclosed difference remains.
- Battery refs: r37-batteries/CU-020.json (FAITHFUL, 34 rows: 7 accepts and 27 rejects, runner reports CLAIM-VERIFIED at default and -O1) + r37-batteries/CU-020.log; sidecar r37-batteries/CU-020.params.json.
## adabasic

- Wave 3c-2 re-expression (ADDENDUM 13(3)): the unit is open-world Structured BASIC (`VALIDATOR FactoryProduct MULTI CONTEXT Ctx` with `SELECT CASE Ctx.Purpose`) compiled through the shared `Cardano_ir` lowering; the v0.1.0 recorded gap is retired. Result: FAITHFUL, 29 battery rows (10 accept/accept, 19 reject/reject, 0 disclosed; approved pluc, default and -O1).
- The original Factory.scala exports three pure checks (validateCreate :88-127, validateDestroy :145-155, validateSpend :172-191) and no entry point. The artifact hosts CASE SPENDING (validateSpend) and CASE MINTING (validateCreate and validateDestroy, dispatched on the `FactoryAction` redeemer). `factoryPolicyId` (Factory.scala:174) is `PARAMETER FactoryPolicy AS PolicyId` and the spending script hash is `PARAMETER SpendingHash` in the `--params` deployment sidecar.
- validateSpend legs, all executable: the datum creator signs (Factory.scala:179, `REQUIRE Product.Creator IN Ctx.Signers`); the own input (located by `Ctx.OwnRef`) holds exactly one name under the factory policy, quantity unchecked (Factory.scala:182-186); the mint sums to -1 for (factory policy, held name) (Factory.scala:189-190). The datum is the ProductDatum record (Factory.scala:21-25: Constr 0 [tag, creator]).
- The validateDestroy leg (Factory.scala:145-155) is a `CASE Destroy` arm: exactly one token entry under the factory policy (`MintEntry` fold over `Ctx.Mint`) with quantity -1 (other policies ignored, exactly as `toSortedMap.get(policyId)` does). The valid burn and the burn-with-another-policy rows match (accept/accept); the three rejection rows agree (reject/reject).
- The validateCreate leg (Factory.scala:88-127) is a `CASE Create` arm: the seed UTxO must be spent (`IN_REF` scan over `Ctx.Inputs`), exactly the `BLAKE2B_256(SERIALISE_DATA(seed))` token name is minted once (`MINT_QTY` plus the policy sum), and a product output at `SpendingHash` holds the NFT with the inline `ProductDatum` whose tag matches and whose creator signs. The valid Create row matches (accept/accept); the seven rejection rows agree (reject/reject).
- Decoding of inputs is by record shape (TxInInfo/TxOut with a policy-to-name-to-integer value); the datum creator is a strict 28-byte key. Not measured: ledger-impossible shapes.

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

- Wave 3d-3 open-world re-expression (FAITHFUL, 48 rows: 14 accept, 34 reject, 0 disclosed; default and -O1). The v0.1.0 recorded gap and the `product_datum_v1` sibling module are retired.
- The source is a library of three functions (Factory.scala:62-155, :172-191) whose wiring is outside the file. The artifact is one validator with a spending clause (validateSpend) and a minting clause that dispatches on the FactoryAction redeemer (Create Constr 0 / Destroy Constr 1, :33-35). Other purposes have no clause. `factory_policy` (:174) and `spending_hash` (:92) are `:- param` sidecar values; the minting clause takes its own policy id from the purpose.
- Spend: ProductDatum is required and decoded (:173), creator signs (:179), the spent input is bound with `own_out_ref/3` + `tx_input/3`, its factory-policy entry holds exactly one name (:182-186, quantity unchecked), and `tx_mint/5` requires quantity -1 (:189-190).
- Create: the seed output reference is kept as opaque Data and must equal a spent input reference (:96); token name `blake2b_256(serialise_data(seed))` (:62-63); exactly one mint entry under the policy at quantity one (:102-107); the first output at the product script holding the token at quantity one is the product output (:110-116, expressed as a zero-count of earlier matches); inline `product_datum(tag, creator)` with the redeemer's tag and a signing creator (:121-126). Destroy: exactly one mint entry under the policy at quantity -1 (:150-154).
- A creator that is not a 28-byte key hash rejects (`pkh` field), matching the Scalus PubKeyHash decode. The Scalus enum constructor order (Create 0, Destroy 1) is assumed from declaration order.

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
