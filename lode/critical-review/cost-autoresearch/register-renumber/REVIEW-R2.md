verdict: ACCEPT
reviewer: gpt-6.1-sol (codex CLI)

Independent review, round 2 (NARROW), 2026-10-15. Reviewer assigned by the
user on 2026-10-13. Implementer: muse, the fallback after grok's credits ran
out. Branch: `family/register-renumber`. Scope: exactly
`git diff 40bed772b..4a11a0545` (`HEAD`), comprising `74d08609a`,
`f27835183`, `054037d1c`, and `4a11a0545`. The worktree was clean at entry.
This review checks only round-1 revision items 1–5; accepted points remain
accepted.

## Findings

No remaining findings in the requested scope. All five revision items pass.
No further changes are required.

1. **F1 keeper citations restored.** The residual MA report now cites ABA-25
   for the absent-asset quantity/bound law. The residual MK report now cites
   KRD-21 for spending own-reference resolution.
2. **F2 historical assertions restored.** All five old-register numbering
   checks retain their original literal numbers.
3. **F3 current citations corrected.** The typed redeemer-read sentence cites
   PAS-33, and the canonical-route arithmetic sentence cites KRD-42.
4. **Both attribution guards are correct and narrow for this lane.**
   `subject_lanes` removes round-qualified tags before both subject-lane
   extraction and the subject check on commit-identity evidence. Ordinary
   gap-closure lane tokens still count. The historical guard requires a
   `lane review` blame subject and a numbering-status assertion immediately
   around the cited id. It preserves the five literal checks without
   suppressing the live proposal boundary cases. Fresh old/fixed CLI runs
   on the same base history differ in exactly the seven requested decisions,
   all `WRITE` → `UNDECIDABLE`. There is no new write or other changed
   decision, evidence record, or output substitution.
5. **Focused gate and idempotence pass.** `make test-register-numbers` passes
   all 34 tests and finds no duplicate primary numbers in any of the five
   registers. The fixed tool's second apply rewrites zero occurrences and
   leaves all 103 copied files byte-identical.

## What I checked

### Items 1–3: all nine lines, including unchanged surrounding bytes

For each file below, I compared `40bed772b` with HEAD and required the
**entire file** to equal the old file with only the specified id replaced
on the specified line. All nine comparisons pass. The complete reviewed
diff contains these nine document files and the two tool/test files only.

| Item | File:line | Only replacement |
| --- | --- | --- |
| F1 | `lode/language-family/residual-closure-2026-10-05/lanes/MA-REPORT.md:308` | ABA-47 → ABA-25 |
| F1 | `lode/language-family/residual-closure-2026-10-05/lanes/MK-REPORT.md:261` | KRD-42 → KRD-21 |
| F2 | `lode/critical-review/gap-closure-w2/sc/REVIEW.md:47` | CBL-54 → CBL-31 |
| F2 | `lode/critical-review/gap-closure-w2/ma/REVIEW.md:173` | ABA-47 → ABA-25 |
| F2 | `lode/critical-review/gap-closure-w2/da/REVIEW.md:135` | ABA-45 → ABA-25 |
| F2 | `lode/critical-review/gap-closure-w2/mc/REVIEW.md:170` | CBL-53 → CBL-31 |
| F2 | `lode/critical-review/gap-closure-w2/ta/REVIEW.md:154` | ABA-46 → ABA-25 |
| F3 | `lode/language-family/corpus-translation-2026-09-17/sections/pascard.md:752` | PAS-22 → PAS-33 |
| F3 | `lode/language-family/corpus-translation-2026-09-17/sections/karda.md:827` | KRD-21 → KRD-42 |

### Item 4: independent replay and authentic regressions

I read the complete tool/test diff and the implementer report at
`/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/muse/renumber-fix2/report.md`.
The fresh checks below are reviewer evidence, independent of that report.

