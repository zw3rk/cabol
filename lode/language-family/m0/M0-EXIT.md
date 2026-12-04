# M0 exit report — language-family baseline

**Date:** 2026-08-05  
**Branch:** `audit/2026-06-17-findings`  
**Tag:** `family-baseline-0` → `ab8c8527` (local annotated; not pushed)  
**Programme plan:** [`../PROGRAMME-PLAN.md`](../PROGRAMME-PLAN.md)

## Decision: M0 closed with known fails inventoried

M0 is **complete enough to start M1 planning/work** under honest FAIL accounting. It is **not** a claim that `make test` is fully green.

## Deliverables checklist

| Item | Status | Artefact |
|------|--------|----------|
| M0.1 Integration base selected | Done | [`M0.1-integration-base.md`](./M0.1-integration-base.md) |
| M0.2 Baseline tests | Done (partial green) | [`M0.2-test-report.md`](./M0.2-test-report.md), [`logs/`](./logs/) |
| M0.3 Artefact inventory | Done | [`M0.3-artefact-inventory.md`](./M0.3-artefact-inventory.md), [`artefacts/SHA256SUMS`](./artefacts/SHA256SUMS) (413 files) |
| M0.4 Policies | Done | [`M0.4-policies.md`](./M0.4-policies.md) |
| Tag `family-baseline-0` | Done on commit of this pack | see `git show family-baseline-0` |
| Second-env repro | **Partial** | Repro steps documented below; not executed on a second machine in this session |

## Integration base

- Line: Cardano **`audit/2026-06-17-findings`** (not `master`)
- `master` remains lagging (`b7a243a9`)
- Midnight worktrees remain isolated — do not mix dirty worktrees
- No git remotes configured in this clone

## Baseline results (clean tree summary)

| Target | Result |
|--------|--------|
| `make build` | PASS (only when untracked `src/tools_dump` is absent) |
| `make test` | FAIL — 3 Blaster theorem unit failures / 473 |
| `make compile-examples` | FAIL — 84/85; Midnight example only |
| `make test-opt-differential` | PASS |
| `make test-pluc-parse` | PASS (pluc 0.2.0) |
| `make test-o3-correctness` | FAIL — 415 pass / 13 fail / 258 skip |
| `make test-golden-sourcemaps` | FAIL — 18 pass / 68 fail |

## Blockers to clear before claiming “green baseline”

1. Remove or fix untracked `src/tools_dump` (breaks build if reintroduced)
2. Triage 3 Blaster OUnit failures (`test_blaster_theorem.ml`)
3. Decide whether Midnight example belongs in `compile-examples` gate for Cardano family CI
4. Sourcemap golden refresh only with explicit review (do not silent-update)
5. Optional: second machine `nix develop` + report

## Second-environment repro recipe

```bash
git clone <repo> cabol-m0-repro   # when remote exists
cd cabol-m0-repro
git checkout family-baseline-0
# ensure no src/tools_dump WIP
direnv allow   # or nix develop
make build
make test
make compile-examples
make test-opt-differential
make test-pluc-parse   # if pluc available; else record SKIP
```

## M1 may start when

- This M0 pack is committed and tagged
- Engineers treat FAIL inventory as live debt, not ignored
- Backend extraction PRs do not require Midnight or Blaster green as blockers

## Explicit non-assumptions

- No Midnight reuse for new frontends
- No Blaster genericization on critical path
- Product track remains CABOL + PasCard through M4
