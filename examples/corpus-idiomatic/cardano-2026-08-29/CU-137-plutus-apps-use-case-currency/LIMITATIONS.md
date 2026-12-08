# LIMITATIONS — CU-137-plutus-apps-use-case-currency

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- C0 exact-equality leg (Currency.hs:97-99) not restated: no deployment-time map construct, no enumeration of a Data-held token map (CU-104/CU-108 gap class), value-of-mint-asset needs a per-name operand (transform.ml:2672) — only presence + foreign-ban necessary fragments spelled (guards 1-2).
- C1 designated-output spend (Currency.hs:103-105) not restated: no spends-output CALL probe (src/cps/transform.ml dispatch table, base pin) and INSPECT input-outRef projection requires a SELECT UTXO-REFERENCE-bound constant (src/cps/transform_validate.ml:1184, the CU-020/CU-108 finding) — the parameterized ref is unspellable.
- Fail-closed reject-all posture (CBL-28(b), the CU-104/CU-095/CU-052 shape): artifact accepts nothing — strictly stronger than the source; no ACCEPT path by policy; guards 1-2 are never sufficient.
- Off-chain wallet code dropped as non-on-chain: mintContract (153-171), SimpleMPS (175-179), CurrencySchema (183-184), mintCurrency (187-193); its ref selection (getUnspentOutput, 161) is represented only by the declared placeholders.
- k==0 deployment corner (mintContract haddock 148-152): the source accepts a mint-nothing tx; guard 1 rejects it — subsumed by total rejection, noted for exactness.
- Amounts parameter (curAmounts, 64) declared as raw USAGE DATA with no initialization spelling — no map literal or map-holding PIC exists on the locked surface; deployment binding is a gap.
- Cross-language posture differs from the unit's pascard cell (which pinned C1 to a placeholder outref and dropped C0, 'neither weaker nor stronger'); both cells preserve purpose=minting; controller reconciles per unit (CBL-29).
- Source is Plutus V2 ScriptContext (Currency.hs:37,87); artifact declares the campaign's V3 16-field TxInfo surface — the standard family upgrade; the only read field (mint) is position 4 on both.
- traceIfFalse "C0"/"C1" failure labels have no trace form on this surface; replaced by distinct REJECT BECAUSE literals (CBL-07).
- Parse check not run (lanes never run parsers per the work order); locked-surface forms (USAGE DATA TAG, MAP-OF, PERFORM VARYING IN, CURRENT-POLICY-ID) are expected to be rejected by the pre-lock route per style-guide A6 — accepted-pending-route, controller verifies.

Lane uncertainties for the reviewer: Posture judgment: CU-108 (same wave, reviewed shape) ACCEPTed after expressible census legs, while CU-104 rejected-all for the same fragment class; I followed CU-104 because CU-137 has no exactly-spellable source leg (both legs are parameterized) and a residual ACCEPT would authorize unlimited arbitrary minting. This makes the cabol cell's net relation differ from the unit's pascard cell (placeholder-pinned C1, dropped C0, 'neither weaker nor stronger') — disclosed for controller reconciliation. Whether declaring the amounts parameter as an unbound WS USAGE DATA item satisfies CBL-30(3)'s 'never leave the parameter undeclared' is a reviewer call — no map VALUE spelling exists on this surface. Parse check NOT run (lane law forbids parser runs; controller verifies); locked-surface forms are expected pending-route per style-guide A6.

## pascard

