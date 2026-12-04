WORKTREE ONLY: /Users/angerman/Projects/zw3rk/cabol
NEVER: find /, leave worktree
MAX TOOLS: 15 then STOP
No push. No Co-authored-by.

TASK (HIGH effort review/design): Process-global name counters block concurrent compile_from_cps.

READ (rg within worktree only):
- src/backend/compile.ml (reset_per_call_state)
- src/cps/transform_utils.mli + transform_utils.ml (var counter)
- src/uplc/uplc_ast.mli (reset_names)
- src/uplc/span_tree_enhanced.mli (reset_span_counter)

WRITE: lode/language-family/m2/glm-wave3/DESIGN-name-supply.md

Include:
1. Current mutation sites (table: module, function, state)
2. Recommended isolation design (minimal change path vs ideal)
3. Step-by-step implementation plan for BE-010-safe per-call supply
4. Test plan (interleaved compiles)
5. Risks

Commit the design doc. Do NOT implement yet. Stop.
