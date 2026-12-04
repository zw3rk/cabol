# M1 merge readiness — `family/m1-backend-extract`

**Date:** 2026-08-05  
**Tip:** `625cab2f`  
**Merge into:** `audit/2026-06-17-findings` (current tip may be ahead of M1 base `a069f265`)  
**Decision:** **READY TO MERGE** (local), with residual debt listed — not full plan-M1 exit, but **minimum bar met**.

## Verification (re-run on tip)

| Check | Result |
|-------|--------|
| `make build` | PASS |
| `make test-backend` | **13/13 OK** |
| Class A: `always_accept` backend ≡ `CABOL_LEGACY_COMPILE=1` | PASS |
| Class A: `examples/aiken/hello_world` same | PASS |
| Full `make test` / golden sourcemaps / o3 | **Not required for M1 land** (M0 known fails) |

## Scope of change

- **+~2.8k / −~310** across 32 files
- New package `cabol.backend` (`src/backend/`)
- Migrated: CLI `compile_command`, `batch_compile`, LSP `compile_to_uplc`
- Docs under `lode/language-family/m1/`
- Rollback: `CABOL_LEGACY_COMPILE=1` on CLI compile only

## Risks (accepted for land)

| Risk | Severity | Mitigation |
|------|----------|------------|
| Global name counters still process-global | Med | Documented; sequential compile OK |
| `run` / `blueprint` / `cip171` still old glue | Low | Out of pure-compile path; follow-up |
| BE-009 evaluator is MV (C00 only) | Low | `BE-009-CONF.md` honest; not semantic gate yet |
| Contract **provisional** not stable | Low | Needs PasCard smoke later |
| Main branch advanced 3 commits past M1 base | Low | Clean merge-tree expected; verify post-merge |

## Explicit non-blockers

- Blaster OUnit fails, sourcemap goldens, o3-correctness, Midnight example
- Full Plutus conformance (BE-009-CONF)

## Merge recipe (local)

```bash
cd /Users/angerman/Projects/zw3rk/cabol   # audit worktree
git merge family/m1-backend-extract -m "merge(family): M1 compile_from_cps backend (minimum bar)"
make build && make test-backend
# smoke
dune exec cabol -- compile test/contracts/always_accept.cabol -o /tmp/post_merge.uplc
```

Do **not** push without explicit permission.

## Post-merge next (M2)

See `lode/language-family/m2/M2-ORCHESTRATION.md` (Grok orchestrates; zcode for tight slices).
