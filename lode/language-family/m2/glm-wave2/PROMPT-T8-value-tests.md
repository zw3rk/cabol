WORKTREE ONLY: /Users/angerman/Projects/zw3rk/cabol-m2
NEVER: find /, leave worktree, Blaster/Midnight/goldens
MAX TOOLS: 12 then STOP
No push. No Co-authored-by.

READ: lode/language-family/m2/VALUE-TEST-MATRIX.md, src/kernel/value.mli, test/kernel/test_kernel.ml (Value section only)

TASK: Append OUnit tests implementing matrix rows 1–7 that are NOT already covered. Use Kernel.Value / Types. If fold/to_list missing, only add tests that work with current API.
WRITE only: test/kernel/test_kernel.ml
Run: make test-kernel — fix until green.
Commit if green. Stop.
