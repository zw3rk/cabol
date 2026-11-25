# LIMITATIONS — CU-010-cardano-foundation-template-constant-pro

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Minting endpoint (AmmValidator.scala:66-86, LP-delta leg 81-85) dropped: one ScriptInfo constructor per locked LINKAGE (LD-C3); spending chosen as strongest policy (CBL-29); every minting invocation rejects at the boundary decode.
- System consequence: no LP token can be minted/burned under this artifact alone, so Deposit/Redeem flows cannot complete in any valid tx; only Swap stays live (banner, net relation).
- Initial-mint leg (136, Scalus isqrt, vendored Math.scala:142-148) inexpressible (no sqrt intrinsic; CBL-25): lpSupply==0 deposits fail closed — stronger than source there (CBL-28(b)).
- AmmParams (t0/t1 policy+name, feeN, feeD) -> six disclosed placeholders (CBL-30(3)); datum relocation rejected (would change the fixed 3-field datum policy); deployment must fill all six. — R4-P2 (2026-10-13): the compile-time parameter channel now exists (CBL-41 SCRIPT-PARAMETERS SECTION, R4-P1; values from the `cabol compile --params` deployment sidecar, SUB-PARAM-1) and is the sanctioned spelling for this deployment-configuration placeholder — a sidecar value configures what the policy checks, never what the script IS — the six as declared leading Data binders with sidecar values (exactly the policy-change-refusal case the channel is reserved for: datum relocation was rejected as policy-changing); the accepted artifact keeps its placeholder posture as history (goal §0.7; accepted-row artifacts are byte-frozen this wave — no re-expression).
- Own pool script hash unnameable on the spending subject -> WS-POOL-HASH deployment placeholder (CU-020 idiom); unresolved, all invocations reject (fail closed).
- Probes match script payment credential, not the full pool address (57-63): staking-credential corner accepts where source excludes (fail-open; CU-113 disclosure).
- Continuation-datum arity beyond the three read fields not re-asserted by field-index probes; a 4-field Constr 0 datum passes where the source's AmmDatum decode rejects.
- Whole-record datum equality (151/175/207) replaced by exhaustive field-by-field comparison (CBL-25); exact modulo the arity corner.
- WS-FEE-DEN==0 guard added in the swap arm (fail-closed): source fails such swaps by 0/0 evaluation error or the invariant; strictly stronger only in the degenerate zero-reserve corner.
- BigInt -> PIC S9(18) COMP-5: intermediate products surface-bounded vs unbounded source arithmetic (CBL-22 convention).
- Zero-reserve division legs (139-140) rely on evaluation-error parity with the source (both error); no separate guard.
- Parse/compile not run (lane law): textual self-checks only (12 header tokens in order, col-7 comments, col-8 levels, col-12 sentences, IF 27/END-IF 27, EVALUATE 1/1, CONTRACT-ID/END match, no tabs, <=80 cols except the sha256 banner line as in CU-020/CU-113).

Lane uncertainties for the reviewer: Qualified references (R0 OF POOL-DATUM) inside COMPUTE arithmetic are grammar-legal (GRAMMAR section 6: operand ::= identifier [qualified-reference]) but no accepted prior artifact computes on qualified operands (CU-012 used them only in conditions) — flagged for the senior review. Swap's Boolean binds as an opaque Data leaf (CU-012 opaque-leaf precedent) then data-constr-tag. Probe semantics (read-output-datum-field-int = first script-credential output at the hash, inline-datum assert) read from src/cps/transform.ml:3273-3297 at the working tree, not re-derived at base pin 2c2700dcc (git commands forbidden by the ask); every spelling used is also cited by accepted W2/W3 artifacts pinned at the same base. Textual style checks ran; parse/compile did not (lane law; A6 locked forms are expected to fail the pre-lock route).

## pascard
- Lane l88 r27 (batch B2, verified centrally):
- RECORDED GAP: Fail-open (guard-free arms accept invariant-violating swaps/redeems/deposits); located refusal, no artifact ships
- Deposit arm honest guard DepositKeepsRatioAndBindsReserves: positive amounts, ratio, LP math, datum update, reserve binding (AmmValidator.scala:113-152).
- Redeem arm honest guard RedeemBindsReservesToPoolOutput; Swap arm honest guard SwapKeepsInvariantAndBindsReserves (AmmValidator.scala:154-208).
- Source redeemer payloads (amounts/indices) bind via constr (CU-022 precedent); the amount/index operands stay unread because every use is arithmetic over datum/payloads (sqrt/min/div) with the handler legs dropped [CAP:ARITH].
- Battery refs: CU-010.prefail.json (fail-open/vacuous proof vs the current compiling form, runner reports CLAIM-NOT-VERIFIED) and CU-010.json (refusal battery, rows [], claim RECORDED-GAP, runner reports CLAIM-VERIFIED).

