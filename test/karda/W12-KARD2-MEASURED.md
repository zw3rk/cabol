# W12 — KARD-2 measured residual emission (evidence bar met)

KARD-2 evidence status for Karda W12. Lives under `test/karda/` (ACL);
`lode/language-family/karda/*` is **outside** ACL and is not edited here.

**Bottom line:** the **KARD-2 measured-residual-emission bar is met.** The
bulk list-walk residual (the walk the W11 table bridge delegates to) is now
measurable in **real Cardano execution units** via `pluc --costs-stdout`, with
a host API (`Array_core.pluc_cost_of_residual`) and tests proving it. This is
**not** full KARD-2: the **full recursive ArrayCore table-kernel UPLC**
(real row `Constr` Data, multi-column schema, table-level fusion, unbounded
on-chain fold) **remains OPEN** as a KARD-4/5 escalate item. Do **not** mark
KARD-2 or the four-language-completion goal complete.

## What this wave ships (W12)

`src/karda/array_core.{ml,mli}` gains a **measured-residual cost API**, the
KARD-2 evidence bar:

- `type pluc_cost = { cpu : int option; mem : int option }` — the ledger
  execution units `pluc` reports via `--costs-stdout`.
- `pluc_on_path ()` — honesty guard; `pluc`-dependent tests **skip** (not
  fail) when `pluc` is absent, mirroring the sibling-lane convention.
- `parse_pluc_cost line` — pure parser for `({cpu: N | mem: N})`; runs
  unconditionally in tests.
- `pluc_cost_of_uplc ?apply uplc_text` — runs `pluc --costs-stdout` on the
  residual's UPLC; `apply` is passed via `--arg '<apply>'` so the residual's
  body actually executes (see "why the argument matters" below).
- `pluc_cost_of_residual ~name ~amounts ~threshold ~reject_message ()` —
  builds the **same** W6 list-walk residual as
  `bulk_sum_list_walk_residual_program`, compiles it, and measures it with
  `pluc --arg '(con unit ())'` (a dummy ScriptContext stand-in). This is the
  measured-residual-emission evidence bar: the residual is measured in real
  on-chain units, not a `uplc_text`-length proxy.

The cost helpers are **reimplemented under karda** (no cross-package import
from adabasic/pascard), matching the per-package convention each sibling lane
follows.

### Why the `--arg '(con unit ())'` argument matters

The residual program is `(program (lam ctx <body>))`. Run through `pluc`
**without** applying `ctx`, pluc only parses + wraps the lambda and reports
its **parse+wrap baseline** — `({cpu: 16100 | mem: 200})` for every N (the
walk body never runs). To force the list walk to execute, `pluc_cost_of_residual`
applies a dummy `(con unit ())` argument via `pluc --arg`, so the `PMkNilData`/
`PIData`/`PMkCons` build, the unrolled `PHeadList`/`PTailList`/`PUnIData`/
`PAdd` fold, and the residual `PLte` under `TIf` all run and contribute to the
measured cost. Use an **accepting** threshold (sum ≥ threshold) so the walk
returns unit rather than halting at `TError` — a rejecting config returns
`Error` from `pluc_cost_of_residual` (pluc exits non-zero on `TError`).

## Measured cost on the bulk list-walk residual

`pluc` 0.2.0 is on PATH in this environment. `pluc_cost_of_residual` on the
bulk list-walk residual (rows of `i × 1_000_000`, accepting threshold 1,
dummy `(con unit ())` ScriptContext stand-in) — **real ledger-era units**,
not the `uplc_text`-length proxy asserted by the text-length cost tests:

| N (rows) | cpu          | mem    |
|----------|--------------|--------|
| 1        | 1,315,992    | 5,864  |
| 2        | 2,282,418    | 9,726  |
| 3        | 3,248,844    | 13,588 |
| 4        | 4,215,270    | 17,450 |

Per added row: ≈ 966,426 cpu / 3,862 mem (near-linear). These are the same
units the W11 wave recorded manually on the table bridge (the bridge delegates
to this exact walk), now exposed as a **reusable host API** and asserted by
the cost-grows test in real ledger units (not just text length). Caveat: these
are `pluc` 0.2.0 units, not a final cost model; the residual is a bounded
unrolled walk (N ≤ 8), not a production validator.

