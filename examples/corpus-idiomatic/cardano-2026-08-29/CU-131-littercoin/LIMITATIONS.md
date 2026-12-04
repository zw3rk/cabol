# LIMITATIONS — CU-131-littercoin

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Datum wire shape (binding gap; corrected in W3 round 1 per review F-1/F-2): the source struct Datum (lcValidator.hl:3-10) is a Helios 0.12.12 struct, which encodes as a BARE LIST [Int, Int] - the repo's own deploy/lc-datum-init.json is {"list":[{"int":2000000},{"int":2}]} (written by src/deploy-val.js:7,24) and the vendored src/helios.js encodes multi-field structs as ListData (Struct._toUplcData 13145-151; StructStatement.toIR isConstr=false 21923-40 with unListData tuple-field getters 21779-806); only enums are Constr (unConstrData member dispatch, 24393-442). The round-1 artifact's TAG 0 Constr-0 declaration was a wrong wire-shape claim (the CU-210 precedent does not transfer - that repo pins no helios version); no locked list-datum spelling exists (LOCK/CBL-09 sanction only TAG n positional datum declarations), so the declaration is kept purely as an unexercised positional comment of the field order (adaAmount, lcAmount) and neither the spent datum nor the continuing-output datum can be decoded (read-output-datum-field-int applies unConstrData to the payload and errors on a list).
- Every leg whose comparand is datum-decoded is recorded in the arm comments, not spelled: both decodes (LCV4/LCV11/LCV22 else arms and the spent-datum reads), the datum deltas and floors (LCV2/LCV6/LCV10/LCV13/LCV14/LCV15), the minted-value equalities (LCV3/LCV8/LCV16), the ratio and withdraw arithmetic (get_ratio 7-9, 126-127), the lovelace==outDat.adaAmount parts of LCV1/LCV7/LCV20, and the merchant lovelace floor (minAda + adaWithdraw). Whole-Value equality additionally has no whole-Value probe (per-asset sums only; the same residual CU-113 recorded).
- Each arm enforces its decode-independent legs, then fails closed keyed to the datum-shape gap (CBL-28(b), REJECT "SPENDING DATUM SHAPE NOT EXPRESSIBLE"): census == 1 (LCV5/LCV12/LCV23 else arms), thread-token continuation (per-asset subset of LCV1/LCV7/LCV20), owner signature (LCV9/LCV21), Burn merchant token total >= 1 (subset of LCV18, implied by every source-accepted transaction).
- Burn merchant payout shape LCV17/LCV18/LCV19 (count>=2 outputs to the redeemer pkh; exact values of its first two outputs) is inexpressible: no pubkey-keyed output census or output index exists (count-tx-outputs-at-address-with-lovelace-at-least compares full Address bytes, underivable from pkhBA on this surface); recorded behind the binding datum-shape gap, which rejects the arm first.
- WS-OWN-HASH is the CBL-30(3) disclosed placeholder (VALUE SPACES) standing in for ctx.get_current_validator_hash; deployment must substitute the 28-byte hash or all arms reject (narrow fail-closed gap). — R4-P2 (2026-10-13): the ctx.get_current_validator_hash stand-in — this placeholder is the script's OWN hash — genuinely identity, not parameterizable: SUB-PARAM-1/CBL-41 forbid the parameter channel standing in for owning-policy identity (identity arrives only from the script context, and the applied instance's hash is knowable only after apply, so no sidecar value can precede it), and the locked surface has no self-hash binding. Named residual: own-identity (FAM-2), unblocking only via a context self-hash role (queued controller decision); the accepted artifact keeps its VALUE SPACES posture as history (goal §0.7; accepted-row artifacts are byte-frozen this wave — no re-expression).
- Burn redeemer tnBA binds at PIC X(32): token names longer than 32 bytes truncate at the bind (recorded bound; the deploy sample uses 3 bytes).
- Source deployment constants LC_DATUM / VAL_*_REDEEMER (167-174) and the trace emission itself are non-policy scaffolding, not translated.
- Net acceptance relation (CBL-28): against the source's real wire the artifact is total reject on all three arms - strictly stronger than the source everywhere; no arm accepts any transaction, source-accepted included, and there are no fail-open corners (the round-1 whole-Value/payload-tag fail-open framing described decode legs that were inexpressible against the list wire and is now gone). Spent-datum-required and unknown-redeemer paths reject; non-spending purposes reject at the TAG 1 boundary.
- WS-OWNER-PKH is declared `PIC X(28) USAGE BYTE-STRING` (compile-examples 2026-10-15): the `USAGE PAYMENT-KEY-HASH` spelling expands the picture to X(56) at parse (Type_expansion), which cannot carry the source const OWNER_PKH 28-byte literal (lcValidator.hl:54-55); BYTE-STRING keeps X(28) — the same spelling as the sibling WS-TT-MPH/WS-LC-MPH/WS-MERCH-MPH constants — the literal bytes and the VALIDATE SIGNATURE consumers unchanged.
- Parse/compile verification not run by this lane (lane law forbids builds/parsers/compilers); only static checks (columns, header tokens, keyword balance, hex-vs-PIC widths) were executed.

