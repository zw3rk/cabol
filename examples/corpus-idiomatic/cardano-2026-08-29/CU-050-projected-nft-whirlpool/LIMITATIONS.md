# LIMITATIONS — CU-050-projected-nft-whirlpool

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Mint endpoint (hololocker.ak 203-247) dropped: one tagged LINKAGE = one purpose (LD-C3); mint invocations reject at the boundary decode; the arm has no expressible leg (no cbor-serialise, no Data construction, no mint-map enumeration — CBL-25).
- Consequence: receipt-owner flows (claim burn 142; rotation burn+mint 142/150) require mint executions this artifact does not render — they reject at the mint endpoint until a companion mint entry exists.
- Partial withdraw arm fail-closed (CBL-28b; source 181-183, 266-325): the remainder output's legs (inline State datum status==Locked 283-286, adjacency 271, value split 309/313-322) are position-blind on this surface; an unchecked remainder stamped Unlocking{for_how_long:0} would claim immediately.
- Native-token conservation (355; 313-322) not restated — no asset-enumeration probe; value pinning is lovelace-only (CU-013 idiom); receipt mint quantities are the pinned exception.
- Source dict-shape patterns (lovelace-first value entries, ADA-present expects 288-306/336-348) not restated; absent lovelace reads 0 instead of rejecting.
- Whole-datum equality (259) spelled as per-field pins (owner, status tag, out_ref, for_how_long); datum fields beyond State's two are not pinned, and the output datum's root Constr tag (State = Constr 0) is unpinned — the read probe extracts fields without a root-tag check, so the tag-0 pin exists only on the input-side boundary decode (WHIRLPOOL-DATUM USAGE DATA TAG 0).
- NFT leg proxied: value-spent-of-asset(policy,name)==1 replaces the redeemer-named input's quantity_of==1 (130) — weaker on input identity, stronger on multi-input totals.
- Input census ==1 rejects txs spending several whirlpool cells; the source validates each spend separately (stronger, CU-013 disclosure).
- Unlocking output identified as the FIRST script-credential output (read probe); find_outputs_offset (252-264) accepts it anywhere — liveness loss when another script output (e.g. a rotation's State{Receipt,Locked} shell) precedes it.
- ADA conservation pooled over all script outputs vs the source's Unlocking-output-only leg (352-353) — weaker when extra script outputs carry lovelace.
- Full-withdraw address leg (357) is payment-credential-only on this surface: the read probe matches the script hash and no stake-credential probe exists (CBL-25), so outputs at this script's payment credential with a stake credential differing from the input address's pass where the source's whole-Address equality rejects (fail-open on that component).
- tx-valid-to/from return EFFECTIVE bounds (closed t, open t-1/t+1): the stored wait is one tick short and the claim fence accepts one tick early on OPEN bounds (one-tick fail-open); exact on closed; infinite bounds reject via probe error == expect Finite (164-166, 191-193).
- Owner/status/redeemer payload shapes opaque (data-constr-* destructuring); arity enforced de facto by field walks, not by the boundary decode.
- Source comments call the validity bounds slots (37, 74); on V3 the range is POSIX time — the arithmetic is preserved verbatim and the unit reading is the source's own quirk.
- Asset-name PIC X(32) WS targets are nominal (probe RETURNING value bindings), not boundary decode widths — variable-length AssetNames flow untruncated.
- Receipt policy := own script hash: the ScriptCredential(policy)=payc leg (135-137) is restated through the WS-OWN-HASH placeholder (CBL-30(3)) plus the input census; an unresolved placeholder fails closed. — R4-P2 (2026-10-13): the WS-OWN-HASH the ScriptCredential(policy) leg rests on — this placeholder is the script's OWN identity (hash/policy id) — genuinely identity, not parameterizable: SUB-PARAM-1/CBL-41 forbid the parameter channel standing in for owning-policy identity (identity arrives only from the script context, and the applied instance's hash is knowable only after apply, so no sidecar value can precede it), and the locked surface has no self-hash binding. Named residual: own-identity (FAM-2), unblocking only via a context self-hash role (queued controller decision); the accepted artifact keeps its placeholder posture as history (goal §0.7; accepted-row artifacts are byte-frozen this wave — no re-expression).

