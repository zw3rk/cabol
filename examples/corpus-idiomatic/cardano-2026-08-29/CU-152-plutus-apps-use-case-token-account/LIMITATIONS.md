# LIMITATIONS — CU-152-plutus-apps-use-case-token-account

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- RECORDED GAP (lane 99 r27): this unit ships no adabasic artifact. `adabasic check` and `adabasic compile` (default and -O 1) refuse `CU-152-plutus-apps-use-case-token-account.abas` with [ABAS-E2279] at line 70 (the `DIM SpentValue AS Integer = Ctx.Inputs` projection); the refusal line is kept (ledger pins it).
- Diagnostic vs capability: [ABAS-E2279] is a shape refusal ("initialized DIM has no checked lowering for this shape"); the gap is the transaction spent value for the custody check per the line-1 header guard, which the DIM line itself names.
- Custody policy (valueSpent >= assetClassValue currency 1, TokenAccount.hs:129) inexpressible: no spent-value/input inspection (ABA-08) and no value-containment/asset-class predicate (ABA-20); an unshipped REJECT record (record only; nothing ships).
- Source acceptance (record, not a claim; this unit ships no artifact): the source accepts token-backed spends (recorded gap, rung (b), ABA-22).
- Account/AssetClass validator parameter not relocated into the datum: only consumer is the inexpressible leg, datum field would be dead payload (ABA-24(3); CU-031 wallet_script_hash, CU-094 owner/fee precedent) - instance configuration stays at script-compilation time (mkTypedValidatorParam, :131-134).
- Source datum and redeemer are unit (:76-78): no DIM decode and no SELECT CASE written; nothing on-chain is decodable or selectable.
- Off-chain endpoints pay, payTx, redeemTx, redeem, newAccount, balance, address, validatorHash (:138-228) are client tx-builder code with no on-chain counterpart on this surface - not translated (described in provenance comments).
- newAccount's token creation routes through the Currency contract mint (:226); not rendered as a minting policy - purpose preserved as spending, never swapped.
- Zero USES/DIM skeleton (unit source datum, parameter not relocated) follows CU-084's accepted form. Route evidence (lane 99 r27, prebuilt checker): check and compile (default, -O 1) all refuse with [ABAS-E2279] at line 70; no artifact is produced. The earlier "parse route not run / A5/A6 rests with the controller" expectation is superseded.
- Validator named Account, contract FamilyTokenAccount (ABA-17; LD-A3: name has no ABI effect).

Lane uncertainties for the reviewer: Cross-language posture divergence inside the unit: the pascard sibling artifact (same directory) renders the expressible shell as a bare accept (fail-open, its PAS-19 ladder, strictly weaker), while adabasic's binding ABA-22(b) records an unshipped REJECT (record only; nothing ships). Subject and parameter handling (dropped/not-relocated) are consistent; the acceptance-direction difference is per-language ladder law the controller may want to reconcile in the unit dossier. Also: the artifact has no USES/DIM because the source datum is unit and the parameter is dead payload; the locked-surface precedent is CU-084's accepted no-USES form, but no future-base parse has confirmed the zero-USES skeleton. Parse route not run by this lane (prohibited); accepted-pending-route A5/A6 evidence is the controller's to produce.

## cabol

- Validator parameter Account::AssetClass (TokenAccount.hs:69,124-125) relocated into the spending datum (Constr 0 [currencySymbol, tokenName]) per CBL-30(3) default — disclosed instance/trust-model change: parameter selection moves to output-datum configuration.
- A source-shaped unit datum (Constr 0 []) rejects at the boundary decode (missing fields); the artifact accepts only the relocated-datum configuration.
- Off-chain endpoints redeem/pay/new-account, balance and tokenAccountContract (TokenAccount.hs:106-121,145-228) are wallet-side tx assembly with no on-chain expression; only validate (128-129) is translated.
- CURRENCY-SYMBOL typed PIC X(28) USAGE BYTE-STRING enforces the 28-byte policy-id width at decode where the source AssetClass admits arbitrary byte strings (fail-closed narrowing corner).
- TOKEN-NAME carried as opaque USAGE DATA (variable-length bytes), byte width not enforced at decode — matches the source's arbitrary TokenName.
- "value-spent-of-asset" is a shipped registered probe (transform.ml:3569) never yet used in a corpus artifact — flagged in the banner for senior review.
- No per-UTxO census or output checks added: the source policy is exactly the valueSpent token gate, so none exist to translate (preservation note, not a weakening).

