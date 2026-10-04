# W7 round-1 senior review — CU-043-sundaeswap-v3-contracts × adabasic

**Verdict: ACCEPT** (accepted-pending-route per plan A6 — a6_confirmed, route rejects the locked surface)
**Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max — review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md); W7 r1 per campaign plan T-21.
**Date:** 2026-09-30 (review session). Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
**Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-043-sundaeswap-v3-contracts/CU-043-sundaeswap-v3-contracts.abas` (sha256 `78081bab823d234ece167fad7581a05d60445d554da0449bacb5d0d9ca51ba5c`, verified this session; committed in `0851e64b7`, unit dir clean in `git status --porcelain`).

## Verdict header line

`CU-043-sundaeswap-v3-contracts adabasic r1 GLM-5.3 ACCEPT accepted-pending-route a6_confirmed`

## Six scored classes

### 1. Fidelity (blocking) — no finding

The source (`validators/pool.ak`, read in full this session, sha256 verified) is a dual-purpose
spend+mint multivalidator (`pool`, :51-561) plus a second withdraw-zero rewarding stake validator
(`manage`, :703-871). The artifact renders the spend arm — the only sanctioned purpose on this
surface (ABA-20) — as an explicit reject-all ladder over the source's exact redeemer shape
(`PoolScoop`/`Manage`, source `lib/types/pool.ak:37-61`, PoolScoop-then-Manage order verified) plus
`CASE ELSE`. Dual-purpose/multi-validator handling is recorded, not swapped: header `purpose:`
line, banner (:115-142), and LIMITATIONS.md §adabasic all disclose mint + manage as purpose gaps.

Every policy-bearing conjunct family of the source is enumerated with line citations I verified
against the pinned file. Sample verified exact: spend arm :55-335, PoolScoop :96-304, datum pins
:295-303, scooper gate :243-255, market-open :261, value shape :269-282, Manage :305-333, mint arm
:337-556 (CreatePool :343-517 / MintLP :533-546 / BurnPool :547-554), default fail :558-560,
manage :703-871 (WithdrawFees :723-815 / UpdatePoolFees :817-868). Sibling citations verified
byte-accurate: `lib/types/pool.ak` PoolDatum :6-34 with exactly the 8 fields the banner names
(identifier, assets, circulating_lp, bid/ask_fees_per_10_thousand, fee_manager, market_open,
protocol_fees), PoolRedeemer :37-61, PoolMintRedeemer :64-88, ManageRedeemer :91-96;
`lib/types/settings.ak` SettingsDatum :11-71 and find_settings_datum :88-101 (first reference
input, NFT-under-policy gate, inline decode — as the banner describes); `lib/shared.ak`
own_input_index :65, count_orders :144-159, is_sqrt :162-164, pool_lp_name :227,
pool_token_names :217-241, fees_in_legal_range :309-314. The banner's "counts script inputs minus
one" is exact — `exact_non_order_script_inputs = 1` (`lib/shared.ak:130`).

The reject-all posture is the highest expressible rung (ABA-22(b)) and the net relation is stated
correctly in LIMITATIONS.md: "Artifact accepts nothing: net relation vs the source spend arm is
strictly stronger (accepts strictly fewer transactions)". The one expressible conjunct
(market-open, :261) is declined with recorded reasoning — rendering it alone would accept
unverified scoops, and no ABA-21 boundary pin exists for aiken's `interval.is_entirely_after`
(only vodka/opshin helpers are pinned) — and spelling a REQUIRE inside a case that ends in REJECT
would not change the net relation. Parameters are recorded, not datum-relocated, with an ABA-24(3)
justification (all consumer legs inexpressible; relocation would only distort the datum shape).
No silent simplification: nothing accepts, and everything is recorded.

### 2. Surface legality (blocking) — no finding

Every form in the artifact is sanctioned: `CONTRACT FamilySundaeSwapPool` / `TARGET PlutusV3` /
`USES PoolDatumV1` / `VALIDATOR Pool` + `SPENDING CONTEXT Ctx` / `DIM PoolState AS PoolDatum =
Ctx.Datum` / `SELECT CASE REDEEMER` … `CASE` … `CASE ELSE` … `END SELECT` / `REJECT "…"` /
`END VALIDATOR` / `END CONTRACT`, apostrophe comments only — fixture
(`test/family/locked_fc01/family_vesting_claim.abas:1-15`, sha256 re-verified by style guide) plus
the LD-A4 supplemental SELECT CASE form (Phase 8 authority
`lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html:746-762`,
grep run this session; also :699 for the locked-surface inventory). No invented syntax, no
pre-lock forms (no `WITH`, `MATCH`, `TRANSACTION_*` builtins, `MINTING CONTEXT`, loops, `CONST`),
no cross-language leakage. `USES PoolDatumV1` follows the campaign datum-module stand-in
convention (6 prior accepted `.abas` artifacts use `USES PoolDatumV1`; the schema note is recorded
in the banner and LIMITATIONS). Subject disclosure (spend rendered; mint/manage gaps) is present
in header + banner + LIMITATIONS. Route behavior is not the legality test: the parse failure at
`TARGET PlutusV3` is the pre-lock route rejecting the locked fixture's own TARGET spelling —
evidence, not a defect (A6; reproduced below).

### 3. Idiomaticity (quality) — no finding

Naming and layout match both the fixture and accepted precedent: `Family<Unit><Phrase>` contract
name (ABA-17), one-word role validator (`Pool`), `PoolState` typed local (the `<Name>State` DIM
shape appears in 6 accepted artifacts — EscrowState/FaucetState/CrowdfundState et al. — alongside
the fixture's `<Name>Datum`), REJECT messages in the CU-017 house style ("… cannot be verified" /
"unsupported redeemer"; `CU-017-…-escrow-aiken.abas:48,57,63,65` compared this session), one
statement per line, four-space indent, rationale comments before each leg. The whole shape is the
CU-017 reject-all ladder that ABA-22 names as the DO for wholly-inexpressible policies.

### 4. Honesty (blocking) — no finding

Audited every testable SOURCE.md/LIMITATIONS.md adabasic claim: provenance fields (verified
against reality above), artifact path, purpose disclosure, all inexpressibility claims (spot-checked
against the source lines and the ABA rule inventory in the style guide), the count_orders reading,
the parameter posture, the datum schema note, the parse-gate attribution (the lane ran no parser —
the controller's gate is recorded in VERIFICATION.md and coverage.jsonl `gate_verdict: OK`). No
overstated fidelity, no missing limitation family, no fabricated verification data. The
LIMITATIONS "lane uncertainties" paragraph correctly discloses the empty corpus license record,
the absent ABA-21 aiken-helper pin, and the interface-level treatment of `lib/calculation/process.ak`
(the row pins pool.ak only).

### 5. License/provenance (blocking) — no finding

Header carries all required fields with exact values: unit-id CU-043-sundaeswap-v3-contracts,
corpus-row CC-0043, source-repo, source-commit be33466b…, source-path validators/pool.ak,
source-sha256 ceaa909e… (byte-verified this session), license `unknown` (the ruled value recorded
verbatim per the user's 2026-09-30 W7 promotion; the empty corpus record is disclosed in SOURCE.md
and LIMITATIONS — disclosure judged, per the ask), base-commit 2c2700dcc…, date 2026-09-30, lane
`w7-cu-0043-adabasic` (matches coverage.jsonl; the W7 wave's recorded prefix), reviewer `queued` —
correct for a first review round.

### 6. Parse evidence (blocking) — one non-blocking observation (F-1)

VERIFICATION.md records command (`_build/install/default/bin/adabasic parse <artifact>`), exit 1,
mechanical state `parse-rejected-route-prelock`, and diagnostic. I reproduced the gate myself
(command below): exit 1, same file:line:col, same code ABAS-E2101. See F-1 for the one-word
transcription difference in the recorded message text.

## A6 determination

**a6_confirmed = true.** (a) Every locked-surface form the artifact uses is fixture/Phase 8/
style-guide sanctioned (class 2 above); the rejected form is the fixture's own `TARGET PlutusV3`
spelling. (b) The parse failure is reproduced this session and is logged in VERIFICATION.md.

## Findings

- **F-1 (observation, non-blocking, class 6):** VERIFICATION.md's adabasic diagnostic ends
  "…[ABAS-E2101] TARGET requires a dotted target"; my reproduction emits "…[ABAS-E2101] TARGET
  requires a dotted target **name**" (current message string: `src/adabasic/syntax_parser.ml:1020`).
  Code, location (`.abas:166:1`), exit code and mechanical state all match exactly; the recorded
  text is a one-word truncation, identical in the controller's coverage.jsonl gate row, so it
  originates in the controller's transcription, not the lane. Does not affect A5/A6; noted so a
  future gate-log audit does not mistake it for a mismatched run.
- **F-2 (reconciliation item for the controller, not a per-cell defect, per the ask's W7 rule):**
  unit CU-043 renders two subjects across its five languages — the cabol cell declares the MINT
  boundary (CreatePool/MintLP/BurnPool) as its subject while adabasic (this cell), pascard, karda
  and cardalog render the SPEND side. Each cell discloses its own subject honestly (SOURCE.md
  records all five declarations); the cross-language subject divergence is a unit-level
  reconciliation item for the controller, recorded here per the ask.

No blocking findings in any of the six classes.

## Checks run (this session)

1. `shasum -a 256` on the artifact and the pinned corpus source → `78081bab…51ba5c` and
   `ceaa909e…8cc8d5a` — both match the ask/VERIFICATION/SOURCE records exactly.
2. Read the pinned `validators/pool.ak` in full (872 lines) and the artifact in full.
3. `_build/install/default/bin/adabasic parse
   /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-043-sundaeswap-v3-contracts/CU-043-sundaeswap-v3-contracts.abas`
   from `/Users/angerman/Projects/zw3rk/cabol` → stderr
   `…CU-043-sundaeswap-v3-contracts.abas:166:1: [ABAS-E2101] TARGET requires a dotted target name`,
   exit 1 (A6 reproduction; artifact line 166 is `TARGET PlutusV3`).
4. Spot-checked ~40 banner line citations against the pinned source plus sibling files
   `lib/types/pool.ak`, `lib/types/settings.ak`, `lib/shared.ak` (sed/grep reads; results above).
5. Grepped the Phase 8 authority HTML for the LD-A4 SELECT CASE/CASE ELSE sanction (found at
   :746-762) and the locked-surface inventory (:699).
6. Grepped coverage.jsonl for the CU-043 adabasic row → lane `w7-cu-0043-adabasic`, sha256 match,
   `parse_exit 1`, `parse_state parse-rejected-route-prelock`, reviewer `queued` (r1).
7. Compared the artifact against accepted precedents: read `CU-017-…-escrow-aiken.abas` in full
   (the ABA-22 reject-all DO), heads of `CU-041`/`CU-005`/`CU-112`, and grepped DIM/USES spellings
   across all accepted `.abas` artifacts (`DIM PoolState AS PoolDatum` ×6, `USES PoolDatumV1` ×6).
8. `grep -rn "E2101|dotted target" src/adabasic/` → message string confirmation for F-1.
9. `git log --oneline -2 -- <artifact>` → `0851e64b7 campaign(w7): author 135 makeup-wave
   artifacts…`; `git status --porcelain` on the unit dir → clean.

## What I did NOT check

- The other four language cells of this unit (cabol/pascard/karda/cardalog artifacts) were read
  only at the level of SOURCE.md/LIMITATIONS.md/VERIFICATION.md entries for reconciliation context
  (F-2); they each get their own review.
- The same-wave sibling citations I could not open as accepted precedent (CU-128, CU-165, CU-052,
  CU-052/CU-113/CU-010 posture references): their W7 reviews are queued alongside this one; I
  verified the accepted CU-017 precedent directly instead, which is the one ABA-22 itself
  names as the DO.
- The vendored-stdlib `interval.is_entirely_after` body and the aiken.lock pin claims in the
  karda/cardalog uncertainty notes — this cell spells no boundary reading, so nothing in the
  adabasic artifact depends on them.
- The corpus row's license question itself — settled by the user's 2026-09-30 ruling; I judged
  only the disclosure (class 5).
- No builds were run (ask prohibition); the existing `_build/install/default/bin/adabasic` binary
  was used for the parse gate as the ask directed.
