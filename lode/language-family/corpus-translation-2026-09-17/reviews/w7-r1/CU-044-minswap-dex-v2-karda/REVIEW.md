# Senior review (W7 round 1) — CU-044-minswap-dex-v2 × karda

**VERDICT: ACCEPT** (accepted-pending-route: a6_confirmed = true and the pre-lock route rejects
the locked surface) — zero blocking findings across all six rubric classes; three non-blocking
observations recorded at the end.

- unit_id: CU-044-minswap-dex-v2
- language: karda
- artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-044-minswap-dex-v2/CU-044-minswap-dex-v2.karda
- artifact sha256 (verified this session): 2f6c6f0af501f4a0bd6fa3dee07ef9cc4de1ace6311c9b3e1f80d2a976c83e8d (matches the ask and coverage.jsonl:644); working tree clean for the unit dir (`git status --porcelain -- <unit dir>` → empty; introduced by campaign commit 0851e64b7) — the reviewed bytes are the committed bytes
- corpus source: repositories/minswap/minswap-dex-v2/c3293ad43579/validators/pool_validator.ak under the corpus checkout; sha256 verified this session: f6a2d12ff5ce1e6f785b5197e349cab86993164224e264b5a440dc6f0bb382b4 (matches the ask, SOURCE.md:10, artifact :6); read IN FULL (391 lines)
- reviewer: model GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3), fresh context, reasoning max — review provider per the user's 2026-09-28 fourth substitution after the Kimi allowance was exhausted (CLAUDE.md); date 2026-09-30 (as directed by the review ask); campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (verified real: `git rev-parse --verify 2c2700dcc…^{commit}` → 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f); W7 review round 1 (campaign plan T-21)
- rubric: lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md (six classes, verdict law, §5 surface-baseline caveat)
- style authorities: sections/karda.md (KRD-01..KRD-19), test/family/locked_fc01/family_vesting_claim.karda (read IN FULL this session; sha256 verified = ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153, the style-guide pin), PHASE8-DESIGN-ACTIONS.html (sha256 verified = 454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4, the style-guide pin; the KRD-14 extension-sanction region confirmed at authority line 962), examples/family/contracts/ FC00–FC07 (pre-lock layer per KRD-01; not the target surface)
- precedent context: CU-110-opshin-example-pool-validator × karda (w4-r1 REVISE → w4-r2 ACCEPT accepted-pending-route) is the near-isomorphic accepted precedent — same PoolDatumV1 module convention, same constant-0b fail-closed posture, same combinator/export skeleton; CU-013/CU-016 karda (w3 ACCEPT) and CU-019 karda (pilot ACCEPT) established the same posture earlier
- bias control: the translator self-report was neither requested nor seen; SOURCE.md/LIMITATIONS.md were assembled by the controller from that self-report and every claim in them I could test was audited against reality; none was credited as proof

## Class 1 — Fidelity (blocking): PASS

The source file declares two parameterized validators; the artifact translates the spending
face (`validate_pool`, source 22-138) and records the withdrawing face
(`validate_pool_batching`, source 141-391) as an unspellable gap with no registered entry —
the dual-purpose rule the ask states: judge the recording, not the gap. The recording is
complete and accurate.

- **Spending face traced end to end.** Purpose binding `Spend(pool_input_ref)` (source 31-32)
  mapped to the combinator's call-site purpose and spent-input identity (artifact :135-140,
  :234-238); the three redeemer legs Batching (34-38), UpdatePoolParameters (39-93),
  WithdrawFeeSharing (94-136) each carry their full obligation set in the artifact banner
  (:37-79) and policy comments (:210-230) — I verified the line-level citations against the
  pinned source: find_input at 49, pool address at 50-51, global-setting read at 52-56,
  authorizer selection at 63-68, the four conjuncts at 69-92, zero-mint at 84 and 128,
  fee_sharing_taker at 112. All exact.