Lane uncertainties for the reviewer: resolved in W3 round 1 - the round-1 uncertainty "Helios struct->Constr 0 datum mapping follows accepted CU-210 precedent" was resolved the other way by review F-1: the repo's own deploy/lc-datum-init.json and its vendored Helios 0.12.12 encode the two-field struct as a bare list, and CU-210's unpinned-helios precedent does not transfer. Remaining: WS-OWN-HASH placeholder resolution for spending validators at base 2c2700dc is unverified (CU-040's recorded wording); if unresolved, every arm still rejects (censuses read 0). Redeemer constructor order confirmed by deploy/redeemer-val-{add-ada,mint,burn}.json (constructor 0/1/2) and the vendored-helios enum dispatch. The shipped read-output-datum-field-int reads the FIRST output at the hash; under the census==1 gate it would coincide with the source's .head if a list-datum spelling ships. USAGE BYTE-STRING on WORKING-STORAGE items (vs LINKAGE) is unexercised by LOCK/FC but mirrors the WS PAYMENT-KEY-HASH precedent (CU-210). Parse/compile checks were not run here (lane law: no builds/parsers; controller verifies).


## pascard
- Lane l88 r27 (batch E1, verified centrally):
- RECORDED GAP: Fail-open (addAda/mint/burn arms accept on signature alone); located refusal, no artifact ships
- AddAda honest guard AddAdaLocksThreadTokenAndMintsRewards: single continuing output txOutputs locking the thread token plus ada, donation-rewards rewardsMintVal mint (lcValidator.hl:62-87); no continuing-output/thread-token spelling. [CAP:OUTPUT-SCAN] [CAP:MINT] [CAP:VALUE-SUM]
- Mint honest guard MintPreservesLockedAdaValue: LCV7 locked-value gate with the minted lcMintVal leg LCV8 (lcValidator.hl:106-107); no locked-value spelling. [CAP:OUTPUT-SCAN] [CAP:VALUE-SUM] [CAP:MINT]
- Burn honest guard BurnPaysMerchantAndPreservesValue: merchant merchOutTxs payment legs (lcValidator.hl:125-151); no merchant-payment spelling. [CAP:OUTPUT-SCAN] [CAP:VALUE-SUM]
- Battery refs: CU-131.prefail.json (fail-open proof vs the current compiling form, runner reports CLAIM-NOT-VERIFIED) and CU-131.json (refusal battery, rows [], claim RECORDED-GAP, runner reports CLAIM-VERIFIED).
- Net acceptance relation vs source: the unit accepts nothing (no artifact ships); the recorded cost is liveness only. Review sets the posture (PAS-19).
- `pascard parse` stays exit 0 (route-sweep compatibility); `pascard check` and `pascard compile` (default, -O1) refuse with the located [PASC-EP-E008] unknown-predicate diagnostic and no artifact is written.

- AddAda branch is documented fail-open: bare accept where the source demands the continuing-output gate, locked thread-token+ada value, 2-ada delta floor, and donation-rewards mint (LCV1-3, lcValidator.hl:79-81) — strictly weaker.
- Continuing-output scan (tx.outputs_locked_by length==1 + inline-datum decode, :62-87/:90-115/:118-156) inexpressible (PAS-15(6)/(8)) — dropped on all three branches. [CAP:OUTPUT-SCAN]
- Value equalities at the validator address LCV1/LCV7/LCV20 (:79/:106/:152) dropped — no Value operations (PAS-15(12)) and no arithmetic (PAS-15(11)). [CAP:VALUE-SUM] [CAP:ARITH]
- Minted-value equalities LCV3/LCV8/LCV16 (:81/:107/:148, with lcBurnVal = Value x lcDatumAmt * (-1) at :125) dropped — no minted-value comparison exists on this surface (PAS-11 DON'T). [CAP:MINT] [CAP:VALUE-SUM]
- Datum-delta arithmetic and floors LCV2/LCV6/LCV10/LCV13/LCV14/LCV15 (:80/:105/:109/:145/:146/:147) and the ada/lc ratio get_ratio (:7-9, consumed :126-127) dropped — no arithmetic operators (PAS-15(11)). [CAP:ARITH]
- Burn redeemer payload {pkhBA, tnBA} (:15-18) binds on the surface (PAS-15(3)/PAS-13) — merchant key hash and merchant token name stay unconsumed.
- Merchant legs LCV17/LCV18/LCV19 (:130,149/:150/:151) dropped — no output scan by recipient and no value equality. [CAP:OUTPUT-SCAN] [CAP:VALUE-SUM]
- Constants stay outside the evidenced const-form register (CU-035 precedent): minAda 2,000,000 lovelace (:21-22) and the four 28-byte policy hashes TT_MPH/LC_MPH/REWARDS_MPH/MERCHANT_MPH (:25/:34/:42/:50) with the token-name byte strings.
- Trace labels LCV1-LCV23 dropped (no trace form; a failed require aborts silently).
- LittercoinDatum record declared but unread in policy — it documents the datum wire ABI (field order adaAmount, lcAmount) only; disclosure, not silence.
- Off-chain consts LC_DATUM / VAL_*_REDEEMER (:167-174) are deployment initialization scaffolding, not validator policy — not translated.
- Net acceptance relation (PAS-19): strictly weaker than the source on every branch; no constraint is added anywhere, so no branch is stronger. Review sets the posture.

Lane uncertainties for the reviewer: Program/type names (Littercoin, LittercoinDatum, LittercoinAction) derived from the unit slug per PAS-14 (CU-210 slug-derived precedent); a reviewer may prefer a different PascalCase derivation. The datum record is kept although no branch dereferences it — chosen to preserve the source datum wire ABI; CU-035 dropped its record only because its source never read the datum, so a reviewer could prefer dropping it here too. AddAda's bare accept sits at the PAS-19(b)-vs-(c) boundary: the source leg is not no-op-ish, so it is recorded as a fail-open deviation, not rung-(c) posture; review sets the posture. Parse gate NOT run — the ask forbids running parsers/compilers; the controller verifies.
- Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(owner); 3-arm constr dispatch. Verdict battery pairs-3.json CU-131 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 15 contexts.
## adabasic

- RECORDED GAP (lane 99 r27): ships no artifact; refuses at check and compile (default, -O 1) with [ABAS-E2279] at line 79 of the .abas. Needs source guard per line-1 comment.
- Diagnostic-vs-capability: the [ABAS-E2279] diagnostic is a shape/type refusal on the DIM projection line, not a capability predicate; the gap is exactly-one-continuation-output leg (Ctx.TxOutputs) per the header.
- AddAda leg keeps its REJECT below the check refusal (unreached; source LCV1-LCV5, lcValidator.hl:65-88): needs outputs_locked_by count/head (:62,66), inline output-datum discrimination (:67-84), value_locked_by == thread-token+ada (:79), rewards minted == adaDelta/1000000 (:72,81) — none on locked surface (ABA-08/13/20); the unit ships nothing, so the REJECT deploys no fail-closed posture.
- Mint leg keeps its REJECT below the check refusal (unreached; LCV6-LCV12, :89-116): datum ada unchanged (:105), value continuity (:106), littercoin minted == datum delta (:107), owner signature (:108), 0<delta<outAda (:109) — same surface gaps; the unit ships nothing, so the REJECT deploys no fail-closed posture.
- Burn leg keeps its REJECT below the check refusal (unreached; LCV13-LCV23, :117-160): minAda retention (:145), adaWithdraw == burnedLC x get_ratio (:7-9,126-128,146-147), negative mint (:125,148), merchant outputs count/index/value (:130,149-151), thread-token continuity (:152), owner signature (:153) — same gaps plus redeemer payload (merchPkh/tnBA) unbindable; the unit ships nothing, so the REJECT deploys no fail-closed posture.
- Owner-signature checks (:108,153) expressible only in kind: OWNER_PKH const (:54) has no locked constant-literal spelling (ABA-16/FAM-2); datum relocation would change the trust model (ABA-24(3)); a lone signer REQUIRE amid unverified mint/burn legs would manufacture acceptance — gap recorded, not spelled.
- Hardcoded constants untranslated: TT_MPH (:25), LC_MPH (:34), REWARDS_MPH (:42), MERCHANT_MPH (:50) - no policy/token-identifier literal spelling (ABA-16-const-key.abas, FAM-2); OWNER_PKH spells as a PaymentKeyHash CONST (ABA-20-keyhash-eq.abas) and minAda as an Int literal (ABA-20-let-arith.abas), but their consuming value/mint legs are inexpressible so the identities stay unrepresented.
- get_ratio datum method (:7-9) dropped: user-defined functions unattested (ABA-20); the stand-in schema carries only AdaAmount/LcAmount.
- Burn redeemer payload pkhBA/tnBA (:16-17) unbound: redeemer binding beyond LD-A4's bare REDEEMER selection is unattested; CASE Burn selects the variant name only.
- Boolean AND conjunction of each leg's conditions (:79-81,105-109,145-153) is unattested on the locked surface (ABA-20); moot here because every leg rejects.
- Helios .trace("LCV*") diagnostic labels not reproduced; each REJECT names its leg and the CASE comments cite the LCV ids and source lines.
- CASE ELSE REJECT "unsupported redeemer" is defensive totality (LD-A4); the source ABI admits only AddAda/Mint/Burn.
- Off-chain consts LC_DATUM and VAL_*_REDEEMER (:167-174) untranslated (deployment conveniences with no datum position to relocate into, not on-chain policy).
- Recorded gap: the unit ships no artifact; nothing is accepted, rejected, or fail-closed by it (the source conditionally accepts its three redeemer paths; no path is reachable here).

Lane uncertainties for the reviewer: 1) USES LittercoinDatumV1 is the campaign datum-module stand-in (fixture VestingDatumV1 pattern; CU-017/CU-107 precedent); no schema products resolve at base — resolvability is the controller's verification. 2) DIM of the stand-in flat-record schema assumes LD-A3's general typed-local form; the fixture shows only a flat-record decode. 3) CASE labels carry the source's Helios variant names under bare REDEEMER selection — the only sanctioned binding. 4) PoolState is decoded but unread: no surviving check touches only the input datum (every comparison involves the output datum or tx state); kept per CU-017 precedent so decode failure still rejects. 5) Parse route NOT run — the work order forbids lane builds/parsers; the controller verifies; locked-surface artifacts are expected accepted-pending-route at this base (style guide A5/A6).