Lane uncertainties for the reviewer: Route conformance NOT verified: the ask forbids running the parser; the controller owns the parse gate. Forms with no canonical-set precedent are flagged for it: (a) ADD with a variable operand (grammar line 141 allows <operand>; FC03 exercises only literal 1); (b) whole-LINKAGE Data identifiers (WHIRLPOOL-DATUM, REDEEMER) as CALL USING operands to data-constr-*; (c) VALUE -1 on S9(18) COMP-5; (d) the condition continuation 'IS NOT EQUAL TO / TX-INDEX OF SPENDING-INFO' across lines; (e) comparing WS COMP-5 against the USAGE INTEGER leaf TX-INDEX. A6 caveat applies: the locked tagged-LINKAGE forms are expected to be rejected by the pre-lock route and must not be weakened to satisfy it. The A1 sha256 token line exceeds col 72 exactly as accepted W1/W2 artifacts do (CU-040/CU-021/CU-007 comment-area precedent).


## pascard
- Lane l88 r27 CORRECTION (overturns the C4 partial above, verified centrally): the C4 battery used the unit's remapped datum, not source-shaped data. B4's source-shaped battery proves both mandatory gap clauses at default and -O1: fail-open on the remapped ABI (Locked-reading rows) and fail-closed on true source wire data (source-accepted PKH-Unlocking rejected via datum cast).
- Lane l88 r27 (batch B4, verified centrally):
- RECORDED GAP (lane 88 r27, B4): the unit ships no artifact. The r2
  form kept only the Unlocking+PKH conjuncts (owner signature plus claim
  fence) with the status discrimination dropped, which is fail-OPEN on
  the Locked reading: a Locked-state spend with a signature and a
  satisfied fence but no Unlocking outputs, no conservation evidence and
  no finite-upper expectation is accepted by the artifact and rejected by
  the source (value-proven on source-shaped data at default and -O1, r27
  battery CU-050.prefail.json rows reject-locked-noshapes and
  reject-locked-openupper). The Unlocking+PKH conjuncts match the source
  (prefail rows accept-unlocking-pkh / reject-early / reject-nosig); the
  NFT/Receipt owner modes are unrepresentable and their evidence is
  neither demanded nor replaced.
- Honest guard: require(LockedOutputsValid(ctx.TxInfo, D.for_how_long,
  ctx.Redeemer)) after the datum cast spells the source Locked
  output-shape and conservation check (find_outputs_offset plus
  check_partial/full_withdraw_outputs, hololocker.ak:163-187,252-358).
  LockedOutputsValid has no surface predicate, so check/compile refuse
  located [PASC-EP-E008] naming it (line 152 col 11; the output operands
  are unwritable — no output scan exists — so the datum fence value and
  the redeemer stand in as shape placeholders; the refusal is the unknown
  predicate itself, independent of the operands).
- All other dropped legs stay dropped as recorded (Owner NFT/Receipt
  arms, mint validator, minimum_lock_time and ada constants —
  PAS-15(3)/(5)/(6)/(7)/(8)/(10)/(12), PAS-11, PAS-13); no key or quantity
  literal is fabricated (PAS-21(3)).

