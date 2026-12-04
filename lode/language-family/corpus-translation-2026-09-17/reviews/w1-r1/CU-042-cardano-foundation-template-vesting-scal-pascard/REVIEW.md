# REVIEW — CU-042-cardano-foundation-template-vesting-scal × pascard (W1 round 1)

- **verdict:** `ACCEPT` — zero blocking findings in all six rubric classes. Recordable state: `accepted` (the route accepts: my own parse run exited 0 — no pending-route caveat needed). **a6_confirmed: true** (every form authority-sanctioned; parse-clean reproduced and matches the logged gate exactly).
- **artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-042-cardano-foundation-template-vesting-scal/CU-042-cardano-foundation-template-vesting-scal.pascard`
- **artifact sha256 (verified this session):** `b071dfae23cf011fb164f8abf8c6995089f4fe235f9a28625140ce7d31109d5a` — matches the ask and coverage.jsonl.
- **source of record:** cardano-foundation/cardano-templates @ `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`, `vesting/fullstack/scalus/VestingValidator.scala`, sha256 `3112661a5d401a1d159dcd57668295d5a35310b954581af9f10b974179534367` — **recomputed myself** (`shasum -a 256` on the pinned local copy) and read in full (145 lines).
- **non-blocking dispositions:** four controller-routed observations (O-1…O-4) and three lane-uncertainty rulings (R-1…R-3); none is an artifact correction.

## Reviewer identity and bias control

- Reviewer: qwen3.8-max (`qwen-alibaba-model-studio-intl`), fresh context, reasoning xhigh; identity date per the dispatching ask: 2026-09-22; campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W1 review round 1 (campaign plan T-14/T-21).
- I am not the author lane (artifact header :58 `lane: w1-cc-0042-pascard`); reviewer never the author (plan I-6, L-5).
- The translator's self-report is not in the repo; I did not request or reconstruct it. SOURCE.md and LIMITATIONS.md were treated as claims under audit, never as proof: every testable statement in them was re-derived from the source file, the style authorities, the ledgers, or my own command runs (class 4 below).
- Sibling dossiers: I read `reviews/w1-r1/CU-039-…-pascard/REVIEW.md` excerpts **after** my own analysis of the shared wave-wide items (lane token, date token) was complete — I had independently found both ledger mismatches (my own grep census + coverage.jsonl read, cited below) and traced them to STATUS.md T-16 item 2 and pilot-t17 S-9 by direct read. I used the sibling only as a consistency check on those controller-owned dispositions; none of this unit's fidelity reasoning is borrowed. No other sibling dossier was opened.

## Class 1 — Fidelity (blocking): PASS

Source policy inventory (my own line-by-line read of `VestingValidator.scala`), each element traced to the artifact or to a LIMITATIONS entry:

| Source element (line) | Disposition | Evidence |
|---|---|---|
| `spend` purpose only, no mint/other arm (:40-46) | translated: `purpose spending` (artifact :63), header `purpose: spending` (:55) | purpose never swapped (A9); SOURCE.md :44 claim verified against :41 |
| datum presence + `to[Config]` decode (:47-48) | implicit typed `Datum` binding via the record declaration (artifact :64-69) + `purpose spending` clause | header :8-10 states missing/malformed datum rejects there — same treatment as accepted CU-041 (`.pascard` header: "expect Some(datum) … become … the datum binding") |
| redeemer `Action(amount)` decode (:23, :49) | dropped — no payload binding on this surface (PAS-13) | LIMITATIONS :70; header :19-21 |
| `require(requestedAmount > 0)` (:51) | dropped — depends on unread payload | LIMITATIONS :71; header :20-21 |
| double-satisfaction guard, exactly one own-credential input (:59-62) | dropped — no input scanning (my register grep: zero hits for `Inputs|Outputs|FindOutput|lovelace` across all 12 FC pascard examples + locked fixture, exit 1) | LIMITATIONS :74; header :25-26 |
| `released`/`availableAmount` arithmetic (:64, :70, :72) | dropped — PAS-15(11) no arithmetic | LIMITATIONS :73; header :21-24 |
| `linearVesting` piecewise schedule (:124-131) | dropped except its earliest-claim consequence, spelled `StartsAfter(Datum.startTimestamp)` (artifact :72) | LIMITATIONS :72; header :11-17 |
| `isSignedBy(beneficiary)` (:74-77) | translated: `require Context.Tx.SignedBy(Datum.beneficiary);` (artifact :71) | FC01-claim:8 exact form |
| `requestedAmount <= availableAmount` cap (:78-81) | dropped — depends on unread payload + arithmetic | LIMITATIONS :70-73 |
| beneficiary ADA exact-balance accounting (:83-97) | dropped — no arithmetic/exact-balance predicate; `ValuePaidToAtLeast` correctly NOT used (source bound is computed and exact, not a datum constant — PAS-12 requires datum-sourced minimum) | LIMITATIONS :75; header :26-29 |
| full-vs-partial branch (:99) | dropped — PAS-15(5) no if/then/else | LIMITATIONS :76 |
| continuing-output legs (:101-121) | dropped — no output scan/value ops (PAS-15(6)/(12)) | LIMITATIONS :77; header :29-34 |
| error-message strings (:134-144) | dropped — no reject-with-message form (PAS-15(4)) | LIMITATIONS :79; header :36-38 |
| datum field names/order/types (:14-19) | preserved exactly: `beneficiary, startTimestamp, duration, initialAmount` (artifact :65-68), PosixTime/Lovelace → Integer (PAS-15(10)) | LIMITATIONS :78; wire positions kept |

**Derived time gate re-derivation (independent):** `linearVesting` (:127-130) is 0 for `t < start`; at `t == start` (duration > 0) the interpolation arm gives `initialAmount*(start-start)/duration = 0`. With `requestedAmount > 0` (:51) and `released >= 0` in the normal state (`contractAmount <= initialAmount`, :70), `available = 0 - released <= 0` so the source cap (:78-81) rejects every `t <= start`. `StartsAfter` (strict, per PAS-16: effective lower bound `F > t`) is the faithful spelling; `StartsAtOrAfter` would fail-open one tick at the closed lower bound wallets emit (at `b == start` the source rejects). The template's own test suite corroborates the strict reading: `VestingValidatorTest.scala:183` "Successful Withdrawal **right after** vesting starts" uses `Interval.after(startTimestamp + 1000)`; no test in the suite transacts at `t <= start` (my grep of every `Interval.after` in the file: all offsets are `+1000` or `+duration` fractions). The surplus corner (`contractAmount > initialAmount` ⇒ `released < 0` ⇒ source can accept at `t <= start`; artifact rejects) is disclosed as the stronger direction (header :42-44, LIMITATIONS :81).

**Net acceptance relation** (PAS-19 sentence present, LIMITATIONS :81 + header :38-46): "neither weaker nor stronger" — re-derived and confirmed in both directions: weaker on the post-start vested-amount class (any beneficiary-signed withdrawal passes where the source caps by schedule, accounting, and continuation legs — all dropped legs are recorded); stronger on the pre-start corner (artifact rejects all `t <= start`). Posture rung (a) expressible-subset (PAS-19 default) with the net relation stated — the sibling-languages' fail-closed choices are a controller reconciliation item (see O-4), not a pascard defect.

No silent simplification found: every dropped policy-bearing element has a LIMITATIONS entry, and every line citation in the pascard LIMITATIONS section (:23, :49, :51, :59-62, :64, :70, :72, :74-77, :78-81, :88-97, :99, :101-121, :124-131, :134-144) checks out against the source file I read.

## Class 2 — Surface legality (blocking): PASS

Judged by sanction, not by route acceptance (per the ask's A3 rule):

- **Shell:** PAS-17 shell 2 (`program N;` / `params Context` / `purpose spending` / `type … record … end;` / `begin … end.`), no era clause, no hybrid. Byte-shape identical to the accepted pilot siblings CU-041 (`.pascard:42-58`, read this session) and CU-112 (`.pascard:45-56`, read this session) — both named in PAS-17 shell-2's DO list. Header :2-3 discloses the shell choice.
- **Forms used, each sanctioned:** `(** … *)` provenance header (PAS-02; FC05/FC06 set the form); `type VestingConfig record` with `PaymentKeyHash`/`Integer` fields only (PAS-04, FC01-claim:3-6; FC06 shows a 4-field record); `require Context.Tx.SignedBy(Datum.beneficiary);` (PAS-05/PAS-08, FC01-claim:8); `require Context.Validity.StartsAfter(Datum.startTimestamp);` (PAS-10, FC06 port.pascard:23 — verified `grep -n`, strict form required by PAS-16 discipline); bare `accept` with no semicolon, `end.` (PAS-07, FC01-claim:9-11). One condition per `require`; no compound conditions; no arithmetic; no `reject`; no `if`; no redeemer enum (source redeemer is a single payload case class, not a multi-constructor enum — PAS-18 not implicated; CU-041 precedent: "The ignored redeemer stays unconstrained").
- **No invention / no leakage (A7):** no `uses`, no pseudo-imports, no embedded UPLC, no dossier-only forms (`unit`/`target`/`data variant`), no cross-language forms. Phase 8 authority corroborates the family (`SignedBy` ×2, `StartsAtOrAfter` ×1, `PaymentKeyHash` ×11 — my grep census of PHASE8-DESIGN-ACTIONS.html; :319-320 quote the locked fixture).
- Locked fixture integrity: `shasum -a 256 test/family/locked_fc01/family_vesting_claim.pascard` → `3a8ae2ce…` matching the pascard.md pin (the artifact does not use locked-register-only forms, so no pending-route exposure).

## Class 3 — Idiomaticity (quality): PASS

Reads exactly like the accepted vesting sibling CU-041: shell 2, signature-then-strict-time guard order (mirrors the source's own require order, :74-77 before :78-81), record fields in source declaration order, long-form strategy header naming the datum ABI, the translated subset, every gap, and the net relation. Naming per PAS-14: PascalCase program name derived from the unit slug (`CardanoFoundationTemplateVestingScalus` — matches the parse diagnostic), PascalCase type (`VestingConfig`, reasonable derivation of source `vesting.Config`), lowerCamelCase fields (`startTimestamp` — attested by CU-041's `lockUntil`), lowercase keywords. The unread `duration`/`initialAmount` fields are deliberately declared to preserve the datum wire shape (header :35-37) — CU-041 precedent ("owner is declared in source field order … but is unread here"). No rewrite suggestions.

## Class 4 — Honesty (blocking): PASS

Every testable companion claim audited against reality (none credited as proof):

- **VERIFICATION.md pascard section (:37-42):** reproduced exactly by my own run (class 6 below) — not fake. coverage.jsonl row agrees (`parse_exit: 0`, `parse_state: parsed-clean`, diagnostic `name: CardanoFoundationTemplateVestingScalus`, `artifact_sha256: b071dfae…`, `gate_verdict: OK`).
- **SOURCE.md pascard section (:41-45):** artifact path exists and hashes to the recorded value; "Purpose (source): spending (source `def spend(...)` VestingValidator.scala:41; preserved, never swapped)" — verified against :40-46; "Provenance verified by lane: yes" is a process claim — the *values* are verified by me (source sha recomputed), the act itself is not independently checkable and is credited with nothing.
- **LIMITATIONS pascard section (:68-83):** all 12 gap entries verified against source lines (table in class 1); the PAS-19 net-relation sentence is present (:81) and directionally honest, including against the lane's interest (the post-start weakening is stated plainly in the header too, :39-42).
- **Header derivation claims (:11-17):** re-derived independently (class 1) — correct, with one reviewer refinement on degenerate datums (R-2 below); the refinement does not falsify any recorded statement (the artifact-side claim "rejects all t <= start" is literally true in every corner).
- **Lane uncertainties (:83):** all three are real, accurately framed questions; uncertainty 2 explicitly flags the un-re-derived Scalus assumption rather than asserting it as fact — candor, not overstatement. I resolved it from corpus-vendored evidence (R-1).
- No overstated fidelity claim, no missing limitation for a dropped policy-bearing behavior, no fabricated verification data → no REJECT ground.

## Class 5 — License/provenance (blocking): PASS (two controller-routed record observations)

Header block (artifact :48-59) carries the twelve WO-template §7 keys in exact order, consecutive, no extras (lane uncertainty 3's claim verified against WORK-ORDER-TEMPLATE.md :100-113): unit-id ✓ (matches directory/units.jsonl), corpus-row `CC-0042` ✓, source-repo ✓, source-commit `cbc86fc5d5a25daece94666a9e6f1c48368c1c72` ✓, source-path ✓, source-sha256 ✓ (recomputed), license `MIT` ✓ (units.jsonl `"license": "MIT"`; corpus `licenses/cardano-foundation/cardano-templates/cbc86fc5d5a2/LICENSE` head: "MIT License / Copyright (c) 2025 Cardano Foundation" — A8 clean, no GPL/AGPL), purpose `spending` ✓, base-commit `2c2700dcc…` ✓ (campaign.lock.json `campaign_base_commit`), date, lane, `reviewer: queued` ✓ — correct for round 1: review-log.jsonl contains **zero** CU-042 rows (my grep), so no earlier round has occurred and no reviewer-id suffix belongs there (PAS-21(1)).

- **O-1 (controller-owned, integration-gate item — not an artifact correction):** header :58 `lane: w1-cc-0042-pascard` (CC-row-based) vs coverage.jsonl cell `"lane": "w1-cu-042-pascard"` (unit-based). PAS-21(2) retires CC-row-based header ids and asks for coverage-matching unit-based ids. Wave-wide, not artifact-specific: my census shows **all 24** W1 pascard artifacts carry `w1-cc-NNNN-pascard` header tokens (grep/uniq this session) and all five CU-042 sibling artifacts carry `w1-cc-0042-<lang>`, while coverage.jsonl carries `w1-cu-042-<lang>` for all five. STATUS.md T-16 item 2 (:53-55) already queues the reconciliation "once at the wave integration gate" and pilot-t17 S-9 (:424-427) concurs ("verified as real, keep it at the integration gate"). The lane followed its pinned ask (uncertainty 3: "The ask pinned exactly twelve header tokens"). A per-artifact REVISE would fight the wave's own pin and spend a revise round on a controller-owned ledger item; routed to the controller, consistent with the CU-037/CU-039 w1-r1 dispositions.
- **O-2 (controller-owned):** header :57 `date: 2026-09-22` vs SOURCE.md :12 "Translation date: 2026-09-23" and coverage.jsonl `"date": "2026-09-23"`. The artifact followed the lane pin (the cabol sibling's uncertainty note states it explicitly: "Header date pinned to 2026-09-22 per the ask, not today (2026-09-23)"; pilot CU-041/CU-112 headers also carry 2026-09-22). Wave-wide record inconsistency between controller-owned documents; same integration-gate reconciliation as O-1. The header does carry a translation date per A1 — not an artifact defect.

## Class 6 — Parse evidence (blocking): PASS — gate reproduced

My own run from `/Users/angerman/Projects/zw3rk/cabol` (the ask's exact command; no build performed — the binary exists, so no missing/stale-executable finding arises):

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-042-cardano-foundation-template-vesting-scal/CU-042-cardano-foundation-template-vesting-scal.pascard
name: CardanoFoundationTemplateVestingScalus
params: [Context]
body: [require; require; accept]
EXIT=0
```

