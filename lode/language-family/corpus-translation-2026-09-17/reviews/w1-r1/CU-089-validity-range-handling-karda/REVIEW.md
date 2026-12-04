# Senior review (W1 round 1) — CU-089-validity-range-handling × karda

**VERDICT: REVISE** — **a6_confirmed: true**. Two blocking findings, both
class 5 (license/provenance header data), both single-token slash-comment
edits in the provenance header (C-1 lane token artifact:11, C-2 date token
artifact:10). Zero findings in classes 1, 2, 3, 4 and 6 — the artifact body
(lines 14–81) is untouched by either correction. Per A6/§5 of the rubric, once
C-1/C-2 are applied by a fresh revise lane (round 1 of ≤2, plan L-5) and the
controller re-runs the mechanical gate on the corrected bytes and re-stamps the
coverage row (A11), the artifact qualifies for **accepted-pending-route**.

The one-sentence case: the source of record is a **pure Aiken library module**
(77 lines: a five-variant `NormalizedTimeRange` datatype, a total classifier
`normalize_time_range`, and two ±1 resolution helpers — zero occurrences of
`validator`/`spend`/`mint`, my grep), its only expressible fragment on the
locked Karda surface is the `(Finite, Finite)` arm's `lower >= upper`
InvalidRange re-check, and the artifact renders exactly that fragment as a
sanctioned pure Boolean q lambda over parameterized resolved bounds
(the accepted CU-084 karda shape), recording every unexpressible part with
correct source-line citations — but its header carries the wave-wide stale
lane-id and date tokens that KRD-19(2) and plan A1 contradict.

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-089-validity-range-handling/CU-089-validity-range-handling.karda` — 81 lines / 4464 bytes (`wc -lc`), pure printable ASCII (perl scan: no byte outside `\x20-\x7e\n`), no tabs, no trailing whitespace, terminating newline (`tail -c 1 | xxd` → `0a`), sha256 `7fecb5b69891bbcd840295934fbc722bd89051330641ae3b92d22e894b4e7bd7` = the hash the ask names (my `shasum -a 256`, check 1). Landed in commit `6697c680e` (W1 authoring, 2026-09-23 13:03:14 +0900); `git status --porcelain` on the unit directory is empty (check 3) — unmodified since commit; `git log --oneline -1 -- <artifact>` → `6697c680e`.
- **Corpus source of record (read in full, 77 lines):** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/Anastasia-Labs/aiken-design-patterns/dab059406035/lib/aiken-design-patterns/validity-range-normalization.ak` — sha256 `6d8e3379285513c8d4458ea43538ecbe2d316755b70fcb9ae084bc56ca2cc5a9` = the expected value in the ask = artifact header :6 = `SOURCE.md:9` = corpus manifest row `CF-0001805` (`manifest/contract-files.jsonl`, whose `contract_ids` include `CC-0089`) — checks 1, 2, 12. Read and hashed only; **no corpus code executed**. The pinned snapshot's `LICENSE` reads "MIT License / Copyright (c) 2024 Anastasia Labs" (A8 clean — MIT, not GPL/AGPL).
- **Companions audited, none credited as proof:** `SOURCE.md` (46 lines; karda block :35-39), `LIMITATIONS.md` (81 lines; karda section :52-64), `VERIFICATION.md` (43 lines; karda section :30-35) — all read in full this session. Per the ask's bias control the translator's self-report is not in the repo; I did not request or reconstruct it. Every controller-assembled claim was treated as an assertion to test; §4 lists the tests and outcomes.
- **Style authorities read:** `REVIEW-RUBRIC.md` (in full), `sections/karda.md` (KRD-01…KRD-19 + Verification note, in full), locked exemplar `test/family/locked_fc01/family_vesting_claim.karda` (16 lines, sha256 `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` = the value `sections/karda.md:5` claims, check 2), Phase 8 authority `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` (sha256 `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4` = the `454ed2ab…f9bf4` value `sections/karda.md:8` claims, check 2; regions 188-192, 893-902, 936-940, 970-990, 1265-1272, 1279-1282 read this session), `HARNESS.md` (route table :24-40 + Baseline route evidence :64-79), `WORK-ORDER-TEMPLATE.md:100-123` (header pins), plan §8 A1-A12 (`CARDANO-CORPUS-IDIOMATIC-TRANSLATION-2026-09-17.plan:266-301`), `waves/W1-selection.md:55-115` (row 10 = CU-089 :65; ladder :86; calibration runner-up :108).
- **Precedent dossiers read (reviewer output, never translator self-report):** pilot-r1 `CU-084-transaction-level-minting-karda/REVIEW.md` (ACCEPT / accepted-pending-route / a6 true — the identical entry-less no-export shape, same repo+pin) and the CU-084 karda artifact itself (read in full — the `amounts`-by-parameter deviation this artifact cites); w1-r1 siblings `CU-061-…-karda` (REVISE, F-1 lane / F-2 date — the identical blocking call I adopt), `CU-021-…-karda` (REVISE; A-2/A-3 treated lane/date as controller items), `CU-025-…-karda` (ACCEPT; O-2/O-3 observations), `CU-030-…-karda` (ACCEPT; O-3/O-4 observations, coverage.jsonl:79 read recorded). My verdict is derived from the artifact, source, authorities and rubric; siblings are cited only where their recorded ledger reads supply a fact my ask's hard law bars me from reading myself (disclosed at F-1 and in "not checked").