- Mint validator (hololocker.ak:203-247) unmapped: a minting purpose is a second program, which no fixture allows (CU-016 precedent); artifact keeps purpose spending. [CAP:MINT]
- Owner NFT arm dropped (:119-132): redeemer-indexed input scan plus quantity_of == 1 has no input/value access (PAS-15(6)/(8)/(12)). [CAP:INPUT-ENUM] [CAP:VALUE-SUM]
- Owner Receipt arm dropped (:134-157): own payment-credential inspection and mint burn(-1)/mint(+1) reads have no credential/mint/value access (PAS-15(6)/(12), PAS-11). [CAP:MINT] [CAP:VALUE-SUM]
- Locked arm dropped entirely (:163-187): finite-upper-bound expectation (EndsBefore upper-bound view ships per CU-136 precedent; uninstantiated on this dropped arm); Unlocking-datum construction `upper + minimum_lock_time` (arithmetic, PAS-15(11)), find_outputs_offset recursion (PAS-15(6)/(7)), partial/full-withdraw output-shape/ADA-conservation/address checks (:252-358, PAS-15(12)) [CAP:ARITH] [CAP:LOOPS] [CAP:OUTPUT-SCAN] [CAP:VALUE-SUM]
- Datum State{owner,status} flattened to State{owner,for_how_long}: Status variants and out_ref unrepresentable (PAS-15(3)/(8)/(10)); no byte-exact source datum decodes; acceptance relation stated on the artifact's re-spelled ABI. [CAP:DATUM-NESTED]
- owner field spelled PaymentKeyHash (source PKH(ByteArray)); ByteArray stays outside the evidenced field-type register (PAS-15(10)) - nominal coarsening per CU-041/CU-048.
- Redeem record redeemer (:59-64) has no enum form on this surface; its only policy use (partial/full withdraw selection) sits inside the dropped Locked arm, so the redeemer is unconstrained with no case dispatch (CU-041 precedent); PAS-18 constructor-order preservation does not apply (record, not enum).
- minimum_lock_time=300000 and empty ada_policy/ada_token_name consts (:75-79) recorded in the header, not instantiated (their only uses are dropped legs; CU-048 precedent).
- Net acceptance relation vs source (on the re-spelled ABI): matches the source's Unlocking+PKH arm; on the Locked reading neither weaker nor stronger (strictly stronger on time, strictly weaker on every dropped output-shape/conservation conjunct); NFT/Receipt owner evidence neither demanded nor replaced; mint leg unmapped entirely.
- Source-side note: the W3 row flags the repo Historical/superseded (manifest/contracts.jsonl CC-0050, "Evidence bucket") - that flag alone, not any compilation defect, is the reason the unit is treated as a model reference, not a deployment target.
- Aiken test blocks and off-chain drivers out of scope (no host-language code, A7); no UPLC or expected-answer tables embedded (A7); parse gate not run per ask (controller verifies).

Lane uncertainties for the reviewer: 1) Receipt-arm `policy` is pattern-bound in the arm itself - `expect ScriptCredential(policy) = payc` (hololocker.ak:137), the same expect-binding mechanism as :88 `Spend(own_out_ref)`, :121 `Some(nft_input_owner)`, :166 `Finite(upper)`, :193 `Finite(lower)` - so its uses at :142/:150 are in scope and the pinned source has no unbound-`policy` defect (W3 r1 correction: an earlier revision of this record wrongly claimed the pinned source does not compile as-is). The W3 row flags the repo Historical/superseded (model reference); the arm is a dropped leg, so this has no bearing on the expressed subset. 2) Surface semantics of StartsAtOrAfter on a non-finite lower bound are not spelled in the style guide; the source separately expects Finite(lower) (:193) - folded into the predicate reading, disclosed in the header. The source compares against the raw `lower` bound value (hololocker.ak:191-195, `is_inclusive` unread); under the effective-bound reading of `StartsAtOrAfter` (open b -> b+1, PAS-16 convention) the artifact's fence is one tick weaker on open lower bounds and exact on closed bounds - aligning with this unit's cabol (LIMITATIONS.md:19) and cardalog (LIMITATIONS.md:84) records. 3) Parse gate NOT run: the ask forbids running parsers/compilers (controller verifies); the shell-2 record + unconstrained-redeemer shape follows the accepted CU-041/CU-048 artifact pattern exactly. 4) The flat ABI cannot encode Locked vs Unlocking, so the time fence over-requires the Locked reading - inherent to flattening, disclosed in the header.

- Lane l88 FAM-1 port (2026-11-13): artifact rewritten from the retired route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts). Preserved checks: SignedBy(datum.owner) + StartsAtOrAfter(datum.for_how_long). Verdict battery pairs-2.json CU-050-projected-nft-whirlpool agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 12 contexts. Also: datum Integer fields are re-spelled PosixTime (locked datum records admit only PaymentKeyHash/PosixTime-typed fields, PASC-EP-E008; wire encoding is identically I(n); unread integer values stay unchecked).
## adabasic

