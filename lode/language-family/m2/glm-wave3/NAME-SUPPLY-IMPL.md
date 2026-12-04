# Name supply isolation — implementation note

**Status:** interim mutex serialization shipped (not full per-call supplies)  
**Date:** 2026-08-06  
**Scope:** `Cabol_backend.Compile.compile_from_cps`

## Problem

`compile_from_cps` resets three **process-global** counters at call start:

| Module | Reset | Mutable state |
|--------|--------|----------------|
| `Cabol_cps.Transform_utils` | `reset_var_counter` | `var_counter`, `fresh_var_locs`, `data_bound_names`, `current_stmt_loc` |
| `Cabol_uplc.Uplc_ast` | `reset_names` | `name_counter` |
| `Cabol_uplc.Span_tree_enhanced` | `reset_span_counter` | `span_counter` |

Sequential calls are deterministic. Concurrent in-process calls could interleave
`reset` with `fresh_*` / `incr` and produce non-deterministic UPLC names.

Full isolation (thread a name-supply / session through CPS optimize + UPLC
codegen) is a large redesign across many call sites — out of scope for one PR.

## Approach taken: process-wide mutex (serialize)

```text
Mutex.lock compile_mutex
  → reset_per_call_state ()
  → … full compile body …
Mutex.unlock (always, via Fun.protect)
```

- Location: `src/backend/compile.ml` (`compile_mutex`, `compile_from_cps_body`,
  public `compile_from_cps` wrapper).
- Acceptable interim per REVIEW I1 / contract §7.1: concurrent callers **block**
  rather than corrupt counters.
- No existing Mutex pattern elsewhere in the OCaml tree; this is the first.

## What this does **not** do

- Does **not** implement true per-call / per-session name supplies.
- Does **not** honor `Backend_config.deterministic_seed` (still reserved).
- Does **not** protect frontend AST→CPS (`Transform.transform`, CLI/LSP
  pre-reset of the same globals). Concurrent **full pipelines** that touch
  those globals outside `compile_from_cps` still need external serialization
  or a later supply redesign.
- Throughput: concurrent compiles run one-at-a-time inside the backend.

## Tests (`test/backend/test_backend.ml`)

| Test | Intent |
|------|--------|
| `compile: determinism same input×2` | Sequential identical input → identical UPLC |
| `compile: interleaved sequential determinism` | Two programs interleaved sequentially stay stable |
| `compile: concurrent Domain mutex safety` | Two `Domain.spawn` compiles match sequential baseline |

## Ideal next step (not in this PR)

1. Introduce an explicit `Name_supply.t` (counters + tables).
2. Thread it through optimize / codegen / span print (or Dynlink-style
   domain-local storage if acceptable).
3. Seed from `Backend_config.deterministic_seed`.
4. Drop the mutex once supplies are call-local; keep sequential golden
   tests + concurrent Domain stress test.