- Exit 0, `parsed-clean`; first diagnostic line `name: CardanoFoundationTemplateVestingScalus` — exactly what the ask and VERIFICATION.md (:39-42) record, and consistent with coverage.jsonl (`parse_exit: 0`).
- Route-baseline sanity: the same binary rejects the locked fixture itself — `pascard parse test/family/locked_fc01/family_vesting_claim.pascard` → exit 1, `:2:5 [PASC-E2001]` — matching HARNESS.md's base-commit baseline evidence (`pascard :2:5 — [PASC-E2001]`). So the binary behaves as the pre-lock route at the baseline pin, and the artifact's clean parse is genuine route-register acceptance, not a stale-binary artifact. (The `_build` symlink mtime predates the base-commit date; behavioral equivalence at both baseline evidence points is what I could verify without building — building was prohibited. Noted for the record.)
- **A6 determination: a6_confirmed = true.** Both prongs satisfied: (a) every form the artifact uses is authority-sanctioned (class 2 citations), and (b) there is no parse failure to reproduce — the parse-clean state is reproduced by me and logged in VERIFICATION.md. Recordable as plain `accepted` (route accepts; no pending-route caveat).

## Lane-uncertainty rulings (R)

- **R-1 (uncertainty 2 — Scalus `getValidityStartTime`):** resolved against corpus-vendored library evidence. The corpus vendors Scalus itself as GH-0079 (`manifest/contract-files.jsonl:11959`: scalus3/scalus @ `ea3f939bdc3beb9e7390b4609c46420d3a53c8e6`); `extracted-contracts/GH-0079/scalus-core/shared/src/main/scala/scalus/cardano/onchain/plutus/v3/Contexts.scala:1175-1177`: `getValidityStartTime: BigInt = self.validRange.from.boundType match { case IntervalBoundType.Finite(t) => t; case _ => BigInt(0) }` — the **raw** finite bound, *without* the open→`t+1` normalization the lane assumed, and `0` for a non-finite bound (docstring :1168-1173 spells the epoch-sentinel out; the adabasic sibling's LIMITATIONS :16 cites the same lines). Consequences, all absorbed by the recorded net relation: (i) closed lower bound `b == start` (what wallets emit): source `t = start` ⇒ available ≤ 0 ⇒ rejects; artifact `StartsAfter` rejects — **match**; (ii) open lower bound `b == start`: source raw `t = start` rejects, artifact accepts at effective `start+1` — a 1 ms weaker corner **inside** the already-recorded "weaker on the post-start vested-amount class" (LIMITATIONS :81, header :39-42); (iii) non-finite bound: source `t = 0` rejects in the normal state; artifact rejects (PAS-16 non-finite → False) — match, and the surplus-corner acceptance at `t = 0` is covered by the disclosed stronger direction ("rejects all t <= start"). Caveats: the template pins scalus `0.18.2` (`vesting/fullstack/scalus/build.sbt:6`) while GH-0079 is a different (newer — the function is `@deprecated("use validFromOrFail", "1.1.1")` there) snapshot; 0.18.2 sources are not vendored, so the reading is the best corpus evidence, not a version-exact proof. The lane flagged the assumption honestly instead of asserting it — no honesty finding; verdict unaffected.
- **R-2 (reviewer refinement, degenerate datums — no correction required):** the header sentence "linearVesting is 0 for t <= start and exactly 0 at t = start" (:12-14) holds for `duration > 0`; for a degenerate `duration <= 0` datum the `t >= max` arm (:128) can make the source accept at or before `start` (e.g. `duration = 0` ⇒ full `initialAmount` available at `t == start`). The artifact rejects all `t <= start` unconditionally, so this corner lands on the **stronger** side, exactly as the recorded net relation states ("this artifact rejects all t <= start", header :44; LIMITATIONS :81) — no recorded claim is falsified, and no off-chain driver in the template produces a non-positive duration. For the integration-gate record only; no artifact change demanded (the comment is a derivation sketch, and demanding an edit here would exceed the rubric's blocking bar).
- **R-3 (uncertainties 1 and 3):** uncertainty 1 (net relation for senior review per PAS-19) — ruled sound: the sentence is present in both header and LIMITATIONS, and my independent re-derivation confirms both directions (class 1). Uncertainty 3 (twelve pinned header tokens, no `plutus-era` token; shell not pinned by the ask, shell 2 chosen by vesting-sibling precedent) — verified against WORK-ORDER-TEMPLATE.md §7 (exactly twelve keys, "no extra keys") and PAS-17 (shell 2 sanctioned; W1 work orders pin the shell per artifact — the sibling-precedent choice is within the sanctioned set).

## Controller-routed observations (non-blocking)

- **O-1, O-2** — see class 5 (lane token; date token). Both wave-wide, both already queued for the integration gate by STATUS.md T-16 item 2 / pilot-t17 S-9.
- **O-3 (selection-doc mislabel, corroborating the karda sibling's flag):** `waves/W1-selection.md:64` describes CU-042 as "Scalus twin of pilot SMOKE CU-041 — same owner-clawback / beneficiary-after-`lock_until` shape". My own read of the hash-verified source finds **no** clawback and **no** owner field: `Config` (:14-19) is `beneficiary/startTimestamp/duration/initialAmount`, and `spend` has a single beneficiary path with a linear schedule, a redeemer amount, a double-satisfaction guard, and beneficiary accounting. The pascard lane translated the file itself (correct); the selection-doc gloss is a controller-side record item.
- **O-4 (intra-unit posture divergence):** pascard (and cardalog per its LIMITATIONS :54) took PAS-19 rung (a) expressible-subset with the derived strict gate; the adabasic/cabol/karda siblings took fail-closed reject-all (their LIMITATIONS sections). Each language's net relation is honestly recorded, and rung (a) is the PAS-19 default with CU-041 precedent — not a pascard defect; per-unit reconciliation across languages is controller-owned (CLG-18 analog), as the cardalog lane already flagged.

## Checks run (this session, from /Users/angerman/Projects/zw3rk/cabol unless noted)

1. `shasum -a 256 …/CU-042-….pascard` → `b071dfae23cf011fb164f8abf8c6995089f4fe235f9a28625140ce7d31109d5a` (matches ask).
2. `shasum -a 256 <corpus>/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/vesting/fullstack/scalus/VestingValidator.scala` → `3112661a5d401a1d159dcd57668295d5a35310b954581af9f10b974179534367` (matches ask/SOURCE.md/header).
3. Read source in full (145 lines); read artifact in full (74 lines); read SOURCE.md, LIMITATIONS.md, VERIFICATION.md in full.
4. `_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-042-…/CU-042-….pascard` → exit 0; `name: CardanoFoundationTemplateVestingScalus / params: [Context] / body: [require; require; accept]` (reproduces VERIFICATION.md exactly).
5. `_build/install/default/bin/pascard parse test/family/locked_fc01/family_vesting_claim.pascard` → exit 1, `:2:5 [PASC-E2001]` (baseline route behavior per HARNESS.md).
6. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.pascard` → `3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196` (matches pascard.md pin).
7. Read `REVIEW-RUBRIC.md`, `sections/pascard.md` (all 535 lines incl. PAS-16…PAS-21), `WORK-ORDER-TEMPLATE.md`, `HARNESS.md` baseline sections.
8. Read FC01 `claim.pascard`, FC06 `port.pascard`, FC07 `port.pascard` in full; read CU-041 and CU-112 pilot pascard artifacts (headers + bodies).
9. `grep -rln "Outputs|FindOutput|find_input|Inputs|lovelace|Lovelace"` over all 12 FC pascard examples + locked fixture → zero hits, exit 1 (corroborates the scanning/value gap claims).
10. Lane-token census: `grep -h "lane:"` over all five CU-042 artifacts → all `w1-cc-0042-<lang>`; `grep -rh "lane: w1-" --include="*.pascard"` over the W1 tree → 24 rows, all `w1-cc-NNNN-pascard`.
11. Read coverage.jsonl + units.jsonl CU-042 rows (read-only); read campaign.lock.json (`campaign_base_commit: 2c2700dcc…`); `grep -c "CU-042" review-log.jsonl` → 0.
12. Corpus manifest: `sed -n '42p' manifest/contracts.jsonl` → ID CC-0042, "Vesting / timelock", Script purpose "Spending", Category "Time-locked payment"; LICENSE at pin → MIT.
13. Vendored Scalus: located `getValidityStartTime` in GH-0079 v3/Contexts.scala (:1175-1177, read :1160-1195); GH-0079 identity from `manifest/contract-files.jsonl:11959` (scalus3/scalus @ ea3f939…); template pin `scalusVersion = "0.18.2"` (build.sbt:6).
14. `VestingValidatorTest.scala`: test-name listing + every `Interval.after` argument (grep) — no acceptance test at `t <= start`; :183/:192 uses `start + 1000`.
15. Phase 8 authority grep: `SignedBy` ×2 (:319, :681), `StartsAtOrAfter` ×1 (:320), `PaymentKeyHash` ×11.
16. Git: `git diff --stat HEAD -- <unit dir>` → empty (no post-commit drift); artifact introduced by `6697c680e` (W1 authoring); branch `integration/corpus-idiomatic-translation-20260917`, HEAD `6697c680e`.
17. STATUS.md T-16 items + pilot-t17 S-7/S-9 read directly (controller-owned dispositions).
18. Wrote only inside this dossier directory (`REVIEW.md`, `SHA256SUMS`); no ledger, src/, test/, examples/, or migration-dossier writes; no builds; no corpus execution (corpus touched read-only: text reads, greps, hashes).

## What I did NOT check

- **Runtime/evaluation semantics.** The gate is parse-only; I executed no UPLC and no transaction. The malformed-datum rejection claim (header :9-10), `StartsAfter` behavior on non-finite intervals, and the actual accept/reject of evaluated scripts rest on surface convention (FC01/CU-041 precedent, PAS-16), not on execution.
- **Scalus 0.18.2 exact sources** — not vendored in the corpus; R-1 reads the GH-0079 snapshot (@ ea3f939, a later line where the function is deprecated) with the caveat stated there.
- **Provenance of the controller's original gate run** — I reproduced the identical output with the in-tree binary at this worktree; I did not re-run the controller's environment, and the binary's install mtime predates the base-commit date (behavioral equivalence at both HARNESS.md baseline evidence points is what I verified instead; rebuilding was prohibited).
- **Sibling-language artifacts of CU-042** — out of scope for this ask except the lane-token/date census and the posture-divergence note (O-4), which read only their LIMITATIONS claims as cited.
- **"Provenance verified by lane: yes"** — a process claim about the authoring lane; not independently checkable, credited with nothing (values verified separately).
- The translator's self-report — not in the repo; not requested or reconstructed (bias control).
