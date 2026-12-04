# LIMITATIONS — CU-110-opshin-example-pool-validator

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Own-output identification is address-keyed (output census == 1 + NFT fold) vs the source's NFT-keyed scan over all outputs (51-56); pool state parked at another address rejects here where the source accepts (stronger).
- Multi-pool-output transactions reject (census == 1) where the source takes the first NFT-holding output (stronger).
- Own-input identification pinned by input census == 1; a donation UTxO at the pool address rejects where the source ignores it (stronger, the CU-106 fail-closed direction).
- Input datum resolved from the INLINE datum only; resolve_datum_unsafe (68-70) also accepts witness (hash) datums, so hash-datum pools reject (weaker).
- Reference-script rejection (99-100) has no probe in the shipped CALL table; leg not restated (fail-open corner).
- Missing-asset corners: quantity_of_asset (18-19) raises on a missing entry (source rejects); the custody folds read 0 and the legs continue (fail-open in degenerate states).
- S9(18) COMP-5 arithmetic ceiling vs the source's unbounded ints: fee_den^2*a*b and out_minted^2 can exceed 18 digits on large pools (out-of-spec beyond the ceiling).
- LP-TOKEN typed PIC X(28) BYTE-STRING: decode enforces exactly 28 bytes (exact for V3 ScriptHash policy ids; CU-106 disclosure shape); token names capped at PIC X(32) (ledger maximum).
- WS-OWN-HASH is a disclosed deployment placeholder (CBL-30(3)); unresolved it reads 0 and every transaction rejects (fail-closed, total). — R4-P2 (2026-10-13): this placeholder is the script's OWN hash — genuinely identity, not parameterizable: SUB-PARAM-1/CBL-41 forbid the parameter channel standing in for owning-policy identity (identity arrives only from the script context, and the applied instance's hash is knowable only after apply, so no sidecar value can precede it), and the locked surface has no self-hash binding. Named residual: own-identity (FAM-2), unblocking only via a context self-hash role (queued controller decision); the accepted artifact keeps its VALUE SPACES posture as history (goal §0.7; accepted-row artifacts are byte-frozen this wave — no re-expression).
- get_diff/check_swap have no parameterized subroutines on this surface (CBL-25): get_diff inlined twice, check_split rendered as named paragraphs.
- Malformed AssetClass pairs fail the destructure probe (UnConstrData evaluation error) and reject (fail-closed decode).
- Net acceptance relation (CBL-28, stated in banner): with WS-OWN-HASH resolved, exact on the rendered legs, weaker on the witness-datum/reference-script/missing-asset corners, stronger on the census pinnings and LP-token typing, total while unresolved - neither uniformly weaker nor stronger than the source.

Lane uncertainties for the reviewer: Lane law: no parser/build run (controller verifies). Static checks executed this ask: shasum -a 256 on the source matched the pin exactly; header tokens exact and ordered; zero tabs; divisions in order; IF/END-IF 19/19, EVALUATE 1/1; 18 REJECT literals all distinct; all 24 CALL names present in the dispatch table read at src/cps/transform.ml:3610-3643; the two >72-col lines (sha256 pin, reviewer token) byte-match accepted precedents (CU-104:6, CU-088:12). Spellings verified against compiler sources + grammar but not present verbatim in an accepted artifact, so a reviewer may want a parse confirmation: qualified LINKAGE operands inside CALL USING/COMPUTE/MOVE (lift_operand_to_data handles OpQualified, transform_expr.ml:1781-1821; parser.mly generic operand rule), and MOVE 0 TO. Runtime arithmetic-width behavior beyond the 18-digit ceiling is unverified by construction.

