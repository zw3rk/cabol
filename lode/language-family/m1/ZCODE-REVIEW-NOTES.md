# ZCode Review Notes — M1 backend API

**Date:** 2026-08-05  
**Scope:** `compile.mli`, `backend_input.mli`, `compile.ml` (top + BE-E010/invariant), `MERGE-READINESS.md`.  
**Agent:** zcode/glm-5.2 (content); file landed by orchestrator (headless Write needed approval client).

## Strengths

1. **Clean effect boundary.** `compile_from_cps` is pure — no pluc, costing, evaluation, or filesystem. Safe for LSP/batch embed; M2 frontends can treat it as a pure function.

2. **BE-006 invariant enforced.** `artifacts = None` iff Error severity; never partial. Defensive `outcome_ok` path aligns with the contract.

3. **Field strategy (ADR-039).** `No_fields` + hard `BE-E010` keeps new FEs from shipping surface AST field selects into the backend; `Cabol_fields` keeps CABOL honest.

## Risks / gaps for M2 consumers

1. **Process-global counters** — concurrent/re-entrant compiles can collide on name supply.
2. **`source_map_locs` lifecycle** — empty tables when `None` is silent; snapshot-before-call is docstring-only.
3. **Contract still provisional** — only CABOL paths exercise it; expect additive churn before PasCard locks **stable**.

## Merge verdict (minimum M1)

**Yes — merge.** (Done: `d9b51a21` on `audit/2026-06-17-findings`.)
