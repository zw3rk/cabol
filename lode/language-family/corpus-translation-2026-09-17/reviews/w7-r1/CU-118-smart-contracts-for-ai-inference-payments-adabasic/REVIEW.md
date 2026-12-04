# REVIEW — CU-118-smart-contracts-for-ai-inference-payments x adabasic (W7 r1)

- **Verdict: ACCEPT** (record accepted-pending-route — a6_confirmed true, route rejects)
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution direction (CLAUDE.md), after the Kimi allowance was exhausted.
- **Date:** 2026-09-30. **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
- **Round:** W7 review round 1 (campaign plan T-21).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-118-smart-contracts-for-ai-inference-payments/CU-118-smart-contracts-for-ai-inference-payments.abas`

## Verdict header line

`CU-118-smart-contracts-for-ai-inference-payments | adabasic | W7-r1 | ACCEPT (accepted-pending-route; a6_confirmed=true) | reviewer GLM-5.3 | 2026-09-30`

Zero blocking findings across the six rubric classes. Three non-blocking
observations recorded below (one idiomaticity note, one citation nit, one
unit-level reconciliation item for the controller).

## Checks run (all executed in this session)

1. `shasum -a 256` on the artifact → `d07d8fc717a723135c56d23fe9775691d1a76c3e93278d94da71b4eb86e7142c` — matches the ask's expected hash. PASS.
2. `shasum -a 256` on the corpus source of record
   `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/unboundedmarket/Smart-Contracts-for-AI/85fd9d2bf263/onchain/contract.py`
   → `b11f066ab10c8bf878d0d15db6726811d8a637b9a96a117386cdcf41b42e2017` — matches the pin. Read the file in full (179 lines). PASS.
3. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` → `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` — matches the style guide's tier-1 pin. PASS.
4. Parse reproduction (the ask's exact command, run from `/Users/angerman/Projects/zw3rk/cabol`):
   `_build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-118-smart-contracts-for-ai-inference-payments/CU-118-smart-contracts-for-ai-inference-payments.abas`
   → exit **1**, diagnostic:
   `examples/corpus-idiomatic/cardano-2026-08-29/CU-118-smart-contracts-for-ai-inference-payments/CU-118-smart-contracts-for-ai-inference-payments.abas:100:1: [ABAS-E2101] TARGET requires a dotted target name`.
   Matches VERIFICATION.md's recorded exit 1 / mechanical state `parse-rejected-route-prelock` / first diagnostic prefix `…abas:100:1: [ABAS-E2`. PASS.
5. Parse of the locked fixture itself:
   `_build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas`
   → exit 1, `family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires a dotted target name` — the campaign-base route rejects the locked surface's own `TARGET PlutusV3` spelling (pre-lock route wants a dotted name); the artifact's rejection at its own `TARGET PlutusV3` (line 100) is the same locked-surface evidence, not a defect. PASS.
6. Helper-semantics verification: read the pinned sibling
   `…/85fd9d2bf263/onchain/utils.py` in full (23 lines).
   `after_ext(a, b)` = `compare_upper_lower_bound(UpperBoundPOSIXTime(b, TrueData()), a.lower_bound) == 1` (utils.py:17-22); the tie rule (utils.py:8-14) returns 1 on equal limits unless both bounds are closed. So: closed lower bound `t` passes iff `b < t`; open lower bound `t` passes iff `b <= t`. Under LD-A3's `Ctx.ValidityStart` (closed `t`→`t`, open `t`→`t+1`ms) both arms reduce exactly to `F > b`. The artifact's `REQUIRE Ctx.ValidityStart > SubscriptionState.NextPaymentDate` (`.abas:121`) is the correct ABA-21 helper-pinned strict spelling — and correctly distinguished from CU-112's inclusive `>=` (different helper: opshin `contains`). PASS.
7. Whitespace/layout audit of the artifact: 0 tab lines, 0 trailing-whitespace lines, 0 CR lines, file newline-terminated; only line 6 (the `source-sha256` key, 81 cols) exceeds 80. No comment markers other than apostrophe (the one `//` hit is inside the `https://` URL on line 3 — a false positive of my grep pattern, not a C-style comment). PASS — the lane's "no tabs/trailing whitespace" claim verified true.
8. Convention survey across all 154 `.abas` artifacts in the campaign tree: lane ids are `wN-cu-NNNN-adabasic` per wave (W1–W7); reviewer tokens: 125 bare `queued`, 29 `queued (a senior review is pending; you never self-accept)` spread over accepted W2–W7 artifacts. The artifact's `w7-cu-0118-adabasic` and parenthetical queued token are both established campaign forms. PASS.
9. Precedent reads (accepted artifacts): CU-017 `.abas` (SELECT CASE indent shape — CASE at +1 level inside the validator, statements at +2, whitespace-verified with cat -A), CU-012 `.abas:96-151` (REQUIREs in source order then `REJECT` in fail-closed legs — ABA-22 rung b — and the `CampaignState` DIM-local naming precedent), CU-112 `.abas:36-37` (`IN Ctx.Signers`, `>=` inclusive family), CU-106 LIMITATIONS (net-relation placement conventions). PASS.
10. Provenance cross-checks: header row id/repo/pin/path/sha/license/base/date/lane all present and correct against the ask's row data and my own hash runs; `waves/W7-makeup-selection.md:13,50` confirms CC-0118 as a GPLv3 user-ruling license-exception promotion, matching the SOURCE.md/LIMITATIONS disclosures. PASS.
11. Source line-citation audit: every `:NN-NN` citation in the artifact's comment block checked against `contract.py` (redeemers :8-40; datum :43-52; helper :55-56; validator :58-179; purpose assert :66; Update :68-73; Unlock :75-116 with :82-85/:87-88/:90-92/:94-100/:102-116; PauseResume :118-175 with :120-124/:127-128/:131/:133-146/:147-166/:169-170/:173-175; Invalid Redeemer :178-179). All accurate. PASS.
12. Source-defect verification: the UnlockPayment branch computes `new_subscription_datum` (contract.py:106-115) and `output_datum` (:116) with **no** equality assert — dead bindings, unlike PauseResume's assert at :170. The artifact's "recorded, not repaired" claim (`.abas:43-48`, LIMITATIONS adabasic) is true. PASS.

## Per-class scoring

### 1. Fidelity (blocking) — clean

Every policy-bearing element of the source is traced or recorded:

- Spending purpose (contract.py:66) → `SPENDING CONTEXT Ctx` (`.abas:104`); header `purpose: spending`. Purpose preserved (A9).
- Typed datum decode (opshin typed parameter) → single `DIM SubscriptionState AS SubscriptionDatum = Ctx.Datum` (`.abas:105`, ABA-07).
- UpdateSubscription (contract.py:68-73): owner-signature check — the whole check — rendered exactly: `REQUIRE SubscriptionState.OwnerPubKeyHash IN Ctx.Signers` + `ACCEPT` (`.abas:112-113`). The header's reasoning that the docstring's update examples are off-chain freedom, not on-chain checks, is correct (the source branch contains only the signature assert).
- UnlockPayment (contract.py:75-116): model-owner signature (`.abas:120`, source order preserved) and the matured fence (`.abas:121`, strict `>` — verified from utils.py, check 6); not-paused gate, funds floor, and the (upstream-absent) datum assert all recorded as gaps with fail-closed posture (`.abas:122-129`, LIMITATIONS adabasic bullets 1/4/6). No silent simplification.
- PauseResumeSubscription (contract.py:118-175): signature rendered (`.abas:137`); pause/resume fork, datum rotation, output-datum equality, unchanged balance all recorded gaps, fail-closed (`.abas:130-138`, LIMITATIONS bullets 2/3/5/6).
- Else-branch `assert False, "Invalid Redeemer"` (contract.py:178-179) → `CASE ELSE REJECT "unsupported redeemer"` (`.abas:139-142`).
- Net acceptance relation (`.abas:90-97`): artifact accepts exactly the owner-signed UpdateSubscription spends (the same class the source accepts on that leg — same datum-decode + same signature predicate) and rejects everything else; the source conditionally accepts model-owner unlocks/pause/resumes. Accept-set is a proper subset → "strictly stronger than the source" is true. I verified this by my own reading of both texts, not from the self-report.

### 2. Surface legality (blocking) — clean

Every form is sanctioned; judged by sanction, not route acceptance:

- `CONTRACT Family<Phrase>` / `TARGET PlutusV3` / `USES <Module>` / `VALIDATOR` / `    SPENDING CONTEXT Ctx` / `END VALIDATOR` / `END CONTRACT` — fixture lines 1-15 (ABA-01/03/04).
- `DIM … AS … = Ctx.Datum` — fixture:7 (ABA-07).
- `SELECT CASE REDEEMER` / `CASE <Label>` / `CASE ELSE` / `END SELECT` — LD-A4 supplemental form (ABA-12); accepted precedent CU-017/CU-106/CU-012 use the identical shape and indent.
- `REQUIRE <field> IN Ctx.Signers` — fixture:10 (ABA-15); `REQUIRE Ctx.ValidityStart > <field>` — fixture:11's comparison family + ABA-21 strict spelling (CU-005 `.abas:43`, CU-041 `.abas:41`).
- `ACCEPT` (fixture:13, ABA-05); `REJECT "…"` quoted (ABA-06).
- Apostrophe comments only (ABA-02/18). No `WITH`, no `MATCH/WHEN`, no `TRANSACTION_*` builtins, no loops, no `CONST`, no boolean operators, no invented context fields (`Ctx.Signers` and `Ctx.ValidityStart` are the only projections used — exactly ABA-08's sanctioned pair). No cross-language leakage.
- `USES SubscriptionDatumV1` stand-in: the recorded `<SourceDatumName>V1` campaign convention (CU-106 LIMITATIONS names it; CU-005 `AuctionDatumV1`, CU-041/CU-112 `VestingDatumV1` precedents), disclosed in LIMITATIONS. Legal.
- Route behavior (A6): the parse failure is on the locked-surface `TARGET PlutusV3` itself and the locked fixture fails the same route with the same `[ABAS-E2101]` code (checks 4-5) — evidence, not a defect.

### 3. Idiomaticity (quality) — one minor note (non-blocking)

The artifact reads like the fixture and the accepted campaign line: linear REQUIREs in policy order with rationale comments (ABA-10), PascalCase names throughout (`FamilyAiInferencePayments`, `Subscription`, `SubscriptionState`, `OwnerPubKeyHash`/`ModelOwnerPubKeyHash`/`NextPaymentDate` — ABA-17; the `…State` DIM-local name has the accepted CU-012 `CampaignState` precedent), CASE labels mirror the source constructor names (CU-017/CU-106 precedent), four-space indents, one statement per line, fail-closed legs cite ABA-22 rung b with the CU-012/CU-017 message style ("… cannot be verified").

**Observation I-1 (ABA-22 letter, non-blocking):** the adabasic section of `LIMITATIONS.md` does not carry an explicit net-acceptance-relation sentence, while the pascard/cardalog/karda sections of the same file do. The accurate, fully-worded relation IS present in the artifact's own header (`.abas:90-97`, "Net acceptance relation vs the source: … strictly stronger than the source overall") — the placement CU-106's accepted record describes ("the net relation … stated in the artifact comment block"), and accepted precedent CU-112 (r1 ACCEPT) likewise has no such sentence in its adabasic LIMITATIONS section. Not a deviation from accepted precedent; the controller may add the one-sentence cross-reference when recording the verdict.

**Observation I-2 (citation nit, non-blocking):** the header grounds after_ext as "onchain/utils.py:11-17"; the helper pair actually spans utils.py:3-22 (tie rule :8-14, `after_ext` :17-22). The range :11-14 does contain the decisive tie rule and :17 the after_ext def, and the semantic derivation stated in the comment is exactly what the code does (verified, check 6) — imprecise span, correct content.

### 4. Honesty (blocking) — clean

Every testable claim in SOURCE.md/LIMITATIONS.md (adabasic)/VERIFICATION.md audited true:

- Provenance hashes: verified myself (checks 1-2); "Provenance verified by lane: yes" is true.
- "Source defect preserved … the promised '(5)' datum-equality assert is absent upstream (contract.py:106-116)": verified true (check 12).
- "no tabs/trailing whitespace all passed": verified true (check 7).
- "CASE order follows the source's branch order (Update, Unlock, PauseResume), not CONSTR_ID order": verified true against contract.py:68/75/118 vs `.abas:108/114/130`.
- VERIFICATION.md adabasic block (exit 1, parse-rejected-route-prelock, first diagnostic `…abas:100:1: [ABAS-E2`): reproduced exactly (check 4). No fake data.
- "The two rendered REQUIREs bound nothing" (dead REQUIREs before the leg's REJECT): true by construction and honestly disclosed rather than hidden.
- The header's PostSharp-free reasoning about expressibility (boolean read/negation absent — ABA-20; no arithmetic; no indexed input/output or value projections — ABA-08) matches the style guide's capability table exactly. No overstatement found; no missing limitation found — every inexpressible source behavior I could enumerate from contract.py has a recorded entry.

### 5. License/provenance (blocking) — clean

Header (`.abas:1-12`) carries all required fields with correct values: unit-id, corpus-row CC-0118, source-repo, pinned commit 85fd9d2…, source-path, source-sha256 (hash-verified), license `GPL-3.0` recorded verbatim per the user's 2026-09-30 ruling, base-commit pin, date 2026-09-30, lane `w7-cu-0118-adabasic` (the wave convention — check 8). Reviewer token `queued (a senior review is pending; you never self-accept)`: this is round 1, no reviewer id is claimed, and the parenthetical form is an established campaign token (29 artifacts across accepted W2–W7 waves) — conforms. The W7 license-exception promotion is disclosed in SOURCE.md ("GPLv3 — user license exception 2026-09-30") and in the LIMITATIONS uncertainties; per the ask I judge the disclosure (present and accurate, cross-checked against `waves/W7-makeup-selection.md:13,50`), not the settled license question. No subject-selection issue: the source defines exactly one validator; no ABA-23 disclosure was needed.

### 6. Parse evidence (blocking) — clean

VERIFICATION.md records the mechanical gate for adabasic: command, exit 1, mechanical state `parse-rejected-route-prelock`, first diagnostic line — all matching my own reproduction (check 4). The mechanical-state law is quoted at the file top. PASS.

## A6 determination

**a6_confirmed = true.** (a) Every locked-surface form used by the artifact is sanctioned by the locked fixture, the Phase 8 authority (LD-A3/LD-A4/FAM-1/FAM-2), and the style guide (ABA-01…ABA-22), with accepted-campaign precedents for each shape (check 9). (b) The parse failure is reproduced by me and logged in VERIFICATION.md; the same route rejects the locked fixture itself with the same diagnostic code (check 5). The rejection stems from the sanctioned `TARGET PlutusV3` spelling, not from any unsanctioned construct. Record as **accepted-pending-route**.

## What I did NOT check

- I did not run `dune build`/`make` or any compiler beyond the `adabasic parse` binary the ask names (the binary existed and ran; no staleness finding to record).
- I did not execute corpus code, modify any artifact/ledger file, or consult the translator's self-report (not in the repo; not requested).
- I did not verify the GPL-3.0 LICENSE file inside the pinned corpus tree (the ask settles the license question by the 2026-09-30 user ruling; I judged the disclosure only).
- I did not re-derive the CONSTR_ID numbering claim (CONSTR_ID 0/1/2 at contract.py:14/27/36 — actually visible in the source I read: 14, 27, 36; recorded here as read, not separately executed).
- Sibling-language cells (.cabol/.pascard/.karda/.clog) of this unit are outside this review's scope; their postures inform the reconciliation note only.

## Reconciliation item for the controller (not a per-cell defect, per the review ask)

Unit CU-118 tells one policy story in direction (all five languages are at least as strong as the source; adabasic/pascard/cardalog fail-close the two model-owner legs) but not in degree: adabasic accepts the owner-signed UpdateSubscription class, karda rejects every spend (redeemer dispatch inexpressible there — disclosed in its LIMITATIONS), cabol translates the legs further. This is the unit-level posture divergence the ask directs be reconciled centrally, not scored against this cell.

## Findings summary

- **I-1 (idiomaticity, non-blocking):** LIMITATIONS.md adabasic section lacks the explicit ABA-22 net-relation sentence (present and accurate in the artifact header `.abas:90-97`; accepted precedent CU-106/CU-112 places/accepts it the same way).
- **I-2 (citation nit, non-blocking):** header cites `onchain/utils.py:11-17` for after_ext; the helper spans utils.py:3-22. Semantics correctly derived (verified).
- **R-1 (reconciliation, controller):** unit-level posture divergence across the five languages (above).

No class-1/2/4/5/6 findings. **Verdict: ACCEPT** — record accepted-pending-route.
