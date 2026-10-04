# REVIEW — CU-044-minswap-dex-v2 × cardalog (W7 round 1)

- **Verdict: ACCEPT** — record as **accepted-pending-route** (A6; the pre-lock route rejects
  the locked-surface module form, reproduced below).
- **a6_confirmed: true** — every locked-surface form in the artifact is sanctioned by the
  locked fixture, the Phase 8 authority, or the style guide, and the parse failure is
  reproduced and logged.
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution direction (CLAUDE.md); date 2026-09-30 recorded for the review session,
  run 2026-10-02. Campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
  W7 review round 1 (campaign plan T-21).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-044-minswap-dex-v2/CU-044-minswap-dex-v2.clog`
- **Source of record:** `repositories/minswap/minswap-dex-v2/c3293ad43579/validators/pool_validator.ak`
  (corpus root), read in full (391 lines).

## Checks run (all executed this session, from the cabol repo root)

1. `shasum -a 256` artifact → `4e327c5c5f902aa4aef8679ad573c6a69467f134cbfe4288ab2b7fd4669314eb`
   — matches the ask's pinned value.
2. `shasum -a 256` source → `f6a2d12ff5ce1e6f785b5197e349cab86993164224e264b5a440dc6f0bb382b4`
   — matches the corpus row's expected sha256.
3. `_build/install/default/bin/cardalog check <artifact>` → exit 1,
   `cardalog check: CLOG-LC2-E-PARSE: …/CU-044-minswap-dex-v2.clog:261:33-261:33: invalid character '[`
   — identical to VERIFICATION.md:44-47 (exit, mechanical state, first diagnostic line).
4. `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog`
   → exit 1, `…family_vesting_claim.clog:1:33-1:33: invalid character '['` — the locked
   fixture itself fails today's route on the same character class; HARNESS.md:74 records
   this baseline. The artifact's line 261 col 33 is the `[` of its module export list —
   the fixture's own line-1 form. Rejection is locked-surface evidence, not a defect.
5. Purpose-constructor sweep reproduced on current state (154 campaign `.clog` artifacts;
   code position = lines not starting with `%`): `spending_script(` = 218;
   `minting_script(`/`rewarding_script(`/`certifying_script(`/`voting_script(`/`proposing_script(`/`withdraw_script(`
   = **0 each** — the load-bearing zero claim of banner:79-82 and LIMITATIONS:73 reproduced.
   (The lane's session-dated counts 143 artifacts / 199 spending_script are historical —
   W7 lanes were landing in parallel; today's 154/218 is consistent in direction. The
   zero-non-spending claim is what the posture rests on, and it holds.)
6. Corpus catalogue row: `catalogue/tables/contract_catalogue.jsonl:44` (and `.csv:45`) —
   CC-0044 "Minswap DEX V2", Script purpose "Spending + minting", Category "DeFi /
   exchange", **no license field** — matches the header's disclosure (banner:72-75,
   248-253) and SOURCE.md.
7. License facts: pinned `LICENSE.md` = "GNU GENERAL PUBLIC LICENSE, Version 3, 29 June
   2007"; `aiken.toml:3` = `license = "Apache-2.0"` — the disclosed sibling inconsistency
   (banner:248-249, LIMITATIONS:87) is recorded as found, accurately.
8. Sibling line-anchor verification (pinned snapshot, read at cited spans):
   `types.ak` Asset :20-23; UpdatePoolParametersAction ladder :52-56 (UpdatePoolFee /
   UpdateDynamicFee / UpdatePoolStakeCredential); PoolRedeemer :58-62 (Batching /
   UpdatePoolParameters{action} / WithdrawFeeSharing — the artifact's tag order 0/1/2 is
   the declaration order); PoolBatchingRedeemer :64-75 (five payload fields as listed);
   PoolDatum :28-50 (ten fields, source field order, exactly as banner:207-212 lists
   them); PoolAuthorizationMethod :300-307 (PAMSignature/PAMSpendScript/PAMWithdrawScript
   → 0/1/2); PoolState 5-tuple :325-326; GlobalSetting six fields :329-343; OrderStep
   from :112 — **10 variants counted** (banner:105 "ten OrderStep variants" accurate).
   `utils.ak` :37-61 fee-bound constants (trading 5..2000, fee-sharing 1666..5000),
   :63 `min_pool_ada = 4500000`, :482-494 10-minute-window midpoint time approximation,
   :518-547 authorize_pool_license (PAMSignature→extra_signatories membership,
   PAMSpendScript→input scan, PAMWithdrawScript→withdrawal key). `pool_validation.ak`
   :19-56 get_and_validate_global_setting; :219-334 validate_update_pool_parameters
   (UpdatePoolFee block :279-315 preserves stake cred/assets/liquidity/reserves/
   dynamic-fee flag/address and bounds the fee numerators; UpdateDynamicFee :318-331
   preserves everything except allow_dynamic_fee; UpdatePoolStakeCredential :332 whole-datum
   equality); :336-347 validate_fee_percent; :349-422 validate_withdraw_fee_sharing
   (address+datum unchanged, one NFT, expected value via value.add with datum-minus-value
   reserves and ADA-side min_pool_ada netting); :438-452 get_single_pool_output;
   :536-576 has_only_pool_and_author (single pool input + :558-575 list.all credential
   walk). `order_validation.ak` fn anchors :1109 / :1196 / :1268 verified.
