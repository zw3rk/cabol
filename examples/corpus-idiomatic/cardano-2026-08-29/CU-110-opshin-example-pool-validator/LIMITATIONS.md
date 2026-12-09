# LIMITATIONS — CU-110-opshin-example-pool-validator

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Wave 3e-1 (FAITHFUL, ADDENDUM 16): the retired placeholder form is replaced by the whole pool validator (pool_validator.py:60-130) on the original wire shape: the datum is the bare Data list [token_a, token_b, pool_nft, lp_token, minted_lp_tokens, swap_fee] (the opshin Tuple annotation, 68-71) with AssetClass Constr 0 [symbol, name] (6-10), the redeemer a bare integer Swap 0 | DepositLiquidity 1 | WithdrawLiquidity 2 (13-15). No validator parameters, no sidecar: the pool NFT, token classes and LP policy travel in the datum.
- The own input is found by the spending out-ref (own_spent_utxo, 62-65; non-spending purposes reject at the tagged LINKAGE boundary, SPENDING-INFO TAG 1) and its datum is resolved from the input itself, inline or by hash through the transaction datum map (resolve_datum_unsafe, 68-70; no datum or an unresolvable hash rejects). The script-info datum is never read. The list and AssetClass elements are read positionally, as the opshin tuple unpack and attribute reads do (no length or constructor check is added).
- Value reads (17-19): quantity_of_asset is the strict double subscript (an absent policy or name rejects, first matching entry). find_own_output (51-56) scans outputs in order and stops at the first with pool NFT quantity 1 (a quantity-0 output is scanned past, outputs after the match are never read, an earlier output lacking the NFT policy or name rejects). quantity_of for the minted LP tokens (22-26, 74) is lenient (0 when absent, first match). Checks: own input holds exactly one pool NFT (98), own output has an inline datum (82-88) and no reference script (99-100), token_a/token_b/pool_nft/lp_token/swap_fee carry over (101-105); Deposit/Withdraw (107-118) need minted_lp + new == out_minted, new > 0 resp. < 0 and out_minted^2 <= out_a * out_b; Swap (119-128) needs minted_lp unchanged, no LP mint and check_swap (30-48, get_diff 29-34, fee_den 1000); any other redeemer rejects (129-130). Integers are unbounded `USAGE INTEGER`.
- Disclosed readings: the datum list length beyond six elements is not checked (opshin unpack semantics not re-derived); error strings are not carried. Net acceptance relation: FAITHFUL on the shapes the battery exercises. The 55-row battery (16 accepts, 39 rejects, approved pluc, default and -O1) matches the original verdict on every row; verdicts are hand-derived from the cited source lines (source-derived oracle).

## pascard