## karda

- Redeemer dispatch (AddAda/Mint/Burn, lcValidator.hl:12-19,64) unexpressible: no redeemer reaches the locked policy (KRD-15(4)); arms recorded untranslated in comments — net acceptance strictly stronger (fail-closed, KRD-17(b)).
- Burn redeemer fields pkhBA/tnBA (:16-18) have no carrier; per-spend choices KRD-19(3) datum relocation cannot carry.
- All 23 LCV legs (:79-153) unexpressible — outputs/value traversal, tx.minted views, output inline-datum decode, Value/AssetClass/MintingPolicyHash construction (KRD-15(5)-(6)); body returns 0b and admits nothing.
- Continuation-output shape gate (exactly-one outputs_locked_by + inline-datum switch, :60-67) unexpressible (KRD-15(5)); the Inline-datum decode path has no locked form.
- Identity/byte-array constants TT_MPH, LC_MPH, REWARDS_MPH, MERCHANT_MPH, OWNER_PKH and the three UTF-8 token names (:25-55) have no locked literal spelling (KRD-12, KRD-15(1)); unrepresented, nothing fabricated.
- OWNER_PKH not relocated to the datum (KRD-19(3)): the owner is one fixed protocol actor, and relocation would let output creators choose the authorizing key — instance/trust-model change; recorded gap. — R4-P2 sharpening (2026-10-13, lane R4P2K): the compile-time parameter channel now exists (KRD-29, R4-P1: a `params:` declaration valued from the deployment sidecar; the applied instance is the only deployable artifact; SUB-PARAM-1); this bullet's subjects are identity-valued (policy ids / key hashes / credentials / script hashes) and remain unsanctioned in source AND sidecar (KRD-12; SUB-PARAM-1; FAM-2 unchanged — identity arrives only from the script context). The recorded decision stands as history (goal §0.7); no artifact byte changes.
- get_ratio (:7-9) and the /1000000 scaling (:72): Helios Int division has no locked spelling and no surviving leg; no datum-module record.
- Owner-signature legs LCV9/LCV21 (:108,:153) are shape-expressible (KRD-10 membership) but the key constant is unspellable and the leg is unsound redeemer-blind — omitted.
- minAda/minAdaVal (:21-22) unrepresented: integer literals are allowed but every consumer leg is unexpressible.
- .trace labels LCV1-LCV23 have no trace facility; preserved only as labels in the mapping comments where require messages would carry them.
- LittercoinDatumV1 integer field spellings (adaAmount, lcAmount) owned by the module record — only PubKeyHash/POSIXTime field types are attested on the locked contract.
- Trailing off-chain initializers LC_DATUM, VAL_ADD_ADA_REDEEMER, VAL_MINT_REDEEMER, VAL_BURN_REDEEMER (:167-174) unrepresented — instantiation/test data with no on-chain policy role.
- Syntax route not run (ask forbids parsers/builds, L-4; style guide records the baseline route rejects the locked surface) — A6 accepted-pending-route; controller verifies at the integration gate.

