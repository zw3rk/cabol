# LIMITATIONS — CU-019-cardano-foundation-template-factory-aike

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- Validator parameters (owner: VerificationKeyHash, factory_marker_policy: PolicyId) had no locked-surface spelling at authoring time (PARAMETER was pre-lock/dossier sketch, ABA-20); translated as monomorphic VALIDATOR Factory, parameters named only in comments. Sharpened R4-P2: the disclosed one-instance rendering stands as history (accepted artifact byte-frozen, goal §0.7); the carrier now exists — ABA-35 (R4-P1 lane R4P1A): a leading `PARAMETER <Name> AS <Type>` section whose values bind only from the `--params` deployment sidecar (SUB-PARAM-1; values are deployment configuration, never source literals — FAM-2 unchanged). `owner` maps to the PaymentKeyHash decode-surface scalar; `factory_marker_policy` keeps a named residual: PolicyId is not one of ABA-35's six declared parameter types (Integer, ByteString, PaymentKeyHash, PosixTime, Lovelace, TxId). Re-expression not taken this wave; a future row action declares the section and supplies the deployment sidecar.
- Owner signer check key_signed(extra_signatories, owner) (factory.ak:62) not expressible at authoring time: Ctx.Signers membership exists but no identity-constant/parameter spelling could name the owner (ABA-16 open decision) — gap recorded, no REQUIRE written. Sharpened R4-P2: the parameter spelling now exists (ABA-35 `PARAMETER Owner AS PaymentKeyHash` bound from the sidecar; a sidecar value is deployment configuration, not the banned source literal — ABA-16/FAM-2 unchanged); the leg stays unwritten in this byte-frozen accepted artifact and would spell `REQUIRE TRANSACTION_SIGNED_BY(Owner)` in a re-expression.
- Marker-on-spent-input check has_nft_strict(own_input.output.value, factory_marker_policy, "FACTORY_MARKER") (factory.ak:37-42) not expressible: no value/NFT predicates on the locked surface (pre-lock only, ABA-20).
- Marker-continuity check outputs_at(address) |> outputs_with(...) + expect [continuing_output] singleton (factory.ak:46-49) not expressible: no transaction output access or iteration.
- Mint check only_minted_token(mint, product_policy_id, product_id, 1) (factory.ak:51-52) not expressible: mint not exposed on the locked context.
- Continuing-output inline-datum decode expect InlineDatum(raw_datum_new) + FactoryDatum { products } (factory.ak:54-55) not expressible: only the spent input's Ctx.Datum is exposed.
- Products membership list.has(products, product_policy_id) (factory.ak:60) not expressible: both operands (continuing-output datum list, redeemer field) are unavailable; IN has no expressible operands.
- Redeemer payload fields product_policy_id/product_id unrepresentable: only LD-A4's bare SELECT CASE REDEEMER variant selection is sanctioned; typed redeemer binding is a gap (ABA-20).
- In-file type declaration FactoryRedeemer (factory.ak:17-19) is pre-lock-only syntax; the variant survives only as a CASE label.
- USES module FactoryDatumV1 is a campaign-convention stand-in for the source's types package (source imports types.{FactoryDatum}, factory.ak:8); no real schema module exists at this base.
- Deviation (fail-closed): DIM FactoryState rejects a missing or malformed spent-datum where the source ignores its own datum (_datum_opt) and would tolerate None; documented in the artifact comment.
- No positive policy is enforced: the single CreateProduct arm fails closed with REJECT (CU-017 precedent); the owed checks are stated in comments and in this list.
- VERIFICATION.md/LIMITATIONS.md intentionally not written (controller-owned per the ask, interlock I-6); parse route not run by this lane — artifact is accepted-pending-route pending controller verification and senior review.

Lane uncertainties for the reviewer: Source sha256 verified by running shasum -a 256 on the read-only copy; it matched the ask's value exactly (command output in session). Parse route NOT run by this lane (lane law: no builds/parsers; controller verifies) — expect accepted-pending-route like the locked fixture. Reviewer header written as 'queued' per the ask, matching reviewed sibling CU-017. USES module name FactoryDatumV1 is a convention choice (fixture VestingDatumV1, sibling EscrowDatumV1) since the source's types package is not a schema module on this surface. Judgment call kept for review: the DIM decodes the spent datum (fail-closed) although the source ignores it; the alternative was no datum anchor and an unused USES. A sibling Karda artifact (.karda) appeared in the same unit directory mid-run, written by a concurrent lane; untouched by me.

