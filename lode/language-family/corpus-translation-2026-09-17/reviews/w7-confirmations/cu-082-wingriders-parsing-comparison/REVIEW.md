# W7 L-5 escalation confirmation — CU-082-wingriders-parsing-comparison × pascard (r2 F-1 fix)

- verdict: **ACCEPT** — the controller-applied fix is present exactly as described, complete
  at every named site, and correct against the pinned source and the live gate.
- date: 2026-10-02
- reviewer identity: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — fourth-substitution review provider (CLAUDE.md 2026-09-28 entry);
  campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (the ask's pin,
  matching the coverage row and the artifact header `.pascard:10`); task W7 L-5
  escalation confirmation, W4 CU-130-karda precedent form.
- scope: sole blocking r2 finding F-1 (class 6, dossier
  `reviews/w7-r2/CU-082-wingriders-parsing-comparison-pascard/REVIEW.md`): the unit's
  VERIFICATION.md pascard entry described the superseded r1 draft (exit 1, route-prelock,
  E016) while the revised artifact parses clean. Controller fix applied in commit
  `6d6014306` ("campaign(w7): r2 FINAL 27 ACCEPT / 4 escalated — escalations applied,
  confirmations queued", 2026-10-02), which the commit message names as "CU-082
  VERIFICATION refreshed to parse-clean".
- hard-law compliance: the artifact and all campaign files were read only; the only
  mechanical execution was the named parse gate on the installed binary (no dune build,
  no make); this dossier (REVIEW.md + SHA256SUMS) is my only write.

## Evidence item 1 — the fix is present exactly as described (all named sites)

Fix site 1, `examples/corpus-idiomatic/cardano-2026-08-29/CU-082-wingriders-parsing-comparison/VERIFICATION.md:16-21`
(pascard section), now records:

> `- exit: 0`
> `- mechanical state: parsed-clean (controller re-gate 2026-10-02 post-revise; the r1-era E016 rejection was the designed >=2-constructor surface invariant on the superseded draft, not route prelock)`
> `- diagnostic: name: WingridersParsingComparison`

All three elements the r2 correction prescribed are present (exit 0; parsed-clean with
re-gate date; first diagnostic line `name: WingridersParsingComparison` — the CU-044
record form), plus the required attribution note tying the E016 rejection to the
designed surface invariant on the superseded draft, explicitly "not route prelock".
The r1-era controller gate note (lines 23-26, the comment-position fix) is preserved
verbatim below it, and the other four language sections (cabol/adabasic/karda/cardalog,
lines 9-14, 28-47) are untouched. `git show 6d6014306 -- <VERIFICATION.md>` confirms the
commit changed exactly this one hunk: pre-fix bytes were `exit: 1` /
`mechanical state: parse-rejected-route-prelock (controller re-gate 2026-09-30)` /
`diagnostic: …pascard:138:6: error: [PASC-P5-E016] case ac` — the r2 finding re-derived
from git, not taken on the controller's word.

Fix site 2, coverage row `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl:682`
(pascard row): `parse_state: "parsed-clean"`, `parse_exit: 0`, `diagnostic: "name:
WingridersParsingComparison"`, `artifact_sha256: 0a11356f…ca5c6` — consistent with the
on-disk bytes and my live gate (item 3). Historical precision, from the same
`git show 6d6014306 -- coverage.jsonl`: this row's parse_state/diagnostic were already
`parsed-clean`/`name: …` from the r1 controller re-gate; commit `6d6014306` refreshed
the row's `review` (→ "REVISE (W7 r2 FINAL) — L-5 escalation to controller"),
`reviewer` (→ glm-5.3/w7-r2/…) and `review_date` (→ 2026-10-02). The ask's "refreshed at
the same time" is thus imprecise about history, but the end state it names — the row's
parse state matching the on-disk bytes — holds, which is the check the ask specifies.
The row's `controller_fix` field still describes the r1 comment-position fix, and the
on-disk artifact matches that description (12-key provenance block at
`.pascard:2-13`, prose banner after it, comment terminator at `.pascard:138`) — the r2
fix is record-only and the field remains a true account of the last artifact-byte edit.
`state: "revise-needed"` is correctly NOT self-flipped to accepted — the verdict is this
confirmation's to feed, not the controller's to pre-empt.

## Evidence item 2 — the fix is correct against the pinned source (re-derived)

1. The stale record could not be produced by the current bytes: the artifact
   `…/CU-082-wingriders-parsing-comparison.pascard` has no `case`, no `type`, no `const`
   anywhere in the program — `awk 'NR>=141' <artifact> | grep -cE "case|type
   PoolRedeemer"` → `0`; the body (`.pascard:141-146`) is exactly
   `program WingridersParsingComparison;` / `params Context` / `purpose spending` /
   `begin` / `accept` / `end.` — the bare-accept shell with no redeemer dispatch (the r1
   grammar repair), PAS-17 shell 2 order. Line 138 of the current file is comment prose
   (the net-relation sentence), so the recorded `138:6 … [PASC-P5-E016] case ac` was
   unreachable — exactly the r2 reviewer's finding.
2. The note's attribution is source-true: `src/pascard/surface_resolve.ml:978-983` — a
   `case` dispatch whose single action type declares fewer than two constructors emits
   `PASC-P5-E016` "case action type must declare at least two constructors" (read this
   session). The r1 dossier `reviews/w7-r1/CU-082-…-pascard/REVIEW.md:48-58` records
   that exact rejection (`…pascard:138:6: error: [PASC-P5-E016] case action type must
   declare at least two constructors`) on the superseded single-constructor-enum draft,
   and its line 78 already convicted the "parse-rejected-route-prelock" label as
   misattribution ("route-accepted; only the one-constructor enum trips E016"). So the
   new note's framing — designed ≥2-constructor invariant on the superseded draft, not
   route prelock — is correct against both the surface source and the r1 record.
3. Widened net relation carried where the r2 review verified it: artifact header
   `.pascard:127-138` ("Net acceptance relation vs the source: weaker … Non-Evolve
   (non-Constr-0) redeemers pass here too - no decode gate is carried, widening the
   relation beyond the earlier Evolve-only domain") and mirrored in
   `LIMITATIONS.md:32`. Both re-read this session; unchanged by the fix commit (the fix
   touched neither file — git stat of `6d6014306` lists no CU-082 artifact/LIMITATIONS
   change).

## Evidence item 3 — mechanical gate reproduced live (the check the ask names)

Command run from the repo root, 2026-10-02, installed binary as-is:

```
_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-082-wingriders-parsing-comparison/CU-082-wingriders-parsing-comparison.pascard
```

Observed output:

```
name: WingridersParsingComparison
params: [Context]
body: [accept]
EXIT=0
```

Exit 0, parsed-clean — the cell's record says parsed-clean, so exit 0 is the expected
outcome (the locked-surface nonzero rule is not engaged for this cell), and the first
diagnostic line matches VERIFICATION.md:21 and coverage.jsonl:682 verbatim.

## Evidence item 4 — no new defect introduced

- Artifact untouched by the fix: `shasum -a 256` this session →
  `0a11356ff1f775479067a34e92b022d89de2e0a16e447d249727e465b63ca5c6`, identical to the
  hash the r2 reviewer recorded pre-fix (r2 REVIEW.md line 21) and to coverage.jsonl:682;
  `git show 6d6014306 --stat` lists no CU-082 `.pascard` change. Exactly as the r2
  correction prescribed ("No change to the .pascard artifact itself is required or
  wanted").
- The fix commit's CU-082 footprint is the single VERIFICATION.md hunk plus the coverage
  row's review-metadata refresh (diffs read in full); sibling rows for the unit's other
  four languages (coverage.jsonl:681,683-685, exit-1 locked-surface states) are
  unchanged and remain consistent with their VERIFICATION.md sections — that nonzero
  pattern is A6 accepted-pending-route evidence, not a defect.
- The new note introduces no false claim: every assertion in it was independently
  re-derived (item 2).

## Checks run (all this session)

1. `_build/install/default/bin/pascard parse <artifact>` from repo root → exit 0,
   `name: WingridersParsingComparison` (item 3). No build/make; installed binary used
   as-is.
2. `shasum -a 256` on the `.pascard` artifact → `0a11356f…ca5c6` (matches r2 dossier,
   coverage row, on-disk).
3. Read in full: the artifact `.pascard` (147 lines), `VERIFICATION.md` (48 lines),
   `LIMITATIONS.md` (113 lines), r2 dossier `REVIEW.md`.
4. Read `src/pascard/surface_resolve.ml:960-994` and `:1495-1519` (E016 invariant) and
   the r1 dossier's E016 record (`w7-r1/…-pascard/REVIEW.md:48-58,78`).
5. Read-only git: `git log` on VERIFICATION.md (commits `0851e64b7`, `6d6014306`) and
   coverage.jsonl; `git show 6d6014306` diffs/stat for VERIFICATION.md, coverage.jsonl.
6. Body-purity greps (item 2.1) and coverage-row field-by-field comparison (item 1,
   site 2).

## What I did NOT check

- The other four language cells of CU-082 (separate reviews; their routes not run here —
  their exit-1 records are taken as recorded evidence consistent across
  VERIFICATION.md/coverage, not re-gated).
- The four sibling L-5 escalation fixes in the same commit (CU-043/CU-161/CU-062 cabol)
  — out of this ask's scope.
- Runtime/evaluation behavior (no evaluator for this gate; the prescribed mechanical
  gate is the parse, which I ran).
- The controller's internal re-gate process beyond what the bytes and git show.

## Verdict

**ACCEPT** — fix verified correct and complete. The record now tells the truth the
bytes produce: exit 0, parsed-clean, first diagnostic `name: WingridersParsingComparison`,
with the r1-era E016 rejection correctly attributed to the designed ≥2-constructor
case invariant (`surface_resolve.ml:978-983`) on the superseded draft. No new defect;
artifact bytes unchanged. The cell's pascard record is now internally consistent
(VERIFICATION.md ↔ coverage.jsonl ↔ live gate) and the unit's evidence chain describes
the accepted-shape bytes.