Lane uncertainties for the reviewer: Posture follows the CU-207/CU-210 precedents (Helios spending validators, multi-constructor redeemers, value/output-heavy legs): fail-closed 0b under spendingValidator, net relation strictly stronger. Uncertain whether the installed module set already carries LittercoinDatumV1; I followed the 'resolved from the installed module set' convention with the integer field spelling owned by the module record, since only PubKeyHash/POSIXTime are attested on the locked contract. The named syntax route was not run: the ask forbids parsers/builds and the style guide records the baseline route rejects the locked surface, so A6 accepted-pending-route applies (controller verifies). Sibling .abas/.pascard/.cabol files in the unit directory are other lanes' writes; I neither read nor modified them.

## cardalog

- No locked relation reads outputs locked by a validator hash: the shared precondition (exactly one continuation output, inline-datum decode, source lines 62-121) is the clauseless carrier single_own_inline_output/1.
- No tx mint-field relation (TxInfo field 4): mint equalities LCV3/LCV8/LCV16 ride clauseless carriers.
- No Value arithmetic (+, x(-1), /) on the locked surface: custody/mint/burn/withdrawal equalities ride own_value_custody/1, add_ada_rewards_minted/2, mint_littercoin_minted/3, burn_littercoin_burned/3.
- No outputs-sent-to relation and no list indexing get(0)/get(1): merchant checks LCV17-LCV19 ride the clauseless burn_merchant_paid/3 carrier.
- Redeemer-pattern clause heads are a recorded gap (CLG-15): the Burn payload {pkhBA, tnBA} stays inside burn_merchant_paid/3, disclosed rather than modeled as terms.
- Spent-datum reads are Constr-only and fail on the true wire: datum_constr_tag/2 and datum_field_integer/3 lower to data_constr_tag/data_constr_field, which read a Constr Data value only (src/cardalog/locked_primitive.ml:55 — a non-constructor is a plain goal failure), and the locked surface has no positional list-datum destructure (probed: CAP-DATUM-LIST-FIELD). The source Datum is a bare List [adaAmount, lcAmount], so every datum-dependent leg fails closed; nothing here accepts what the original rejects.
- get_ratio's truncated integer division and the source's lcAmount=0 behavior are preserved as written inside the Burn carrier, not re-derived.
- Net acceptance is strictly stronger than the source (reject-via-carriers, CLG-17 rung b); the three clauses become complete spellings only once value-flow relations exist as route products.
- Tag dispatch over tx_redeemer_constr and datum schema module littercoin_datum_v1 are pending-route; artifact is accepted-pending-route per A6 - no builds, parsers, or compilers were run per the work order (controller verifies).
- Policy hashes are plain string facts (no policy-hash constructor; pkh/1 would mistype them, CU-210 ruling) with no call sites; merchant token name is redeemer-carried, no literal fabricated.