## cabol

- Owner-signature gate key_signed(extra_signatories, owner) (factory.ak:62) not restated: owner is a compile-time validator parameter and the locked surface has no validator-parameter declaration form (CBL-26).
- factory_marker_policy (PolicyId) parameter likewise undeclarable; the marker identity survives only in comments.
- has_nft_strict marker-on-spent-output check (factory.ak:37-42) not restated: no value/asset introspection on the locked tagged boundary.
- Exactly-one continuing output at the factory address carrying the marker (outputs_at + outputs_with, factory.ak:46-49) not restated: no output-scanning construct.
- only_minted_token qty-1 exactness (factory.ak:51-52) not restated: mint slot is opaque FILLER; FC04's FIELD-INDEX MINT/INSPECT shape is pre-lock canonical and was not mixed into the tagged LINKAGE.
- Continuing output's InlineDatum FactoryDatum decode and list.has(products, product_policy_id) update check (factory.ak:54-60) not restated: continuing-output datum is unreachable.
- Expressible subset is the redeemer-shape discipline only; the artifact under-approximates the source (nothing strengthened, A2/CBL-26 honesty rule).
- product_policy_id typed PIC X(28) where the Aiken ByteArray is length-untyped (CU-005 banner convention); product_id bound opaque USAGE DATA (variable-length token name).
- Spent-output datum declared opaque USAGE DATA OPTIONAL (FACTORY-DATUM) and no omitted-datum rejection added: the source never reads _datum_opt, so requiring it would strengthen the policy.
- find_input(inputs, oref) (factory.ak:32) treated as structural - the CABOL spending entry binds the referenced output by construction - not restated as a check.
- `else(_) { fail }` (factory.ak:65-67: non-Spending ScriptInfo rejects) ↔
  atomic boundary rejection via `SPENDING-INFO USAGE DATA TAG 1` in the
  artifact (line 94), per Phase 8 LD-C3: TAG 1 is the one purpose
  declaration, and non-Spending purposes reject at the boundary.
- TIME-RANGE and SIGNATORY typed slots carried per the locked boundary though this contract uses neither (LOCK/CU-041 boundary fidelity).
- Parser/compile checks not run: lane law forbids running the compiler; the controller owns verification.

Lane uncertainties for the reviewer: Vodka helper semantics (key_signed, has_nft_strict, outputs_at/outputs_with, only_minted_token) could not be read from the pinned snapshot: sidan-lab/vodka 0.1.23 is not vendored (factory/onchain/aiken holds only lib/types.ak per find), so behavior was inferred from call sites and the templates' own comments (factory.ak:10-15,34-62; product.ak; factory_marker.ak); helper strictness (e.g. sibling tokens under the same policy) is unverified. Aiken single-constructor record -> Constr 0 field-list encoding assumed, following CU-017's RecipientDeposit precedent. VALIDATE SIGNATURE was deliberately not emitted: with no declarable owner it would check an unbound value. The CreateProduct arm's terminal ACCEPT follows LOCK/CU-041 branch-terminal style. Parser not run (forbidden for this lane); locked forms expected to draw pre-lock-route rejections per style-guide A6.

## cardalog

