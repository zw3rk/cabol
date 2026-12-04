# WORK ORDER — Karda KARD residual / library lane (GLM pane C)

**Dispatch identity:** the launcher-validated `CABOL_FE_ROOT`,
`CABOL_FE_TASK`, `CABOL_FE_BRANCH`, and `CABOL_FE_BASE` environment values.
**ACL write only:** `src/karda/` `test/karda/` `examples/karda/` `lode/language-family/karda/`  
**Do not touch:** other FE packages, kernel/backend redesign

## Context

KARD-2 is **narrowed** to library-exit (cost miss). Do **not** claim full costed ArrayCore UPLC bulk kernels unless you measure and pass.

## Goal slice (pick ≥1)

1. **Library embedding spike:** document + minimal working path for Karda host tables/array_core used from PasCard-facing tests **or** a Karda host example that compiles a **scalar** residual decision (not bulk fold) with green tests.
2. **KARD-0/1 polish:** formatter/pretty or surface thin layer if missing; host map/filter/reduce tests expanded.
3. Refresh `KARD-2-LIBRARY-EXIT.md` only if evidence changes.

## Acceptance

- `make test-karda` green; report count.
- Honest library-exit remains if costs still miss.
- No `Co-authored-by` trailers.

## Non-goals

Unbounded ArrayCore on-chain; claiming KARD-2 full CPS MVP without cost evidence.
