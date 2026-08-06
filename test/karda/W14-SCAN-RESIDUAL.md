# W14 — scan-then-threshold list-walk residual (KARD-5 scan rung)

KARD-5 scan status for Karda W14. Lives under `test/karda/` (ACL);
`lode/language-family/karda/*` is **outside** ACL and is not edited here.

**Bottom line:** a new **scan-then-threshold** residual path is shipped under
`src/karda`, distinct from the existing W6 list-walk bulk sum. The W6 residual
checks only the **final** sum against the threshold; the W14 residual walks
amounts left-to-right maintaining a running **prefix sum** and accepts as soon
as **some non-empty prefix sum** reaches the threshold (short-circuits on the
first hit). This is **not** full KARD-5: the **full higher-rank ArrayCore scan
kernels** (unbounded scan, scan over row `Constr` Data, prefix-cumulative
windowing, scan-based group/reduce fusion) **remain OPEN** as a KARD-5
escalate item. Do **not** mark KARD-5 or the four-language-completion goal
complete.

## What this wave ships (W14)

`src/karda/array_core.{ml,mli}` gains a **scan-then-threshold list-walk
residual**, the KARD-5 scan rung:

- `bulk_scan_sum_list_walk_residual_program ~name ~amounts ~threshold
   ~reject_message` — emit a real `List Data` of `IData` integers
  (`PMkNilData`/`PIData`/`PMkCons`), walk it unrolled (`PHeadList`/
  `PTailList`/`PUnIData`), maintain a running prefix sum (`PAdd acc i` each
  step), and accept iff **some non-empty prefix sum** satisfies
  `PLte threshold prefix` (short-circuits to `halt unit` on the first hit via
  `TIf`; rejects via `TError` if no prefix hits).
- `compile_bulk_scan_sum_list_walk_residual ?config ~name ~amounts ~threshold
   ~reject_message ()` — compile that residual through the shared backend
  (`Compile.compile_from_cps` under `Backend_input.No_fields`), the same
  route the other bulk residuals take.

The residual reuses the existing `build_int_list_data` helper (the W6 list
build) and the same N ≤ `max_bulk_residual_n` (8) bound. No cross-package
import; no second list-build forked. The **scan** contribution is the
per-step prefix sum + per-step prefix threshold check — a genuinely different
on-chain decision shape than the W6 final-only sum.

## Semantics (some-prefix / scan-then-threshold)

Prefix sums are the **non-empty** prefix sums
`s_k = a_0 + a_1 + … + a_{k-1}` for `k ≥ 1`:

> Walk amounts left-to-right with a running prefix sum `s`. After forming
> each prefix, check `threshold ≤ s`. Accept (short-circuit) on the first
> prefix that hits; if the walk completes with no prefix hitting, reject.

This is the "first cumulative hit" / scan-then-threshold form, which the WO
named as the stronger KARD-5 bar over the final-prefix form. It is genuinely
different from the W6 bulk sum (final-only): with **negative amounts** a
mid-list prefix can hit the threshold while the final sum falls short — the
mid-list-hit test proves this with amounts `[10; -8; 3]` @ threshold 9
(prefix 10 ≥ 9 accepts under W14; final 5 < 9 rejects under the W6
final-only residual, run as the control).

### Empty and bound

- **Empty amounts:** there are no non-empty prefixes to check. The empty
  `List Data` is still built via `PMkNilData`, but the walk runs zero steps
  (no `PHeadList`, no per-step `PLte`) and rejects directly via `TError`.
  This differs from the W6 bulk-sum empty case, which still runs a final
  `PLte` against the literal 0 — the scan has no final sum to compare,
  only per-step prefixes, so an empty scan has no comparison at all.
- **N bound:** N > `max_bulk_residual_n` (8) raises `Invalid_argument`, the
  same bound family as the other bulk residuals. The walk is unrolled (no
  recursive `letcont` — codegen forbids a free recursive continuation).

### Anti-theater