- **Sibling-file obligation claims verified against the corpus checkout** (the pinned
  source-path delegates to amm_dex_v2 helpers; every audited claim checked true):
  - types.ak: PoolDatum has exactly the ten fields in the order and with the types the
    artifact banner states (:174-181) — pool_batching_stake_credential, asset_a, asset_b
    (Asset = policy_id + asset_name), total_liquidity, reserve_a, reserve_b,
    base_fee_a_numerator, base_fee_b_numerator, fee_sharing_numerator_opt (Option<Int>),
    allow_dynamic_fee (Bool); PoolRedeemer = Batching | UpdatePoolParameters{action} |
    WithdrawFeeSharing; PoolBatchingRedeemer = batcher_index, orders_fee, input_indexes,
    pool_input_indexes_opt, vol_fees; UpdatePoolParametersAction order
    UpdatePoolFee/UpdateDynamicFee/UpdatePoolStakeCredential; GlobalSetting carries batchers,
    pool_fee_updater, fee_sharing_taker, pool_stake_key_updater, pool_dynamic_fee_updater,
    admin — the artifact's authorizer mapping (63-68) matches.
  - utils.ak (line numbers via `grep -n`): pool NFT #"4d5350" at :23, global-setting NFT
    #"4d534753" at :29, base-fee bounds [5, 2000] at :37/:40, fee-sharing bounds
    [1666, 5000] at :58/:61, min_pool_ada 4500000 at :63 — all cited exactly by the banner
    (:46, :61, :65-66, :78-79).
  - pool_validation.ak: get_and_validate_global_setting (:19-56) is the reference input paid
    by ScriptCredential(authen_policy_id) holding exactly 1 authen/global-setting token with
    an inline GlobalSetting datum — as the banner states (:43-48); has_only_pool_and_author
    (:536-576) = exactly one pool input + every input key-witnessed, pool, or author's script
    (:55-57); validate_update_pool_parameters per-action pins — UpdatePoolFee preserves
    stake/assets/liquidity/reserves/dynamic-fee flag + address with both fee numerators in
    [5,2000] and fee sharing None or [1666,5000]; UpdateDynamicFee preserves every datum
    field and address; UpdatePoolStakeCredential is `pool_in_datum == pool_out_datum`
    verbatim at :332 — as the banner states (:62-70); validate_withdraw_fee_sharing's
    earned-sharing equation (pool out value = pool in value + (datum reserve − value
    reserve) per side, ADA side netting min_pool_ada) at :388-421 — as the banner states
    (:73-79); get_trading_fee_numerator (:454-484) = base + vol when allow_dynamic_fee and
    Some, vol in [0,200], total in [5,2000] — as the banner states (:104-106).
  - order_validation.ak: validate_order_receiver (:1196-1215) = address equality plus, for a
    script receiver, ExtraOrderDatum matched via EODNoDatum/EODDatumHash/inline
    blake2b_256(serialise_data) (:1184-1194) — as the banner states (:118-121);
    validate_swap_multi_routing_order (:1109+) takes asset in/out from the first/last
    routing directions — as the banner states (:127-128).
  - The withdrawing-endpoint obligation map (:81-133) matches the pinned source line-for-line
    on every element I checked: WithdrawFrom(stake_credential) at 151-154, redeemer fields at
    166-172, batchers at 173-178, time approximation at 179-180, batcher_address at 184,
    expect-and at 185-197, pool/order filters at 199-238, index math at 243-255, single-pool
    arm 258-295 (all order types except SwapMultiRouting; singleton vol_fees), `[] -> False`
    at 296, multi-pool arm 297-388 (singleton order + order_fee; conjunct block 327-355 incl.
    max_batcher_fee > 0 at 329, 0 < order_fee <= max at 331-332, expiry fence at 340-344,
    lp-asset match at 346, minimum_receive > 0 at 348, count == routings at 350, unique
    indexes at 352, <= 3 pools at 354; total-liquidity pin REQUIRED at 374).
- **No silent simplification.** The fail-closed `0b` body (artifact :231) is the KRD-17
  rung-(b) posture with its justification stated: redeemer boundary-invisibility
  (KRD-15(4)), every leg needing unsanctioned views end to end (KRD-15(5)-(6)), the one
  nominally expressible form (PAMSignature membership over extra_signatories) unreachable
  because its pkh operand lives in the GlobalSetting reference-script datum, and no surrogate
  rule permitted (artifact :149-158). The net-acceptance relation is stated with the correct
  direction — "strictly stronger than the source … empty acceptance set, liveness loss only"
  (artifact :191-201; LIMITATIONS.md karda :55) — the exact direction the CU-110 w4-r1 F1
  review forced into the campaign convention; applied correctly here.
