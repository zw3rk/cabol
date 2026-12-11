# LIMITATIONS — CU-114-steak-protocol

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Wave 3f (lane w3f-cu-114-cabol, 2026-12-09): artifact byte-identical (reject-all by policy). Battery extended 2 -> 6 rows, all verified with the approved pluc at default and -O1 (12/12 observed == expect_cabol: 0 accept, 4 reject/reject, 1 gap, 1 purpose). The 4 new wire REJECT rows pin the datum gate, the redeemer dispatch, and the keyed arm rejects. Class stays RECORDED GAP.

- Reject-all posture: every arm ends in a keyed fail-closed REJECT and no ACCEPT path exists by policy (the CU-051 shape); net acceptance strictly stronger — accepts nothing where the source conditionally accepts.
- Redeemer index fields (old/new state, old/new stake, producing-holder ref, stake_index_in_holder_list) are bound but unverified: runtime-indexed input/output/datum resolution has no probe (CBL-25); the census==1 proxy is weaker on the index legs, stronger on the census pinning.
- StakeChainV1State/CoreChainState/ProducerState constructor tags and all StakeChainParams field indices are unpinned (types.py): state datum left opaque; every params-dependent leg keyed out (stakeholder_auth_nft, auth_nft, stake_coin, register_fee, fraction_per_block, genesis_time, slot_length, slot_leader_interval, max_holders, num_slot_leaders, upgrade_approval, stakeholder_address).
- check_valid_stake_holder (111-132) not restated: holder UTxOs sit at a wallet address no datum probe reaches; owner-signature and auth-NFT custody legs keyed.
- Holder-list surgery keyed: prepend (register), remove-at-index (deregister), replace-at-index (update/mine), membership asserts, len(id)<=5 and the upper index bound — no list construction/removal/element/length primitive (CBL-25).
- compute_slot_leader/weighted_sample election (185-211), check_correct_producer (214-263) and verify_commited_signature keyed: no seeded RNG, no producing-holder reference read, no locked spelling for the committed-signature check.
- check_slot_of_tx containment (83-108) and the slot-leader-interval modulo leg (167-169) keyed on unaddressable params; only strict slot increase is restated.
- check_output_reasonably_sized(15000) (558) keyed: no output-size probe (fail-open corner; arms reject downstream regardless).
- Value-update legs (266-311) restated on the ada projection only (out lovelace >= in at the script); non-ada, non-stake-coin assets unchecked; helper semantics read from name/call sites (util.py unpinned).
- Auth-NFT mint/burn/no-mint and holder-spent census legs (494-531) keyed: the token is a params field.
- Committed-hash legs (588-595, 713-720) keyed (holder datum + list reads).
- FUNCTION INTEGER-TO-BYTESTRING(TRUE, 0, ·) is an unexercised catalogue spelling and reads bytes_big_from_unsigned_int as minimal big-endian width-0 — disclosed; mismatch fails closed (e.g. an elected value of 0 would diverge).
- Continuation reads are INLINE-datum-only: hash-datum continuations reject where the source's resolve_datum_unsafe also accepts witness datums (weaker; the CU-110 deviation class).
- slot_leader_secret and the redeemer index fields are declared bind targets with no consumer (the CU-083 no-consumer disclosure).
- Arithmetic width S9(18) COMP-5 (CBL-22) vs the source's unbounded ints; beyond-ceiling behavior out-of-spec for the surface (the CU-110 note).
- Whole-record desired-state equality is decomposed field-wise; holder_state identity (field 1) is never compared because no leg touching it is expressible — disclosed, not asserted.

Lane uncertainties for the reviewer: License is a W7 user-ruling promotion with an empty corpus record; recorded verbatim as 'unknown' in the header and disclosed in the banner. Datum-type constructor tags and the StakeChainParams field order live in types.py, which this row does not pin — no tag or field index beyond the pinned file's own constructor calls (172-182, 335-342, 463-467) is asserted, so the state datum stays opaque. bytes_big_from_unsigned_int is read as minimal big-endian (UPLC width-0) from the helper's name; util.py is unpinned. check_equal_except_ada_increase is read from its name/call sites; only the ada projection is restated. FUNCTION INTEGER-TO-BYTESTRING is in the shipped catalogue but unexercised in prior artifacts — flagged, as are the 10-element mixed bind list and data-equals on the qualified boundary ref. read-input-datum-field-* as prev-state source is precedented, not a new composition: CU-213's W3 round-2 ACCEPT reads the spent leaf's fields the same way, census-pinned (CU-081/CU-159 also read input-datum fields); flagged only for the read breadth — nine field probes off one input census. Reviewer token stays 'queued'. No parser/build run per work order; the controller verifies.