- Minting endpoint dropped (:66-86): one-artifact law (I-6, PAS-01); its LP-delta==minted-quantity check is inexpressible (input scan by script credential, mint/value lookups - PAS-15(6)/(12), PAS-11). [CAP:INPUT-ENUM] [CAP:MINT] [CAP:VALUE-SUM]
- All three spending branches bare accept: every policy leg is arithmetic over datum/payloads (sqrt/min/div at :133-144, :164-175, :191-207) - no + - * div on this surface, only >= evidenced (PAS-15(11)). [CAP:ARITH]
- Redeemer payloads (x0,x1)/lp/(t0In,amountIn,minAmountOut) dropped — the constructor-payload binding form ships (CU-022 precedent); slippage (:203) and positivity (:133,:164,:191) checks go with them, every one arithmetic below the expressive subset [CAP:ARITH] (PAS-13, PAS-15(3), PAS-15(11)).
- findPoolOutput unique-continuing-output lookup (:57-63) and datum-transition equalities (:151,:175,:207) unmapped - no output scan or partial lookup (PAS-15(6)/(8)). [CAP:OUTPUT-SCAN]
- Reserve binding quantityOf(t0)==r0 / quantityOf(t1)==r1 (:116-123) unmapped - no Value operations (PAS-15(12)); the source's own anti-drain guard (:113-115) is unrendered. [CAP:VALUE-SUM]
- AmmParams(t0,t1,feeNumerator,feeDenominator) (:14-20) unconsumed — the validator-parameter form ships (declaration plus datum relocation carry parameters, CU-148 precedent); neither parameter feeds an expressible guard, so the artifact carries them nowhere and fabricates no placeholder (PAS-21(3)).
- Net acceptance relation vs the source spending validator: weaker - accepts every source-valid Deposit/Redeem/Swap and every source-invalid one (forged datums, ratio/slippage/invariant violations, reserve drains); documented fail-open, PAS-19(c) CU-084 precedent.
- AmmDatum record is ABI-only: acceptance stays datum-independent beyond the redeemer label (every branch accepts regardless of field values).
- Source error strings ReserveT0Mismatch/ReserveT1Mismatch (:210-211) dropped - no reject channel (PAS-07).
- Parse gate 'dune exec pascard -- parse' NOT run by this lane (ask forbids parsers/compilers here); controller verifies.

Lane uncertainties for the reviewer: Render-leg choice: the spending leg over the minting leg, grounded in the source's own line 45; a reviewer could prefer the minting leg (it would render as a purpose-minting bare accept, the CU-104 shape). Sibling-language artifacts (.abas/.clog/.karda) already exist in the unit directory; I did not read them - cross-language consistency is the controller's reconciliation. Parse gate not run: the ask forbids this lane from running parsers/compilers, so today's-route parseability is asserted from form-match with accepted CU-005/CU-006 shell-1 artifacts, not executed. Purpose field uses the compound 'spending/minting' (CU-020/CU-037/CU-061 precedent); CU-006 used bare 'spending' for the same dual-purpose source shape - minor precedent divergence.
- Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: zero kept (accept-all); 3-arm constr dispatch. Verdict battery pairs-3.json CU-010 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 13 contexts.
## adabasic

- Minting endpoint (AmmValidator.scala:66-86) unrendered - only SPENDING CONTEXT is sanctioned (ABA-20); the LP-delta mint policy is a capability gap.
- All three spending legs fail closed (REJECT): redeemer payload binding beyond constructor selection is unattested (ABA-20), so x0/x1, lp, t0In/amountIn/minAmountOut are unreadable.
- Continuation pool output discovery (:57-63, :77, :101) and its inline-datum re-read (:51-54) unexpressible - no output access or iteration (ABA-13/ABA-20).
- Reserve-binding epilogue quantityOf(t0/t1) === r0/r1 (:116-123) unexpressible - no value quantity lookup on this surface.
- Handler arithmetic (multiplication, division, min, sqrt) and datum-field equality (:126-208) unexpressible on the locked surface.
- AmmParams (t0/t1/feeNumerator/feeDenominator) not relocated into the datum - CU-113 posture over the ABA-24(3) default, disclosed in comments (instance/trust-model change avoided; no leg could consume the fields).
- USES AmmDatumV1 is a campaign datum-module stand-in (fixture VestingDatumV1 pattern); no schema product resolves at base 2c2700dcc.
- Net acceptance relation: artifact accepts nothing while the source accepts well-formed Deposit/Redeem/Swap spends and delta-matching mints - strictly stronger (fail-closed, ABA-22 rung b); must not be deployed in the source's place.
- Parse route not run by this lane (lane law); verification is controller-owned (accepted-pending-route posture, A5/A6).

