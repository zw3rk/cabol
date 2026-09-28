# W3 round-2 L-5 escalation follow-up — focused confirmation

**Verdict: ACCEPT**

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-050-projected-nft-whirlpool/CU-050-projected-nft-whirlpool.cabol`
- sha256 (current bytes): `f4b0932d31c8fe6b5e5b3a31f8c9a5a30bbb305703cb72c973ec6f6b2de6e9a3`
- Reviewer identity: GLM-5.3, `account:zai-individual-coding-plan/GLM-5.3`, fresh context,
  reasoning max, 2026-09-28. Focused confirmation per the fourth review-provider
  substitution (CLAUDE.md "Fourth review-provider substitution — 2026-09-28").
- Scope: sole confirmation of the controller's mechanical fix for the round-2 reviewer's
  single blocking finding — 15 banner comment lines (146–153, 180–183, 190–192) had the
  full-line comment indicator `*` at column 8 instead of column 7. Nothing else was
  re-reviewed.

## Evidence 1 — column sweep (all full-line comment indicators at column 7)

Command (run 2026-09-28, repo root):

```
awk 'NR<=199 { s=$0; n=match(s, /[^ ]/); if (n>0 && substr(s,n,1)=="*") { col=n; ok=(col==7)?"OK":"BAD"; print NR": star-col="col" "ok } }' \
  examples/corpus-idiomatic/cardano-2026-08-29/CU-050-projected-nft-whirlpool/CU-050-projected-nft-whirlpool.cabol
```

Result: 195 full-line comment rows in lines 1–199 (the identification/banner area;
line 200 is `ENVIRONMENT DIVISION.`), every one `star-col=7 OK`, **0 BAD**. Column 7 is
six leading spaces; recounted as the ask requires (`first-nonspace-col=7`,
`leading-spaces=6`).

Boundary spot-check of the named lines (146, 153, 180, 183, 190, 192):

```
line 146: first-nonspace-col=7 char=* leading-spaces=6
line 153: first-nonspace-col=7 char=* leading-spaces=6
line 180: first-nonspace-col=7 char=* leading-spaces=6
line 183: first-nonspace-col=7 char=* leading-spaces=6
line 190: first-nonspace-col=7 char=* leading-spaces=6
line 192: first-nonspace-col=7 char=* leading-spaces=6
```

All 15 named lines (146–153, 180–183, 190–192) now carry `*` at column 7. The only
non-comment rows inside 1–199 are lines 13–16, the IDENTIFICATION DIVISION header block
itself (`IDENTIFICATION DIVISION.` / `CONTRACT-ID. CU-050-WHIRLPOOL.` /
`AUTHOR. "W3-CU-0050-CABOL".` / `DATE-WRITTEN. "2026-09-27".`) — byte-identical to
HEAD~1 (see Evidence 2; no differing line falls in 1–145).

## Evidence 2 — git diff HEAD~1..HEAD is exactly the 15 single-space deletions

`git diff HEAD~1..HEAD -- <artifact> --stat`: 1 file changed, 15 insertions(+),
15 deletions(-). Hunks at `@@ -143,14 +143,14 @@` and `@@ -177,19 +177,19 @@`; by hunk
arithmetic the changed old lines are exactly 146–153, 180–183, 190–192.

Byte-rigorous per-line classification against `git show HEAD~1:<artifact>`:

```
awk 'NR==FNR { old[FNR]=$0; next } { if ($0 != old[FNR]) { changed++;
  if (substr(old[FNR],1,1)==" " && substr(old[FNR],2) == $0) t="one-leading-space-removed";
  else t="OTHER-DIFF"; print "line " FNR ": " t } }
  END { print "old-lines="oldn" new-lines="FNR" changed="changed+0 }' \
  <(git show HEAD~1:examples/.../CU-050-projected-nft-whirlpool.cabol) \
  examples/.../CU-050-projected-nft-whirlpool.cabol
```

Result: exactly 15 differing lines — 146–153, 180–183, 190–192 — each classified
`one-leading-space-removed` (old line == `" " + new line`), **zero OTHER-DIFF**;
old-lines=597, new-lines=597. Byte count 30678 (HEAD~1) → 30663 (HEAD) = exactly
15 bytes removed. `git status --porcelain -- <artifact>` is empty (worktree matches
HEAD). No other change of any kind.

## Evidence 3 — parse gate re-run (A6 evidence, not a defect)

Command: `_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-050-projected-nft-whirlpool/CU-050-projected-nft-whirlpool.cabol`

- Exit: **1** (`PARSE_EXIT=1`), i.e. nonzero as expected.
- Diagnostic: `...cabol:273:36: Syntax error` on
  `01 SCRIPT-CONTEXT       USAGE DATA TAG 0.` — `Error: Unknown keyword '0'` — a
  located syntax error on a locked-surface form (the `USAGE DATA TAG` declarative
  surface), matching the coverage row's `parse_diag` (`...cabol:273:36:`),
  `parse_exit: 1`, `parse_state: parse-rejected-route-prelock`. This is A6 evidence
  that the artifact exercises the pre-lock route; it is not a defect.

## Evidence 4 — nothing else moved

- Line count: 597 at HEAD~1 and 597 now (Evidence 2).
- Header tokens: IDENTIFICATION DIVISION block (lines 13–16) byte-identical to the
  round-2-reviewed bytes at HEAD~1 — the per-line comparison shows zero differing
  lines outside 146–153/180–183/190–192.
- sha256 of current bytes `f4b0932d31c8fe6b5e5b3a31f8c9a5a30bbb305703cb72c973ec6f6b2de6e9a3`
  matches `artifact_sha256` in the `CU-050-projected-nft-whirlpool` × cabol row
  (lane `w3-cu-0050-cabol`, line 321) of
  `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`.

## Verdict rationale

All four checks pass, each executed during this confirmation. The controller's fix is
exactly the r2 prescription — one leading space removed on exactly the 15 named lines —
and the artifact is otherwise byte-identical to the round-2-reviewed bytes. ACCEPT.
