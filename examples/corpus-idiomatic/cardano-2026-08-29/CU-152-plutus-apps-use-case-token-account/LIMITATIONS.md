# LIMITATIONS — CU-152-plutus-apps-use-case-token-account

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- Wave 3c-3 re-expression (ADDENDUM 13(3)): the unit is open-world Structured BASIC (`VALIDATOR Account SPENDING CONTEXT Ctx`) compiled through the shared `Cardano_ir` lowering; the recorded gap (valueSpent over the transaction inputs) is retired. Result: FAITHFUL, 18 battery rows (6 accept/accept, 12 reject/reject, 0 disclosed; approved pluc, default and -O1).
- The whole validator `validate account _ _ ptx = valueSpent ... geq accountToken account` (TokenAccount.hs:128-129, accountToken at :123-125) is a `FOR EACH I IN Ctx.Inputs` fold summing `IN_ASSET(I, Cur, Tok)` over the resolved output of every input, then `REQUIRE Total >= 1`; a sum of non-negative quantities is at least 1 exactly when Value.geq holds. Reference inputs, mint, and outputs are not part of valueSpent and are not read.
- The account asset class (TokenAccount.hs:69) is the typed `PARAMETER Cur`/`Tok` pair delivered through the `--params` sidecar (deployment instance, as the source parameterizes `typedValidator`); datum and redeemer are the unit type () (TokenAccount.hs:77-78), read as the zero-field `CONSTR 0` record, so a field-bearing or non-constructor value rejects (rows cited to :77-78).
- Not fed by any row: zero-field data of a constructor tag other than 0 (the artifact rejects it; the source decoder's tag behaviour is outside the pinned bytes), and a datum-less spend (not ledger-reachable for the V2 source, whose script input carries a datum or datum hash). Off-chain wallet endpoints (TokenAccount.hs:106-121,145-228) are not on-chain code and are not translated.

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

- Lane w3a (2026-12-07, Wave 3A FAITHFUL, ADDENDUM 13(3)): the retired-verb form (SpendsAssetAtLeast, refused with [PASC-EP-E011] since Wave 2) is replaced by a compositional rendering of the whole validator validate account _ _ ptx = valueSpent geq accountToken account (TokenAccount.hs:128-129). The account asset class (TokenAccount.hs:69, accountToken at TokenAccount.hs:124-125) is the typed script parameters Cur: PolicyId and Tok: AssetName valued from the deployment sidecar r37-batteries/CU-152.params.json (the earlier per-instance token-name literal is gone). valueSpent is read from the resolved output of every transaction input (Tx.Inputs elements cast as a TxIn record, then Resolved as a TxOut): the account token is summed over all inputs and must be at least 1. Reference inputs, mints and outputs are not part of valueSpent and are not read. The datum and the redeemer are the unit type of the source; RedeemerType and DatumType (TokenAccount.hs:77-78); both are decoded strictly as the zero-field constr 0 (the earlier form left the redeemer unread and disclosed a fail-open row; that difference is gone). Battery r37-batteries/CU-152.json value-proves 15 rows at default and -O1 with the pinned pluc: all 5 source-accepts are accepted (rows acc-token-in-own-input, acc-token-in-second-input, acc-token-qty-3, acc-token-split-over-inputs, acc-token-with-other-assets) and all 10 source-rejects are rejected (rows rej-no-token, rej-wrong-token-name, rej-wrong-currency, rej-token-only-minted, rej-token-only-in-reference-input, rej-token-only-in-output, rej-nonunit-datum, rej-nonunit-redeemer, rej-redeemer-constr-with-field, rej-mint-purpose-twin). No fail-open and no fail-closed row.
- The source is a Plutus V2 validator. A datum-less spend is not ledger-reachable for it (a V2 script input carries a datum or a datum hash); the artifact rejects a spend without datum, and no battery row exercises that case. The unit does not name the spent TxOutRef, so the own-script-input restriction of other units does not apply.
- (retired form, superseded w3a) the r32 PARTIAL form used the retired verb and left the redeemer unread (row DISCLOSED-nonunit-redeemer); the r32 battery covered the pre-Wave-2 surface and is no longer a live claim.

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