Lane uncertainties for the reviewer: Parse route NOT run by this lane (lane law forbids parsers/builds; controller verifies) - artifact is accepted-pending-route pending `dune exec adabasic -- parse`. Validator named AmmPool (LD-A3: name has no ABI effect); CASE labels Deposit/Redeem/Swap taken verbatim from the source variants. AmmParams relocation: chose the CU-113 no-relocation posture over the ABA-24(3) default - relocation would gain nothing since every consuming leg already fails closed and would distort the datum shape; flagged for the reviewer. Datum stand-in name AmmDatumV1 follows the CU-006/CU-017 convention; sibling-language naming reconciliation is controller-owned. Checks I ran: shasum -a 256 on the source (exact match), on the locked fixture (matches 964b...9d9), plus static checks on the artifact (header token order, line lengths, tabs/trailing-WS/foreign comment forms, 4-space indentation, structural inventory, single-file directory).

## karda

- AmmRedeemer (Deposit/Redeem/Swap) dispatch inexpressible: locked spendingValidator passes no redeemer to the policy (KRD-15(4),(6)); policy is redeemer-blind.
- Deposit legs (x0,x1 positive; sqrt(x0*x1) initial LP; ratio x0*r1=x1*r0; min(lp0,lp1); datum transition, :126-152) consume redeemer values - kept as contract, no code.
- Redeem legs (0<lp<=lpSupply; out0=lp*r0/lpSupply; out1=lp*r1/lpSupply; datum transition, :154-176) - kept as contract.
- Swap legs (fee fraction, output formula, minAmountOut slippage floor, k-invariant newR0*newR1>=r0*r1, datum transition, :178-208) - kept as contract.
- Continuation-output lookup and inline-datum read (findPoolOutput/readPoolDatum, :51-63,:101-102) need tx-outputs traversal and output-datum access - no sanctioned view (KRD-15(5)).
- Reserve binding (quantityOf(t0)===newDatum.r0, quantityOf(t1)===newDatum.r1, :116-123) needs per-output value lookup by policyId+tokenName - no sanctioned view (KRD-15(5)).
- Minting endpoint: a minting combinator is sanctioned in the locked extension list (KRD-27, R3-MK lane merged 2026-10-08; KRD-15(2) minting half retired); no entry stated or exported (recorded gap stands); LP-delta=lpSupply-transition and policyId=own-scriptHash kept as contract (CU-084/CU-201/CU-104 disposition) — re-derivation against the landed boundary is open, not pursued in this lane.
- Mint endpoint's supporting views (input scan by ScriptCredential==policyId, mint value keyed by own policyId, :68-84) are unsanctioned traversals (KRD-15(5),(6)).
- AmmParams (t0,t1,feeNumerator,feeDenominator) not relocated into the datum module: relocation would reshape AmmDatum away from the source shape, consumers are inexpressible, and no placeholder identity literals exist (KRD-12) - recorded gap, not left an unresolved symbol (KRD-19(3) deviation, CU-006 rationale). — R4-P2 sharpening (2026-10-13, lane R4P2K): the compile-time parameter channel now exists (KRD-29, R4-P1: a `params:` declaration valued from the deployment sidecar; the applied instance is the only deployable artifact; SUB-PARAM-1); the parameter record is MIXED — feeNumerator/feeDenominator are integer/time-valued and exactly the class the channel now carries, while the traded pair t0/t1 are (PolicyId, TokenName) (banner, CU-010-cardano-foundation-template-constant-pro.karda:75-78): non-integer Data and identity-blocked (KRD-12/SUB-PARAM-1 unsanctioned in source AND sidecar; FAM-2) — so the gap this bullet records is served for future artifacts in its fee-fraction half only. The recorded decision stands as history (goal §0.7); no artifact byte changes. — CORRECTED at review (2026-10-13, R4P2K fix round): the original sharpening clause called the whole record "integer/time-valued — exactly the class the channel now carries"; the artifact's own banner types t0/t1 as (PolicyId, TokenName), so the correct class is MIXED — served half (feeNumerator/feeDenominator), identity-blocked half (t0/t1). The clause above is the corrected text; the misclassification is named here, kept as history.
- AmmDatumV1 module owns arbitrary-precision-integer field spellings (r0,r1,lpSupply); only PubKeyHash/POSIXTime field spellings are attested on the locked contract - module-convention gap.
- Net acceptance relation: strictly stronger - the artifact rejects every spend (accepts nothing the source accepts on the spending endpoint) and nothing is deployed or accepted for the minting endpoint.
- Syntax check not run (lane law: no builds/parsers; controller verifies) - locked forms accepted-pending-route per A6, to be re-verified at the wave integration gate.