- Validator parameters owner/factory_marker_policy have no locked-surface syntax: owner modeled as deployment relation factory_owner/1 (clauseless, values fixed at deployment, no fabricated literal); marker policy has no call site — it feeds only gapped value checks. R4-P2 sharpening (CLG-28/SUB-PARAM-1 landed, 2026-10-13): the declaration is now spellable (`:- param(factory_owner/1).`), but the parameter's value is a key hash and SUB-PARAM-1 forbids identity literals in source AND sidecars, so the clauseless deployment relation remains factory_owner's honest home; this accepted artifact stays byte-frozen (goal §0.7).
- Own-input identity + marker check (find_input + has_nft_strict "FACTORY_MARKER") has no attested value relation — recorded CLG-15 gap, not translated.
- Exactly-one continuing output at the factory address carrying the marker (outputs_at |> outputs_with, expect singleton) — no attested output-enumeration relation — recorded gap.
- Mint check only_minted_token(mint, product_policy_id, product_id, 1) — no attested mint relation — recorded gap.
- Continuing-output InlineDatum + FactoryDatum{products} decode — recorded gap.
- datum_updated = list.has(products, product_policy_id) unreachable (datum decode gapped; no list-membership relation) — recorded gap.
- Redeemer payload (product_policy_id, product_id) not bindable (no redeemer-pattern head, CLG-15); only the Constr-0 tag is discriminated, via pre-lock tx_redeemer_constr (pending-route).
- LD-D3 directive declarations (`:- predicate/1`, `:- argument/4`, `:- determinism/2`, artifact:64-72) used for the three local relations: authority-sanctioned supplemental forms that no canonical `.clog` uses yet (CLG-12); the `integer` type atom is taken from the pre-lock FC05 vocabulary — pending-route with the whole artifact.
- factory_owner/1 is clauseless pending deployment facts: as shipped the signer leg fails closed, so the artifact accepts a subset of the source until deployment supplies the owner.
- Ignored spent-datum slot _OwnDatum has no locked-fixture precedent (fixture binds just(...)); chosen because the source ignores its spent datum; schema still validates the position per LD-D1.
- Non-Spending ScriptInfo (source else(_) { fail }, factory.ak:65-67) maps to ordinary head-match failure of spending_script/2 (artifact:86-92) — no separate rejection arm; behaviour documented in the artifact (:45-46).
- Whole artifact accepted-pending-route: no check/compile run (prohibited for this lane; controller verifies); today's route rejects even the byte-locked fixture (style-guide HARNESS.md baseline 2026-09-22).

Lane uncertainties for the reviewer: Helper semantics are inferred from call sites: cocktail/vodka_* (sidan-lab/vodka v0.1.23 per factory/onchain/aiken/aiken.toml + aiken.lock) and aiken-lang/stdlib v3.1.0 are not vendored in the corpus snapshot, so only_minted_token's exact semantics (whether it also forbids other mint entries) and has_nft_strict strictness (read as quantity == 1) are unverified locally. CreateProduct = Constr 0 assumes standard single-constructor Aiken enum numbering. Whether cardano_plutus_v3 refines the datum-option slot via factory_datum_v1 (type-checking _OwnDatum) is unresolvable at the campaign base commit — schema modules are named-but-unbuilt products (style guide CLG-15 table). No check/compile run (prohibited for this lane); artifact is accepted-pending-route like the locked fixture itself.

## karda

- Signer check key_signed(extra_signatories, owner) (factory.ak:62) untranslated: owner is a validator parameter; no locked validator-parameter form and no frozen identity-literal spelling (KRD-15-1, KRD-12).
- factory_marker_policy parameter and FACTORY_MARKER asset name untranslated: no validator parameters and no frozen byte-string literal spelling on the locked surface.
- Own-input marker check (find_input + has_nft_strict, factory.ak:32,37-42) untranslated: no sanctioned TxInfo view exposes inputs or values (KRD-15-5).
- Marker-continuity check (outputs_at + outputs_with + exactly-one, factory.ak:46-49) untranslated: no sanctioned outputs traversal or address view.
- Mint check (only_minted_token: 1 of product_id under product_policy_id, factory.ak:51-52) untranslated: tx`mint` inspection is pre-lock only (KRD-15-6).
- Continuing-output inline FactoryDatum decode (factory.ak:54-55) untranslated: no sanctioned view of a non-spent output's datum.
- datum_updated = list.has(products, product_policy_id) (factory.ak:60) untranslated: datum`products` is reachable but the probe value lives in the redeemer, which the locked combinator does not pass to the policy.
- Policy fails closed (0b): every factory spend is rejected — safety preserved, but the CreateProduct liveness the source grants is dropped; documented in-policy, never silent.
- Surface-forced deviation: the combinator requires a Just FactoryDatum datum on the spent UTxO where the source ignores the spent datum (_datum_opt, factory.ak:23).
- Datum module FactoryDatumV1 is imported, not shipped: single-file lane; module provision follows the locked-fixture convention and is integration-owned.

