# Tier-1 + Tier-2 residual status (living)

**Updated:** 2026-08-07 (A1 FOR EACH full; matrix + evidence filled; §5 re-verify)  
**Goal:** [`GOAL-TIER12-RESIDUAL-COMPLETE.md`](./GOAL-TIER12-RESIDUAL-COMPLETE.md)  
**Controller tip:** `69754047` (see `git rev-parse HEAD`)  
**Verify logs:** goal scratch `implementer/tier12-verify-rerun.log`, `tier12-test-*.log`, `c01-agreement.log`

Legend: `open` | `partial` | `done` | `blocked`  
**No silent `done` without commit + test name + log.**

---

## Tier 1 — parity / product-hard

| ID | Status | Commit | Tests | Log |
|----|--------|--------|-------|-----|
| X1 CABOL residual SC C01 | **done** | `7ecfff8f` | family: `CABOL residual SC C01 accept/reject (X1)` (16 suite) | `c01-agreement.log` pass=5 |
| X2 SC list + multi-asset Value | **done** | `64c6bd39` + multi-out `7a74e5e0` | `test_sc_fixture_outputs_list_x2` | `tier12-test-kernel.log` 55 OK |
| A1 AdaBasic Tx.Outputs FOR EACH | **done** | head `d397e788`; **FOR EACH multi-out** `69754047` | `test_a1_sc_outputs_foreach_{accept,reject}`, `test_a1_surface_sc_outputs_sum_{parse,eval}` | `tier12-test-adabasic.log` 156 OK |
| L2 CardaLog SC residual | **done** | `b8352733` | SC redeemer residual OUnit in cardalog suite | `tier12-test-cardalog.log` 114 OK |
| K3 Karda surface language | **done** | `d4d581cc` | surface parse/pretty tests in karda suite | `tier12-test-karda.log` 148 OK |
| K4 Karda product CLI | **done** | `d4d581cc` | CLI tests with dune dep on `karda` binary | `tier12-test-karda.log` 148 OK |
| A5 AdaBasic blueprint | **done** | `1233779d` | `test_a5_*` blueprint API/CLI | `tier12-test-adabasic.log` 156 OK |
| L5 CardaLog pluc costs | **done** | `b8352733` / `3c465ab6` | pluc cost tests (cpu/mem >0 when pluc) | `tier12-test-cardalog.log` 114 OK |

## Tier 2 — real bulk

| ID | Status | Commit | Tests | Log |
|----|--------|--------|-------|-----|
| X6 Recursive list walker | **done** | `5961b76c` | `test_x6_recursive_list_sum_{accept,reject}` N=12 | `tier12-test-backend.log` 26 OK |
| P1 PasCard fold via X6 | **done** | `c33549cd` | recursive sum N=12 compile_recursive_sum | `tier12-test-pascard.log` 241 OK |
| K1 Karda recursive table | **done** | `146d483e` | `eval_table_sum_recursive_residual` N≥9 | `tier12-test-karda.log` 148 OK |
| K2 Multi-column row residual | **done** | `146d483e` | multicol Constr [I key; I lov] residual | `tier12-test-karda.log` 148 OK |

**Substrate unlocks:** BE-009 `UnListData`/`ListData` `5c85d353`; multi-output fixtures `7a74e5e0`.

---

## Coverage matrix (§5.4 / AC5)

| Language | SC residual depth | CLI | pluc costs | Bulk residual |
|----------|-------------------|-----|------------|---------------|
| **CABOL** | Residual_c01 redeemer+lovelace on Sc_fixture Data (X1) | product `cabol` | teaching path (not T12 ID) | N/A (substrate X6) |
| **PasCard** | outputs list residual full CEK + three-axis C01 (X2 consume) | `pascard` version/compile/eval/cost | residual cost suite | **P1** recursive fold via X6 (N=12) |
| **AdaBasic** | **A1** FOR EACH sum over multi-output SC Data + surface `SC_OUTPUTS_SUM`; head residual still available | `adabasic` + **A5** `--blueprint` | residual pluc_cost (W11) | optional X6 FOR adopt (`db6ee68d`) |
| **CardaLog** | **L2** SC redeemer residual (BE-009) | cardalog package tools | **L5** pluc costs cpu/mem>0 | N≤8 residual honest; optional X6 SKIP |
| **Karda** | table residual / Constr rows (not full TxInfo SC) — **escalated as N/A** for SC depth parity (Karda is table FE) | **K4** public `karda` CLI | optional pluc on residual | **K1** recursive + **K2** multi-column |

Karda SC residual depth intentionally **N/A** (not a TxInfo walker FE); bulk+CLI+surface close its Tier-1/2 IDs.

---

## Goal complete?

| Check | State |
|-------|-------|
| All Tier-1 `done` | **yes** (A1 = multi-output FOR EACH + surface, not head-only) |
| All Tier-2 `done` or escalated | **yes** |
| Coverage matrix present | **yes** (this section) |
| Evidence commit+test+log | **yes** (tables above) |
| Anti-early-exit | **cleared for complete** after skeptic A1 fix |

## Verification (§5) — 2026-08-07 re-run

| Check | Result |
|-------|--------|
| `make test-kernel` | 55 OK |
| `make test-backend` | 26 OK |
| `make test-pascard` | 241 OK |
| `make test-adabasic` | 156 OK |
| `make test-karda` | 148 OK |
| `make test-cardalog` | 114 OK |
| c01-agreement.sh | pass=5 fail=0 |

## Session log

- Wave-1 substrate X1/X2/UnListData; FE A1-head/L2/L5/K3/K4/PASC outputs; A5; X6; T2 P1/K1/K2.
- Skeptic reject: A1 head-only + missing matrix/evidence → **A1 FOR EACH multi-output** `69754047` + this status rewrite.