9. `validators/` of the pinned snapshot contains `authen_minting_policy.ak` — the
   banner's claim that the row's minting purpose lives in an unpinned sibling is true.
10. Precedent verification (accepted artifacts only): CU-017 (pilot r2 ACCEPT)
    `.clog:36-57` uses the identical tag-fact ladder + LD-D3 spelling, including
    `:- argument(..._tag/1, 1, integer, in).`; CU-110 (w4 r1 ACCEPT) `.clog:125-154` is a
    whole-policy reject-all with the same shape (module/export_validator/tag ladder/no
    clause); CU-019/CU-025/CU-061 (ACCEPTed) import their `*_datum_v1` module without any
    head-pattern use (CU-025: zero functor occurrences; CU-019/CU-061: comment-only) —
    the artifact's `pool_datum_v1` import-with-would-be-head-in-comment follows that
    treatment. Lane id `w7-cu-0044-cardalog` matches accepted-wave practice
    (CU-110 `w4-cu-0110-cardalog`, CU-037 `w1-cu-037-cardalog`).
11. Fabrication sweep: `grep -v '^[[:space:]]*%' <artifact> | grep '"'` → no hits —
    no hex literals, no `pkh/1`, no placeholder identity atoms in the 22 code lines
    (CLG-10/LD-D4 clean).
12. Phase 8 authority (`PHASE8-DESIGN-ACTIONS.html`, §fc01-cardalog + §cardalog LD-D1–D4)
    extracted: LD-D1 "a solution accepts; no solution rejects" (the reject-all semantics
    the artifact quotes); LD-D2 "Unknown, duplicate, unused, or contradictory bounds are
    located errors" (correctly invoked for omitting `traversal_bound` — no clause
    enumerates); LD-D3 verbatim directive forms; LD-D4 `pkh/1` = exactly-56-hex
    payment-key constants (the artifact's refusal to apply it to a PolicyId and a mixed
    Credential is the correct reading).

## Six rubric classes

### 1. Fidelity (blocking) — PASS

Source read in full; every policy-bearing element is either rendered or recorded:
the three PoolRedeemer legs appear as tag facts 0/1/2 in declaration order (verified
against types.ak:58-62); each leg's body is gap-recorded (LIMITATIONS:74-82) with the
source's own conjunct structure preserved in the banner census (items 1-10, banner:114-159);
the second validator validate_pool_batching (:141-391) is a disclosed drop, not a silent
one (banner:85-112, LIMITATIONS:73) — dual-purpose source handled per the ask: the
expressible purpose (spending face) is the exported entry, the withdrawal half is
recorded as a gap with its purpose token preserved (`spending+withdrawal`, never swapped;
Spend :31-32 and WithdrawFrom :151-154 verified in the source). All policy literals
verified present in the records (fee bounds, min_pool_ada, ten datum fields, three PAM
variants, three action variants, PoolState tuple, GlobalSetting fields, ten OrderStep
variants). Net acceptance relation stated as required by CLG-17 (strictly STRONGER,
reject-all) and independently confirmed from the artifact's clauses: no clause for
`minswap_pool/1` exists.

### 2. Surface legality (blocking) — PASS

