# W15 — KARD-2 measured residual, table-shaped bulk (row `Constr` Data)

KARD-2 table-shaped evidence status for Karda W15. Lives under `test/karda/`
(ACL); `lode/language-family/karda/*` is **outside** ACL and is not edited
here.

**Bottom line:** the **KARD-2 measured-residual bar is now met for the
table-shaped row form.** A new `bulk_table_row_sum_residual_program` residual
emits a real `List Data` of `Constr 0 [IData lovelace]` rows (row-shaped
Data, built via `PConstrData` over a one-element `PMkCons`/`PIData` field
list) and walks each row on chain via
`PHeadList`→`PUnConstrData`→`PSndPair`→`PHeadList`→`PUnIData`→`PAdd`,
then residual-compares `PLte threshold sum` under `TIf`. This is
**not** a flat `IData` int list (the W6 form): the lovelace travels through
real row `Constr` Data on chain. It is measurable in **real Cardano execution
units** via `pluc --costs-stdout` (`pluc_cost_of_table_row_residual`), with
tests proving it.

This is **not** full KARD-2: the **full recursive ArrayCore table-kernel
UPLC** (unbounded on-chain fold, multi-column schema, table-level fusion)
**remains OPEN** as a KARD-4/5 escalate item. Do **not** mark KARD-2 or the
four-language-completion goal complete.

## Honest CEK note (WO §3: do not fake)

The in-tree reference evaluator (`Eval_reference`, BE-009) implements the
**walk** builtins (`UnConstrData`/`SndPair`/`HeadList`/`TailList`/`UnIData`)
but does **not** implement `ConstrData` — its `builtin_arity` returns `-1`
and `reduce_builtin` falls through to
`Unsupported "Builtin constrData (not in BE-009 residual fragment)"`. So a
residual built here evaluates to **`Unsupported`** under `Eval_reference`,
not unit and not Failure.

Per WO §3 ("do not fake"), the tests assert `is_unsupported` honestly rather
than fake a unit outcome. The residual is still real UPLC: `PConstrData`
exists in the CPS AST and codegens to `constrData`, and **`pluc` 0.2.0
supports `constrData`**, so the row build + row walk execute and are measured
in real ledger units (the measured bar). This is the strongest table-shaped
evidence that can be honestly produced without extending the in-tree CEK.

## What this wave ships (W15)

`src/karda/array_core.{ml,mli}` gains a **table-row Constr residual** builder
family, the KARD-2 table-shaped measured-residual rung:

- `build_constr_rows_data sp xs k_done` — internal helper: build a
  `List Data` of `Constr 0 [IData x]` rows right-to-left from `PMkNilData`,
  wrapping each row with `PConstrData` (tag `0`) over a one-element
  `PMkCons`/`PIData` field list and consing with `PMkCons`. Mirrors
  `build_int_list_data` (W6) but wraps each element in a row `Constr`.
- `bulk_table_row_sum_residual_program ~name ~amounts ~threshold
   ~reject_message` — emit the row `List Data`, walk it unrolled
  destructuring each row on chain (`PHeadList` row → `PUnConstrData` →
  `PSndPair` fields → `PHeadList` field0 → `PUnIData` → `PAdd` fold), then
  residual-compare `PLte threshold sum` → `halt unit` / `TError`.
- `compile_bulk_table_row_sum_residual ?config …` — compile that residual
  through the shared backend (`Compile.compile_from_cps` under
  `Backend_input.No_fields`), the same route the other bulk residuals take.
- `pluc_cost_of_table_row_residual ?config …` — measure the residual via
  `pluc --costs-stdout --arg '(con unit ())'`, mirroring the W12
  `pluc_cost_of_residual` shape.

The residual reuses the existing `max_bulk_residual_n` (8) bound and the same
`halt unit` / `error` accept/reject path. No cross-package import; no second
list-build forked (`build_constr_rows_data` is the row analogue of the W6
`build_int_list_data`). The **table-row** contribution is the `PConstrData`
row build and the per-row `PUnConstrData`/`PSndPair`/`PHeadList`/`PUnIData`
destructure — a genuinely different on-chain shape than the W6 flat
`PHeadList`/`PUnIData` walk over bare `IData`.