Lane uncertainties for the reviewer: purpose header spelled spending/minting following CU-006 (same dual-purpose template family); a controller-preferred dual token is a one-line header edit. AmmParams disposition follows CU-006's recorded-gap rationale rather than the KRD-19(3) relocation default because relocation would reshape AmmDatum away from the source shape and all parameter consumers sit in inexpressible legs - reviewer may adjudicate. AmmDatumV1 integer field spellings are module-owned per the adjudicated CU-011/CU-019/CU-144 module convention; the exact PlutusV3 integer type name is not attested in any source I read. No syntax route was run: lane law forbids builds/parsers (controller verifies); the style guide's Verification note records the base-commit route rejects the locked surface, so locked forms stand accepted-pending-route per A6 until the wave gate. Sibling .abas/.clog/.pascard files appeared in the unit directory from concurrent lanes; untouched.

## cardalog

- Whole-policy reject-all posture (CLG-17 rung (b), CU-104/CU-113 precedent): every policy leg of both endpoints is inexpressible, so amm_pool/1 has no clause; net acceptance strictly stronger than source.
- Mint endpoint untranslatable: no minting-purpose head constructor (would-be minting_script/1) attested on the locked surface; purpose recorded, never swapped (AmmValidator.scala:66-86).
- Tx mint-field read (tx.mint.tokens(policyId) LP-delta sum, source lines 82-84) unexposed — no locked relation reads mints.
- Inputs enumeration and script-credential pool-input scan (source lines 68-73) and findOwnInputOrFail (line 97) gapped — no attested relation reads tx inputs.
- Outputs enumeration with address filter and exactly-one uniqueness (findPoolOutput, source lines 57-63, 77, 101) gapped — no locked outputs relation.
- Continuation output inline-datum read (readPoolDatum on outputs, source lines 78, 102) gapped — the head just(...) covers only the spent input's datum.
- Reserve bindings quantityOf(t0/t1) === r0/r1 (source lines 116-123) gapped — no value algebra on the surface.
- Handler arithmetic (sqrt/min/mul/div/add/sub, source lines 136-141, 167-168, 193-201) and the computed-term invariant/slippage comparisons (lines 203-204) gapped — only ground comparisons attested; the expectedDatum equalities are consequently inexpressible.
- Redeemer payload access (Deposit(x0,x1)/Redeem(lp)/Swap(t0In,amountIn,minAmountOut), source lines 36-39) gapped — payload-bearing redeemer clause heads unattested (CLG-15); the pre-lock tag idiom binds no payloads.
- Datum-shape-only spending shell clause refused (it would accept the valid-looking-datum pool drainage the source's own lines 113-115 call out and lines 116-123 prevent) — disclosed posture choice per CLG-17, not a silent simplification.
- No datum module imported despite the source's declared AmmDatum (source lines 22-27) — no clause reads it; deviation from the CLG-02 datum-module convention disclosed in the header.
- AmmParams parameters (t0, t1, feeNumerator, feeDenominator) have no call site (all consuming legs gapped) — deployment-fixed, no hex literal fabricated (CLG-19.3).
- Artifact is accepted-pending-route per A6 — no check/compile route was run by this lane (forbidden by the ask); the controller owns route verification.

Lane uncertainties for the reviewer: Constr tag numbering for the Scalus enum is assumed to follow declaration order (Deposit=0, Redeem=1, Swap=2), but no tag machinery is written, so nothing in the artifact hinges on it. The locked surface's just(...) datum-option is treated as the only analogue of Scalus OutputDatum.OutputDatum inline-only reads; the mapping is recorded, not exercised, since no clause exists. Whether a future locked surface exposing payload-bearing redeemers plus integer arithmetic would make the spending handlers expressible is a capability question I could not test: per the ask I ran no builds, parsers, or compiler routes — the controller verifies; the artifact is declared accepted-pending-route per A6 on the style guide's recorded baseline (HARNESS.md 2026-09-22), not on a fresh route run.
