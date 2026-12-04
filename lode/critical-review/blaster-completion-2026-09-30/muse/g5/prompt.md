# Muse Gate 5 — generator-identity delta review and repin

You are an independent reviewer. You did not author this work. **Read-only:
no edits, no builds, no Lean/Lake/Nix runs** (cheap grep/sed/python3 -c ok;
you may NOT run the generator).

## Candidate

- This worktree's HEAD. Subject: plan `lode/BLASTER_NEXT.md` B4 (renew the
  generated identity baseline) — the campaign's Wave E.
- Evidence pack: `lode/critical-review/blaster-completion-2026-09-30/identity-review/`
  — `ANALYSIS.md` (method + census + causal account + repin proposal) and
  24 per-fixture `.diff` reports (baseline `011c428e5` trees vs candidate
  HEAD trees).
- Baseline verification: at `011c428e5` the OLD identity script confirmed
  24/24 committed expected hashes match byte-for-byte (controller-run in an
  isolated checkout; the reconstruction precondition of the plan is met).
- Candidate trees were generated at HEAD via the same generation command
  (`cabol compile -O 3 … --blaster`) with `--keep`.

## Decide (B4 law: "Reject unexplained changes, especially in Spec,
Prepared, Theorems, manifest metadata, tool pins, and proof targets";
repin only after review; identity green = reviewed semantics, not
mechanical repin)

1. Is the census complete and the file-class coverage right (no added/
   removed files; Prepared/Optimize/Diagnostics/lakefile/toolchain/manifest
   build-targets UNCHANGED — verify in the diffs)?
2. Is each causal claim sound?
   - Spec.lean deltas = only the WO-D2b Option-totalling prelude (G3 lane).
   - ctf-08 Theorems/Obligations deltas = only the census-scoped
     validated-precondition hypotheses.
   - Artifact deltas = the reviewed September defect-remediation compiler
     fixes (binder renumbering + legitimized structure; check a couple of
     .uplc hunks yourself against the claim).
   - manifest/README deltas = follow-on digest embedding only (verify no
     build-target/tool-pin changes in manifest.json hunks).
3. Spot-check at least three fixtures' diffs for anything OUTSIDE the
   classified classes (an unexplained hunk = REVISE with the exact hunk).
4. Is the repin proposal (regenerate sha256 via --emit; identity gate twice
   from clean generation, identical results) the right acceptance, and is
   anything missing (e.g., should the twice-run be required to also match
   the candidate trees retained here)?

## Output format

End with exactly `VERDICT: ACCEPT | REVISE | REJECT`; before it,
prioritized findings (P1/P2/P3 + exact edit), commands run, frozen-syntax +
claims-vs-evidence statements. ACCEPT only if every delta is explained and
the acceptance procedure is sound.