Lane uncertainties for the reviewer: Helios enum tag order (AddAda=0, Mint=1, Burn=2) rests on the campaign's recorded compiler finding (CU-210 header: @helios-lang/compiler 0.17.0-74 EnumStatement.js findEnumMember) plus this repo's own @hyperionbt/helios 0.12.12 lockfile read this session; I did not execute the compiler, and the work order forbids executing corpus code. Helios Bool::trace print-only semantics and truncated integer division likewise cite CU-210's findings, not a fresh run. Whether clauseless-carrier declarations and the datum-module import pass today's pre-lock check route is untested by design: locked-form artifacts are accepted-pending-route (A6) and the controller owns route verification.


## R4-P3 CC-0238 posture (2026-10-13, lane R4P3)

Class derivation (strict callback-subject mesh, DESIGN-REVIEW.md SS1 method):
this unit's higher-order-callback (CC-0238 sub-shape (b)) bullets are:

  - adabasic #6: get_ratio datum method dropped: user-defined functions unattested (ABA-20).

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

Single-bullet unit; the pascard/karda cells' get_ratio bullets block on arithmetic (PAS-15(11)) and division spelling — their own classes.

Unblocking condition: a FUTURE campaign's explicit surface design — a
sanctioned function-typed parameter/combinator form worked across all five
languages. Unreachable in this campaign by law: SUB-PARAM-1 fixes the
parameter channel DATA ONLY, and the goal forbids inventing the interpreter
surface. Until then the terminal state is the recorded re-derivation
posture: concrete first-order instances, per-language spellings above.

