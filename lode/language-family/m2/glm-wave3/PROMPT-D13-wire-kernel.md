WORKTREE ONLY: /Users/angerman/Projects/zw3rk/cabol
NEVER: find /, leave worktree
MAX TOOLS: 12 then STOP
No push. No Co-authored-by.

TASK (MED): Document + sketch wiring cabol.kernel into backend consumers.

READ: src/backend/backend_input.mli, src/kernel/kernel.mli, FE-HOWTO-compile_from_cps.md

WRITE: lode/language-family/m2/glm-wave3/WIRE-KERNEL-PLAN.md

- Where purpose:string option should become Script_context.purpose
- Where Rejection should replace free-form errors at FE boundary
- Whether backend should depend on cabol.kernel (yes/no + rationale)
- Minimal first PR steps (no full migration)

Commit doc. Stop.
