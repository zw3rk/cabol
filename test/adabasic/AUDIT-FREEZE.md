# AdaBasic AUDIT-FREEZE — W11 freeze-candidate (not goal-complete)

**Status:** freeze-**candidate** evidence pack. This is **not** a goal-complete /
freeze audit — the residual items below remain open. Canonical lode audit lives
outside this worktree's ACL (`lode/language-family/adabasic/AUDIT-FREEZE.md`);
this file is the ACL-scoped mirror (`test/adabasic/`) that sits next to the
OUnit corpus backing every bullet, so an FE worktree always has the evidence
map at hand.

**Freeze candidate (W11):** the residual path (list-walk sum, bounded FOR,
SC-Data lovelace, **and the new C01 product residual**) is freeze-candidate
for the teaching prototype once the controller harvests `make test-adabasic`
green at HEAD (106 OUnit cases). Still **not** product freeze (no CLI/LSP cost
   suite); the teaching invoke path only). Tag line for coordinator:

`FREEZE-CANDIDATE: adabasic residual path W6–W11 (test-adabasic = 106; C01 product residual + pluc cost; Tx.Outputs FOR EACH, full BASIC, ledger costs open).`

**Re-run everything here:** `make test-adabasic` (106 OUnit cases at HEAD).

---

## Residual test inventory (freeze-candidate)

All residual OUnit ids, registered at HEAD, grouped by wave. Each is real
BE-009 observational evidence (compile → `Eval_reference` accept/reject on the
on-chain decision term), not a host-folded constant.

### W6 / W7 — residual list-walk sum (`Residual_sum`)

The host-folded `Basic_ir` FOR folds the sum at compile time, so its UPLC
carries no list arithmetic. W6/W7 ship a residual path that builds a `List Data`
in CPS (`mkNilData`/`iData`/`mkCons`) and unrolls an N≤8 walk
(`headList`/`tailList`/`unIData`/`addInteger`/`lessThanEqualsInteger`) decided
at UPLC runtime.

- `test_abas5_residual_sum_accept_eval` — `[10;20;5]` (sum 35) ≥ 30 ⇒ unit.
- `test_abas5_residual_sum_reject_eval` — same list, threshold 100 ⇒ Failure.
- `test_abas5_residual_uplc_has_list_builtins` — UPLC mentions
  headList/mkCons/mkNilData/iData/unIData/addInteger/lessThanEqualsInteger.
- `test_abas5_residual_bound_exceed` — N=9 > `max_n` (8) rejected by `make`.
- `test_abas5_residual_empty_list` — empty list (sum 0): thr 0 accept, thr 1 reject.
- `test_w7_ir_residual_sum_accept_eval` — IR `[1;2;3]` ≥ 6 ⇒ unit + builtins.
- `test_w7_ir_residual_sum_reject_eval` — threshold 100 ⇒ Failure.
- `test_w7_ir_residual_sum_bound_exceed` — 9 items ⇒ `ABAS-RESIDUAL-BOUND`.
- `test_w7_ir_residual_sum_custom_message` — custom reject threads through.
- `test_w7_ir_residual_sum_explain` — explain emits `RESIDUAL SUM` accept/reject.
- `test_w7_surface_residual_sum_accept` — `REQUIRE SUM [1,2,3] >= 6` ⇒ unit.
- `test_w7_surface_residual_sum_reject` — threshold 100 ⇒ Failure.
- `test_w7_surface_residual_sum_negatives` — 6 malformed `REQUIRE SUM` errors.
- `test_w7_surface_residual_sum_pretty` — pretty round-trips the residual sum.

### W9 / NR-SC-DATA-CEK — residual lovelace from ScriptContext Data

Projects the teaching `lovelace_have` integer out of the TxInfo `fee` field and
accepts iff `need ≤ have` via `PLte`. Every primop reduced at UPLC runtime.

- `test_w9_residual_lovelace_spending_accept` — need 5 ≤ have 10 ⇒ unit.
- `test_w9_residual_lovelace_spending_reject` — need 5 > have 3 ⇒ Failure.
- `test_w9_residual_lovelace_minting_accept` — Minting fixture, need 5 ⇒ unit.
- `test_w9_residual_lovelace_minting_reject` — Minting, have 3 ⇒ Failure.
- `test_w9_residual_lovelace_uplc_has_sc_builtins` — unConstrData/sndPair/
  headList/tailList/unIData/lessThanEqualsInteger.
- `test_w9_residual_lovelace_cps_has_chain` — CPS projection chain primops.
- `test_w9_residual_lovelace_custom_message` — custom reject threads through.

### W10 — residual bounded FOR stand-in (`Residual_for`)

`FOR RESIDUAL i = lo TO hi >= N`: the inclusive range becomes the residual
integer list, summed at UPLC runtime. Reuses the W6/W7 list walk.