I reused round 1's `reproduce.py`, adding optional output-directory and
tool-path environment variables solely to preserve the original evidence.
It creates a separate probe repository containing the same 103 relevant
files from `965e9d0d7`, with read-only access to the original git objects
and real blame history. I ran it once with the tool read from `40bed772b`
and once with the fixed HEAD tool. Both used `PYTHONHASHSEED=0` so set-order
noise could not masquerade as an evidence change.

| Applying run | Found | Rewritten | Undecidable | Kept |
| --- | ---: | ---: | ---: | ---: |
| Old tool | 401 | 129 | 230 | 42 |
| Fixed tool | 401 | 122 | 237 | 42 |

I compared all 401 report records, including their evidence. Exactly the
seven F1/F2 file/line records above differ. F1 becomes `no evidence`; F2
becomes `historical numbering check (left alone)`. All other records are
identical. Comparing actual written file bytes also finds exactly the
seven restored id tokens and no other difference between old and fixed
replays. Thus none of the seven wrong writes recurs, and the fix introduces
no new wrong write.

The fixed replay agrees with HEAD in 99 of the 103 files. The four
differences are the two requested F3 hand corrections and the previously
accepted DEBT closure/value_view hand edits. They are outside automatic
attribution changes and do not reopen accepted points.

For every F1/F2 regression I extracted the actual input passed by its test
and verified that it is an exact line/block from `965e9d0d7`. I then used
`git blame --line-porcelain -L N,N 965e9d0d7 -- FILE` to verify the test's
full commit hash and subject. All seven match, including the complete
`residual-closure(R3/MA)` and `residual-closure(R3-MK)` subjects. The new
tests also pin ordinary gap-closure subject extraction, a live continuing-
numbering sentence that still rewrites, and next-free shorthand that still
keeps its keeper. The authentic CLI replay supplies the corpus-level check
in addition to the synthetic-register unit fixtures.

### Item 5: gate, safeguards, and second apply

Commands ran from the review worktree. Using this abbreviation for the
existing probe directory, the relevant invocations were:

```sh
probe_dir=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/renumber-probes

PYTHONDONTWRITEBYTECODE=1 TMPDIR="$probe_dir/r2/tmp" make test-register-numbers

PYTHONDONTWRITEBYTECODE=1 PYTHONHASHSEED=0 \
  REGISTER_RENUMBER_PROBE_DIR="$probe_dir/r2/baseline" \
  REGISTER_RENUMBER_TOOL="$probe_dir/r2/baseline-tool.py" \
  python3 "$probe_dir/reproduce.py"

PYTHONDONTWRITEBYTECODE=1 PYTHONHASHSEED=0 \
  REGISTER_RENUMBER_PROBE_DIR="$probe_dir/r2/fixed" \
  python3 "$probe_dir/reproduce.py"

PYTHONDONTWRITEBYTECODE=1 python3 "$probe_dir/r2/check_round2.py"
```

All commands exited 0. The reproduction script checks the actual CLI:
default dry run exits 0 without changing files; `--apply` without `--yes`
exits 1 without changing files; `--apply --yes` exits 0. The fixed dry-run
and first-apply reports are identical. The fixed second apply exits 0,
reports `TOTAL found=279 rewritten=0 undecidable=236 kept=43`, and passes
SHA-256 equality for all 103 files before/after that second apply. These
post-apply classification counts are separate from the 401-occurrence
fresh applying run.

Evidence remains under `renumber-probes/r2/`: `exact.diff`,
`nine-lines.json`, `regression-authenticity.json`, `decision-diff.json`,
`replay-comparison.json`, `fixed-final-hashes.json`, `check_round2.py`,
and the baseline/fixed CLI stdout, stderr, and summaries. Round-1 output
files were preserved.

No dune, lake, build, compiler/evaluator run, corpus sweep, or broader
qualification was performed. No compiler/runtime conformance claim is
inferred from this citation/tool review. Only this dossier and probe files
were written. No implementation changes, commits, or pushes.
