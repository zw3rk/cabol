# W7 r1 senior review — CU-118-smart-contracts-for-ai-inference-payments × cardalog

**VERDICT: ACCEPT** (recordable as accepted-pending-route; `a6_confirmed = true`)

- Reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 fourth substitution
  (CLAUDE.md), after the Kimi allowance was exhausted. Date of review: 2026-09-30 (session
  2026-10-02). Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W7 review
  round 1 (campaign plan T-21).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-118-smart-contracts-for-ai-inference-payments/CU-118-smart-contracts-for-ai-inference-payments.clog`
- Source of record: repo `unboundedmarket/Smart-Contracts-for-AI`, commit
  `85fd9d2bf2632e517fcfc701291a37e3a7c84bf0`, path `onchain/contract.py` (corpus row
  CC-0118, Payment / service escrow, license GPL-3.0).
- Bias control: the translator's self-report was never requested or read (not in the repo);
  SOURCE.md/LIMITATIONS.md were treated as controller-assembled claims and audited, none
  credited as proof. No other reviewer's W7-r1 dossier was read.

## A6 determination

`a6_confirmed = true`. (a) Every locked-surface form the artifact uses was individually
checked against the authorities (table below) — all sanctioned. (b) The parse failure is
reproduced and logged (class 6 below), and its located span is the module/2 export-list
bracket — the identical locked-surface form on which the byte-locked fixture itself is
rejected by today's pre-lock route (both reproduced this session).

## Six rubric classes

### 1. Fidelity — PASS

Source policy inventory (`onchain/contract.py`, read in full this session) vs artifact:

| Source element | Lines | Artifact rendering | Verdict |
|---|---|---|---|
| `assert isinstance(purpose, Spending)` | 66 | `spending_script(_TxOutRef, just(...))` head (CLG-03/04); other purposes = clause failure | faithful |
| Typed datum parameter (SubscriptionDatum required) | 44-52, 59 | `just(subscription_datum(...))` head pattern, 8 positions in exact source field order (owner, model_owner, next_payment_date, payment_intervall, payment_amount, payment_token, is_paused, pause_start_time); Nothing/mis-tagged datum fails the head | faithful |
| UpdateSubscription: owner signature is the whole check | 68-73, 71 | `selected_update(Action), tx_signer(TxInfo, Owner)` with Owner = datum position 1 | faithful, complete |
| UnlockPayment: model-owner sig, not-paused, after_ext fence, funds floor, rollover datum, resolve (no assert) | 75-116 | fail-closed rung (b): tag fact `unlock_payment_tag(0)`, no selecting clause; every guard individually listed with line numbers in header + LIMITATIONS cardalog section | recorded gap, CLG-17(b) |
| PauseResumeSubscription: model-owner sig, inputs[0]/outputs[0], current_time, pause/resume fork, asserts, arithmetic, datum construction, output-datum equality, funds equality | 118-175 | fail-closed rung (b): tag fact `pause_resume_subscription_tag(2)`, no selecting clause; all guards listed with line numbers | recorded gap, CLG-17(b) |
| `else: assert False` invalid redeemer | 178-179 | only tags 0/1/2 exist as facts; any other redeemer selects no clause | faithful |
| Source-side defect: UnlockPayment computes `new_subscription_datum` (106-115) and `output_datum` (116) but never asserts equality — the "(5) check" comment (105) is dead, unlike PauseResume's assert (169-170) | 102-116 | recorded in header (lines 75-80) and LIMITATIONS (cardalog section, "Source defect preserved"); not repaired | honest recording — verified against the source myself |

- The fail-closed posture on the two model-owner legs is CLG-17 rung (b) correctly applied
  (accepting on the expressible subset — model-owner signature — would authorize paused or
  unlimited withdrawals), matches the unit's pascard/adabasic siblings (one policy story,
  CLG-18) and the accepted CU-017 RecipientDeposit / CU-106 Micropayments precedents.
- `after_ext` STRICT claim re-derived by me from the pinned sibling
  `onchain/utils.py:3-22` (`compare_upper_lower_bound` returns 1 only when the closed-at-b
  upper bound is strictly below the range's lower bound; equal closed limits → 0 → fail;
  equal limits with an open lower bound → pass, i.e. effective lower bound b+1 > b): the
  header's reading and the would-be spelling `tx_validity_start(TxInfo, From),
  From > NextPaymentDate` (CLG-16 strict family, CU-041 spelling) are **exact**. The fence
  is documentation-only here (its leg is fail-closed), so nothing rides on it anyway.
- Net acceptance relation "strictly STRONGER than the source" verified by set reasoning:
  on tag 1 the artifact's accept class equals the source's (owner-signed updates); on tags
  0/2 and any other redeemer the artifact rejects everything, including contexts the
  source conditionally accepts; nothing source-rejected is accepted. Header states this
  with the disclosed liveness cost. Correct.
- No policy-bearing literal, branch, or operator is silently simplified. The source
  contains no key-hash or numeric policy constants, and the artifact fabricates none
  (CLG-10/CLG-19(3) compliant).

### 2. Surface legality — PASS

Every form in the artifact mapped to its authority:

| Form (artifact line) | Authority |
|---|---|
| `:- module(cu118_smart_contracts_for_ai_inference_payments, [subscription_spend/1]).` (134-135) | locked fixture:1 shape; module name = unit lowercase snake (CU-106 `cu106_...` precedent) |
| `:- use_module(cardano_plutus_v3).` / `:- use_module(subscription_datum_v1).` (136-137) | fixture:2-3; `<datum>_v1` naming per fixture `vesting_datum_v1`, CU-106 `payment_channel_datum_v1` |
| `:- plutus(v3).` `:- export_validator(subscription_spend/1).` `:- traversal_bound(tx_signer/2, signatories_of(1)).` (139-141) | fixture:5-7 verbatim shape; bound used by the entry's `tx_signer/2` call (CLG-13) |
| `:- predicate/1`, `:- argument/4`, `:- determinism/2` (148-159) | Phase 8 authority LD-D3 verbatim shapes (`PHASE8-DESIGN-ACTIONS.html`: "Use Prolog-shaped directives…", `:- predicate(tx_signer_candidate/2). :- argument(tx_signer_candidate/2, 1, tx_info, in). …`); accepted CU-037:104-112 / CU-061:108-116 / CU-106:114-122 precedents |
| tag facts `unlock_payment_tag(0).` etc. (161-163) | CLG-08 / FC05 `dispatch.clog:17-18` (`claim_tag(0).`) |
| `selected_update(Action) :- tx_redeemer_constr(Action), update_subscription_tag(Action).` (165-166) | CLG-08 / FC05 `dispatch.clog:20` verbatim idiom |
| deep head `script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, just(subscription_datum(...))))` (173-184) | fixture:10-17 (CLG-03/04/05); named underscore ignores per fixture |
| `tx_signer(TxInfo, Owner)` (187) | fixture:18 / CLG-06 |
| percent comments only | CLG-01 |

Mechanical scans run this session: 0 `/* */`/`#` comment markers, 0 cut/`->`/`;`/`once`/
`findall`/`forall`/`bagof`/`setof`/`not`/`\+` occurrences, 0 Mercury `pred … is` lines, 0
host-language imports, 0 embedded UPLC, 1 module per file, 0 tabs / 0 non-ASCII / 0 CR /
0 trailing whitespace, newline-terminated. No cross-language leakage. No invented syntax.