- Lane w3d3 (FAITHFUL, Wave 3d-3, 2026-12-08): the retired refusal is replaced by the pool validator itself, all three redeemer arms (pool_validator.py:59-130). Wire shape: the datum Tuple is the bare six-item list [token_a, token_b, pool_nft, lp_token, minted_lp_tokens, swap_fee] (one wire-shape assumption: an OpShin Tuple is carried as a Plutus list) with AssetClass = Constr 0 [symbol, name]; the redeemer is a data Integer, Swap 0 / Deposit 1 / Withdraw 2. The own output is the FIRST output whose pool-NFT quantity is exactly 1, and quantity_of_asset is value[symbol][name] so an earlier output lacking the NFT policy or name is a KeyError while later outputs are never scanned (rows rej-earlier-output-lacks-nft-policy, acc-later-output-without-nft-not-scanned, rej-two-nft-outputs-first-bad); the own output needs an inline datum, no reference script and unchanged token_a, token_b, pool_nft, lp_token and swap_fee (rows rej-output-datum-hash, rej-output-reference-script, rej-output-datum-lp-token-changed); Deposit and Withdraw check minted_lp + new_minted_lp == out minted_lp, the sign of new_minted_lp and out_minted^2 <= out_a * out_b (rows acc-deposit-honest, rej-deposit-over-minting, acc-withdraw-honest, rej-withdraw-over-withdrawing, rej-deposit-mint-under-foreign-policy); Swap needs minted_lp unchanged, no LP mint and check_swap with fee_den 1000 (rows acc-swap-honest, rej-swap-b-too-high, acc-swap-fee-zero-boundary, rej-swap-with-lp-mint). 50-row r37 value battery (15 accepts, 35 rejects; pinned pluc, default and -O1; r37-batteries/CU-110.json), each verdict also cross-checked against an independent Python transcription of the source. Disclosed out-of-battery corners: the Tuple-as-list wire assumption above; AssetClass and the datum lists decode with exactly their declared arity and no row asserts over-long shapes; the V3 artifact reads the datum from the Spending ScriptInfo where the V2 source resolves it with resolve_datum_unsafe.
- Datum encoding (wire shape, no narrowing): every battery row carries the spent datum in the original wire shape, the bare six-item list [token_a, token_b, pool_nft, lp_token, minted_lp_tokens, swap_fee], because an OpShin Tuple is a Plutus list and not a constructor; the six-item shape is the full original type: input_datum: Tuple[AssetClass, AssetClass, AssetClass, PolicyId, int, int] (pool_validator.py:68-71). The Constr 0 two-field AssetClass (pool_validator.py:6-10) is the element type of three of the six items, not the datum, so its field count does not bound the datum rows.
- (retired form, superseded w3d3) Lane l88 r27 (batch C6, verified centrally):
- (retired form, superseded w3d3) RECORDED GAP (lane 88 r27, C6): the unit ships no artifact. fail-open bare accepts: the corpus body accepts on all three arms with no checks -- every source-rejected pool operation passes (own-output, datum-equality, math and mint-tally legs, pool_validator.py:98-128); the unit refuses instead of shipping the divergent corpus form.
- (retired form, superseded w3d3) find_own_output pool-NFT scan (:51-56) and quantity_of_asset reads (:18-27,76-80) inexpressible -- no output enumeration or Value algebra (PAS-15(6)/(12)) [CAP:OUTPUT-SCAN] [CAP:VALUE-SUM].
- (retired form, superseded w3d3) continuing-datum reconstruction and field-equality tally (:82-106) inexpressible -- no output-datum read, no record equality (PAS-15(8)) [CAP:DATUM-NESTED].
- (retired form, superseded w3d3) per-arm math (minted-tally equalities :108-117, check_swap fee pricing :39-49,119-128) inexpressible -- fractions and arithmetic (PAS-15(11)). [CAP:ARITH]
- (retired form, superseded w3d3) no-output-script / reference-script legs (:99-100) inexpressible -- no reference-script inspection [CAP:REF-INPUT].
- (retired form, superseded w3d3) redeemer ABI deviation: source redeemer is a data Integer (0/1/2); the corpus enum binds Constr 0/1/2 -- a source-ABI Integer redeemer does not decode into the declared enum.
- (retired form, superseded w3d3) Honest guard: require(PoolContinuityPreserved(ctx.TxInfo, ctx.Redeemer)) in all three arms spells the source's continuing-output plus datum-preservation core (:71,82-96); the redeemer stands in as a shape placeholder and no key is fabricated (PAS-21(3)).
- (retired form, superseded w3d3) check reports the first arm gate (127:15); all three arms trip the same way.
- (retired form, superseded w3d3) parse stays exit 0 (route-sweep compatibility); no artifact is written by check or compile.
- (retired form, superseded w3d3) Net acceptance relation vs source: the unit accepts nothing (no artifact ships); the recorded cost is the unit's liveness (the source-accepted paths unreachable on the refused form). Review sets the posture (PAS-19).

