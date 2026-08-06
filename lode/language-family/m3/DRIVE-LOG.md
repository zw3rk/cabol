# PasCard drive log — last big push

**Date:** 2026-08-06  
**Track:** Gate 3 / C01 product vertical on CABOL substrate  
**Branch:** `audit/2026-06-17-findings`  
**Verify:** `make test-pascard` · `make examples-pascard` · `make test-pascard-examples`

## Summary of the last big push

Vertical path is live end-to-end from line surface through UPLC:

```
.pascard surface ──► Parse ──► Ast.program ──► Lower.to_cps ──► compile_from_cps ──► UPLC
hand AST fixtures ─────────────► Ast.program ──┘
```

### Shipped in this push (product + tooling)

| Area | What landed |
|------|-------------|
| **CLI** | Public `pascard` binary (`make pascard` / `dune exec -- pascard …` / `make install`). Subcommands: `compile`, `parse`, `version`, `help`. |
| **Multi-line surface** | Body is a right-folded `Seq` of require/accept/reject lines (not one-line-only). |
| **Purpose** | Optional header `purpose spending\|minting\|…`; stamped on `Backend_input` (default Spending at compile when absent). |
| **spending_view** | `with_default_spending_view` / `program_spending_view` — **metadata only** (KERN-002a stub, `is_stub = true`); **not** lowered into CPS. |
| **Redeemer** | Host tag header `redeemer unit\|true\|false\|<int>\|opaque` — **metadata only**; not Plutus Data decode. |
| **Let** | Surface `let <id> = <int>` wraps the remainder of the body as `Ast.Let`; host-fold opaque bind with params. |
| **Examples** | `examples/pascard/*.pascard` human fixtures; `make examples-pascard` compiles each via CLI. |
| **Tests** | **`make test-pascard`** — **73** OUnit cases (smoke, lower shapes, purpose, spending_view attach, multi-require Seq, redeemer parse, let, CLI version, fixtures). |

### C01 roadmap steps 1–5 (already on trunk)

1. Spending purpose stamp on `Backend_input`  
2. Eq/Lt/Le on Int host-fold  
3. Multi-asset `RequireValueLeq`  
4. Param binding (`Var` / `Let`, opaque)  
5. Minimal line-oriented surface + fixtures  

Commits of record (approx.): `b89f0269` (CLI + multi-line + purpose), `ace6ac40` (spending_view + examples), `edc8a853` (redeemer + let), `294a3ec0` (CONTINUE snapshot).

### How to run

```bash
make pascard
make test-pascard
make examples-pascard          # all examples/pascard/*.pascard → /tmp/pascard_ex_*.uplc
make test-pascard-examples     # depends on examples-pascard
```

## Next open gaps

### Product / C01 (real next needs)

1. **Prim path for on-chain Value / Require**  
   Host-fold only today. Need residual prims under `No_fields` so checks are not compile-time folded away when values are dynamic.

2. **ScriptContext decode**  
   Full Plutus Data ScriptContext field access is still FE-deferred. When it lands: **prim loads**, not residual `TSelect` / FE field selects. Keep `No_fields` contract.

3. **Bridge spending_view + redeemer into CPS**  
   Today both are program metadata. Need fixture attach → param/prim bridge → later kernel Data decode. Do not invent FE residual selects.

4. **Dossier PasCard / PasCore grammar**  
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
