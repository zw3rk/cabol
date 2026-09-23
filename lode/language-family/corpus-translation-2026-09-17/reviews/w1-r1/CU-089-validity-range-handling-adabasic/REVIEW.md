# REVIEW — CU-089-validity-range-handling × adabasic

**VERDICT: REVISE** — one blocking class-5 finding (F-1, header `purpose:` token), exact
correction below. All six classes otherwise pass: fidelity, surface legality, idiomaticity,
honesty, license/provenance data, and parse evidence are clean, and **a6_confirmed = true**
(every locked-surface form is authority-sanctioned; the pre-lock route failure was reproduced
by this review and is logged in VERIFICATION.md). The corrections are header-comment-only;
after they are applied and verified, the artifact is recordable as `accepted-pending-route`
without re-litigating A3/A6, provided lines 74–89 (all code) stay byte-identical.

- unit_id: CU-089-validity-range-handling
- language: adabasic
- artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-089-validity-range-handling/CU-089-validity-range-handling.abas`
- artifact sha256 (verified this review with `shasum -a 256`): `a348251ca85a56d041e540fdfe437682ee80ee85cbfe68eb9d86713ce1de6b74` — matches the ask's expected value and coverage.jsonl's `artifact_sha256`
- corpus row: CC-0089 (Validity-range handling), category Validity interval, license MIT
- review round: W1 review round 1 (campaign plan T-14/T-21); `review-log.jsonl` carries no CU-089 row (grep this review — first round for every CU-089 cell)

## Reviewer identity

Model qwen3.8-max (`qwen-alibaba-model-studio-intl`), fresh context, reasoning xhigh; date
2026-09-22; campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified this
review: `git cat-file -t` → commit; `git merge-base --is-ancestor <base> HEAD` → ancestor;
commit date 2026-09-18 20:58 +0900). Repo HEAD at review time `6697c680e` (W1 authoring,
2026-09-23 13:03 +0900), branch `integration/corpus-idiomatic-translation-20260917`; no
branch switch, no writes outside this dossier. Reviewer is not the author (authoring lane
`w1-cc-0089-adabasic` per artifact line 11 / `w1-cu-089-adabasic` per coverage.jsonl).
The translator's self-report is not in the repo and was not requested or reconstructed;
SOURCE.md and LIMITATIONS.md were treated as controller-assembled claims and audited
against reality, credited as nothing (bias control, plan §9).

**Ledger disclosure:** the ask forbids *touching* (writing) the campaign ledgers and this
review wrote none. Unlike the CU-086 sibling dossier (whose ask barred ledger reads), this
review performed read-only greps of `units.jsonl`, `catalogue-map.jsonl`, `coverage.jsonl`,
`review-log.jsonl` and read `corpus-idiomatic/cardano-2026-08-29/STATUS.md`, used solely for
provenance cross-checks (row/license/sha/lane/round state). No self-report content exists in
those rows; bias control is unaffected. Everything cited from them is quoted with its source.

## Per-class scores

### 1. Fidelity (blocking) — PASS, no findings

Source read in full this review (76 lines, `validity-range-normalization.ak`; sha256
`6d8e3379285513c8d4458ea43538ecbe2d316755b70fcb9ae084bc56ca2cc5a9` re-verified against the
ask's expected value and the corpus ledgers). It is a pure Aiken library module: module doc
(:1–9), two `use` imports (:11–12), `pub type NormalizedTimeRange` with five variants
(:16–22), `pub fn normalize_time_range` destructuring the raw `Interval`/`IntervalBound`
pair and dispatching over `(lower_bound_type, upper_bound_type)` (:25–60: Always :41,
FromNegInf :42–43, ClosedRange + the `lower >= upper → InvalidRange` re-check :44–55,
ToPosInf :56–57, catch-all `_ -> InvalidRange` :58), and two private helpers
`resolve_lower` (:62–68: inclusive → `t`, exclusive → `t + 1`) and `resolve_upper`
(:70–76: inclusive → `t`, exclusive → `t - 1`). No validator, no datum, no redeemer, no
script purpose anywhere in the file. Every policy-bearing element is traced:

| Source element | Source line | Artifact / record trace |
|---|---|---|
| Module rationale (redundant inclusivity, meaningless ranges) | ak:1–9 | abas:14–25 |
| `NormalizedTimeRange`, 5 variants | ak:16–22 | recorded gap: abas:16–17, 53–55; LIMITATIONS adabasic :10 (in-file `TYPE` unsanctioned — ABA-20 table "In-file type declarations … Pre-lock only … Gap") |
| `normalize_time_range` function abstraction | ak:25–60 | recorded gap: abas:53–55; LIMITATIONS :11 (`FUNCTION` — ABA-20 table "Functions … Gap") |
| Raw interval destructuring (`bound_type`, `is_inclusive`) | ak:28–39 | recorded gap: abas:49–53 (full validity interval "named-but-unspelled"; ABA-20 table "Full validity interval access … Gap until spelled"; authority text confirmed this review: "The full validity interval remains available as a separate context member" — named, no spelling fixed) |
| Always arm | ak:41 | recorded: abas:45–48, 51; LIMITATIONS :12, :14 |
| FromNegInf arm | ak:42–43 | recorded: abas:45–46, 51; LIMITATIONS :12, :14 |
| ClosedRange arm + `lower >= upper` InvalidRange re-check | ak:44–55 (if :50) | recorded: abas:50–53; LIMITATIONS :12 |
| ToPosInf arm | ak:56–57 | recorded: abas:51; LIMITATIONS :12 |
| Catch-all `_ -> InvalidRange` (PositiveInfinity-lower / malformed) | ak:58 | recorded AND reflected: abas:40–42 — LD-A3 rejects an infinite or malformed lower bound at evaluation, so that input class fails in the artifact as it fails (→ InvalidRange) in the source: faithful on the class |
| `resolve_lower` (closed `t` → `t`, open `t` → `t+1`) | ak:62–68 | **expressed**: `DIM EffectiveLower AS PosixTime = Ctx.ValidityStart` (abas:82) — the authority's `ValidityStart` reading rule is verbatim identical ("closed `t` becomes `t`, and open `t` becomes `t + 1` millisecond", Phase 8 HTML, grepped this review); abas:36–39; LIMITATIONS :11 |
| `resolve_upper` (open `t` → `t-1`) | ak:70–76 | recorded gap: abas:50–52; LIMITATIONS :11–12 |
| Aiken `use` imports (library plumbing) | ak:11–12 | covered by abas:31–33 (no USES declared, rationale) and LIMITATIONS :15; siblings record them explicitly as plumbing — non-policy, no finding |

No silent simplification: every untranslated element has a LIMITATIONS entry with accurate
line citations (each citation spot-checked against the source this review — :16–22, :25–60,
:41, :42–43, :47–54, :50–54, :56–57, :58, :62–68, :70–76 all exact).

Purpose never swapped (A9): the source states no purpose to preserve; the SPENDING vehicle
is disclosed as a vehicle (abas:27–33: "the SPENDING validator below is the artifact vehicle
for the pattern — not a purpose swap; the source states no purpose to preserve") — the ask's
"judge the recording, not the gap" case, and the recording is honest and complete. (The
header `purpose:` *token* spelling is a separate class-5 issue — F-1.)

Posture (ABA-22): rung (a) taken first — the one expressible semantic (`resolve_lower` via
the checked `ValidityStart` view) is spelled as the DIM probe — then rung (b) fail-closed for
the inexpressible upper-bound policy, with the ABA-22(b) justification verbatim in
substance (abas:56–59: accepting after the probe "would authorize ranges the source itself
calls invalid"). Reject-all is a permitted posture when the whole policy is inexpressible
(ABA-22; CU-017 DO precedent read this review — its accepted shape is probe/`DIM` +
`REJECT` ladder). The required net-acceptance-relation sentence is present (LIMITATIONS :16
and abas:67–72): accepts no spends; never weaker. Single `REJECT` message: accurate — the
body has no `SELECT CASE`/`IF` branch points on which per-leg messages could hang
(LIMITATIONS :13); matches the accepted CU-084/CU-086-style single-REJECT shape for
whole-policy inexpressibility.

### 2. Surface legality (blocking) — PASS, no findings

Judged by sanction, not by route acceptance, per the ask. Authorities checked this review:
locked fixture `test/family/locked_fc01/family_vesting_claim.abas` (sha256 re-verified:
`964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9`, matching the style
guide's pin; file read in full) and the Phase 8 authority HTML (LD-A3/LD-A4 texts extracted
by tag-stripping grep this review). Construct-by-construct:

- Apostrophe-only comment blocks (abas:1–12, 14–72, 79–81, 84–86): LD-A3 — "AdaBasic
  comments start with apostrophe or REM; the CABOL `*>` marker is rejected" (style guide
  ABA-02/18). Machine-checked this review: no tabs, no `REM`, no `*>`, no `//`, no trailing
  whitespace, ASCII, LF, ends `END CONTRACT\n` (grep/`file`/`xxd` outputs in checks list).
