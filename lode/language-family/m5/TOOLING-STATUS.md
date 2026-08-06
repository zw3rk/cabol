# M5 tooling status (minimum bar)

**Updated:** 2026-08-06  

| Item | Status |
|------|--------|
| Per-language CLI | **PasCard:** `dune exec -- pascard` / `make pascard` (compile/parse/check/version) |
| Shared diagnostic envelope | Backend `Diagnostic` used by FEs |
| CIP-57 / CIP-171 | CABOL paths exist in monorepo; PasCard product artifacts remain **uncosted / not deployment-ready** unless cost envelope recorded |
| Cost labeling rule | Product-track examples without `evaluate_costs` Ok → document `uncosted` (this file + example README) |
| Corpus/equivalence | `make test-frontends`; Class A backend≡legacy on `always_accept` |
| LSP | Not required for this residual bar |

## Uncosted / not deployment-ready

All PasCard `examples/pascard/*` outputs are **uncosted** until a pinned ledger era + cost-model hash evaluation is wired. Do not claim mainnet readiness.