- (retired form, superseded w3d3) Own-input pool-NFT quantity == 1 (:98) dropped: no own-input Value access or quantity lookup (PAS-15(12),(11)) - fail-open [CAP:VALUE-SUM] [CAP:INPUT-ENUM]
- (retired form, superseded w3d3) find_own_output output scan (:51-56,:73) dropped: loops/functions/partial lookups (PAS-15(6)/(7)/(8)) - fail-open
- (retired form, superseded w3d3) All own-output readings die with the scan: in/out reserve amounts (:76-80), NoScriptHash check (:99-100), inline-datum requirement + 6-field destructuring (:82-96) - fail-open
- (retired form, superseded w3d3) tx.mint LP-quantity read (:74) dropped: no mint accessor; MintsExactlyOne/AuthoritySpent would fabricate conditions the source never states (PAS-11; CU-104/CU-113 precedent) - fail-open
- (retired form, superseded w3d3) Datum-continuity equalities token_a/b, pool_nft, lp_token, swap_fee (:101-105) dropped: need output-datum access plus an equality operator (PAS-15(11)) - fail-open
- (retired form, superseded w3d3) Deposit/Withdraw accumulator continuity and new_minted_lp > 0 / < 0 (:107-118) dropped: mint read + arithmetic - fail-open
- (retired form, superseded w3d3) Invariant out_minted_lp_tokens^2 <= out_a_amount * out_b_amount (:110-118) dropped: multiplication unexercised (PAS-15(11)) - fail-open
- (retired form, superseded w3d3) check_swap fee invariant with clamped get_diff (:29-48,:119-128) dropped: +,-,*,if/else (PAS-15(5),(11)); const fee_den=1000 (:36) not declared - it feeds only inexpressible arithmetic [CAP:ARITH]
- (retired form, superseded w3d3) Datum ABI uncarried: datum record stays undeclared (AssetClass/PolicyId/TokenName field types unevidenced, PAS-15(10); CU-016 convention); the source's resolve_datum_unsafe + 6-field destructure datum boundary also drops.
- (retired form, superseded w3d3) Redeemer ABI deviation: source data Integer -> declared Constr enum; source-ABI int redeemers do not decode; order preserved per PAS-18
- (retired form, superseded w3d3) Assert message strings ("Invalid purpose", "Missing own output", etc.) dropped: no reject channel (PAS-07/PAS-15(4))
- (retired form, superseded w3d3) Net acceptance relation vs source: weaker - every branch bare accept, documented fail-open (PAS-19(c)); sibling LP mint policy is CC-0104, not this artifact

(retired form, superseded w3d3) Lane uncertainties for the reviewer: Three items await the senior review: (1) the redeemer Integer->Constr wire-shape deviation - fail direction set by review per the CU-107 wording; (2) posture PAS-19(c) bare-accept-in-every-branch - I chose it on the CU-084/CU-104/CU-016 precedents since no rung-(b) guard is expressible, but PAS-19 says review sets the posture when the whole policy is inexpressible; (3) I declined a coarsened 6-field datum record (e.g. PolicyId spelled PaymentKeyHash) because no field is consumed by any expressible guard and TokenName has no plausible evidenced type - a reviewer could prefer the record for its arity boundary check despite the nominal coarsenings. Parse gate not run: the ask forbids running parsers; controller verifies.
- (retired form, superseded w3d3) Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: zero kept (accept-all); 3-arm constr dispatch. Verdict battery pairs-3.json CU-110 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 12 contexts.

## adabasic

- Wave 3d-3 re-expression (ADDENDUM 13(3)): the unit is open-world Structured BASIC (`VALIDATOR Pool SPENDING CONTEXT Ctx`) compiled through the shared `Cardano_ir` lowering; the retired v0.1.0 closed-world spelling and its recorded refusal are replaced. Result: FAITHFUL, 55 battery rows (16 accept/accept, 39 reject/reject, 0 disclosed; approved pluc, default and -O1 agree).
- Datum and redeemer: the datum Tuple[AssetClass, AssetClass, AssetClass, PolicyId, int, int] (pool_validator.py:68-71) is an OpShin Tuple carried as a bare Plutus list, read with `UN_LIST_DATA` and an indexed `Field` helper (the list must hold exactly six items); `AssetClass` is `TYPE AssetClass CONSTR 0` (:6-10); the redeemer is `DIM Act AS Integer = Ctx.Redeemer` (Swap 0, Deposit 1, Withdraw 2, :13-15) and any other integer is the Invalid redeemer assert (:129-130). As the source (:63-70, resolve_datum_unsafe) the datum comes from the own INPUT, found by output reference (own_spent_utxo, :63): an inline datum, or a datum hash resolved through `TX_DATUM_BY_HASH` (an unresolved hash or a datum-less input rejects).
- Own output (pool_validator.py:51-56): the first output whose pool-NFT quantity is exactly 1. `AssetQty` is the source's value[symbol][name] (:18-19): an absent policy or name is the KeyError and rejects, so an output scanned before the match that omits the NFT policy or name rejects, while outputs after the match are never scanned (`IF NOT OutFound`). The same strict read measures token_a and token_b on the own input and the own output (:76-80) and the input NFT (:98, exactly one). The own output carries an inline datum (:82-88) and a NoScriptHash reference script (:99-100); token_a, token_b, pool_nft, lp_token and swap_fee must carry over to its datum (:101-105). `QuantityOf` is quantity_of (:22-26): the mint quantity of (lp_token, pool_nft.name), 0 when absent.
- Arms: Deposit (:107-112) minted_lp + new == out minted_lp, new > 0, out_minted^2 <= out_a * out_b; Withdraw (:113-118) the same with new < 0; Swap (:119-128) minted_lp unchanged, new == 0 and `CheckSwap` (:39-48, fee_den 1000, get_diff). Other purposes reject (:62-65).
- Stated limits, none battery-witnessed: (1) an OpShin Tuple datum being a bare list is the one wire-shape assumption every row rests on (the external opshin type implementation is outside the pinned bytes); datum lists and AssetClass records are decoded with exactly their declared arity and no row feeds an over-long shape. (2) The pinned original is a V2-style script resolving the datum from the own input; every row is fed through the V3 ScriptContext with the same datum in the ScriptInfo. Fail-open audit: no battery row where the original rejects and the artifact accepts.