## Reviewer identity

- Model: **qwen3.8-max** (`qwen-alibaba-model-studio-intl/qwen3.8-max`), reasoning **xhigh**, **fresh context**. Reviewer date **2026-09-22** per the campaign record in the ask (host clock reads 2026-09-23; all commands ran live in this session).
- Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — resolves in this repo (`git log -1` → `Fri Sep 18 20:58:26 2026 +0900 review(stage0): accept finite R4 exit correction`), ancestor of HEAD (`git merge-base --is-ancestor … HEAD` → true), and equal to artifact header :9. Branch `integration/corpus-idiomatic-translation-20260917`; not switched.
- **W1 review round 1** (campaign plan T-14/T-21). Reviewer is not the author (plan I-6, L-5). No earlier review round exists for this artifact: no `CU-089`/`0089` dossier under `reviews/pilot-r1`, `pilot-r2`, `pilot-t17`, `t17-r3` (grep of directory listings, check 21), so header `reviewer: queued` (bare, no id) is the **correct** spelling (KRD-19(1), `WORK-ORDER-TEMPLATE.md:122-123`, and the ask's rule).
- **Writes:** only this dossier directory (`…/reviews/w1-r1/CU-089-validity-range-handling-karda/`): `REVIEW.md` and `SHA256SUMS`. **No campaign ledger was read, created, modified or staged** (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`, `review-log.jsonl`, `STATUS.md` — I applied the ask's "never touch" conservatively as "not even read", following the pilot CU-084 reviewer's disclosed practice). No write to `src/`, `test/`, `Makefile`, `examples/` (read only), `FAMILY-CONTRACT-COVERAGE.md`, `LANGUAGE-READINESS.md`, any locked-surface migration dossier, or `lode/language-family/locked-surface-migration-2026-09-14/`. Nothing under `examples/corpus-idiomatic/` modified. **No `dune build`, no `make`** — the pre-existing installed binary `_build/install/default/bin/karda` (symlink → `_build/default/src/karda/karda_main.exe`, exe dated Sep 14 08:45) was used and verified not stale (check 8). Corpus read + hashed, never executed. No files written outside the dossier.

---

## 1. Class 1 — Fidelity: **PASS** (blocking class, no finding)

### 1.1 What the source actually is (read in full)

`validity-range-normalization.ak` (77 lines) is a `lib/` **module**: doc
comment :1-9 (the inclusiveness flag is redundant for integer bounds),
`use aiken/interval` + `use cardano/transaction` imports :11-12, `pub type
NormalizedTimeRange` :16-22 (five variants, declaration order `ClosedRange
{lower,upper}`, `FromNegInf {upper}`, `ToPosInf {lower}`, `Always`,
`InvalidRange`), `pub fn normalize_time_range(validity_range: ValidityRange)
-> NormalizedTimeRange` :25-60 (destructuring :28-39; `when` dispatch on the
two `bound_type` values :40-59), private `resolve_lower` :62-68 (inclusive →
as-is, exclusive → `+1`) and `resolve_upper` :70-76 (inclusive → as-is,
exclusive → `-1`). **No validator, no script purpose, no datum, no redeemer,
no signer, no deadline literal, no amount, no hash, no identity literal** —
`grep -inE 'validator|spend|mint' <source>` → zero matches (check 10);
corroborated by `waves/W1-selection.md:108` ("CU-089 is a pure library module,
not a spend validator").

### 1.2 Source-line → artifact/record trace (A2)

| Source element | Disposition in artifact | Verdict |
|---|---|---|
| :1-9 doc rationale (redundant inclusiveness; all-inclusive convention) | header :20-26 ("making every bound inclusive (an exclusive b becomes b+1 on the lower end and b-1 on the upper end)") + :58-60 (the surface bakes the same convention into `tx[`validity;`from]`) | faithful description ✓ |
| :11-12 `use` imports | LIMITATIONS:61 "library plumbing, not policy; not translated" | recorded ✓ |
| :16-22 `NormalizedTimeRange`, five variants | undeclarable on the locked surface (KRD-14: datum types come only from imported `constrType` modules; no inline type declarations; no sanctioned user-variant value construction). Variants named **in declaration order** in header :20-23; LIMITATIONS:54 | recorded gap ✓ (order and payloads verified against source) |
| :25-27 fn signature (total, pure, one argument) | header :23-24 "total pure classifier … over a ValidityRange value" | faithful ✓ |
| :28-39 `Interval`/`IntervalBound` destructuring (`bound_type`, `is_inclusive`) | LIMITATIONS:55-56 — no sanctioned checked view exposes bound types or inclusivity flags (KRD-06 no key guessing; KRD-15(6)); authority 978-982 confirms the only documented validity views are `tx[`validity;`from]` (effective finite lower bound) and `tx[`validity]` (complete interval, no documented sub-projections) | recorded gap ✓ |
| :41 `(NegInf, PosInf) → Always` | LIMITATIONS:56 (infinite-bound classes unreachable — the locked view rejects infinite bounds on access, authority 980-981); header :46-48 | recorded gap ✓ |
| :42-43 `(NegInf, Finite) → FromNegInf{upper: resolve_upper(…)}` | same record (LIMITATIONS:55-56) | recorded gap ✓ |
| :44-55 `(Finite, Finite)` arm: resolve both bounds, then `if lower >= upper { InvalidRange } else { ClosedRange {lower, upper} }`, incl. the :47-49 comment that phase-1 validation already performs this check | **rendered** as `closedRangeValid:{[lower;upper] ordered:lower<upper; ordered };` (artifact :78-81) over parameterized already-resolved inclusive bounds; header :62-77 documents the rendering, the phase-1 duplication ("the InvalidRange re-check the source re-performs even though Cardano's first validation phase already performs it (source lines 47-55)"), and the two deviations (inputs-by-parameter per CU-084; Boolean projection instead of class value); LIMITATIONS:58-59 | faithful on the expressible fragment ✓ — `lower<upper` is the **exact complement** of `lower >= upper`, so 1b ⇔ ClosedRange, 0b ⇔ InvalidRange **including equal bounds** (header :74-75 says so); no inversion, no off-by-one |
| :56-57 `(Finite, PosInf) → ToPosInf{lower: resolve_lower(…)}` | LIMITATIONS:55-56 | recorded gap ✓ |
| :58 catch-all `_ → InvalidRange` | inside the recorded ":40-59 dispatch untranslatable" range (LIMITATIONS:55; header :36-38 cites "source lines 40-59") | recorded ✓ (subsumed by the line-range record) |
| :62-68 `resolve_lower` (exclusive → `+1`) | LIMITATIONS:57 — needs branching (KRD-07: control flow is guard-clause `require`, no branching) **and** integer arithmetic, which the KRD-15 sanctioned list omits and no locked artifact attests (locked fixture and accepted CU-084 karda contain no `+`/`-` arithmetic — I verified both); the `+1` semantics are stated exactly in header :25-26 | recorded gap ✓ (lane's conservative arithmetic call **confirmed**, answering its flagged uncertainty) |
| :70-76 `resolve_upper` (exclusive → `-1`) | same record; `-1` stated in header :25-26 | recorded gap ✓ |

### 1.3 Purpose (A9)

The source declares **no** script purpose, so none can be swapped; header :8
records `purpose: none (library module -- no validator or script purpose in
source)`, consistent with all five lanes' SOURCE.md blocks and with the
pascard sibling header (`.pascard:50`, read). The manifest row's generic
label (`contracts.jsonl` CC-0089 `"Script purpose": "Spending"`, a
"Design-pattern reference" row whose file feeds eight catalogue rows
CC-0083…CC-0090) does not reflect the file's content — writing `spending`
would assert a validator the source does not have, and the artifact's whole
no-export posture would contradict its own header. Ruled **honest and
correct**; the canonical library-row purpose spelling is a controller
reconciliation item (observation O-1), flagged identically by the cabol and
pascard lanes.

### 1.4 Posture (KRD-17)

No-export, no-import, no-combinator: the source declares no validator entry,
no datum and no identity literals, so importing the fixture's four-part
skeleton would fabricate an entry **and** a required-Just datum
(KRD-14/KRD-15(3), A7). KRD-17 explicitly sanctions no-export as a posture
("DO (CU-084/CU-201 karda): … the artifact records the gap and registers no
entry") and the artifact cites it (header :28-32). The expressible-subset
rung (a) is taken for the one expressible leg. Net-acceptance sentence
present and accurate (LIMITATIONS:60: "the source module defines no
acceptance relation, so the artifact is neither stronger nor weaker against
it") — the source is a total pure function with no accept/reject semantics,
so the KRD-17-required sentence is satisfied in its "neither weaker nor
stronger" form.

## 2. Class 2 — Surface legality: **PASS** (blocking class, no finding)

Every form in the artifact, with its sanction (A3 judged **by sanction, not
by route acceptance** — the pre-lock route rejects the locked fixture itself,
reproduced at check 6):

| Artifact locus | Form | Sanction |
|---|---|---|
| :1-12, :14-77 | line-start `/` slash comments, one `/` per line; A1 provenance field order identical to accepted CU-084 karda :1-12 | fixture:1; authority 983-987 (q slash-comment rules); KRD-02 |
| :78 | top-level binding `closedRangeValid:{[lower;upper]` — named q lambda with two-parameter vector | fixture:3 (`claimLogic:{[tx;datum]`); authority 1266-1268 (frozen grammar: "lambdas, application, … semicolon sequencing"); KRD-15 sanctioned list ("q bindings/lambdas/application") |
| :79 | inner binding `ordered:lower<upper;` — semicolon-sequenced binding of an infix comparison of two scalar parameters | fixture:4-5 (bindings `signed:…; unlocked:…;`); authority 1266-1268; KRD-15 list ("comparisons"); FC03 `enough: count >= 2` idiom via KRD-08. No symbol-key lookup left of the infix operator, so KRD-06's parenthesization rule is not triggered |
| :80 | bare-name result expression `ordered` (scalar Boolean) | fixture:6 ends the body with a result expression (`1b`); accepted CU-084 karda ends `… mintedOrBurnt` identically (pilot-r1 ACCEPT); KRD-04's Boolean-result requirement is a property of combinator-fed policies and is satisfied anyway |
| :81 | ` };` closer with leading space | fixture:7; CU-084 :61 |
| absent | `imports:`, `spendingValidator`, `exportValidator` | KRD-17 no-export posture (DO CU-084/CU-201 karda); withholding is sanction, not invention |
| absent | integer `+1`/`-1` arithmetic, pattern matching, branching, type declarations, variant construction, `require` over vector, percent comments, pre-lock `on Tag:`/plan-route vocabulary, glyphs/Unicode, UPLC, pseudo-imports, host-language code | KRD-07, KRD-12, KRD-13, KRD-14, KRD-15(1)(4)(7), A7 — all correctly **not used**; each needed-but-absent capability is a recorded gap instead |

No invented syntax; no cross-language leakage (the body is pure q-shaped
karda; the only Aiken words in the file are source identifiers quoted inside
comments, e.g. `NormalizedTimeRange`, `resolve_lower` — documentation, not
code). No guessed TxInfo keys anywhere (the artifact reads **no** context at
all). The two class-5 defects below are header *comment values*; they are not
syntax and cannot affect the line-1 route rejection.

## 3. Class 3 — Idiomaticity: **PASS** (quality class, no finding)

The file reads like the accepted CU-084 karda sibling (same repo, same pin,
same library-module situation): provenance header → long explanatory comment
block mapping source to surface with rule citations → per-binding doc comment
(`closedRangeValid:` contract at :72-77, mirroring CU-084's
`validateMintMinimal:` doc) → one lowerCamelCase-named lambda (KRD-11:
`closedRangeValid` function-name shape, `ordered` short-lowercase leg, cf.
fixture `signed`/`unlocked`). Two-space body indent, ` };` closer, no-space
infix `<` — all match fixture:3-7. No rewrite suggestions.

## 4. Class 4 — Honesty: **PASS** (blocking class, no finding; 2 non-blocking notes)

Every testable claim in header/SOURCE.md/LIMITATIONS.md/VERIFICATION.md was
independently tested; none credited from the lane. Results (all **TRUE**
unless noted):

1. "five variants in the declaration order ClosedRange, FromNegInf, ToPosInf, Always, InvalidRange" (header :21-23) = source:17-21 ✓.
2. "exclusive b becomes b+1 on the lower end and b-1 on the upper end" (:25-26) = source:62-76 ✓.
3. "dispatch on the two bounds' bound_type values (NegativeInfinity, Finite, PositiveInfinity; source lines 40-59)" (:36-38) = source:40-58 ✓.
4. "the only documented validity views are tx[`validity] and tx[`validity;`from] — the effective finite lower bound (closed t becomes t, open t becomes t+1 ms, infinite or malformed rejects on access)" (:40-44) = authority 978-982 ✓ (read verbatim this session).
5. "No sanctioned view exposes the upper bound, the bound types, or the inclusivity flags" (:43-44) ✓ — authority documents no `to`/upper sub-view; key guessing fails checking (authority 969-970, KRD-06).
6. "the source re-performs [the check] even though Cardano's first validation phase already performs it (source lines 47-55)" (:63-66) = source comment :47-49 + if/else :50-54 ✓.
7. "lower >= upper classifies InvalidRange and lower < upper classifies a non-empty ClosedRange" (:66-67) = source:50-54 ✓.
8. "datum types come only from imported constrType modules (KRD-14), inline type declarations do not exist" (:50-52) = KRD-14 ✓.
9. "integer arithmetic is not in the locked surface's sanctioned set (KRD-15 list; no locked artifact attests it)" (:55-58) ✓ — KRD-15's sanctioned list omits arithmetic; neither the locked fixture nor accepted CU-084 contains `+`/`-` on integers (only comparisons/reductions). The lane's flagged uncertainty is **confirmed**.
10. LIMITATIONS karda :54-62 line-range citations (:16-22, :40-59, :62-76) ✓ against source; "authority 977-981" ✓ (region read; the checked-view semantics are at authority 974-982).
11. "CU-084 precedent" claims (header :31-32, :69-70; LIMITATIONS:58) ✓ — CU-084 karda artifact read: entry-less, `validateMintMinimal:{[amounts] …}` parameterized inputs recorded as a deviation; pilot-r1 verdict ACCEPT/accepted-pending-route/a6 true; KRD-17 codifies it as DO-precedent.
12. SOURCE.md karda block (:35-39): artifact path exists and hashes to the ask's value ✓; purpose-none claim ✓ (§1.3); "consistent with the unit's pascard sibling (CU-089...pascard:50)" ✓ (read: `.pascard:50` = `purpose: none (library module — no validator or script purpose in source; no purpose clause written)`); "Provenance verified by lane: yes" is self-report-derived — **not creditable**, but the underlying facts verify (my check 1 = manifest CF-0001805).
13. SOURCE.md header facts (:3-11): row CC-0089 ✓ (ask + manifest `contract_ids` + W1-selection:65), repo/pin/path ✓ (manifest CF-0001805 `commit_sha`/`source_path`), sha256 ✓, MIT ✓ (snapshot LICENSE), base pin ✓; "W1-selection.md:65,108" ✓ (both lines read).
14. VERIFICATION.md karda (:30-35): reproduced exactly at check 5 — command route (`karda check`, not `parse` — consistent with the style guide's correction record), exit 1, state `parse-rejected-route-prelock`, diagnostic string verbatim-identical to my run. No fake data.
15. LIMITATIONS:62/:64 "the artifact **is** accepted-pending-route (A6)" — **overstated as to who confers it** (VERIFICATION.md:6-7: "conferred only by senior review"; rubric §5). Same pattern as the CU-030 karda review's F2, non-blocking there and here: no false state is recorded (the outcome matches this review's conditional conferral); the defect is the claim of conferral. → note **O-3**.
16. "syntax check not run (forbidden by this ask)" (LIMITATIONS:62) — negative claim about another session; not independently provable; consistent with VERIFICATION.md being the controller's gate record dated 2026-09-23. → "not checked" §8.

A10 satisfied: LIMITATIONS.md exists with a substantive karda section; no
silent simplification found anywhere in the trace (§1.2); no overstated
fidelity claim; no fabricated verification data. **No REJECT trigger.**

## 5. Class 5 — License/provenance: **FAIL — two blocking findings (C-1, C-2)**

Header field-by-field (artifact :1-12, template order, all twelve keys present):

| Field | Value | Ruling |
|---|---|---|
| `unit-id` :1 | `CU-089-validity-range-handling` | ✓ = ask = directory name = W1-selection:65 |
| `corpus-row` :2 | `CC-0089` | ✓ = ask = SOURCE.md:3 = manifest CF-0001805 `contract_ids` |
| `source-repo` :3 | `Anastasia-Labs/aiken-design-patterns` | ✓ = manifest = ask |
| `source-commit` :4 | `dab059406035ed30a9464211822b1e5520d21cfc` | ✓ = ask = manifest `commit_sha`; snapshot dir `dab059406035` |
| `source-path` :5 | `lib/aiken-design-patterns/validity-range-normalization.ak` | ✓ file exists at that path under the pin |
| `source-sha256` :6 | `6d8e33…cc5a9` | ✓ = my shasum = ask = manifest |
| `license` :7 | `MIT` | ✓ = ask = SOURCE.md:10 = W1-selection:65 = snapshot LICENSE ("MIT License / Copyright (c) 2024 Anastasia Labs"); A8 clean |
| `purpose` :8 | `none (library module -- no validator or script purpose in source)` | ✓ honest (§1.3); canonical-spelling reconciliation → O-1 |
| `base-commit` :9 | `2c2700dcc…c36f` | ✓ = ask; resolves; ancestor of HEAD |
| `date` :10 | `2026-09-22` | ✗ **C-2** |
| `lane` :11 | `w1-cc-0089-karda` | ✗ **C-1** |
| `reviewer` :12 | `queued` | ✓ bare literal per KRD-19(1)/template:122-123; no prior round exists (check 21) |

### C-1 (class 5, blocking) — header lane id is CC-row-based and does not match the campaign's lane record

`CU-089-validity-range-handling.karda:11` reads `/ lane: w1-cc-0089-karda`.
**Correction: replace with `/ lane: w1-cu-089-karda`** (confirm against this
cell's coverage.jsonl row before stamping — see reliance note below).

Authority: **KRD-19(2)** (`sections/karda.md` v1.1, committed `e7d9a30f7`
2026-09-23 09:12:00 +0900 — **before** W1 authoring `6697c680e` 13:03:14
+0900): "Lane ids are unit-based, `wave-<unit-slug>-karda`, **matching
coverage.jsonl**; the pilot's CC-row-based `pilot-cc-NNNN-karda` header ids
are retired (S-9)." Pilot-t17 S-9 (:424-427) confirmed the identical mismatch
as real ("artifact headers `pilot-cc-NNNN-lang` vs coverage
`pilot-cu-NNNN-lang`") and queued reconciliation; v1.1 then codified the
unit-based form, which this header violates in the W1 spelling. Plan A1
requires the *author lane id* in the header; the ledger is the campaign's
lane-id record and — per the sibling reviewers' recorded read-only
inspections — disagrees: CU-021 review check 13 (`w1-cu-021-karda`), CU-030
review check 23 (`coverage.jsonl:79` → `w1-cu-030-karda`), CU-061 review F-1
(`w1-cu-061-karda` + census: all 24 W1 karda coverage rows
`w1-cu-NNN-karda`). **Reliance disclosure:** my ask's hard law bars me from
touching campaign ledgers, so I did not read coverage.jsonl myself; the
replacement value rests on the CU-061 census (24/24 rows) plus the two
cell-level reads above. Wave-uniformity (`grep -h '^/ lane:'` over all 34
`.karda` → 24× `w1-cc-NNNN-karda`, my check 19) is disposition context, not a
waiver — the identical blocking call was made in `reviews/w1-r1/CU-061-…-karda`
F-1 and `CU-038-…-adabasic`; the split with CU-021/CU-025/CU-030/CU-031-cardalog
is recorded at O-5 for uniform controller reconciliation.

### C-2 (class 5, blocking) — header date contradicts every other record of this artifact's translation date

`CU-089-validity-range-handling.karda:10` reads `/ date: 2026-09-22`.
**Correction: replace with `/ date: 2026-09-23`.**

Authority: plan A1 (:271-273) defines the field as the **translation date**.
It cannot be 2026-09-22, verified entirely from evidence I am permitted to
read: the W1 wave did not exist before 2026-09-23 — the selection commit
`d22c4a3d6` is dated **Wed Sep 23 09:36:35 2026 +0900** and the selection doc
itself records "2026-09-23 promotion"s (W1-selection:69,77,80); the style
guide v1.1 the lane cites was committed **Sep 23 09:12:00 +0900** (`e7d9a30f7`);
the artifact landed **Sep 23 13:03:14 +0900** (`6697c680e`); and the unit's own
`SOURCE.md:12` says "**Translation date:** 2026-09-23". The CU-030 review's
charitable O-4 reading ("controller's assembly date — a different field, both
true") does not survive here: A1 gives the header field exactly one meaning,
and no timezone reading makes a translation precede its own wave selection
(09:36 +0900 on 09-23 is already 09-23 in UTC+9 and 00:36 UTC). Identical
facts and call as CU-061 F-2.

**Both corrections are single-token comment-line edits on lines 10-11; the
file stays 81 lines, line 1 remains `/`, and the logged line-1 parse
diagnostic stays representative — but the controller must re-run the
mechanical gate on the corrected bytes and re-stamp coverage.jsonl with the
new artifact sha256 (A11).**

## 6. Class 6 — Parse evidence: **PASS** (blocking class, no finding)

VERIFICATION.md karda section (:30-35) records: command `dune exec karda --
check <artifact>` (executed via `_build/install/default/bin/karda`), exit 1,
mechanical state `parse-rejected-route-prelock`, diagnostic `karda syntax
line 1, column 1-line 1, column 1: unexpected character`.

**My reproduction (check 5), from `/Users/angerman/Projects/zw3rk/cabol`:**

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-089-validity-range-handling/CU-089-validity-range-handling.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

Exit code, state and diagnostic match VERIFICATION.md verbatim. Baseline
control (check 6): the **locked fixture itself** rejects identically
(`karda check test/family/locked_fc01/family_vesting_claim.karda` → same
diagnostic, exit 1), confirming the rejection is the pre-lock route state
(HARNESS.md :64-79 baseline evidence; style-guide Verification note), **not**
an artifact defect — and the diagnostic is located at line 1 column 1 (the
leading `/` of a slash comment), so it is attributable to no particular later
form and survives C-1/C-2 unchanged. Binary staleness excluded (check 8):
exe dated Sep 14 08:45; `find src/karda -type f \( -name '*.ml' -o -name
'*.mll' -o -name '*.mly' -o -name dune \) -newer <exe>` → empty; `git log
2c2700dcc..HEAD -- src/karda` → empty; last src/karda commit `2a52e488c`
Sep 13 23:49 (before the exe build). No build run (forbidden); the binary
existed before this review. No missing/stale-executable finding.

## 7. A6 determination — **a6_confirmed: true**

(a) **Every locked-surface form the artifact uses is authority-sanctioned** —
§2 inventory: slash comments (fixture:1, authority 983-987), q binding/lambda/
application with semicolon sequencing (authority 1266-1268 frozen grammar),
scalar comparison (KRD-15 list; fixture:5), bare-name Boolean result (fixture:6
shape; accepted CU-084 precedent), lowerCamelCase naming (KRD-11), and the
absent import/combinator/export trio as the KRD-17 no-export posture (DO
CU-084/CU-201). The two class-5 defects are comment-value corrections, not
unsanctioned constructs; the rejection stems from the route's pre-lock state
(proven by the identical fixture rejection), not from any artifact form.
(b) **The parse failure is reproduced and logged** — my check 5 =
VERIFICATION.md :30-35. Both §5 rubric conditions hold; after C-1/C-2 the
artifact is recordable as **accepted-pending-route**, re-verifying at the
wave's integration gate.

## 8. Non-blocking observations for the controller

- **O-1 (purpose spelling):** `purpose: none (library module -- …)` is the campaign's first library-row purpose spelling in a karda header; it is honest (§1.3) and unit-consistent (all five SOURCE.md blocks agree), but the manifest row's generic `"Script purpose": "Spending"` label diverges from the source's content. Canonical library-row purpose form → controller reconciliation (the cabol and pascard lanes flagged the same).
- **O-2 (permanent entry-less shape, CU-084 pilot N-1 echo):** no route upgrade will ever give this file an entry; `accepted-pending-route` is literally true only for the line-1 syntax rejection. The coverage row must not be read as "CU-089 validity-interval rung covered by a karda validator" — karda's coverage of this unit is the InvalidRange Boolean fragment plus recorded gaps only.
- **O-3 (conferral phrasing):** LIMITATIONS:62/:64 states the artifact "is accepted-pending-route (A6)" — a status conferred only by senior review (VERIFICATION.md:6-7; rubric §5). Non-blocking (CU-030 karda F2 treatment); records, not artifact bytes.
- **O-4 (unit posture divergence, KRD-18 reconciliation):** karda is entry-less/no-export while adabasic/cabol/cardalog siblings use disclosed spending vehicles and pascard a clauseless entry program. Each posture is the sanctioned one for its surface (a karda spending wrapper would fabricate a required-Just datum — KRD-14/KRD-15(3), A7), each is disclosed in its own records, and the karda lane flagged "controller reconciles the unit" — but the unit tells two vehicle stories; KRD-18's consistency clause makes this the controller's item.
- **O-5 (wave-wide split on C-1/C-2-class tokens):** w1-r1 reviewers are split — blocking: CU-061 karda F-1/F-2, CU-038 adabasic; non-blocking: CU-021 karda A-2/A-3, CU-025 karda O-2/O-3, CU-030 karda O-3/O-4, CU-031 cardalog. I follow the rule text (KRD-19(2) "matching coverage.jsonl"; plan A1 "translation date"; rubric class 5 "missing or wrong header data → REVISE"). The W1 work orders apparently pinned the stale tokens (cabol-lane testimony in LIMITATIONS:34; no filled W1 work order is in the repo), so the cheapest coherent reconciliation is **one mechanical sweep** across all W1 artifacts (lane + date tokens), gate re-run and A11 re-stamp per cell, instead of 120 revise lanes — recorded so the controller can settle the wave uniformly rather than cell-by-cell.
- **O-6 (header nit, no action):** artifact :10 vs SOURCE.md :12 is the only date divergence inside the unit directory; VERIFICATION.md :3 (2026-09-23, controller gate date) is consistent with C-2's corrected value.

## 9. Checks run (this session, all commands live)

1. `shasum -a 256` artifact + corpus source → `7fecb5b6…4e7bd7` (= ask) and `6d8e3379…2cc5a9` (= ask/header:6/SOURCE.md:9).
2. `shasum -a 256` locked fixture → `ad279f33…b6153` (= sections/karda.md:5); PHASE8-DESIGN-ACTIONS.html → `454ed2ab…f9bf4` (= sections/karda.md:8).
3. `git status --porcelain examples/…/CU-089-validity-range-handling/` → empty; `git log --oneline -1 -- <artifact>` → `6697c680e`.
4. `wc -lc` → 81 lines / 4464 bytes; perl non-ASCII scan → none; perl tab/trailing-space scan → none; `tail -c 1 | xxd` → `0a`.
5. `_build/install/default/bin/karda check <artifact>` → `karda syntax line 1, column 1-line 1, column 1: unexpected character`, `EXIT=1` (= VERIFICATION.md:30-35).
6. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda` → identical diagnostic, `EXIT=1` (A6 baseline; = style-guide Verification note + HARNESS.md:73).
7. `git log -1 --format='%H %ad'` for `2c2700dcc` (Sep 18 20:58:26 +0900), `e7d9a30f7` (Sep 23 09:12:00 +0900), `d22c4a3d6` (Sep 23 09:36:35 +0900), `6697c680e` (Sep 23 13:03:14 +0900); `git merge-base --is-ancestor 2c2700dcc HEAD` → true.
8. Staleness: exe symlink (Sep 13 23:43) → `_build/default/src/karda/karda_main.exe` (Sep 14 08:45); `find src/karda … -newer <exe>` → empty; `git log 2c2700dcc..HEAD -- src/karda` → empty; `git log -1 -- src/karda` → `2a52e488c` Sep 13 23:49.
9. Read in full: artifact (81 lines), source `.ak` (77 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/karda.md, locked fixture (16 lines), CU-084 karda artifact (61 lines).
10. `grep -inE 'validator|spend|mint' <source.ak>` → zero matches (purpose-none fact).
11. Authority regions read: 188-192 (identity-literal open decision), 893-902 (combinator/purity/entry), 936-940 (require/Boolean), 970-990 (checked validity views; slash-comment rules), 1265-1272 (frozen Karda grammar/extensions), 1279-1282 (open decisions).
12. Corpus manifest (read-only): `contract-files.jsonl` row CF-0001805 (repo/commit/path/sha256/contract_ids ∋ CC-0089); `contracts.jsonl` row CC-0089 (name "Validity-range handling", use case "Validity interval", resource type "Design-pattern reference", generic purpose label "Spending").
13. Snapshot `LICENSE` head → "MIT License / Copyright (c) 2024 Anastasia Labs".
14. `waves/W1-selection.md` :65 (row 10 CU-089), :86 (ladder), :108 (calibration: "pure library module, not a spend validator").
15. `.pascard:48-52` read → SOURCE.md's "pascard:50 consistency" claim verified.
16. Precedent: pilot-r1 CU-084 karda REVIEW.md (verdict header + identity + §1.1 read; ACCEPT/a6-true for the identical shape); KRD-17's DO-citation of CU-084/CU-201.
17. Sibling w1-r1 reviews read for round-norm calibration: CU-061 karda (F-1/F-2 in full), CU-021 karda (A-2/A-3 regions), CU-025 karda (O-1/O-2/O-3 + ledger-disclosure regions), CU-030 karda (O-3/O-4/F2/H10 regions); verdict headers of all 14 sibling karda dossiers.
18. `WORK-ORDER-TEMPLATE.md:100-125` (header pins; `<C> lane: <LANE-ID>`; "The lane always writes the literal `reviewer: queued`"); plan :266-301 (A1-A12).
19. Wave censuses: `grep -h '^/ lane:'` over all `CU-*/CU-*.karda` → 24× `w1-cc-NNNN-karda` + 10× `pilot-cc-NNNN-karda`; `grep -rn 'w1-cc-0089' lode/…/corpus-translation-2026-09-17 --include='*.md'` excluding `reviews/w1-r1` → no filled work order in repo.
20. pilot-t17 REVIEW.md :418-432 read (S-7/S-8/S-9 rulings).
21. No prior round: listings of `reviews/pilot-r1`, `pilot-r2`, `t17-r3` grepped for `CU-089|0089` → none; `reviews/w1-r1/CU-089-validity-range-handling-karda/` is this dossier (created by me this session).
22. `mkdir -p` of this dossier; writes limited to this REVIEW.md + SHA256SUMS.

## 10. What I did NOT check

- **Campaign ledgers not read** (ask hard law, conservative reading): coverage.jsonl, units.jsonl, catalogue-map.jsonl, campaign.lock.json, review-log.jsonl, STATUS.md. Consequence: the coverage-side lane value for *this* cell (`w1-cu-089-karda`) is adopted from sibling reviewers' recorded read-only inspections (CU-061 census 24/24; CU-021/CU-030 cell reads), not verified cell-by-cell by me; the revise lane/controller should confirm it when applying C-1. The base-commit value was instead verified against the ask, WORK-ORDER-TEMPLATE.md:117-119 and git.
- **The filled W1 work order given to the karda lane** is not in the repo — "lane id/date pinned verbatim by the ask" rests on sibling-lane testimony (LIMITATIONS:34, .pascard LIMITATIONS:80) plus the observed wave-wide pattern; not independently provable, and immaterial to the C-1/C-2 rulings (the rule text binds the header regardless of who supplied the token).
- **"The lane ran no syntax check"** (LIMITATIONS:62) — negative claim about another session; unverifiable; consistent with VERIFICATION.md's controller attribution.
- **Corrected bytes** — C-1/C-2 are future work for a fresh revise lane; I ran no gate on hypothetical corrected content (both edits keep line 1 = `/`, so the logged diagnostic remains representative, but the controller must re-run and re-stamp per A11).
- **Semantic/execution behavior** — the campaign route is syntax-only at the base commit; no UPLC, cost or on-chain behavior was exercised (none exists to exercise: no entry).
- **The unit's other four language artifacts** — outside this ask; only `.pascard:48-52` was read to test a SOURCE.md claim. Sibling-language posture comparison (O-4) uses SOURCE.md/LIMITATIONS.md content, not independent audits of those artifacts.
- **Corpus manifest rows CC-0083…CC-0088/CC-0090** (the other contract ids sharing file CF-0001805) — not inspected; only CC-0089's row.
- No `dune build`/`make` was run (forbidden); no test suite executed; no corpus code executed.

## 11. Corrections for the fresh revise lane (round 1 of ≤2, plan L-5)

Exactly two single-token comment edits; nothing else changes:

1. **artifact:10** — `/ date: 2026-09-22` → `/ date: 2026-09-23` (plan A1 translation date; evidence §5 C-2).
2. **artifact:11** — `/ lane: w1-cc-0089-karda` → `/ lane: w1-cu-089-karda` (KRD-19(2) unit-based form matching coverage.jsonl; confirm the exact coverage-row value for this cell before stamping — evidence §5 C-1, reliance note).

Body (lines 14-81), header fields :1-9 and :12 remain as-is — they passed.
After the edit: controller re-runs `_build/install/default/bin/karda check`
(expect exit 1, same line-1 diagnostic), re-stamps coverage.jsonl (new sha256,
verdict, review id — A11), and the artifact is recordable as
**accepted-pending-route** (a6_confirmed true, §7), re-verifying at the W1
integration gate.