The residual UPLC is not a host `compile_decision` of a precomputed accept
bool. The `test_bulk_scan_sum_list_walk_accept` test asserts the CPS body
contains the list builtins (`PMkNilData`/`PIData`/`PMkCons`/`PHeadList`/
`PTailList`/`PUnIData`) plus the per-step `PAdd` and per-step `PLte`, and the
compiled `uplc_text` contains a list builtin name and `lessThanEqualsInteger`.
The mid-list-hit test is the decisive anti-theater check: the on-chain
outcome is the runtime result of the walk, and the W6 final-only residual
over the same amounts yields the opposite decision — so the scan residual is
not collapsing to a host-constant accept/reject.

## Tests (W14)

`make test-karda`: **117 cases green** (was 111 at W13; +6 new).

| Test | Expect |
|------|--------|
| `scan list-walk residual accept` | `[5;5;5]` @ thr 8 → prefix 10≥8 ⇒ unit (Eval_reference). CPS has list builtins + per-step PAdd + per-step PLte; uplc_text has list builtin + lessThanEqualsInteger |
| `scan list-walk residual reject` | `[5;5]` @ thr 12 → prefixes [5;10] all <12 ⇒ Failure |
| `scan list-walk residual empty` | `[]` → empty List Data built, zero walk steps, no PLte, direct TError ⇒ Failure |
| `scan list-walk cost grows with N` | uplc_text length grows N=1→2→3→4 (honest text-chars, not ledger units) |
| `scan N bound enforced` | 9-element amounts raise `Invalid_argument` |
| `scan prefix-threshold accept (mid-list hit)` | `[10;-8;3]` @ thr 9 → prefix 10≥9 ⇒ unit under W14, while the W6 final-only residual (final 5<9) ⇒ Failure as the control (scan differs from bulk sum) |

All residuals are observed under `Eval_reference` (BE-009), not asserted on
host computation alone.

## What is still OPEN for full KARD-5 (NOT done)

KARD-5 full completion is **not** reached. The scan **rung** is landed, but
the higher-rank ArrayCore scan kernels remain open:

- **No unbounded scan.** The walk is unrolled to N ≤ 8; a recursive on-chain
  scan (`PChooseList` / recursive `letcont`) is still open.
- **No scan over row `Constr` Data.** The scan walks a **host-prepared flat
  `int` list** (`amounts`), not decoded on-chain table rows. Full on-chain
  ArrayCore scan over real row `Constr` Data (multi-column schema) is not
  landed.
- **No scan-based fusion kernels.** Prefix-cumulative windowing,
  scan-then-group, and scan/reduce table-level fusion are not landed.
- **No measured (pluc) cost for the scan residual.** The scan cost is
  asserted by `uplc_text` length growth, not yet by `pluc --costs-stdout`
  real ledger units (the W12 measured-cost API covers the bulk-sum residual;
  a scan cost report would mirror it). Provisional direction only.

## Do NOT claim

- Do **not** claim KARD-5 fully done — only the **scan-then-threshold rung**
  is landed; the higher-rank ArrayCore scan kernels are open.
- Do **not** claim on-chain scan over row `Constr` Data or recursive scan
  shipped.
- Do **not** mark KARD-2 fully done — the measured-residual bar was met at
  W12; the full recursive table-kernel UPLC escalate is still open.
- Do **not** mark the four-language-completion goal complete. This is one
  wave of KARD-5 scan-residual advancement; the goal remains open.

## Reference

The residual builder reuses `build_int_list_data` (W6) and the shared accept
path (`halt unit` / `error`), compiling through `Compile.compile_from_cps`
under `Backend_input.No_fields`. The per-step prefix `PAdd` + per-step prefix
`PLte` under `TIf` is the W14 contribution, grounded in the BE-009
`Eval_reference` fragment (`PMkNilData`/`PIData`/`PMkCons`/`PHeadList`/
`PTailList`/`PUnIData`/`PAdd`/`PLte`/`ifThenElse` reduce on constant inputs).
No cross-package import; no second list-build forked.
