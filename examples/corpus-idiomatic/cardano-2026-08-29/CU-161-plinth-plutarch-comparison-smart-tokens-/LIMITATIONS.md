# LIMITATIONS — CU-161-plinth-plutarch-comparison-smart-tokens-

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- mkProgrammableLogicBase (source:1037-1058) not rendered — dropped subject per CBL-29, disclosed in banner; one entry per artifact (CBL-01/CBL-24)
- findReferenceInputByCS params locator (650-667) unrendered — first-non-Ada-CS read from a Value map has no construct; params datum fields directoryNodeCS/progLogicCred unavailable; VALUE SPACES relocation rejected as a trust-model change (disclosed)
- valueFromCred (487-531) incl. staking-credential signature/invocation legs unrendered — unbounded inputs exhaustion walk (no list-length intrinsic, CBL-25) plus value accumulation
- checkTransferLogicAndGetProgrammableValue (673-744) unrendered — proof-driven directory-node walk and node-ordering legs (nodeKey < currCS < nodeNext; nodeKey == currCS)
- checkMintLogicAndGetProgrammableValue (750-811) incl. proof-exhaustion pairing (809) unrendered
- outputsContainExpectedValueAtCred (562-644) unrendered — output containment over the accumulated expected value
- processThirdPartyTransfer (938-1011) with checkCorresponding… (882-935), valueEqualsDeltaCurrencySymbol (818-875) and the balance invariant (949-979) unrendered — selected against unavailable progLogicCred plus value-delta algebra
- length-consistency leg builtinListLengthFast inputIdxsLen == inputIdxsLen (1159) unrendered — no list-length intrinsic (CBL-25); the rendered enforceNSpendRedeemers bound uses the redeemer's declared length unverified against the actual list
- seizeMintedTokens extraction (1146-1147) unrendered — its only consumers sit inside the balance invariant
- redeemer proof/index lists (transferProofs, mintProofs, inputIdxs) bound opaque — walking them is meaningless while their consumer legs are gaps
- rewarding tag rendered as a dynamic MOVE + data-constr-tag check instead of a static REWARDING-INFO TAG 2 decode — faithful to the arm-scoped source check; composition flagged for review
- net acceptance relation (re-derived 2026-10-02 after the W7 r2 immediate-next correction): verdict-equivalent on the enforceNSpendRedeemers leg (one-shot immediate-next ≡ the source's check; the source's phead-error postures coincide with the artifact's rejects); the cabol cell's rendered-leg set remains the source-enforced necessary conditions with unrendered legs unchecked — stated per CBL-28 in the banner
- parser/compile not run (ask forbids); locked-surface forms carry the accepted-pending-route posture (A6) — controller verifies

Lane uncertainties for the reviewer: Provenance verified: I ran shasum -a 256 on the pinned source; it equals 3720864b…a91d6a0. Cross-file pins: redeemer/DirectorySetNode constructor tags and field orders come from snapshot sibling type files (ProgrammableLogicGlobal.hs sha256 48cb823e…, PTokenDirectory.hs sha256 8d729d13…, both hashed by me), not the pinned path — reviewer should re-verify DeriveAsDataStruct order. License: BSD-3-Clause recorded exactly as instructed; this W7 row is a user-ruling promotion whose corpus license record may be empty/copyleft — controller owns that disclosure. Three unexercised compositions of attested forms are flagged in the banner for review (MOVE of boundary ScriptInfo + data-constr-tag; mixed PIC/DATA EVALUATE binds; CU-115 walk applied to reference inputs). Withdrawal-key serving shape (bare Credential vs wrapper) carries CU-083's fail-closed uncertainty into the issuer leg. Parser/compile not run (ask forbids) — textual checks only.

## pascard
- Lane l88 r27 (batch E3, verified centrally):
- RECORDED GAP: Vacuous (fail-closed placeholder-signer posture rejects every transaction, including every source-accepted delegation); located refusal, no artifact ships
- TransferAct honest guard TransferActInvokesRewardingScript (rewarding-ScriptInfo gate :1125 plus outputs containment :1368-1375) plus the SeizeAct twin (issuer-logic withdrawal invocation :1156); the rewarding purpose is unexercised on this surface (PAS-15(13)).
- Battery refs: r27 battery CU-161.prefail.json (gap proof vs the current compiling form, runner reports CLAIM-NOT-VERIFIED: vacuity (two source-accepted delegations, both rejected)) and CU-161.json (refusal battery, rows [], claim RECORDED-GAP, runner reports CLAIM-VERIFIED).

- Rewarding purpose stays header-only on this locked surface (PAS-15(13), without a rewarding clause or RewardingScript narrowing): carried in the header, never swapped to spending/minting.
- Subject choice (PAS-20): one file renders mkProgrammableLogicGlobal; sibling export mkProgrammableLogicBase (withdrawal list must contain its stake credential, :1037-1058) is recorded in narrative only, not swapped in.
- Redeemer ABI carried as a dead-branch enum with constructor payloads dropped (proof/index integer lists and the four SeizeAct integers - variant payloads, PAS-15(3)); order TransferAct=0/SeizeAct=1 per sibling types file ProgrammableLogicGlobal.hs:51-61/:70-80, cited off-pinned-path for ABI facts only.
- TransferAct legs unrenderable: rewarding-ScriptInfo check (:1125; gap 13/PAS-05); withdrawal scans and cached-transfer-script equality-or-invocation (:1090, :720-735; no withdrawals accessor; gaps 6/7/11); reference-input params resolution and decode (:650-667, :1082-1085; gaps 6/8); non-Ada input aggregation with pubkey-signature/script-invoked staking witnesses (:487-532, :513-523; gaps 10/11/12); mint-proof exact-key/covering discipline with missing/extra-proof errors (:750-811); per-asset output containment (:562-644; gap 12). [CAP:REF-INPUT] [CAP:INPUT-ENUM] [CAP:MINT] [CAP:OUTPUT-SCAN] [CAP:VALUE-SUM]
- SeizeAct legs unrenderable: relative-index input walk with address/field preservation and script-credential-tag demand (:938-1011, :914-935); signed-delta value confinement with zero-skip (:818-875, :328-374; gap 12); delta-union-mint balance containment (:949-1008; gap 12); issuer-logic withdrawal invocation (:1156); enforceNSpendRedeemers redeemer-map walk (:1017-1031; gap 6); inputIdxs length equation (:1159; gap 11).
- Validator parameters protocolParamsCS and stakeCred and params fields directoryNodeCS/progLogicCred recorded, not relocated or instantiated - no currency-symbol, credential or policy-id literal fabricated (PAS-21(3), A7).
- Posture fail-closed rung (b): every accepting path guards on the 56-zero placeholder signer (PAS-21(3)/CU-144); net relation strictly stronger - the artifact rejects every transaction and accepts nothing the source accepts (disclosed liveness loss).
- Datum section empty: the stake validator reads nothing from the spend datum and the source reads none either (datum-blind artifact).
- Performance scaffolding (tailsN :71-81, dropR/dropFast :83-97, fast length counter :108-120) not separately translated - it accelerates walks that are themselves unrendered.
- Parse gate not run per the work order (lanes execute no parser/compiler); artifact uses shell-1 route-register forms expected to parse (style-guide parse-gate note).
- License BSD-3-Clause is the user-ruling value recorded verbatim per the W7 caveat (the snapshot ships without a LICENSE file; the cabal corroborates); the promotion is disclosed in uncertainties.

Lane uncertainties for the reviewer: License: BSD-3-Clause recorded exactly as the work order gives; per the W7 caveat this row is a user-ruling promotion disclosed here — the pinned snapshot carries no LICENSE file, but plinth-plutarch-paper-code.cabal declares license: BSD-3-Clause, corroborating the value. Posture judgment: PAS-19(b) fail-closed (CU-143/CU-162/CU-166 convention) was chosen over the CU-052/CU-160 fail-open dead-branch posture because the subject authorizes token transfers and third-party seizures; same-domain CU-160 took (c) for its spending base-spend subject — a reviewer could prefer (c) here. Subject choice (mkProgrammableLogicGlobal over mkProgrammableLogicBase) is per PAS-20; the controller reconciles across the unit's languages. Parse gate NOT run (the ask forbids parser/compiler execution by lanes; controller verifies). Reviewer is queued; senior review pending; never self-accepted.
- Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(signatory); 2-arm constr dispatch. Verdict battery pairs-3.json CU-161 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 13 contexts.
## adabasic

- RECORDED GAP (lane 99 r27): this unit ships no adabasic artifact. `adabasic check` and `adabasic compile` (default and -O 1) refuse `CU-161-plinth-plutarch-comparison-smart-tokens-.abas` with [ABAS-E2279] at line 172 (the `DIM RewardInputs AS Integer = Ctx.Inputs` projection); the refusal line is kept (ledger pins it).
- Diagnostic vs capability: [ABAS-E2279] is a shape refusal ("initialized DIM has no checked lowering for this shape"); the gap is the rewarding transfer/seize proofs (withdrawals, mint, inputs, outputs, reference inputs) per the line-1 header guard, which the DIM line itself names.
- Purpose gap: source purpose is rewarding (drivers: withRewardingScript, Builder.hs:438) and REWARDING CONTEXT validators spell and evaluate on this surface (probe ABA-20-rewarding.abas); file renders a spending shell (CU-201 precedent; intended record, unshipped).
- Recorded posture (ABA-22 rung b record; nothing ships): both redeemer arms are unshipped REJECT records; source acceptance (record, not a claim) stated in the file header.
- All policy legs unrendered: withdrawals, mint, inputs, outputs, reference inputs, redeemers-map, and script-info projections refuse (probes ABA-08-ctx-inputs.abas, ABA-08-ctx-outputs.abas, ABA-08-ctx-withdrawals.abas); Ctx.Signers, Ctx.ValidityStart and Ctx.ValidityEnd spell (probe ABA-21-validity-end-fence.abas).
- Iteration/recursion gap: every leg walks lists (valueFromCred, checkTransferLogicAndGetProgrammableValue, checkMintLogicAndGetProgrammableValue, processThirdPartyTransfer, enforceNSpendRedeemers, builtinListLengthFast); general iteration refuses (probe ABA-13-foreach.abas) and recursion refuses (probe ABA-20-recursion.abas) while the bounded paid-to+SUM scan spells (probe ABA-13-foreach-ok.abas).
- No fixpoints for the helper library (dropFast/dropR, tokenPairsUnion, currencyPairsUnion, subtractTokens, negateTokens, tokenPairsContain, tokensForCurrencySymbol): recursion refuses (probe ABA-20-recursion.abas) while named FUNCTIONs spell (probe ABA-20-function-ok.abas) but cannot carry the recursive helpers.
- Boolean AND/OR spell (probe ABA-20-or-and.abas); the validateConditions condition ladders (:64-65, and'List :59-62) combine unreadable operands, so the ladders stay unrendered.
- Value predicates spell for minimum-amount checks (probe ABA-20-value-predicate.abas) and integer arithmetic spells (probe ABA-20-arith-mul.abas); the valueUnion/stripAda/assetQtyInValue/valueEqualsDeltaCurrencySymbol/subtractTokens logic needs full value algebra over unreadable operands.
- In-file type declarations and raw-Data unpacking gaps (ABA-07, ABA-20): PDirectorySetNode and ProgrammableLogicGlobalParams decodes from reference-input inline datums unspellable.
- Redeemer payload fields (proof lists, directoryNodeIdx, inputIdxs, outputsStartIdx, lengthInputIdxs) unobservable: only bare SELECT CASE labels sanctioned (ABA-12, ABA-20); CASE labels are the source's own constructor names TransferAct/SeizeAct.
- Script arguments (protocolParamsCS; the base validator's stakeCred) have no parameter construct and no constant-literal spelling (FAM-2, ABA-16, ABA-24); recorded, not relocated — a rewarding endpoint reads no script datum to relocate into.
- No USES module declared: the rewarding endpoint reads no script datum and the source defines no spending datum schema; a stand-in module would fabricate a construct (ABA-03; CU-085/CU-086/CU-087/CU-166 posture).
- mkProgrammableLogicBase (:1037-1058) documented as owed policy in the header, not rendered as a second validator (one-validator-per-artifact convention across all accepted adabasic artifacts).
- Route evidence (lane 99 r27, prebuilt checker): check and compile (default, -O 1) all refuse with [ABAS-E2279] at line 172; no artifact is produced. The earlier "parse check not run" expectation is superseded.

Lane uncertainties for the reviewer: License recorded verbatim as the ask gave it (BSD-3-Clause; the repo's plinth-plutarch-paper-code.cabal line 5 independently declares BSD-3-Clause). Per the ask's caveat: this W7 row is a user-ruling promotion whose corpus license record was empty or copyleft — disclosed here as instructed, not derived by me. Source-fidelity note: isRewardingScriptInfo (:454-455) tests script-info constructor index 2, but the standard Plutus V3 ScriptInfo encoding orders Minting=0, Spending=1, Certifying=2, Rewarding=3 — index 2 would be the certifying envelope — while the repo's own drivers drive the validator with RewardingScript envelopes (test Builder.hs:438, ProgrammableLogicGlobal.hs:361). The artifact preserves the source as written and documents the intent; I did not correct or adjudicate the discrepancy. The parse route (dune exec adabasic -- parse) was NOT run: the ask forbids running parsers/compilers; locked-surface verification is controller-owned (A5/A6 accepted-pending-route).

## karda

- No-export posture: rewarding purpose has no locked combinator (KRD-15(2)); no entry registered; artifact accepts nothing and rejects nothing — net relation neither weaker nor stronger as a policy (KRD-17).
- CONTEXT-VIEWS: withdrawals, mint, referenceInputs, outputs and the redeemers map have no sanctioned TxInfo view (KRD-15(5),(6)); every leg consuming them is recorded, not rendered.
- ScriptInfo inspection (isRewardingScriptInfo, constr tag 2, :453-455) is constructor inspection on a non-TxInfo value — recorded (KRD-15(4)).
- PTransferAct/PSeizeAct redeemer dispatch (:1088-1131) is in-policy constructor dispatch with no carrier (KRD-15(4)); family idiom of separate artifacts per path not applicable since each path's extraction is itself beyond the surface.
- Sorted value algebra — tokenPairsUnion/currencyPairsUnion/valueUnion (:140-232), negateTokens/subtractTokens (:308-374), valueEqualsDeltaCurrencySymbol (:817-875), dropFast/dropR/tailsN/builtinListLengthFast (:71-120) — needs pfix recursion, list walking and cons construction; recorded (CU-162 JOIN class).
- Positional ledger traversals — valueFromCred/valueToCred (:486-556), outputsContainExpectedValueAtCred (:562-644), assetQtyInValue/tokensForCurrencySymbol (:234-306), findReferenceInputByCS (:650-667), checkTransfer/checkMint (:673-811), corresponding-pair check + processThirdPartyTransfer (:881-1011) — need dropFast/phead indexing, value-map reads and pair construction; recorded.
- transferScriptOk scalar disjunction (:722-723): no accepted karda artifact spells scalar | (CU-088/CU-060/CU-115 note); both arms rendered as kernels, the disjunction stays contract.
- enforceNSpendRedeemers (:1017-1031): spend-tag constructor dispatch plus list drop unspellable; recorded.
- inputIdxsLen length gate (:1159): no length intrinsic on this surface (CU-162 INTEGERS note); recorded.
- stakeCred and protocolParamsCS validator parameters relocate to named contract parameters only (no datum module exists on a non-spending path; KRD-19(3)) — instance/trust-model disclosure.
- Kernel operands arrive in already-comparable spellings by parameter (CU-083 device); the source's byteString/credential/quantity comparisons cannot be constructed from wire data here.
- qtysCovered: the &/ reduction's empty-vector behavior is unattested — recorded, not claimed (CU-162 minValueHolds note); the source's sorted-walk early exits and negative-required arms (:397-403) stay contract.
- hasCred's head-then-tail walk (:1044-1057) flattened to flat membership — semantics-equal rendering, disclosed in the kernel comment.
- signedByOwner takes the checked TxInfo — combinator policies and the CU-166 entirelyAfter kernel are the only attested tx-taking lambdas; disclosed for review in the kernel comment.
- Source perror fall-throughs (e.g. valueFromCred :524, corresponding-pair check :934-935) are reject arms inside the recorded traversals with no separate carrier.

Lane uncertainties for the reviewer: License recorded verbatim as the ask gave it (BSD-3-Clause) per the W7 promotion caveat; I did not independently inspect the repo's license file, and I disclose the promotion here for the controller's registry. Purpose 'rewarding' is explicit for mkProgrammableLogicGlobal (isRewardingScriptInfo, ScriptInfo constr tag 2, :453-455) and inferred-from-role for mkProgrammableLogicBase (takes the stake credential, gates on its own withdrawal; the Plinth twin deploys it as the base staking validator, ProgrammableLogicBasePlinth.hs:604-613, DMap.member :611) — high confidence, but the base endpoint's rewarding deployment is architectural inference from the twin, not stated in the pinned file itself. The tx-taking kernel signedByOwner follows the CU-166 entirelyAfter device with its disclosure. The directory already held sibling-lane .abas/.clog files; I wrote only the .karda (interlock I-6). No check runs were possible on the locked surface: per style-guide Verification note the base-commit route rejects the locked fixture, so per A6 the artifact is accepted-pending-route and re-verified at the wave integration gate; I ran no compiler (forbidden by the ask).

## cardalog

- rewarding purpose has no locked head constructor — preserved as a recorded gap, never swapped to spending_script (sweep run this session: 135 campaign .clog artifacts, 203 spending_script( lines, zero rewarding_script/certifying_script/minting_script/proposing_script/voting_script in code positions)
- withdrawals (wdrl) relation unattested — the base validator's entire gate (ProgrammableLogicBase.hs:1040-1058) and the global's proof/invocation checks (:721-723, :786, :1090, :1156) unrendered; no surrogate substituted (CU-083 rule)
- payload-bearing redeemer (TransferAct/SeizeAct proof and index lists, Types/ProgrammableLogicGlobal.hs:70-80) unrendered — redeemer-pattern clause heads unattested (CLG-09/CLG-15); only the constructor tags render as facts
- reference-input relation unattested — protocol-params and directory-node reads (findReferenceInputByCS :650-667; :1080, :1135) unrendered
- positional drop/head indexing over inputs/outputs/reference inputs (dropFast :88-97; :691-692, :771, :1134-1135) has no Horn spelling
- redeemers-map count check (enforceNSpendRedeemers :1017-1031, applied :1158) has no Horn spelling
- asset-level value accounting (valueFromCred/valueToCred :487-556, tokenPairsUnion :141-176, assetQtyInValue :235-276, outputsContainExpectedValueAtCred :562-644) unrendered; pre-lock tx_output/2 is no surrogate
- script-info index check isRewardingScriptInfo (:454-455, applied :1125) unrendered — no script-info vocabulary beyond the spending head
- mint field reads (:1074, :1107-1108, :1144-1145) unrendered — no attested relation
- value-algebra pcond/fold ladders (subtractTokens :328-374, tokenPairsContain :377-407, valueEqualsDeltaCurrencySymbol :818-875) unrendered
- mkProgrammableLogicBase (:1037-1058) not rendered — locked skeleton carries one export per module (CU-083 practice); its sole leg is the withdrawals gap; disclosed in header, not silent
- posture rung (b) reject-all (CLG-17): net acceptance strictly STRONGER than source — empty accept set; artifact must not be deployed in the source's place
- module atom spells the unit slug without its trailing hyphen (not representable in a Prolog atom)
- accepted-pending-route per A6: locked forms uncheckable by today's check route; this lane ran no builds, parsers, or compilers per the work order (controller verifies)

Lane uncertainties for the reviewer: License: the work order supplies BSD-3-Clause and directs verbatim recording with disclosure of the user-ruling promotion (W7 row with empty/copyleft corpus license record); I did not independently verify the corpus license record — the CU-166 sibling of this repo records the same value. Purpose 'rewarding' is pinned by the global validator's own isRewardingScriptInfo gate (:455, :1125) and the pinned suite's rewarding-only contexts (Builder.hs:429-438); the base validator's body is purpose-agnostic in-file (withdrawal scan only) — its staking-side role is protocol context, not an in-file pin. Tag-fact retention follows the CU-052 shape (script's own redeemer type, reachable by pre-lock tx_redeemer_constr/1) rather than CU-166's no-facts shape; a reviewer could prefer either. Entry name global_policy/1, the module spelling with the unit slug's trailing hyphen dropped, and the sweep counts (135 artifacts) are this session's lane choices.

## karda — R1 K1 residual disposition (2026-10-07, lane K1)

- Terminal state: recorded-gap. The artifact stays refused — `KARD-E2832` at
  the module span ("this artifact applies none") — and the refusal is CORRECT
  under the register: the no-export posture records a gap in LIMITATIONS, it
  does not check green (KRD-17; KRD-22's DON'T). No part of the artifact was
  rewritten to force a route pass.
- Sharpened blocking form: TWO rewarding endpoints (the base and global validators) whose decision legs read the tx WITHDRAWALS — no sanctioned withdrawals TxInfo view exists (KRD-23's own DON'T records the withdrawal view as a gap) — with the remaining legs in redeemer dispatch (KRD-15(4)), positional traversals, recursion algebra, and the scalar disjunction; KRD-05 fixes exactly one purpose combinator, so even one endpoint per artifact is the ceiling. The header's 'no locked combinator' wording predates KRD-23 (rewardingValidator, 2026-10-03): the posture is unchanged under the current register because the bodies, not the combinator, are the block.
- Unblocks at: the withdrawals TxInfo view (queued ledger-view extension) + redeemer dispatch + a sanctioned multi-entry form.
- Net acceptance relation: no entry is registered — the artifact deploys nothing on-chain; it accepts nothing and rejects nothing.
- Route evidence: `dune exec karda -- check <artifact>` exits 1 with
  `KARD-E2832 line 1, column 1-line 1, column 1` (re-run 2026-10-07 on branch
  family/k1-res01); artifact bytes unchanged by lane K1. The posture is
  regression-pinned by `test/karda/test_k1_no_export_postures.ml`.

## karda — R4-P2 R4P2K residual disposition (2026-10-13, lane R4P2K)

- Terminal state: recorded-gap; no artifact byte was changed. The artifact stays refused — KARD-E2832 at the module span, 'this artifact applies none' (KRD-17 no-export posture). Blocking form (unchanged): TWO rewarding endpoints (the base and global validators) whose decision legs read the tx WITHDRAWALS — no sanctioned withdrawals TxInfo view exists (KRD-23's own DON'T records the withdrawal view as a gap) — with the remaining legs in redeemer dispatch (KRD-15(4)) and positional access. Unblocks at the withdrawals view plus a sanctioned multi-entry form. R4-P2 parameterization finding: the census parameters stakeCred (credential) and protocolParamsCS (CurrencySymbol) are identity-valued — KRD-12/SUB-PARAM-1 forbid identity values in source AND sidecar (FAM-2 unchanged); the expressible kernels take relocated values as lambda binders, not declared script parameters.
- Route evidence: `dune exec karda -- check <artifact>` exit 1 (KARD-E2832 at the module span (this artifact applies none); re-run 2026-10-13 on branch family/r4p2k-res01). The KRD-29 parameter channel (R4-P1) does not flip this row: see the finding above; the note refresh is the terminal work (goal §0.7; COMMON-LAWS terminal states).

## R4-P3 CC-0238 posture (2026-10-13, lane R4P3)

Class derivation (strict callback-subject mesh, DESIGN-REVIEW.md SS1 method):
this unit's higher-order-callback (CC-0238 sub-shape (b)) bullets are:

  - adabasic #5: no functions/fixpoints construct (ABA-20) for the helper library (dropFast/dropR, tokenPairsUnion, currencyPairsUnion, subtractTokens, negateTokens, tokenPairsContain, tokensForCurrencySymbol).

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

Single-bullet unit: the named blocker is the functions/fixpoints construct
itself — the source's helper library is the blocked form. The unit's other
helper-bearing bullets stay out of the strict mesh with named reasons:
karda (the value-algebra and traversal bullets need pfix recursion, list
walking and cons construction — the CU-162 JOIN/iteration class), pascard
(the performance-scaffolding bullet, tailsN/dropR/dropFast, is a
dropped-subject disclosure riding walks that are themselves unrendered; no
named function-form blocker), cabol (the helper bullets — valueFromCred,
checkTransferLogicAndGetProgrammableValue, processThirdPartyTransfer —
name walk/algebra blockers: exhaustion walks, no list-length intrinsic,
value-delta algebra), cardalog (positional drop/head indexing has no Horn
spelling — the traversal class). The adabasic cell's fail-closed posture
(ABA-22 rung b, both redeemer arms REJECT) is the applied instance of this
posture on this surface.

Unblocking condition: a FUTURE campaign's explicit surface design — a
sanctioned function-typed parameter/combinator form worked across all five
languages. Unreachable in this campaign by law: SUB-PARAM-1 fixes the
parameter channel DATA ONLY, and the goal forbids inventing the interpreter
surface. Until then the terminal state is the recorded re-derivation
posture: concrete first-order instances, per-language spellings above.

## R4RI reference-input census record (2026-10-13, lane R4RI)
The unit's reference-input-access bullets (the goal SS0.4 class;
census: 135 class bullets across 26 units this wave — seed patterns
plus the 13 hand-verified loose-spelling INs, all adjudications in the
lane report):

- cabol #2: - findReferenceInputByCS params locator (650-667) unrendered — first-non-Ada-CS read from a Value map has no construct; params datum fields directoryNodeCS/progLogicCred unavailable; VALUE SPACES relocation rejected as a trust-model change (disclosed)
- pascard #4: - TransferAct legs unrenderable: rewarding-ScriptInfo check (:1125; gap 13/PAS-05); withdrawal scans and cached-transfer-script equality-or-invocation (:1090, :720-735; no withdrawals accessor; gaps 6/7/11); reference-input params resolution and decode (:650-667, :1082-1085; gaps 6/8); non-Ada input aggregation with pubkey-signature/script-invoked staking witnesses (:487-532, :513-523; gaps 10/11/12); mint-proof exact-key/covering discipline with missing/extra-proof errors (:750-811); per-asset output containment (:562-644; gap 12).
- adabasic #3: - All policy legs inexpressible: withdrawals, mint, inputs, outputs, reference inputs, redeemers-map, and script-info projections are unexposed (ABA-08); only Ctx.Signers/Ctx.ValidityStart exist.
- adabasic #8: - In-file type declarations and raw-Data unpacking gaps (ABA-07, ABA-20): PDirectorySetNode and ProgrammableLogicGlobalParams decodes from reference-input inline datums unspellable.
- karda #2: - CONTEXT-VIEWS: withdrawals, mint, referenceInputs, outputs and the redeemers map have no sanctioned TxInfo view (KRD-15(5),(6)); every leg consuming them is recorded, not rendered.
- cardalog #4: - reference-input relation unattested — protocol-params and directory-node reads (findReferenceInputByCS :650-667; :1080, :1135) unrendered
- cardalog #5: - positional drop/head indexing over inputs/outputs/reference inputs (dropFast :88-97; :691-692, :771, :1134-1135) has no Horn spelling

Per-language terminal state of the class in this unit (ship-or-record,
WO-R4C-RI; the class = presence/count/fold over the reference-input set):

- cabol — census form LANDED this wave: presence/count
  `count-tx-reference-inputs` / `count-tx-reference-inputs-at-script`
  join the existing fold (`sum-reference-input-value-of-asset`), reads
  (`read-reference-input-datum-field-{int,bytes,data}`) and the
  token-keyed `SELECT ... REFERENCE-INPUT ... CONTAINING ASSET`
  selection (CBL-44 proposal; value-level tests in
  test/test_call_cps.ml). This artifact keeps its recorded posture and
  its bytes; the reference-input census legs of the bullets above are
  surface-expressible as of this landing, and every other named
  co-blocker stands as recorded.
- karda — census form LANDED this wave: the `reference_inputs`
  checked-view domain (KRD-31 proposal) —
  ``tx[`reference_inputs;`count_at(party)]``,
  ``tx[`reference_inputs;`lovelace_at(party)]``,
  ``tx[`reference_inputs;`asset_at(party;cs;tn)]``, and the party-less
  fold ``tx[`reference_inputs;`asset(cs;tn)]`` (read, never spent).
  Reference-input DATUM reads stay recorded (the datum views are
  outputs-only; unblocking: the datum-view extension over the
  reference side). This artifact keeps its recorded posture and its
  bytes; other named co-blockers stand as recorded.
- pascard — RECORDED: the missing form is a `Context.Tx.`
  reference-inputs guard on the PAS-24 value-predicate idiom (e.g.
  `ReferencesScriptAtLeast(cred, n)`); the teaching fixture hard-codes
  the reference-input side empty (field 1 of
  `Sc_fixture.data_txinfo_stub`, src/kernel/sc_fixture.ml) and the
  shared kernel builder is outside a lane's ACL, so the form cannot be
  value-verified this wave. Unblocking: the fixture parameter
  (substrate item) plus the predicate-family extension.
- adabasic — RECORDED: ABA-08 pins context access to
  `Ctx.Signers`/`Ctx.ValidityStart`; the missing form is an ABA-25-family
  REQUIRE predicate over reference inputs (e.g.
  `REFERENCE_INPUTS_AT_SCRIPT_AT_LEAST(cred, n)`); the same shared
  Sc_fixture unblocking as pascard applies.
- cardalog — RECORDED: the missing form is the reference-input relation
  family on the XR/ML reserved-relation idiom
  (`tx_reference_input(script_hash::out)` semidet +
  `reference_input_count(integer::out)` det) with the
  `?reference_inputs` analyze-fixture threading — a carrier design at
  the ML/XL relation-lane scale. Unblocking: a future relation-family
  lane.