## pascard
- Lane l88 r27 (batch C6, verified centrally):
- RECORDED GAP (lane 88 r27, C6): the unit ships no artifact. fail-open bare accepts: the corpus body accepts on all three arms with no checks -- every source-rejected pool operation passes (own-output, datum-equality, math and mint-tally legs, pool_validator.py:98-128); the unit refuses instead of shipping the divergent corpus form.
- find_own_output pool-NFT scan (:51-56) and quantity_of_asset reads (:18-27,76-80) inexpressible -- no output enumeration or Value algebra (PAS-15(6)/(12)) [CAP:OUTPUT-SCAN] [CAP:VALUE-SUM].
- continuing-datum reconstruction and field-equality tally (:82-106) inexpressible -- no output-datum read, no record equality (PAS-15(8)) [CAP:DATUM-NESTED].
- per-arm math (minted-tally equalities :108-117, check_swap fee pricing :39-49,119-128) inexpressible -- fractions and arithmetic (PAS-15(11)). [CAP:ARITH]
- no-output-script / reference-script legs (:99-100) inexpressible -- no reference-script inspection [CAP:REF-INPUT].
- redeemer ABI deviation: source redeemer is a data Integer (0/1/2); the corpus enum binds Constr 0/1/2 -- a source-ABI Integer redeemer does not decode into the declared enum.
- Honest guard: require(PoolContinuityPreserved(ctx.TxInfo, ctx.Redeemer)) in all three arms spells the source's continuing-output plus datum-preservation core (:71,82-96); the redeemer stands in as a shape placeholder and no key is fabricated (PAS-21(3)).
- check reports the first arm gate (127:15); all three arms trip the same way.
- parse stays exit 0 (route-sweep compatibility); no artifact is written by check or compile.
- Net acceptance relation vs source: the unit accepts nothing (no artifact ships); the recorded cost is the unit's liveness (the source-accepted paths unreachable on the refused form). Review sets the posture (PAS-19).

- Own-input pool-NFT quantity == 1 (:98) dropped: no own-input Value access or quantity lookup (PAS-15(12),(11)) - fail-open [CAP:VALUE-SUM] [CAP:INPUT-ENUM]
- find_own_output output scan (:51-56,:73) dropped: loops/functions/partial lookups (PAS-15(6)/(7)/(8)) - fail-open
- All own-output readings die with the scan: in/out reserve amounts (:76-80), NoScriptHash check (:99-100), inline-datum requirement + 6-field destructuring (:82-96) - fail-open
- tx.mint LP-quantity read (:74) dropped: no mint accessor; MintsExactlyOne/AuthoritySpent would fabricate conditions the source never states (PAS-11; CU-104/CU-113 precedent) - fail-open
- Datum-continuity equalities token_a/b, pool_nft, lp_token, swap_fee (:101-105) dropped: need output-datum access plus an equality operator (PAS-15(11)) - fail-open
- Deposit/Withdraw accumulator continuity and new_minted_lp > 0 / < 0 (:107-118) dropped: mint read + arithmetic - fail-open
- Invariant out_minted_lp_tokens^2 <= out_a_amount * out_b_amount (:110-118) dropped: multiplication unexercised (PAS-15(11)) - fail-open
- check_swap fee invariant with clamped get_diff (:29-48,:119-128) dropped: +,-,*,if/else (PAS-15(5),(11)); const fee_den=1000 (:36) not declared - it feeds only inexpressible arithmetic [CAP:ARITH]
- Datum ABI uncarried: datum record stays undeclared (AssetClass/PolicyId/TokenName field types unevidenced, PAS-15(10); CU-016 convention); the source's resolve_datum_unsafe + 6-field destructure datum boundary also drops.
- Redeemer ABI deviation: source data Integer -> declared Constr enum; source-ABI int redeemers do not decode; order preserved per PAS-18
- Assert message strings ("Invalid purpose", "Missing own output", etc.) dropped: no reject channel (PAS-07/PAS-15(4))
- Net acceptance relation vs source: weaker - every branch bare accept, documented fail-open (PAS-19(c)); sibling LP mint policy is CC-0104, not this artifact