- Lane w3d2 (FAITHFUL, Wave 3d-2 zero-PARTIAL sweep, following the cardalog FAITHFUL cell): the artifact is unchanged on the deployed single-token instance. Battery r37-batteries/CU-137.json value-proves 12/12 rows at default and -O1 with the pinned pluc (2 accepts: rows acc-mint-exact-spend, acc-mint-exact-other-fee; 10 rejects: rows rej-empty-mint, rej-mint-wrong-qty, rej-mint-extra-token, rej-mint-foreign-policy, rej-mint-wrong-token, rej-mint-burn, rej-no-designated-spend, rej-wrong-ref-index, rej-wrong-ref-hash, rej-spending-purpose-twin; zero disclosed divergences). The non-deployed two-token parameterization stays disclosed out-of-battery prose below.
- (retired form, superseded w3d2) Lane w3c (Wave 3c PARTIAL-narrowed, 2026-12-08): the compositional surface renders both on-chain legs exactly on the single-token SimpleMPS-shaped deployment instance (SimpleMPS Currency.hs:173-181, mintCurrency Currency.hs:187-193). The instance pieces ride as typed script params valued by the deployment sidecar r37-batteries/CU-137-plutus-apps-use-case-currency.params.json (SUB-PARAM-1): RefTxId/RefIdx name the designated spent output, TokName/TokAmt the single minted token and its exact amount; the own policy is read from the MintingScript ScriptInfo (V2.ownCurrencySymbol, the currency-symbol note ahead of checkPolicy). The C0 value leg (Currency.hs:92-99, expected == minted) is the flattened Tx.Mint entry count of exactly one plus MintQty of the own policy and TokName equal to TokAmt, so empty mints, wrong quantities, extra tokens, wrong token names and foreign policies all reject exactly as the source rejects (rows rej-empty-mint, rej-mint-wrong-qty, rej-mint-extra-token, rej-mint-foreign-policy, rej-mint-wrong-token, rej-mint-burn). The C1 designated-spend leg (Currency.hs:101-105: spendsOutput txinfo refHash refIdx) is AuthoritySpent over the RefTxId/RefIdx params, the exact V2.spendsOutput reading (rows rej-no-designated-spend, rej-wrong-ref-index and rej-wrong-ref-hash reject; the accept rows acc-mint-exact-spend and acc-mint-exact-other-fee spend it, the second with an unchecked fee and output since checkPolicy reads neither). A non-minting invocation fails the MintingScript cast fail-closed (row rej-spending-purpose-twin). Live battery r37-batteries/CU-137.json: 13 rows at default and -O1 through the pinned pluc — 2 accepts and 10 rejects match the source verdicts, 1 disclosed fail-closed row records a source-accept the artifact rejects, no fail-open row.
- (retired row, superseded w3d2) Disclosed PARTIAL difference F1 (fail-closed): multi-token (k != 1) and k == 0 OneShotCurrency deployments (Currency.hs:60-71, and see the mint comment at Currency.hs:148-152) are not rendered and reject; the retired row FAILCLOSED-multi-token-instance recorded a source-accept the artifact rejects. The rendered single-token instance is exact on every source leg. The two-token deployment stays disclosed out-of-battery: it is a non-deployed parameterization the live battery does not instantiate.
- Off-chain half (mintContract, CurrencySchema, mintCurrency endpoint, Currency.hs:153-193) is wallet code with no on-chain form — untranslated, as before. mkCurrency/currencyValue helpers (Currency.hs:73-84) fold into the rendered C0 leg on the instance. The traceIfFalse 'C0'/'C1' labels (Currency.hs:99, Currency.hs:104-105) traceIfFalse; they have no trace form here; rejection diagnostics are route-fixed.
- (retired form, superseded w3c) Lane l88 r27 (RECORDED GAP, batch E1): value-proven fail-open on arbitrary/empty mints accepted on the placeholder spend alone (r27 battery CU-137.prefail, runner reports CLAIM-NOT-VERIFIED); the exact-value leg was inexpressible, so no artifact shipped and check/compile refused with the located [PASC-EP-E008] unknown-predicate diagnostic. The w3c form closes the gap on the narrowed instance: the empty-mint probe is now row rej-empty-mint (rejects).
- (retired form, superseded w3c) Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: none (accept-all). Verdict battery pairs-5.json CU-137 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 9 contexts.

## adabasic

- Wave 3c-2 re-expression (ADDENDUM 13(3)): the unit is open-world Structured BASIC (`VALIDATOR Currency MINTING CONTEXT Ctx`) compiled through the shared `Cardano_ir` lowering; the v0.1.0 recorded gap (mint-value projection Ctx.Mint) is retired. Result: FAITHFUL, 17 battery rows (5 accept/accept, 12 reject/reject, 0 disclosed; approved pluc, default and -O1).
- The policy mints exactly the expected value under the own currency symbol (`Ctx.Subject`, Currency.hs:92-99): no entry under any other policy and a single entry under the own symbol naming the instance token in the instance amount (`MINT_QTY` plus a `MintEntry` fold); the designated output is spent (an `IN_TXID`/`IN_INDEX` scan over `Ctx.Inputs`, Currency.hs:101-108). The redeemer (unit ()) is ignored, as in the source (Currency.hs:87), and no signature is required.
- Tested instance: the single-token `curAmounts` map plus the designated output are `PARAMETER RefTxId/RefIdx/TokenName/Amount` values applied through the --params sidecar (token TKN, amount 100, designated output 0x13..:7); multi-token `curAmounts` maps are separate instances of the same parameterized policy. The source is Plutus V2 but the exercised behavior (own symbol, mint equality, output spent) is version-agnostic on the exercised rows.

## karda

