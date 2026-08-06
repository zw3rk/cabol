WORKTREE ONLY: /Users/angerman/Projects/zw3rk/cabol
NEVER: find /, leave worktree, Blaster/Midnight/goldens
MAX TOOLS: 20 then STOP
No push. No Co-authored-by.

TASK (HIGH effort): Class A batch identity report.

For every `test/contracts/*.cabol` that compiles successfully (skip failures with note), compare:
  dune exec cabol -- compile FILE -o /tmp/be_XXX.uplc
  CABOL_LEGACY_COMPILE=1 dune exec cabol -- compile FILE -o /tmp/le_XXX.uplc
Use cmp -s. Cap at first 25 successful compiles to bound time.

WRITE: lode/language-family/m2/glm-wave3/CLASS-A-BATCH.md
Table: file | be | le | identical | bytes | notes
Summary counts: total tried, both_ok, identical, differ, fail_be, fail_le

Commit the report. Stop.