Lane uncertainties for the reviewer: Three items await the senior review: (1) the redeemer Integer->Constr wire-shape deviation - fail direction set by review per the CU-107 wording; (2) posture PAS-19(c) bare-accept-in-every-branch - I chose it on the CU-084/CU-104/CU-016 precedents since no rung-(b) guard is expressible, but PAS-19 says review sets the posture when the whole policy is inexpressible; (3) I declined a coarsened 6-field datum record (e.g. PolicyId spelled PaymentKeyHash) because no field is consumed by any expressible guard and TokenName has no plausible evidenced type - a reviewer could prefer the record for its arity boundary check despite the nominal coarsenings. Parse gate not run: the ask forbids running parsers; controller verifies.
- Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: zero kept (accept-all); 3-arm constr dispatch. Verdict battery pairs-3.json CU-110 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 12 contexts.
## adabasic

- find_own_output needs output iteration/access (:51-56, :73) — general output iteration refuses (probe ABA-13-foreach.abas) and output projection refuses (probe ABA-08-ctx-outputs.abas), while the bounded paid-to+SUM scan spells (probe ABA-13-foreach-ok.abas) but cannot find own output; 'Missing own output' unenforceable.
- Output inline datum read (SomeOutputDatum, 6-field out_* unpack, :82-96) inexpressible — no output-datum access. (probe ABA-08-ctx-outputs.abas)
- Value quantity lookups quantity_of_asset/quantity_of on input and output values (:18-26, :76-80) inexpressible - exact quantity read-backs, not the per-asset predicates that spell per probe ABA-20-value-predicate.abas.
- Mint LP delta quantity_of(tx.mint, lp_token, pool_nft.name) (:74) inexpressible - no mint census beyond the per-asset exact pins that spell per probe ABA-20-spend-mint-watch.abas.
- Own-input holds-exactly-1-pool-NFT assert (:98) inexpressible (per-asset at-least predicates spell per probe ABA-20-value-predicate.abas; exact-1 plus own-input scoping do not).
- NoScriptHash reference-script assert on own output (:99-100) inexpressible — no reference-script projection. (probe ABA-08-ctx-outputs.abas)
- Five unchanged-field datum equalities token_a/token_b/pool_nft/lp_token/swap_fee (:101-105) inexpressible — need output datum plus datum equality. (probe ABA-08-ctx-outputs.abas)
- All leg arithmetic unspellable (CU-010 posture): LP-supply equality and out_lp^2 <= out_a*out_b (:107-118); check_swap fee invariant with get_diff max(0,new-old) and fee_den=1000 (:29-48, :122-128) — operands unreadable regardless.
- Raw-int redeemer: CASE labels are name stand-ins for 0/1/2; no integer CASE-label or redeemer-value comparison spelling exists (ABA-20 redeemer row).
- USES PoolDatumV1 / DIM type PoolDatum is a campaign datum-module stand-in for the source's anonymous 6-tuple; AssetClass nested (PolicyId, TokenName) pair disclosed in comments only — no in-file TYPE (ABA-20).
- Net relation: artifact accepts nothing — strictly stronger than the source (fail-closed, ABA-22 rung b); not deployable in the source's place.
- Non-Spending purpose rejection (assert 'Invalid purpose', :64-65) mapped to the SPENDING CONTEXT boundary rather than a body statement (CU-112 mapping).
- CASE ELSE message 'invalid redeemer' mirrors the source assert 'Invalid redeemer' modulo case (CU-010/CU-017 house style).
- Names CONTRACT FamilyOpshinPool / VALIDATOR Pool are house-style stand-ins for the source's module-level validator(); names carry no ABI (LD-A3/ABA-17).
- Parse route dune exec adabasic -- parse NOT run (lanes forbidden); artifact is inspection-verified only — route check and accepted-pending-route protocol are controller-owned.

