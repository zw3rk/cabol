WORKTREE ONLY: /Users/angerman/Projects/zw3rk/cabol-m2
NEVER: find /, leave worktree
MAX TOOLS: 10 then STOP
No push. No Co-authored-by.

READ ONLY:
- src/backend/compile.mli
- src/backend/backend_input.mli
- src/backend/cps_builder.mli
- lode/language-family/m1/BACKEND-CONTRACT.md (first 80 lines)

WRITE: lode/language-family/m2/FE-HOWTO-compile_from_cps.md

A practical guide for a new frontend author (PasCard-shaped):
1. Inputs you must produce (CPS, field_strategy=No_fields, metadata)
2. How to use Cps_builder (no TSelect)
3. Calling compile_from_cps and reading artifacts/diagnostics
4. What NOT to do (pluc inside, Cabol_fields, mutating globals)
5. Minimal pseudocode sketch

Commit the doc. Stop.
