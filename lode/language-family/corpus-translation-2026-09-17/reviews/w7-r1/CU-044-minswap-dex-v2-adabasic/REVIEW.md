# W7 round-1 senior review — CU-044-minswap-dex-v2 × adabasic

**Verdict: ACCEPT** (accepted-pending-route per plan A6 — a6_confirmed, route rejects the locked surface)
**Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max —
review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md); W7 r1 per campaign plan T-21.
**Date:** 2026-09-30 (review session). Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
**Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-044-minswap-dex-v2/CU-044-minswap-dex-v2.abas`
(sha256 `d6847bd5685b4542f3336b93e70650ba7f600b269da341c33665a8e6086af352`, verified this session;
committed in `0851e64b7`, unit dir clean in `git status --porcelain`).

## Verdict header line

`CU-044-minswap-dex-v2 adabasic r1 GLM-5.3 ACCEPT accepted-pending-route a6_confirmed`

## Six scored classes

### 1. Fidelity (blocking) — no blocking finding (F-1 is a non-blocking accuracy note)

The pinned source (`validators/pool_validator.ak`, read in full this session — 391 lines — sha256
`f6a2d12f…382b4` verified with `shasum -a 256`) carries two parameterized validators: the spending
pool validator `validate_pool` (:22-139) over `PoolDatum`/`PoolRedeemer` with parameter
`authen_policy_id`, and the `WithdrawFrom` (rewarding) batching validator `validate_pool_batching`
(:141-391) additionally parameterized by `pool_payment_cred`. The artifact builds the spending
boundary — the only purpose sanctioned on this surface (ABA-20) — and records the entire rewarding
validator as a purpose gap in three places: header `purpose:` line (`.abas:8`), banner (`.abas:16-25`),
LIMITATIONS.md §adabasic line 1. Per the ask's rule, dual-purpose sources translated to their
expressible purpose with the other honestly recorded are acceptable; the recording here is complete
and precise (the Aiken purpose `WithdrawFrom(stake)` is named, and the lane even flags the
rewarding-vs-withdrawing vocabulary question in its uncertainties paragraph).

The spending validator's three redeemer legs are all rendered, in source order, keeping the source's
redeemer discrimination (`SELECT CASE REDEEMER` with `CASE Batching` / `CASE UpdatePoolParameters` /
`CASE WithdrawFeeSharing` / `CASE ELSE`, `.abas:156-185` — `PoolRedeemer` has exactly these three
variants, `types.ak:58-62` verified). Each leg is a fail-closed `REJECT` (ABA-22 rung b) whose comment
states the owed policy with line citations. I verified the banner's owed-policy narrative against the
pinned snapshot, byte-accurate on every load-bearing particular:

- Batching (:34-38): withdrawals `dict.has_key` at the datum's `pool_batching_stake_credential` —
  banner `.abas:29-32` and arm comment `.abas:158-161` state it exactly.
- UpdatePoolParameters (:39-93): `find_input` by the purpose's own ref (:49), GlobalSetting read from
  a reference input at the authen script credential holding exactly 1 settings NFT (token name
  `4d534753` = `utils.ak:29`) with an inline datum (`pool_validation.ak:19-56`, incl.
  `must_find_script_inline_datum`), per-action authorizer selection (:63-68:
  UpdatePoolFee→pool_fee_updater, UpdateDynamicFee→pool_dynamic_fee_updater,
  UpdatePoolStakeCredential→pool_stake_key_updater), `authorize_pool_license` three arms exactly as
  banner `.abas:44-47` describes (`utils.ak:518-547`: PAMSignature→extra_signatories membership,
  PAMSpendScript→input at script credential, PAMWithdrawScript→withdrawals key — all three verified in
  the function body), `has_only_pool_and_author` (`pool_validation.ak:536-576`: `expect [_]` single
  pool input + `list.all` no-other-scripts walk — verified), zero mint (:84), and
  `validate_update_pool_parameters` (`pool_validation.ak:219-334`): single pool output, pool NFT
  (`4d5350` = `utils.ak:23`) quantity 1, value unchanged, per-action datum pins — UpdatePoolFee frees
  only the two base fee numerators (each bounded 5..2000 = `utils.ak:37,40`) and fee-sharing
  (1666..5000 or None = `utils.ak:51-61`); UpdateDynamicFee frees only `allow_dynamic_fee`;
  UpdatePoolStakeCredential requires whole-datum equality (:332). All verified in the function body.
- WithdrawFeeSharing (:94-136): fee_sharing_taker authorizer (:112), hygiene (:122-126), zero mint
  (:128), `validate_withdraw_fee_sharing` (`pool_validation.ak:349-422`): address (:376) and whole
  datum (:378) unchanged, NFT quantity 1, output value = input value less the earned fee where the
  earned fee is datum-reserves minus value-reserves per asset side and the ADA-side value reserve
  excludes `min_pool_ada = 4500000` (`utils.ak:63` verified). Matches banner `.abas:61-69` exactly.
- Second-validator narrative (banner `.abas:71-93`): batcher-by-index (`utils.ak:190-209`), unique
  indexes (`utils.ak:405-412`), zero mint (:185-197), partition/reorder/pins (:199-238, :243-248,
  :250-255), `get_batching_pool` (`pool_validation.ak:58-217`, LP-supply delta ≡ total-liquidity
  delta verified at the `remaining_liquidity_supply_out - remaining_liquidity_supply_in ==
  pool_in_total_liquidity - pool_out_total_liquidity` conjunct), `apply_orders`
  (`order_validation.ak:1268`, threads `PoolState`; expiry via the 10-minute-bounded midpoint
  `utils.ak:482-494` verified: `(end-start)/2 + start` guarded by `<= 10*60*1000`), several-pools arm
  (:297-388) with `require_total_liquidity_unchange: True` (:374) and
  `validate_swap_multi_routing_order` (`order_validation.ak:1109-1194`; `amount_out >=
  minimum_receive` and `expect_order_value_out == order_out_value` verified in the body).

No silent simplification: nothing accepts. The net acceptance relation is stated in LIMITATIONS.md
("this validator accepts nothing - strictly stronger than the source (accepts strictly fewer
transactions); must not be deployed in the source's place") and is true of the artifact bytes — every
CASE arm terminates in `REJECT`, and the `DIM PoolState … = Ctx.Datum` (`.abas:154`) mirrors the
source's typed datum argument (a missing/malformed datum rejects, as the arm comment records). The
redeemer payload gap (UpdatePoolParameters' `action` unreadable — bare SELECT CASE only, ABA-12), the
signer-arm inexpressibility (every authorizer identity comes from the GlobalSetting reference input,
never the datum — verified in the source), and the parameter posture (authen_policy_id /
pool_payment_cred not carried; no sanctioned literal spelling ABA-16/24; datum relocation declined per
the style guide's own ABA-24(3) fallback "where datum relocation would change the policy, record the
gap") are each recorded with correct rule citations. F-1 below is one imprecise parenthetical inside
this narrative; it mischaracterizes no enforced behavior and hides no gap.

### 2. Surface legality (blocking) — no finding

Every form in the artifact's code section (`.abas:144-187`) is sanctioned: `CONTRACT
FamilyMinswapDexV2` / `TARGET PlutusV3` / `USES PoolDatumV1` / `VALIDATOR Pool` + `SPENDING CONTEXT
Ctx` / `DIM PoolState AS PoolDatum = Ctx.Datum` / `SELECT CASE REDEEMER` … `CASE` … `CASE ELSE` …
`END SELECT` / `REJECT "…"` / `END VALIDATOR` / `END CONTRACT`, apostrophe comments only — the locked
fixture (`test/family/locked_fc01/family_vesting_claim.abas:1-15`, sha256 `964b9604…f649d9`
re-verified this session against the style guide pin) plus the LD-A4 supplemental SELECT CASE form
(Phase 8 authority
`lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html:746-762`,
read this session; LD-A3's checked-meaning table and the locked-surface inventory at :699-712 cover
TARGET/USES/VALIDATOR/SPENDING CONTEXT/DIM/comments). No invented syntax, no pre-lock forms (no
`WITH`, `MATCH`/`WHEN`, `TRANSACTION_*` builtins, loops, `CONST`, `REQUIRE … ELSE`, numeric REJECT
codes), no cross-language leakage. `USES PoolDatumV1` follows the campaign datum-module stand-in
convention — 71 `<Name>DatumV1` USES across the 154 `.abas` artifacts (grep this session), six of them
`PoolDatumV1` — and the "no schema products resolve at this base" claim is corroborated: `git grep
VestingDatumV1 2c2700dcc -- src/ test/` finds it only in the locked fixtures, and `git grep -i schema
2c2700dcc -- src/adabasic` finds nothing. Subject disclosure (spending built; rewarding gap) is
present in header + banner + LIMITATIONS (CLAUDE-level ABA-23 analogue satisfied for this
multi-validator source). Route behavior is not the legality test: the parse failure at `TARGET
PlutusV3` (`.abas:145:1`) is the pre-lock route rejecting the locked TARGET spelling — I confirmed
the route rejects the locked fixture itself with the identical code at its own line 2 — evidence, not
a defect (A6; reproduced below).

### 3. Idiomaticity (quality) — no finding

Naming and layout match the fixture and accepted precedent: `Family<Unit><Phrase>` contract name
(ABA-17), one-word role validator `Pool`, `<Name>State` typed local (`DIM PoolState AS PoolDatum` —
the CU-017 `DIM EscrowState AS EscrowDatum` shape, `CU-017-…-escrow-aiken.abas:35`, compared this
session), REJECT messages in the CU-017 house style ("… cannot be verified" / "unsupported redeemer",
`CU-017-…-escrow-aiken.abas:48,57,63,65`), one statement per line, four-space indent per level,
rationale comment before each leg, banner length 143 lines within the corpus convention (median 74,
max 198 across all 154 `.abas`; measured this session). The whole shape is the CU-017 reject-all
ladder that ABA-22 itself names as the DO for wholly-inexpressible policies, with the ladder keeping
the source's redeemer discrimination as ABA-22 requires.

### 4. Honesty (blocking) — no blocking finding

Audited every testable SOURCE.md/LIMITATIONS.md §adabasic claim against reality: provenance fields
(byte-verified), artifact path and purpose line (matches header verbatim), the purpose-gap claim
(true — no second validator rendered), each inexpressibility claim (checked against the source reads
above and the ABA rule inventory: no withdrawals projection / input / output / reference-input /
mint access, no indexed lookup or iteration ABA-13, no value/NFT quantity lookup, no address /
credential / datum equality, no Option handling, no quantity arithmetic — only `Ctx.Signers` and
`Ctx.ValidityStart` are sanctioned projections, ABA-08/LD-A3), the signer-arm claim (authorizer
identity from GlobalSetting, never the datum — verified in source), the parameter posture, the datum
schema note (field list matches `types.ak:28-50` field-for-field, spellings mapped correctly), the
DIM-naming disclosure (source `types.ak:325` does define a distinct `PoolState` 5-tuple — verified;
cosmetic as claimed), the W7 user-ruling license promotion disclosure, and the net-relation claim
(true of the bytes). VERIFICATION.md's adabasic diagnostic matches my reproduction byte-for-byte
including the final word "name" — unlike the CU-043 cell's truncated transcription, no discrepancy
here. No overstated fidelity, no missing limitation family, no fabricated verification data. F-1 is
an imprecise parenthetical in the artifact's own banner narrative, not a claim in the companions,
and it does not overstate the artifact's enforcement (the artifact under-claims by rejecting
everything, and the surrounding statements are correct).

### 5. License/provenance (blocking) — no finding

Header carries all 12 required fields with exact values: unit-id CU-044-minswap-dex-v2, corpus-row
CC-0044, source-repo minswap/minswap-dex-v2, source-commit c3293ad435792ba502f5a2b1691c6736e5f167e6,
source-path validators/pool_validator.ak, source-sha256 f6a2d12f…382b4 (byte-verified this session),
license GPL-3.0-only — the ruled value recorded verbatim per the user's 2026-09-30 W7 promotion;
SOURCE.md line 6 records "GPLv3 — user license exception 2026-09-30" and LIMITATIONS §adabasic
discloses the promotion; `waves/W7-makeup-selection.md:38` independently shows row 44 as "GPLv3 —
exception" (disclosure judged, per the ask; the underlying license question was settled by the user),
base-commit 2c2700dcc…, date 2026-09-30, lane `w7-cu-0044-adabasic` (matches the coverage.jsonl row
read this session: same lane, same artifact sha256, parse_exit 1, parse_state
parse-rejected-route-prelock, gate_verdict OK), reviewer `queued` — correct for a first review round
(ABA-24(1); no earlier round exists for this artifact).

### 6. Parse evidence (blocking) — no finding

VERIFICATION.md §adabasic records the command (`dune exec adabasic -- parse <artifact>`, executed via
`_build/install/default/bin/adabasic`), exit 1, mechanical state `parse-rejected-route-prelock`, and
the full first diagnostic line. I reproduced the gate myself from `/Users/angerman/Projects/zw3rk/cabol`
(command below): exit 1, identical diagnostic
`…CU-044-minswap-dex-v2.abas:145:1: [ABAS-E2101] TARGET requires a dotted target name`. Artifact line
145 is `TARGET PlutusV3` — the locked spelling; the same command on the locked fixture exits 1 with
the same code at `family_vesting_claim.abas:2:1`. A5/A6 satisfied.

## A6 determination

**a6_confirmed = true.** (a) Every locked-surface form the artifact uses is fixture / Phase 8
authority / style-guide sanctioned (class 2 above); the rejected form is the fixture's own `TARGET
PlutusV3` spelling. (b) The parse failure is reproduced this session and is logged in VERIFICATION.md.

## Findings

- **F-1 (observation, non-blocking; narrative accuracy in the artifact banner):** `.abas:57-59` says
  "UpdatePoolStakeCredential requires the whole datum equal (:332) and, unlike UpdatePoolFee, pins no
  address (:303 is the only address pin in the three arms)". The parenthetical is imprecise:
  `validate_update_pool_parameters` pins the pool address in **two** of its three arms —
  `pool_validation.ak:303` (UpdatePoolFee) and `pool_validation.ak:330` (UpdateDynamicFee). The
  load-bearing statements around it are correct and in fact subsume the truth ("UpdateDynamicFee
  freezes everything except allow_dynamic_fee" — the address included; "UpdatePoolStakeCredential …
  pins no address" — true). No enforcement consequence: the whole leg is a fail-closed REJECT and
  LIMITATIONS §adabasic covers all output-address pins as inexpressible. Recommend correcting the
  parenthetical to cite both pins (":303 and :330") at the controller's next touch of the file; it
  does not block acceptance and does not contradict the artifact's own bytes or the companions'
  claims.
- **F-2 (reconciliation item for the controller, not a per-cell defect, per the ask's W7 rule):**
  unit CU-044 records four purpose postures across its five languages — adabasic (this cell)
  spending/rewarding built-as-spending, cabol spending+rewarding, pascard spending (dropped sibling
  disclosed), karda spending/withdrawing, cardalog spending+withdrawal. Each cell discloses its own
  posture honestly in SOURCE.md; the cross-language divergence (and the rewarding-vs-withdrawing
  vocabulary spread) is a unit-level reconciliation item for the controller, recorded here per the
  ask. The adabasic cell's own disclosure is internally consistent and flags the vocabulary question
  itself.
- **F-3 (observation):** LIMITATIONS §adabasic cites the CU-128 posture (a same-wave, not-yet-reviewed
  unit) for declining ABA-24(3) datum relocation of the validator parameters. The justification
  stands independently on the style guide's own ABA-24(3) fallback sentence ("where datum relocation
  would change the policy, record the gap … don't invent a `CONST` spelling and don't fabricate a key
  hash") plus ABA-16, so nothing load-bearing rests on an unaccepted precedent; noted so the citation
  is not mistaken for accepted-wave authority.

No blocking findings in any of the six classes.

## Checks run (this session)

1. `shasum -a 256` on the artifact and the pinned corpus source → `d6847bd5…af352` and
   `f6a2d12f…382b4` — both match the ask and the header/SOURCE records exactly.
2. Read the pinned `validators/pool_validator.ak` in full (391 lines) and the artifact in full.
3. `_build/install/default/bin/adabasic parse
   /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-044-minswap-dex-v2/CU-044-minswap-dex-v2.abas`
   from `/Users/angerman/Projects/zw3rk/cabol` → exit 1, diagnostic
   `…CU-044-minswap-dex-v2.abas:145:1: [ABAS-E2101] TARGET requires a dotted target name` — identical
   to VERIFICATION.md's record (A6 reproduction; artifact line 145 is `TARGET PlutusV3`).
4. Control run: the same command on `test/family/locked_fc01/family_vesting_claim.abas` → exit 1,
   `family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires a dotted target name` — the pre-lock
   route rejects the locked fixture's own TARGET spelling, confirming the artifact's rejection is the
   expected locked-surface behavior, not an unsanctioned construct.
5. Verified ~35 banner line citations against the pinned snapshot and its siblings via sed/grep reads:
   `types.ak:28-50,52-56,58-62,64-75,325`; `pool_validation.ak:19-56,58-217,219-334,303,330,332,
   349-422,376,378,536-576`; `utils.ak:23,29,37,40,51,54,58,61,63,190-209,405-412,482-494,518-547`;
   `order_validation.ak:1109-1194,1268`; and every pool_validator.ak citation (:22-139, :34-38,
   :39-93, :49, :63-68, :69-92, :94-136, :104, :112, :122-126, :128, :141-391, :173-177, :185-197,
   :199-238, :243-248, :250-255, :297-388, :374). All correct except F-1's parenthetical. Also
   verified the fee-bound constants (5/2000 base, 1666/5000 sharing), both NFT token-name hexes
   (`4d5350`, `4d534753`), `min_pool_ada = 4500000`, the three `authorize_pool_license` arms, the
   `has_only_pool_and_author` shape, the LP-delta conjunct, and `amount_out >= minimum_receive` /
   out-value equality — each in the function bodies, not just signatures.
6. Read the Phase 8 authority HTML LD-A3 table and LD-A4 section (:693-775) — SELECT CASE REDEEMER /
   CASE ELSE / `REJECT "…"` / TARGET / USES / DIM sanction confirmed; locked-surface inventory :699.
7. Convention checks: `grep "' lane:" */*.abas` (W-wave lane form `w7-cu-0044-adabasic` matches all
   154 artifacts' pattern); `grep "^USES" */*.abas` (71 `DatumV1` stand-ins, 6 `PoolDatumV1`);
   CONTRACT-line position survey (banner 143 lines vs median 74 / max 198); read accepted precedent
   `CU-017-…-escrow-aiken.abas` in full (the ABA-22 reject-all DO).
8. `git grep VestingDatumV1 2c2700dcc -- src/ test/` → locked fixtures only; `git grep -li schema
   2c2700dcc -- src/adabasic` → nothing (corroborates "no schema products resolve at this base").
9. Read-only `grep` of `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` for the CU-044 adabasic
   row → lane `w7-cu-0044-adabasic`, artifact sha256 match, `parse_exit 1`, `parse_state
   parse-rejected-route-prelock`, `gate_verdict OK`, reviewer `queued` (r1).
10. `git log --oneline -2 -- <unit dir>` → `0851e64b7 campaign(w7): author 135 makeup-wave
    artifacts…`; `git status --porcelain <unit dir>` → clean (artifact unmodified since commit).

## What I did NOT check

- The other four language cells of this unit (cabol/pascard/karda/cardalog artifacts) were read only
  at the level of SOURCE.md/LIMITATIONS.md/VERIFICATION.md entries for reconciliation context (F-2);
  they each get their own review.
- The controller's process claims in SOURCE.md ("pre-resolved and hash-verified provenance; each lane
  re-verified independently (5/5 provenance_ok)") — not independently verifiable from the repo; the
  adabasic lane's own sha256 verification I did reproduce.
- The upstream license beyond the row value (pinned LICENSE.md / aiken.toml divergence is disclosed
  in the cardalog section, not adabasic's) — the license question was settled by the user's
  2026-09-30 ruling; I judged only the disclosure (class 5).
- Same-wave peer citations (CU-128, CU-115 vocabulary) could not be opened as accepted precedent;
  where load-bearing I verified the underlying justification against the style guide directly (F-3).
- No builds were run (ask prohibition); no corpus code was executed (the pinned repo was only read);
  the existing `_build/install/default/bin/adabasic` binary was used for the parse gate as the ask
  directed. No campaign ledger, src/, test/, or artifact file was modified; my only writes are
  REVIEW.md and SHA256SUMS in this dossier.
