verdict: ACCEPT

# C2 lane review — cabol CABOL-PARSE-041 ×10 (residual-closure R1)

Range reviewed: c28eeb4ee044e34706779015c5a73eda0e7ca6da..HEAD — commits
3dacbf5a5 + c53c4b461 on branch family/c2-res01 in worktree
/Users/angerman/Projects/zw3rk/cabol-c2-res01 (every check below ran against
exactly that range in that worktree).

## Findings

1. **minor (accuracy nit in a required provenance note)** — The
   `## R1 C2 provenance` note is near-identical boilerplate in all ten
   VERIFICATION.md files and ends "...depth-5/6 entries re-indented (cols
   17/19) so every level number lexes before column 20". For the seven
   depth-5-only units (CU-063, CU-085, CU-105, CU-118, CU-127, CU-132,
   CU-234) NO indent changed on any line (measured: 0 shifted lines; only
   CU-011:3, CU-094:3, CU-103:10 lines moved — those are the depth-6
   records). The per-row dispositions state this correctly ("indents
   unchanged, all level lexemes already before col 20"
   C2-dispositions.json:14,21,42,49,56,63,70), so only the VERIFICATION
   boilerplate overstates. The note's substantive claim (family re-level,
   tree/names/usages/tags/PICs unchanged, route exit 0) is accurate.