- Minting endpoint mint (hololocker.ak:203-247, MintRedeemer :66-69, blake2b_256 token-name derivation :420-435, mint-to-output-datum checks :364-416) not rendered — MINTING CONTEXT validators spell and evaluate on this surface (probe ABA-20-minting-own.abas) but this file renders no minting arm; recorded capability gap.
- Whole spend policy fails closed: artifact accepts no spends while the source accepts well-formed lock/withdraw/claim transactions for all three owner types — net relation strictly stronger (ABA-22 reject-all).
- Datum-variant discrimination over Owner (PKH/NFT/Receipt) and Status (Locked/Unlocking) has no rendered arm (no DATUM-side CASE spelling is attested; SELECT CASE REDEEMER spells per probe ABA-08-redeemer-key-view.abas but the discrimination here is on datum) — which policy arm applies cannot be tested.
- PKH-arm signer check (:113-116) unexpressible: variant payload has no sanctioned PaymentKeyHash projection and re-typing Owner into a key field would misstate the datum (ABA-24(3)); no signer REQUIRE written.
- NFT-arm check — input lookup by OutputReference and quantity_of==1 (:119-131) — unexpressible: no transaction input/value access (ABA-08).
- Receipt-arm checks — own script credential from the input address (:135-137), mint-field burn/mint quantities (:139-150) — unexpressible: no credential, mint or datum-construction access (ABA-08/ABA-20).
- Locked-to-Unlocking transition (:163-187) unexpressible: the upper-bound fence and integer arithmetic spell in isolation (probes ABA-21-validity-end-fence.abas, ABA-20-arith-mul.abas) but the transition's operand combination (datum arithmetic plus output scan) is unrenderable; output scan is general iteration (refusing probe ABA-13-foreach.abas).
- Partial/full-withdraw output and value-conservation checks (:266-358) unexpressible: no outputs access, no value dict/list equality, no iteration (ABA-08/ABA-13).
- Unlocking claim for_how_long <= lower (:195) unexpressible: source compares slot counts; the surface has no slot-typed bound (Ctx.ValidityStart/End reads spell per probe ABA-21-validity-end-fence.abas but slot counts don't), and variant fields are undecodable (ABA-08/ABA-20).
- Redeemer Redeem (:59-64) is a single record, not variants: no SELECT CASE rendered; record-field MATCH WHEN spells (probe ABA-08-redeemer-field.abas) but the fields' consuming legs need spent-input/output/value projections that refuse (refusing probes ABA-08-ctx-inputs.abas, ABA-08-ctx-outputs.abas), so partial_withdraw, nft_input_owner and new_receipt_owner stay unread here.
- Constants minimum_lock_time=300000 (:75), ada_policy/ada_token_name (:77-79) are not rendered: Integer/key CONSTs spell (probes ABA-16-const-int.abas, ABA-16-const-bytes.abas) but cannot wire parameterized pins (FAM-2 open decision) — unrepresented.
- USES HololockerStateV1 is a campaign datum-module stand-in (no schema products resolve at base 2c2700dc); the DIM type token is the module's inner type HololockerState (module-minus-V1 — the locked fixture's normative pattern: `USES VestingDatumV1` + `DIM ClaimDatum AS VestingDatum`, CU-048 same convention), naming the source's own State type.
- Parse route not run (lane ask forbids running parsers); artifact is accepted-pending-route pending reviewer/controller verification per style guide A5/A6.

Lane uncertainties for the reviewer: Multi-purpose source: the header purpose: token records spending (the rendered endpoint) per the same-wave sibling CU-016 precedent (CU-016 under review, not accepted); the ask's purpose-preservation note could alternatively be read as wanting both purposes named — controller may adjust. PKH signer arm: chose fail-closed over re-typing the sum-typed Owner into a key-typed datum field (ABA-24(3) relocation reading); a reviewer might prefer relocation since signer membership is expressible, though the status branches stay inexpressible either way and the schema would no longer name the source datum. Unlocking claim: treated the slot-count comparison as unit-mismatched with PosixTime Ctx.ValidityStart and therefore inexpressible, not approximated. Parse route not run — the lane ask forbids running parsers/compilers — so the artifact is accepted-pending-route per style guide A5/A6. Reviewer queued; self-accept impossible by lane law.


- Check and compile (default and -O1) refuse with [ABAS-E2287] at CU-050-projected-nft-whirlpool.abas:134:22 (ledger diagnostic; r29 B4 record).