## karda

- Wave 3d-3 continuation 2: `PlutusV3.spending[`data; `int; pool]`. The datum is the source's `Tuple[AssetClass, AssetClass, AssetClass, PolicyId, int, int]` (pool_validator.py:68-69), a bare six-item list on the wire, read as raw Data by position with the lp token as bytes and the two counters as integers (the unpack at :70-72). The redeemer is the source's int (Swap 0, Deposit 1, Withdraw 2, :13-15); any other value rejects (:129-130, rows rej-redeemer-three, rej-redeemer-negative), as does any purpose other than spending (row rej-minting-purpose).
- Shared prefix (:59-105): the spent input carries exactly one pool NFT (rows rej-input-lacks-nft, rej-input-nft-quantity-two); the own output carries an inline datum (rows rej-output-no-datum, rej-output-datum-hash) and no reference script (row rej-output-reference-script, `tx.out.rscript`); its datum keeps token_a, token_b, pool_nft, lp_token and swap_fee (Data equality, rows rej-output-datum-token-a-changed through rej-swap-fee-datum-changed); the token_a and token_b amounts of the own input and output must exist (rows rej-input-lacks-token-a, rej-output-lacks-token-b). `new_minted_lp` is the lenient mint lookup under lp_token and the NFT name (`PlutusV3.valueOf` over `tx.mintdata`, rows rej-deposit-mint-under-foreign-policy, rej-deposit-mint-other-name).
- Deposit (:107-112) and Withdraw (:113-118): minted_lp plus new_minted_lp equals the output minted_lp, new_minted_lp is positive (Deposit) or negative (Withdraw), and out_minted_lp squared is at most out_a times out_b (exact bound rows acc-deposit-exact-bound, acc-withdraw-exact-bound). Swap (:119-128): minted_lp is unchanged, new_minted_lp is 0 and `check_swap` holds with `get_diff` clamped at 0 (boundary rows acc-swap-fee-zero-boundary, rej-swap-fee-zero-datum-high-bound).
- Own-output scan (find_own_output, :51-56): a per-output code over `tx.out.val` (a closed-over lambda doing the raw Value-map lookups `v @ policy` and `@ name`) is 1 for quantity 1, 0 for a present entry of any other quantity and 2 for a missing policy or name (the source's KeyError, :18-19). The own output is the first output with a code above 0 (the first-match index `col @ *& mask`) and its code must be 1. An earlier output without the NFT policy or name rejects (rows rej-earlier-output-lacks-nft-policy, rej-earlier-output-lacks-nft-name), an earlier present zero-quantity entry is scanned past (row acc-swap-continuing-output-after-other-nft-outputs), the first of two NFT outputs is the own output (rows acc-two-nft-outputs-first-is-own, rej-two-nft-outputs-first-bad) and an output after it is never scanned (row acc-later-output-without-nft-not-scanned).
- The datum is read from the ScriptInfo; the source resolves it from the own input (`resolve_datum_unsafe`); the ledger fixes both to the same datum. Not battery-witnessed and not claimed: a datum list with more than six items (whether the source's unpack rejects it depends on the compiler's trace setting).
- Claim: FAITHFUL (50-row battery: 15 original accepts, 35 original rejects, 50 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc). Rows: 50 tested. The earlier RECORDED-GAP form (a refusal on a locked-surface `PoolOutputCarriesOneNft` helper) is retired.

## cardalog

- Integer-redeemer dispatch (source :13-15,:67,:107-130): no attested relation reads an integer redeemer (tx_redeemer_constr/1 narrows constructor tags only) - tag facts record the constants, nothing selects them.
- find_own_output scan for the output holding exactly 1 pool NFT (source :51-56,:73): script-output enumeration with per-asset quantities has no attested relation.
- tx.mint read under lp_token with the pool NFT's token name (source :74): the mint field is unexposed on this surface (CU-084/CU-104/CU-108/CU-113 recorded disposition).
- Reserve quantity reads over input/output values (source :76-80,:98): the value algebra has no form (CU-050/CU-026).
- Inline output-datum requirement SomeOutputDatum + 6-field decode (source :82-96): output datums have no attested relations (CU-018/CU-050 recorded sweeps).
- NoScriptHash reference-script-absence check on the pool output (source :99-100): reference scripts are unexposed on this surface.
- Parameter-preservation equalities token_a/token_b/pool_nft/lp_token/swap_fee between input and output datums (source :101-105): depend on the gapped output-datum decode.
- LP continuity minted_lp_tokens + new_minted_lp == out_minted_lp_tokens with new_minted_lp > 0 (deposit) / < 0 (withdraw) (source :107-118): arithmetic construction plus the mint read are unattested.
- CPMM k bound out_minted_lp_tokens^2 <= out_a_amount * out_b_amount (source :110-112,:116-118): multiplication of variables is beyond attested ground comparisons (CU-025/CU-026/CU-205 wave census).
- check_swap fee inequality with fee_den=1000 and get_diff=max(0, new-old) (source :29-33,:36,:39-48): conditional max and fee arithmetic are unattested.
- Whole-policy posture is reject-all (CLG-17 rung (b)); net acceptance relation strictly stronger than the source; the spending-shell clause (purpose+datum head only) was refused as fail-open (CU-103 :90-95 / CU-113 precedent).
- No datum module imported (no clause references the datum shape, CU-104/CU-113 skeleton precedent); the 6-tuple datum contract is header prose only.
- quantity_of_asset's direct dict indexing (source :19) faults on a missing key while quantity_of defaults to 0 (source :22-26); both recorded as gaps - no behavioral choice made on this surface.
- No check route run by this lane (instructions forbid builds/parsers); artifact is accepted-pending-route per A6 (the locked fixture itself fails today's check route; HARNESS.md baseline 2026-09-22); the controller verifies.

Lane uncertainties for the reviewer: opshin declares the redeemer a plain int; the facts carry the source constants 0/1/2 verbatim. If a reviewer reads opshin's compiled int redeemer as constructor-indexed data, the pre-lock tx_redeemer_constr/1 narrowing would become spellable - but no selected_* relation is defined under the reject-all posture, so the posture is unchanged. resolve_datum_unsafe (:68-71) also resolves datum hashes from other inputs, a shape the locked just(...) head cannot capture; moot here since no clause exists - the header's datum contract is prose, not a claimed head pattern. fee_den=1000 (:36) lives only in the header census because no arithmetic is written. Sibling lanes (.abas/.pascard, same unit) rendered the purpose gate and redeemer case dispatch as their expressible subset; cardalog's locked surface attests no redeemer narrowing, so per-language postures legitimately differ.


## R4-P3 CC-0238 posture (2026-10-13, lane R4P3)

Class derivation (strict callback-subject mesh, DESIGN-REVIEW.md SS1 method):
this unit's higher-order-callback (CC-0238 sub-shape (b)) bullets are:

  - cabol #10: get_diff/check_swap have no parameterized subroutines (CBL-25); get_diff inlined twice, check_split as named paragraphs.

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

Single-bullet unit; the sibling-language bullets for the same helpers block on arithmetic/operator gaps (their own classes).

Unblocking condition: a FUTURE campaign's explicit surface design — a
sanctioned function-typed parameter/combinator form worked across all five
languages. Unreachable in this campaign by law: SUB-PARAM-1 fixes the
parameter channel DATA ONLY, and the goal forbids inventing the interpreter
surface. Until then the terminal state is the recorded re-derivation
posture: concrete first-order instances, per-language spellings above.

## r31 (lane 94 r31, B5)
- Class: RECORDED-GAP (reject-all) stands, gapdemo PASS rows=5.
- Re-verified on the locked compiler (agent verify_CU-110.py, fails=0): int-redeemer read + int_mul unspellable; swap/deposit/withdraw source-ACCEPTs disclosed.