Lane uncertainties for the reviewer: Parse not run (lane law: controller verifies). Locked tagged-LINKAGE forms (USAGE DATA TAG) are expected to be rejected by today's pre-lock route per the style guide's A6 caveat — record the row accepted-pending-route, not a defect. "value-spent-of-asset" is a shipped registered probe (transform.ml:3569, impl :2720-2732; helper doc transform_v3_helpers.ml:2190-2196 states 'no credential filter — every input contributes … gate on result >= 1') but not yet exercised by any corpus artifact; the banner flags it for the senior reviewer to confirm as the sanctioned spelling of V2.valueSpent. Relocation route (vs TO_BE_FILLED_BY_COMPILER placeholder) follows the CBL-30(3) default and CU-154/CU-123 family precedent; a reviewer preferring the placeholder form would need an amend.

## cardalog

- valueSpent >= assetClassValue currency 1 (TokenAccount.hs:129, accountToken :123-125) is a recorded capability gap (CLG-15): no input-value or asset-class relation exists on the locked surface; the entry clause therefore accepts without the token gate — net acceptance weaker than the source (header sentence per CLG-17)
- Validator parameter Account/AssetClass (:69, :131-134, :230) is deployment-fixed with no cardalog call site and no fabricated literal (CU-019/CU-094 disposition, CLG-19); datum relocation declined: it would change the trust model and the source's unit datum shape
- Off-chain PAB logic (endpoints :106-121, pay/redeem/balance drivers :144-214, newAccount mint orchestration via Plutus.Contracts.Currency :217-228, TokenAccountError :91-103) is out of scope: no on-chain locked-surface counterpart (CU-148 precedent); the Currency minting policy belongs to a separate contract, not this validator
- No datum module imported: the source defines no datum schema (DatumType = (), :76-78); datum slot is a named ignore matching present-or-absent (CU-148 precedent)
- No traversal_bound declared: no clause enumerates signatories — an unused bound is a located error (LD-D2; CU-086/CU-089 precedent)
- accepted-pending-route (A6): check route not run — lane runs no builds/parsers per the ask (controller verifies); today's route rejects the locked surface per HARNESS.md baseline 2026-09-22
- Tag-dispatch and pre-lock relations (tx_redeemer_constr/1, tx_output/2, count/2, sum/3) deliberately unused: the source's redeemer is unit (no dispatch) and its one condition reads spent inputs, which tx_output/2+sum/3 (outputs, lovelace amounts) cannot express

Lane uncertainties for the reviewer: Two judgment calls flagged for the senior review: (1) the Plutus typed-validator framework decodes the datum via fromData :: BuiltinData -> (), so the source arguably fail-closes malformed datums; I rendered the datum slot present-or-absent (_Datum) following the reviewed CU-148 cardalog precedent for the identical `()` datum shape (pilot-r1 VERDICT: ACCEPT), where acceptance was ruled unchanged. (2) Module name: I used the W2 short convention cu152_token_account (CU-094/CU-097 style) rather than the pilot's long form cu148_plutus_apps_use_case_pubkey; both are attested. Posture is CLG-17(a) expressible-subset with a net-weaker sentence, not fail-closed: the source itself is permissive (token holders spend freely), matching the accepted CU-094 Buy / CU-097 Swap all-conditions-gapped legs.

## karda

