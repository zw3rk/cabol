# LIMITATIONS — CU-097-mesh-swap

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- Swap arm fails closed: exactly-one-script-input check (inputs_at singleton match, the source's double-satisfaction guard, swap.ak:41-46) - no transaction input access on the locked surface (ABA-08).
- Swap arm fails closed: script-input value >= datum.to_provide (get_all_value_from + value_geq, swap.ak:51-53) - no value predicates/algebra (ABA-20).
- Swap arm fails closed: outputs-to-initiator value >= datum.to_receive (get_all_value_to + value_geq, swap.ak:48-50) - no output/value access (ABA-08/ABA-20).
- Cancel leg datum field narrowed from Address to PaymentKeyHash (swap.ak:21,57) - matches the source's address_pub_key expect-Some restriction; script-address initiators reject at datum decode instead of at the expect (documented deviation, not silent).
- MValue = Pairs<PolicyId, Pairs<AssetName, Int>> (swap.ak:17-18) exceeds the manifested in-file TYPE pin (flat types spell per probe ABA-20-infile-type.abas); bundle fields are carried by the presumed SwapDatumV1 schema module and never inspected here.
- Redeemer selection is bare-name SELECT CASE per LD-A4; constructor indices (Cancel=0, Swap=1, declaration order swap.ak:24-27) are pinned only in the presumed schema module.
- Non-spend else(_) { fail } (swap.ak:63-65) is realized by the SPENDING purpose constraint plus CASE ELSE (CU-005 precedent).
- Aiken use imports (swap.ak:1-15) and pub type declarations (swap.ak:17-27) not translated; datum type comes from USES SwapDatumV1 (A3 single-surface law).
- Aiken mocktail test block (swap.ak:68-184) not translated - off-chain test harness, not on-chain policy.
- Net acceptance relation: strictly stronger than the source - Cancel identical for pub-key-initiator datums, every source-acceptable Swap rejected (ABA-22 fail-closed rung b).
- Parse route NOT run (work order forbids lane builds/parsers; controller verifies) - expected accepted-pending-route at campaign base 2c2700dcc per style guide A5/A6.

Lane uncertainties for the reviewer: 1) USES SwapDatumV1 follows the fixture's VestingDatumV1 schema-module convention (CU-017/CU-047 precedent); no in-repo schema exists, so the exported type/variant spellings are presumed resolvable by the target interface. 2) The Address->PaymentKeyHash narrowing's decode behavior for script-address initiators (reject at DIM vs source reject at the address_pub_key expect) depends on that presumed schema; net acceptance is unchanged (both paths reject) but the reviewer should confirm. 3) CASE labels select by name per LD-A4; constructor indices (Cancel=0, Swap=1 by declaration order, swap.ak:24-27) live only in the presumed schema module. 4) Parse route not run - the work order forbids lane builds/parsers; controller verifies; locked-surface artifact expected accepted-pending-route at campaign base per style guide A5/A6.

- Check and compile (default and -O1) refuse with [ABAS-E2288] at CU-097-mesh-swap.abas:60:22 (ledger diagnostic; r29 B4 record).

## cabol

