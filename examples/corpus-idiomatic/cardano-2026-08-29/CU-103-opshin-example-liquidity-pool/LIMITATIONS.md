# LIMITATIONS — CU-103-opshin-example-liquidity-pool

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- License gate (333-345) fails closed (CBL-28(b)) — R4PI 2026-10-13 sharpen: the redeemer-driven input INDEX leg alone is no longer a blocker (CALL "value-of-nth-input-asset ix policy name", CBL-31/32, reads inputs[ix] at any runtime index, fail-closed); the gate still needs, in one expression, the first-token-name enumeration of that input's policy map (CU-104 inner-map gap) and the byte slice [16:32] / big-endian decode (no slice spelling; bytestring-to-integer unreachable), so the leg remains unexpressible as a whole (map-ops/bytestring classes own the remainder)
- before_ext validity-range-before-expiry is spellable (IS BEFORE, CBL-27) but has no computable operand; not restated.
- x-y-k and fee math (362-398, 462-489) unexpressible: reserves are own-input asset amounts at a redeemer-driven index; decimals/floating point are banned (CBL-25), integer arithmetic incl. division is grammatical but has no reachable operands here; whole-Value add/subtract/compare (58-134, 24-32) absent (CU-104 A2 sum-substitute refusal).
- LP mint exact-n (42) uncomputable (needs reserves) and single-token arity (43) is the inner-map enumeration gap; only the top-level presence census is restated.
- Output restatement (427-437, 513-524, 584-592) unexpressible: redeemer-driven output index, address equality, SomeOutputDatum inline-datum and whole-record datum equality (CBL-25; CU-107 disclosure).
- Upgrade tally (203-221, 527-595) unexpressible: redeemer-driven reference index, PoolUpgradeParams CONSTR 106 decode, parameter/address restatement; upgrade leg fails closed (CBL-28(b)).
- Index plumbing (license_input_index, pool_input_index, pool_output_index, tally_ref_index) bound but unvalidated: identity assert 620-623 is boundary-subsumed (SPENDING-REF), the rest subsumed by total rejection.
- Zero-entry mint corner: source rejects LP-name presence with quantity 0 (name-presence test); value-of-mint-asset reads 0 for absent and zero alike — diagnostic-only, net relation unchanged.
- Rejection precedence differs from source (expressible sign/mint guards run before the fail-closed license/tally reject; source licenses first) — diagnostic-only, acceptance empty either way.
- check_integrity self-checks (617/619/553) not restated; the tagged boundary decode enforces datum/redeemer shape.
- Bind targets are S9(18) COMP-5 where the source uses unbounded ints (CBL-22) — sign comparisons only.
- Net acceptance relation (CBL-28): total rejection — strictly stronger than the source, which accepts licensed add/remove/swap and dummy upgrades; no ACCEPT path exists by policy (CU-104 shape).
- Not run for this lane (controller owns verification): any parse/compile/build; also no git commands, per the ask.

Lane uncertainties for the reviewer: (1) LP-POLICY/LP-NAME are level-06 LINKAGE leaves referenced bare inside CALL USING, following CU-012's bare DONATION-POLICY (level-04) precedent; resolution of uniquely-named deeper leaves is assumed, not exercised by an accepted artifact. (2) The typed MINT-VALUE map view inside a spending validator transplants CU-104's minting-policy declaration — FC01's profile sanctions checked views for read fields, but the spending-side combination is unexercised. (3) Line 346 is CU-104's verbatim 73-col census line; kept byte-identical to the accepted precedent rather than split. (4) I deliberately kept the expressible swap/upgrade mint probe as a live diagnostic before the fail-closed reject (CU-012 precedent); a reviewer might prefer omitting dead diagnostics — the net acceptance relation is identical either way. (5) Parse/compile was not run — forbidden for this lane; locked forms are expected to fail today's pre-lock route (A6 caveat), as CU-104/CU-112 recorded.