Lane uncertainties for the reviewer: Structural template CU-010 (W4, same day) is reviewer-queued, not yet ACCEPTed; this artifact follows its conventions (expressible shell, per-leg fail-closed, schema stand-in note, net-relation paragraph), which themselves trace to accepted CU-104/CU-112/CU-017/CU-013 — if review revises CU-010's conventions, this artifact inherits the same revisions. Whether integer arithmetic is spellable on the locked surface is untested here and moot: every leg's operands are unreadable regardless. No sibling-language CU-110 artifacts exist yet, so cross-language unit consistency is the controller's reconciliation. The parse route (dune exec adabasic -- parse) was NOT run — lanes are forbidden to build/parse; verification is by inspection, route check controller-owned.

- Check and compile (default and -O1) refuse with [ABAS-E2288] at CU-110-opshin-example-pool-validator.abas:82:22 (ledger diagnostic; r29 B4 record).

## karda

- Redeemer dispatch (swap 0 / deposit 1 / withdraw 2, source 13-15, 107-130 incl. "Invalid redeemer") inexpressible — no redeemer reaches the locked policy (KRD-15(4),(6)); legs kept as contract comments.
- tx mint view new_minted_lp (source 74) inexpressible (KRD-15(6)); kept as contract.
- Input/output/value traversal, pool-output inline-datum (82-88) and NoScriptHash (99-100) checks, and the datum-continuity asserts (98-105) inexpressible (KRD-15(5)); kept as contract.
- check_swap/get_diff constant-product fee formula (source 29-48, 122-128) needs scalar * and -, unattested on this surface (corpus code record: comparisons, scalar + at CU-039:9, +/ &/ reductions), and its operands are unreachable from [tx;datum]; kept as contract, not approximated.
- Posture fail-closed: poolLogic returns 0b, admits no spend — strictly stronger than the source, which admits invariant-satisfying swap/deposit/withdraw spends; purpose preserved (KRD-17 rung b).
- Datum rendered as named constrType record PoolDatum (module PoolDatumV1) instead of the source's anonymous 6-tuple; byte-string/nested-record field spellings unattested (only PubKeyHash/POSIXTime attested) — owned by the module record (CU-019/CU-103/CU-144 convention), declared for datum-shape fidelity only.
- Source admits datum-hash-attached inputs via resolve_datum_unsafe (prelude.py:81-83); the locked combinator's required-Just decode nuance is boundary-owned — recorded.
- No require guard is stated: the source has no signer or validity leg, and every conjunct is inexpressible — a surrogate condition would state a rule the source does not make.

Lane uncertainties for the reviewer: Provenance verified: shasum -a 256 on the local source returned 8fa5826a…41c7, matching the ask. Parser check NOT run — forbidden by the ask (no parsers/compilers) and the route rejects the locked surface at the base commit (style-guide verification note); controller verifies at the wave gate. opshin's exact on-chain CBOR encoding of the bare 6-tuple datum (TupleType, type_impls.py:1042) vs my named constrType record is not claimed — shape fidelity disclosed only. Whether the locked adapter's required-Just decode covers the datum-hash-plus-tx.datums resolution the source's resolve_datum_unsafe admits (prelude.py:81-83) is adapter-owned; recorded as nuance, not asserted. The CU-103 sibling artifact (same repo/wave) appeared mid-ask from a parallel lane; I matched its conventions, both reviews pending.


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
## karda r34 battery (CU-110)

- RECORDED GAP (lane 90 r31): REJECTED valid Swaps/Deposits/Withdrawals the source ACCEPTS (pool_validator.py); converted to a located
  KARD-E2905 refusal (`PoolOutputCarriesOneNft`), no artifact ships. Gap proof:
  r34-batteries/CU-110-opshin-example-pool-validator.prefail.log (CLAIM-NOT-VERIFIED default/-O1); refusal:
  r34-batteries/CU-110-opshin-example-pool-validator.log (CLAIM-VERIFIED).