Lane uncertainties for the reviewer: 1. Constant-Boolean (`0b`) policy result is flagged by KRD-15 item 8 as not attested in any locked source ('confirm with review'); it follows the CU-017 sibling precedent (CU-017 karda:32-58, same fail-closed shape) and needs the queued senior reviewer's confirmation. 2. The artifact imports `FactoryDatumV1`, which must be provided at integration like `VestingDatumV1` (authority:943-954); its `products` field element type (list of 28-byte policy ids) has no locked constrType attestation (only PubKeyHash/POSIXTime attested, authority:956-959). 3. The required-Just FactoryDatum on the spent UTxO is a surface-forced over-check vs the source's ignored `_datum_opt` (factory.ak:23) — reviewer judgment requested. 4. Route check NOT run: the ask forbids running parsers/builds (controller verifies, L-4); style-guide verification note records the base-commit route rejects locked forms, so A6 accepted-pending-route applies.

## pascard

- Marker-identity check dropped: has_nft_strict on the spent input (factory.ak:37-42) has no surface form (no input-value inspection); artifact accepts a look-alike UTxO the source rejects.
- Marker-continuity exactly-one-continuing-output check dropped (factory.ak:46-49, outputs_at/outputs_with): no output scan/count form exists (PAS-12 forbids manual scans; only ValuePaidToAtLeast is evidenced).
- Product identity pinning reduced: only_minted_token(mint, product_policy_id, product_id, 1) (factory.ak:51-52) becomes Context.Tx.MintsExactlyOne(); redeemer-carried policy/asset names cannot reach any check (PAS-13: payload only via predicate methods, none evidenced for asset identity).
- Datum growth check dropped: FactoryDatum{products: List<PolicyId>} and list.has(products, product_policy_id) (factory.ak:54-60) are inexpressible (list fields and PolicyId field type are PAS-15(9)/(10) gaps; no continuing-output datum access); artifact declares no datum record.
- find_input(inputs, oref) (factory.ak:32) treated as structural - the spending entry binds the referenced output by construction - not restated as a check; the dropped marker checks that consumed own_input are recorded above.
- Single-constructor redeemer dispatch dropped: canonical case dispatch requires an action type with at least two constructors (PASC-P5-E016) and no sanctioned tag-predicate form exists (PAS-13 attests only Sha256/Message payload predicates), so the CreateProduct tag check (factory.ak:17-19, :30 - redeemer must decode as CreateProduct/Constr 0) is dropped; the artifact discriminates no redeemer shape.
- owner is a source validator parameter (factory.ak:21) with no literal anywhere in the source: translated as a 56-zero placeholder const (PAS-08/FC01-refund form) that must be substituted at instantiation - not a source value.
- factory_marker_policy parameter (factory.ak:21) and the FACTORY_MARKER asset-name literal have no expressible use after the marker checks were dropped; not represented.
- Net effect depends on instantiation: fail-closed as shipped (SignedBy over the 56-zero placeholder owner is unsatisfiable by any real signature until substitution) and fail-open relative to the source once the real owner is substituted - a CreateProduct tx spoofing the spent input, omitting or forking the marker output, minting a different single token, or leaving the datum unchanged is accepted by the artifact and rejected by the source (expressible-subset translation per the golden law).
- ByteArray redeemer fields (product_policy_id, product_id) have no evidenced field/literal type on the surface; not represented.

Lane uncertainties for the reviewer: 1. sidan-lab/vodka 0.1.23 helper sources (cocktail/*) are not vendored in the corpus snapshot; only_minted_token/has_nft_strict/outputs_at/outputs_with/key_signed semantics were read from factory.ak call sites, its inline comments (factory.ak:10-15,34-49), and tests/factory_test.ak (factory_spend_valid :114, mint(True, 1, ...) at :122, and factory_spend_without_mint_fails :136 cover the factory spend; the quantity-2 path factory_create_product_wrong_quantity :90-112, mint(True, 2, ...) at :94, exercises the product policy, not the factory spend). MintsExactlyOne entailment is that reading, not an executed proof. 2. The single-constructor enum + single-branch case and the plutus-v3-plus-canonical-declaration register mix originally shipped were removed in revise round 1 after the senior review showed the canonical resolver mechanically requires two constructors (PASC-P5-E016/E017) and that no current route parses the register mix; the shipped form is the route-register shape (era stated in comment prose only). I ran no parser (forbidden by the ask), so parse conformance remains the controller's gate. 3. The 56-zero owner-placeholder convention for parameterized sources is my choice from the PAS-08 const form; controller may prefer another instantiation convention. 4. Header license MIT follows the ask; repo-root LICENSE is MIT (verified) though factory/onchain/aiken/aiken.toml says Apache-2.0.