## pascard
- Lane l88 r27 (batch C6, verified centrally):
- RECORDED GAP (lane 88 r27, C6): the unit ships no artifact. vacuous fail-closed: the corpus form rejects every pool operation the source accepts (SignedBy of the 56-zero key in all four arms) while every policy leg of all four branches is below the surface; the unit refuses instead of shipping the divergent corpus form.
- license gate check_valid_license_present (:333-345) inexpressible -- no input-by-index, byte-slice, big-endian decode, or upper-bound validity predicate (PAS-10) [CAP:INPUT-ENUM].
- x-y-k liquidity math with LP mint/burn quantities (check_change_liquidity, :348-437) inexpressible -- fractions and arithmetic (PAS-15(11)). [CAP:ARITH] [CAP:MINT]
- fee-charged constant-product swap pricing (check_swap, :440-511) inexpressible -- fractions plus multi-asset Value algebra (PAS-15(11)/(12)). [CAP:ARITH] [CAP:VALUE-SUM]
- mint checks and Value algebra helpers inexpressible (PAS-11/12 bars invented accessors; MintsExactlyOne/AuthoritySpent deliberately not reused -- they would fabricate conditions the source never states).
- upgrade tally, continuing-datum reconstruction and Option dispatch (:527-592) inexpressible (PAS-15(3)/(8)); PoolState datum not declared (nested Token/Fraction/Option/TxOutRef fields non-declarable). [CAP:OUTPUT-SCAN] [CAP:DATUM-NESTED]
- redeemer wire shift (source CONSTR_IDs 1-4, surface binds 0-3) -- every mismatched landing already fail-closed; source PoolUpgrade(4) matches no branch.
- Honest guard: one honest gate per arm spelling that arm's inexpressible core leg -- require(SwapPricedCorrectly(ctx.TxInfo, ctx.Redeemer)) for SwapAsset (check_swap :440-511), require(LiquidityChangePriced(ctx.TxInfo, ctx.Redeemer)) for Add/RemoveLiquidity (check_change_liquidity :348-437), require(PoolUpgradeTallied(ctx.TxInfo, ctx.Redeemer)) for PoolUpgrade (check_upgrade :527-592); the redeemer stands in as a shape placeholder and no key is fabricated (PAS-21(3)).
- check reports the first arm gate (174:15); all four arms trip the same way.
- parse stays exit 0 (route-sweep compatibility); no artifact is written by check or compile.
- Net acceptance relation vs source: the unit accepts nothing (no artifact ships); the recorded cost is the unit's liveness (the source-accepted paths unreachable on the refused form). Review sets the posture (PAS-19).

- License gate dropped: expiry derives from license token-name bytes 16:32 decoded big-endian out of an index-addressed input with a strict-before validity demand (liquidity_pool.py:326-345) - no input-by-index form (PAS-15(6)); byte-slice and big-endian stay off-surface (PAS-15(10)/(11)); the validity demand spells as EndsBefore (PAS-10); affects the three license-gated branches, not the upgrade branch [CAP:INPUT-ENUM]
- x-y-k add/remove liquidity math with LP mint/burn quantities inexpressible: needs fractions and arithmetic (check_change_liquidity, :348-437; PAS-15(11) - only >= evidenced) [CAP:ARITH] [CAP:MINT]
- Fee-charged constant-product swap pricing inexpressible: fractions plus value algebra (check_swap, :440-511; PAS-15(11)/(12)) [CAP:ARITH] [CAP:VALUE-SUM]
- Mint checks check_mint_exactly_n_with_name / check_mint_exactly_nothing (:35-55) inexpressible: mint lookup plus quantity comparison; PAS-11 bars invented accessors and MintsExactlyOne/AuthoritySpent deliberately not reused (they would fabricate quantity/reference conditions the source never states - CU-104/CU-113 wording)
- Multi-asset Value algebra (check_greater_or_equal_value, add_value/subtract_value with merge helpers, :24-32, :58-134) inexpressible (PAS-15(12)) [CAP:VALUE-SUM]
- Upgrade leg's tally read, integrity check, and Option dispatch over old_pool_nft/new_pool_params/new_pool_address (:527-592) inexpressible (PAS-15(3)/(6)/(7)/(8)); winning_tally_result is itself a source dummy (:203-221) [CAP:DATUM-NESTED] [CAP:LOOPS]
- Continuing-output datum reconstruction and equality (spent_for = own input ref) inexpressible: no datum construction, Option, or TxOutRef forms (:430-437, :517-524, :585-592) [CAP:OUTPUT-SCAN]
- PoolState datum not declared: nested Token/Fraction/Option/TxOutRef fields non-declarable (PAS-15(3)/(8)/(10)); its two Integer fields feed no expressible guard; the source's own_datum_unsafe+check_integrity datum rejection is therefore not carried [CAP:DATUM-NESTED]
- Redeemer wire shift: source CONSTR_IDs are 1-4 (no source Constr 0), the surface binds 0-3 - every constructor shifts down one position; all mismatched landings are fail-closed; a source PoolUpgrade(4) matches no branch and rejects (mirrors :642-643)
- Posture fail-closed (PAS-19(b), CU-106 mechanism): all four branches require SignedBy(56-zero nobody placeholder); bare-accept fail-open barred (PAS-19(c)); net acceptance relation strictly stronger - the artifact accepts nothing, a disclosed total liveness loss on swap/deposit/withdraw/upgrade paths
- Source quirk preserved: at :593-595 the missing `assert` removes only the outer message wrapper - the call is live, and check_greater_or_equal_value's internal per-token asserts (source :30-32) enforce output-value >= input-value on the upgrade leg (had `assert` been present, the call's None result would make the upgrade always fail); the check remains inexpressible here (PAS-15(12)) and the branch still fails closed, so nothing is added in its place
- The source pins zero signers, deadlines, or literals; the nobody const is a PAS-21(3) instantiation placeholder, not a source value
- Library plumbing untranslated: opshin imports (:6-9), fraction/interval/Value helper algebra, EMPTY_* constants, and the dead get_minting_purpose (:598-601) (PAS-15(7) family)

