# PasCard → C01 roadmap (from live hand IR)

**Date:** 2026-08-06  
**Baseline:** host AST with Accept/Reject/If/Seq/Require/RequireLovelaceLeq/
RequireValueLeq + Eq/Lt/Le expr host-fold; Cps_builder; compile_from_cps;
line-oriented multi-body `Seq`; optional `purpose` on program; CLI `pascard`.

## Next five testable steps

| # | Step | Test | Status |
|---|------|------|--------|
| 1 | **Host Spending view fixture** — attach `Spending.make` metadata to program (not yet in CPS) | unit: purpose Spending stamped on Backend_input | ✅ shipped |
| 2 | **Expr: Eq/Lt on Int** — lower to prim or host-fold when both constant | `Require (Eq (Int 1)(Int 1), …)` compiles | ✅ shipped (host-fold + Le) |
| 3 | **Multi-asset RequireValueLeq** — use `Value.singleton` + `leq` at lower time | need A≤have A fixture | ✅ shipped |
| 4 | **Param binding** — body may refer to param `ctx` as opaque var (still no TSelect) | lower shape has param in program.params | ✅ shipped (`Var`/`Let`, `param_ctx_mentioned_ast`) |
| 5 | **Minimal surface syntax** (optional) — line-oriented accept/reject/if for one file | golden small `.pascard` → UPLC | ✅ shipped (`Parse.of_string`/`of_file`, fixtures under `test/pascard/fixtures/`) |

## Shipped beyond step 5 (product track)

| Item | Notes |
|------|--------|
| **CLI `pascard`** | `compile FILE [-o OUT]`, `parse FILE`, `version` — `dune exec -- pascard …` / `make pascard` |
| **Multi-line body** | Sequential `require-*` / `lovelace-leq` lines fold to nested `Seq` ending `accept`/`reject` |
| **`purpose` on program** | `Ast.program.purpose : Script_context.purpose option`; surface `purpose spending\|minting\|…`; compile defaults `None` → `Spending` |

## Explicitly later

- Full Plutus Data ScriptContext decode (**next major semantic step**)
- Real field access (must stay No_fields / pre-lowered prims)
- Parser for dossier PasCard surface
- Equal product work on A/C/D

## Post surface — next real C01 needs

C01 steps 1–5 close the **host-IR + line surface** vertical slice. A real
spending validator still needs chain-shaped data and purpose-local views
without breaking Gate 3’s `No_fields` / no-`TSelect` bar.

### 1. ScriptContext field access via prims (not TSelect)

| Do | Do not |
|----|--------|
| Pre-lower context loads to **prims** / named helpers emitted before body | Introduce `TSelect` or residual field paths in FE CPS |
| Keep `Backend_input.field_strategy = No_fields` for PasCard product path | Depend on CABOL `field_resolver` / hierarchical Data paths |
| Host-fold constants where possible; residual only as opaque vars + prim apps | Let surface syntax invent `ctx.txInfo…` without a prim map |

**Rationale:** ADR-039 / `Cps_builder` has no select helper. C01 body logic
must see pre-decoded scalars (lovelace, out-ref pieces, pubkey hashes) as
params or let-bound prim results, same discipline as `c00_accept`.

**Test sketch:** fixture program with synthetic params already bound to
host-folded ints/bools compiles under `No_fields`; a separate kernel/prim
suite owns Data→host decode, not PasCard lower.

### 2. Redeemer host types

- Redeemer is ScriptContext field index 1 (`Constr 0 [TxInfo; Redeemer; ScriptInfo]`).
- C01 needs a **host** redeemer type (unit / int / bytes / small product)
  for fixtures and lower-time checks — **not** full Plutus Data pattern
  matching in the surface yet.
- Surface may later name redeemer params (`params ctx redeemer`); v1
  surface only stamps `params` as opaque names (default `ctx`).
- Compile path: host redeemer value folds into `Require*` / `Eq` like
  today’s constant ints; chain decode remains kernel/later.

**Test sketch:** `Require (Eq (Var "redeemer_tag", Int 0), …)` only after
a host let/param binds `redeemer_tag`; unbound residual `Eq` still errors.

### 3. Linking `Spending.view`

| Today | Gap |
|-------|-----|
| `make_input` stamps `purpose = Some Spending` (from program field or default) | Purpose is metadata only — not in CPS body |
| `default_spending_view` = `Spending.of_purpose Spending` (`is_stub = true`) | **Not attached** to program / lower / UPLC |
| `Spending.make ~own_ref …` builds filled views (`is_stub = false`) | No FE API yet to thread view fields into params or prim loads |

**Next wiring (order of attack):**

1. **Fixture attach** — tests construct `Spending.make` and assert
   host-side fields (out-ref, optional datum hash) without compiling them.
2. **Param/prim bridge** — optional compile helper that materializes view
   scalars as program params or top-level lets (still no TSelect).
3. **Decode slice (later)** — kernel Data→`spending_view` for real
   ScriptInfo; FE only consumes the host view API.

Do **not** lower `spending_view` records into residual product selects.
Either host-fold decisions at lower time or pass flattened host values.

### Out of post-surface scope (still later)

- Full Plutus Data ScriptContext decode in the FE
- Dossier-complete PasCard grammar / PasCore
- Equal product depth on AdaBasic / Karda / CardaLog

## Operating mode

Controller + pane B (`zcode-pascard-tui.sh`); keep A/C/D smoke-only until steps 1–3 green in daily use.