- `test_w10_residual_range` — `Residual.range` inclusive/empty/single.
- `test_w10_ir_residual_for_accept_eval` — `FOR i = 1 TO 3` sum 6 ≥ 6 ⇒ unit.
- `test_w10_ir_residual_for_reject_eval` — threshold 100 ⇒ Failure.
- `test_w10_ir_residual_for_bound_exceed` — range 1..9 ⇒ `ABAS-RESIDUAL-BOUND`.
- `test_w10_ir_residual_for_custom_message` — custom reject threads through.
- `test_w10_ir_residual_for_explain` — explain emits `RESIDUAL FOR` accept/reject.
- `test_w10_cps_has_for_chain` — CPS carries the list-walk primops.
- `test_w10_surface_residual_for_accept` — `FOR RESIDUAL i = 1 TO 3 >= 6` ⇒ unit.
- `test_w10_surface_residual_for_reject` — threshold 100 ⇒ Failure.
- `test_w10_surface_residual_for_negatives` — 7 malformed `FOR RESIDUAL` errors.
- `test_w10_surface_residual_for_pretty` — pretty round-trips the residual FOR.
- `test_w10_host_fold_for_not_residual` — host-fold `FOR … UP TO … NEXT`
  still routes to `For_each`, not `Residual_for` (regression guard).

### W11 / NR-SC-DATA-CEK product — C01 residual: redeemer AND lovelace axes

The C01 product path: projects **both** the redeemer integer (SC field 1) and
`lovelace_have` (TxInfo fee field) off the ScriptContext Data blob at UPLC
runtime and accepts iff **both** hold. This is the anti-theater upgrade over
the host-folded `Surface.c01_from_sc_fixture` (which injects concrete ints as
DIMs). The redeemer axis (`PEq`/`equalsInteger`) gates a nested `ifThenElse`;
only on redeemer-accept does the lovelace walk (`PLte`/
`lessThanEqualsInteger`) run.

- `test_w11_c01_residual_accept` — accept (redeemer 0, need 5 ≤ have 10) ⇒ unit.
- `test_w11_c01_residual_reject_redeemer` — bad redeemer (9 ≠ 0) ⇒ Failure
  (redeemer axis fails before the lovelace walk runs).
- `test_w11_c01_residual_reject_lovelace` — bad lovelace (need 5 > have 3,
  redeemer 0 ok) ⇒ Failure (proves the lovelace walk really runs after the
  redeemer check).
- `test_w11_c01_residual_minting_accept` — Minting fixture accept (cross-purpose;
  the walk only touches TxInfo + redeemer).
- `test_w11_c01_residual_uplc_has_builtins` — UPLC mentions unConstrData/sndPair/
  headList/tailList/unIData/lessThanEqualsInteger/equalsInteger/ifThenElse —
  both axes' builtins present.
- `test_w11_c01_residual_cps_has_both_axes` — CPS carries redeemer axis (PEq)
  and lovelace axis (PLte).
- `test_w11_c01_residual_custom_message` — custom reject threads through.
- `test_w11_c01_residual_redeemer_need_param` — `redeemer_need` parameterised:
  accepts a redeemer-9 fixture when `redeemer_need=9`, rejects it under the
  default 0.

### W11 (optional) — pluc ledger-cost measurement on residual UPLC

`pluc` (Plutus Evaluator in C) reports Cardano execution units (CPU steps +
memory units) via `--costs-stdout`. W11 wires this into AdaBasic as a `cost`
CLI subcommand and `Residual.pluc_cost_*` helpers. The cost output format is
`({cpu: N | mem: N})`; the bracket UPLC the backend emits parses + reduces
under pluc (real UPLC, not just text). pluc-dependent tests skip (not fail)
when pluc is absent (PasCard `pluc_on_path` honesty convention).

- `test_w11_parse_pluc_cost_both` — `({cpu: 16100 | mem: 200})` → `{Some 16100;
  Some 200}` (pure parser, unconditional).
- `test_w11_parse_pluc_cost_large` — large values parse correctly.
- `test_w11_parse_pluc_cost_garbage` — non-matching line → `{None; None}`.
- `test_w11_pluc_cost_residual_sum` — residual-sum UPLC → real `{Some cpu; Some
  mem}` under pluc (skips without pluc).
- `test_w11_pluc_cost_c01_residual` — C01 product residual UPLC → real cost too.

CLI: `adabasic cost FILE.abas` prints `cost: cpu=N mem=N (residual|host-fold)`,
exit 0 on a measured cost, 1 on compile error or missing pluc.

---

## Stable host message contracts (cross-referenced by tests)

- `ABAS-REQUIRE: <user message>` — failed `Require` (`require_fail_message`).
- `ABAS-COERCE: DIM declared <T> but init is <K> — no implicit coercion` —
  type mismatch (`Basic_types.check_init`), surfaced from both IR and surface.
- `ABAS-BOUND: FOR exceeds UP TO N (range length M)` — FOR range exceeds bound.
- `ABAS-RESIDUAL-BOUND: …` — residual list/range exceeds `Residual.max_n` (8).
- `ABAS-RESIDUAL: …` — residual reject (sum/lovelace/C01 product error term).