## pascard


- Lane w4c3 (Wave 4c-3 FAITHFUL, 2026-12-09): the r27 recorded-gap form is retired; The datum encoding is exact-arity: StakeChainV1State Constr 0, 6-field (types.py StakeChainV1State). The compositional surface renders the full five-arm StakeChainV1State validator (stakechain_v1.py:538-728) on the original opshin wire shape. UpgradeProtocol (stakechain_v1.py:538-541) checks the upgrade owner signature over signatories or withdrawals, pinned by rows acc-upgrade-owner-signed, acc-upgrade-script-owner and rej-upgrade-unsigned. The shared prelude resolves the linear chain input and output by index with single-input/single-output address counts and the 15000-byte serialised bounds (stakechain_v1.py:543-558), pinned by row rej-register-moved-funds. RegisterStake (stakechain_v1.py:560-603) prepends the holder with its stake-coin weight and checks fresh short ids, the holder cap, five 32-byte committed hashes, the exact register-fee value growth except ADA, and the single auth mint, pinned by rows acc-register-stake, rej-register-duplicate-id, rej-register-long-id, rej-register-fee-short, rej-register-no-auth-mint, rej-register-holder-unsigned and rej-register-too-many-holders. DeregisterStake (stakechain_v1.py:605-630) removes the indexed holder (or an absent one) with the skip adjustment, one spent and one burned auth NFT, pinned by rows acc-deregister-stake, acc-deregister-absent-holder, rej-deregister-wrong-index and rej-deregister-no-burn. UpdateStake (stakechain_v1.py:632-666) replaces the holder weight with unchanged params and value, pinned by rows acc-update-stake, rej-update-params-changed and rej-update-wrong-weight-claim. MineBlockUpdateStake (stakechain_v1.py:668-720) generates the next chain and producer states (sha2_256 over serialised previous states), elects the weighted-sample leader over the committed hashes, shifts those hashes by one, and pays the fraction-of-reserve distribution out of the chain value, pinned by rows acc-mine-block, rej-mine-wrong-leader, rej-mine-bad-secret, rej-mine-committed-shift-wrong, rej-mine-slot-not-multiple and rej-mine-value-wrong. An unknown redeemer tag rejects at the final assert (stakechain_v1.py:721-730) in row rej-unknown-redeemer. Gate 4c fixes (BF-14/BF-15): SlotOk records LoInclusive and requires the validity lower bound strictly inside the exclusive make_ex_range lower edge (stakechain_v1.py:70-80,105-108), pinned by row rej-mine-slot-lo-inclusive against acc-mine-block; ValueOk checks the StakeCoin equality explicitly so an absent-from-both-values fee entry rejects via check_equal_except_ada_increase (stakechain_v1.py:560-603), pinned by row rej-register-fee-omitted-zero-reserve against acc-register-stake; UpgradeProtocol enforces the OpShin 0-arity Constr 6 decode and BytesBig(0) yields the single zero byte of bytes_big_from_unsigned_int (opshin std/math.py). Datum resolution stays inline-only (DatumOfOut): a continuing output carrying OutputDatumHash resolvable only through the datum witness set rejects here where the source's resolve_datum_unsafe accepts, the CU-110 deviation class, narrower on rows acc-register-stake and acc-mine-block. Live battery r37-batteries/CU-114.json: 27 rows at default and -O1 through the pinned pluc, 7 accepts and 20 rejects all matching the source, with zero fail-open rows.
- (retired form, superseded w4c3) Lane l88 r27 (batch F1, verified centrally):- Lane l88 r27 (batch F1, verified centrally):
- (retired form, superseded w4c3) RECORDED GAP: Fail-open (UpgradeProtocol accepts forged flattened datums naming the attacker's key; source pins the datum via the linear state thread and whole-datum equalities); located refusal, no artifact ships
- (retired form, superseded w4c3) UpgradeProtocol honest guard UpgradeApprovalPinnedByLinearStateThread: spent datum pinned by the linear state thread (resolve_linear_input/output :546-556) and whole-datum equalities (:343, :384, :421, :477) - no input/output-by-index accessor, no datum construction or equality form (PAS-12, PAS-15(3)/(11)) [CAP:INPUT-ENUM] [CAP:OUTPUT-SCAN] [CAP:DATUM-NESTED]
- (retired form, superseded w4c3) Stake arms (constr 0-5) stay fail-closed on the 56-zero nobody const, as authored - strictly stronger, disclosed in the unit header
- (retired form, superseded w4c3) Battery refs: CU-114.prefail.json (fail-open proof vs the current compiling form, runner reports CLAIM-NOT-VERIFIED) and CU-114.json (refusal battery, rows [], claim RECORDED-GAP, runner reports CLAIM-VERIFIED)

- (retired form, superseded w4c3) Redeemer ABI deviation: two filler constructors Reserved0/Reserved1 (names invented, branches fail-closed) hold the source's unassigned wire positions 0/1 so the five source constructors keep CONSTR_ID positions 2..6; source assigns none there and opshin rejects those constructors at deserialization
- (retired form, superseded w4c3) Net acceptance relation: neither weaker nor stronger — strictly stronger on positions 2..5 (all stake operations rejected; source conditionally accepts) and on 0/1 (both reject); strictly weaker on the upgrade leg for forged flattened datums whose upgrade_approval names the attacker's key (source pins the datum via state equality the surface cannot spell)
- (retired form, superseded w4c3) UpgradeProtocol leg is partial: PubKeyCredential arm faithful (SignedBy(Datum.upgrade_approval)); ScriptCredential arm (owner_signed_tx onchain/util.py:146-147, withdrawal-map membership) dropped fail-closed — genuine state datums with script approval accepted by source, rejected here
- (retired form, superseded w4c3) Datum coarsening: StakeChainV1State (params, holder lists, chain/producer state, skip counter, spent_for) flattened to one field upgrade_approval: PaymentKeyHash (Owner union -> PaymentKeyHash); no datum equality, state-thread, or output-size check exists (PAS-15(3)/(11), PAS-12) [CAP:DATUM-NESTED] [CAP:OUTPUT-SCAN]
- (retired form, superseded w4c3) Linear state thread (resolve_linear_input/output at redeemer indices :546-556) inexpressible — no input/output-by-index accessor [CAP:INPUT-ENUM] [CAP:OUTPUT-SCAN] (PAS-12/PAS-13)
- (retired form, superseded w4c3) Slot gate inexpressible: validity range must lie inside exclusive-bounded window make_ex_range (:70-80) from genesis_time + slot_length * slot — no interval arithmetic, no upper-bound predicate [CAP:ARITH] (PAS-10, PAS-15(11))
- (retired form, superseded w4c3) Block-hash chain and slot-number gates inexpressible: sha2_256 over byte concatenation of CBOR state (:172-182), monotonicity and interval-modulo checks (:163-169) — no concat/serialise/arithmetic forms [CAP:CONCAT] [CAP:ARITH] (PAS-13, PAS-15(11))
- (retired form, superseded w4c3) Slot-leader election inexpressible: weighted_sample over holder weights seeded from block hash/slot/leader (:185-211) — no loops, functions, or randomness [CAP:LOOPS] (PAS-15(6)/(7)/(11))
- (retired form, superseded w4c3) verify_commited_signature: assert sha2_256(secret) == commited, assert sha2_256(message + secret) == signature (onchain/util.py:181-185). Producer commit-reveal inexpressible on this surface — hash equality over constructed data with no signature builtin (PAS-13) [CAP:HASH-BLAKE] [CAP:CONCAT]
- (retired form, superseded w4c3) Value/fraction accounting inexpressible: reward distribution (:266-284), register fee (:287-302), value preservation (:305-311) — floor_fraction/scale_fraction/add_value/subtract_value/check_equal_except_ada_increase (PAS-15(11)/(12)) [CAP:ARITH] [CAP:VALUE-SUM]
- (retired form, superseded w4c3) Holder-list surgery inexpressible: prepend/remove-at/update-at, membership, id<=5, max_holders, >=5 committed hashes, 32-byte lengths, hash-deque slice rotation (:314-452, :588-595, :713-720) — no list type or operators over the datum-held holder lists [CAP:DATUM-LIST] (PAS-15(9)/(11))
- (retired form, superseded w4c3) Auth-NFT mint gates inexpressible: mint/burn exactly ±1 by policy+name, no-mint check (:506-530) — PAS-11 bars invented mint accessors; evidenced MintsExactlyOne() deliberately not reused (would fabricate quantity/policy conditions under spending, CU-103/CU-104/CU-113 wording)
- (retired form, superseded w4c3) Stake-holder spend counters inexpressible (:481-503) and holder validity checks (:111-132: owner sig, auth-NFT amount==1 in referenced holder, NFT/address matches) — no input scan or token-amount lookup [CAP:INPUT-ENUM]
- (retired form, superseded w4c3) Redeemer payloads (indices, elected_slot_leader, secret, sig, aux) bind on the surface yet stay unconsumed by any policy (PAS-13); aux length gate :455-456 stays unreached.
- (retired form, superseded w4c3) Assert message strings dropped (no reject channel, PAS-07/PAS-15(4)); dead check_integrity import (:6, never called) not translated (plumbing)

Lane uncertainties for the reviewer: License: the corpus row's license record is empty/unknown for this user-ruling W7 promotion; header records `license: unknown` verbatim as directed — no invention, upgrade, or omission; promotion disclosed here per the ask. types.py/util.py (Owner union, owner_signed_tx, verify_commited_signature) were read as context at the same pinned commit aee5976e (shas d1de041e/68978a0a logged) since stakechain_v1.py imports them; provenance stays pinned to stakechain_v1.py. The enum padding (Reserved0/Reserved1) extends the CU-103 precedent's own fail-closed-landing rationale; a reviewer could prefer CU-103's literal no-pad form, at the cost of cross-wiring UpdateStake(4) onto the upgrade branch and killing the faithful UpgradeProtocol(6) leg — both directions disclosed in the header. Parse gate NOT run: the ask forbids running parsers/builds (interlock; controller verifies via `dune exec pascard -- parse`). shasum -a 256 of the source was run and matched 31b9aaab…fdd5 exactly.
- (retired form, superseded w4c3) Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(nobody), SignedBy(upgrade_approval); 7-arm constr dispatch. Verdict battery pairs-3.json CU-114 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 24 contexts.

## adabasic

- RECORDED-GAP (Wave 3a, ADDENDUM 13(3) re-verification against the open-world frontend): this unit ships no artifact. The checked-in CU-114-steak-protocol.abas is the retired v0.1.0 closed-world spelling; check and compile (default and -O1) refuse it with [ABAS-E2109] at CU-114-steak-protocol.abas:18:1 (expected CONST, TYPE, ENUM, CHOICE, FUNCTION, SUB or VALIDATOR, found 'USES').
- The unit has not been re-expressed in open-world Structured BASIC, so nothing is accepted, rejected, or fail-closed by it. The v0.1.0 capability-gap claims that used to be recorded here described the retired surface and are withdrawn; they are not evidence about the open-world surface.
- Open-world surface pins relevant to a re-expression (each compiles at default and -O1): ABA-13-foreach-ok.abas (ABA-13), ABA-20-let-arith.abas (ABA-20), ABA-20-sha2-ok.abas (ABA-20), ABA-20-value-predicate.abas (ABA-20).

## karda

- Redeemer dispatch over the five-constructor StateRedeemer union is inexpressible (KRD-15(4)); the policy is redeemer-blind and fail-closed (0b, KRD-17(b)) — net acceptance relation strictly stronger than source (admits no spend).
- The UpgradeProtocol arm's upgrade-approval signer check (538-541) is datum-reachable but holds only under that arm, so stating it redeemer-blind would over-constrain register/update/mine spends (CU-103 every-redeemer rule); rendered as contract only.
- Linear input/output resolution, single-input/single-output address asserts, and the 15000-byte output-size check (546-558; util.py:78-139) need input/output traversal and output-size views — KRD-15(5).
- Reference-input resolution of the producing holder (228-234) — reference inputs unexposed (KRD-15(5)).
- Auth-NFT mint/burn/no-mint checks (494-530; util.py:20-30) need the mint field — pre-lock only (KRD-15(6)).
- ScriptCredential owner signer leg via the withdrawals view (util.py:143-150) — withdrawal inspection unsanctioned (KRD-15(6)).
- Whole-validity-range containment in the exclusive slot interval (83-108; make_ex_range 70-80) — only the effective finite lower bound tx[`validity;`from] is sanctioned (CU-089/CU-103 precedent); the KRD-16 opshin-contains pinning never arises because no bound comparison is spellable.
- sha2_256 block-hash and commit-reveal legs (176-180, 256-263, 463-467; util.py:181-186), CBOR serialization (to_cbor/serialise_data), and byte concatenation (bytes_big_from_unsigned_int) — no locked counterparts (sha256' view is pre-lock route only). — R4BS sharpening (2026-10-13, lane R4BS): the byte views landed on the locked route (bytes[`concat(x;y)] / bytes[`slice(x;from;to)] / bytes[`len(x)] / bytes[`at(x;i)] / bytes[`int(x)] big-endian decode, over declared bytes-shaped datum fields — KRD-34 proposal); concatenation landed; bytes_big_from_unsigned_int (the encode direction) has no spelling, and sha2_256-over-CBOR stays the crypto/serialization class. The recorded decision stands as history (goal §0.7); no artifact byte changes.
- Weighted-sample slot-leader election (185-211; utils/random.py:21-35) — loops/recursion/early-return inexpressible (KRD-07/KRD-15).
- Registry list surgery (remove-at-index, slice-concat, prepend, hash rotation 713-717) and List-typed datum fields — operands unreachable and list field spellings unattested in constrType (module-record-owned).
- Scalar *, %, and floor arithmetic behind the register-fee, reward-distribution (266-284), and slot-multiple legs (167-169) — outside the attested operator set (CU-110 precedent).
- Datum structural-equality checks against the recomputed next state (314-478) need the next output's datum — unreachable from [tx;datum] (KRD-15(5)).
- Address/token-pair/fraction/owner-union/option datum field spellings (types.py:35-101) — only PubKeyHash and POSIXTime attested on the locked contract; fields declared for datum-shape fidelity only (adjudicated CU-011/CU-019/CU-144 module convention).
- Deregistration reuses the register-fee value check in the source (622-629, deregistration also pays the fee) — preserved as a stated obligation; no code rendering exists to alter it.
- Syntax route not run (prohibited by this ask): artifact is accepted-pending-route per A6; controller verifies at the integration gate.

Lane uncertainties for the reviewer: License is recorded exactly as given: unknown — CU-114 is a W7 user-ruling promotion whose corpus license record is empty, disclosed here per the ask's caveat. The syntax route was NOT run: the ask prohibits running parsers/compilers, and per the style-guide verification note locked-form artifacts are accepted-pending-route (A6) — the controller verifies the route at the integration gate; I verified only structural/self-checks (header tokens, code-line inventory, forbidden-vocabulary grep). The upgrade-approval signer leg (538-541) is datum-reachable but holds only under one arm; I applied the CU-103 every-redeemer rule and did not state it — if the controller reads that rule differently, the artifact needs revision, not the posture ladder. Reviewer stays 'queued' per A11/A12.

## cardalog

- RegisterStake/DeregisterStake/UpdateStake/MineBlockUpdateStake legs fail-closed: clause + declared-no-clause carrier each; they reject every context the source conditionally accepts — net acceptance stronger than source, nothing accepted where source rejects
- UpgradeProtocol leg expresses only the PubKeyCredential arm of owner_signed_tx (util.py:143-145) via tx_signer/2; the ScriptCredential arm (StakingHash in tx_info.wdrl keys, util.py:147-149) is dropped — no withdrawal-ledger relation on the locked surface
- Datum module types Owner-typed upgrade_approval as payment_key_hash (CU-017 convention) — an arm drop, not helper-exact: source does not fail on ScriptCredential
- check_slot_of_tx (source:83-108) open-interval containment of the whole validity range needs an upper-bound validity view plus multiplication; only tx_validity_start/2 is attested (CLG-07) — no validity fence added, not approximated by the lower-bound view (CU-145 record)
- sha2_256 block-hash chaining (source:176-181,463-467) and commit-reveal verify_commited_signature (util.py:181-186) have no hash-construction or message-signature relation (sha256_eq/2 is pre-lock preimage equality only, CLG-15)
- Slot-leader election weighted_sample (source:185-211, utils/random.py:21-38) — no arithmetic or fold over datum lists
- Multi-asset value arithmetic (register fee, reward distribution floor_fraction/scale_fraction, equal-except-ada-increase; source:266-311) — no value relation (CU-142 record)
- Auth-NFT amount scans over inputs/outputs (source:481-503) and every mint check (mint/burn exactly-one, no-mint; source:506-530) — no value/token or mint relation (CU-108/CU-084 recorded reading)
- Datum-list surgery (prepend/remove/splice), length/element bounds (max_holders, id<=5, >=5 committed hashes, 32-byte lengths), state-equality asserts over constructed next states, output-size bounds 15000 and aux<100 — no list constructs, aggregate reach, or size relations (CLG-11/CLG-15)
- Redeemer-payload fields (input/output indices, slot_leader_secret, slot_leader_sig, aux, elected_slot_leader) unreachable — no redeemer-pattern clause head attested (CLG-15); tag-only dispatch used
- resolve_linear_input/resolve_linear_output indexed resolution and sibling-output datum decodes have no locked relation; next-state datum unreachable (CLG-04)
- Datum module stake_chain_state_v1 is lane-declared pending resolvable schema products; tx_redeemer_constr/1 dispatch is pre-lock pending-route; LD-D3 directives are authority-sanctioned supplemental — artifact is accepted-pending-route per A6
- check_integrity import (source:6) never called in the pinned file — vestigial, not translated (CU-145 convention)
- No route/build check exercised in-lane (work order forbids builds/parsers/compilers); hash verified via shasum -a 256, matching the ask's pinned digest

Lane uncertainties for the reviewer: License is recorded verbatim as 'unknown' per the ask; CU-114 is a W7 user-ruling promotion row whose corpus license record is empty — the controller should carry the promotion disclosure (license neither invented nor upgraded). Datum field names/types come from same-repo types.py at the pinned commit (read-only): the pinned file's constructor calls pin arities but not names; precedent is CU-112's opshin library citations (CU-112 .clog:25,46). Owner-typed upgrade_approval typed as payment_key_hash drops the script arm (flagged in limitations). No build/parser/check route was run — the work order forbids it and the locked surface is accepted-pending-route per A6 (HARNESS.md baseline 2026-09-22); the controller verifies. Wire tags 2-6 are the dataclasses' explicit CONSTR_IDs, so wire-exact tags are source-mandated, unlike the declaration-order tags of CU-017/CU-110.

## R4RI reference-input census record (2026-10-13, lane R4RI)
The unit's reference-input-access bullets (the goal SS0.4 class;
census: 135 class bullets across 26 units this wave — seed patterns
plus the 13 hand-verified loose-spelling INs, all adjudications in the
lane report):

- adabasic #1: - RegisterStake/DeregisterStake/UpdateStake/MineBlockUpdateStake rendered fail-closed, one REJECT each (ABA-22 rung b): all four arms need index-based input/output/ref-input resolution, continuation-datum decode, and the 15000-byte output bound (:545-558) — no context projections beyond Ctx.Signers/Ctx.ValidityStart exist (ABA-08).
- karda #4: - Reference-input resolution of the producing holder (228-234) — reference inputs unexposed (KRD-15(5)).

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

## r31 recorded-gap appendix (lane 90 r31 batch-07)

Five StateRedeemer arm obligations over opaque chain records: value battery CU-114-steak-protocol.prefail (CLAIM-NOT-VERIFIED at default
and -O1) proves the gap against the pre-gap form; the converted form
refuses with the located KARD-E2905 unknown-function `StakeChainArmObligationsHold` at
check/compile (default and -O1) with no artifact shipped (battery
CU-114-steak-protocol.json, CLAIM-VERIFIED). No expressible subset admits a transaction
without authorizing an unverified state transition, so no accept path is
retained.