## karda

- A minting combinator is sanctioned on the locked surface (KRD-27, R3-MK lane merged 2026-10-08; KRD-15(2) minting half retired): the source's mint endpoint (hololocker.ak:203-247) stays kept as contract text (recorded gap stands), no minting entry stated or exported (CU-084/CU-201 disposition); header records the source's dual spending/minting purpose — re-derivation against the landed boundary is open, not pursued in this lane.
- The combinator passes no redeemer (KRD-15(4)): the source's Redeem (partial_withdraw, nft_input_owner, new_receipt_owner, hololocker.ak:59-64) never reaches the policy; partial/full withdrawal dispatch (:181-186), the NFT input hint (:121), and the successor receipt name (:145) are inexpressible.
- Datum fields owner and status are sum-of-constructors variants with no single-tag constrType spelling: HoloLockerStateV1 owns both structures and the policy reads no datum field (CU-040 Status / CU-016 isSealed precedent); gap recorded.
- In-policy constructor dispatch over the owner variant is inexpressible (KRD-15(4), KRD-07): the PKH signature leg (hololocker.ak:114) is membership in form but its operand sits inside the unreadable owner variant; no unconditional surrogate is written (it would state a rule the source lacks for NFT/Receipt owners).
- Ledger traversal views unsanctioned (KRD-15(5)/(6)): find own/NFT input (:99-100,123-127), continuation-output inline-datum search (:178-179,252-264), ADA and native-asset conservation with min-UTXO tolerance (:266-325,327-358), address equality (:324,357), mint-field quantities (:139-142,150), and the script-credential check (:135-137) are all kept as contract, not code.
- No finite upper-bound validity view (KRD-15(6)): the Locked branch's expect Finite(upper) (:164-166) is inexpressible; the Unlocking branch's lower-bound check is also unreferenced because for_how_long is unreadable and unconditional lower-bound-view access would add a rejection the source's Locked path does not make (:160-187).
- Posture KRD-17(b) fail-closed: the policy returns 0b and never admits; net acceptance relation against the source is strictly stronger - it rejects every transaction, accepting nothing the source accepts and nothing it rejects.
- Constants minimum_lock_time=300000 (:75), ada_policy/ada_token_name="" (:77-79) and the cbor.serialise/blake2b_256/bytearray.push receipt-name scheme (:231,420-435) have no locked construct; preserved in the contract text only.
- Datum module HoloLockerStateV1 is described and imported but not written (controller owns the product datum library; one-file lane interlock I-6).
- Not run: dune exec karda -- check (prohibited for this lane; controller verifies). Per the style guide's verification note the route still rejects the locked surface at this base commit, so the artifact verifies per A6 accepted-pending-route at the wave's integration gate.

Lane uncertainties for the reviewer: Header purpose 'spending/minting' follows the CU-016 dual-purpose precedent; the controller may prefer a single label (header-only change). Datum module name HoloLockerStateV1 with inner type State follows the CU-040 VaultStateV1 precedent for a source datum named State; the product module itself is controller-owned. The no-validity-view choice rests on the documented view semantics (rejects infinite lower bounds on access, authority lines 977-981) plus the source's Locked branch never reading its lower bound (:160-187); a reviewer could instead accept unconditional lower-bound access as a disclosed stronger constraint - I chose not to add conditions the source does not state. Whether a datum module could type the two variant fields via nested constrTypes is unattested in every authority read; recorded as a gap, not attempted. dune exec karda -- check was not run (lane law forbids compiler runs; controller verifies).

## cardalog