Lane uncertainties for the reviewer: Posture: same-day W4 siblings (CU-056 swaps, CU-088 linked-list) chose bare-accept fail-open for wholly inexpressible policies, but they sit outside this ask's precedent set (pilot+W1-W3) and PAS-19(c) is restricted to no-op-ish source legs, so I followed PAS-19(b) with the reviewed CU-106 fail-closed mechanism; senior review owns the final posture call per PAS-19. The source's missing `assert` at :593-595 (upgrade value-non-decrease) was initially read as dead code - corrected in review round 1: the call is live and its callee's internal per-token asserts (source :30-32) enforce the check; moot here since the branch fails closed either way. The datum record was omitted rather than flattened to two Integer fields because no field feeds a guard and flattening would fabricate a datum ABI (CU-107 declares records only when fields feed guards). Parse gate NOT run (ask forbids parsers/builds): shell-2 route-register form is expected to parse; controller verifies.

- Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(nobody); 4-arm constr dispatch. Verdict battery pairs-3.json CU-103 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 17 contexts.

## adabasic

- All four redeemer arms fail closed (one REJECT per leg, ABA-22(b)); this validator accepts nothing - net acceptance relation is strictly stronger than the source, stated in the artifact header.
- License leg inexpressible: input-by-index, value lookup under the license policy id, token-name byte slice 16:32 big-endian expiry decode, validity-range upper bound vs expiry - no input/value access (ABA-08), no bytestring ops (ABA-16), no full validity interval spelling (ABA-20).
- check_change_liquidity inexpressible: fraction arithmetic, value add/>= across policy/token dicts, exact-LP-mint-value check (check_mint_exactly_n_with_name, :35-43), output address equality, output-datum equality with rebuilt PoolState. (probe ABA-08-ctx-outputs.abas)
- check_swap inexpressible: fee'd constant-product trade with negative expected-change values and the no-LP-minted mint scan (check_mint_exactly_nothing, :46-55) (spending-side exact pins spell per probe ABA-20-spend-mint-watch.abas, but this trade does not).
- check_upgrade inexpressible: tally input access, proposal integrity, union dispatch on old_pool_nft/new_pool_params/new_pool_address, output value>=input value, output-datum continuity. (probe ABA-08-ctx-outputs.abas)
- Own-input cross-check of redeemer pool_input_index vs purpose out_ref (:620-623) and own-output selection by index (:625) unrenderable; SPENDING CONTEXT binds the actually-spent UTxO instead.
- check_integrity(redeemer) (:617) has no equivalent; CASE ELSE rejects malformed redeemers instead (CU-105 precedent). (probe ABA-20-recursion.abas)
- No signer leg exists anywhere in the source (license-token auth), so Ctx.Signers/Ctx.ValidityStart are unused and no expressible per-arm accept exists.
- USES PoolStateDatumV1 is a campaign datum-module stand-in (no schema products resolve at base 2c2700dcc); datum fields retained but unread (CU-105/CU-107 precedent).
- PoolUpgrade carries no license gate in the source (no license_input_index) - rendered identically fail-closed as the other arms.

