# WORK ORDER — CardaLog CLOG-0…2 residual (GLM pane D)

**Dispatch identity:** the launcher-validated `CABOL_FE_ROOT`,
`CABOL_FE_TASK`, `CABOL_FE_BRANCH`, and `CABOL_FE_BASE` environment values.
**ACL write only:** `src/cardalog/` `test/cardalog/` `examples/cardalog/` (create if needed)  
**Do not touch:** other FE packages, kernel/backend

## Goal slice (pick ≥1)

1. **CLOG-0/1:** thin surface or IR-facing API for facts/rules + modes; host `explain_goal` / `check_mode` tests.
2. **CLOG-2:** strengthen recovery-vault / policy compile path; ensure UPLC artifacts + tests; witness recheck story if missing.
3. **Hard:** no unbounded Prolog-in-UPLC; finite RelCore only.

## Acceptance

- `make test-cardalog` green; report count.
- At least one compiled policy/vault path remains green.
- Tests use shipped RelCore/Facts/compile entry points.
- No `Co-authored-by` trailers.

## Non-goals

Full Prolog; recursive unbounded rules in UPLC; other FEs.