- Mint validator unmapped (hololocker.ak:203-247; MintTokens{total}/BurnTokens 66-69): no minting purpose constructor on the locked surface (a would-be minting_script/1 is unattested in every canonical .clog, CU-016 disposition); no clause accepts any minting-purpose context - fail-closed (CLG-17(b)) where the source conditionally accepts.
- Owner=PKH + Status=Locked leg fail-closed (hololocker.ak:163-187): finite upper-bound read, arithmetic datum construction `for_how_long: upper + minimum_lock_time`, recursive find_outputs_offset output scan (252-264), and partial/full-withdraw output-shape, ADA-conservation and address-equality checks (266-358) need outputs, output datums, values, addresses and arithmetic - no attested relations (CLG-15).
- Owner=NFT leg fail-closed (hololocker.ak:119-132): redeemer-indexed input lookup and quantity_of == 1 need tx inputs and value algebra - no attested relations.
- Owner=Receipt leg fail-closed (hololocker.ak:134-157): payment-credential inspection and mint-value reads (burned -1, minted +1 receipt, redeemer.new_receipt_owner) need credential and mint access - no attested relations.
- Redeemer record fields partial_withdraw/nft_input_owner/new_receipt_owner (hololocker.ak:59-64) stay unbound (_Redeemer): they feed only the dropped checks (CU-019 redeemer-payload precedent, CLG-15).
- Constants minimum_lock_time=300000 (hololocker.ak:75) and empty ada_policy/ada_token_name (hololocker.ak:77-79) recorded, not instantiated: the dropped legs are their only call sites.
- Open lower bound at L normalizes to L+1 under tx_validity_start/2, so open@(for_how_long-1) is accepted where the source's raw `for_how_long <= lower` rejects it - one-tick slack; locked surface exposes no closed/open distinction (CLG-15; CU-112 recorded slack).
- Datum module hololocker_datum_v1 (state/2, owner_pkh/1, owner_nft/2, owner_receipt/1, locked/0, unlocking/2) is this translation's schema spelling; datum schema modules are not resolvable products at the campaign base commit - accepted-pending-route (A6, CLG-15).
- Constructor names owner_pkh/owner_nft/owner_receipt deviate from exact source lowercase (PKH/NFT/Receipt) to avoid colliding with the LD-D4 pkh/1 identity constructor; mapping disclosed in the header.
- Source PKH(ByteArray) owner bytes typed payment_key_hash (nominal coarsening; used only in the signer comparison, CU-041/CU-112 precedent).
- Source own-input lookup (hololocker.ak:99-100) not spelled: structural, and its policy consumers (in_address, in_value) live only in dropped legs; the purpose's own out_ref is the checked named ignore _TxOutRef (LD-D1).
- Net acceptance relation (CLG-17): on Owner=PKH + Status=Unlocking, matches the source on closed lower bounds and is weaker by the one-tick open-bound slack above; on every other owner/status pair and the mint purpose, strictly stronger (rejects where the source conditionally accepts); accepts nothing further that the source rejects.
- No check/compile run from this lane (ask bars builds/parsers; controller verifies): locked forms fail today's check route per HARNESS.md baseline 2026-09-22 (exit 1, CLOG-LC2-E-PARSE) - accepted-pending-route (A6).

Lane uncertainties for the reviewer: 1) Purpose token 'minting+spending' follows the same-wave CU-016 convention for multi-validator sources; the unit's pascard sibling records 'purpose: spending' - left for controller per-unit reconciliation. 2) Whether the future schema product accepts the three-level head nesting (just -> state -> owner_pkh/unlocking) is unverifiable from this lane (the route rejects locked forms; A6) - no canonical fixture nests three levels, though CU-017 dispatches on datum variants at two. 3) The source treats validity bounds as slots (hololocker.ak:37,74); the locked validity view is unit-agnostic and the translation compares bound-to-bound without conversion, so the source's unit comment survives only as header prose. 4) Constructor names owner_pkh/owner_nft/owner_receipt (vs exact lowercase PKH/NFT/Receipt) avoid the LD-D4 pkh/1 collision; one-to-one mapping disclosed in the header.


## r34 battery appendix (lane 90 r31, recorded gap)

- Value battery r34-batteries/CU-050-projected-nft-whirlpool.prefail.log run against the pre-gap in-repo form: CLAIM-NOT-VERIFIED at default and -O1 (the gap proof; the pre-gap form rejected every spend (0b), including the PKH-owner Unlocking claim the source accepts).
- Converted form refuses: r34 battery r34-batteries/CU-050-projected-nft-whirlpool.log (expect_compiles false, refusal KARD-E2905 unknown function `HoloLockerUnlockingChecks`) CLAIM-VERIFIED; no artifact ships at check/compile default/-O1.
- Missing surface: output/value/credential/upper-bound traversal (owner dispatch, continuation datum, conservation).
