# PasCard drive log — last big push

**Date:** 2026-08-06  
**Track:** Gate 3 / C01 product vertical on CABOL substrate  
**Branch:** `audit/2026-06-17-findings`  
**Verify:** `make test-pascard` · `make check-pascard` · `make examples-pascard` · `make test-pascard-examples`

## Summary of the last big push

Vertical path is live end-to-end from line surface through UPLC:

```
.pascard surface ──► Parse ──► Ast.program ──► Lower.to_cps ──► compile_from_cps ──► UPLC
hand AST fixtures ─────────────► Ast.program ──┘
```

### Residual int-eq prim path (this slice)

**Int-eq prim exists:** CPS `PEq` → UPLC `EqualsInteger` (see `cps_ast.ml` / `codegen_textual.ml`).  
`Cps_builder.prim` + identity-cont idiom is supported.

| Case | Behaviour |
|------|-----------|
| `Eq (Int a, Int b)` / `Eq (Bool, Bool)` both constant | **Host-fold** to `Bool` (unchanged) |
| `Eq (Var x, Int n)` / `Eq (Int n, Var x)` / `Eq (Var, Var)` | **Residual** → `TLetCont k [r] (TVar r) (TPrimApp (PEq, …, k))` under `TIf` |
| Residual `Lt`/`Le` with `Var` | Still **error** (no `PLt`/`PLte` path yet) |

Surface: `require-eq <int|id> <int|id>` (id must be param or `let`-bound).

### Also shipped this slice

| Area | What landed |
|------|-------------|
| **`compile_file`** | `string → compile_outcome` convenience (parse path + compile) |
| **CLI `pascard check`** | Parse+compile; prints `ok:`/`fail:` + diagnostics only (no UPLC emit); exit 0/1 |
| **`make check-pascard`** | `pascard check` over `test/pascard/fixtures/*.pascard` |
| **Fixtures / examples** | `require_eq_var.pascard` (let + residual eq) |

### Previously shipped (product + tooling)

| Area | What landed |
|------|-------------|
| **CLI** | Public `pascard` binary. Subcommands: `compile`, `check`, `parse`, `version`, `help`. |
| **Multi-line surface** | Body is a right-folded `Seq` of require/accept/reject lines. |
| **Purpose** | Optional header `purpose spending\|minting\|…`; stamped on `Backend_input`. |
| **spending_view** | Metadata only (KERN-002a stub); **not** lowered into CPS. |
| **Redeemer** | Host tag header — **metadata only**; not Plutus Data decode. |
| **Let** | Surface `let <id> = <int>` wraps remainder as `Ast.Let`. |
| **Examples** | `examples/pascard/*.pascard`; `make examples-pascard`. |
| **Tests** | **`make test-pascard`** — residual PEq shapes, check exit codes, fixtures. |

### C01 roadmap steps 1–5 (already on trunk)

1. Spending purpose stamp on `Backend_input`  
2. Eq/Lt/Le on Int host-fold **+ residual Eq → PEq**  
3. Multi-asset `RequireValueLeq`  
4. Param binding (`Var` / `Let`, opaque)  
5. Minimal line-oriented surface + fixtures  

### How to run

```bash
make pascard
make test-pascard
make check-pascard             # fixtures via pascard check
make examples-pascard          # all examples/pascard/*.pascard → /tmp/pascard_ex_*.uplc
make test-pascard-examples     # depends on examples-pascard
```

## Next open gaps

### Product / C01 (real next needs)

1. **Residual Lt/Le → PLt/PLte**  
   Same identity-cont pattern as PEq; surface `require-lt` with id operands.

2. **Prim path for on-chain Value / Require**  
   Host-fold only for Value/lovelace today. Need residual prims under `No_fields` so checks are not compile-time folded away when values are dynamic.

3. **ScriptContext decode**  
   Full Plutus Data ScriptContext field access is still FE-deferred. When it lands: **prim loads**, not residual `TSelect` / FE field selects. Keep `No_fields` contract.

4. **Bridge spending_view + redeemer into CPS**  
   Today both are program metadata. Need fixture attach → param/prim bridge → later kernel Data decode. Do not invent FE residual selects.

5. **Typing for residual Eq**  
   Opaque params (e.g. `ctx` as Data) can still form `Eq (Var "ctx", Int n)` → PEq; no host type check yet. Prefer let-bound ints / future typed params.

6. **Dossier PasCard / PasCore grammar**  
   Current surface is a deliberate line-oriented subset, not the full design dossier.

### Explicitly deferred

- Equal product depth on AdaBasic / Karda / CardaLog (smoke-only Gate 4)  
- On-chain cost optimization of PasCard-generated UPLC  
- `@zcode/tui` upstream package fix (see `ZCODE-TUI-DIAGNOSIS.md`)

## Pointers

| Doc | Why |
|-----|-----|
| `CONTINUE.md` | Short M3 handoff |
| `PASCARD-C01-ROADMAP.md` | Steps + post-surface backlog |
| `PASCARD-HAND-AST.md` | Lowering table |
| `glm-wave7/SESSION-DRIVE.md` | Wave 7 IR snapshot (pre-CLI gaps partially closed) |
| `glm-wave7/CLI-CHEATSHEET.md` | Copy-paste CLI |
| `examples/pascard/README.md` | Human examples + `make examples-pascard` |
| `../m2/FE-HOWTO-compile_from_cps.md` | Backend contract for FEs |