- Whole source policy inexpressible: valueSpent (whole-input value sum) and multi-asset Value geq have no sanctioned locked view (KRD-15(5)) -> fail-closed 0b body (KRD-17(b)); net acceptance relation strictly stronger — rejects every transaction, accepts nothing the source accepts.
- Validator parameter Account (AssetClass) relocated into the spent datum's accountOwner field — instance/trust-model change: account instance chosen per lock-up via output datum instead of at script creation (KRD-19(3), CU-148 route).
- Per-account distinct-script-address deployment property of typedValidator/address (:131-142) not preserved under the relocation.
- Datum-shape deviation: source datum is () (:76-79, locked via mustPayToTheScriptWithDatumInTx () :149); artifact requires a Just AccountDatum on the spent output.
- AssetClass (CurrencySymbol, TokenName) byte-string pair has no sanctioned type spelling (KRD-12, KRD-15(1)); AccountDatumV1 owns the structure and the field is unread by the policy (CU-149 byte-string/unread-field dispositions).
- Off-chain client machinery — endpoints and loop (:106-121), payTx/pay (:145-149,:152-167), redeemTx/redeem (:170-203), balance (:207-214), newAccount (:217-228) — has no representation; locked surface expresses on-chain validators only.
- newAccount's token minting delegates to the separate Currency contract's policy (Currency.mintContract :226) — untranslated: different module's policy and minting is outside sanctioned purposes (KRD-15(2)).
- Parser check not run (forbidden by ask; base route rejects locked surface) — accepted-pending-route per A6, controller re-verifies at wave gate.

Lane uncertainties for the reviewer: Syntax route check NOT run: the ask forbids parsers/compilers, and the style guide's verification note records that the campaign-base route rejects the locked fixture; artifact stands as accepted-pending-route (A6), re-verified at the wave integration gate. AccountDatumV1's module body follows the CU-148/CU-149 described-in-header convention (no datum-module files exist in-tree); the exact module text, whose AssetClass field type is unspellable on this surface, is deferred to the controller's module resolution. Pinned-source citations for the gate use plutus-ledger-api V1 definitions (V1/Contexts.hs:267-269, V1/Value.hs:410-411, 485-500) which the V2 Contexts the source imports re-exports; I verified the V2 re-export line exists (V2/Contexts.hs:38) but read the semantics in V1. Value.geq's vacuous-true empty-value edge is unreachable here (right operand is a nonzero singleton).

## pascard

- Lane l88 r32 (PARTIAL, ADDENDUM 16, review r31 B1): SpendsAssetAtLeast over the PaymentKeyHash currency parameter plus the per-instance 'account' token literal renders the valueSpent >= assetClassValue gate exactly; the () datum is strictly decoded and the () redeemer is left unread (disclosed). Battery r32-batteries/CU-152.json: 10 rows (9 accept/reject + 1 DISCLOSED redeemer-unread). Disclosed: per-instance token literal; redeemer unread.
- Lane l88 r27 (batch E2, verified centrally):
- (retired verdict, superseded r32) RECORDED GAP: Fail-open (bare accept admits token-less spends the source rejects); param-held currency/token unnameable, valueSpent gate inexpressible; located refusal, no artifact ships
- Honest guard SpendCoversParamAccountToken: valueSpent >= accountToken (TokenAccount.hs:127-129, accountToken = assetClassValue currency 1, :123-125); the currency/token pair is a validator parameter with no surface form, so no honest SpendsAssetAtLeast const can carry it.
- Datum/redeemer () as in source; no other legs exist in the source.
- Battery refs: CU-152.prefail.json (gap proof vs the current compiling form, runner reports CLAIM-NOT-VERIFIED) and CU-152.json (refusal battery, rows [], claim RECORDED-GAP, runner reports CLAIM-VERIFIED).