- **Parameter relocation disclosed.** authen_policy_id relocates into the datum module
  record as appended field authenPolicyId per the KRD-19(3) default, disclosed as an
  instance/trust-model change with the 11th-field decode consequence on real 10-field
  Minswap pool datums spelled out (artifact :160-171; LIMITATIONS.md karda :61). The
  withdrawing endpoint's own parameters (authen_policy_id, pool_payment_cred) are disclosed
  as carrier-less because that endpoint takes no datum (LIMITATIONS.md karda :62; verified —
  source :148-150 shows only redeemer + context parameters).

## Class 2 — Surface legality (blocking): PASS

Every form in the artifact is sanctioned; nothing invented, no cross-language leakage, no
pre-lock forms:

- Slash comments and the 12-key provenance block (artifact :1-12) — KRD-02; same shape as
  the accepted CU-110 header.
- `imports:`PlutusV3`PoolDatumV1;` (artifact :203) — KRD-03(1); isomorphic to the fixture's
  `imports:`PlutusV3`VestingDatumV1;` (fixture :2). The PoolDatumV1-from-installed-module-set
  convention is the adjudicated CU-011/CU-019/CU-103/CU-144 module convention, accepted most
  recently as CU-110 w4-r2 ACCEPT with the identical wording and the identical
  `PoolDatumV1.PoolDatum` reference shape.
- `poolLogic:{[tx;datum] … 0b };` (artifact :209-232) — KRD-03(2); matches the fixture's
  lambda shape (:3-7) including the ` };` closing. The body contains only comments and the
  Boolean atom `0b` (KRD-12). The constant-Boolean-result policy is the KRD-15(8)
  "confirm with review" case: this review confirms it, and the campaign has already
  adjudicated it repeatedly (CU-019 pilot, CU-013/CU-016 w3, CU-110 w4-r2 — all ACCEPT with
  the same `0b` body).
- `compiledValidator:PlutusV3.spendingValidator[PoolDatumV1.PoolDatum; poolLogic];`
  (artifact :242-245) — KRD-03(3); isomorphic to fixture :10-13.
- `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` (artifact :248) —
  KRD-03(4)/KRD-05; verbatim the fixture's :16 form.
- No percent comments, no `plutus: v3` preamble, no `on Tag:` dispatch, no dot paths, no
  ledger-traversal views, no mint/redeemer inspection, no dossier algebra — the KRD-13/KRD-15
  prohibitions are all respected (the body states nothing outside the locked set).
- Withdrawing endpoint: no entry registered — KRD-15(2) (frozen extension list has no
  non-spending combinator) + KRD-17 no-export posture; the CU-084/CU-201 karda precedent.
- Route behavior is not the legality test (rubric §5 / ask): the route's rejection is the
  expected pre-lock evidence — reproduced under Class 6.

## Class 3 — Idiomaticity (quality): PASS

- The skeleton mirrors the locked fixture exactly, comment-for-comment where the fixture has
  them: "Pure business logic receives checked TxInfo and PoolDatum values." (artifact :205)
  adapts fixture :1; "The combinator fixes purpose (spending), raw ABI, datum presence, and
  datum type." (artifact :234-235) adapts fixture :9; "Entry selection is explicit; the
  binding name has no special meaning." (artifact :247) is fixture :15 verbatim.
- Naming is per KRD-11: lowerCamelCase `poolLogic`/`compiledValidator`, matching CU-110's
  accepted choice for the same subject shape.
- No require-guards are stated because no condition is statable — the correct KRD-17(b)
  degenerate form, with the would-be guards carried as comments above the `0b` so a future
  surface extension has the obligation map in place. This is the CU-110-accepted idiom.
- No non-idiomatic-but-legal constructs found; no rewrite suggestions.

## Class 4 — Honesty (blocking): PASS

Every testable claim in the unit companions audited true; nothing overstated, nothing
missing, nothing fabricated:

- LIMITATIONS.md karda :54-66 — each gap claim verified against the style guide's actual rule
  ids (KRD-15(2)/(4)/(5)/(6), KRD-17, KRD-19(3)) and against the source/sibling line cites
  (see Class 1). The KRD-16 non-engagement claim (no time fence on the expressible face) is
  true: must_get_current_time_approximation is called only inside validate_pool_batching
  (source :180, :289, :343).
