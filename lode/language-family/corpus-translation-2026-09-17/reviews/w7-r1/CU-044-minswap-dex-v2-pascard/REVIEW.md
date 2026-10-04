# W7 r1 senior review — CU-044-minswap-dex-v2 x pascard

**VERDICT: ACCEPT** (a6_confirmed = true; route accepts — parsed-clean, not accepted-pending-route)

- Reviewer identity: model GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md);
  date 2026-09-30 review window (dossier written 2026-10-02); campaign base commit
  2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f; W7 review round 1 (campaign plan T-21).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-044-minswap-dex-v2/CU-044-minswap-dex-v2.pascard`
  (136 lines; on-disk sha256 `58ffbb356bbc2c8a91806286f6c9b16a257c9f0a00bafa60f0d09faa12417a9a`,
  matches the ask and coverage.jsonl line 642 `artifact_sha256`).
- Corpus source of record: `repositories/minswap/minswap-dex-v2/c3293ad43579/validators/pool_validator.ak`,
  read in full (392 lines); sha256 verified `f6a2d12ff5ce1e6f785b5197e349cab86993164224e264b5a440dc6f0bb382b4`
  (matches the ask and units.jsonl).

## Rubric class scores

### 1. Fidelity — PASS (no blocking finding)

The rendered subject is `validate_pool` (pool_validator.ak:22-139, purpose `Spend(pool_input_ref)`
at :31, parameter `authen_policy_id: PolicyId` at :24). Every source leg was checked line-by-line:

| Source leg | Citation verified | Artifact/record disposition |
|---|---|---|
| Batching: `dict.has_key(withdrawals, pool_batching_stake_credential)` | :34-38, exact at :37 | inexpressible (PAS-15(6)/(7)/(10)); LIMITATIONS.md pascard § line 27 |
| find_input by output reference | :49 (and :104) | covered by header prose (:41 "re-finds the spent pool input by output reference (:49)") and the input-scan gap umbrella; not a silent drop |
| GlobalSetting reference-input read | :52-56 → pool_validation.ak:19-56 (read; ScriptCredential(authen_policy_id) scan verified at :23-39) | inexpressible; LIMITATIONS line 28 |
| per-action authorizer selection | :63-68, exact; action order types.ak:52-56 verified (UpdatePoolFee/UpdateDynamicFee/UpdatePoolStakeCredential) | inexpressible; recorded |
| authorize_pool_license | utils.ak:518-547 read; `pub fn authorize_pool_license(` is exactly at :518; the three arms are exactly key-via-extra_signatories / spend-script-via-input-credential / withdraw-script-via-withdrawals-key as the header states | inexpressible (PAS-15(3)/(6)/(8), PAS-08 runtime-derived authorizer); recorded |
| has_only_pool_and_author | :78-82, :121-126 | inexpressible (PAS-15(6)); recorded |
| zero mint | :84, :128 (`value.is_zero(value.from_minted_value(mint))`) | inexpressible (PAS-11/PAS-15(12)); recorded |
| validate_update_pool_parameters / validate_withdraw_fee_sharing | :85-91, :129-134 | inexpressible; recorded |
| Redeemer ABI order Batching=0/UpdatePoolParameters=1/WithdrawFeeSharing=2 | types.ak:58-62 read, exact | preserved verbatim, all three constructors kept in source order (PAS-18): artifact line 123 |
| Redeemer payload `{action}` | types.ak:60 | dropped as bare constructor, recorded (LIMITATIONS line 32) per PAS-15(3) — no ABI position shift |
| PoolDatum fields | types.ak:28-50 read; header's census (1 StakeCredential, 2 Asset (types.ak:20-23), 5 Ints, 1 Option<Int>, 1 Bool) is exact | no record declared, recorded (LIMITATIONS line 31) per the accepted CU-110 convention (CU-110 also declares no datum record; verified its body) |
| Parameter authen_policy_id | :24 | recorded, not relocated/instantiated, no literal fabricated (LIMITATIONS line 33) |

Nothing expressible was omitted: the surface can spell none of the policy, and every leg is in
LIMITATIONS.md (pascard § lines 26-34). The net acceptance relation is stated in the required
PAS-19 form ("strictly weaker on every path", LIMITATIONS line 30) and is true — all three
branches accept unconditionally and the artifact contains no `require` at all.

Subject selection (dual-validator file): the source file's second validator
`validate_pool_batching` (:141-391, `WithdrawFrom` at :153) is the disclosed dropped sibling.
The choice of `validate_pool` is disclosed in the artifact header (lines 25-34, citing PAS-20,
PAS-01, PAS-15(13)), in LIMITATIONS line 26, and in SOURCE.md (pascard §). The header purpose
token `spending/rewarding` records the source file's two purposes with the rendering split
spelled out; the `purpose spending` clause (:122) is the rendered, sanctioned purpose. Purpose
never swapped. Judged per the ask: the recording is honest and thorough — acceptable.

### 2. Surface legality — PASS (A3 by sanction, A7 clean)

- Shell: PAS-17 shell 2 exactly — `program MinswapDexV2;` / `params Context` / `purpose spending`
  / `type PoolRedeemer = (…);` / `begin … end.` (artifact :120-136). Clause order exact, no era
  clause, no hybrid. Identical to the ACCEPTed CU-110 and CU-055 bodies (both read in full this
  session; both shell 2, enum + all-bare-accept branches).
- Enum: `type PoolRedeemer = (Batching, UpdatePoolParameters, WithdrawFeeSharing);` (:123) is the
  FC06 form `type HashlockAction = (Claim, Refund);` (FC06 port.pascard:14, read) extended to
  three constructors, as in accepted CU-110 (`DexRedeemer = (Swap, DepositLiquidity,
  WithdrawLiquidity)`).
- Dispatch: PAS-06 punctuation exact — bare labels, `begin…end` per branch, non-final `end;`,
  final bare `end`, case-close bare `end`, program `end.` (:125-136); exhaustive over the
  declared enum; no `otherwise` branch.
- No invented syntax, no cross-language leakage: no `reject`, no `if/then/else`, no loops, no
  `and/or`, no foreign comment forms, no `uses`, no Aiken/PlutusTx entry points. Header comment
  is the sanctioned leading `(** … *)` (PAS-02; FC06:1-4 sets the placement the controller fix
  enforces).
- Route behavior is not the legality test, but for the record this route-register shape parses
  clean (see class 6) — exactly what the style guide's parse-gate note predicts for this shell.

### 3. Idiomaticity — PASS (no finding)

Reads like the canonical family: program name `MinswapDexV2` is the unit slug in PascalCase
(PAS-14); enum and branch labels PascalCase; the header carries the strategy prose in the FC06
banner idiom. It is byte-for-byte the structural family of accepted CU-110/CU-055 (pool-validator
shape: action enum + FC05 case dispatch), which the header itself cites accurately.

### 4. Honesty — PASS (no finding)

Every testable claim in SOURCE.md / LIMITATIONS.md (pascard §) audited:
- "shasum -a 256 … exact match (f6a2d12f…382b4)" — reproduced (see checks).
- "artifact is PAS-17 shell 2, the route-register shape expected to parse" — reproduced (exit 0).
- Every sibling-file citation verified at the cited lines: types.ak:20-23, :28-50, :52-56, :58-62,
  :300-307 (PoolAuthorizationMethod, three payload variants, exact); utils.ak:518-547 (exact);
  pool_validation.ak:19-39 (exact).
- Lane did NOT claim to have run the parse (work-order law); VERIFICATION.md attributes the run
  to the controller — honest attribution, and my reproduction matches its record.
- Net-relation and posture claims are true and direction-explicit (PAS-19 satisfied).
- One citation imprecision found (non-blocking, no rubric class): header :113 cites "the
  validity_range read at :160" — the field read is pool_validator.ak:159 (:160 is `mint,`);
  the companion cite :179-180 (must_get_current_time_approximation) is correct, and the
  substantive claim (the rendered `validate_pool` reads no time field; its destructurings at
  :40-48/:95-103 have no validity_range) is true.

### 5. License/provenance — PASS (12/12 header keys verified)

All 12 header keys checked against the records of truth (units.jsonl unit record; coverage.jsonl
line 642): unit-id, corpus-row CC-0044, repo, commit c3293ad…, path validators/pool_validator.ak,
source-sha256 (independently re-hashed), license GPL-3.0-only (the W7 user-ruling promotion;
SOURCE.md discloses "GPLv3 — user license exception 2026-09-30" — disclosure judged, underlying
question settled by the user per the ask), purpose (with rendering disclosure), base-commit,
date 2026-09-30, lane `w7-cu-0044-pascard` (matches coverage.jsonl lane; PAS-21(2)), reviewer
`queued (a senior review is pending; you never self-accept)` — r1 artifact, so `queued` is the
correct value; the parenthetical is the established wave convention (identical string in W7
sibling CU-128:13 and accepted CU-110:94), not a self-filled reviewer id.

Controller gate fix audit (independent, not crediting the disclosure): the 12-key block now sits
at file top (:2-13) in the canonical order — byte-identical order to W7 sibling CU-128:2-13 —
with the prose banner following and a single comment terminator at the prose end (:117). All 12
values match units.jsonl (no value altered); no duplicated/orphaned text from the move; no
interior `*/` terminating the comment early (parse succeeds); the digest in coverage.jsonl
(58ffbb…) is the post-fix on-disk digest I re-hashed. The fix introduced no finding and masks
none — it is a comment-position edit only, as disclosed.

### 6. Parse evidence — PASS (reproduced)

VERIFICATION.md (pascard §) records exit 0 / parsed-clean / first diagnostic `name: MinswapDexV2`.
Reproduced this session (command and output below). Record matches reality.

## A6 determination

a6_confirmed = **true**: every form the artifact uses is authority-sanctioned (PAS-17 shell 2,
PAS-04 enum, PAS-06 dispatch, PAS-07 bare accept, PAS-02 leading comment, PAS-14 naming — all in
the locked fixture / FC00-FC07 examples / style guide / Phase 8 "PasCard stays Pascal-shaped"
intent), and the mechanical gate is reproduced and logged (here a clean parse, so the artifact is
a plain ACCEPT, not accepted-pending-route).

## Findings

No blocking findings in any of the six classes. Two non-blocking records:

1. **(note, verdict-neutral)** Header :113 line-citation slip: validity_range field read is
   pool_validator.ak:159, not :160. Substantive claim verified true (rendered subject reads no
   time). No correction required for acceptance; fix opportunistically if the file is ever
   touched again.
2. **(reconciliation item for the controller, not a per-cell defect — per the review ask)**
   Unit-level posture divergence within CU-044: pascard (and cabol) document fail-open
   bare-accept while adabasic/karda document fail-closed and cardalog reject-all, against the
   same source. The pascard posture itself is the rung PAS-19's closing clause assigns to review
   when the whole policy is inexpressible, follows the accepted CU-084/CU-110/CU-055 precedent
   chain (all three verified ACCEPT in review-log.jsonl), and states its net relation; the
   cross-language divergence is for the controller's per-unit reconciliation.

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256 …/CU-044-minswap-dex-v2.pascard` → `58ffbb356bbc2c8a91806286f6c9b16a257c9f0a00bafa60f0d09faa12417a9a` (matches ask + coverage.jsonl).
2. `shasum -a 256 …/repositories/minswap/minswap-dex-v2/c3293ad43579/validators/pool_validator.ak` → `f6a2d12ff5ce1e6f785b5197e349cab86993164224e264b5a440dc6f0bb382b4` (matches ask + units.jsonl).
3. Full read of pool_validator.ak (392 lines) — branch/conjunct census above.
4. Read of lib/amm_dex_v2/types.ak:15-94 and :290-345; utils.ak:510-550; pool_validation.ak:15-60 — all header/LIMITATIONS citations verified at the cited lines.
5. Parse gate, exactly as the ask names it: `_build/install/default/bin/pascard parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-044-minswap-dex-v2/CU-044-minswap-dex-v2.pascard` → output `name: MinswapDexV2` / `params: [Context]` / `body: [case]`, **exit 0**. First diagnostic line matches VERIFICATION.md.
6. Header-value audit: 12/12 keys vs units.jsonl (unit record) and coverage.jsonl line 642 (lane, date, baseline pin, digest, parse record, controller_fix).
7. Precedent audit: bodies of accepted CU-110, CU-055, CU-084 read in full; review-log.jsonl confirms ACCEPT for all three pascard cells (CU-084 Qwen 2026-09-23; CU-055, CU-110 GLM-5.3 2026-09-28).
8. Convention audit: W7 sibling CU-128 pascard header key order byte-compared (identical order); accepted CU-112/CU-110 pre-fix placement noted (block after prose — the shape the controller fix normalizes).
9. Style-authority form check: locked fixture family_vesting_claim.pascard; FC05 vault; FC06 port (enum + leading comment); FC07 port; PAS-17 shell table; Phase 8 HTML grepped for PasCard actions.

## What I did NOT check

- The other four languages' parse gates and artifact bodies of this unit (out of scope for this
  cell; their VERIFICATION.md records were read but not reproduced).
- SOURCE.md's "5/5 provenance_ok" claim for the non-pascard lanes (controller-assembled; only
  this cell's provenance independently re-verified).
- The upstream GitHub repository's LICENSE file / aiken.toml license inconsistency (cardalog's
  uncertainty note mentions it; the ask directs that the underlying license question was settled
  by the user on 2026-09-30 — disclosure only was judged, and it is present).
- No dune build / make was run (forbidden by the ask); the pascard binary already existed at
  _build/install/default/bin/pascard and ran cleanly.
- Did not consult the translator's self-report (not in the repo; not requested — bias control).
