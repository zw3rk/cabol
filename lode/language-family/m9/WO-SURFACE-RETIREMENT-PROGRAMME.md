# WORK ORDER — Surface retirement programme (controller)

**Role:** controller (`…/cabol`)
**Policy:** [`../SURFACE-RETIREMENT-POLICY.md`](../SURFACE-RETIREMENT-POLICY.md)
**Approved:** 2026-08-27 (product owner)

## Goal

Coordinate complete retirement of legacy language surfaces across four FEs. After
close, each frontend exposes **one** product grammar and CLI default per policy.

## Controller tasks

1. Land lane WOs in worktrees; review; merge in order AdaBasic → PasCard →
   CardaLog → Karda (adjust if a lane blocks family ports).
2. Update `LANGUAGE-READINESS.md`, `FAMILY-CONTRACT-COVERAGE.md`, and example
   READMEs to describe only the new surfaces.
3. Refresh `test/family/cell_evidence.json` / `cell_review.json` after ports
   migrate (expect L0 until ox-alpha or successor re-review).
4. Remove defer language from `FULL-COMPLETION-STATUS.md` Approval ledger for
   D-P/D-A/D-C/D-K (done when policy file landed).
5. Do **not** implement FE grammar removal in controller cwd.

## Gates (programme close)

- All four `make test-{pascard,adabasic,cardalog,karda}` green.
- `make test-family-contract-coverage-audit` green on migrated sources.
- `make examples-{pascard,adabasic,cardalog,karda}` green with **no** legacy
  route skips.
- No public CLI documents retired surfaces except `*/legacy/README.md`.
- Retired parser modules deleted or unreachable from installed binaries.

## Dispatch

```bash
bash lode/language-family/m3/scripts/setup-fe-worktrees.sh
# One GLM lane per m9/WO-SURFACE-RETIREMENT-{PASCARD,ADABASIC,CARDALOG,KARDA}.md
```