## r31 (lane 94 r31, B5)
- Class: RECORDED-GAP (reject-all) stands, gapdemo PASS rows=5.
- Re-verified on the locked compiler (agent-verify-w1w3 8-row table): value-flow/output-shape/value-math unspellable; merchant key in redeemer payload; no output index.

## r32 (lane 94, review r31 B1 sweep)
- Gapdemo wire fix: the fed datum is now List [adaAmount, lcAmount], the true
  Helios 0.12.x multi-field struct encoding (lley154/littercoin pins
  @hyperionbt/helios 0.12.12; 2022/11/25 changelog). The r31 Constr-0
  declaration and fed rows were the same B1 class as CU-208/CU-204.
  REJECT-ALL preserved (5 rows, disclosed=3).
- Lane 90 r31 (ADDENDUM 13(3) corpus ledger): RECORDED GAP. The AddAda/Mint/Burn continuation-output, value and mint legs (lcValidator.hl:57-160). Value-proven by r31
  battery CU-131-littercoin.prefail (the pre-gap artifact REJECTS the source-accept-shaped accept-owner-burn
  row, CLAIM-NOT-VERIFIED at default and -O1, pinned pluc). Output/value/mint traversal and inline-datum decode cannot be restored on
  the locked surface, so the artifact now refuses: the honest guard LittercoinTransitionHolds[tx;datum]
  spells the source check with an inexpressible operand, and `karda check` / `karda compile`
  refuse with the located KARD-E2905 diagnostic (converted examples/corpus-idiomatic/cardano-2026-08-29/CU-131-littercoin/CU-131-littercoin.karda line 163); no artifact
  ships. Battery CU-131-littercoin.json re-verifies the refusal (CLAIM-VERIFIED). The PARTIAL
  rejection-subset reading of this unit is superseded.