- Swap redeemer leg fails closed (REJECT BECAUSE): accepting it unverified would let any transaction consume the escrowed swap funds (CBL-28 rung b).
- is_only_one_input_from_script, find_input, inputs_at inexpressible: no input-address resolution, no address equality, no dynamic list-length count (CBL-25); TxInfo field 0 left FILLER opaque.
- is_token_unlocked and is_proceed_paid inexpressible: no multi-asset value aggregation or value-map introspection (CBL-25); TxInfo field 2 left FILLER opaque (CU-047 recorded the same gap pair).
- Datum to_provide/to_receive (MValue = Pairs<PolicyId, Pairs<AssetName, Int>>) carried as opaque USAGE DATA leaves; no value-map type exists on the locked surface.
- Instance model: source initiator is a full Address; artifact declares PIC X(28) USAGE PAYMENT-KEY-HASH (address_pub_key's only success path, disclosed in banner; CU-017 precedent); a script-credential initiator rejects at decode, matching the source's expect failure on the Cancel leg.
- Redeemer constructor tags assumed declaration order (Cancel=Constr 0, Swap=Constr 1); not verified against a compiled payload.
- Validity-range TxInfo field 7 declared FILLER (source has no time policy), matching accepted CU-047 convention.
- Net acceptance relation: strictly stronger than the source; Cancel accept set identical to the source's only Cancel success path, every source-accepted Swap rejected, no source-rejected transaction accepted.
- Parser/compile check not run (ask forbids running parsers; controller verifies) - parse behavior of the locked forms on the pre-lock route not exercised by this lane.

Lane uncertainties for the reviewer: Aiken constructor numbering for SwapRedeemer assumed to follow declaration order (Cancel=0, Swap=1); not independently verified against a compiled Plutus payload. The aiken-workspace-v2 dialect's Input carries `.output` (resolved inputs), so TxInfo field 0's element shape (resolved Input vs bare TxOutRef) is dialect-ambiguous; the artifact keeps that field opaque, so the gap record holds either way. Cancel-leg equivalence for a script-credential initiator relies on LD-C3's atomic decode-reject matching Aiken's `expect` failure. Parser acceptance not run: the ask forbids running parsers/builds; the controller verifies. Per the style guide's A6 caveat, the locked forms (USAGE DATA TAG, OPTIONAL, EVALUATE MATCHING, qualified VALIDATE SIGNATURE) are expected to be rejected by today's pre-lock route.

## cardalog

- Swap-leg own-input resolution (find_input + own_input.output.address, swap.ak:39-40) has no locked-surface relation - capability gap (CLG-15), not translated.
- Swap-leg exactly-one-input-from-script double-satisfaction guard (inputs_at matching [_], swap.ak:41-46) inexpressible - capability gap.
- Swap-leg to_provide coverage of script inputs (get_all_value_from |> value_geq(from_asset_list(to_provide)), swap.ak:51-53) inexpressible - capability gap.
- Swap-leg to_receive payment to initiator (get_all_value_to |> value_geq(from_asset_list(to_receive)), swap.ak:48-50) inexpressible - capability gap.
- Net acceptance relation (CLG-17): weaker than the source on the Swap leg - a Swap-tag spend over any present, well-formed datum is accepted with none of the source's value guarantees; equal on Cancel.
- initiator Address typed as payment_key_hash in the datum module (CU-017/CU-094 precedent) fail-closes non-pubkey-initiator datums on both legs where the source checks only on Cancel (swap.ak:57) - disclosed trust-model narrowing.
- Redeemer tag numbers follow source declaration order (Cancel=Constr 0, Swap=Constr 1, swap.ak:24-27), so tag numbering is inverted relative to the source's when-arm order (Swap first); clause order follows the when-arms.
- Mocktail/vodka test harness (swap.ak:68-184) is off-chain scaffolding, not on-chain policy - untranslated (CU-094-consistent scope).
- Source states no validity-interval constraint; none added.

Lane uncertainties for the reviewer: vodka 0.1.0-beta helper internals (get_all_value_from/to, value_geq) are not vendored in the corpus checkout; the header describes them from source usage (swap.ak:48-53), not vodka source. Tag numbering Cancel=0/Swap=1 assumes Aiken declaration-order Constr assignment, the convention accepted siblings (CU-017/CU-094) used. The payment-key-hash typing of initiator fail-closes Swap-leg datums whose initiator is not a plain pubkey address; the source's Swap path never reduces initiator (output-address comparison only), so this is a disclosed schema-level narrowing that accepted precedents carry in the same shape. swap_datum_v1 and tx_redeemer_constr are named locked-surface imports, not yet resolvable product libraries at the base commit - A6 accepted-pending-route applies; today's checker route is expected to reject (style guide Read-first 1).

## karda

- Redeemer dispatch (Swap|Cancel, swap.ak:24-27,37) has no locked-surface form (KRD-15(4)): the Cancel signer guard applies to every spend -- net acceptance relation neither weaker nor stronger (rejects unsigned Swap spends the source accepts; admits initiator-signed spends the source admits only as Cancel).
- Single-script-input anti-double-satisfaction leg (inputs_at + one-element match, swap.ak:41-46) is a transaction-input traversal with no sanctioned TxInfo view (KRD-15(5)) -- dropped, no surrogate.
- to_provide coverage leg (get_all_value_from value_geq, swap.ak:51-53) is a value traversal -- dropped, no surrogate.
- to_receive proceeds leg (get_all_value_to value_geq over tx.outputs, swap.ak:48-50) is an output/value traversal -- dropped, no surrogate.
- initiator narrowed Address->PubKeyHash (address_pub_key expect, swap.ak:57): datums with script-credential initiator addresses are unrepresentable; the source holds them via Swap only (its Cancel arm always fails for them).
- MValue nested association types (Pairs<PolicyId, Pairs<AssetName, Int>>, swap.ak:17-18) have no attested locked constrType field spelling (only PubKeyHash/POSIXTime attested); SwapDatumV1's module record owns the spelling, gap recorded (KRD-14/KRD-15).
- key_signed over tx.extra_signatories is spelled as membership over the locked TxInfo's documented signatories view (KRD-10); the source's extra_signatories field name itself has no locked view.
- Source's mocktail test section (swap.ak:68-184) is test-fixture code, not on-chain policy -- not translated.
- R1 K4 terminal state (recorded-gap, 2026-10-07): the Cancel guard reads datum key `initiator` (the mesh datum's Address field, narrowed to PubKeyHash per the banner relocation above), and the installed SwapDatumV1 record declares exactly the mined CU-056 12-field set {beacon_id, pair_beacon, asset1_id, asset1_name, asset1_beacon, asset2_id, asset2_name, asset2_beacon, asset1_price, asset2_price, prev_input, expiration} -- the mesh shape is recorded only as this module's alternate with "no separate field list pinned", and no installed module declares `initiator`. No declared field could stand in without substituting a different policy slot (the signer key is not any byte field of the CU-056 shape), so KRD-06's located unknown-key refusal is CORRECT. Unblocking stage: a queued controller decision extending the mined module set (src/family_datums/, outside every FE lane's ACL) with the mesh SwapDatum shape mined from this unit's banner {initiator: PubKeyHash; to_provide; to_receive}; until then the artifact stays refused on the current route (`karda check` re-run 2026-10-07: exit 1, KARD-E2826 at line 88).

Lane uncertainties for the reviewer: vodka_* helpers are outside the corpus snapshot; semantics read from call sites (same disclosure as sibling CU-094). Exact get_all_value_from/from_asset_list multiset semantics assumed from call-site shape only. The unit's CABOL sibling records posture 'strictly stronger' (that surface has redeemer dispatch; Swap fails closed, CBL-28); karda's locked surface has no redeemer dispatch (KRD-15(4)), so its initiator-signature guard applies to every spend and the net relation is 'neither weaker nor stronger' -- a per-language capability difference, flagged for controller reconciliation (KRD-18). Syntax route NOT run: the ask forbids builds/parsers/compilers, and the style guide's verification note records the base-commit route rejects the locked surface anyway -- A6 accepted-pending-route applies (verified checks this session: source sha256, header token order, ASCII/tab purity).

## pascard
- Lane l88 r27 (batch C6, verified centrally):
- RECORDED GAP (lane 88 r27, C6): the unit ships no artifact. fail-open Swap arm: the corpus Swap reads to_receive as a lovelace-only Integer floor and drops the one-script-input and token-unlocked conditions (swap.ak:41-54) -- a token-unpaid double-satisfaction Swap the source rejects is accepted; the unit refuses instead of shipping the divergent corpus form.
- exactly-one-script-input condition (:41-46) inexpressible -- no input enumeration or counting (PAS-15(6)) [CAP:INPUT-ENUM].
- token-unlocked condition get_all_value_from(inputs_from_script) >= to_provide (:51-53) inexpressible -- no own-input value lookup (PAS-15(8) FindOutput family); to_provide stays declared but unconsumed [CAP:VALUE-SUM].
- MValue (Pairs<PolicyId, Pairs<AssetName, Int>>) reduced to Integer lovelace-only fields -- no list/pair/map types (PAS-15(9)) or Value ops (PAS-15(12)); multi-asset quantities unexpressible. [CAP:DATUM-LIST] [CAP:VALUE-SUM]
- initiator Address retyped PaymentKeyHash (CU-029/CU-094 precedent).
- Aiken mocktail/vodka test blocks (:68-184) off-surface, nothing translated.
- Honest guard: require(SwapInputsLockedAndSingle(ctx.TxInfo, D.to_provide, D.to_receive)) in the Swap arm spells the source's single-input plus token-unlocked check (:41-54); no key is fabricated.
- faithful Cancel arm (SignedBy initiator, :56-59) kept byte-identical -- the refusal trips only on the Swap arm gate.
- parse stays exit 0 (route-sweep compatibility); no artifact is written by check or compile.
- Net acceptance relation vs source: the unit accepts nothing (no artifact ships); the recorded cost is the unit's liveness (the source-accepted paths unreachable on the refused form). Review sets the posture (PAS-19).

- MValue (Pairs<PolicyId, Pairs<AssetName, Int>>) reduced to Integer lovelace-only fields: no list/pair/map field types (PAS-15(9)) or Value ops (PAS-15(12)); multi-asset quantities unexpressible. [CAP:DATUM-LIST] [CAP:VALUE-SUM]
- Swap leg is_only_one_input_from_script (swap.ak:41-46) dropped: input enumeration and counting have no surface form — the double-satisfaction guard is unenforceable. [CAP:INPUT-ENUM]
- Swap leg is_token_unlocked (swap.ak:51-53) dropped: consumed-script-input value lookup (find_input + get_all_value_from, FindOutput family, PAS-15(8)) has no surface form; to_provide kept in datum but unconsumed. [CAP:INPUT-ENUM] [CAP:VALUE-SUM]
- Proceeds floor checks the Lovelace component only: source demands full multi-asset coverage of to_receive via value_geq over from_asset_list (swap.ak:48-50).
- initiator Address → PaymentKeyHash: staking-credential half dropped; source address_pub_key rejection of non-payment-key initiator datums becomes structurally unrepresentable (CU-029/CU-094 precedent).
- Net acceptance relation (stated in header): Cancel exact on expressible datums; Swap strictly WEAKER than source (drops the two input conditions, lovelace-restricted proceeds floor); missing datum still rejects at binding.
- Aiken mocktail/vodka test blocks (swap.ak:68-184) off-surface: no PasCard test form; nothing translated from them.
- No validity-interval constraint exists in the source and none was added (PAS-16 pinned-helper mapping N/A — no time fence).
- Parse gate NOT run by this lane (lane law L-4, ask non-goals): controller verifies; parse precedent is CU-094 (identical shell and forms).

Lane uncertainties for the reviewer: ValuePaidToAtLeast's evidence (FC05 vault.pascard:19) types minimum as Integer, so I read it as lovelace-only and recorded the MValue reduction accordingly; if its compiled semantics cover native tokens the reduction overstates the gap — unverifiable by this lane (L-4, no route run). Whether ValuePaidToAtLeast sums all outputs to the payee (as get_all_value_to does) or checks a single output is likewise unverified here; the header states the source condition, the review/controller route decides. Case textual order follows the declared type order (Cancel first) rather than the source when-block order (Swap first); dispatch is exhaustive so behavior-neutral, but a reviewer could prefer source-when order.
- Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(initiator); 2-arm constr dispatch. Verdict battery pairs-4.json CU-097 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 16 contexts.