Route behavior is not the legality test per the rubric: the artifact is rejected by
today's pre-lock route at the module export-list bracket (class 6) — the same form, at the
same grammatical position class, on which the locked fixture itself is rejected. Evidence,
not a defect.

### 3. Idiomaticity — PASS (one non-blocking convention note)

The artifact reads like the canonical pattern stack: locked-fixture skeleton + FC05
tag-dispatch idiom + CU-106 fail-closed-tag treatment. Naming is policy-descriptive
snake_case with uppercase variables (CLG-14); tag order follows source CONSTR_ID order;
layout matches the cited precedents. One convention deviation recorded as finding F-1
(non-blocking) below.

### 4. Honesty — PASS

Every testable companion claim audited:

- All ~30 source line citations in the artifact header spot-checked against
  `onchain/contract.py` — every one correct (58-179 validator span, 43-52 datum, 55-56
  helper, 8-40 redeemers, 66 purpose assert, 68-73/71 update, 75-116 unlock with 78-79,
  82-85, 88, 90-92, 94-100, 103, 105, 106-115, 116, 118-175 pause/resume with 121-124,
  127-128, 131, 133/147, 135/149, 152-155, 137-146/157-166, 169-170, 173-175, 178-179).
- The after_ext strictness claim re-derived independently — exact (class 1 above).
- The source-defect claim verified directly in the source (no equality assert at
  102-116; contrast the assert at 169-170).