All forms sanctioned: `module/2`, `use_module/1` (cardano_plutus_v3 + pool_datum_v1),
`plutus(v3)`, `export_validator/1` (locked fixture lines 1-6, same order, artifact
261-266); LD-D3 `predicate/argument/determinism` directives (authority verbatim forms;
CU-017 accepted spelling incl. the `integer` argument type); plain integer facts with
final periods; percent comments only. No cut, disjunction, if-then-else, negation,
aggregates, recursion, Mercury syntax, foreign markers, or fabricated imports (verified
over all 22 code lines). No `traversal_bound` — correct per LD-D2 since no clause
enumerates. The reject-all entry is the CLG-17-sanctioned posture ("reject-all as the
entry relation with a tag-fact ladder and no satisfying clause") on LD-D1 semantics, with
CU-110 as the accepted same-shape precedent. The route's rejection is the documented
pre-lock baseline class (fixture fails identically at 1:33) — evidence, not a defect.

### 3. Idiomaticity (quality) — PASS, one minor note (non-blocking)

Reads like the accepted campaign artifacts: CU-017's tag-ladder spelling, CU-110's
whole-policy reject-all shape, CU-019/CU-061's datum-module treatment, policy-descriptive
snake_case naming (CLG-14), banner-then-skeleton layout, accepted-wave lane-id form.

**Minor note (controller reconciliation, not a revise trigger):** the banner cites
same-wave, not-yet-reviewed W7 units as "records"/"practice" — CU-083 (banner:76, 89,
119, 124), CU-128 (:139, 143, 157, 167, 173, 197), CU-165 (:127), CU-161 (:85, 247),
CU-043 (:85, 89, 139, 167, 173, 197) — without marking them same-wave, while every
load-bearing citation (CU-017/018/019/025/026/047/050/055/061/084/085/089/104/108/110/
113/142/150/205) is to an accepted prior-wave artifact (verified: reviews/w4-r1/CU-085…,
w4-r1/CU-110…, pilot-r2/CU-017…, w2-r2/CU-047…, pilot-r2/CU-019…, w3-r1/CU-050…,
pilot-r1/CU-084…, w3-r1/CU-104…, w2-r2/CU-205…, w4-r1/CU-150…, w4-r1/CU-055…,
w1-r2/CU-089…, w1-r1/CU-025…, w2-r1/CU-018… all ACCEPT; CU-043/083/128/161/165 have no
dossier outside w7-r1/none). The sibling cabol lane maintained the distinction
(LIMITATIONS.md:22 "Peer citations (CU-043/083/115/128) are marked same-wave in the
banner; load-bearing cites are accepted-wave"). Materiality is nil for the verdict: the
posture decisions rest on CLG-17, the CLG-15 gap table, the locked fixture's relation
inventory, and the lane's own sweep — which I reproduced (zero non-spending constructors)
— and every fact attributed to a same-wave peer is independently true against the
fixture/style guide. Suggested correction if a future touch happens: mark the five
same-wave ids as same-wave in the banner (and LIMITATIONS:87), mirroring the cabol lane.

### 4. Honesty (blocking) — PASS

Every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md audited: hashes
(both match), license inconsistency (both files verified), catalogue row facts (no
license column; "Spending + minting"), fixture baseline failure (reproduced), sweep
zero-claim (reproduced), all sibling line anchors (verified at cited spans), ten
OrderStep variants (counted), fee-bound constants (read), LD-D4 pkh/1 non-applicability
(correct reading of the authority), no fabricated literals (grep clean). The
net-acceptance sentence required by CLG-17 is present and true. The only claims not
re-derivable are the lane's session-dated sweep totals (143 artifacts / 199
spending_script) — internally consistent with parallel W7 lanes landing artifacts, and
explicitly framed as the lane's own session count, with LIMITATIONS:87 disclosing that
the equality with CU-043's count is coincidental rather than corroboration. No
overstated fidelity, no missing limitation, no fake verification data found.

### 5. License/provenance (blocking) — PASS

Header block complete (artifact:1-12): unit id, corpus row, repo, commit, path, source
sha256, license, purpose, base commit, date, lane, reviewer. Reviewer field reads
`queued` — correct for a first-round artifact (the ask's queued-plus-reviewer-id form is
for artifacts already through an earlier round). License `GPL-3.0-only` recorded exactly
as the W7 user ruling pins it, with the empty corpus record and the GPL/Apache sibling
inconsistency disclosed in both banner (248-253) and LIMITATIONS (87) — judged as
disclosure per the ask; the underlying license question was settled by the user on
2026-09-30. SOURCE.md mirrors the header and correctly describes the cardalog cell
(SOURCE.md:42-46).

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md:42-47 records the cardalog gate (command via the install-path binary,
exit 1, mechanical state parse-rejected-route-prelock, first diagnostic line) — reproduced
this session exactly, byte-for-byte on the diagnostic. A6 satisfied: sanctioned forms +
reproduced, logged failure.

## What I did NOT check

- The lane's historical sweep totals (143/199) — not re-derivable after the fact; the
  current-state reproduction (154/218, zero non-spending) stands in.
- The unit's other four language artifacts (.cabol/.pascard/.abas/.karda) — separate
  cells with their own reviews; unit-level posture divergence (e.g. karda's datum-record
  parameter relocation vs cardalog's declined relocation, both disclosed) is a
  controller reconciliation item per the wave instructions, not a per-cell defect.
- Campaign ledgers (campaign.lock.json, coverage.jsonl, review-log.jsonl, …) —
  off-limits to this review and not credited as proof; the controller-assembled
  SOURCE.md/LIMITATIONS.md claims were audited against reality instead, per the bias
  control instruction.
- No dune build or make was run (prohibited); the existing
  `_build/install/default/bin/cardalog` binary was sufficient and reproduced the
  recorded diagnostic exactly.