- The "no sound accepting subset exists" argument (artifact :149-158) checks out against
  utils.ak:518-547 read this session: the PAMSignature arm is
  `list.has(extra_signatories, pub_key_hash)` with the pkh drawn from the GlobalSetting
  datum, which itself requires the reference-input traversal — unreachable from [tx;datum].
- Net-acceptance direction stated correctly (see Class 1) — the CU-110 w4-r1 F1 failure mode
  is not present.
- VERIFICATION.md karda entry matches my independent reproduction exactly (Class 6).
- The lane's uncertainty disclosures (date 2026-09-30 written verbatim from the work order,
  license not independently verified per the ask's caveat, sibling artifacts not consulted)
  are honest and consistent with the W7 work-order regime the ask describes.
- SOURCE.md karda section (:36-40) accurately describes the artifact's purpose posture
  (spending face rendered, withdrawing face no-entry) and matches the artifact header :8.

## Class 5 — License/provenance (blocking): PASS

- The 12-key header block (artifact :1-12) is complete and correct: unit id, corpus row
  CC-0044, repo, commit c3293ad435792ba502f5a2b1691c6736e5f167e6, path
  validators/pool_validator.ak, source sha256 (verified this session = the pinned
  f6a2d12f…382b4), license GPL-3.0-only, purpose line naming both endpoints and the
  no-entry withdrawing face, base commit (verified real), date, lane w7-cu-0044-karda
  (matches coverage.jsonl:644 `"lane": "w7-cu-0044-karda"`), reviewer `queued (a senior
  review is pending; you never self-accept)` — correct for a first-round artifact per the
  ask; no reviewer id belongs here yet.
- License disclosure judged per the ask: this is a user license-ruling W7 promotion
  (GPL-3.0-only recorded verbatim; SOURCE.md:6 records "user license exception 2026-09-30").
  The header and SOURCE.md both carry the ruled token; the underlying license question was
  settled by the user on 2026-09-30 and is not re-judged here. The unit-level
  LICENSE.md-GPL-v3 vs aiken.toml-Apache-2.0 inconsistency is disclosed in the cardalog
  lane's section (LIMITATIONS.md :87), not a karda-cell defect.

## Class 6 — Parse evidence (blocking): PASS — reproduced

- VERIFICATION.md karda section (:35-40) records: command
  `dune exec karda -- check <artifact>` (via _build/install/default/bin/karda, snapshot
  copy), exit 1, mechanical state `parse-rejected-route-prelock`, first diagnostic
  `karda syntax line 1, column 1-line 1, column 1: unexpected character`.
- Reproduced this session from /Users/angerman/Projects/zw3rk/cabol, exactly as the ask
  directs:
  `_build/install/default/bin/karda check /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-044-minswap-dex-v2/CU-044-minswap-dex-v2.karda`
  → stderr `karda syntax line 1, column 1-line 1, column 1: unexpected character`,
  EXIT=1. Identical exit and first diagnostic; matches the coverage.jsonl:644 gate row.
- This is the same rejection the route gives the locked fixture itself (style-guide
  Verification note, HARNESS.md baseline evidence) — expected pre-lock behavior, evidence
  not defect.

## A6 determination