2. **minor (controller action item, disclosed by the lane)** — Dispositions
   for CU-118 / CU-127 / CU-234 carry repo-relative artifact paths while the
   controller ledger rows for exactly those three units carry absolute
   `/Users/angerman/Projects/zw3rk/cabol/...` paths
   (corpus-idiomatic/cardano-2026-08-29/coverage.jsonl; verified 227
   absolute-path rows repo-wide, and abs:true for exactly those three of the
   lane's ten rows). The controller's
   `lode/language-family/residual-closure-2026-10-05/apply-dispositions.py:62,94-97`
   matches artifact keys VERBATIM (`art not in by_artifact` → "unknown
   artifact", exit 2), so the scripted flip will reject those three rows
   until the ledger paths are normalized (ledger is controller-only; the
   lane could not fix it and flagged it as report finding #1 with a correct
   workaround demonstration). Does not affect the terminal states
   themselves — I verified all ten artifacts parse exit 0 in the worktree.

No blocking findings. No forced flip: the rewrites change nothing but
level-number spelling and indentation (evidence below); no compiler,
grammar, checker, or test file was touched (ACL for this lane is
artifact-only, and the diff honors it).

## Law compliance (dimension A)

- Diff file list is exactly the ACL set:
  `git diff --name-only c28eeb4ee..HEAD` → 10 × `<unit>/<unit>.cabol` +
  10 × `<unit>/VERIFICATION.md` under examples/corpus-idiomatic/cardano-2026-08-29/
  (the lane's OWN rows from WO-C2.md:18-27) + lanes/C2-REPORT.md +
  lanes/C2-dispositions.json. Nothing else under examples/ or
  corpus-idiomatic/; no compiler sources; no register files; no test files;
  working tree clean (`git status --porcelain` empty).
- Provenance: every touched unit's VERIFICATION.md carries exactly one
  lane-keyed `## R1 C2 provenance` heading (grep count = 1 for all ten).
- Fixture pins: `shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`
  → e04afa5e…379e3c / 3a8ae2ce…6196 / 964b9604…49d9 / ad279f33…6153 /
  a806be07…2ff5 — byte-identical to the campaign pin record
  (residual-closure-2026-10-05/fixture-pins-stage0.txt) and to the report.
- Locked-fixture routes (run by me, direct invocations): cabol parse 0,
  pascard parse 0, adabasic parse 0, karda check 0, cardalog check 0 —
  all five PASS, matching the QR-wave record. (A first loop attempt of mine
  printed five exit=1s; that was my own zsh no-word-splitting harness bug —
  the exact trap the author honestly disclosed in the report — not route
  behavior; direct per-command invocations are green.)
- Commits: two plain commits, no attribution trailers of any kind
  (full `git log --format=%B` inspected); no upstream configured for
  family/c2-res01 (nothing pushed).

## Terminal states (dimension B) — every disposition verified

All 10 rows `accepted` (C2-dispositions.json). For each I ran the route
myself in the worktree:

```
DUNE_CACHE=enabled direnv exec . dune exec --root . cabol -- parse <artifact>
CU-011 exit=0  CU-063 exit=0  CU-085 exit=0  CU-094 exit=0  CU-103 exit=0
CU-105 exit=0  CU-118 exit=0  CU-127 exit=0  CU-132 exit=0  CU-234 exit=0
```

Baseline refusal reproduced on real base content (git show of
c28eeb4ee:<artifact> into /tmp, same route): exit=1 ×3 sampled
(CU-011/CU-132/CU-234); CU-011 diagnostic is the located refusal
`error: [PARSE-041] …:189:22: Item nesting not representable … (e.g. a 04
group's 05 child maps past its parent)`, matching the class card's
first-error table exactly (all ten line:col pairs 189/181/173/121/256/123/
243/210/302/152 extracted from gap-closure-2026-10-03/residuals-report.html
match C2-REPORT.md:32-41, and the line contents are the cited `05 …` entries).

Semantic-intent preservation (the anti-forced-flip core), verified
mechanically by me, not taken from the report:

- Whole-file purity: normalizing every data-entry line by stripping leading
  whitespace + the two-digit level and diffing old (git show c28eeb4ee:<p>)
  vs new gives ZERO differing lines in all ten files — names, usages, TAGs,
  PICs, OCCURS, OPTIONAL, comments, and the entire PROCEDURE DIVISION are
  untouched.
- Pairwise line audit: exactly 318 changed lines (matches the report's
  count), every old level ∈ {02..06}, remainder of the line byte-identical,
  new indent a prefix of the old indent — 0 violations.
- Tree identity: computing parents by the parser's own rule (nearest
  preceding strictly-smaller level; source ints for integer spellings per
  parser.mly:163-183 qr_int_level_non_01 mapping 2→5,3→10,4→15,5→5,6→10,
  identity for token spellings per lexer.mll:162-191) shows: old
  source-nesting ≠ old mapped-nesting (the PARSE-041 refusal) and old
  source-nesting == new nesting for all ten records, with identical
  entry-name sequences and counts.
- Column law: every level token in the ten artifacts now starts at 1-based
  column ≤ 20 (0-based < 20, lexer.mll:162-170), so 20/25 lex as LEVEL20/
  LEVEL25 (grammar parser.mly:741-742,849-850 — pre-existing surface, no
  compiler edit); zero leftover 02/03/04/06 spellings remain.
- Sanctioned spelling: CBL-33(a) pins one-consistent-family
  (sections/cabol.md:798-801); the canonical identity family continued
  01/05/10/15/20/25 is the parser's own token ladder — the class guidance's
  prescribed fix ("re-express the record with one consistent level family…
  flip to accepted on parse exit 0", WO-C2.md:39-43).

Dispositions ↔ report ↔ diff: 10 rows in the file, 10 artifacts in the
diff, 10 accepted in the report; schema {unit_id, artifact, disposition,
note, provenance} conforms; no "honest residual" bare notes.

## Implementation correctness (dimension C)

No compiler surface shipped — correct for an artifact-only lane (WO ACL:
"none — this lane is artifact re-expression only"). No test file edited, so
no test was weakened or deleted. The 20/25 level spellings the rewrites rely
on are pre-existing grammar/lexer/parser surface (cited above), exercised at
base by test/contracts/nested_fields_test.cabol:27-34 (level 20) and carried
by the ADT through src/parser/hierarchy_builder.ml.

## Test quality + honesty (dimension D)

- Full serialized suite (run by me):
  `DUNE_CACHE=enabled direnv exec . dune test -j 1` → exit 1 (campaign's
  recorded failure set). Failure-signature gate per lane-merge.sh:116-130
  (`^Error: ([^:]+:\d+):` vs base-test-failures.txt):
  `my run: 17 failing signatures; base set: 17; new: 0` — matches the
  report's gate line exactly.
- Route sweep (run by me): `python3 scripts/test/family/route_sweep.py
  --langs cabol` → `sweep: 154 rows HOLD 147 IMPROVE 7 REGRESS 0`;
  re-based /tmp ledger copy (controller file untouched) → `HOLD 144
  IMPROVE 10 REGRESS 0` — both reproduce the report.
- No new surface → no value-level test obligation; the report says so and
  scopes the absence of compile-level evidence honestly (finding #3,
  C2-REPORT.md:187-193) — route = parse per HARNESS.md:21.
- Disclosed limitations verified true: the absolute-path coverage.jsonl rows
  exist and mis-route exactly the three named units' sweeps; the zsh
  word-splitting disclosure is real (I hit the same trap).
- Hidden limitations: none found — everything material in the diff is
  reported; the report's numbers (318 lines, tree identity, sweep counts,
  17/17 signatures, fixture digests) all reproduce under my own runs.

## Checks run (commands + what they showed)

1. `git -C … log --oneline/--format=%B c28eeb4ee..HEAD` — 2 commits, plain
   messages, no trailers.
2. `git diff --stat/--name-only c28eeb4ee..HEAD` — 22 files, exactly the
   ACL set.
3. Route ×10 on rewritten artifacts (command above) — exit 0 ×10.
4. Route ×3 on base copies — exit 1, located PARSE-041 (CU-011 at 189:22).
5. Python purity/tree/column/pairwise audits (described above) — normalized
   diff empty ×10; 318/318 pure renames; trees identical; all level tokens
   ≤ col 20; 0 leftover 02/03/04/06.
6. `shasum -a 256` on the five locked fixtures — equal to
   fixture-pins-stage0.txt and the report.
7. Five locked-fixture routes (direct invocations) — 0/0/0/0/0.
8. `python3 scripts/test/family/route_sweep.py --langs cabol` — IMPROVE 7 /
   REGRESS 0; `--ledger /tmp/c2-coverage-rebased.jsonl` — IMPROVE 10 /
   REGRESS 0.
9. `DUNE_CACHE=enabled direnv exec . dune test -j 1` + signature gate —
   17 sigs / 0 new.
10. `grep '## R1 C2 provenance' …/VERIFICATION.md` ×10 — present exactly
    once per touched unit.
11. Ledger cross-check in the controller repo — the three absolute-path
    rows are honest-residual/flippable and belong to this lane; verbatim
    key match in apply-dispositions.py (finding 2).

reviewer: GLM-5.3 (residual-closure r1 lane review, fresh context)
