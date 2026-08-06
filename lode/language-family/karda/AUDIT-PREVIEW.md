# KARD-6 — Audit preview (W4 freeze)

**Date:** 2026-08-06  
**Status:** **AUDIT complete (W4 freeze)** for residual-bar KARD-0…6  
**Re-run:** `make test-karda` (53 OUnit cases at freeze tip)  
**Not:** full four-language goal complete; not full on-chain ArrayCore table
kernels; not a product LSP / plan viewer.

```
FREEZE: karda residual-bar KARD-0..6  date=2026-08-06  tests=53
        make test-karda OK · BE-009 Eval_reference residual paths shipped
        full table UPLC kernels / on-chain join fusion / ledger costs = RESIDUAL
```

---

## WP status (residual bar — claim DONE only with evidence)

| WP | Status | Evidence (tests + notes) |
|----|--------|--------------------------|
| **KARD-0** | **done** | Host ArrayCore/Table map/filter/reduce/group + pretty; `test_array_*`, `test_array_pretty_table`, `test_table_pretty_seed` |
| **KARD-1** | **done** | Value + keyed lookup + mint/payout residual eval; `test_keyed_lookup`, `test_conservation_lovelace_*` (Eval_reference mint), `test_payout_residual_*`, multi-asset `test_contains_*` / `test_obligation_*` |
| **KARD-2** | **done** | Residual multi-step `PAdd` bulk sum + cost note; `test_bulk_sum_residual_*`, `test_residual_cost_size_grows`; library spikes interim (not sole path) |
| **KARD-3** | **done** | Group-then-residual pool sum + Eval_reference; `test_group_sum_residual_*`, payout composition `test_payout_residual_*`; cost = shared bulk builder |
| **KARD-4** | **done** | Bounded host join + residual sum + Eval_reference; `test_join_sum_residual_*`; fusion note below; cost near bulk N |
| **KARD-5** | **done** | Dense matrix row-sum/cells residual N/M≤4 + Eval_reference + cost; `test_matrix_*`, `test_residual_cost_size_grows` |
| **KARD-6** | **done** | This AUDIT freeze + axis diagnostics; `test_diagnostic_axis_key_*`, `test_axis_findings_structured` |

**Honesty:** “done” here is the **residual Eval_reference bar** of
`WO-FULL-KARDA-W4` (bounded residual `PAdd` chains under BE-009), **not** the
full dossier ceiling of unlimited on-chain ArrayCore UPLC kernels / source-map
fusion / ledger-era cost units. Those remain **residuals** (kernel gap) —
library exit is **interim only** and is **not** a silent re-narrow.

---

## Residual test inventory (BE-009 `Eval_reference`)

Every name below is a registered OUnit case in `test/karda/test_karda.ml`.

### KARD-2 — bulk residual (`PAdd` + `PLte` under `TIf`)

| Test | Outcome |
|------|---------|
| `test_bulk_sum_residual_accept` | unit (2+1 ADA ≥ 3 ADA) |
| `test_bulk_sum_residual_reject` | Failure (same vs 4 ADA) |
| `test_bulk_sum_residual_multi_step` | unit (`[1;2;3;4]` ≥ 10) |
| `test_residual_cost_size_grows` | uplc_text grows N=1..4; group/join/matrix near bulk N=2 |

### KARD-2 — library embedding spikes (interim; host-fold + scalar residual)

| Test | Outcome |
|------|---------|
| `test_library_embedding_accept` / `_reject` | unit / Failure |
| `test_library_group_pool_accept` / `_reject` | unit / Failure |
| `test_library_conservation_accept` / `_reject` | unit / Failure |
| `test_library_reduce_obligation_accept` / `_reject` | unit / Failure |

### KARD-3 — group residual

| Test | Outcome |
|------|---------|
| `test_group_sum_residual_accept` | unit (pool A 2+1 ADA ≥ 3) |
| `test_group_sum_residual_reject` | Failure (pool A short) |
| `test_group_sum_residual_missing_key` | Failure (empty pool) |

### KARD-1 / KARD-3 — mint + treasury payout residual

| Test | Outcome |
|------|---------|
| `test_conservation_lovelace_ok` | unit (conserved) |
| `test_conservation_lovelace_minted` | Failure (mint example) |
| `test_obligation_covering` / `test_obligation_short` | unit / Failure |
| `test_payout_residual_accept` | unit (lookup due + group paid ≥ due) |
| `test_payout_residual_reject` | Failure (paid short) |

### KARD-4 — join residual

| Test | Outcome |
|------|---------|
| `test_join_sum_residual_accept` | unit (joined amounts 4+2 ≥ 6) |
| `test_join_sum_residual_reject` | Failure (sum 6 vs thr 7) |
| `test_join_sum_residual_short` | Failure (empty join) |

### KARD-5 — matrix residual

| Test | Outcome |
|------|---------|
| `test_matrix_row_sum_residual_accept` | unit (row-sums [3;7] ≥ 10) |
| `test_matrix_row_sum_residual_reject` | Failure (vs thr 11) |
| `test_matrix_row_cells_residual` | unit (row-1 cells [2;2;2] ≥ 6) |
| `test_matrix_bound_enforced` | Invalid_argument N/M > 4 |

