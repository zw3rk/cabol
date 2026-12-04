# GLM Wave 7 — PasCard session drive

**Date:** 2026-08-06  
**Track:** PasCard product (Gate 3 / C01) on CABOL substrate  
**Verify:** `make test-pascard` (also covered by `make test-frontends`)

## Completed IR features

Vertical path is live:

```
line surface (.pascard) ──► Parse ──► Ast.program
hand AST fixtures ─────────────────► Ast.program
                                          │
                                          ▼
                                    Lower.to_cps
                                    (Cps_builder only)
                                          │
                                          ▼
                              Compile.compile_from_cps
                              (No_fields, purpose Spending)
                                          │
                                          ▼
                                    UPLC artifacts
```

### Host IR (`src/pascard/ast.ml`)

| Feature | Notes |
|---------|--------|
| `Accept` / `Reject msg` | `THalt unit` / `TError` |
| `If` / `Seq` | Control; `Seq` left = Require\* / Accept / Reject |
| `Require (e, msg)` | Fold condition → `If` / `Reject` |
| `RequireLovelaceLeq` | Host `Value.leq` on lovelace fixtures |
| `RequireValueLeq` | Multi-asset host `Value` (`singleton` + `add` + `leq`) |
| Expr: `Unit` / `Bool` / `Int` / `Var` | Residual `Var` only if bound |
| Expr: `Eq` / `Lt` / `Le` | **Host-fold** constant Int/Bool only |
| `Let (x, e, body)` | Opaque bind; threads into env with params |
| `program { name; params; body }` | Default param name `ctx` |

### Compile surface (`pascard` facade / smoke)

| API | Role |
|-----|------|
| `compile_smoke` | C00 always-accept CPS fixture |
| `compile_program` | Lower host AST → backend |
| `compile_source` | Parse string → `compile_program` |
| `make_input` | Stamps `language_id`, `No_fields`, purpose (default Spending) |
| `default_spending_view` | KERN-002a stub (`is_stub = true`); **not** in CPS |

### C01 roadmap steps 1–5

| # | Step | Status |
|---|------|--------|
| 1 | Spending purpose stamp on `Backend_input` | ✅ |
| 2 | Eq/Lt/(Le) on Int host-fold | ✅ |
| 3 | Multi-asset `RequireValueLeq` | ✅ |
| 4 | Param binding (`Var` / `Let`, opaque) | ✅ |
| 5 | Minimal line-oriented surface + fixtures | ✅ |

Commits of record (approx.): `51b80fec` (step 1), `3060be0a` (2–3),
`753bf18b` (4–5). Hand-off: `lode/language-family/m3/CONTINUE.md`.

### Tests & fixtures

- Suite: `test/pascard/test_pascard.ml` (~40+ cases; CONTINUE notes **44**).
- Golden surface: `test/pascard/fixtures/{accept,reject,require_eq_ok}.pascard`.
- Docs: `PASCARD-HAND-AST.md`, `PASCARD-C01-ROADMAP.md`,
  `examples/pascard/README.md`.

## Open gaps

### Product / C01 (next real needs)

1. **ScriptContext fields via prims, not TSelect**  
   Pre-lower loads; keep `No_fields`. No FE residual selects.
2. **Redeemer host types**  
   Fixture-level redeemer shape; bind as opaque params / host-folded ints.
3. **Link `Spending.view` into the compile story**  
   Today: purpose stamp + stub view helper only. Need fixture attach →
   param/prim bridge → later Data decode (kernel).
4. **`pascard` CLI executable**  
   Library-only; no `dune` public binary yet → no `test_cli.ml`.  
   Interim: `make test-pascard` / `Pascard.compile_source`.
5. **Multi-statement surface**  
   v1 parse allows **one** body line; real validators need `Seq` of
   requires via surface or hand AST only.

### Explicitly deferred

- Full Plutus Data ScriptContext decode in the FE
- Dossier PasCard / PasCore grammar
- Equal product work on AdaBasic / Karda / CardaLog (smoke-only)
- On-chain cost optimization of PasCard-generated UPLC

### Process / tooling

- Controller + pane B preferred; four-FE tmux experimental
- Wave 7 logs (`grammar.log`, `spikes.log`) may be empty/partial — this
  drive doc is the durable IR snapshot for the wave

## Suggested next slice (testable)

| Order | Work | Gate |
|-------|------|------|
| A | Host tests: `Spending.make` fixture fields without CPS | unit |
| B | Optional: flatten view scalars into `params` for one compile fixture | `compile_program` + purpose Spending |
| C | Redeemer host unit/int fixture + `Require` host-fold | unit + lower |
| D | When binary exists: `pascard compile` + `test/pascard/test_cli.ml` | CLI golden |

Do not start A/C/D product depth until B (PasCard) stays boring-green.

## Pointers

| Doc | Why |
|-----|-----|
| `../PASCARD-C01-ROADMAP.md` | Steps 1–5 + **Post surface** |
| `../PASCARD-HAND-AST.md` | Lowering table |
| `../CONTINUE.md` | M3 handoff |
| `../PROTOTYPE-FE-ACL.md` | Write ACL |
| `../../m2/FE-HOWTO-compile_from_cps.md` | Backend contract |
| `examples/pascard/README.md` | How to compile (CLI TBD) |
