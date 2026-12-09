# LIMITATIONS — CU-020-cardano-foundation-template-factory-scal

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Wave 3e-1 (FAITHFUL, ADDENDUM 16): the whole Factory.scala surface is rendered on the original wire shape behind one `SCRIPT-PURPOSE. ANY` dispatch on the ScriptInfo constructor tag (0 minting, 1 spending, any other purpose rejects). validateCreate (:88-127), validateDestroy (:145-155) and validateSpend (:172-191) are all restated; the Wave 3a minting-only subject choice and its placeholder, quantity and seed-uniqueness gaps are retired.
- `factoryPolicyId` (:174) and the spending script hash (:92) are CBL-41 SCRIPT-PARAMETERS in source order (`FACTORY-POLICY`, `SPENDING-HASH`), supplied at compile time from the deployment sidecar `CU-020-cardano-foundation-template-factory-scal.params.json` (SUB-PARAM-1; Plutus Data CBOR per entry). The `WS-PRODUCT-HASH` placeholder is gone; the minting arm's own policy is the minting ScriptInfo payload.
- Create (Constr 0 [tag, seed]): seed UTxO must be one of the inputs (:96, head/tail walk over the serialised nil-tag sentinel); expected name = BLAKE2B-256(SERIALISE-DATA(seed)) (:62-63); exactly one name under the own policy (:102-105, foreign policies ignored) at quantity 1 for the expected name (:106-107); the FIRST output at ScriptCredential(SPENDING-HASH) holding (policy, expected name) at quantity 1 is the product output (:110-116, `value-of-nth-output-asset` at the scan index; none rejects); its datum must be inline (:121-122), a ProductDatum (Constr 0 [tag, creator], exact shape rebuilt and compared), carry the redeemer tag (:123-124) and be signed by its creator (:125, order-independent).
- Destroy (Constr 1 []): exactly one name under the own policy with quantity -1 (:150-154); its name is ignored. Redeemer shapes are exact (rebuild-and-compare), so a Create with extra fields or a Destroy with a payload rejects.
- Spending: the datum is required and must be a ProductDatum (:179, strict decode); its creator must sign; the own input (found by the spending TxOutRef) holds exactly one name under FACTORY-POLICY (absent policy or a second name rejects, quantity unchecked, :182-186); the mint quantity of (FACTORY-POLICY, that name) is -1 (:189-190, foreign mints ignored). The spend redeemer is not read (validateSpend takes none).
- Net acceptance relation: FAITHFUL. The 30-row original-wire battery (10 accepts, 20 rejects including the purpose row, approved pluc, default and -O1) matches the original verdict on every row; zero disclosed gap rows. Disclosed strictness: decoding is strict where the source reads fields lazily (ProductDatum shape, nil-tag list walks); ledger-built transactions never carry the malformed shapes.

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

- Wave 3d-3: the unit is `PlutusV3.dispatch[PlutusV3.spending[Product; `data; spendLogic]; PlutusV3.minting[Action; mintLogic]]` with `Product: PlutusV3.constr[0; `tag`creator ! (`bytes;`bytes)]` (Factory.scala:21-24, tag and creator as `bytes: PubKeyHash carries no length check) and `Action: Create(tag; seed) constr 0 | Destroy constr 1` (Factory.scala:33-35). The source's spendingScriptHash (0x48 x28) and factoryPolicyId (0x50 x28) parameters are instance literals, one artifact per deployment; the minting policy id is the ScriptInfo policy.
- Create (validateCreate, Factory.scala:88-127): the redeemer seed is consumed by an input (`tx.in.ref ~ seed`, :96); exactly one own-policy mint pair, named `PlutusV3.blake2b256[PlutusV3.serialise[seed]]` (:62-63,99) at quantity 1 (:102-107); the product output is the unique output whose script credential is the spending hash and which holds the NFT at quantity 1 (:110-116; the stake part is not compared, like the source); its inline datum decodes as `Product`, its tag equals the redeemer tag and its creator signed (:121-125). A second matching product output cannot occur: the NFT is minted once.
- Destroy (validateDestroy, Factory.scala:145-155): exactly one own-policy mint pair at quantity -1, the name ignored.
- Spend (validateSpend, Factory.scala:172-191; datum decoded strictly as `Product`, redeemer ignored like the source's `Data`): the datum creator signed (:179); the own input is the input whose ref is the ScriptInfo out-ref; its value holds exactly one token name under the factory policy (:182-186), read with the positional index `(!kv) @ 0` of the singleton key list; that token's quantity in the transaction mint is -1 (:189-190). A transaction that burns two factory-policy tokens (a batch destroy of two products) is therefore accepted when one of them is the own input's token, as the source accepts it (row acc-spend-two-burns-one-matches).
- Non-minting, non-spending purposes (rewarding row) reject: the dispatch has no other arm, as the source has no other endpoint.
- Claim: FAITHFUL (35-row battery: 8 original accepts, 27 original rejects, 35 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc).
- `karda compile` exit 0 at default and -O1; `karda check` exit 0.
- (retired form, superseded w3d3c2) The earlier form identified the burned token from the mint side and rejected a spend in a transaction burning two or more factory-policy tokens (row acc-spend-two-burns-one-matches, then a disclosed fail-closed DIFF); the positional index removes that difference.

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