---

## Open gaps (not claimed by this freeze)

This is **not** goal completion. Honest open items carried forward:

1. **Tx.Outputs FOR EACH** — still a dossier residual. Every residual path
   (`Residual_sum`, `Residual_for`, lovelace, **C01 product**) walks a
   host-derived datum: a literal int list, an integer range, or a single SC
   field (fee / redeemer). Real `FOR EACH` over a decoded on-chain
   `TxInfo.outputs` list (output Value map → lovelace) is blocked until the
   shared SC list decode is standard. The W11 C01 residual projects single
   fields, not an outputs walk.

2. **Full BASIC** — the AdaBasic surface is a teaching dialect (host-folded
   `REQUIRE`/`IF`/`EVALUATE`/`FOR`, residual `REQUIRE SUM` / `FOR RESIDUAL`).
   It is not a full COBOL/BASIC language (no file section, no working-storage,
   no full arithmetic expressions beyond host-folded `Add`/`Gt`/`Ge`/`Eq`).

3. **Ledger costs** — `pluc`-based cost measurement now exists as a W11
   **optional** slice (`adabasic cost FILE.abas` CLI + `Residual.pluc_cost_*`
   helpers + 5 OUnit cases), but it is **not** a full ledger-era conformance
   report: it measures the bare-program cost (the residual-sum program ignores
   `ctx`, so its cost is a fixed constant), not an applied-to-script-context
   validation cost, and it is not a budget/ex-budget model. See the
   *W11 (optional) — pluc ledger-cost* inventory below.

4. **No product CLI/LSP** — W8 ships a product-**ish** teaching invoke path
   (`adabasic` binary: `eval`/`compile`/`check`/`parse`), not a full product
   binary (no LSP, no cost report, no blueprint emit).

5. **Class-A `source_map_locs`** — FE emits a valid (empty table) source map;
   full location tables are not yet supplied by the FE.

6. Multi-session goal-complete / `FOUR-COMPLETE-STATUS` edits are out of ACL
   (coordinator-owned).

---

## Evidence bullets (≥10, non-residual surface/IR coverage)

Each bullet names a real registered OUnit test id and what it proves.

1. **`test_compile_smoke_artifacts`** — the `cabol.adabasic` package produces
   non-empty UPLC text from the smoke program with no `Error` diagnostics.
2. **`test_basic_ir_require_positive_ok` / `..._fail`** — host-folded `REQUIRE`
   compiles to UPLC for both accept (`x=5`) and reject (`x=0`) paths.
3. **`test_basic_types_int_kernel` / `test_basic_types_enum_table`** — INT
   surface maps to `Kernel.Types.Lovelace` and the Status ENUM tag table
   accepts known tags / rejects unknown tags.
4. **`test_m3_if_true_accepts` / `test_m3_if_false_rejects`** — Ada-style IF
   host-folds the `Gt` condition and commits the THEN/ELSE branch.
5. **`test_m3_evaluate_ok_branches` / `..._rejects` / `test_m3_c01_compile`** —
   EVALUATE (SELECT CASE) over a Status enum scrutinee: accept/reject branches.
6. **`test_m3_coerce_reject` + surface typing rejects** — no implicit coercion:
   INT←BOOL / BOOL←INT rejected with a stable `ABAS-COERCE` message.
7. **`test_m3_explain_control_flow` + `test_abas3_nested_for_explain`** — the
   teaching `explain` path emits IF/EVALUATE/nested-FOR step lines.
8. **`test_abas3_for_accept_eval` / `..._reject_eval` / `..._bound_exceed`** —
   ABAS-3 bounded FOR host-folds accept/reject + bound check.
9. **`test_abas3_nested_for_accept_eval` / `..._reject_eval`** — nested FOR
   exposes the outer index to the inner REQUIRE.
10. **`test_abas3_surface_for_eval` / `test_abas3_surface_nested_for_*`** —
    surface FOR and nested FOR (`FOR … NEXT` with depth-aware pairing).
11. **`test_c01_sc_fixture_accept_reject` + `test_c01_evaluate_be009_observational`
    + `test_surface_c01_evaluate_be009`** — C01 from `Sc_fixture` → UPLC +
    non-empty `source_map_v3`, observationally evaluated.
12. **`test_abas4_purpose_minting` + `test_abas4_multi_purpose_source_map`** —
    all six Plutus V3 purposes (IR fixture + surface `PURPOSE` parse).
13. **`test_surface_error_corpus`** — ≥25 (currently ~50) distinct bad sources
    each fail with a non-empty **located** message.
14. **`test_abas0_pretty_roundtrip_for_function_purpose`** — one program with
    PURPOSE + FUNCTION + FOR pretty-prints and round-trips.
15. **`test_abas1_explain_for_and_function`** — `Basic_ir.explain` lists
    FUNCTION, emits CALL/FOR lines.