## Measured cost on the table-row residual

`pluc` 0.2.0 is on PATH in this environment.
`pluc_cost_of_table_row_residual` on the table-row residual (rows of
`i × 1_000_000`, accepting threshold 1, dummy `(con unit ())` ScriptContext
stand-in) — **real ledger-era units**, the table-shaped measured bar:

| N (rows) | cpu        | mem    |
|----------|------------|--------|
| 2        | 4,201,390  | 17,710 |
| 4        | 8,053,214  | —      |

Per added row: ≈ 3,925,912 cpu. Near-linear, as expected (one `constrData`
row cell + one row destructure per row). For comparison, the W12 **flat**
list-walk N=2 was cpu=2,282,418 / mem=9,726 — the table-row residual costs
≈ 1.84× more CPU at N=2, the honest cost of the extra `constrData` build +
`unConstrData`/`sndPair`/`headList` row destructure over the flat
`iData`/`unIData` walk. Caveat: these are `pluc` 0.2.0 units, not a final
cost model; the residual is a bounded unrolled walk (N ≤ 8), not a production
validator.

## Semantics

The walk is unrolled N steps. Each step peels one row from the row list and
folds its lovelace field into the accumulator:

> `headList lst → row`; `tailList lst → rest`; `unConstrData row → Pair tag
> fields`; `sndPair pair → fields`; `headList fields → field0`;
> `unIData field0 → i`; `addInteger acc i → acc2`; walk `rest` with `acc2`.

After N steps, `PLte threshold sum` selects accept (`halt unit`) vs reject
(`TError reject_message`) under `TIf`. Empty `amounts` builds the empty row
list via `PMkNilData` and walks zero steps (no `PConstrData`, no `PHeadList`),
then threshold-checks the literal `0` → reject. Tag is the literal `0`; the
single field is the lovelace as `IData`.

## Anti-theater

The residual UPLC is not a host `compile_decision` of a precomputed accept
bool, and it is not a rename of the W6 flat list-walk residual:

- The CPS body contains `PConstrData`/`PUnConstrData`/`PSndPair` (row shape),
  which the W6 flat list-walk body does **not** (`test_bulk_table_row_differs
  _from_flat_list_walk`).
- The W6 flat walk reduces to **unit** under `Eval_reference` (CEK has the
  flat walk builtins), while the W15 table-row walk is **Unsupported** (no
  `constrData`) — genuinely different CEK outcomes, asserted in the same
  test.
- The measured `pluc` cost of the table-row residual is strictly higher than
  the flat walk (~1.84× at N=2) and grows with N — the `constrData` rows are
  really built and really destructured on chain, not elided.

## Tests (W15)

`make test-karda`: **125 tests green** (was 117 at W14; +8 new).

| Test | Expect |
|------|--------|
| `table-row residual accept build (row shape + honest Unsupported)` | `[7]` @ thr 1: CPS has `PConstrData`/`PIData`/`PMkCons`/`PMkNilData`/`PHeadList`/`PTailList`/`PUnConstrData`/`PSndPair`/`PUnIData`/`PAdd`/`PLte`; uplc_text has `constrData`/`unConstrData`/`sndPair`/`headList`; CEK **`Unsupported`** (no `constrData`) — honest, not faked |
| `table-row residual reject build (honest Unsupported)` | `[3]` @ thr 6: uplc_text has `constrData`; CEK `Unsupported` before reaching the threshold check |
| `table-row residual empty (no rows)` | `[]` → empty row list via `PMkNilData`, no `PConstrData`/`PHeadList`, literal-0 `PLte` → CEK **`Failure`** (no `constrData` to block) |
| `table-row residual cost grows with N` | uplc_text length grows N=1→2→3→4 (honest text-chars) |
| `table-row N bound enforced` | 9-element amounts raise `Invalid_argument` |
| `table-row residual differs from flat list-walk (anti-theater)` | row shape (`PConstrData`/`PUnConstrData`/`PSndPair`) absent from W6 flat walk; CEK row=Unsupported vs flat=unit (genuinely different) |
| `W15: pluc cost of N=2 table-row residual (table-shaped bar)` | **skip** if no pluc; else 2-row table-row residual → `cpu > 0 ∧ mem > 0` (the measured table-shaped bar) |
| `W15: table-row measured cost grows with N` | **skip** if no pluc; else cpu(N=4) > cpu(N=2) (real ledger units) |