## Tests (W12)

`make test-karda`: **101 tests green** (was 95 at W11; +6 new).

| Test | Expect |
|------|--------|
| `W12: parse_pluc_cost both axes` | `({cpu: 16100 | mem: 200})` → cpu=16100, mem=200 (pure parser, unconditional) |
| `W12: parse_pluc_cost large numbers` | `({cpu: 1000000 | mem: 4096})` → parsed correctly |
| `W12: parse_pluc_cost garbage line` | non-cost line → `{cpu=None; mem=None}` |
| `W12: pluc cost of N=2 table residual (measured bar)` | **skip** if no pluc; else 2-row residual → `cpu > 0 ∧ mem > 0` (the measured bar) |
| `W12: measured cost grows with N` | **skip** if no pluc; else cpu(N=4) > cpu(N=2) (real ledger units, the measured counterpart of the text-length cost-grow test) |

Plus one new surface test:

| Test | Expect |
|------|--------|
| `KARD-0 pretty round-trip (string_of_table ↔ table_of_string)` | lovelace-only table prints to `key:lovelace; ...` and parses back to the same rows/order; malformed cells rejected; `(empty)` round-trips |

The `pluc`-dependent tests **skip** (not fail) when `pluc` is not on PATH, so
the suite stays green on machines without `pluc` (the suite must not depend on
`pluc`). The pure `parse_pluc_cost` tests run unconditionally.

## KARD-0 surface / formatter

The minimal KARD-0 surface is now **adequate and round-trippable**: the
existing `string_of_row` / `string_of_table` print a stable `key:lovelace`
schema, and new `row_of_string` / `table_of_string` parse it back. The
round-trip test (above) proves the lovelace-only schema is stable and that
malformed cells are rejected rather than partially parsed. Multi-asset rows
have no stable single-line form and are intentionally out of scope of this
minimal surface seed. This closes the WO's KARD-0 surface/formatter item.

## What is still OPEN for full KARD-2 (NOT done)

KARD-2 full completion (`GOAL-FOUR-LANGUAGES-COMPLETE.md` §3.4;
`KARD-2-LIBRARY-EXIT.md` FULL-COMPLETION ESCALATION) is **not** reached.
KARD-2's **measured-residual-emission bar** is met (this wave), but the
library exit is **interim**; these remain open as KARD-4/5 escalate items:

- **No unbounded UPLC fold.** The list-walk residual is unrolled to N ≤ 8.
  A recursive on-chain fold (`PChooseList` / recursive `letcont`) is still
  open. W12 does not change this.
- **No table-fusion UPLC kernels.** The measured residual walks a
  **host-prepared flat lovelace list**. Full on-chain ArrayCore
  map/filter/group/reduce over table rows (real row `Constr` Data,
  multi-column schema, table-level fusion) is not landed. W12 measures the
  existing bridge walk; it does not walk table rows as Data on chain.
- **`pluc` cost model is provisional.** `pluc` 0.2.0 units are recorded and
  asserted directionally (cpu>0, mem>0, cost grows with N), but are not a
  final cost model and are not asserted at absolute thresholds. A production
  cost gate (fixed-unit budgets) remains open.

## Do NOT claim

- Do **not** claim KARD-2 fully done — only the **measured-residual-emission
  bar** is met.
- Do **not** claim the library exit is full complete.
- Do **not** claim on-chain table fusion or recursive table fold shipped.
- Do **not** mark the four-language-completion goal complete. This is one
  wave of measured-residual evidence + surface work; the goal remains open.

## Reference

The measured API is grounded in `src/backend/eval_reference.ml` (BE-009
residual fragment: `PMkNilData`/`PIData`/`PMkCons`/`PHeadList`/`PTailList`/
`PUnIData`/`PAdd`/`PLte`/`ifThenElse` reduce on constant inputs) and `pluc`
0.2.0's `--costs-stdout` `({cpu: N | mem: N})` line. The residual builder is
`bulk_sum_list_walk_residual_program` (W6, reused by the W11 table bridge);
no cross-package import, no second fold forked. The cost-helper shape mirrors
the sibling lanes (adabasic `Residual.pluc_cost_of_*`, pascard `smoke.pluc_*`),
reimplemented under karda.