Lane uncertainties for the reviewer: Parse route not run: the work order forbids running parsers/compilers; conformance was checked manually against the style guide (ABA-01..ABA-24), the locked fixture test/family/locked_fc01/family_vesting_claim.abas, and Phase 8 LD-A3/LD-A4; per the guide's verification protocol it awaits controller parse verification (accepted-pending-route convention). Checks I ran: shasum -a 256 of the source (matched 5cb8cace...), header-token order (sed -n 1,12p), word-bounded forbidden-construct grep (clean), tab scan (clean), single-file scope (git status porcelain shows only the new dir). Source quirks noted, non-rendering: :593-595 attaches its message outside the assert call (bare assert, no effect); winning_tally_result (:203-221) is the source's own dummy, so the source's upgrade leg cannot truly verify tallies either; the leg is fail-closed here regardless. Reviewer left 'queued' per ABA-24; senior review pending.

- Check and compile (default and -O1) refuse with [ABAS-E2286] at CU-103-opshin-example-liquidity-pool.abas:94:6 (ledger diagnostic; r29 B4 record).

## karda

- Redeemer invisible to the locked policy (KRD-15(4),(6)): PoolAction dispatch (323, 626-641) and all redeemer-carried fields (indices, swap token, amounts) are unstated; obligations preserved as contract comments.
- No sanctioned tx.mint view (KRD-15(6)): check_mint_exactly_n_with_name (35-43, 404-409) and check_mint_exactly_nothing (46-55, 491-496, 537-542) are unstated.
- No input/output/value traversal views (KRD-15(5)): the license-input probe (339-341), check_greater_or_equal_value and add_value bookkeeping (24-32, 58-134, 411-424, 498-511, 593-595), address equality (427-429, 513-516, 584), and output-datum equality (430-437, 517-524, 585-592) are unstated.
- License-expiry decode -- token-name byte slice 16:32 + big-endian unsigned int (326-330; std/math.py:18-24) -- has no locked byte operations; and before_ext (259-269, 343-345) reads the validity-range upper bound while only the effective finite lower bound tx[`validity;`from] is sanctioned (CU-089 precedent). — R4BS sharpening (2026-10-13, lane R4BS): the byte views landed on the locked route (bytes[`concat(x;y)] / bytes[`slice(x;from;to)] / bytes[`len(x)] / bytes[`at(x;i)] / bytes[`int(x)] big-endian decode, over declared bytes-shaped datum fields — KRD-34 proposal); the 16:32 slice and decode landed (bytes[`slice(x;16;32)] + bytes[`int(x)]); the leg still blocks on the input/value-access class. The recorded decision stands as history (goal §0.7); no artifact byte changes.
- check_integrity's serialization round-trip (std/integrity.py:8-16) has no locked counterpart; the boundary checked decode covers constructor/field shape only.
- x-y-k/fee fraction arithmetic (361-398, 452-489) is q-expressible in principle but its decisive operands (pool reserves, mint quantities, output values, license expiry) are unreachable from [tx;datum]; stated as contract, not code.
- Own-input selection by redeemer index with the out_ref assert (620-623) is replaced by the boundary's fixed spent-input identity; the index-selection capability drops with the redeemer.
- PoolStateV1 field spellings (token pairs, byte strings, the Fraction rational std/fractions.py:31-34, nested records, Union[TxOutRef,Nothing]) are unattested on the locked contract (only PubKeyHash/POSIXTime attested); owned by the module record; PoolState carries no attested-spelling field.
- winning_tally_result is the source's declared dummy (203-221, 213); the artifact describes the shipped dummy's effect, not a real tally mechanism.
- Net acceptance relation: strictly stronger than the source -- the artifact rejects every spend, while the source admits licensed, correctly balanced add-liquidity, remove-liquidity, swap, and upgrade spends over a pool UTxO (KRD-17).
- Syntax route not run: the ask forbids running compilers, and the base-commit route rejects the locked surface (style-guide verification note); artifact is accepted-pending-route (A6) pending the wave integration gate.

Lane uncertainties for the reviewer: opshin runtime strictness details (KeyError on absent mint/policy keys at source 42 and 341; zero-quantity mint entries) are order-dependent and not resolved here -- irrelevant to the 0b posture. The winning_tally_result dummy (203-221, comment 213) is preserved as shipped; no real tally invented. Nested constrType records inside a datum module are unattested on the locked contract (only flat PubKeyHash/POSIXTime fields attested); if the integration route rejects them, the PoolStateV1 record needs controller adjudication -- the 0b posture does not depend on it. Syntax route not run (prohibited here; base-commit route rejects the locked surface per the style guide's verification note): accepted-pending-route (A6), re-verify at the wave gate.

## cardalog

- Posture: CLG-17 rung (b) reject-all — export_validator declared, PoolAction tag-fact ladder kept, no entry clause; net acceptance strictly stronger than the source (every context rejects where the source conditionally accepts a license-gated liquidity change, swap, or tally upgrade).
- Redeemer payload matching (SwapAsset/AddLiquidity/RemoveLiquidity/PoolUpgrade fields) is a capability gap — redeemer-pattern clause heads unattested on the locked surface (CLG-15); constructor ids preserved as facts only.
- Index-based tx input read and out_ref==purpose assertion (source:620-623) plus the license-input read (:339-341) — no attested relation reads tx inputs (CU-026/CU-113 census).
- Index-based tx output read (source:625) — no relation exposes script outputs (pre-lock tx_output/2 is payee+lovelace only).
- LP mint checks exactly-n / exactly-nothing (source:35-55,404-409,492-496,538-542) — tx mint field unexposed (CU-084/CU-104/CU-108/CU-113 disposition).
- License expiry decode: token-name bytes[16:32] big-endian unsigned_int_from_bytes_big (source:326-330) — no byte-slicing/decode construct (CU-108 name-derivation gap).
- before_ext validity-range UPPER-bound vs expiry comparison (source:343-345) — no attested relation exposes the upper bound (only tx_validity_start/2 is locked, CLG-07).
- Liquidity/swap math: Fraction mul/sub/floor/ceil and the x*y=k invariant (source:137-149,361-398,453-489) — arithmetic construction beyond ground comparisons unattested (CU-025/CU-026/CU-205 census).
- Value algebra add_value/subtract_value/check_greater_or_equal_value (source:24-32,84-134,411-424,498-511,593-595) — no value form on the surface (CU-050/CU-026).
- Unchanged-address and output-datum==rebuilt-PoolState equalities (source:427-437,513-524,584-592) — addresses/output datums have no attested relations (CU-018/CU-050 sweeps).
- check_integrity (opshin.std.integrity) on redeemer and datum — no locked counterpart.
- No datum module imported: PoolState's shape (CONSTR 0; im/up params, global_liquidity_tokens, spent_for) is recorded in the header only (CU-104/CU-113 skeleton precedent).
- LD-D3 predicate/argument/determinism declarations are authority-sanctioned supplemental forms, not fixture-attested (CLG-12); artifact is accepted-pending-route per A6 — route check not run (forbidden for this lane), controller verifies.
- Upgrade leg's winning_tally_result is the source's own dummy tally (source:203-221, 'replace with actual tally logic'); translated as pinned, not repaired.
- Source is explicitly not-for-production (source:2-3,613); preserved as-is with no policy repair.

Lane uncertainties for the reviewer: Posture judgment: every leg (license gate, add/remove/swap/upgrade) rides on tx inputs/mint/outputs reads, value algebra, or fraction arithmetic, so I took CLG-17 rung (b) whole-policy reject-all, following sibling CU-104/CU-113. The unselected tag-fact ladder is CLG-17's named reject-all form and CU-017's leg precedent; a bare no-fact reject-all (CU-104 style) would be an equally acceptable spelling with identical net acceptance (all contexts reject) — the senior reviewer may prefer it. A spending-shell clause (purpose+datum head) was refused per CU-113's fail-open reasoning. The parser route was NOT run: the ask forbids parsers/compilers; the controller verifies; artifact is accepted-pending-route per A6. The source's winning_tally_result is itself a dummy (source:213); translated as pinned, not repaired.

## r29 (lane 94, ADDENDUM 16)
- Class: PARTIAL, rows=6 accepts=0/2 rejects=4/4 dflt_o1_agree=True.
- Battery: test/cardalog/corpus_batteries/CU-103-opshin-example-liquidity-pool_battery.py.
- Disclosure: Tag-facts-only reject-all artifact; 2 source-accepted AddLiquidity flows disclosed (PoolState/AddLiquidity fed schematic), 4 source rejects matched.
## r31 recorded-gap appendix (lane 90 r31 batch-07)

Four PoolAction arm obligations with ledger-traversal legs: value battery CU-103-opshin-example-liquidity-pool.prefail (CLAIM-NOT-VERIFIED at default
and -O1) proves the gap against the pre-gap form; the converted form
refuses with the located KARD-E2905 unknown-function `LiquidityPoolTransitionValid` at
check/compile (default and -O1) with no artifact shipped (battery
CU-103-opshin-example-liquidity-pool.json, CLAIM-VERIFIED). No expressible subset admits a transaction
without authorizing an unverified state transition, so no accept path is
retained.