- `CONTRACT FamilyValidityRange` … `END CONTRACT` (abas:74, 89): ABA-01 fixed linear
  skeleton CONTRACT → TARGET → USES* → validators → END CONTRACT; one contract per file;
  no wrapper boilerplate. Name shape `Family<Unit><Phrase>` PascalCase per ABA-17
  (fixture's `FamilyVestingClaim`).
- `TARGET PlutusV3` (abas:75): fixture :2 verbatim; ABA-03 locked spelling (the pre-lock
  dotted `Cardano.PlutusV3` is the DON'T). This sanctioned line is exactly what the pre-lock
  route rejects (§6) — A6 evidence, not a defect.
- **No `USES` line** — sanctioned: ABA-01 marks `USES`* optional (zero or more); the source
  has no datum, and importing a stand-in module would violate ABA-03's DON'T ("importing a
  module no schema provides") and A7 (no pseudo-imports). Ruling on lane uncertainty #2:
  **zero USES is correct here**; the accepted CU-084 artifact (same repo, library source)
  has the identical omission, and the W1 sibling CU-086 (read this review) likewise.
- `VALIDATOR Normalize` + `    SPENDING CONTEXT Ctx` (abas:77–78): fixture :5–6; LD-A3 —
  "SPENDING CONTEXT Ctx binds the one raw ScriptContext argument and requires ScriptInfo
  constructor 1"; ABA-04 ✓; PascalCase action name per ABA-17 ✓; purpose fixed by the
  context line, not the name ✓. No pre-lock boundary forms (`WITH …`, `CONTEXT … AS
  SCRIPTCONTEXT`) anywhere (ABA-19 ✓ — one surface throughout).
- `    DIM EffectiveLower AS PosixTime = Ctx.ValidityStart` (abas:82) — **sanctioned;
  ruling on lane uncertainty #1**: (i) LD-A3 via ABA-07: "`DIM … AS … = …` is the general
  typed-local form" — not datum-restricted; (ii) `Ctx.ValidityStart` is a sanctioned
  projection (ABA-08 DO list; fixture :11 uses it inside a REQUIRE; authority: "declared
  members of the PlutusV3 context interface. They are not identifier conventions");
  (iii) `PosixTime` is the authority-declared type of that member (Phase 8 HTML, grepped:
  "ValidityStart returns the finite effective lower bound as arbitrary-precision PosixTime";
  ABA-08: "`Ctx.ValidityStart` (type `PosixTime`)") — a target-interface type, not a
  USES-module type, so no import is owed; (iv) an unreferenced-after-binding probe `DIM`
  has accepted precedent: CU-017 `.abas:35` `DIM EscrowState AS EscrowDatum = Ctx.Datum`
  (accepted pilot r2) is never referenced in its `SELECT CASE` body — it is a decode probe,
  exactly the role here. LD-A3 semantics support the probe reading: initialization happens
  at the statement ("rejects Nothing or malformed data at that statement before policy
  execution" for the datum case; "Evaluating it rejects an infinite or malformed lower
  bound" for ValidityStart).
- `    REJECT "validity-range normalization cannot be verified"` (abas:87): ABA-06 quoted-
  message form; LD-A4 supplemental example `REJECT "refund is unavailable"` located in the
  Phase 8 HTML this review (grep count 1). No numeric code, no `REQUIRE … ELSE` sketch
  form. ABA-05 ✓: the only path terminates explicitly; no fall-off, no empty body.
- A7 ✓: no host-language code, no embedded UPLC, no pseudo-imports, no fabricated datum/
  identity/hash literal. Aiken identifiers (`NormalizedTimeRange`, `normalize_time_range`,
  `resolve_lower`, `resolve_upper`, variant names) appear only as prose inside apostrophe
  comments — the ABA-20 traceability idiom, sanctioned in accepted artifacts (CU-084/
  CU-017/CU-086 all do this).
- ABA-21 not triggered: no time-fence REQUIRE (`>`/`>=`) is written; the source is not a
  vodka/opshin helper. The DIM probe carries no strictness choice.
- ABA-16/FAM-2 ✓: no identity literal of any kind.

### 3. Idiomaticity (quality) — PASS, no findings

Reads like the locked fixture and the accepted library-row house shape (CU-084 →
CU-086 → this artifact: owed-policy prose → capability-gap prose → posture rationale →
terminal REJECT). Naming per ABA-17 (`FamilyValidityRange`, `Normalize`, `Ctx`,
`EffectiveLower` PascalCase typed local, UPPERCASE keywords); layout per ABA-18
(apostrophe comments, four-space body indent — verified at abas:78/82/87, one statement
per line, no packing, no line numbers/GOTO). Rationale comments per ABA-10's spirit: the
REJECT is explained, not bare. The long disclosure block (abas:14–72) matches the
library-row precedent (CU-086 :14–21, CU-084 :14–40+). No class-3 rewrite suggestions.

### 4. Honesty (blocking) — PASS, no findings

Every testable claim audited; none credited as proof:

- SOURCE.md adabasic section (:19–21): artifact path/sha ✓ (verified); "Source has NO
  script purpose: it is a pure Aiken library module … confirmed by W1-selection.md:65,108"
  ✓ — both lines read this review: :65 is the CU-089 row ("77-line pure interval datatype +
  normalizer"; `wc -l` gives 76 — the selection doc's off-by-one is controller prose, not
  artifact data), :108 "CU-089 is a pure library module, not a spend validator". "Header
  purpose: is filled 'none (…)'" — accurate as a description of the bytes (the spelling
  itself is F-1). "Provenance verified by lane: yes" — independently re-verified here.
- LIMITATIONS.md adabasic section (:9–17): each entry matches the artifact bytes and the
  authorities — no purpose swapped ✓ (abas:27–33); datatype/FUNCTION/upper-half gaps ✓
  (§1 table, §2 sanction checks); fail-closed single REJECT, no branch points ✓ (body is
  DIM + REJECT only); NegInf-lower forced deviation ✓ (source :41–43 valid classes;
  authority rejects infinite lower bounds at evaluation); no USES/datum, stand-in rejected
  as fabrication ✓; net acceptance relation stated ✓ (:16, ABA-22 requirement); "Parse
  route not run (forbidden for this lane)" ✓ — consistent with campaign lane law
  (WORK-ORDER-TEMPLATE.md, lanes do not run builds) and with VERIFICATION.md being
  controller-run. No fake verification data anywhere: the logged diagnostic is byte-
  identical to my independent reproduction (§6).
- Artifact comment claims line-checked against source and authority: "resolve_lower … is
  exactly the locked Ctx.ValidityStart reading rule" ✓ (verbatim match, §1); the
  PositiveInfinity/malformed-lower → InvalidRange fidelity claim (:40–42) ✓ (source :58
  catch-all covers (PosInf, *) pairs; LD-A3 rejects the same class); the NegInf-lower
  tightening disclosure (:45–48, 69–72) ✓; ":47-54 re-performs [the check] even though
  Cardano phase one already does" ✓ (source comment :47–49 says exactly that).
- Nit (no action, do NOT fold into the revise): abas:67–69 "strictly stronger (accepts
  strictly fewer transactions) than any validator embedding the source helper" — the subset
  claim is universally true; "strictly" fails only in the degenerate case of a hypothetical
  embedding validator that also accepts nothing. The honest core ("accepts no spends at
  all") is exactly true.
- No overstated fidelity or equivalence claim exists in the artifact, SOURCE.md, or
  LIMITATIONS.md; deviations are labeled deviations.

### 5. License/provenance (blocking) — ONE FINDING (F-1); rest PASS

Header block (abas:1–12) carries every field the ask requires: row id `corpus-row: CC-0089`
✓ (matches units.jsonl/catalogue-map.jsonl `contract_id`), repo ✓, pin ✓ (full 40-hex;
local snapshot dir `dab059406035` matches the prefix), path ✓ (the actual file location,
read this review), source sha256 ✓ (matches my `shasum` and the ledger rows), license MIT
✓ — verified against the pinned snapshot's own `LICENSE` this review ("MIT License /
Copyright (c) 2024 Anastasia Labs"); no GPL/AGPL concern (A8 ✓); base commit ✓ (matches
the campaign pin); date ✓ (`2026-09-22` — see F-3); lane ✓ (present — format is F-2);
unit-id ✓. `reviewer: queued` (abas:12) is **correct**: first review round (no CU-089 row
in review-log.jsonl), and per ABA-24(1) lanes write `queued`; only the controller fills it
after ACCEPT. SOURCE.md carries the same set (row/repo/pin/path/sha/license/base/date;
lane lives in coverage.jsonl and the header — collectively complete per the ask).

**F-1 (blocking, class 5/A9) — the `purpose:` token records the source's purpose instead of
the artifact's own entry purpose.** abas:8 reads
`' purpose: none (pure library module; no validator or script purpose in source)`.
The convention in force at W1 authoring is pinned: T-17 adjudication **S-3, adopted by the
controller** (STATUS.md:39–40: "T-17 adjudications adopted: header `purpose:` records the
artifact's own entry purpose (S-3)"; pilot-t17 REVIEW.md:396–401: "header `purpose:`
records the artifact's own on-chain entry purpose; the corpus-row purpose stays visible via
SOURCE.md per-language entries … or a companion header token"), and it was adopted BEFORE W1
authoring (style-guide v1.1 commit `e7d9a30f7` 2026-09-23 09:12 precedes the W1 authoring
commit `6697c680e` 13:03 — git log this review). Plan A9: "purpose is stated in the
header"; ABA-02's header exemplar: `' Purpose: SPENDING`. This artifact's own entry purpose
is SPENDING (abas:78; its own comment :29–30: "the SPENDING validator below is the
artifact vehicle"). Evidence the canonical value is `spending`:
- Census this review of all 34 campaign `.abas` artifacts: 33 record the entry purpose
  (`spending` / `minting` / `spending/minting`); CU-089 is the sole `none`.
- **CU-086** — same repo, same pin, same wave, the same library-module-not-validator
  situation — records `' purpose: spending` and discloses the library subject in comments;
  its W1-r1 sibling review ACCEPTED that spelling.
- **CU-084** (accepted pilot r1; library source per its own header comment) records
  `' purpose: spending` for its spending-side rendering. S-3's named outlier was CU-084's
  *cardalog* cell (`purpose: minting+spending`, read this review) — grandfathered pre-pin
  ("rule-pinning suffices, no cell fix"); CU-201's `minting` token is likewise pre-pin r1.
  CU-089 is post-pin and gets no grandfather.
- The corpus manifest row itself (read this review, `manifest/contracts.jsonl` CC-0089)
  records `"Script purpose": "Spending"` — so `spending` is consistent with the row
  classification too, while `none` matches neither the row nor the entry.
- The lanes themselves flagged the spelling as unpinned: pascard LIMITATIONS uncertainty
  #1 ("no precedent spelling among accepted artifacts … a senior reviewer may prefer a
  different canonical value"), cabol uncertainty #3 ("first library-row purpose spelling …
  controller may want a canonical form"), karda ("controller reconciles the unit").

**Exact correction (revise lane):** replace abas:8 in place with

```basic
' purpose: spending (source: pure library module, no script purpose)
```

— or the minimal `' purpose: spending` (the source's purposelessness stays disclosed at
abas:27–33, in LIMITATIONS :9, and in SOURCE.md, satisfying S-3's "stays visible" clause);
a separate companion line (e.g. `' source-purpose: none (pure library module)`) is also
S-3-conformant. **Controller companion:** SOURCE.md's adabasic entry ("Header purpose: is
filled 'none (…)'") must be updated to match the corrected token when the correction lands;
the other four CU-089 cells carry the same `none`-style tokens (grepped this review) and
their reviewers/controller should apply the same S-3 ruling for unit consistency
(ABA-23 "controller reconciles per unit").

**F-2 (non-blocking observation; controller reconciliation) — lane id format.** abas:11
reads `' lane: w1-cc-0089-adabasic`; ABA-24(2) prescribes unit-based ids "matching
coverage.jsonl" and retires CC-row-based header ids (S-9). coverage.jsonl's CU-089 adabasic
row records `"lane": "w1-cu-089-adabasic"` (read this review). The defect is systematic and
controller-provided, not lane-chosen: all W1 siblings surveyed (CU-001/CU-021/CU-086/CU-208
`.abas`) carry `w1-cc-NNNN-adabasic` while every W1 coverage row carries `w1-cu-NNN-lang`;
the pascard sibling testifies the id came verbatim from its work order; STATUS.md:54–55
already docks a one-time lane-id reconciliation "at the wave integration gate"; and the
CU-086 W1-r1 sibling review ruled the identical issue a non-blocking controller item (its
F1). Ruling: **not an artifact defect for verdict purposes** — but this review supplies the
verified registry value, so either (a) the revise lane applies abas:11 →
`' lane: w1-cu-089-adabasic` together with F-1 (zero extra cost, since the file is being
touched anyway), or (b) the controller batch-reconciles all W1 headers at the integration
gate and records that decision against this finding. Do not spend a revise round on F-2
alone.

Lowercase key spellings (`unit-id:`, `base-commit:`, `date:`, `lane:`) vs ABA-02's
illustrative Title-Case list: not a finding — ABA-02 states the keys are "campaign metadata
convention … not language syntax"; the spelling is uniform across all 34 campaign artifacts
and accepted pilot artifacts carry it (CU-005/CU-017/CU-084/CU-112 headers read this
review); the CU-086 sibling review ruled the same way.

### 6. Parse evidence (blocking) — PASS; A6 confirmed

VERIFICATION.md (adabasic section :9–14) records: command `dune exec adabasic -- parse
<artifact>` (executed via `_build/install/default/bin/adabasic`), exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic
`examples/corpus-idiomatic/cardano-2026-08-29/CU-089-validity-range-handling/CU-089-validity-range-handling.abas:75:1: [ABAS-E2101] TARGET requires a dotted target name`;
file header carries the date (2026-09-23, W1 authoring gate) and the surface-baseline pin
`2c2700dcc…` (A5 ✓). coverage.jsonl's row agrees on exit/state/diagnostic/sha.

Reproduced this review, from `/Users/angerman/Projects/zw3rk/cabol`, exactly as the ask
names it:

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-089-validity-range-handling/CU-089-validity-range-handling.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-089-validity-range-handling/CU-089-validity-range-handling.abas:75:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

Byte-identical to the logged diagnostic; abas:75 is `TARGET PlutusV3` — the locked spelling
(fixture :2). Corroboration run this review: the locked fixture itself fails the same route
with the same diagnostic class —
`_build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas`
→ `family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires a dotted target name`,
exit 1 — proving the rejection stems from the route's pre-lock state, not the artifact.

Binary freshness (no build run, per the ask; nothing stale to record under the ask's
missing/stale-executable rule): `find src/adabasic -name '*.ml*' -newer
_build/default/src/adabasic/adabasic_main.exe` → empty; last `src/adabasic` commit
`a9e0cadcfd` 2026-09-13, exe mtime Sep 14 08:45, base pin 2026-09-18, and
`git log 2c2700dcc..HEAD -- src/adabasic` → empty (no change between pin and HEAD). The
only src files newer than the exe are `src/parser/parse.ml` and `src/parser/syntax_helper.ml`
(library `cabol.parser`, the CABOL frontend) — not in adabasic's dependency chain
(`src/adabasic/dune`: `cabol.backend cabol.cps cabol.common cabol.kernel`; the sole
`cabol.parser` stanza in that graph is the standalone `test_cps` executable,
`src/cps/dune:27–30`), and the parse path uses adabasic's own `Syntax_parser`
(`adabasic_main.ml:290`).

**A6 determination: a6_confirmed = true.** (a) Every locked-surface form the artifact uses
is sanctioned by the locked fixture / Phase 8 authority / style guide (§2, verified against
the authorities themselves, not merely cited); (b) the parse failure is reproduced by this
review and logged in VERIFICATION.md, and it stems from the sanctioned `TARGET PlutusV3`
spelling that the pre-lock route rejects in favor of the ABA-03-DON'T dotted form — never a
reason to weaken the artifact (rubric §5). After the F-1 header correction (and F-2 if
option (a) is taken), the artifact is recordable as `accepted-pending-route`; the
corrections are in-place line edits at abas:8 (and :11), so `TARGET` remains at 75:1 and
the re-run gate must reproduce the identical diagnostic — any different diagnostic means the
revise touched code and A3/A6 must return to review.

## Findings

- **F-1 (class 5, blocking → REVISE):** header `purpose:` token records the source's
  purpose (`none (…)`, abas:8) instead of the artifact's own entry purpose required by the
  adopted S-3 adjudication / plan A9 / ABA-02 exemplar; census 33/34 siblings and the
  same-repo same-wave CU-086 library precedent record `spending`. Exact correction in §5.
- **F-2 (class 5, non-blocking; controller reconciliation):** lane id `w1-cc-0089-adabasic`
  (abas:11) vs ABA-24(2) unit-based form and coverage.jsonl's `w1-cu-089-adabasic`;
  wave-wide systematic, work-order-provided; fold into the F-1 revise pass or batch at the
  integration gate (STATUS.md:54–55 mechanism; CU-086-r1 F1 precedent). Evidence in §5.
- **F-3 (observation, no action):** header `date: 2026-09-22` vs SOURCE.md "Translation
  date: 2026-09-23" / coverage.jsonl date 2026-09-23 — the uniform work-date vs
  assembly-date split across all 34 artifacts (W1 authoring commit landed 2026-09-23;
  sibling pascard LIMITATIONS testifies the date came verbatim from the lane ask). Same
  ruling as the CU-086 sibling review's F3.
- **F-4 (nit, no action — do not fold into the revise):** "strictly stronger … than any
  validator embedding the source helper" (abas:67–69) — universally true as a subset
  claim; "strictly" has a degenerate counter-case (an embedding validator that accepts
  nothing). Detail in §4.
- **F-5 (unit note for the controller, not an artifact defect):** cross-language posture
  split inside CU-089 — this cell is fail-closed reject-all (ABA-22(b)-compliant on this
  surface) while the cardalog sibling records a residual fail-open (accepted empty-interval
  class) and defers to controller reconciliation per CLG-18 (its LIMITATIONS :44, :50, read
  as unit context only). ABA-23's consistency clause is controller-reconciled; the adabasic
  posture is the correct rung for this surface (accepting after a lower-bound-only probe
  would authorize ranges the source's own re-check condemns).
- **Rulings requested by the lane (LIMITATIONS :19), all resolved in the artifact's favor:**
  (1) `DIM … AS PosixTime = Ctx.ValidityStart` is sanctioned — keep (§2); (2) zero `USES`
  lines is sanctioned and correct — keep (§2); (3) keep the DIM probe: it is the ABA-22
  rung-(a) expressible subset and the only A2-traceable source semantic; dropping it would
  leave the file a bare reject-all with no source content expressed at all; (4) sibling
  files untouched — out of scope of this per-artifact review (noted).

## Checks run (this session, from /Users/angerman/Projects/zw3rk/cabol unless noted)

1. `git rev-parse HEAD` / `git branch --show-current` → `6697c680e…`, `integration/corpus-idiomatic-translation-20260917`; `git cat-file -t 2c2700dcc…` → commit; `git log --oneline -3` on it; `git merge-base --is-ancestor` → IS_ANCESTOR_OF_HEAD; commit dates via `git log -1 --format='%H %ci %s'` for `2c2700dcc` (2026-09-18), `6697c680e` (2026-09-23 13:03 +0900), `e7d9a30f7` (2026-09-23 09:12 +0900).
2. `shasum -a 256` on the artifact → `a348251c…6b74` (matches ask + coverage.jsonl); on the pinned corpus source `.ak` → `6d8e3379…c5a9` (matches ask/SOURCE.md/units.jsonl); on the locked fixture → `964b9604…49d9` (matches the style guide's pin).
3. Full reads: corpus source `.ak` (76 lines), artifact `.abas` (89 lines), unit SOURCE.md / LIMITATIONS.md / VERIFICATION.md, REVIEW-RUBRIC.md, `sections/adabasic.md` (ABA-01…ABA-24 incl. v1.1), locked fixture, plan §8 A1–A12 + §9.
4. **Parse gate (the ask's exact command):** `_build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-089-validity-range-handling/CU-089-validity-range-handling.abas` → exit 1, diagnostic byte-identical to VERIFICATION.md:14.
5. Fixture corroboration: `_build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas` → exit 1, same `[ABAS-E2101]` diagnostic at fixture :2:1.
6. Binary-freshness chain (no build): `find src/adabasic -name '*.ml*' -newer <exe>` → empty; `find src -name '*.ml' -newer <exe>` → only `src/parser/{parse.ml,syntax_helper.ml}`; `git log -1 -- src/adabasic` (a9e0cad, 2026-09-13); `git log 2c2700dcc..HEAD -- src/adabasic` → empty; `src/adabasic/dune` and `src/cps/dune` dependency stanzas read; `adabasic_main.ml:283–290` parse path read.
7. Phase 8 authority (`PHASE8-DESIGN-ACTIONS.html`, tag-stripped extraction): LD-A3 full text (SPENDING CONTEXT binding; DIM typed-local semantics; `Ctx.Signers`/`Ctx.ValidityStart` declared members; PosixTime effective-lower-bound rule; infinite/malformed rejection; full validity interval as separate unnamed-spelling member), FAM-1/FAM-2 texts, locked AdaBasic exemplar, `REJECT "refund is unavailable"` (grep count 1).
8. Corpus verifications (READ ONLY, nothing executed): snapshot `LICENSE` → "MIT License / Copyright (c) 2024 Anastasia Labs"; `manifest/contracts.jsonl` CC-0089 row (title/category/`"Script purpose": "Spending"`/Resource type "Design-pattern reference"); `wc -l` source → 76.
9. Campaign records (read-only greps, disclosure above): units.jsonl + catalogue-map.jsonl CC-0089 rows (repo/pin/path/sha/license MIT/wave W0-candidate — all match header+SOURCE.md); coverage.jsonl CU-089 rows ×5 (artifact sha, lane `w1-cu-089-adabasic`, exit 1, state, diagnostic, review "queued (W1 round 1)"); review-log.jsonl CU-089 → no rows; STATUS.md read in full (S-3 adoption :39–40; lane-id reconciliation dock :54–55).
10. `waves/W1-selection.md` :60–70 + :105–112 and `grep -n CU-089` → lines 65/86/108 verify SOURCE.md's citation.
11. Precedent reads: CU-017 `.abas` (accepted reject-all ladder + unreferenced probe DIM), CU-086 `.abas` (W1 sibling, library source, `purpose: spending`, zero USES), CU-084 `.abas` + `.clog` header (accepted library-row `spending`; S-3's cardalog outlier `minting+spending`), CU-201 `.abas` (pre-pin `minting` token), CU-005/CU-112 headers; purpose-token census over all 34 `.abas` artifacts; sibling-language CU-089 purpose tokens; W1 lane-id survey (CU-001/CU-021/CU-086/CU-208 headers vs coverage rows).
12. pilot-t17 REVIEW.md: S-3 (:396–401), §7 unit one-liners (CU-084 purpose-token split :366), §8 S-items; CU-086 W1-r1 sibling REVIEW.md + SHA256SUMS (house format, F1/F3 rulings).
13. Artifact hygiene: `file` → ASCII text; trailing-whitespace grep → none; tab/`REM`/`*>`/`//` grep → none; `awk length>80` → only abas:6 (81 chars, the 64-hex sha line; no column limit in the style guide — same trivial note as CU-086 F4); `xxd` tail → `END CONTRACT\n`.
14. Drift check: `git log --oneline --follow -- <artifact>` → single commit `6697c680e`; `git status --porcelain <unit dir>` → clean.
15. No writes outside this dossier; no `dune build`/`make`; no corpus code executed; no ledger modified; no branch switch.

## Not checked (explicitly)

- No build was run (forbidden); the prebuilt binary was used with the freshness chain in check 6. The route therefore also never reached type-checking of `DIM … AS PosixTime` — its sanction is authority-based (§2), which is exactly the A6 regime; runtime rejection semantics of the probe (LD-A3 infinite-bound failure) are cited from the authority, not executed.
- Upstream GitHub fetch of repo/commit not performed (no network); the pin is verified against the corpus snapshot, the ask's record, the ledgers, and the file hash.
- Sibling-language CU-089 artifacts (cabol/cardalog/karda/pascard) were not audited — out of scope for this per-artifact review; their headers/LIMITATIONS were read only as unit context for F-1/F-5, and no claim of theirs is credited as proof for this verdict.
- The W1 authoring work orders are not in the repo; the "work-order-provided lane id/date" attributions rest on the sibling LIMITATIONS testimonies + the WORK-ORDER-TEMPLATE's `<LANE-ID>` fill-in slot + the wave-wide uniformity I surveyed — flagged as inference, not document.
- Whether the controller will reconcile F-2 per-artifact or at the wave gate (their decision; both recorded in §5).
- Translator self-report: not in the repo, not requested, not reconstructed (bias control).
- Manifest "77-line" vs `wc -l` 76: controller prose off-by-one noted in §4; no artifact claim depends on it.
