WORKTREE ONLY: /Users/angerman/Projects/zw3rk/cabol
NEVER: find /, leave worktree
MAX TOOLS: 12 then STOP
No push. No Co-authored-by.

READ: src/kernel/interval.mli, src/kernel/bounds.mli, test/kernel/test_kernel.ml

TASK: Add OUnit edge tests for Interval (open ends, never, before/after boundary) and Bounds (len=0, len=max, len=max+1, negative len).
WRITE only test/kernel/test_kernel.ml
Run make test-kernel until green. Commit. Stop.
