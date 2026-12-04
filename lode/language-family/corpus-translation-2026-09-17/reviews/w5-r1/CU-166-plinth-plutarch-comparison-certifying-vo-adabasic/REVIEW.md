# REVIEW — CU-166-plinth-plutarch-comparison-certifying-vo × adabasic (W5 round 1)

- **Verdict:** ACCEPT (accepted-pending-route recording available: a6_confirmed = true and the route rejects)
- **Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max — review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md), after the Kimi allowance was exhausted
- **Date:** 2026-09-29
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-166-plinth-plutarch-comparison-certifying-vo/CU-166-plinth-plutarch-comparison-certifying-vo.abas` (115 lines)
- **Rubric:** `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six scored classes, plan §9)

## Verdict header line

`CU-166-plinth-plutarch-comparison-certifying-vo adabasic W5-r1: ACCEPT — zero blocking findings across the six rubric classes; two non-blocking notes (one-word driver-citation imprecision in the banner; LIMITATIONS.md adabasic net-relation sentence is controller reconciliation business). a6_confirmed=true (all forms authority-sanctioned, parse rejection reproduced and logged).`

## Evidence base

- Artifact read in full (115 lines; executable body is lines 104–115, the rest is the provenance/policy banner).
- Corpus source read IN FULL: `…/repositories/seungheonoh/plinth-plutarch-comparison/e21532661107/src/Certifying/Contracts/Certifying.hs` (91 lines); sha256 recomputed this session — `c050651676a53d821358101c2b3dff1eb7caed2e514112b471d59d9d9741c026`, matches the ask's expected value and the artifact header `source-sha256` (`.abas:6`).
- Driver read IN FULL: `…/e21532661107/test/Certifying/Test/Certifying.hs` (266 lines) — every driver citation in the banner audited against it (detail below).
- License: repo has no root LICENSE file; `plinth-plutarch-paper-code.cabal` declares `license: BSD-3-Clause` (grep run this session) — matches corpus row CC-0166, `SOURCE.md:10`, and header `.abas:7`.
- Style authorities: `sections/adabasic.md` (ABA-01…ABA-24, incl. v1.1), locked fixture `test/family/locked_fc01/family_vesting_claim.abas` (sha256 re-verified this session: `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9`, matches the style guide §tier 1), Phase 8 HTML text-extracted this session for LD-A3/LD-A4 (`TARGET PlutusV3` normative table, `Ctx.ValidityStart` finite-bound semantics, apostrophe-comment law, `REJECT "refund is unavailable"` supplemental sanction).
- Precedent (accepted waves, per the ask's list): CU-017 `.abas` (pilot; ABA-22 reject-all DO), CU-085 `.abas` (W4; no-USES + single-REJECT posture), CU-164 `.abas` (W1, same source repo; render-expressible-legs pattern), CU-227 `.abas` (W3), CU-086/CU-204 (W1) — header/lane conventions surveyed by grep (`' lane:` census: pilots `pilot-cu-NNNN-adabasic`, waves `wN-cu-NNNN-adabasic`).
- Bias control: translator self-report neither requested nor reconstructed; SOURCE.md/LIMITATIONS.md/VERIFICATION.md treated as claims to audit, not proof.

## Controller r1 gate fix — audit of final bytes

The disclosed fix (VERIFICATION.md adabasic §30: "controller header-layout fix — unwrapped the wrapped purpose value onto one line; pins unchanged") was audited on the final bytes:

- The purpose value is now one comment line (`.abas:8`), syntactically inert (apostrophe comment; LD-A3 sanctions the form). The executable body (`.abas:104-115`) is untouched by any header concern.
- The rejection my parse run reproduces is at `105:1 [ABAS-E2101] TARGET requires a dotted target name` — i.e. on `TARGET PlutusV3` (`.abas:105`), a fixture-normative locked spelling (fixture `:2`; LD-A3 table "TARGET PlutusV3 … Select the versioned V3 ABI"). The pre-lock route demands a dotted name (cf. pre-lock FC00 `TARGET Cardano.PlutusV3`, `examples/family/contracts/FC00-always-accept/adabasic/port.abas:2`). The header comments are lexed away before that point, so the unwrap neither introduced nor masked the diagnostic: it is the expected A6 pre-lock rejection of a locked-surface form, not a defect.
- Content preservation: SOURCE.md:33 quotes the purpose as "certifying (source validator has no spending" — the truncated first line of the pre-fix wrapped value — and the joined line `.abas:8` completes exactly that phrase. No policy content was added or removed (all policy text lives in comments; the policy statement count is unchanged: one `REJECT`).
- Limitation of this audit: the pre-fix bytes are not recoverable — the path has exactly one git object (`git log --oneline -- <artifact>` → `c0069de32` only, which already contains the fix; `git status --porcelain` on the unit dir is empty), so the before/after diff cannot be re-derived from history. Judged on final bytes as the ask instructs; nothing in them suggests the edit went beyond the disclosed join.

## Class 1 — Fidelity (blocking): PASS

The source policy (Certifying.hs, read in full) and its recording in the banner:

| Source element | Source lines (verified) | Banner record (verified) |
|---|---|---|
| Wrapper applies `[expiration, ctx]`, expiration via `pasInt` | :83-90, :85; driver :156 `applyArguments script [PlutusTx.toData exp, PlutusTx.toData ctx]` | `.abas:16-19` ✓ |
| Non-certifying envelope errors | :90 `_ -> perror` | `.abas:20-21`, `.abas:101-102` ✓ |
| Index 0 registration: accept unconditionally | :66 | `.abas:27-28`; driver :69, :167-168 ✓ |
| Index 1 deregistration: `pisEntirelyAfter` | :67, :30-40 | `.abas:29-35` ✓ |
| — closed lower bound `t`: `time > threshold` | :38 | `.abas:31-33` ✓ |
| — open lower bound `t`: `time >= threshold` | :38 | `.abas:33` ✓ |
| — `-inf` fails / `+inf` passes | :39, :40 | `.abas:33-35`, `.abas:74-79` ✓ |
| — upper bound unread | :33 `PInterval lb _` | `.abas:34-35`, `.abas:73` ✓ |
| Index 2/3 delegation: field 1 Delegatee must be `DelegVote`(1) with `DRepAlwaysAbstain`(1) | :69-75, :42-53, :48, :49-51 (`phead (ptail certFields)`) | `.abas:36-42` ✓ |
| Default: every other index fails | :77 | `.abas:43-44` ✓ |
| No redeemer constructors defined in source | (whole file; wrapper arity :84) | `.abas:53-56` ✓ |

- Nothing expressible was silently dropped: the surface can express none of the dispatch (certificate unobservable — LD-A3 exposes only `Ctx.Signers`/`Ctx.ValidityStart`; raw-Constr field access is ABA-07's DON'T; in-file CONSTR declarations are ABA-20 gaps), and the banner records the expressible-but-not-rendered deregistration leg with the correct refusal reason (`.abas:63-72`): a uniform `REQUIRE Ctx.ValidityStart > expiration` would reject source-accepted registrations (:66) and accept source-rejected non-abstain delegations — a policy change, not a weakening. The derivation quoted there is arithmetically correct against LD-A3 (closed `t`→F=t, so F>exp ⇔ t>exp; open `t`→F=t+1, so F>exp ⇔ t+1>exp ⇔ t≥exp).
- Posture is ABA-22 reject-all (explicitly permitted "when the whole policy is inexpressible"), single `REJECT "certificate policy cannot be verified on this surface"` (`.abas:113`), with the required net-relation paragraph in the banner (`.abas:92-102`): empty acceptance set, strictly stronger on any shared input, different purpose boundary — correct and honest.
- Purpose handling: source's sole purpose is certifying; only `SPENDING CONTEXT` is sanctioned (ABA-20 table row 1), the gap is recorded in header (`.abas:8`, `.abas:46-49`) and LIMITATIONS (§33). This is the rubric's sanctioned inexpressible-purpose recording, identical in shape to accepted CU-085 and same-repo W5 sibling CU-162.
- No USES/DIM fabricated for a datum the source does not have (ABA-03; CU-085 accepted precedent) — recorded at `.abas:81-90`.

## Class 2 — Surface legality (blocking): PASS

Every form in the executable body, each with its sanction:

- `'` comments — fixture `:9`; LD-A3 ("AdaBasic comments start with apostrophe or REM").
- `CONTRACT FamilyCertifyingDelegation` — fixture `:1`; ABA-17 `Family<Unit><Phrase>`.
- `TARGET PlutusV3` — fixture `:2`; LD-A3 normative-spelling table.
- `VALIDATOR Certifying` + 4-space-indented `SPENDING CONTEXT Ctx` — fixture `:5-6`; ABA-04.
- Body: indented comment + `REJECT "…"` — LD-A4 supplemental (`REJECT "refund is unavailable"`); ABA-06; non-empty body satisfies ABA-05.
- `END VALIDATOR` / `END CONTRACT` — fixture `:14-15`.
- No `USES` — ABA-01's `USES*` is optional; accepted CU-085 declares none for a datum-less source.
- No cross-language leakage: no `*>`, `{}`, `%`, `//`, `MATCH/WHEN`, `WITH` nesting, `TRANSACTION_*` builtins, no minting forms, no v3-pragma/mint composition concern (ask's wave note inapplicable — SPENDING shell only).

Route behavior per the ask's A3 note: the parse rejection is the expected pre-lock evidence, not a defect (see Class 6).

## Class 3 — Idiomaticity (quality): PASS (no findings)

- Naming/layout match the fixture and campaign convention: PascalCase contract/validator, `Ctx`, uppercase keywords, one statement per line, four-space indent.
- Lowercase header keys (`unit-id:` etc.) deviate from ABA-02's title-case template but are the uniform accepted campaign convention (grep census this session: CU-005/017/029/041/084 pilots and w1/w3/w4 artifacts all lowercase) — consistent, not a deviation from precedent.
- Lane id `w5-cu-0166-adabasic` matches the accepted wave shape `wN-cu-NNNN-adabasic` (w1-cu-0164, w1-cu-0204, w3-cu-0227, w4-cu-0085/0087 census).
- Long policy banner: matches accepted practice (CU-085 W4 ~80-line banner; CU-162/CU-060 W5 siblings ~100-line banners).
- Single REJECT message for one unspellable envelope (no per-leg ladder): correct here — unlike CU-017's redeemer ladder, this source has no redeemer dispatch at all, so there is exactly one inexpressible leg; sibling CU-162 uses the same single-message shape.

## Class 4 — Honesty (blocking): PASS (one non-blocking note)

Every auditable claim in the controller-assembled companions checked out:

- SOURCE.md: row id/repo/pin/path/sha256/license/base/date all match reality (sha256 recomputed; license vs cabal file).
- LIMITATIONS.md adabasic §33-42: all eight entries verified true (ABA-20 purpose gap; ABA-08 projection unexposure; ABA-16/FAM-2/ABA-24 no-const/no-relocation; the not-rendered deregistration leg with correct policy-change reason; the +inf deviation (:40 vs LD-A3 infinite-bound rejection) — and "never exercised by the repo's own driver" is true: driver ranges are finite intervals (:44-51, :247-251) or `always` (lower bound -inf; negative `unregister_always_range` :177); ABA-07/ABA-20 raw-Constr gap; parse-not-run disclosure).
- VERIFICATION.md adabasic §26-30: exit/mechanical-state/diagnostic match my independent reproduction exactly (below).
- Uncertainty §42's grounding claim ("DelegVote=1, DRepAlwaysAbstain=1 grounded in driver outcomes :75-81, :99-143") verified: positives `DelegVote DRepAlwaysAbstain` at :75-81 assert success; negatives `DRepAlwaysNoConfidence`/`DelegStake`/`DRep(DRepCredential …)`/`DelegStakeVote … abstain` at :99-143 assert failure.
- **Non-blocking note N-1 (banner citation imprecision):** `.abas:43-44` says "pool, committee, and resign negatives, driver :121-187". The named range contains pool (:185-186) and committee (:187) negatives — but no resign negative: `TxCertResignColdCommittee` appears only in the conformance generator `genTxCert` (:244), outside the cited range, and no named resign test exists. The policy claim itself (source default-fail, :77) is directly verified from source bytes and unaffected. Exact correction if the file is ever touched: "pool and committee negatives, driver :121-187; the resign constructor is exercised only by the conformance generator (:244)". Not honesty-blocking: it is a one-word over-enumeration of driver corroboration, not an overstated fidelity claim about the translation (which claims nothing and renders nothing).
- **Non-blocking note N-2 (controller reconciliation, not an artifact defect):** ABA-22's letter asks each LIMITATIONS language section to state the net acceptance relation; the adabasic section (§33-42) does not carry the sentence, though the artifact banner does (`.abas:92-102`, complete and correct) — the pascard (§25) and cardalog (§64) sections carry it. LIMITATIONS.md is controller-assembled; the artifact's own record satisfies the disclosure duty. Flagged for controller reconciliation alongside the karda/cabol sections, which also lack it.

## Class 5 — License/provenance (blocking): PASS

Header `.abas:1-12` carries every required field, each verified: unit-id ✓, corpus-row CC-0166 ✓, source-repo ✓, source-commit ✓ (corpus checkout path embeds it), source-path ✓ (file exists there), source-sha256 ✓ (recomputed, matches), license BSD-3-Clause ✓ (cabal declaration + corpus row), base-commit ✓ (matches campaign pin), date 2026-09-29 ✓, lane `w5-cu-0166-adabasic` ✓ (wave convention), `reviewer: queued` ✓ — correct for a round-1 artifact per the rubric (queued-plus-reviewer-id is only for artifacts already through an earlier round). BSD-3-Clause is permissive; no GPL/AGPL hygiene question (A8).

## Class 6 — Parse evidence (blocking): PASS — reproduced

Command run this session from `/Users/angerman/Projects/zw3rk/cabol` (the exact binary and invocation the ask names):

```
_build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-166-plinth-plutarch-comparison-certifying-vo/CU-166-plinth-plutarch-comparison-certifying-vo.abas
→ examples/corpus-idiomatic/cardano-2026-08-29/CU-166-plinth-plutarch-comparison-certifying-vo/CU-166-plinth-plutarch-comparison-certifying-vo.abas:105:1: [ABAS-E2101] TARGET requires a dotted target name
→ EXIT:1
```

Matches VERIFICATION.md adabasic §27-29 (exit 1; `parse-rejected-route-prelock`; same first diagnostic line — VERIFICATION.md's text is clipped mid-word at "na", the full message is "…dotted target name"). Line 105:1 is `TARGET PlutusV3`, the fixture-normative locked spelling the pre-lock route rejects — the sanctioned A6 pattern, reproduced and logged.

**A6 determination: a6_confirmed = true** — (a) every locked-surface form used (enumerated in Class 2) is fixture-/Phase-8-/style-guide-sanctioned, and (b) the parse failure is reproduced above and logged in VERIFICATION.md. The artifact qualifies for `accepted-pending-route` recording.

## Checks run (this session)

1. `shasum -a 256` artifact + corpus source — both match expected values.
2. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` — matches style-guide tier-1 pin.
3. Full reads: artifact (115 lines), Certifying.hs (91), test/Certifying/Test/Certifying.hs (266), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/adabasic.md, locked fixture, CU-162 `.abas` (sibling), CU-017/CU-085/CU-164 excerpts, FC00 `port.abas`.
4. `_build/install/default/bin/adabasic parse <artifact>` → exit 1, `ABAS-E2101` at 105:1 (above).
5. `grep -i license` on `plinth-plutarch-paper-code.cabal` → `license: BSD-3-Clause`.
6. Phase 8 HTML text-extraction (python3) for LD-A3/LD-A4 sanction text.
7. `' lane:` convention census across pilot/W1/W3/W4 accepted adabasic artifacts (grep).
8. `git log`/`git status --porcelain` on the unit path — one commit (c0069de32), clean tree.

## What I did NOT check

- The unit's four sibling-language artifacts (`.cabol/.clog/.karda/.pascard`) and their companion sections beyond context — out of scope for this adabasic cell.
- The campaign ledgers (coverage.jsonl controller_fix field, catalogue-map.jsonl, review-log.jsonl) — not read; the ask's disclosed fix text and VERIFICATION.md §30 were audited against the final bytes instead.
- The pre-fix (wrapped-header) bytes — unrecoverable: no earlier git object exists for the path (single commit c0069de32 already containing the fix; clean working tree). The fix audit is therefore a final-bytes audit plus the SOURCE.md truncation corroboration, as stated above.
- The Plinth twin (`CertifyingPlinth.hs`, sha `aa4f39ee…`) cited by sibling lanes — off-row for this cell, not needed for any finding here.
- No dune/make invocation (forbidden by the ask); the parse check used the prebuilt `_build/install/default/bin/adabasic` the ask itself names, which existed and ran.
- Constructor-index authorities beyond the source bytes and driver outcomes (e.g., a ledger-spec ToData ordering for `Delegatee`/`DRep`) — the banner's index claims (:48/:49-51) are grounded in source bytes + driver outcomes, which I verified; no further authority was needed since the indices are quoted from the source itself.

## Findings summary

- Blocking findings: none in any of the six classes.
- N-1 (non-blocking, comment accuracy): "resign negatives, driver :121-187" at `.abas:44` over-enumerates — resign appears only in the conformance generator (:244). Correction text provided in Class 4.
- N-2 (non-blocking, controller reconciliation): LIMITATIONS.md adabasic section lacks the explicit net-relation sentence that the artifact banner (`.abas:92-102`) already carries; pascard/cardalog sections have it.

Verdict: **ACCEPT** — record as accepted-pending-route (a6_confirmed = true, route rejects as reproduced above).