### KARD-0 / KARD-1 host + pretty + lookup (no residual required for host)

| Test | Proves |
|------|--------|
| `test_array_map_preserves_count` / `test_array_filter_drops` / `test_array_reduce_sums` / `test_array_group_by_order` | bulk host ops |
| `test_array_sum_lovelace` / `test_array_sum_values_assets` | Value aggregation |
| `test_keyed_lookup` | first/all/missing keyed lookup |
| `test_array_pretty_table` / `test_table_pretty_seed` | surface pretty |
| `test_table_lovelace_leq_*` / `test_contains_*` / `test_filter_*` | Table/Value host |

### KARD-6 — axis diagnostics

| Test | Proves |
|------|--------|
| `test_diagnostic_axis_key_ok` | clean axis → `"axis ok"` |
| `test_diagnostic_axis_key_duplicate` | WARN duplicate key |
| `test_diagnostic_axis_key_missing` | WARN missing want key |
| `test_diagnostic_axis_key_empty` | INFO empty axis |
| `test_axis_findings_structured` | structured findings list |

---

## Axis/key diagnostic (shipped)

`Array_core` pure-string diagnostic over a `group_by` axis:

- `axis_findings ?want ~key_of tbl` — empty / duplicate / missing
- `diagnostic_axis_key ?want ~key_of tbl` — single-line summary or `"axis ok"`

Not a compiler `Diagnostic` list, not an LSP.

---

## Fusion note (KARD-4)

- **Joined residual (shipped):** host `join_on` → bounded joined amounts →
  single residual `bulk_sum_residual_program` `PAdd` chain + `PLte`.
- **Separate residuals (not shipped):** residual on left pool + residual on
  right pool independently (two scripts / two decisions).
- **Honesty:** host join is **not** on-chain join fusion; no source-map fusion,
  no audit-normal IR. Full on-chain join UPLC remains open.

---

## Cost notes (text-length; not ledger-era units)

Shared residual builder = same growth shape for bulk / group / join / matrix.

### Bulk residual size vs N (`bulk_sum_residual_program`)

| N  | cps_chars | uplc_chars | Δ from N=1 |
|----|-----------|------------|------------|
| 1  | 139       | 241        | +0         |
| 2  | 200       | 337        | +96        |
| 3  | 267       | 443        | +202       |
| 4  | 338       | 555        | +314       |
| 5  | 403       | 671        | +430       |
| 6  | 468       | 793        | +552       |
| 7  | 533       | 969        | +728       |
| 8  | 598       | 1109       | +868       |

**Growth:** roughly linear in N (unrolled `PAdd` chain). Bound
`max_bulk_residual_n = 8`. Test-backed: `test_residual_cost_size_grows`.

### Matrix residual size vs N rows (2 cells/row)

| N (rows) | row-sums | cps_body_chars | uplc_chars |
|----------|----------|----------------|------------|
| 1        | [2]      | 135            | 235        |
| 2        | [2;4]    | 190            | 329        |
| 3        | [2;4;6]  | 257            | 427        |
| 4        | [2;4;6;8]| 316            | 531        |

### Group / join

- Group residual N=2 amounts ≈ bulk N=2 (shared builder).
- Join residual 2 matches (`[4;2]`) ≈ bulk N=2 (~329 uplc chars; name band).

**Honest scope:** character counts of textual UPLC/CPS, not `pluc` CPU/memory.
Full ArrayCore UPLC table kernels (on-chain map/filter/group/reduce over rows)
are **open** — this does not measure them because they do not exist yet. See
`KARD-2-LIBRARY-EXIT.md`.

---

## Plan viewer / external review pack

| Item | State |
|------|-------|
| Plan viewer (HTML/terminal grouped view) | **stub** — not built |
| External review pack (K / q / APL / Cardano) | **placeholders** |
| Axis diagnostic string helper | **shipped** (seed tooling for KARD-6) |

---

## Residuals (kernel / product — not claimed done under full dossier ceiling)

1. **Full ArrayCore UPLC kernels** — on-chain map/filter/group/reduce over
   row tables (not host-prep + residual int chain). **Kernel gap.**
2. **On-chain join fusion + source maps** — KARD-4 fusion IR / audit-normal.
3. **Unbounded scans / higher-rank ArrayCore** — beyond N/M ≤ 4 matrix seed.
4. **Ledger-era cost units** — need `pluc`; text-length only today.
5. **Product surface grammar / LSP / plan viewer** — pretty + diagnostics only.
6. **Cross-FE ArrayCore extract** — still package-local under ACL.

**Library exit** remains **interim**: valid for host embedding spikes; **not**
a re-narrow of the full-completion goal. Residual bulk `PAdd` path is the
KARD-2…5 bar claimed here.

---

## Honest status (W4)

- **Claimed done (residual bar):** KARD-0…6 with residual Eval_reference
  evidence + this freeze inventory + cost notes.
- **Not claimed:** four-language goal complete; full table UPLC; ledger costs;
  product tooling beyond axis diagnostic seed.
- Coordinator updates `FOUR-COMPLETE-STATUS.md` out of FE ACL.