- (retired form, superseded r32) Entire policy leg was claimed inexpressible: valueSpent >= assetClassValue token 1 was said to have no surface form (no input-value/token predicate; PAS-15(12) Value ops; PAS-15(11) only evidenced comparison FC03 CountUnique >=) — bare accept failed OPEN, strictly weaker than source. The claim was false: SpendsAssetAtLeast(ctx.TxInfo, cur, tok, 1) is that predicate (probe/CU-152, 9 rows OK).
- (retired form, superseded r32) Account asset-class validator parameter was dropped as having no parameterized-validator form in either evidence register; it was not fabricated as a hex literal (PAS-21(3) DON'T). The premise was false: the currency rides a PaymentKeyHash script parameter; only the token name must be a per-instance hex literal (a Data param refuses [PASC-EP-E008] in the token slot).
- (retired form, superseded r32) Datum relocation of the parameter was claimed impossible: no AssetClass/ByteString datum field type declarable (PAS-15(10): evidenced field types PaymentKeyHash and Integer only). The premise was false — PAS-26 typed script params ship, so no relocation was ever needed.
- Off-chain endpoints pay/redeem/redeemTx/balance (:144-214) untranslated — Contract-monad tx-builder effects (PAS-15(14)); on-chain subject validate only.
- newAccount's Currency.mintContract [(tokenName, 1)] (:217-228) not swapped into a minting policy — purpose preservation; no minting leg rendered.
- Datum strictly decoded as UnitDatum (row rej-nonunit-datum: source () decode rejects, artifact rejects). The definition (TokenAccount.hs:78, V2 typed wrapper :136). Redeemer unread, so a non-unit redeemer (I 3) is accepted where the source V2 () decode rejects it (row DISCLOSED-nonunit-redeemer: original reject, artifact accept — disclosed accept-more on the redeemer wire shape). The definition (TokenAccount.hs:77). Shell 4 has no unit-datum/unit-redeemer spelling.
- Parse gate not run: work order forbids this lane to run parsers/compilers; artifact is byte-shaped after the accepted CU-084 shell-4 artifact (verified by diff, expected to parse).

Lane uncertainties for the reviewer: Two judgment calls for the controller: (1) PAS-21(3) prefers datum relocation for validator parameters, but relocation was impossible here — no asset-class or byte-string datum field type is declarable (PAS-15(10), only PaymentKeyHash/Integer evidenced) — so the parameter is dropped and disclosed rather than relocated or placeholdered; the 56-zero PaymentKeyHash placeholder alternative would misrepresent an asset class as a key hash. (2) Shell 4 over shell 3: the unit datum has no declarable content and shell 4 is the accepted CU-084 precedent for a wholly inexpressible spend policy. Program name PlutusAppsUseCaseTokenAccount derived per PAS-14 (ask did not pin it). Parse gate NOT run by this lane — work order forbids running parsers; controller verifies. Reviewer stays 'queued' per PAS-21(1).
- Lane l88 FAM-1 port (2026-11-13): artifact rewritten from the retired route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts). Preserved checks: no checks (purpose-gated accept-all). Verdict battery pairs-2.json CU-152-plutus-apps-use-case-token-account agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 9 contexts.

## r29 (lane 94, ADDENDUM 16)
- Class: PARTIAL, rows=6 accepts=3/3 rejects=1/3 dflt_o1_agree=True.
- Battery: test/cardalog/corpus_batteries/CU-152-plutus-apps-use-case-token-account_battery.py.
- Disclosure: Deployed ADA instance disclosed; accept-all spending discloses 0-value spend and non-unit datum rows, 1 minting row matched.
- Lane 90 r31 (ADDENDUM 13(3) corpus ledger): RECORDED GAP. The valueSpent geq accountToken gate over whole-input value (TokenAccount.hs:129). Value-proven by r31
  battery CU-152-plutus-apps-use-case-token-account.prefail (the pre-gap artifact REJECTS the source-accept-shaped accept-token-holder
  row, CLAIM-NOT-VERIFIED at default and -O1, pinned pluc). Input/value traversal and multi-asset comparison cannot be restored on
  the locked surface, so the artifact now refuses: the honest guard InputsHoldAccountToken[tx;datum]
  spells the source check with an inexpressible operand, and `karda check` / `karda compile`
  refuse with the located KARD-E2905 diagnostic (converted examples/corpus-idiomatic/cardano-2026-08-29/CU-152-plutus-apps-use-case-token-account/CU-152-plutus-apps-use-case-token-account.karda line 123); no artifact
  ships. Battery CU-152-plutus-apps-use-case-token-account.json re-verifies the refusal (CLAIM-VERIFIED). The PARTIAL
  rejection-subset reading of this unit is superseded.