- The net-relation claim verified by my own reasoning.
- VERIFICATION.md's cardalog gate reproduced (class 6). No fabricated verification data.
- The header is meticulous about what is NOT rendered; no overstated fidelity found.

### 5. License/provenance — PASS

Header block complete: unit-id, corpus-row CC-0118, repo, commit, path, source-sha256
(independently re-verified: `b11f066a…e2017`), license `GPL-3.0` verbatim per the
2026-09-30 user ruling, purpose `spending`, base-commit `2c2700dc…`, date 2026-09-30, lane
`w7-cu-0118-cardalog`, reviewer `queued (…)`. Lane id matches the uniform W7 cardalog
wave convention (all 25 cells `w7-cu-<NNNN>-cardalog`, surveyed this session; the
`w<N>-cu-…` form is the accepted W1-W4 convention — w1-cu-0001, w2-cu-0006/0106, w3-cu-0013,
w4-cu-0010). Reviewer token correctly `queued`-prefixed (this artifact has not been
through an earlier review round; no self-acceptance). W7 promotion disclosure chain
complete and accurate: `waves/W7-makeup-selection.md:50` ("GPLv3 — exception", one of the
four copyleft rows promoted by the 2026-09-30 user ruling), SOURCE.md ("GPLv3 — user
license exception 2026-09-30"), LIMITATIONS cardalog uncertainties, and the pinned tree's
own `LICENSE` verified verbatim GPL-3.0 this session. Per the ask, the disclosure is
judged — it is complete; the underlying license question was settled by the user.

### 6. Parse evidence — PASS (reproduced)

Command run from `/Users/angerman/Projects/zw3rk/cabol` (pre-existing
`_build/install/default/bin/cardalog` symlink, no build — per the ask):

```
$ _build/install/default/bin/cardalog check /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-118-smart-contracts-for-ai-inference-payments/CU-118-smart-contracts-for-ai-inference-payments.clog
cardalog check: CLOG-LC2-E-PARSE: /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-118-smart-contracts-for-ai-inference-payments/CU-118-smart-contracts-for-ai-inference-payments.clog:135:11-135:11: invalid character '['
exit=1
```

Matches VERIFICATION.md's cardalog block: same command (via the install bin), exit 1,
mechanical state `parse-rejected-route-prelock`, and the recorded diagnostic is a
truncated prefix of my reproduced output (the ask's expected first diagnostic line ends at
`…CU-118-smart-contracts-for-ai-infer`; mine extends it through `:135:11-135:11: invalid
character '['`). Cross-check: the locked fixture rejected identically this session —
`cardalog check: CLOG-LC2-E-PARSE: …/test/family/locked_fc01/family_vesting_claim.clog:1:33-1:33: invalid character '['`, exit 1 — so the artifact's rejection is the documented
pre-lock baseline behavior (HARNESS.md 2026-09-22 class) on a locked-surface form, i.e.
A6 evidence.

## Findings

- **F-1 (non-blocking, quality / CLG-12 convention):** CLG-12 instructs "note that in
  LIMITATIONS.md when used" for the LD-D3 directive declarations. The artifact header
  carries the note (`.clog:143-144`, "in and semidet (LD-D3), the CU-037/CU-061
  spelling"), and the cardalog LIMITATIONS section discloses the substance wholesale
  (line 86: "whole artifact accepted-pending-route (A6)"; line 72: CLG-15 redeemer-payload
  dispatch gap), but the dedicated one-line LD-D3 note that accepted precedents carry
  (CU-106 LIMITATIONS:52, CU-037:44, CU-061:57) is absent from the cardalog section. The
  W7 wave is itself split on this (CU-057/CU-114 note it; CU-043/044/127/181 use the
  directives without the note — surveyed this session). Because the disclosure substance
  exists in the same file and the artifact itself cites LD-D3 with its precedents, this is
  a wave-level convention drift for the controller to reconcile in one pass (add the one
  line for letter-conformance with CU-106:52), not a per-cell revise trigger and not a
  blocker on this cell.
- **F-2 (reconciliation observation, not a cell defect):** unit-level posture divergence —
  this cardalog cell (and the pascard/adabasic siblings) accepts the owner-signed
  UpdateSubscription class, while the karda cell is reject-all. Karda's LIMITATIONS
  discloses a surface-driven reason (no redeemer carrier on karda's locked surface, so one
  exported policy carries all three arms' fate; no sound accepting policy exists there).
  Per the review ask, unit-level posture divergence between a unit's languages is a
  controller reconciliation item, not a per-cell defect; both postures are individually
  disclosed and CLG-17-sanctioned. Flagged for the controller's per-unit reconciliation.

## Checks run (this session)

1. `shasum -a 256` on artifact and pinned source — both match the expected hashes
   (`828a1c4e…51cb9`, `b11f066a…e2017`).
2. Full read of artifact (187 lines), pinned `onchain/contract.py` (179 lines), pinned
   `onchain/utils.py` (22 lines), all three unit companions, the rubric, the cardalog
   style guide, the locked fixture, FC05 dispatch.clog.
3. `_build/install/default/bin/cardalog check <artifact>` from the repo root — exit 1,
   `CLOG-LC2-E-PARSE: …clog:135:11-135:11: invalid character '['` (recorded above).
4. `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog`
   — exit 1, `…:1:33-1:33: invalid character '['` (baseline cross-check).
5. after_ext semantics re-derived from `onchain/utils.py:3-22` (STRICT reading confirmed).
6. Precedent reads: CU-106 cardalog artifact in full; CU-037/CU-061 directive blocks;
   CU-037/061/106 LIMITATIONS LD-D3 notes; lane/reviewer survey of all 25 W7 cardalog
   cells and the W1-W4 lane forms.
7. Authority greps: LD-D3 directive shapes in `PHASE8-DESIGN-ACTIONS.html`.
8. Artifact hygiene scans (tabs/non-ASCII/CR/trailing-ws/foreign markers/control
   forms/module count/final newline) — all clean.
9. License chain: `waves/W7-makeup-selection.md` header + row 50; pinned tree `LICENSE`
   head (GPL-3.0 verbatim).

## Not checked

- No `dune build`/`make` was run (barred by the ask); the pre-existing
  `_build/install/default/bin/cardalog` (symlink dated Sep 29 04:26) was used as-is and
  was not verified current against the modified working tree (git status shows src/parser
  changes) — its behavior matches the documented HARNESS.md pre-lock baseline, which is
  the campaign's evidence basis.
- The unit's other four language cells (cabol/pascard/adabasic/karda artifacts) were not
  reviewed per-cell; their LIMITATIONS/VERIFICATION entries were read only for
  unit-consistency context. (VERIFICATION.md records a controller comment-position fix on
  the pascard cell — outside this review's scope.)
- The corpus catalogue's own license record for CC-0118 was not located directly (no
  `*.jsonl`/`*.json` at the corpus root matched a grep for CC-0118); the row data is taken
  from the review ask plus `waves/W7-makeup-selection.md` and the pinned tree's LICENSE.
- No corpus code was executed; opshin semantics were assessed by reading the pinned
  Python only.
- The translator's self-report was not requested, read, or reconstructed; other reviewers'
  W7-r1 dossiers were not read (bias control).
