WORKTREE ONLY: /Users/angerman/Projects/zw3rk/cabol
NEVER: find /, leave worktree, Blaster/Midnight/goldens
MAX TOOLS: 12 then STOP
No push. No Co-authored-by.

TASK (MED implement): Add Script_context.purpose_of_string.

READ: src/kernel/script_context.mli, src/kernel/script_context.ml

ADD: val purpose_of_string : string -> purpose option
- Case-insensitive match of purpose_to_string outputs
- Also accept common aliases if documented (e.g. "spend" → Spending) OR only exact purpose_to_string — document choice
- None on unknown; never raise

Tests in test/kernel/test_kernel.ml for roundtrip and unknown.
make test-kernel green. Commit. Stop.
