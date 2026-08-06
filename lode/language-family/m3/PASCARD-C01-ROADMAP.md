# PasCard → C01 roadmap (from live hand IR)

**Date:** 2026-08-06  
**Baseline:** host AST with Accept/Reject/If/Seq/Require/RequireLovelaceLeq/
RequireValueLeq + Eq/Lt/Le expr host-fold; Cps_builder; compile_from_cps.

## Next five testable steps

| # | Step | Test | Status |
|---|------|------|--------|
| 1 | **Host Spending view fixture** — attach `Spending.make` metadata to program (not yet in CPS) | unit: purpose Spending stamped on Backend_input | ✅ shipped |
| 2 | **Expr: Eq/Lt on Int** — lower to prim or host-fold when both constant | `Require (Eq (Int 1)(Int 1), …)` compiles | ✅ shipped (host-fold + Le) |
| 3 | **Multi-asset RequireValueLeq** — use `Value.singleton` + `leq` at lower time | need A≤have A fixture | ✅ shipped |
| 4 | **Param binding** — body may refer to param `ctx` as opaque var (still no TSelect) | lower shape has param in program.params | ✅ shipped (`Var`/`Let`, `param_ctx_mentioned_ast`) |
| 5 | **Minimal surface syntax** (optional) — line-oriented accept/reject/if for one file | golden small `.pascard` → UPLC | ✅ shipped (`Parse.of_string`/`of_file`, fixtures under `test/pascard/fixtures/`) |

## Explicitly later

- Full Plutus Data ScriptContext decode
- Real field access (must stay No_fields / pre-lowered prims)
- Parser for dossier PasCard surface
- Equal product work on A/C/D

## Operating mode

Controller + pane B (`zcode-pascard-tui.sh`); keep A/C/D smoke-only until steps 1–3 green in daily use.