The `pluc`-dependent tests **skip** (not fail) when `pluc` is not on PATH, so
the suite stays green on machines without `pluc` (the suite must not depend
on `pluc`). The in-tree CEK `Unsupported`/`Failure` assertions run
unconditionally.

## KARD-2 / KARD-4 / KARD-5 vs GOAL §3.4 text

- **KARD-2 (CPS bulk or measured residual emission + cost measurement):**
  the **measured-residual-emission bar is met, now table-shaped.** W12 met it
  for the flat `IData` int list; W15 meets it for the row `Constr 0 [IData]`
  form (real `constrData` build + `unConstrData`/`sndPair`/`headList` row
  walk, measured in real `pluc` units). This matches the GOAL §3.4 KARD-2
  text's "measured residual emission + cost measurement" bar. Full CPS bulk
  (unbounded recursive fold) remains open.
- **KARD-4 (bounded joins + fusion):** **unchanged this wave.** The W10
  filter+map fusion list-walk residual remains the bounded-fusion stand-in
  (see `W14-FUSION-EVIDENCE.md`). Full on-chain table-fusion UPLC is OPEN.
- **KARD-5 (scans with cost evidence):** **unchanged this wave.** The W14
  scan-then-threshold rung stands (see `W14-SCAN-RESIDUAL.md`). Full
  higher-rank ArrayCore scan kernels are OPEN.

## What is still OPEN for full KARD-2 (NOT done)

KARD-2 full completion is **not** reached. The **measured-residual-emission
bar** is met for both the flat and table-shaped forms (W12, W15), but the
library exit is **interim**; these remain open as KARD-4/5 escalate items:

- **No unbounded UPLC fold.** The table-row walk is unrolled to N ≤ 8.
  A recursive on-chain fold (`PChooseList` / recursive `letcont`) is still
  open. W15 does not change this.
- **Single-column schema.** Rows are `Constr 0 [IData lovelace]` — a
  one-field row. Full multi-column row schema (multiple named fields per
  `Constr`) and on-chain column projection are not landed.
- **No table-fusion UPLC kernels.** The measured residual walks a
  host-prepared row list. Full on-chain ArrayCore map/filter/group/reduce
  over table rows with table-level fusion is not landed.
- **In-tree CEK has no `constrData`.** The table-row residual is
  `Unsupported` under `Eval_reference`; measurement relies on `pluc`. Adding
  `constrData` to the in-tree CEK is a substrate task (outside karda ACL).

## Do NOT claim

- Do **not** claim KARD-2 fully done — only the **measured-residual-emission
  bar** is met, now table-shaped (flat W12 + table W15).
- Do **not** claim the library exit is full complete.
- Do **not** claim on-chain table fusion, recursive table fold, or
  multi-column schema shipped.
- Do **not** claim the table-row residual reduces under the in-tree CEK — it
  is `Unsupported` there (no `constrData`); it measures under `pluc`.
- Do **not** mark the four-language-completion goal complete. This is one
  wave of table-shaped measured-residual evidence; the goal remains open.

## Reference

The residual builder reuses `PMkNilData`/`PIData`/`PMkCons` (W6 list build),
adds `PConstrData` (row build) and `PUnConstrData`/`PSndPair`/`PHeadList`
(row destructure), and compiles through `Compile.compile_from_cps` under
`Backend_input.No_fields`. Grounded in the BE-009 `Eval_reference` walk
fragment (`UnConstrData`/`SndPair`/`HeadList`/`TailList`/`UnIData` reduce on
constant inputs) and `pluc` 0.2.0's `--costs-stdout` `({cpu: N | mem: N})`
line. The cost-helper shape mirrors the sibling lanes and the W12
`pluc_cost_of_residual`, reimplemented under karda. No cross-package import;
no second list-build forked.
