# REVIEW — CU-027-cardano-foundation-template-price-bet-ai x adabasic (W5 r2, FINAL)

- **Verdict: ACCEPT** (accepted-pending-route — a6_confirmed = true and the pre-lock route rejects; zero findings across all six rubric classes; FINAL per L-5)
- **a6_confirmed: true** (every locked-surface form used is authority-sanctioned — class 2; the parse failure is reproduced by me this session and logged in VERIFICATION.md — class 6)
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max — review provider per the user's 2026-09-28 fourth substitution direction (CLAUDE.md); date 2026-09-30. W5 review round 2 (campaign plan T-21/L-5). Campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (verified present: `git log --oneline -1 2c2700dcc…` → "review(stage0): accept finite R4 exit correction").
- **Artifact:** examples/corpus-idiomatic/cardano-2026-08-29/CU-027-cardano-foundation-template-price-bet-ai/CU-027-cardano-foundation-template-price-bet-ai.abas (129 lines; sha256 4e3efc38f8ca4f275c2880875d4d5c36790ea897c2052cef4da55843e8413881 — matches the ask's pin AND the committed revise b78835356 byte-for-byte; no uncommitted drift)
- **Source of record:** cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72, pricebet/onchain/aiken/validators/bet.ak (thin spend entry delegating to `lib/price_bet.ak validate_bet`); all three files read IN FULL this session (bet.ak 20 lines, lib/price_bet.ak 168 lines, lib/oracle_datum.ak 196 lines), all three hashed by me (below).

---

## Round-1 corrections — verification on current bytes

Round-1 dossier (`reviews/w5-r1/CU-027-…-adabasic/REVIEW.md`) returned REVISE with ONE finding (F-1, class-1, record-only) and TWO exact corrections. Verified against the current bytes with `git diff c0069de32 -- <artifact>` (c0069de32 = W5 wave authoring commit; its artifact blob hashes to 2cb68961df5adc6c9da502aeef57fce691f74443aac723e3800988e600d81e3b — exactly the hash the round-1 review recorded, so the diff base is the exact round-1-reviewed bytes):

1. **Header exactness scoping — applied-exactly.** The diff is a single hunk `@@ -72,10 +72,15 @@`: the four overstated lines ("Timeout keeps its timing and signature legs exact and drops payout routing…") are replaced by the nine-line scoped wording now at `CU-027…abas:73-83` — "exact on closed lower bounds and one tick (1 ms) wider on open lower bounds - where the effective view (t+1 > deadline) accepts what the source's raw bound (t > deadline, price_bet.ak:146) rejects; non-finite bounds reject on both (_ -> False vs LD-A3 evaluation reject) - and drops payout routing…". This is the round-1 prescribed wording verbatim, modulo em-dash → ASCII hyphen and unbackticked `_ -> False`, both consistent with the artifact's byte-level ASCII style (0 non-ASCII bytes, verified below). **No code line was touched** — the diff ends at the `CONTRACT FamilyPriceBet` context line; lines 85-129 are byte-identical to the round-1-reviewed code.
2. **LIMITATIONS.md adabasic corner entry — applied-exactly.** The companion diff shows exactly one line added to the adabasic section, now LIMITATIONS.md:50: "Timeout `Ctx.ValidityStart > Deadline`: closed and non-finite arms exact; open-lower arm one tick weaker than the source's raw `tx_lower > deadline` (price_bet.ak:144-148) because the LD-A3 effective view maps an open bound t to t+1 ms; the raw bound has no locked spelling (ABA-20 full-interval row)." — verbatim the round-1 prescription (which itself mirrored the accepted pascard sibling's wording).

Additionally — not demanded but honest — VERIFICATION.md was re-gated post-revise: the adabasic diagnostic moved 81:1 → 86:1 (exactly the +5-line header growth; TARGET sits at line 86) with the state still `parse-rejected-route-prelock (re-gated post w5-r1-revise 2026-09-30)`. I reproduced that gate myself (class 6 below).

**Revision-introduced defects: none found.** The entire artifact delta is the single comment hunk; the code section is unchanged; the LIMITATIONS delta in scope is the single prescribed entry (the cardalog section's parallel re-gate is out of scope for this per-artifact review, noted for completeness).

---

## Fresh scoring — six rubric classes

### 1. Fidelity — PASS

Every policy-bearing literal, branch, operator, and state transition of the source traced against the artifact, with the sources read in full this session:

- **Missing-datum leg:** source wrapper rejects a missing datum before any policy (`bet.ak:15` `expect Some(datum) = datum`, comment bet.ak:6-7) → `DIM PriceBetState AS PriceBetDatum = Ctx.Datum` (`CU-027…abas:94`), the LD-A3 checked meaning ("Nothing, a malformed datum, or an unresolved type rejects at the DIM statement" — PHASE8-DESIGN-ACTIONS.html LD-A3). Artifact comment `:91-93` states this accurately.
- **Join arm (`:97-106`, REJECT "join cannot be verified"):** verified leg-by-leg against price_bet.ak:53-84 that **zero** legs are expressible on the locked surface (ABA-08 grants only `Ctx.Signers` and `Ctx.ValidityStart`): player==None `:54` (Option op — ABA-20 gap, disclosed LIMITATIONS:48), find_input/own output `:56-58`, continuing-output filter/exact-one `:59-61`, InlineDatum decode + typed updated datum `:63-64`, joiner-signs-as-new-player `:67,70` (reads the UPDATED datum — correctly not rendered as a spent-datum signer check), five field invariances `:71-75`, pot doubling `:76` (value arithmetic), tx upper bound `:79-82` (no upper-bound view — LIMITATIONS:49). Fail-closed is the correct ABA-22(b) posture (accepting would authorize an unverified state transition) and matches the accepted CU-007 Join posture **and message verbatim** (CU-007 `.abas`: `REJECT "join cannot be verified"` — read this session).
- **Win arm (`:107-114`):** `REQUIRE PriceBetState.Player IN Ctx.Signers` (`:109`) renders price_bet.ak:92-94 exactly — at a source-valid win the flattened Player member is `Some(player)` (`:92`), so membership checks the same key `:94` checks (flattening disclosed, header `:29-38` + LIMITATIONS:48). The price leg (reference-input find by script credential `:96-106`, inline OracleDatum decode `:108-110`, price-map read oracle_datum.ak:32-41, `current_price >= target_rate` `:130`), freshness (`:124-127` via oracle_datum.ak:78-80), payout (`:119-122`), and upper bound (`:133-136`) are all inexpressible (LIMITATIONS:47-49); accepting would pay the whole pot on an unverified price → REJECT after the rendered leg, the accepted CU-117 claim-arm shape (CU-117 `.abas`: REQUIRE legs then `REJECT "claim fee payment and oracle condition cannot be verified"` — read this session). Net reject-all, correctly disclosed.
- **Timeout arm (`:115-124`):** `REQUIRE Ctx.ValidityStart > PriceBetState.Deadline` (`:119`) + `REQUIRE PriceBetState.Owner IN Ctx.Signers` (`:120`) in source policy order (fence `:144-148` precedes signature `:150`). Operator: the source reads the RAW bound — `interval.Finite(tx_lower) -> tx_lower > datum.deadline`, `_ -> False` (price_bet.ak:146-147) — with **no vodka/opshin helper** (verified: price_bet.ak's imports, lines 1-10, are aiken/collection/list, aiken/crypto, aiken/interval, aiken/option, cardano/address, cardano/assets, cardano/transaction, oracle_datum — `aiken/interval` only destructures). So ABA-21's pinned helper mappings do not bind; the artifact's strict `>` is the source's own comparison. Boundary analysis under LD-A3 (verified in the authority this session): closed lower bound t → F=t ⇒ both `t > d` — **exact**; open t → F=t+1 ⇒ artifact `t+1 > d` accepts t==d where the source's `t > d` rejects — **one tick wider, NOW DISCLOSED** (header `:73-83`, LIMITATIONS:50); non-finite → source `_ -> False`, artifact rejects at evaluation — **match**. `>=` would have been wrong (fail-open on the closed class, the only class ledgers emit — ABA-21's own analysis; CU-005 `.abas:43` strict `>` precedent, re-read this session). Payout routing `:155-158` dropped under the accepted CU-005/CU-007 rung-(a) posture, disclosed header `:64-69`, comment `:121-123`, LIMITATIONS:47.
- **Constructor labels** Join/Win/Timeout carry over unchanged (price_bet.ak:29-31 — already PascalCase). CASE ELSE (`:125-126`) is defensive totality on a statically exhaustive match — the LD-A4 supplemental example's own shape (verified in the authority this session) and accepted CU-007 precedent.
- **Purpose:** spending, preserved (header `:8`; bet.ak:8-17 is a spend-only validator). No purpose swap.
- **Net acceptance relation** (header `:73-83`, LIMITATIONS:51): Join/Win strictly stronger, Timeout weaker (payout drop + disclosed open corner) ⇒ "neither weaker nor stronger" — the correct ABA-22 wording, and now fully accurate.

### 2. Surface legality — PASS

Every code form is sanctioned by the locked fixture (test/family/locked_fc01/family_vesting_claim.abas, sha256 re-verified by me this session: 964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9, matching the adabasic.md pin), the Phase 8 authority (LD-A3/LD-A4 sections read this session), and sections/adabasic.md:

- `CONTRACT FamilyPriceBet` / `TARGET PlutusV3` / `USES PriceBetDatumV1` (`:85-87`) — fixture `:1-3`, ABA-01/03.
- `VALIDATOR Bet` + indented `SPENDING CONTEXT Ctx` (`:89-90`) — fixture `:5-6`, ABA-04 (name has no ABI effect, LD-A3).
- `DIM PriceBetState AS PriceBetDatum = Ctx.Datum` (`:94`) — fixture `:7`, ABA-07.
- `SELECT CASE REDEEMER` / `CASE <Label>` ×3 / `CASE ELSE` / `END SELECT` (`:96-127`) — LD-A4 supplemental example verbatim shape, ABA-12.
- `REQUIRE <local>.<Field> IN Ctx.Signers` (`:109,120`) — fixture `:10`, ABA-09/15.
- `REQUIRE Ctx.ValidityStart > <local>.<Field>` (`:119`) — fixture `:11` comparison form; strict `>` attested by the accepted CU-005 re-spell (ABA-21 DO).
- `REJECT "…"` quoted messages (`:106,114,126`) — ABA-06 / LD-A4 example. `ACCEPT` (`:124`), `END VALIDATOR`/`END CONTRACT` (`:128-129`) — fixture `:13-15`, ABA-05.
- Hygiene run this session on the current bytes: tabs = 0; non-ASCII = 0; forbidden comment tokens (`*>`, `//`, `{`, `}`, `%`, `REM`) = none; pre-lock vocabulary (WITH, MATCH, TRANSACTION_, FOR EACH, CONST, MINTING, GOTO, NOW, OUTPUT_PAID, VALUE_PAID, IMPORT, FUNCTION) = none; keyword balance by direct read of `:85-129` — one well-formed skeleton (1 CONTRACT/END CONTRACT, 1 VALIDATOR/END VALIDATOR, 1 SELECT CASE/END SELECT, 3 CASE + CASE ELSE, 3 REQUIRE, 3 REJECT, 1 ACCEPT, 1 DIM, 1 USES, 1 TARGET); max line length 81. Pure SPENDING artifact — the FC04 minting-forms trap does not apply.
- The parse rejection (class 6) is therefore the pre-lock route refusing the locked `TARGET PlutusV3` spelling at `:86` — A6 evidence, not a defect (adabasic.md "Surface-baseline caveat"; the route rejects the locked fixture itself at this base).

### 3. Idiomaticity — PASS

- Naming/layout match the accepted campaign conventions: lowercase provenance keys `:1-12` (CU-007 `.abas:1-12` and CU-117 `.abas:1-12`, both re-read this session — identical convention); `DIM <Name>State AS <Type>` local (CU-007 `BetState`); `USES <Type>V1` module (fixture `VestingDatumV1`, CU-007 `BetDatumV1`); 4/8/12-space indent ladder inside SELECT CASE (CU-007 identical); per-arm rationale comments (ABA-10; CU-007/CU-117 precedent); PascalCase fields Owner/Player/Deadline (ABA-17; source snake_case correctly renamed); `CONTRACT Family<Unit><Phrase>` (ABA-17; cf. CU-007 `FamilyBet`); keywords uppercase (ABA-18).
- Lane id `w5-cu-027-adabasic` (`:11`) matches the operative W3-W5 adabasic convention (same-shape survey: CU-007 `w2-cu-007-adabasic`; the karda/pascard 4-digit sibling spelling is a controller reconciliation item, not this artifact's defect).
- The Win arm's rendered-then-rejected REQUIRE (`:109` followed by `:114`) is the accepted CU-117 claim-arm documentation device — prior-wave precedent, not a finding. No non-idiomatic-but-legal construct found requiring a rewrite suggestion.

### 4. Honesty — PASS (every testable claim audited)

- **Hashes, all four re-run by me this session:** artifact `4e3efc38f8ca4f275c2880875d4d5c36790ea897c2052cef4da55843e8413881` (= ask pin = committed b78835356); bet.ak `f51c8a737f5e40306fe3b62cdc975c00e95420431f88cb56ba0726c66731e9f3` (= ask + header `:6` + SOURCE.md:9); lib/price_bet.ak `de5f7bd6613226e5561b6072e27e5c42b13d1b774b7546953e5c2a01c581053c`; lib/oracle_datum.ak `c41560125fc414d8062bea938072a9143fb7184609567585ac9072c31a7d86d2` (both = LIMITATIONS:55 claims exactly).
- **Line-citation audit:** every cite in the artifact header/comments checked against the sources read in full — bet.ak:8-17, :15; price_bet.ak:19-26, :29-31(implicit via labels), :53-84, :54, :77-78, :79-82, :92, :92-94, :94, :96-106, :96-137, :108-110, :130, :133-136, :144-148, :146, :150, :155-158; oracle_datum.ak:32-41, :78-80, :117-195 — **all accurate**. The header's "this template uses no valid_after/valid_before helper" (`:61-63`) verified against the file's actual imports.
- **"No in-repo schema registry at campaign base confirms the exported name or the Player flattening"** (LIMITATIONS:55 uncertainty 1) — verified: `grep -rn PriceBetDatumV1 src/ test/` → exit 1 (no matches); `VestingDatumV1` itself appears only inside the locked fixtures — the artifact sits in exactly the fixture's own epistemic position, correctly disclosed.
- **The round-1 overstatement is cured:** header `:73-83` now scopes exactness by bound class and LIMITATIONS:50 carries the corner entry; the disclosed net-acceptance direction remains true.
- **Re-gate honesty:** VERIFICATION.md's updated diagnostic (86:1) matches the current bytes and my own reproduction; the state and date are labeled as a post-revise re-gate, not a fresh first gate. Nothing fabricated; no fake verification data anywhere in the record.

### 5. License / provenance — PASS

- Complete A1 block `:1-12`: unit id, corpus row CC-0027, repo cardano-foundation/cardano-templates, pin cbc86fc5…, path pricebet/onchain/aiken/validators/bet.ak, source sha256 (verified), license MIT (**verified at the pinned tree**: `…/cbc86fc5d5a2/LICENSE` begins "MIT License / Copyright (c) 2025 Cardano Foundation"), base commit 2c2700dcc… (verified present in git), date 2026-09-29, lane w5-cu-027-adabasic, `reviewer: queued` — **correct** for an unaccepted artifact per ABA-24(1) and the ask's round-2 instruction (the ledger records the review).
- SOURCE.md carries the same row/pin/path/hash/license/base/date per language; purpose `spending` consistent everywhere (header `:8`; bet.ak is spend-only).
- A8: MIT — no hygiene issue. (Header `date:` remains the authoring date 2026-09-29; the post-revise re-gate date 2026-09-30 is carried in VERIFICATION.md — no rubric class requires a revise date in the artifact header; observed, not a finding.)

### 6. Parse evidence — PASS (reproduced by me)

- VERIFICATION.md adabasic section (`:25-28`) records: command `dune exec adabasic -- parse <artifact>` (via `_build/install/default/bin/adabasic`), exit 1, mechanical state `parse-rejected-route-prelock (re-gated post w5-r1-revise 2026-09-30)`, diagnostic `…CU-027-…-ai.abas:86:1: [ABAS-E2101] TARGET requires a dotted target nam` (record truncated).
- **Reproduced this session from /Users/angerman/Projects/zw3rk/cabol:** `_build/install/default/bin/adabasic parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-027-cardano-foundation-template-price-bet-ai/CU-027-cardano-foundation-template-price-bet-ai.abas` → first diagnostic line `/Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-027-cardano-foundation-template-price-bet-ai/CU-027-cardano-foundation-template-price-bet-ai.abas:86:1: [ABAS-E2101] TARGET requires a dotted target name`, **exit 1**. Matches the recorded state, file:line:code, and message (the record truncates at "nam"; the record's path is repo-relative where my invocation — per the ask — is absolute; same command, same exit, same diagnostic). Matches the ask's expected first-diagnostic absolute-path prefix (through `CU-027-cardano-foundation-temp`). The rejection is the pre-lock route refusing the locked `TARGET PlutusV3` (line 86), i.e. A6 evidence.

## A6 determination

**a6_confirmed = true**: (a) every locked-surface form used is sanctioned by the locked fixture / Phase 8 LD-A3/LD-A4 / sections/adabasic.md (class 2 evidence above); (b) the parse failure is reproduced by me this session and logged in VERIFICATION.md (class 6). The artifact records as **accepted-pending-route**.

## Verdict

**ACCEPT — FINAL at this round (L-5).** Both round-1 corrections applied exactly; the revision is comment-only (code byte-identical to the round-1-reviewed bytes); fresh scoring of all six classes yields zero findings. The artifact is recorded accepted (accepted-pending-route per A6).

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on the artifact (4e3efc38… = ask pin), bet.ak (f51c8a73… = ask), lib/price_bet.ak (de5f7bd6…), lib/oracle_datum.ak (c4156012…), test/family/locked_fc01/family_vesting_claim.abas (964b9604… = style-guide pin).
2. `_build/install/default/bin/adabasic parse <artifact>` (absolute path, repo root) → exit 1, `ABAS-E2101` at 86:1 (full output recorded in class 6).
3. `git diff c0069de32 -- <artifact>` (single comment hunk; code unchanged) and the same diff for LIMITATIONS.md / VERIFICATION.md / SOURCE.md (LIMITATIONS: one prescribed adabasic line added; VERIFICATION: honest re-gate 81:1→86:1; SOURCE.md unchanged). `git show` hashes at c0069de32 (2cb68961… = round-1 recorded bytes) and b78835356 (4e3efc38… = working tree).
4. Read in full: bet.ak, lib/price_bet.ak, lib/oracle_datum.ak, the artifact, SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/adabasic.md, the locked fixture, PHASE8-DESIGN-ACTIONS.html LD-A3/LD-A4 sections (sed 705-790).
5. Hygiene on the current bytes: tab count 0; non-ASCII count 0; forbidden-token grep clean; pre-lock-vocabulary grep clean; keyword balance by direct read; max line length 81; `wc -l` = 129.
6. `grep -rn PriceBetDatumV1 src/ test/` → no matches (exit 1); `grep -rln VestingDatumV1 …` → locked fixtures only.
7. `git log --oneline -1 2c2700dcc…` (base commit present); pinned-tree LICENSE head (MIT).
8. Precedent reads this session: CU-007 adabasic (header keys, `DIM BetState`, Join REJECT message verbatim), CU-117 adabasic (claim-arm shape), CU-005 adabasic (`:43` strict `>`).

## What I did NOT check

- Did not run `dune build`/`make` (forbidden by the ask); the existing `_build/install/default/bin/adabasic` binary was present and sufficient to reproduce the recorded gate.
- Did not review the four sibling-language artifacts of this unit (out of scope for this per-artifact review; their LIMITATIONS/VERIFICATION records were consulted only where they bear on the adabasic record).
- Did not open the corpus manifest/contracts.jsonl row CC-0027 directly (the ask supplied the row; SOURCE.md is consistent with it).
- Did not verify the controller's "70/70 provenance_ok" claim (controller-owned, not testable from this artifact).
- Did not adjudicate the karda/pascard 4-digit lane-id spelling vs the adabasic 3-digit form (controller reconciliation item already flagged by those lanes; the adabasic form matches the accepted convention).
- Did not touch any campaign ledger, src/, test/, examples/, or the artifact (only this dossier was written).

## Provenance of this review

Reviewer GLM-5.3 (fourth substitution, user direction of 2026-09-28), fresh context, 2026-09-30, W5 r2 (FINAL per L-5), base 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f. Verdict ACCEPT, a6_confirmed = true — the artifact records as accepted-pending-route; the controller records the verdict in the campaign ledger per A11/A12.
