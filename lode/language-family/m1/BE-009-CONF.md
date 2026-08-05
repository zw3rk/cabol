# BE-009-CONF — reference evaluator conformance (honest status)

**Date:** 2026-08-05  
**Worktree:** `family/m1-backend-extract`  
**Module:** `Cabol_backend.Eval_reference` (`src/backend/eval_reference.ml`)  
**Status:** **skeleton only — C00 / trivial fragment. Full Plutus suite NOT done.**

This artifact is the hard-gate placeholder required by `PROGRAMME-PLAN.md`
(BE-009-CONF). It must not be read as a pass certificate for M3 semantic
exits.

---

## What is implemented (BE-009 MV)

| Capability | Status |
|------------|--------|
| `(program 1.1.0 (con unit ()))` | **pass** — `Success (VConst Unit)` |
| Named / de Bruijn `lam` + `Apply` (simple closures) | **pass** |
| C00 accept via backend: `(lam ctx (con unit ()))` + one dummy arg | **pass** → unit |
| C00 reject: `(lam ctx (error))` + one dummy arg | **pass** → `Failure` |
| Other constants as values (bool/int/bytes/string opaque carry) | present, untested edge cases |
| Step budget (`max_steps = 10_000`) | present (anti-loop guard only) |
| Costing / exunits | **not implemented** (uncosted by design) |
| `Script_context` / ABI argument injection | **not implemented** |
| pluc cross-check | **not implemented** |

API surface:

```ocaml
val run : Uplc_ast.program -> t
val run_applied : Uplc_ast.program -> Uplc_ast.constant list -> t
val evaluate_artifacts : Backend_artifacts.t -> t
```

Outcomes: `Success of value | Failure of string | Unsupported of string`.

---

## Explicit non-coverage (returns `Unsupported` or absent)

| Area | Status |
|------|--------|
| `Force` / `Delay` | Unsupported |
| All `Builtin` (arith, bytes, crypto, BLS, Data, lists, pairs, …) | Unsupported |
| Data construction / pattern forms beyond raw `Constant (Data _)` | not evaluated as ops |
| CEK machine parity with plutus-conformance | **not done** |
| Public Plutus/UPLC conformance suite vectors | **not run** |
| Builtins / Data / ScriptContext edge cases | **not done** |
| Negative conformance cases catalog | **not done** |
| Known-divergence log for C01–C06 semantic classes | **empty by absence** — classes not exercised |
| Cost model / budgeting | out of scope for BE-009 (→ future costing service) |

**Full Plutus suite is NOT done. Do not claim observational e2e gates
(C01–C06, M3 semantic exit) against this evaluator until the table above
is closed and this document is updated to pass.**

---

## Tests (in-tree)

`test/backend/test_backend.ml` (via `make test-backend`):

- `eval: trivial unit program`
- `eval: C00 accept applied → unit`
- `eval: C00 reject applied → Failure`
- `eval: Builtin → Unsupported`

---

## Gate policy (reminder)

- **BE-009 available** (skeleton landed) — satisfied for M1 Phase F.
- **BE-009-CONF pass** (primary oracle = public Plutus suite; empty
  divergence log for every semantic class exercised by C01–C06) —
  **not satisfied**. Block any M3 semantic exit and any FE e2e that
  requires BE-009-CONF until a later revision of this file records a real
  suite run.

---

## Next increments (out of this commit)

1. Force/Delay + saturated builtin subset used by always_accept / C01.
2. Import a pinned slice of `plutus-conformance` vectors; record pass/fail.
3. Optional pluc cross-check when available.
4. `evaluate_reference : Backend_artifacts.t -> Script_context.t list -> t`
   once ABI/`Script_context` types exist.