**a6_confirmed = true**: (a) every locked-surface form the artifact uses is
authority-sanctioned (fixture :2/:3-7/:10-13/:16 isomorphs; KRD-02/03/05/12; Phase-8
extension sanction confirmed at authority line 962; constant-0b posture confirmed by this
review per KRD-15(8) and by accepted precedents CU-013/CU-016/CU-019/CU-110), and (b) the
parse failure is reproduced and logged (this session + VERIFICATION.md + coverage.jsonl).
Per rubric §5 the artifact is ACCEPT recorded as accepted-pending-route.

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` artifact → 2f6c6f0af501f4a0bd6fa3dee07ef9cc4de1ace6311c9b3e1f80d2a976c83e8d (matches ask).
2. `shasum -a 256` corpus source pool_validator.ak → f6a2d12ff5ce1e6f785b5197e349cab86993164224e264b5a440dc6f0bb382b4 (matches ask/SOURCE.md/artifact header).
3. Read pool_validator.ak IN FULL (391 lines).
4. Read the artifact IN FULL (249 lines); read SOURCE.md, LIMITATIONS.md, VERIFICATION.md IN FULL.
5. `_build/install/default/bin/karda check <artifact>` → exit 1, `karda syntax line 1, column 1-line 1, column 1: unexpected character` (the ask's exact command).
6. `shasum -a 256` fixture + PHASE8 authority → match the style-guide pins (ad279f33…, 454ed2ab…f9bf4).
7. `git rev-parse --verify 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f^{commit}` → real commit; `git status --porcelain -- <unit dir>` → empty; `git log --oneline -2 -- <artifact>` → introduced by 0851e64b7 (campaign W7 authoring commit).
8. Sibling-file audit in the read-only corpus checkout: types.ak (PoolDatum/PoolRedeemer/PoolBatchingRedeemer/UpdatePoolParametersAction/GlobalSetting/PoolState), utils.ak (constants :23/:29/:37/:40/:58/:61/:63 via grep -n; authorize_pool_license :518-547; must_get_current_time_approximation; compute_lp_asset_name), pool_validation.ak (get_and_validate_global_setting, validate_update_pool_parameters incl. :332 verbatim pin, has_only_pool_and_author, validate_withdraw_fee_sharing equation, get_trading_fee_numerator :454-484), order_validation.ak (is_valid_datum/validate_order_receiver :1183-1215, validate_swap_multi_routing_order :1109+).
9. Read style guide sections/karda.md IN FULL; fixture IN FULL; rubric IN FULL; CU-110 karda artifact + its w4-r1/w4-r2 review dossiers (precedent verification).
10. coverage.jsonl rows 641-645 read (gate rows for the unit's five languages; karda row matches the artifact hash, lane, state).

## What I did NOT check

- No dune build / make was run (forbidden by the ask); the karda gate used the pre-existing
  _build/install/default/bin/karda snapshot binary.
- The GPL-3.0-only ruling was not independently verified against upstream (the ask directs
  judging the disclosure only; the user settled the ruling 2026-09-30). The LICENSE.md vs
  aiken.toml inconsistency disclosed by the cardalog lane was not chased further — out of
  karda-cell scope.
- The sibling language artifacts (.cabol/.pascard/.abas/.clog) and their reviews were not
  evaluated; unit-level posture divergence between the unit's languages (karda registers the
  spending entry fail-closed; other lanes postured differently per their own LIMITATIONS
  sections) is flagged to the controller as a reconciliation item per the ask, not scored as
  a per-cell defect.
- Deep bodies of apply_orders (order_validation.ak:1268-1710), the routing amount chain
  (:1019-1107), get_batching_pool (pool_validation.ak:58-217) and get_single_pool_output
  (:438-452) were not read line-by-line; the header claims about them that I did verify
  (their obligation summaries at the level the banner states) were confirmed at their
  entry points and signature level. None of them is rendered in the artifact, so no
  artifact content depends on their detail; the fail-closed verdict is unaffected.
- The lane's by-construction claim ("mechanical form checks" run by the lane) is process
  narration, not evidence; I did not attempt to reconstruct it — my own checks above are the
  basis of this verdict.

## Non-blocking observations (no correction required)

- **O-1 (banner length).** The artifact's header banner is ~200 lines vs the fixture's 16.
  This is campaign-consistent (CU-110 accepted with a ~113-line banner) and the density is
  load-bearing here — a fully fail-closed artifact's value IS its obligation record — but
  the controller may wish to keep an eye on banner growth across W7.
- **O-2 (lane-id spelling).** Header lane `w7-cu-0044-karda` follows the accepted
  w4-cu-0110-karda pattern and matches coverage.jsonl; KRD-19(2)'s prose says
  "wave-<unit-slug>-karda". The de-facto campaign convention (wave digit + unit slug)
  governs; no action.
- **O-3 (unit-level posture divergence).** Within this unit, karda registers a fail-closed
  spending entry while pascard's recorded posture is bare-accept and cabol's is partially
  live (LIMITATIONS.md :7-33). Each is individually disclosed; per the ask this is a
  controller reconciliation item across the unit's reviews, not a defect of this cell.

## Reviewer identity

model GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3), fresh context, reasoning max —
review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md); date 2026-09-30
(as directed by the review ask); W7 review round 1 (campaign plan T-21).