- (retired form, superseded w3d3c2) The single-token artifact with constant TKN/100/refTx and the disclosed multi-token DIFF (F1) is retired. The deployment is now the source's OneShotCurrency parameter, bound by a `--params` sidecar (refTx, refIx, amts).
- Wave 3d-3 continuation 2 (FAITHFUL, 2026-12-08): `PlutusV3.minting[Unit; policy]`. Leg C0 (Currency.hs:92-99): every mint entry is under the own policy with the quantity amts gives its token, and the own entry count equals the amts key count. Leg C1 (Currency.hs:100-105): a spent input is (refTx, refIx). Accept rows: acc-mint-exact-spend, acc-mint-exact-other-fee, acc-mint-exact-reordered. Reject rows: rej-empty-mint, rej-mint-wrong-qty, rej-mint-extra-token, rej-mint-missing-token, rej-mint-foreign-policy, rej-mint-wrong-token, rej-mint-burn, rej-no-designated-spend, rej-wrong-ref-index, rej-wrong-ref-hash, rej-spending-purpose-twin.
- 14-row battery, 3 original accepts, 11 original rejects, 14 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc. The battery deploys the two-token instance {TKN: 100, OTH: 1}.
- Not covered by any row: other deployment instances than the two-token one, an amts entry with amount 0 (this artifact needs one mint entry per amts key) and non-ledger open validity bounds. Off-chain endpoints (Currency.hs:153-193) are wallet code and are not translated.

## cardalog

- Minting-purpose narrowing (would-be minting_script/1; V3 MintingScript = Constr 0 [CurrencySymbol]) is unattested on the locked surface — recorded gap, never approximated in code.
- Leg C0 (Currency.hs:92-99): TxInfo mint field (field 4) exposes no locked relation, and whole-mint equality against the parameter amounts fold (:73-77) has no value/map equality construct — inexpressible.
- Leg C1 (Currency.hs:103-105): tx inputs (field 0) with TxOutRef equality (V2.spendsOutput) exposes no locked relation; the pre-lock FC04 authority_spent/2 residual fact has no locked counterpart — inexpressible.
- Whole-policy posture CLG-17 rung (b): reject-all (export_validator declared, no clause); net acceptance relation strictly stronger than the source.
- Parameters curRefTransactionOutput (TxId,Integer) and curAmounts (Map TokenName Integer) are compile-time-applied (liftCode :113): no cardalog call site exists, values fixed at deployment, no literal fabricated (CLG-19.3/CLG-10).
- Off-chain remainder (Currency.hs:129-193: mintedValue/currencySymbol/currencyPolicyId, CurrencyError, mintContract, SimpleMPS/CurrencySchema, mintCurrency endpoint) is Contract-monad/PAB tx-builder logic with no on-chain locked-surface counterpart — outside the on-chain subject, not translated.
- traceIfFalse diagnostics "C0"/"C1" (:99, :105) have no emission channel on this surface; they are named in header prose only.
- Accepted-pending-route per A6: today's check route rejects the locked fixture surface itself (HARNESS.md baseline 2026-09-22); the controller verifies the route.

Lane uncertainties for the reviewer: The functor spelling minting_script/1 is inferred from the authority's V3 wire fact (MintingScript = Constr 0 [CurrencySymbol]) and sibling dispositions, not attested on the locked surface — the artifact deliberately never writes it in code. currencyValue's empty-map edge (fold of [] = zero value, i.e. minted must equal zero) is subsumed under the same inexpressible C0 leg; no separate disposition taken. Module/entry names follow the CU-104/CU-108 sibling convention and CLG-02/CLG-14; entry selection is independent of the atom. Check route NOT run: the ask prohibits running parsers/compilers (controller verifies) — checks run here were shasum -a 256 (exact match to 8583f217…3d28) and grep-based structural checks (token order, comment discipline, directive set).


## R4-P3 CC-0238 posture (2026-10-13, lane R4P3)

Class derivation (strict callback-subject mesh, DESIGN-REVIEW.md SS1 method):
this unit's higher-order-callback (CC-0238 sub-shape (b)) bullets are:

  - pascard #7: mkCurrency/currencyValue helpers: no function declarations (PAS-15(7)).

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

Single-bullet unit; the helpers fold into the recorded C0 gap with the AssocMap amounts.

Unblocking condition: a FUTURE campaign's explicit surface design — a
sanctioned function-typed parameter/combinator form worked across all five
languages. Unreachable in this campaign by law: SUB-PARAM-1 fixes the
parameter channel DATA ONLY, and the goal forbids inventing the interpreter
surface. Until then the terminal state is the recorded re-derivation
posture: concrete first-order instances, per-language spellings above.
